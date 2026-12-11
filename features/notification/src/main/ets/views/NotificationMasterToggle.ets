/**
 * NotificationMasterToggle — 通知总开关行
 */
import { common } from '@kit.AbilityKit'
import { FeedbackType, showFeedback, ThemeFonts, themeManager, ThemeManager } from 'basic'
import { NotificationSettingsViewModel } from '../viewmodel/NotificationSettingsViewModel'

@ComponentV2
export struct NotificationMasterToggle {
  @Param vm: NotificationSettingsViewModel = new NotificationSettingsViewModel()
  @Param context: common.UIAbilityContext | null = null
  @Local private tm: ThemeManager = themeManager

  /** 页面没传 context 时回退到宿主上下文，避免开关点了没反应 */
  private get abilityContext(): common.UIAbilityContext | null {
    if (this.context !== null) {
      return this.context
    }
    const hostCtx = this.getUIContext().getHostContext()
    return hostCtx === undefined || hostCtx === null ? null : hostCtx as common.UIAbilityContext
  }

  build() {
    Row() {
      Column({ space: this.tm.current.value4 }) {
        Text($r('app.string.notification_master_switch'))
          .font(ThemeFonts.FONT_17)
          .fontColor(this.tm.current.colorTextPrimary)
        Text($r('app.string.notification_master_switch_desc'))
          .font(ThemeFonts.FONT_13)
          .fontColor(this.tm.current.colorTextSecondary)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: this.vm.isEnabled })
        .onChange((isOn: boolean) => {
          const ctx = this.abilityContext
          if (ctx === null) {
            showFeedback(this.getUIContext(), FeedbackType.ERROR, $r('app.string.notification_toggle_unavailable'))
            return
          }
          this.vm.onToggleEnabled(ctx, isOn).catch((_: Error | object) => {})
        })
        .selectedColor($r('app.color.color_primary'))
    }
    .width(this.tm.current.full)
    .padding({
      left: this.tm.current.font16,
      right: this.tm.current.font16,
      top: this.tm.current.font14,
      bottom: this.tm.current.font14,
    })
    .backgroundColor(this.tm.current.colorSurfaceCard)
    .borderRadius(this.tm.current.radius12)
  }
}
