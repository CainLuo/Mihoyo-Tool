/**
 * NotificationIds.ets — 通知 ID 计算（纯函数，无系统 Kit 依赖）
 *
 * 发布与撤回必须使用同一个 ID，抽成独立文件便于单测覆盖。
 * 通知粒度：账号 × 角色 × 事件类型；体力事件的 key 为 {accountId}_{roleUid}_{gameId}，
 * 后续新增事件类型可在 key 后追加后缀（如 `#expedition`）复用同一函数。
 *
 * 注意：通知 ID 不占用 reminderAgentManager 的 30 条代理提醒槽位，
 * 同一 ID 再次 publish 是「覆盖更新」而不是新增一条。
 */

/** STYLE_B 合并通知的固定 key */
export const MERGED_NOTIFICATION_KEY: string = 'merged_stamina_notification';

/** 由业务 key 计算通知 ID，范围 [10000, 109999] */
export function buildNotificationId(key: string): number {
  let hash = 0;
  for (let i = 0; i < key.length; i++) {
    hash = (hash * 31 + key.charCodeAt(i)) & 0x7fffffff;
  }
  return (hash % 100000) + 10000;
}
