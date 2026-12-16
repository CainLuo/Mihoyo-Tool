/**
 * MyViewModel.ets — 我的页面 ViewModel
 *
 * 从 Repository 读取账号和角色数据（只读 DB，不做网络补充）。
 * 同时管理 About Section 的日志导出和缓存清理逻辑。
 */
import { ApiLogSystem, CoreInitializer, LogExporter, Logger, LogFileManager, RoleStatItem } from 'core';
import { bundleManager, common, ConfigurationConstant } from '@kit.AbilityKit';
import { MyAccountVM, MyGameRoleVM, GameStatItem } from '../model/MyModels';
import { getServerDisplayName, getGameName, getGameColor, getGameLogo, ViewState, showFeedback, FeedbackType, themeManager } from 'basic';
import { AppearanceManager } from 'settings';

const TAG: string = 'MyViewModel';

@ObservedV2
export class MyViewModel {
  @Trace viewState: ViewState = ViewState.LOADING;
  @Trace accounts: MyAccountVM[] = [];
  /** 日志文件大小（格式化后的字符串，如 '1.2 MB'） */
  @Trace logSize: string = '0 KB';

  /** 当前缓存的主题模式（首帧渲染用，避免闪烁） */
  static getCachedThemeMode(): number {
    return AppearanceManager.getCachedColorMode();
  }

  /** 读取已保存的主题模式；读取失败回落到「跟随系统」 */
  async loadSavedColorMode(ctx: common.UIAbilityContext): Promise<number> {
    try {
      return await AppearanceManager.getSavedColorMode(ctx);
    } catch (_e) {
      return ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
    }
  }

  private static describeError(e: Error | object): string {
    return e instanceof Error ? e.message : `${e}`;
  }

  /** 刷新日志文件大小显示 */
  refreshLogSize(): void {
    ApiLogSystem.getInstance().getFileManager().getTotalLogSize()
      .then((bytes: number) => {
        this.logSize = LogFileManager.formatSize(bytes);
      })
      .catch((e: Error | object) => {
        // 读取失败保留上一次显示值，避免误报为 0
        Logger.warning(TAG, `refreshLogSize failed: ${MyViewModel.describeError(e)}`);
      });
  }

  /** 导出日志文件 */
  exportLogs(uiCtx: UIContext): void {
    const ctx = uiCtx.getHostContext() as common.UIAbilityContext;
    // HAR 的 BuildProfile 没有 VERSION_NAME，改为运行时读取本应用版本号
    const versionName = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT).versionName;
    LogExporter.export(ctx, versionName ?? '1.0.0')
      .catch((_e: Error | object) => {
        showFeedback(uiCtx, FeedbackType.ERROR, $r('app.string.my_export_logs_failed'));
      });
  }

  /** 清理缓存（弹确认框后删除日志） */
  clearCache(uiCtx: UIContext): void {
    uiCtx.getPromptAction().showDialog({
      title: $r('app.string.my_clear_cache_confirm_title'),
      message: $r('app.string.my_clear_cache_confirm_msg'),
      buttons: [
        { text: $r('app.string.dialog_cancel'), color: themeManager.current.colorTextSecondary },
        { text: $r('app.string.dialog_confirm'), color: themeManager.current.colorDanger },
      ],
    }).then((result) => {
      if (result.index !== 1) { return; }
      ApiLogSystem.getInstance().getFileManager().deleteAllLogs()
        .then((deleteResult) => {
          if (deleteResult.failedCount > 0) {
            Logger.warning(TAG, `deleteAllLogs partial failure: ${deleteResult.failedCount} failed`);
            this.refreshLogSize();
            showFeedback(uiCtx, FeedbackType.ERROR,
              $r('app.string.my_clear_cache_failed', deleteResult.failedCount));
          } else {
            this.logSize = '0 B';
            const freed = LogFileManager.formatSize(deleteResult.freedBytes);
            showFeedback(uiCtx, FeedbackType.SUCCESS,
              $r('app.string.my_clear_cache_success', freed));
          }
        })
        .catch((e: Error | object) => {
          Logger.error(TAG, `deleteAllLogs failed: ${MyViewModel.describeError(e)}`);
          this.refreshLogSize();
          showFeedback(uiCtx, FeedbackType.ERROR, $r('app.string.my_clear_cache_error'));
        });
    }).catch((e: Error | object) => {
      Logger.error(TAG, `showDialog failed: ${MyViewModel.describeError(e)}`);
    });
  }

  async loadAccounts(): Promise<void> {
    try {
      const accountRows = await CoreInitializer.bbsRepository.getAllAccounts();
      const vms: MyAccountVM[] = [];
      for (let ai = 0; ai < accountRows.length; ai++) {
        const row = accountRows[ai];
        // 只读取 DB 数据，不做任何写操作（写操作在登录时完成）
        const roles = await CoreInitializer.bbsRepository.getGameRoles(row.uid);
        const roleVMs: MyGameRoleVM[] = [];
        for (let ri = 0; ri < roles.length; ri++) {
          const r = roles[ri];
          const rawStats = RoleStatItem.parseAll(r.statsJson);
          const stats: GameStatItem[] = [];
          for (let i = 0; i < rawStats.length; i++) {
            stats[stats.length] = new GameStatItem(rawStats[i].name, rawStats[i].value);
          }
          roleVMs[roleVMs.length] = new MyGameRoleVM(
            r.gameId, getGameName(r.gameId), getGameColor(r.gameId),
            r.roleId, r.nickname, getServerDisplayName(r.server, r.gameId) ?? r.server,
            r.level, r.bgImageUrl, stats, getGameLogo(r.gameId)
          );
        }
        vms[vms.length] = new MyAccountVM(row.uid, row.username, roleVMs, row.nickname, row.avatarUrl, row.uid);
      }
      this.accounts = vms;
      this.viewState = vms.length > 0 ? ViewState.DATA : ViewState.EMPTY;
    } catch (error) {
      const msg = error instanceof Error ? error.message : `${error}`;
      Logger.error(TAG, `loadAccounts failed: ${msg}`);
      this.viewState = ViewState.EMPTY;
    }
  }
}
