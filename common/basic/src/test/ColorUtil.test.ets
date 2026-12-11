import { describe, it, expect } from '@ohos/hypium';
import { applyAlpha, TransparentColorCache } from '../main/ets/utils/ColorUtil';

export default function colorUtilTest() {
  describe('ColorUtil', () => {

    it('applyAlpha 带 # 前缀', 0, () => {
      expect(applyAlpha('#000000', 0.5)).assertEqual('#80000000');
      expect(applyAlpha('#FFFFFF', 0.2)).assertEqual('#33FFFFFF');
    });

    it('applyAlpha 不带 # 前缀', 0, () => {
      expect(applyAlpha('3A6FD8', 0.15)).assertEqual('#263A6FD8');
    });

    it('applyAlpha 边界透明度', 0, () => {
      expect(applyAlpha('#000000', 0)).assertEqual('#00000000');
      expect(applyAlpha('#000000', 1)).assertEqual('#FF000000');
    });

    it('elementBackground 大小写不敏感', 0, () => {
      // GenshinElement 枚举值是 'Pyro'，缓存 key 是小写 'pyro'，两种写法必须得到同一结果
      expect(TransparentColorCache.elementBackground('Pyro'))
        .assertEqual(TransparentColorCache.elementBackground('pyro'));
      // 未知元素（含空字符串）走兜底色
      expect(TransparentColorCache.elementBackground('')).assertEqual(TransparentColorCache.elementBgFallback);
    });

    it('TransparentColorCache 默认值', 0, () => {
      expect(TransparentColorCache.blackWith80).assertEqual('#CC000000');
      expect(TransparentColorCache.blackWith60).assertEqual('#99000000');
      expect(TransparentColorCache.whiteWith10).assertEqual('#1AFFFFFF');
      expect(TransparentColorCache.whiteWith60).assertEqual('#99FFFFFF');
      expect(TransparentColorCache.blue500With15).assertEqual('#263A6FD8');
    });

  });
}
