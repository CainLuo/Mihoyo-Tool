/**
 * StaminaNotificationService.ets — 通知调度核心服务（单例）
 *
 * 使用 reminderAgentManager（@kit.BackgroundTasksKit）注册系统级代理提醒，
 * App 被杀后时间到了系统仍会自动弹出通知。
 *
 * STYLE_A（单角色通知）与 STYLE_B（合并通知）共用同一套调度数据：
 *   读 daily_note → 读游戏设置 → clamp 阈值 → 取消旧提醒 → 计算延迟 → 发布。
 * 两种样式的差异只在最终通知的呈现方式。
 */
import { reminderAgentManager } from '@kit.BackgroundTasksKit';
import { notificationManager } from '@kit.NotificationKit';
import { wantAgent, common } from '@kit.AbilityKit';
import { CoreInitializer, Logger, GameId } from 'core';
import { CoalescingRunner } from './CoalescingRunner';
import { describeError } from './ErrorUtil';
import { StaminaThresholdCalculator } from './StaminaThresholdCalculator';
import { NotificationSettingsStore } from './NotificationSettingsStore';
import { NotificationStateStore } from './NotificationStateStore';
import { StaminaNoteReader } from './StaminaNoteReader';
import { buildNotificationId, MERGED_NOTIFICATION_KEY } from './NotificationIds';
import {
  NotificationStateEntry,
  NotificationStyle,
  GameStaminaConstants,
  GameStaminaResources,
} from '../NotificationModels';
import { WidgetSyncHook } from 'basic';

const TAG: string = 'StaminaNotificationService';
const ABILITY_NAME: string = 'EntryAbility';

/** 单个角色的提醒调度数据（STYLE_A / STYLE_B 共用） */
class StaminaSchedule {
  /** 状态存储 key：{accountId}_{roleUid}_{gameId} */
  key: string = '';
  gameId: GameId = GameId.GENSHIN;
  gameName: string = '';
  /** 优先角色昵称，没有则用账号昵称 */
  displayName: string = '';
  staminaName: string = '';
  server: string = '';
  roleUid: string = '';
  currentStamina: number = 0;
  maxStamina: number = 0;
  /** 调度时的 Recovery_Time 快照（秒） */
  recoveryTimeSnapshot: number = 0;
  threshold: number = 0;
  /** ≤ 0 表示当前已达到阈值，应立即通知 */
  delaySeconds: number = 0;
}

/**
 * 本轮系统代理提醒的缓存。
 *
 * 每轮同步只调一次 getValidReminders()，之后按发布 / 取消本地维护：
 * 原来每个角色都要查一次系统（配额 + 复用判断），角色多时是 O(N) 次 IPC。
 * 同一份数据也用于状态表对账：系统里已不存在的 reminderId 就是孤儿条目。
 */
class ValidReminderCache {
  /** null 表示查询失败：复用判断按「不存在」处理，配额按 0 计（真超限时系统会拒绝发布并记日志） */
  private ids: number[] | null = null;
  /** 因配额已满被跳过的角色 key（本轮结束后统一记一条 warn） */
  readonly skipped: string[] = [];

  static async load(): Promise<ValidReminderCache> {
    const cache = new ValidReminderCache();
    try {
      // getAllValidReminders 带 reminderId（getValidReminders 只有请求体）；count 用 id 数组长度
      const reminders = await reminderAgentManager.getAllValidReminders();
      const ids: number[] = [];
      for (let i = 0; i < reminders.length; i++) {
        ids.push(reminders[i].reminderId);
      }
      cache.ids = ids;
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `getValidReminders failed: ${msg}`);
      cache.ids = null;
    }
    return cache;
  }

  /** 系统里是否仍有该 reminderId；查询失败按「不存在」处理，宁可重建也不要漏提醒 */
  isAlive(reminderId: number): boolean {
    const ids = this.ids;
    return ids !== null && ids.indexOf(reminderId) >= 0;
  }

  /** 当前已注册的提醒数 */
  get used(): number {
    return this.ids === null ? 0 : this.ids.length;
  }

  /** 是否还有配额 */
  hasRoom(): boolean {
    return this.used < GameStaminaConstants.REMINDER_LIMIT;
  }

  /** 记录本轮新发布的提醒 */
  add(reminderId: number): void {
    if (this.ids !== null) {
      this.ids.push(reminderId);
    }
  }

  /** 记录本轮取消掉的提醒（腾出配额） */
  remove(reminderId: number): void {
    if (this.ids !== null) {
      this.ids = this.ids.filter((id: number) => id !== reminderId);
    }
  }

  skip(key: string): void {
    this.skipped.push(key);
  }

  /** 用系统里的存活 id 对账状态表，返回清掉的孤儿条目数 */
  async reconcile(): Promise<number> {
    const ids = this.ids;
    if (ids === null) {
      return 0;
    }
    return NotificationStateStore.getInstance().pruneStaleEntries(ids);
  }
}

