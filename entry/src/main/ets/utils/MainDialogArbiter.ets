/**
 * MainDialogArbiter — MainPage 全局弹窗仲裁
 *
 * 承接 Cookie 过期 / 人机验证 / 设备指纹无效三类全局弹窗的排队与互斥：
 * - 人机验证队列优先，设备指纹提示等人机验证队列清空后再弹；
 * - Cookie 过期弹框独立处理，不参与人机验证 / 指纹提示的仲裁。
 *
 * 本类只保存非响应式的调度状态（dialogState 等不参与 build()），
 * MainPage 侧的 @Monitor 仍保留在组件内，回调时委托到这里。
 */
import { promptAction } from '@kit.ArkUI'
import { common } from '@kit.AbilityKit'
import { AppRoutes, CookieExpiredSignal, DialogDedup, FeedbackType, showFeedback, themeManager } from 'basic'
import { DeviceFpInvalidSignal, GeetestQueueItem, GeetestSignal, showGeetestDialog } from 'verification'
import { FailedAccountInfo, GeetestVerifyInput, Logger } from 'core'
import { MainPageViewModel } from '../viewmodel/MainPageViewModel'
import { getGameAccountLabel } from './MainDialogLabels'

/** 当前显示的全局弹窗：单枚举避免 4 个 boolean 出现「两个同时显示」的非法状态 */
export enum DialogState {
  IDLE = 0,
  GEETEST = 1,
  FP_PROMPT = 2
}

export class MainDialogArbiter {
  private uiCtx: UIContext | null = null
  private stack: NavPathStack | null = null
  private geetestSignal: GeetestSignal | null = null
  private deviceFpInvalidSignal: DeviceFpInvalidSignal | null = null
  private viewModel: MainPageViewModel | null = null

  /** 当前显示的弹窗（人机验证 / 设备指纹提示） */
  private dialogState: DialogState = DialogState.IDLE
  /** 人机验证请求被挂起（等待设备指纹提示关闭） */
  private isGeetestPending: boolean = false
  /** 设备指纹提示被挂起（等待人机验证队列清空） */
  private isFpPromptPending: boolean = false
  /** Cookie 过期弹框是否正在显示：队列串行处理，避免多个弹框叠加 */
  private isCookieDialogShowing: boolean = false

  /** 组件挂载时注入 UI 上下文、共享路由栈、两个全局信号与 ViewModel */
  attach(uiCtx: UIContext | null, stack: NavPathStack,
         geetestSignal: GeetestSignal, deviceFpInvalidSignal: DeviceFpInvalidSignal,
         viewModel: MainPageViewModel): void {
    this.uiCtx = uiCtx
    this.stack = stack
    this.geetestSignal = geetestSignal
    this.deviceFpInvalidSignal = deviceFpInvalidSignal
    this.viewModel = viewModel
  }

