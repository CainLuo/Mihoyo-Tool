/**
 * MainNavigationMode — MainPage 的响应式导航模式计算
 *
 * 官方 FAQ 推荐方案：横屏时分栏（分屏 / 悬浮窗除外），竖屏时按断点决定。
 */
import { display, window } from '@kit.ArkUI';

/** 分栏最小窗口宽度（vp）：navBarWidthRange 下限 240 + minContentWidth 320 */
export const SPLIT_MIN_WIDTH_VP: number = 560;

/** 是否横屏（含反向横屏） */
export function isLandscapeOrientation(orientation: display.Orientation): boolean {
  return orientation === display.Orientation.LANDSCAPE ||
    orientation === display.Orientation.LANDSCAPE_INVERTED;
}

/**
 * 综合屏幕方向 + 窗口状态计算 Navigation 显示模式。
 * @param isLandscape 是否横屏（保留参数：横屏不再无条件分栏，统一按窗口宽度判断）
 * @param windowWidthVp 当前窗口宽度（vp）
 * @param windowStatusType 窗口状态；分屏（SPLIT_SCREEN）与悬浮窗（FLOATING）空间受限，用堆叠
 */
export function resolveNavigationMode(isLandscape: boolean, windowWidthVp: number,
                                      windowStatusType: window.WindowStatusType | undefined): NavigationMode {
  // 分屏 / 悬浮窗空间受限，一律堆叠
  const isNarrowWindow = windowStatusType === window.WindowStatusType.FLOATING ||
    windowStatusType === window.WindowStatusType.SPLIT_SCREEN;
  if (isNarrowWindow) {
    return NavigationMode.Stack;
  }
  // 横竖屏都要求窗口足够宽：不足 560vp 时分栏会把内容区压到 minContentWidth 以下
  return windowWidthVp < SPLIT_MIN_WIDTH_VP ? NavigationMode.Stack : NavigationMode.Split;
}
