/**
 * NotificationSettingsStore.ets — 通知设置持久化（preferences）
 */
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Logger, GameId } from 'core';
import { BusinessError } from '@kit.BasicServicesKit';
import { NotificationSettings, NotificationStyle, GameNotificationSetting, GameStaminaConstants } from '../NotificationModels';

const TAG: string = 'NotificationSettingsStore';
const STORE_NAME: string = 'notification_settings';
const KEY_ENABLED: string = 'enabled';
const KEY_STYLE: string = 'style';
const KEY_GAME_PREFIX: string = 'game_';

/** 把 catch 到的异常转成日志文本：BusinessError 带上 code，其他异常 code 记 -1 */
function describeError(e: Object): string {
  const err = e as BusinessError;
  const code: number = err !== undefined && err.code !== undefined ? err.code : -1;
  const msg: string = e instanceof Error ? e.message : `${e}`;
  return `code=${code} msg=${msg}`;
}

/** 游戏通知设置的存储 key：{accountId}_{gameId}（带 game_ 前缀） */
export function buildGameSettingKey(accountId: string, gameId: GameId): string {
  return `${KEY_GAME_PREFIX}${accountId}_${gameId}`;
}

/** 阈值：有真实上限时取 80%，否则用游戏常量 fallback */
export function resolveThreshold(gameId: GameId, maxStamina: number): number {
  if (maxStamina > 0) {
    return Math.floor(maxStamina * 0.8);
  }
  return defaultThresholdForGame(gameId);
}

/** 只保留已知的通知样式，其余回落 STYLE_A */
export function normalizeNotificationStyle(styleStr: string): NotificationStyle {
  return styleStr === NotificationStyle.STYLE_B ? NotificationStyle.STYLE_B : NotificationStyle.STYLE_A;
}

function defaultThresholdForGame(gameId: GameId): number {
  if (gameId === GameId.GENSHIN) {
    return GameStaminaConstants.GENSHIN_DEFAULT_THRESHOLD;
  }
  if (gameId === GameId.STARRAIL) {
    return GameStaminaConstants.STARRAIL_DEFAULT_THRESHOLD;
  }
  if (gameId === GameId.ZZZ) {
    return GameStaminaConstants.ZZZ_DEFAULT_THRESHOLD;
  }
  return 0;
}

export class NotificationSettingsStore {
  private static _instance: NotificationSettingsStore | null = null;
  private pref: preferences.Preferences | null = null;

  static getInstance(): NotificationSettingsStore {
    if (NotificationSettingsStore._instance === null) {
      NotificationSettingsStore._instance = new NotificationSettingsStore();
    }
    return NotificationSettingsStore._instance as NotificationSettingsStore;
  }

  async init(context: common.UIAbilityContext): Promise<void> {
    try {
      this.pref = await preferences.getPreferences(context, STORE_NAME);
    } catch (e) {
      const msg = describeError(e);
      Logger.error(TAG, `init failed: ${msg}`);
    }
  }

  async loadGlobal(): Promise<NotificationSettings> {
    const s = new NotificationSettings();
    if (this.pref === null) {
      Logger.error(TAG, 'loadGlobal: preferences not initialized');
      return s;
    }
    try {
      s.isEnabled = (await this.pref.get(KEY_ENABLED, false)) as boolean;
      const styleStr = (await this.pref.get(KEY_STYLE, NotificationStyle.STYLE_A)) as string;
      s.style = normalizeNotificationStyle(styleStr);
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `loadGlobal failed: ${msg}`);
    }
    return s;
  }

  async saveGlobal(settings: NotificationSettings): Promise<void> {
    if (this.pref === null) {
      Logger.warn(TAG, 'saveGlobal: preferences not initialized');
      return;
    }
    try {
      await this.pref.put(KEY_ENABLED, settings.isEnabled);
      await this.pref.put(KEY_STYLE, settings.style);
      await this.pref.flush();
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `saveGlobal failed: ${msg}`);
    }
  }

  /** key 格式："{accountId}_{gameId}" */
  async loadGameSetting(accountId: string, gameId: GameId, maxStamina: number = 0): Promise<GameNotificationSetting> {
    const s = new GameNotificationSetting();
    // 默认阈值：如果有实际 maxStamina 就用 80%，否则用 fallback 常量
    s.threshold = resolveThreshold(gameId, maxStamina);
    if (this.pref === null) {
      Logger.error(TAG, 'loadGameSetting: preferences not initialized');
      return s;
    }
    try {
      const key = buildGameSettingKey(accountId, gameId);
      const enabledKey = `${key}_enabled`;
      const thresholdKey = `${key}_threshold`;
      s.isEnabled = (await this.pref.get(enabledKey, true)) as boolean;
      s.threshold = (await this.pref.get(thresholdKey, s.threshold)) as number;
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `loadGameSetting failed: ${msg}`);
    }
    return s;
  }

  async saveGameSetting(accountId: string, gameId: GameId, setting: GameNotificationSetting): Promise<void> {
    if (this.pref === null) {
      Logger.warn(TAG, 'saveGameSetting: preferences not initialized');
      return;
    }
    try {
      const key = buildGameSettingKey(accountId, gameId);
      await this.pref.put(`${key}_enabled`, setting.isEnabled);
      await this.pref.put(`${key}_threshold`, setting.threshold);
      await this.pref.flush();
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `saveGameSetting failed: ${msg}`);
    }
  }

}
