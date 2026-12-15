/**
 * StaminaLimits.ets
 *
 * 各游戏体力上限（当前满值）的唯一来源。
 * 解析器（接口缺字段时的默认上限）与通知层（DB 无数据时的 fallback）都从这里取，
 * 避免改上限时两处各改一份。
 */
export class StaminaLimits {
  static readonly GENSHIN_MAX: number = 200;
  static readonly STARRAIL_MAX: number = 300;
  static readonly ZZZ_MAX: number = 240;
}
