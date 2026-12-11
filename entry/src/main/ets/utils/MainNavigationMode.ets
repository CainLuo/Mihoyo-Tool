/**
 * MainNavigationMode — MainPage 的响应式导航模式计算
 *
 * 官方 FAQ 推荐方案：横屏时分栏（分屏 / 悬浮窗除外），竖屏时按断点决定。
 */
import { display, window } from '@kit.ArkUI';

/** 导航栏宽度占窗口宽度的比例 */
export const NAV_BAR_WIDTH_RATIO: number = 0.4;
/** 导航栏宽度上下限（vp） */
export const NAV_BAR_MIN_VP: number = 240;
export const NAV_BAR_MAX_VP: number = 400;
/** 内容区最小宽度（vp） */
export const MIN_CONTENT_WIDTH_VP: number = 320;
/** 分栏最小窗口宽度（vp）：NAV_BAR_MIN_VP + MIN_CONTENT_WIDTH_VP */
export const SPLIT_MIN_WIDTH_VP: number = NAV_BAR_MIN_VP + MIN_CONTENT_WIDTH_VP;
/** 窗口宽度读取失败时的默认值（vp） */
export const DEFAULT_WINDOW_WIDTH_VP: number = 360;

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
