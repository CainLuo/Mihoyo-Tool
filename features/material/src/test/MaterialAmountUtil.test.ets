import { describe, it, expect } from '@ohos/hypium';
import { formatCurrencyAmount, CurrencyAmountUnits } from '../main/ets/utils/MaterialAmountUtil';

/** 中文单位：万 / 亿 */
function zhUnits(): CurrencyAmountUnits {
  const units = new CurrencyAmountUnits();
  units.smallUnit = '万';
  units.smallDivisor = 10000;
  units.mediumUnit = '亿';
  units.mediumDivisor = 100000000;
  units.largeUnit = '';
  return units;
}

/** 英文单位：K / M / B */
function enUnits(): CurrencyAmountUnits {
  const units = new CurrencyAmountUnits();
  units.smallUnit = 'K';
  units.smallDivisor = 1000;
  units.mediumUnit = 'M';
  units.mediumDivisor = 1000000;
  units.largeUnit = 'B';
  units.largeDivisor = 1000000000;
  return units;
}

export default function materialAmountUtilTest() {
  describe('formatCurrencyAmount', () => {

    it('小于 1 万显示原数字', 0, () => {
      expect(formatCurrencyAmount(0, zhUnits())).assertEqual('0');
      expect(formatCurrencyAmount(500, zhUnits())).assertEqual('500');
      expect(formatCurrencyAmount(9999, zhUnits())).assertEqual('9999');
    });

    it('1 万到 10 万之间保留一位小数', 0, () => {
      expect(formatCurrencyAmount(10000, zhUnits())).assertEqual('1万');
      expect(formatCurrencyAmount(12000, zhUnits())).assertEqual('1.2万');
      expect(formatCurrencyAmount(12345, zhUnits())).assertEqual('1.2万');
      expect(formatCurrencyAmount(99999, zhUnits())).assertEqual('10万');
    });

    it('10 万以上取整', 0, () => {
      expect(formatCurrencyAmount(100000, zhUnits())).assertEqual('10万');
      expect(formatCurrencyAmount(123456, zhUnits())).assertEqual('12万');
      expect(formatCurrencyAmount(98765432, zhUnits())).assertEqual('9876万');
    });

    it('1 亿以上按亿显示并保留一位小数', 0, () => {
      expect(formatCurrencyAmount(100000000, zhUnits())).assertEqual('1亿');
      expect(formatCurrencyAmount(150000000, zhUnits())).assertEqual('1.5亿');
      expect(formatCurrencyAmount(1000000000, zhUnits())).assertEqual('10亿');
    });

    it('英文单位：小于 1000 显示原数字', 0, () => {
      expect(formatCurrencyAmount(0, enUnits())).assertEqual('0');
      expect(formatCurrencyAmount(999, enUnits())).assertEqual('999');
    });

    it('英文单位：K / M / B 三档换算', 0, () => {
      expect(formatCurrencyAmount(1200, enUnits())).assertEqual('1.2K');
      expect(formatCurrencyAmount(12345, enUnits())).assertEqual('12K');
      expect(formatCurrencyAmount(1500000, enUnits())).assertEqual('1.5M');
      expect(formatCurrencyAmount(150000000, enUnits())).assertEqual('150M');
      expect(formatCurrencyAmount(1000000000, enUnits())).assertEqual('1B');
      expect(formatCurrencyAmount(2500000000, enUnits())).assertEqual('2.5B');
    });

  });
}
