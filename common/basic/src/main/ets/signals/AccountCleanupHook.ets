/**
 * AccountCleanupHook — 账号删除后清理关联数据的回调登记点
 *
 * 删账号要同时清掉该账号的代理提醒与卡片配置，但 account 不能直接依赖 widget / notification
 * （会形成模块循环）。由 entry 实现 AccountCleanupHandler，在 EntryAbility.onCreate 注册；
 * account 只调用本类。
 */
import { common } from '@kit.AbilityKit';
import { Logger } from 'core';

const TAG: string = 'AccountCleanupHook';

export interface AccountCleanupHandler {
  /** 数据库已删除该账号后调用：清通知、清卡片配置、重建卡片数据 */
  onAccountDeleted(context: common.UIAbilityContext, accountId: string): Promise<void>;
}

export class AccountCleanupHook {
  private static handler: AccountCleanupHandler | null = null;

  /** 由 EntryAbility.onCreate 注册实现 */
  static register(handler: AccountCleanupHandler): void {
    AccountCleanupHook.handler = handler;
  }

  /**
   * 清理失败不能影响账号删除本身：异常在这里吞掉并记日志。
   */
  static async onAccountDeleted(context: common.UIAbilityContext, accountId: string): Promise<void> {
    if (AccountCleanupHook.handler === null) {
      Logger.warn(TAG, 'onAccountDeleted skipped: no handler registered');
      return;
    }
    try {
      await AccountCleanupHook.handler.onAccountDeleted(context, accountId);
    } catch (e) {
      const msg = e instanceof Error ? e.message : `${e}`;
      Logger.warn(TAG, `onAccountDeleted failed for ${accountId}: ${msg}`);
    }
  }
}
