import { describe, it, expect } from '@ohos/hypium';
import { display, window } from '@kit.ArkUI';
import { isLandscapeOrientation, resolveNavigationMode } from '../main/ets/utils/MainNavigationMode';

export default function mainNavigationModeTest() {
  describe('MainNavigationMode', () => {

    it('横屏与反向横屏判定为横屏', 0, () => {
      expect(isLandscapeOrientation(display.Orientation.LANDSCAPE)).assertTrue();
      expect(isLandscapeOrientation(display.Orientation.LANDSCAPE_INVERTED)).assertTrue();
    });

    it('竖屏与反向竖屏判定为非横屏', 0, () => {
      expect(isLandscapeOrientation(display.Orientation.PORTRAIT)).assertFalse();
      expect(isLandscapeOrientation(display.Orientation.PORTRAIT_INVERTED)).assertFalse();
    });

    it('横屏全屏使用分栏', 0, () => {
      expect(resolveNavigationMode(true, 600, window.WindowStatusType.FULL_SCREEN)).assertEqual(NavigationMode.Split);
    });

    it('横屏分屏使用堆叠', 0, () => {
      expect(resolveNavigationMode(true, 900, window.WindowStatusType.SPLIT_SCREEN)).assertEqual(NavigationMode.Stack);
    });

    it('横屏悬浮窗使用堆叠', 0, () => {
      expect(resolveNavigationMode(true, 900, window.WindowStatusType.FLOATING)).assertEqual(NavigationMode.Stack);
    });

    it('窄窗口使用堆叠', 0, () => {
      expect(resolveNavigationMode(false, 400, window.WindowStatusType.FULL_SCREEN)).assertEqual(NavigationMode.Stack);
      expect(resolveNavigationMode(false, 519, undefined)).assertEqual(NavigationMode.Stack);
      expect(resolveNavigationMode(true, 400, window.WindowStatusType.FULL_SCREEN)).assertEqual(NavigationMode.Stack);
    });

    it('竖屏宽窗口使用分栏', 0, () => {
      expect(resolveNavigationMode(false, 560, window.WindowStatusType.FULL_SCREEN)).assertEqual(NavigationMode.Split);
      expect(resolveNavigationMode(false, 800, undefined)).assertEqual(NavigationMode.Split);
    });

  });
}
