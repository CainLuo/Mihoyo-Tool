/**
 * ColorUtil — 颜色工具函数
 *
 * 用于动态生成带透明度的颜色值。
 * 透明色在应用启动时预先计算并缓存，组件直接使用缓存值。
 */

import { common } from '@kit.AbilityKit';
import { Logger } from 'core';

const TAG: string = 'ColorUtil';

/**
 * 预定义的透明度常量
 */
export class Alpha {
  /** 10% */
  static readonly P10: number = 0.1;
  /** 15% */
  static readonly P15: number = 0.15;
  /** 20% */
  static readonly P20: number = 0.2;
  /** 35% */
  static readonly P35: number = 0.35;
  /** 40% */
  static readonly P40: number = 0.4;
  /** 50% */
  static readonly P50: number = 0.5;
  /** 60% */
  static readonly P60: number = 0.6;
  /** 80% */
  static readonly P80: number = 0.8;
}

/**
 * 将颜色整数值转换为十六进制字符串
 * @param colorInt 颜色整数值（如 0xFF000000）
 * @returns 十六进制颜色字符串（如 '#000000'）
 */
function formatColorHex(colorInt: number): string {
  // 去掉 Alpha 通道，只取 RGB
  const r = (colorInt >> 16) & 0xFF;
  const g = (colorInt >> 8) & 0xFF;
  const b = colorInt & 0xFF;
  return `#${r.toString(16).padStart(2, '0').toUpperCase()}${g.toString(16).padStart(2, '0').toUpperCase()}${b.toString(16).padStart(2, '0').toUpperCase()}`;
}

/**
 * 将十六进制颜色与透明度组合，返回带 Alpha 的颜色字符串
 * @param hex 十六进制颜色（如 '#000000' 或 '000000'）
 * @param alpha 透明度（0-1）
 * @returns 带 Alpha 的十六进制颜色（如 '#80000000'）
 */
export function applyAlpha(hex: string, alpha: number): string {
  const cleanHex = hex.startsWith('#') ? hex.slice(1) : hex;
  const alphaHex = Math.round(alpha * 255).toString(16).padStart(2, '0').toUpperCase();
  return `#${alphaHex}${cleanHex}`;
}

/** color.json 里定义的七种元素色（名字拼接为 `element_<name>`） */
const ELEMENT_COLOR_NAMES: string[] = ['pyro', 'hydro', 'anemo', 'electro', 'dendro', 'cryo', 'geo'];

/**
 * 透明色缓存
 * 在应用启动时调用 init() 初始化
 */
export class TransparentColorCache {
  /** 元素标签背景色（元素色 + 15% 透明度），key 为元素名 pyro / hydro ... */
  private static elementBg: Map<string, string> = new Map();
  /** 元素背景色兜底值：未 init 或取色失败时使用（15% 灰） */
  static readonly elementBgFallback: string = '#26666666';
  // Black with alpha
  static blackWith80: string = '#CC000000';
  static blackWith60: string = '#99000000';
  static blackWith40: string = '#66000000';

  // White with alpha
  static whiteWith10: string = '#1AFFFFFF';
  static whiteWith20: string = '#33FFFFFF';
  static whiteWith35: string = '#59FFFFFF';
  static whiteWith60: string = '#99FFFFFF';

  // Blue_500 with alpha
  static blue500With15: string = '#263A6FD8';
  static blue500With60: string = '#993A6FD8';

  /**
   * 初始化透明色缓存（从 color.json 读取基础颜色并计算）
   * 在 EntryAbility.onCreate() 中调用；颜色模式变化时由 EntryAbility.onConfigurationUpdate() 重新调用
   */
  /**
   * 按元素名取带 15% 透明度的元素色。
   * 大小写不敏感：GenshinElement 枚举值是 'Pyro'，缓存 key 是小写 'pyro'。
   */
  static elementBackground(element: string): string {
    return TransparentColorCache.elementBg.get(element.toLowerCase())
      ?? TransparentColorCache.elementBgFallback;
  }

  static init(context: common.UIAbilityContext): void {
    const resMgr = context.resourceManager;

    try {
      // 获取基础颜色值（使用 getColorByNameSync 返回数字，再转换为十六进制）
      const blackColor = resMgr.getColorByNameSync('black');
      const whiteColor = resMgr.getColorByNameSync('white');
      const blue500Color = resMgr.getColorByNameSync('color_primary');

      // 将数字颜色值转换为十六进制字符串
      const black = formatColorHex(blackColor);
      const white = formatColorHex(whiteColor);
      const blue500 = formatColorHex(blue500Color);

      // 计算透明色
      TransparentColorCache.blackWith80 = applyAlpha(black, Alpha.P80);
      TransparentColorCache.blackWith60 = applyAlpha(black, Alpha.P60);
      TransparentColorCache.blackWith40 = applyAlpha(black, Alpha.P40);
      TransparentColorCache.whiteWith10 = applyAlpha(white, Alpha.P10);
      TransparentColorCache.whiteWith20 = applyAlpha(white, Alpha.P20);
      TransparentColorCache.whiteWith35 = applyAlpha(white, Alpha.P35);
      TransparentColorCache.whiteWith60 = applyAlpha(white, Alpha.P60);
      TransparentColorCache.blue500With15 = applyAlpha(blue500, Alpha.P15);
      TransparentColorCache.blue500With60 = applyAlpha(blue500, Alpha.P60);

      // 元素标签背景色：原来在角色详情里按元素硬编码 7 个色值，深色模式下不跟随主题
      for (let i = 0; i < ELEMENT_COLOR_NAMES.length; i++) {
        const name = ELEMENT_COLOR_NAMES[i];
        try {
          const elementHex = formatColorHex(resMgr.getColorByNameSync(`element_${name}`));
          TransparentColorCache.elementBg.set(name, applyAlpha(elementHex, Alpha.P15));
        } catch (e) {
          // 单个元素色缺失时退回兜底色，不影响其余元素
          TransparentColorCache.elementBg.delete(name);
        }
      }
    } catch (error) {
      // 失败时回退到静态字段里预设的默认值；但要留日志——全部退回默认值意味着透明色不再跟随深浅色，
      // 切换颜色模式后卡片/遮罩的对比度会不对，静默失败会让这个问题无法定位。
      Logger.error(TAG, `TransparentColorCache.init failed: ${error instanceof Error ? error.message : String(error)}`);
    }
  }
}
