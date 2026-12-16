/**
 * CharDetailEmptyView — 角色详情空态/错误视图
 */
import { ThemeManager, themeManager, ThemeFonts, PlaceholderView, PlaceholderState } from 'basic';

@ComponentV2
export struct CharDetailEmptyView {
  @Local private tm: ThemeManager = themeManager;
  /** true 展示读取失败态并提供重试；false 展示无数据态 */
  @Param isError: boolean = false;
  @Param onRetry: () => void = () => {};

  build() {
    Column() {
      if (this.isError) {
        PlaceholderView({
          state: {
            icon: '⚠️',
            title: $r('app.string.common_load_failed_title'),
            description: $r('app.string.common_load_failed_desc'),
            buttonText: $r('app.string.common_load_failed_retry'),
            isButtonEnabled: true,
            onButtonTap: () => {
              this.onRetry()
            }
          } as PlaceholderState
        })
      } else {
        Row() {
          Text($r('app.string.char_detail_no_data'))
            .font(ThemeFonts.FONT_14)
            .fontColor(this.tm.current.colorTextSecondary)
        }
        .width(this.tm.current.full)
        .height(this.tm.current.full)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width(this.tm.current.full)
    .height(this.tm.current.full)
  }
}

// ─── Preview ─────────────────────────────────────────────────────

@Preview
@ComponentV2
export struct CharDetailEmptyViewPreview {
  build() {
    CharDetailEmptyView()
      .width('100%')
      .height(200)
      .backgroundColor('#1a1a2e')
  }
}
