/**
 * MaterialAmountUtil.ets — 材料数量格式化
 *
 * 摩拉 / 经验书 / 魔矿等货币类材料的数量较大，按当前语言的单位档位折算显示：
 * - 中文（base / zh_HK）：万 / 亿
 * - 英文（en）：K / M / B
 */
import { UIContext } from '@kit.ArkUI';

/** 货币数量单位配置（单位文案来自资源，除数按语言档位设置） */
export class CurrencyAmountUnits {
  /** 第一档：单位与除数（如「万」/ 10000、「K」/ 1000） */
  smallUnit: string = '';
  smallDivisor: number = 1;
  /** 第二档：单位与除数（如「亿」/ 100000000、「M」/ 1000000） */
  mediumUnit: string = '';
  mediumDivisor: number = 1;
  /** 第三档：单位与除数（如英文「B」/ 1000000000；中文无此档为空字符串） */
  largeUnit: string = '';
  largeDivisor: number = 1;
}

/**
 * 读取当前语言的货币数量单位。
 * 放在 View 层调用，uiCtx 来自 this.getUIContext()；资源不可用时返回 null。
 */
export function loadCurrencyAmountUnits(uiCtx: UIContext): CurrencyAmountUnits | null {
  try {
    const rm = uiCtx.getHostContext()?.resourceManager;
    if (rm === undefined) {
      return null;
    }
    const units = new CurrencyAmountUnits();
    units.smallUnit = rm.getStringSync($r('app.string.material_amount_unit_small').id);
    units.mediumUnit = rm.getStringSync($r('app.string.material_amount_unit_medium').id);
    units.largeUnit = rm.getStringSync($r('app.string.material_amount_unit_large').id);
    // 有三档单位（英文 K / M / B）时按千进位；只有两档（中文 万 / 亿）时按万进位
    if (units.largeUnit.length > 0) {
      units.smallDivisor = 1000;
      units.mediumDivisor = 1000000;
      units.largeDivisor = 1000000000;
    } else {
      units.smallDivisor = 10000;
      units.mediumDivisor = 100000000;
    }
    return units;
  } catch (_) {
    return null;
  }
}

/**
 * 格式化货币类材料数量。
 * - 小于第一档除数：显示具体数字（如 5000）
 * - 第一档：小于 10 保留一位小数，>= 10 取整（如 1.2万、12万）
 * - 第二 / 第三档：保留一位小数（如 1.5亿、150M）
 */
export function formatCurrencyAmount(amount: number, units: CurrencyAmountUnits): string {
  if (amount >= units.mediumDivisor) {
    if (units.largeUnit.length > 0 && amount >= units.largeDivisor) {
      return formatScaled(amount / units.largeDivisor, units.largeUnit);
    }
    return formatScaled(amount / units.mediumDivisor, units.mediumUnit);
  }
  if (amount < units.smallDivisor) {
    return `${amount}`;
  }
  const scaled = amount / units.smallDivisor;
  if (scaled < 10) {
    return formatScaled(scaled, units.smallUnit);
  }
  return `${Math.floor(scaled)}${units.smallUnit}`;
}

/** 保留一位小数；整数结果去掉多余的 `.0` */
function formatScaled(value: number, unit: string): string {
  const formatted = value.toFixed(1);
  if (formatted.endsWith('.0')) {
    return `${formatted.substring(0, formatted.length - 2)}${unit}`;
  }
  return `${formatted}${unit}`;
}
