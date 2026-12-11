/**
 * AccountCleanupHandlerImpl — AccountCleanupHook 的实现
 *
 * 由 EntryAbility.onCreate 注册。删账号后依次做三件事：
 *   1. 取消该账号的代理提醒与已发布通知，清掉状态表里的残留 key；
 *   2. 清掉卡片配置（表单配置 + 各尺寸预配置）里指向该账号的 slot；
 *   3. 重建卡片数据并推送，让桌面卡片回落到剩余账号或空态。
 *
 * 每一步单独 try/catch：一步失败不影响其余步骤，账号删除本身不受影响。
 */
import { common } from '@kit.AbilityKit';
import { Logger } from 'core';
import { AccountCleanupHandler, WidgetSyncHook } from 'basic';
import { StaminaNotificationService } from 'notification';
import { WidgetConfigStore, WidgetDataStoreManager } from 'widget';

const TAG: string = 'AccountCleanupHandlerImpl';

export class AccountCleanupHandlerImpl implements AccountCleanupHandler {
  async onAccountDeleted(context: common.UIAbilityContext, accountId: string): Promise<void> {
    try {
      await StaminaNotificationService.getInstance().cancelByAccount(accountId);
    } catch (e) {
      const msg = e instanceof Error ? e.message : `${e}`;
      Logger.warning(TAG, `cancelByAccount failed for ${accountId}: ${msg}`);
    }

    try {
      await WidgetConfigStore.init(context);
      const changedForms = await WidgetConfigStore.removeSlotsByAccount(accountId);
      await WidgetDataStoreManager.init(context);
      const store = await WidgetDataStoreManager.load();
      const removedPresetSlots = store.removePresetSlotsByAccount(accountId);
      if (removedPresetSlots > 0) {
        await WidgetDataStoreManager.save(store);
      }
      Logger.info(
        TAG,
        `widget cleanup for ${accountId}: forms=${changedForms}, presetSlots=${removedPresetSlots}`,
      );
    } catch (e) {
      const msg = e instanceof Error ? e.message : `${e}`;
      Logger.warning(TAG, `widget cleanup failed for ${accountId}: ${msg}`);
    }

    // 数据库里该账号已删除，重建数据并推送；卡片会回落到剩余账号或显示空态
    await WidgetSyncHook.onDailyNotesSynced(context);
  }
}
