/**
 * WidgetConfigStore.ets — Widget 配置存储管理器
 *
 * 负责将每个 Widget 的配置持久化到 Preferences
 * 存储位置：Preferences 文件名 widget_configs，Key form_{formId}
 */

import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { WidgetLogger } from 'widgetbase';
import { WidgetConfig } from '../WidgetConfigModels';
import { WidgetSlotRef } from '../WidgetDataStoreModels';

const TAG = 'WIDGET';
const PREFS_NAME = 'widget_configs';

/**
 * 获取配置存储的 Key
 */
function getConfigKey(formId: string): string {
  return `form_${formId}`;
}

/**
 * 解析单条配置；空串或非法 JSON 返回 null。
 * 抽成纯函数，便于不使用 Preferences 直接测序列化边界。
 */
export function decodeWidgetConfig(json: string): WidgetConfig | null {
  if (json.length === 0) {
    return null;
  }
  try {
    JSON.parse(json);
  } catch (_e) {
    return null;
  }
  const config = WidgetConfig.fromJson(json);
  return config.formId.length > 0 ? config : null;
}

/**
 * 删除配置里指向该账号的 slot（原地修改）。
 * 抽成纯函数，便于不依赖 Preferences 直接测。
 * @returns 被移除的 slot 数量
 */
export function removeSlotsForAccount(config: WidgetConfig, accountId: string): number {
  if (accountId.length === 0) {
    return 0;
  }
  const kept: WidgetSlotRef[] = [];
  for (let i = 0; i < config.slots.length; i++) {
    const slot = config.slots[i];
    if (slot.accountId !== accountId) {
      kept.push(slot);
    }
  }
  const removed = config.slots.length - kept.length;
  config.slots = kept;
  return removed;
}

export class WidgetConfigStore {
  private static prefs: preferences.Preferences | null = null;

  /**
   * 初始化 Preferences
   * 可在 UIAbility 或 FormExtensionAbility 中调用
   */
  static async init(context: common.Context): Promise<void> {
    try {
      WidgetConfigStore.prefs = await preferences.getPreferences(context, PREFS_NAME);
    } catch (e) {
      // 静默处理错误
    }
  }

  /**
   * 保存 Widget 配置
   */
  static async saveConfig(config: WidgetConfig): Promise<boolean> {
    if (WidgetConfigStore.prefs === null) {
      WidgetLogger.warn(TAG, 'WidgetConfigStore.saveConfig: prefs is null');
      return false;
    }
    try {
      const key = getConfigKey(config.formId);
      const json = config.toJson();
      WidgetLogger.debug(TAG, `WidgetConfigStore.saveConfig: key=${key} jsonLen=${json.length} slots=${config.slots.length}`);
      await WidgetConfigStore.prefs.put(key, json);
      await WidgetConfigStore.prefs.flush();
      WidgetLogger.debug(TAG, 'WidgetConfigStore.saveConfig: saved');
      return true;
    } catch (e) {
      WidgetLogger.error(TAG, `WidgetConfigStore.saveConfig error: ${JSON.stringify(e)}`);
      return false;
    }
  }

  /**
   * 加载 Widget 配置
   * @returns WidgetConfig 实例，失败时返回空配置
   */
  static async loadConfig(formId: string): Promise<WidgetConfig> {
    if (WidgetConfigStore.prefs === null) {
      return new WidgetConfig();
    }
    try {
      const key = getConfigKey(formId);
      const json = await WidgetConfigStore.prefs.get(key, '') as string;
      if (json.length === 0) {
        return new WidgetConfig();
      }
      const config = WidgetConfig.fromJson(json);
      config.formId = formId;
      return config;
    } catch (e) {
      // 静默处理错误
      return new WidgetConfig();
    }
  }

  /**
   * 删除 Widget 配置
   */
  static async deleteConfig(formId: string): Promise<boolean> {
    if (WidgetConfigStore.prefs === null) {
      return false;
    }
    try {
      const key = getConfigKey(formId);
      await WidgetConfigStore.prefs.delete(key);
      await WidgetConfigStore.prefs.flush();
      return true;
    } catch (e) {
      // 静默处理错误
      return false;
    }
  }

  /**
   * 删除某个账号在所有卡片配置里的 slot。
   * @returns 被修改的卡片数量
   */
  static async removeSlotsByAccount(accountId: string): Promise<number> {
    if (WidgetConfigStore.prefs === null || accountId.length === 0) {
      return 0;
    }
    const configs = await WidgetConfigStore.getAllConfigs();
    let changed = 0;
    for (let i = 0; i < configs.length; i++) {
      const config = configs[i];
      if (removeSlotsForAccount(config, accountId) > 0) {
        const ok = await WidgetConfigStore.saveConfig(config);
        if (ok) {
          changed++;
        }
      }
    }
    return changed;
  }

  /**
   * 获取所有 Widget 配置
   */
  static async getAllConfigs(): Promise<WidgetConfig[]> {
    if (WidgetConfigStore.prefs === null) {
      return [];
    }
    try {
      const all = await WidgetConfigStore.prefs.getAll();
      const configs: WidgetConfig[] = [];
      const keys = Object.keys(all);
      for (let i = 0; i < keys.length; i++) {
        const key = keys[i];
        if (key.startsWith('form_')) {
          const json = await WidgetConfigStore.prefs.get(key, '') as string;
          const config = decodeWidgetConfig(json);
          if (config !== null) {
            configs.push(config);
          }
        }
      }
      return configs;
    } catch (e) {
      // 静默处理错误
      return [];
    }
  }
}