  /**
   * Cookie 过期队列变化：逐个弹框提示重新登录。
   *
   * 串行处理：已有弹框在显示时不弹下一个，关闭后再弹（@Monitor 同步触发，否则两个账号
   * 同时过期会连弹两个框叠在一起）。同一账号的提示被 DialogDedup 挡住时，1 秒后放回队首重试，
   * 不直接改 queue——那会同步触发 @Monitor 形成递归。
   */
  onCookieExpiredQueueChanged(signal: CookieExpiredSignal): void {
    if (this.isCookieDialogShowing || signal.queue.length === 0) {
      return
    }
    const info: FailedAccountInfo = signal.queue[0]

    const ctx = this.uiCtx
    if (ctx === null) {
      return
    }
    const dedupKey = `cookie_expired:${info.username}`
    if (!DialogDedup.tryAcquire(dedupKey)) {
      // 队列内容不变，只换一个数组引用重新触发 @Monitor；不能 concat(info)，那会让同一账号重复入队
      setTimeout(() => {
        signal.queue = signal.queue.slice()
      }, 1000)
      return
    }

    // 先置标志再改 queue：queue 变化会同步触发 @Monitor，重入时被上面挡掉
    this.isCookieDialogShowing = true
    signal.queue = signal.queue.slice(1)

    ctx.getPromptAction().showDialog({
      title: $r('app.string.cookie_expired_dialog_title'),
      message: $r('app.string.cookie_expired_dialog_msg', info.nickname),
      buttons: [
        { text: $r('app.string.dialog_cancel'), color: themeManager.current.colorTextSecondary },
        { text: $r('app.string.cookie_expired_go_login'), color: themeManager.current.colorPrimary },
      ],
    }).then((result: promptAction.ShowDialogSuccessResponse) => {
      DialogDedup.release(dedupKey)
      if (result.index === 1) {
        this.stack?.pushPathByName(AppRoutes.LOGIN, null)
      }
      this.onCookieDialogClosed(signal)
    }).catch((_: Error | object) => {
      DialogDedup.release(dedupKey)
      this.onCookieDialogClosed(signal)
    })
  }

  /** 取 UIAbilityContext；上下文缺失时返回 null，不做无判空强转 */
  private getAbilityContext(): common.UIAbilityContext | null {
    const ctx = this.uiCtx
    if (ctx === null) {
      return null
    }
    const hostCtx = ctx.getHostContext()
    if (hostCtx === undefined) {
      return null
    }
    return hostCtx as common.UIAbilityContext
  }

  /** Cookie 过期弹框关闭：继续处理队列里的下一个 */
  private onCookieDialogClosed(signal: CookieExpiredSignal): void {
    this.isCookieDialogShowing = false
    if (signal.queue.length > 0) {
      this.onCookieExpiredQueueChanged(signal)
    }
  }

  /** 设备指纹无效（5003 / 10041）：人机验证优先，队列清空后再提示 */
  onDeviceFpInvalid(signal: DeviceFpInvalidSignal, geetestQueueLength: number): void {
    // 人机验证框显示中或还有排队项：等验证队列处理完再提示
    if (this.dialogState === DialogState.GEETEST || geetestQueueLength > 0) {
      this.isFpPromptPending = true
      return
    }
    this.showDeviceFpPrompt(signal)
  }

  /** 人机验证触发：设备指纹提示显示中则挂起，关闭后再弹 */
  async onGeetestTriggered(trigger: number, signal: GeetestSignal): Promise<void> {
    if (trigger === 0) {
      return
    }
    // "设备指纹无效"提示显示中：等它关闭后再弹验证框
    if (this.dialogState === DialogState.FP_PROMPT) {
      this.isGeetestPending = true
      return
    }
    await this.showCurrentGeetest(signal)
  }

  private showDeviceFpPrompt(signal: DeviceFpInvalidSignal): void {
    const ctx = this.uiCtx
    if (ctx === null) {
      this.viewModel?.dismissDeviceFp()
      return
    }
    let fallback = ''
    try {
      fallback = ctx.getHostContext()?.resourceManager.getStringSync($r('app.string.device_fp_unknown_account').id) ?? ''
    } catch (_) {
    }
    const label = getGameAccountLabel(this.uiCtx, signal.gameId, signal.roleUid, fallback)
    this.dialogState = DialogState.FP_PROMPT
    ctx.getPromptAction().showDialog({
      title: $r('app.string.device_fp_invalid_title'),
      message: $r('app.string.device_fp_invalid_msg', label, signal.retcode),
      buttons: [
        { text: $r('app.string.dialog_cancel'), color: themeManager.current.colorTextSecondary },
        // 弹框按钮宽度有限，用短文案（完整文案"重新生成设备指纹"会被截断）
        { text: $r('app.string.device_fp_regenerate_short'), color: themeManager.current.colorPrimary },
      ],
    }).then((result: promptAction.ShowDialogSuccessResponse) => {
      this.onDeviceFpPromptClosed()
      if (result.index !== 1) {
        this.viewModel?.dismissDeviceFp()
        return
      }
      const vm = this.viewModel
      if (vm === null) {
        return
      }
      const abilityCtx = this.getAbilityContext()
      if (abilityCtx === null) {
        Logger.error('Main', 'regenerate device fp failed: host context is null')
        showFeedback(ctx, FeedbackType.ERROR, $r('app.string.device_fp_regenerate_failed'))
        return
      }
      vm.regenerateDeviceFp(abilityCtx).then(() => {
        showFeedback(ctx, FeedbackType.SUCCESS, $r('app.string.device_fp_regenerate_success'))
      }).catch((e: Error | object) => {
        Logger.error('Main', `regenerate device fp failed: ${e instanceof Error ? e.message : String(e)}`)
        showFeedback(ctx, FeedbackType.ERROR, $r('app.string.device_fp_regenerate_failed'))
      })
    }).catch((_: Error | object) => {
      this.onDeviceFpPromptClosed()
      this.viewModel?.dismissDeviceFp()
    })
  }

