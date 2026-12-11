/**
 * ToolsPage.ets — 工具页主页面
 *
 * 展示三个游戏的材料总汇入口，处理空态。
 * 作为 Tab 子页面嵌入 MainPage。
 */
import { themeManager, ThemeManager, ViewState, PlaceholderView, PlaceholderState, AppRoutes, AccountSignal } from 'basic'
import { ToolsViewModel } from '../viewmodel/ToolsViewModel'
import { GameEntryCard } from '../views/GameEntryCard'
import { GameEntryVM } from '../model/ToolsModels'
import { MaterialCharacterSelectParam } from '../viewmodel/MaterialCharacterSelectViewModel'

@ComponentV2
export struct ToolsPage {
  @Local private vm: ToolsViewModel = new ToolsViewModel()
  @Local private tm: ThemeManager = themeManager
  @Local private signal: AccountSignal = AccountSignal.getInstance()
  /** Navigation stack from MainPage */
  @Param detailStack: NavPathStack | null = null

  aboutToAppear(): void {
    this.vm.loadData()
  }

  /**
   * 监听 AccountSignal.version 变化
   * 当账号登录成功或计算数据同步完成后刷新 ToolsPage 页面
   */
  @Monitor('signal.version')
  onSignalChanged(_monitor: IMonitor): void {
    this.vm.loadData()
  }

  build() {
    Column() {
      if (this.vm.viewState === ViewState.LOADING) {
        // 加载中视图 — 只有 5 行，直接内联
        Column() {
          LoadingProgress()
            .width(this.tm.current.value32)
            .height(this.tm.current.value32)
            .color(this.tm.current.colorPrimary)
        }
        .width(this.tm.current.full)
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.vm.viewState === ViewState.ERROR) {
        // 读取失败：与「没有账号」区分，提供重试入口
        PlaceholderView({
          state: {
            icon: '⚠️',
            title: $r('app.string.common_load_failed_title'),
            description: $r('app.string.common_load_failed_desc'),
            buttonText: $r('app.string.common_load_failed_retry'),
            isButtonEnabled: true,
            onButtonTap: () => {
              this.vm.loadData()
            }
          } as PlaceholderState
        })
      } else if (this.vm.viewState === ViewState.EMPTY) {
        // 空态视图
        PlaceholderView({
          state: {
            icon: '🧰',
            title: $r('app.string.home_placeholder_title'),
            description: $r('app.string.home_placeholder_desc'),
            buttonText: $r('app.string.home_placeholder_button'),
            isButtonEnabled: true,
            onButtonTap: () => {
              if (this.detailStack !== null) {
                this.detailStack.pushPathByName(AppRoutes.LOGIN, null)
              }
            }
          } as PlaceholderState
        })
      } else {
        // 内容视图 — 游戏入口列表
        Scroll() {
          Column({ space: this.tm.current.value12 }) {
            ForEach(this.vm.gameEntries, (entry: GameEntryVM) => {
              GameEntryCard({
                entry: entry,
                onTap: () => {
                  this.onEntryTap(entry)
                }
              })
            }, (entry: GameEntryVM) => entry.gameId)
          }
          .width(this.tm.current.full)
          .padding({
            top: this.tm.current.value8,
            left: this.tm.current.value16,
            right: this.tm.current.value16,
            bottom: this.tm.current.value16
          })
        }
        .edgeEffect(EdgeEffect.Spring)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .align(Alignment.Top)
      }
    }
    .width(this.tm.current.full)
    .height(this.tm.current.full)
    .backgroundColor(this.tm.current.colorPageBg)
  }

  /**
   * 游戏入口点击处理
   * 直接跳转到角色选择页，传递 accountId + roleUid + gameId
   */
  private onEntryTap(entry: GameEntryVM): void {
    if (!entry.hasData) {
      return
    }

    if (this.detailStack === null) {
      return
    }

    // 跳转到角色选择页
    const selectParam: MaterialCharacterSelectParam = {
      accountId: entry.accountId,
      roleUid: entry.roleUid,
      gameId: entry.gameId
    }
    this.detailStack.pushPathByName(AppRoutes.MATERIAL_CHARACTER_SELECT, selectParam)
  }
}

@Preview
@ComponentV2
export struct ToolsPagePreview {
  build() {
    ToolsPage()
  }
}
