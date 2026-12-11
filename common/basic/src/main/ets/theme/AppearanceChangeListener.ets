/**
 * AppearanceChangeListener — 监听系统深浅色等配置变化
 *
 * 项目中 themeManager.current 从不重新赋值，`@Monitor('tm')` 无法感知深浅色切换。
 * 这里注册 ApplicationContext 的 'environment' 回调，配置真正变化时通知调用方
 * （例如 WebView 页重新注入 HTML 主题色）。
 */
import { common, Configuration, EnvironmentCallback } from '@kit.AbilityKit';

/** 系统配置变化回调：onConfigurationUpdated 只带 Configuration，这里只暴露「有变化」 */
class AppearanceEnvCallback extends EnvironmentCallback {
  private onChanged: () => void;

  constructor(onChanged: () => void) {
    super();
    this.onChanged = onChanged;
  }

  onConfigurationUpdated(_config: Configuration): void {
    this.onChanged();
  }
}

export class AppearanceChangeListener {
  private appCtx: common.ApplicationContext | null = null;
  private callbackId: number = -1;
  private readonly callback: AppearanceEnvCallback;

  constructor(onChanged: () => void) {
    this.callback = new AppearanceEnvCallback(() => { onChanged(); });
  }

  /** 注册监听；重复调用不重复注册，注册失败时保持未注册状态 */
  start(abilityCtx: common.UIAbilityContext): void {
    if (this.callbackId >= 0) {
      return;
    }
    try {
      this.appCtx = abilityCtx.getApplicationContext();
      this.callbackId = this.appCtx.on('environment', this.callback);
    } catch (_e) {
      this.appCtx = null;
      this.callbackId = -1;
    }
  }

  /** 注销监听；调用方离开页面时必须调用，避免回调持有已销毁的组件 */
  stop(): void {
    if (this.appCtx === null || this.callbackId < 0) {
      return;
    }
    const ctx = this.appCtx;
    const id = this.callbackId;
    this.appCtx = null;
    this.callbackId = -1;
    try {
      ctx.off('environment', id).catch((_e: Error | object) => {});
    } catch (_e) {
      // 注销失败时忽略
    }
  }
}