  /** "设备指纹无效"提示关闭：弹出挂起的人机验证框 */
  private onDeviceFpPromptClosed(): void {
    this.dialogState = DialogState.IDLE
    if (this.isGeetestPending) {
      this.isGeetestPending = false
      const signal = this.geetestSignal
      if (signal !== null) {
        this.showCurrentGeetest(signal).catch((e: Error) => {
          Logger.error('MainPage', 'showCurrentGeetest failed: ' + e.message)
        })
      }
    }
  }

  private async showCurrentGeetest(signal: GeetestSignal): Promise<void> {
    const item: GeetestQueueItem | null = signal.getCurrentItem()
    const ctx = this.uiCtx
    // 没有可显示的验证项（或上下文缺失）：仍要处理挂起的设备指纹提示
    if (item === null || ctx === null) {
      this.showPendingFpPrompt(signal)
      return
    }

    const progress = signal.getProgress()

    // 弹出 Geetest 验证对话框
    this.dialogState = DialogState.GEETEST
    let result: GeetestVerifyInput | null = null
    try {
      result = await showGeetestDialog(
        ctx,
        item.trigger.createResult,
        progress,
        this.getGeetestLabel(item)
      )
    } catch (e) {
      Logger.error('MainPage', 'showGeetestDialog failed: ' + (e as Error).message)
    } finally {
      this.dialogState = DialogState.IDLE
    }

    // 处理结果
    if (result !== null) {
      // 验证成功，回调原调用方：gt 来自 createResult，challenge / validate 来自验证结果
      const trigger = item.trigger
      signal.resolveSuccess(
        trigger.createResult.gt,
        result.geetest_challenge,
        result.geetest_validate
      )
    } else {
      // 用户只取消当前项
      signal.resolveCancelCurrent()
    }
    // 人机验证队列全部处理完：弹出挂起的"设备指纹无效"提示
    this.showPendingFpPrompt(signal)
  }

  /** 验证队列清空后弹出挂起的"设备指纹无效"提示（队列非空时留给下一个验证项） */
  private showPendingFpPrompt(signal: GeetestSignal): void {
    if (signal.queueLength !== 0 || !this.isFpPromptPending) {
      return
    }
    this.isFpPromptPending = false
    const fpSignal = this.deviceFpInvalidSignal
    if (fpSignal !== null) {
      this.showDeviceFpPrompt(fpSignal)
    }
  }

  /** 验证框标题栏：多账号排队时提示是哪个游戏账号（游戏名 · UID）；取不到游戏 UID 时显示米游社昵称 */
  private getGeetestLabel(item: GeetestQueueItem): string {
    return getGameAccountLabel(this.uiCtx, item.trigger.gameId, item.trigger.roleId, item.accountName)
  }
}
