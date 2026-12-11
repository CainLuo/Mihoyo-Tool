/**
 * AccountDetailViewModel.ets — 账号详情页 ViewModel
 */
import { CoreInitializer, Logger } from 'core';
import { CookieExpiredSignal, AccountSignal, AccountCleanupHook } from 'basic';
import { DeviceFpCenter } from 'verification';
import { common } from '@kit.AbilityKit';

const TAG: string = 'AccountDetailViewModel';

/** 刷新 Cookie 结果 */
export enum RefreshCookieResult {
  NONE = '',
  SUCCESS = 'success',
  FAILED = 'failed',
}

@ObservedV2
export class AccountDetailViewModel {

  /** 删除成功信号，View 层监听后执行 pop */
  @Trace isDeleted: boolean = false;
  @Trace errorMsg: string = '';
  /** 是否正在刷新 Cookie */
  @Trace isRefreshingCookie: boolean = false;
  /** 刷新 Cookie 结果信号，View 层监听后提示 */
  @Trace refreshCookieResult: RefreshCookieResult = RefreshCookieResult.NONE;
  /** 是否正在重新生成设备指纹 */
  @Trace isRegeneratingFp: boolean = false;
  /** 重新生成设备指纹结果信号（复用 RefreshCookieResult 的取值），View 层监听后提示 */
  @Trace regenerateFpResult: RefreshCookieResult = RefreshCookieResult.NONE;
  /** 是否正在删除（防止连点并发删除） */
  @Trace isDeleting: boolean = false;

  /**
   * 重新生成设备指纹（与 PizzaHelperUnited「重新生成设备指纹」一致），用于 5003 / 10041。
   * 设备指纹全 App 共用，对所有账号生效；成功后首页 / 角色页会重新同步。
   */
  async regenerateDeviceFp(context: common.UIAbilityContext): Promise<void> {
    if (this.isRegeneratingFp) {
      return;
    }
    this.isRegeneratingFp = true;
    try {
      await DeviceFpCenter.regenerate(context);
      this.regenerateFpResult = RefreshCookieResult.SUCCESS;
    } catch (error) {
      const msg = error instanceof Error ? error.message : `${error}`;
      Logger.error(TAG, `regenerateDeviceFp failed: ${msg}`);
      this.regenerateFpResult = RefreshCookieResult.FAILED;
    } finally {
      this.isRegeneratingFp = false;
    }
  }

  /**
   * 刷新 Cookie：用 stoken 重新获取 ltoken / cookie_token 并写回 DB（BBSRepository.refreshCookieIfNeeded，
   * 流程与 TeyvatGuide tc-userBadge refreshUser 一致）。成功后移除过期标记并通知各页面重新加载。
   * stoken 不存在或也已失效时会失败，需要重新登录。
   */
  async refreshCookie(username: string): Promise<void> {
    if (this.isRefreshingCookie) {
      return;
    }
    this.isRefreshingCookie = true;
    try {
      const account = await CoreInitializer.bbsRepository.getAccountByUsername(username);
      if (account === null) {
        throw new Error(`account not found: ${username}`);
      }
      await CoreInitializer.bbsRepository.refreshCookieIfNeeded(username, account.cookie);
      Logger.info(TAG, `refreshCookie success: ${username}`);
      CookieExpiredSignal.getInstance().clearExpired(username);
      AccountSignal.getInstance().notify();
      this.refreshCookieResult = RefreshCookieResult.SUCCESS;
    } catch (error) {
      const msg = error instanceof Error ? error.message : `${error}`;
      Logger.error(TAG, `refreshCookie failed: ${username}: ${msg}`);
      this.refreshCookieResult = RefreshCookieResult.FAILED;
    } finally {
      this.isRefreshingCookie = false;
    }
  }

  /**
   * 删除账号：先删 DB，再清该账号的代理提醒与卡片配置（由 entry 注册的 Hook 实现）。
   * 清理失败只记日志，不影响删除结果；删除过程中忽略重复点击。
   *
   * @param username 用于清掉 Cookie 过期标记。账号删除后若仍留在过期名单里，
   *   MainPage 的过期弹框会对一个不存在的账号再弹一次，点「重新登录」后也进不去。
   */
  async deleteAccount(
    accountId: string,
    context: common.UIAbilityContext,
    username: string = '',
  ): Promise<void> {
    if (this.isDeleting) {
      return;
    }
    this.isDeleting = true;
    try {
      await CoreInitializer.bbsRepository.deleteAccount(accountId);
      Logger.info(TAG, `account deleted: ${accountId}`);
      if (username.length > 0) {
        CookieExpiredSignal.getInstance().clearExpired(username);
      }
      await AccountCleanupHook.onAccountDeleted(context, accountId);
      this.isDeleted = true;
    } catch (error) {
      const msg = error instanceof Error ? error.message : `${error}`;
      Logger.error(TAG, `deleteAccount failed: ${msg}`);
      this.errorMsg = msg;
    } finally {
      this.isDeleting = false;
    }
  }
}