export class StaminaNotificationService {
  private static _instance: StaminaNotificationService | null = null;
  private context: common.UIAbilityContext | null = null;

  /**
   * 通知同步的串行化执行器。
   * Home 冷启动 / 按需同步 / 全量同步 / 设置页会重复触发，两轮并发会各自「读旧条目 → 取消 → 发布」，
   * 状态表只留后写的 reminderId，先发布的那条成为孤儿提醒。这里合并并发触发并补跑一轮。
   */
  private readonly syncRunner: CoalescingRunner = new CoalescingRunner(() => this.syncOnce());

  /**
   * 当前应用包名。
   * 从 ability context 读取，避免 uat / mock 包的通知点击后跳到正式包。
   */
  private get bundleName(): string {
    const ctx = this.context;
    return ctx !== null ? ctx.abilityInfo.bundleName : '';
  }

  static getInstance(): StaminaNotificationService {
    if (StaminaNotificationService._instance === null) {
      StaminaNotificationService._instance = new StaminaNotificationService();
    }
    return StaminaNotificationService._instance as StaminaNotificationService;
  }

  async init(context: common.UIAbilityContext): Promise<void> {
    this.context = context;
    await NotificationSettingsStore.getInstance().init(context);
    await NotificationStateStore.getInstance().init(context);
    Logger.info(TAG, 'init done');
  }

  /**
   * 请求通知权限。
   *
   * 优先使用调用方传入的 UIAbilityContext：init() 可能还没执行（core 初始化回调是
   * fire-and-forget），此时用 null 调系统接口会抛错并被当成「用户拒绝权限」提示。
   */
  async requestPermission(context?: common.UIAbilityContext): Promise<boolean> {
    const ctx: common.UIAbilityContext | null = context ?? this.context;
    if (ctx === null) {
      Logger.error(TAG, 'requestPermission: context not initialized');
      return false;
    }
    try {
      await notificationManager.requestEnableNotification(ctx);
      return await this.checkPermission();
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `requestPermission failed: ${msg}`);
      return false;
    }
  }

  async checkPermission(): Promise<boolean> {
    try {
      return await notificationManager.isNotificationEnabled();
    } catch (e) {
      Logger.warn(TAG, `checkPermission failed: ${describeError(e)}`);
      return false;
    }
  }

  /** 获取当前已注册的代理提醒数量 */
  async getReminderCount(): Promise<number> {
    try {
      const reminders = await reminderAgentManager.getValidReminders();
      return reminders.length;
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `getReminderCount failed: ${msg}`);
      return 0;
    }
  }

  /**
   * 便签同步后重新评估通知与 Widget 数据。
   *
   * 并发触发会合并到同一轮，并补跑一轮（见 `CoalescingRunner`）；
   * 所有调用方共享同一 Promise，`await` 返回时本轮与尾随重跑都已完成。
   */
  async onDailyNotesSynced(): Promise<void> {
    if (this.syncRunner.isRunning()) {
      Logger.info(TAG, 'onDailyNotesSynced: run in flight, request trailing rerun');
    }
    return this.syncRunner.run();
  }

  private async syncOnce(): Promise<void> {
    Logger.info(TAG, '[WIDGET_DEBUG] onDailyNotesSynced: start');
    // Widget 数据推送不依赖通知设置，始终执行
    try {
      // 刷新卡片数据并推送（实现见 features/widget/utils/WidgetSyncHandlerImpl）
      await WidgetSyncHook.onDailyNotesSynced(this.context);
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `[WIDGET_DEBUG] onDailyNotesSynced failed: ${msg}`);
    }

    // 通知调度依赖通知设置，检查后执行
    const globalSettings = await NotificationSettingsStore.getInstance().loadGlobal();
    if (!globalSettings.isEnabled) {
      return;
    }
    const hasPermission = await this.checkPermission();
    if (!hasPermission) {
      return;
    }

    // 本轮只查一次系统提醒：先与状态表对账（清掉系统里已不存在的 reminderId），
    // 后续配额与复用判断都读这份内存快照
    const reminders = await ValidReminderCache.load();
    const prunedEntries = await reminders.reconcile();
    if (prunedEntries > 0) {
      Logger.info(TAG, `state reconcile: removed ${prunedEntries} orphan entries`);
    }

    const isMergedStyle = globalSettings.style === NotificationStyle.STYLE_B;
    // 全部已达标角色（合并文案要展示完整列表）
    const mergedSchedules: StaminaSchedule[] = [];
    // 本轮是否有新的阈值跨越（没有则跳过发布，避免重复响铃）
    let hasNewCrossing = false;

    try {
      const accounts = await CoreInitializer.bbsRepository.getAllAccounts();
      for (const account of accounts) {
        const roles = await CoreInitializer.bbsRepository.getGameRoles(account.uid);
        const accountNickname = account.nickname.length > 0 ? account.nickname : account.username;

        for (const role of roles) {
          const schedule = await this.resolveSchedule(
            account.uid, accountNickname, role.roleId, role.gameId,
            role.nickname, role.server, reminders,
          );
          if (schedule === null) {
            continue;
          }

          if (isMergedStyle) {
            if (schedule.delaySeconds <= 0) {
              // 已到达阈值：合并列表保留全部达标角色，但有新跨越时才发布
              mergedSchedules.push(schedule);
              if (await this.shouldPublishImmediate(schedule)) {
                hasNewCrossing = true;
              }
            } else {
              // 未到达阈值：清除去重标记，下次跨越阈值时重新通知
              await this.clearNotifyMarker(schedule.key);
              // 发布代理提醒，到期后触发合并通知
              await this.publishTimerReminder(
                schedule,
                this.getResourceStringFormat(
                  'notification_content_merged_timer_body',
                  [schedule.staminaName, schedule.threshold, schedule.maxStamina],
                  `${schedule.staminaName} reached threshold ${schedule.threshold}/${schedule.maxStamina}`,
                ),
                reminders,
              );
            }
          } else {
            await this.dispatchImmediateOrTimer(schedule, reminders);
          }
        }
      }

      // 配额已满时逐条只记 warn 很难定位影响范围，这里汇总一次
      if (reminders.skipped.length > 0) {
        Logger.warn(
          TAG,
          `reminder limit reached (${reminders.used}/${GameStaminaConstants.REMINDER_LIMIT}), ` +
          `skipped ${reminders.skipped.length} roles: ${reminders.skipped.join(', ')}`,
        );
      }

      // STYLE_B：有新跨越时发布合并通知（内容包含全部达标角色）
      if (isMergedStyle && mergedSchedules.length > 0) {
        if (hasNewCrossing) {
          await this.publishMergedNotification(mergedSchedules);
        } else {
          Logger.info(
            TAG,
            `skip merged notification: ${mergedSchedules.length} roles already notified at current threshold`,
          );
        }
      }
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `onDailyNotesSynced failed: ${msg}`);
    }
  }

  async cancelAll(): Promise<void> {
    // 先取消系统代理提醒，阻止后续继续触发；再清空已发布到通知栏的即时通知
    try {
      await reminderAgentManager.cancelAllReminders();
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `cancelAll: cancelAllReminders failed: ${msg}`);
    }
    try {
      await notificationManager.cancelAll();
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `cancelAll: notificationManager.cancelAll failed: ${msg}`);
    }
    // 清除本地状态（去重标记 / 提醒条目）
    try {
      await NotificationStateStore.getInstance().clear();
      Logger.info(TAG, 'cancelAll done');
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `cancelAll: clear state failed: ${msg}`);
    }
  }

  /**
   * 取消该账号该游戏的提醒与状态。
   *
   * @param cancelPublished 是否同时撤回已发布到通知栏的即时通知。
   *   用户关闭该游戏通知时传 true；调整阈值时传 false——阈值变化只需重建提醒，
   *   已弹出的通知内容（当前/上限）并未过期，不应跟着消失。
   */
  async cancelByAccountGame(accountId: string, gameId: GameId, cancelPublished: boolean = false): Promise<void> {
    try {
      const roles = await CoreInitializer.bbsRepository.getGameRoles(accountId);
      for (const role of roles) {
        if (role.gameId !== gameId) {
          continue;
        }
        const key = `${accountId}_${role.roleId}_${gameId}`;
        if (cancelPublished) {
          // 撤回已发布的即时通知（STYLE_A 单角色通知）
          await this.cancelPublishedNotification(key);
        }
        await this.cancelExistingReminder(key);
        // 用户主动关闭该游戏的通知：一并清除去重标记，重新开启后仍能收到一次提醒
        await NotificationStateStore.getInstance().clearNotifyMarker(key);
      }
      if (cancelPublished) {
        // 合并通知包含该游戏角色，一并撤回；其余游戏在下一次阈值跨越时重建
        await this.cancelMergedNotification();
      }
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `cancelByAccountGame failed: ${msg}`);
    }
  }

  /**
   * 删除账号后调用：取消该账号所有角色的提醒与已发布通知，并清空状态表里的残留 key。
   *
   * 不依赖 DB：调用时账号行可能已删除，key 从状态表按账号前缀反查。
   */
  async cancelByAccount(accountId: string): Promise<void> {
    if (accountId.length === 0) {
      return;
    }
    try {
      const keys = await NotificationStateStore.getInstance().getKeysForAccount(accountId);
      for (const key of keys) {
        await this.cancelPublishedNotification(key);
        await this.cancelExistingReminder(key);
        // removeEntry 清 _rid/_rt/_th/_at/_nth/_nat；再调一次兜住只有标记没有提醒的残留
        await NotificationStateStore.getInstance().removeEntry(key);
      }
      // 合并通知可能含该账号角色，一并撤回；其余游戏在下一次阈值跨越时重建
      await this.cancelMergedNotification();
      Logger.info(TAG, `cancelByAccount done: ${accountId}, keys=${keys.length}`);
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `cancelByAccount failed for ${accountId}: ${msg}`);
    }
  }

  /** 撤回单个 key 已发布到通知栏的即时通知 */
  private async cancelPublishedNotification(key: string): Promise<void> {
    try {
      await notificationManager.cancel(buildNotificationId(key));
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `cancelPublishedNotification failed for ${key}: ${msg}`);
    }
  }

  /** 撤回 STYLE_B 合并通知 */
  private async cancelMergedNotification(): Promise<void> {
    try {
      await notificationManager.cancel(buildNotificationId(MERGED_NOTIFICATION_KEY));
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `cancelMergedNotification failed: ${msg}`);
    }
  }

  // ─── 调度数据 ────────────────────────────────────────────────

  /**
   * 组装单个角色的调度数据（两种样式共用）。
   * 返回 null 表示无需通知（无 daily_note、游戏开关关闭）。
   */
  private async resolveSchedule(
    accountId: string,
    accountNickname: string,
    roleUid: string,
    gameId: GameId,
    roleNickname: string,
    server: string,
    reminders: ValidReminderCache,
  ): Promise<StaminaSchedule | null> {
    const snapshot = await StaminaNoteReader.read(accountId, roleUid, gameId);
    if (snapshot === null) {
      return null;
    }

    // 服务层需要 fallback 上限，避免 DB 无数据时无法计算阈值
    const maxStamina = snapshot.maxStamina > 0
      ? snapshot.maxStamina
      : GameStaminaConstants.getFallbackMax(gameId);

    // 传入 maxStamina，首次使用时默认阈值 = maxStamina × 80%
    const gameSetting = await NotificationSettingsStore.getInstance().loadGameSetting(accountId, gameId, maxStamina);
    if (!gameSetting.isEnabled) {
      return null;
    }
    const threshold = StaminaThresholdCalculator.clampThreshold(gameSetting.threshold, maxStamina);

    const key = `${accountId}_${roleUid}_${gameId}`;

    const delaySeconds = StaminaThresholdCalculator.adjustDelayForElapsed(
      StaminaThresholdCalculator.calcDelaySeconds(
        snapshot.recoveryTime, threshold, maxStamina, GameStaminaConstants.getSecondsPerUnit(gameId),
      ),
      snapshot.updateTime,
      Math.floor(Date.now() / 1000),
    );

    // 数据没变且系统里提醒仍在：复用已有提醒，避免每次同步都取消重建（系统通知列表抖动）
    const existingEntry = await NotificationStateStore.getInstance().getEntry(key);
    if (existingEntry !== null) {
      const alive = reminders.isAlive(existingEntry.reminderId);
      if (StaminaThresholdCalculator.canReuseReminder(
        existingEntry.recoveryTimeSnapshot, snapshot.recoveryTime,
        existingEntry.threshold, threshold,
        delaySeconds, alive,
      )) {
        Logger.info(TAG, `resolveSchedule: reuse existing reminder for ${key}`);
        return null;
      }
    }
    await this.cancelExistingReminder(key, reminders);

    const schedule = new StaminaSchedule();
    schedule.key = key;
    schedule.gameId = gameId;
    schedule.gameName = this.getGameName(gameId);
    schedule.displayName = roleNickname.length > 0 ? roleNickname : accountNickname;
    schedule.staminaName = this.getStaminaName(gameId);
    schedule.server = server;
    schedule.roleUid = roleUid;
    schedule.currentStamina = snapshot.currentStamina;
    schedule.maxStamina = maxStamina;
    schedule.recoveryTimeSnapshot = snapshot.recoveryTime;
    schedule.threshold = threshold;
    schedule.delaySeconds = delaySeconds;
    return schedule;
  }

  /** 取消该 key 已注册的旧提醒并清除状态 */
  private async cancelExistingReminder(
    key: string,
    reminders: ValidReminderCache | null = null,
  ): Promise<void> {
    const existingEntry = await NotificationStateStore.getInstance().getEntry(key);
    if (existingEntry !== null && existingEntry.reminderId >= 0) {
      try {
        await reminderAgentManager.cancelReminder(existingEntry.reminderId);
        // 腾出来的槽位本轮可以继续用（同步轮内传入缓存，单点取消不传）
        if (reminders !== null) {
          reminders.remove(existingEntry.reminderId);
        }
      } catch (e) {
        const msg = describeError(e);
        Logger.warn(TAG, `cancelReminder failed for ${key}: ${msg}`);
      }
      await NotificationStateStore.getInstance().removeEntry(key);
    }
  }

  /** STYLE_A：已达标立即通知，否则注册代理提醒 */
  private async dispatchImmediateOrTimer(
    schedule: StaminaSchedule,
    reminders: ValidReminderCache,
  ): Promise<void> {
    Logger.info(
      TAG,
      `checkAndSchedule: ${schedule.gameId}/${schedule.roleUid} ` +
      `recoveryTime=${schedule.recoveryTimeSnapshot} threshold=${schedule.threshold} ` +
      `maxStamina=${schedule.maxStamina} delaySeconds=${schedule.delaySeconds}`,
    );

    const body = this.getResourceStringFormat(
      'notification_content_body_style_a',
      [schedule.staminaName, schedule.currentStamina, schedule.maxStamina],
      `${schedule.staminaName} reached ${schedule.currentStamina}/${schedule.maxStamina}`,
    );
    if (schedule.delaySeconds <= 0) {
      if (!await this.shouldPublishImmediate(schedule)) {
        Logger.info(
          TAG,
          `skip immediate notification (already notified at threshold ${schedule.threshold}): ${schedule.key}`,
        );
        return;
      }
      const title = this.getResourceStringFormat(
        'notification_content_title_style_a',
        [schedule.gameName, schedule.displayName],
        `${schedule.gameName} · ${schedule.displayName}`,
      );
      const sub = this.getResourceStringFormat(
        'notification_content_sub_style_a',
        [schedule.server, schedule.roleUid],
        `${schedule.server} · UID ${schedule.roleUid}`,
      );
      await this.publishImmediateNotification(schedule, title, body, sub);
    } else {
      // 体力回落到阈值以下：清除去重标记，下次跨越阈值时重新通知
      await this.clearNotifyMarker(schedule.key);
      await this.publishTimerReminder(schedule, body, reminders);
    }
  }

  /**
   * 判断是否应发布即时通知（阈值跨越去重）。
   * 体力仍在阈值上且阈值未变时跳过，避免每次同步都重复响铃。
   */
  private async shouldPublishImmediate(schedule: StaminaSchedule): Promise<boolean> {
    const marker = await NotificationStateStore.getInstance().getNotifyMarker(schedule.key);
    const notifiedThreshold = marker === null ? -1 : marker.threshold;
    return StaminaThresholdCalculator.shouldNotifyImmediate(
      schedule.delaySeconds, notifiedThreshold, schedule.threshold,
    );
  }

  /** 仅在存在标记时才写 preferences，避免每次同步都 flush */
  private async clearNotifyMarker(key: string): Promise<void> {
    const marker = await NotificationStateStore.getInstance().getNotifyMarker(key);
    if (marker === null) {
      return;
    }
    await NotificationStateStore.getInstance().clearNotifyMarker(key);
  }

  // ─── 通知发布 ────────────────────────────────────────────────

  /**
   * STYLE_B：发布合并的多行文本通知
   *
   * 收集所有角色的通知数据，合并为一条多行文本通知。
   * 每个角色一行，格式："游戏名 · 昵称：体力名 120/200"
   */
  private async publishMergedNotification(schedules: StaminaSchedule[]): Promise<void> {
    if (schedules.length === 0) {
      return;
    }

    try {
      const lines: string[] = [];
      for (const schedule of schedules) {
        lines.push(this.getResourceStringFormat(
          'notification_content_merged_line',
          [schedule.gameName, schedule.displayName, schedule.staminaName,
            schedule.currentStamina, schedule.maxStamina],
          `${schedule.gameName} · ${schedule.displayName}: ` +
          `${schedule.staminaName} ${schedule.currentStamina}/${schedule.maxStamina}`,
        ));
      }
      const mergedTitle = this.getResourceString('notification_content_merged_title', 'Stamina Reminder');
      const mergedText = this.getResourceStringFormat(
        'notification_content_merged_text', [schedules.length],
        `${schedules.length} roles reached the stamina threshold`,
      );
      const mergedBrief = this.getResourceStringFormat(
        'notification_content_merged_brief', [schedules.length],
        `${schedules.length} roles`,
      );
      // 使用固定 ID 发布合并通知
      const notifId = buildNotificationId(MERGED_NOTIFICATION_KEY);
      const wa = await wantAgent.getWantAgent(this.createNotificationWantAgentInfo(notifId));

      const multiLineContent: notificationManager.NotificationMultiLineContent = {
        title: mergedTitle,
        text: mergedText,
        briefText: mergedBrief,
        longTitle: mergedTitle,
        lines: lines,
      };
      const content: notificationManager.NotificationContent = {
        notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_MULTILINE,
        multiLine: multiLineContent,
      };
      const request: notificationManager.NotificationRequest = {
        id: notifId,
        content: content,
        wantAgent: wa,
      };
      await notificationManager.publish(request);

      // 记录「已按当前阈值通知」，体力仍在阈值上时后续同步不再重复发布
      for (const schedule of schedules) {
        await NotificationStateStore.getInstance().setNotifyMarker(schedule.key, schedule.threshold);
      }
      Logger.info(TAG, `merged notification sent for ${schedules.length} roles`);
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `publishMergedNotification failed: ${msg}`);
    }
  }

  private async publishImmediateNotification(
    schedule: StaminaSchedule,
    title: string,
    body: string,
    sub: string,
  ): Promise<void> {
    try {
      const notifId = buildNotificationId(schedule.key);
      const wa = await wantAgent.getWantAgent(this.createNotificationWantAgentInfo(notifId));

      const basicContent: notificationManager.NotificationBasicContent = {
        title: title,
        text: body,
        additionalText: sub,
      };
      const content: notificationManager.NotificationContent = {
        notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
        normal: basicContent,
      };
      const request: notificationManager.NotificationRequest = {
        id: notifId,
        content: content,
        wantAgent: wa,
      };
      await notificationManager.publish(request);

      // 记录「已按当前阈值通知」，体力仍在阈值上时后续同步不再重复发布
      await NotificationStateStore.getInstance().setNotifyMarker(schedule.key, schedule.threshold);
      Logger.info(TAG, `immediate notification sent: ${schedule.key}`);
    } catch (e) {
      const msg = describeError(e);
      Logger.warn(TAG, `publishImmediateNotification failed: ${msg}`);
    }
  }

  /**
   * 注册系统级代理提醒（STYLE_A / STYLE_B 共用）。
   * 到期后系统会唤醒 App，App 启动时调用 onDailyNotesSynced() 重新检查。
   */
  private async publishTimerReminder(
    schedule: StaminaSchedule,
    body: string,
    reminders: ValidReminderCache,
  ): Promise<void> {
    try {
      // 配额用本轮快照判断，不再逐角色走一次系统 IPC；跳过的角色在本轮结束时统一记日志
      if (!reminders.hasRoom()) {
        reminders.skip(schedule.key);
        return;
      }

      const notifId = buildNotificationId(schedule.key);
      const reminderWantAgent: reminderAgentManager.WantAgent = {
        pkgName: this.bundleName,
        abilityName: ABILITY_NAME,
      };
      const closeBtn: reminderAgentManager.ActionButton = {
        title: this.getResourceString('notification_content_close_button', 'Close'),
        type: reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_CLOSE,
      };

      const reminder: reminderAgentManager.ReminderRequestTimer = {
        reminderType: reminderAgentManager.ReminderType.REMINDER_TYPE_TIMER,
        triggerTimeInSeconds: schedule.delaySeconds,
        title: `${schedule.gameName} · ${schedule.displayName}`,
        content: body,
        expiredContent: body,
        notificationId: notifId,
        slotType: notificationManager.SlotType.SERVICE_INFORMATION,
        wantAgent: reminderWantAgent,
        actionButton: [closeBtn],
      };

      Logger.info(
        TAG,
        `publishTimerReminder: publishing reminder for ${schedule.key}, ` +
        `delay=${schedule.delaySeconds}s, current count=${reminders.used}`,
      );
      const reminderId = await reminderAgentManager.publishReminder(reminder);
      // 本轮后续角色按新数量判断配额
      reminders.add(reminderId);
      Logger.info(TAG, `publishTimerReminder: SUCCESS, reminderId=${reminderId} for ${schedule.key}`);

      await this.saveState(schedule.key, reminderId, schedule.recoveryTimeSnapshot, schedule.threshold);
    } catch (e) {
      Logger.error(TAG, `publishTimerReminder FAILED for ${schedule.key}: ${describeError(e)}`);
    }
  }

  /** 构建点击通知后启动 App 的 WantAgentInfo */
  private createNotificationWantAgentInfo(notifId: number): wantAgent.WantAgentInfo {
    return {
      wants: [{
        bundleName: this.bundleName,
        abilityName: ABILITY_NAME,
      }],
      operationType: wantAgent.OperationType.START_ABILITY,
      requestCode: notifId,
      wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG],
    };
  }

  /** 写入代理提醒状态（仅 publishTimerReminder 使用；即时通知的状态由 NotifyMarker 记录） */
  private async saveState(
    key: string,
    reminderId: number,
    recoveryTimeSnapshot: number,
    threshold: number,
    scheduledAt: number = Math.floor(Date.now() / 1000),
  ): Promise<void> {
    const stateEntry = new NotificationStateEntry();
    stateEntry.reminderId = reminderId;
    stateEntry.recoveryTimeSnapshot = recoveryTimeSnapshot;
    stateEntry.threshold = threshold;
    stateEntry.scheduledAt = scheduledAt;
    await NotificationStateStore.getInstance().setEntry(key, stateEntry);
  }

  // ─── 文案 ────────────────────────────────────────────────────

  private getStaminaName(gameId: GameId): string {
    return this.getResourceString(
      GameStaminaResources.getStaminaNameKey(gameId),
      GameStaminaResources.getStaminaNameFallback(gameId),
    );
  }

  private getGameName(gameId: GameId): string {
    return this.getResourceString(
      GameStaminaResources.getGameNameKey(gameId),
      GameStaminaResources.getGameNameFallback(gameId),
    );
  }

  /** 取当前语言字符串；context 未初始化或资源缺失时返回 fallback */
  private getResourceString(key: string, fallback: string): string {
    try {
      return this.context?.resourceManager.getStringByNameSync(key) ?? fallback;
    } catch (e) {
      Logger.warn(TAG, `getResourceString failed for ${key}: ${describeError(e)}`);
      return fallback;
    }
  }

  /** 取当前语言字符串并按占位符格式化；context 未初始化或资源缺失时返回 fallback */
  private getResourceStringFormat(key: string, args: (string | number)[], fallback: string): string {
    try {
      return this.context?.resourceManager.getStringByNameSync(key, ...args) ?? fallback;
    } catch (e) {
      Logger.warn(TAG, `getResourceStringFormat failed for ${key}: ${describeError(e)}`);
      return fallback;
    }
  }
}
