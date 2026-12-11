# 新功能接力文档

> **状态**：队列 2 项，均未开工（2026-12-10）
> **用途**：后续所有新功能先写进本文件，再按这里的顺序接力实现。
> **【已核对代码一致性】** 第 2 节每项能力的「现状」均按当前仓库代码核对（文件与行号在文中），不是计划描述。
> **配套文档**：[`HANDOFF-next-steps.md`](./HANDOFF-next-steps.md)（重构交接）、[`refactor-completion-audit.md`](./refactor-completion-audit.md)（缺口表）、[`device-regression-checklist.md`](./device-regression-checklist.md)（真机回归）

---

## 0. 接力规则

1. 新需求先加到第 1 节队列，写清目标与依赖，再开工。
2. 每个功能单独一节（第 2 节），必须写：现状、数据来源、方案、待拍板、验收。
3. 做完后在本节标「已完成 + 提交号」，并移到第 3 节。
4. 代码缺陷修复（例如「删账号后卡片 slot 残留」）**不放这里**，它属 bug 清单，见 §4。

---

## 1. 队列

| # | 功能 | 状态 | 依赖 / 阻塞 | 说明 |
| --- | --- | --- | --- | --- |
| NF-01 | 通知事件类型扩展（体力 → 派遣 / 参量质变仪） | 待开始 | 需先定第一批事件类型 | 见 §2.1 |
| NF-02 | 自动签到（大别野 + 三游戏） | 待开始 | 设备指纹 / Geetest；SIGN header 未真机采集 | 见 §2.2 |

---

## 2. 功能明细

### 2.1 NF-01 通知事件类型扩展

**产品口径（已在 `HANDOFF-next-steps.md` §5 确认）**：通知粒度是「账号 × 角色 × 事件类型」。哪个角色的哪个事件好了就发哪条，不合并不同角色 / 不同事件。

**现状（已核对代码）**

| 项 | 现状 | 位置 |
| --- | --- | --- |
| 调度服务 | 只处理体力，没有「事件类型」抽象 | `features/notification/src/main/ets/model/service/StaminaNotificationService.ets`（`syncOnce` / `resolveSchedule`） |
| 数据读取 | 只读体力三字段：`recoveryTime` / `maxStamina` / `currentStamina` | `.../service/StaminaNoteReader.ets`（`StaminaSnapshot`） |
| 派遣数据 | `rawJson` 里已有：原神 `expeditions[].remainedTime` / `status`；星铁 `expeditions[].remainedTime` / `finishTime` | `core/src/main/ets/GenshinKit/parser/GenshinDailyNoteParser.ets:14-28`、`core/src/main/ets/StarRailKit/parser/StarRailDailyNoteParser.ets:8-27` |
| 质变仪数据 | `rawJson` 里已有：`transformer.reached`（是否可用）/ `day` `hour` `minute` `second` | `GenshinDailyNoteParser.ets:20-26` |
| DB 落库 | 只有计数与天数，**没有下次结束时间**：`currentExpeditionNum` / `maxExpeditionNum` / `transformerRecoveryDay` | `core/src/main/ets/GenshinKit/model/GenshinRows.ets:79-88`、`GenshinKit/db/schema.ets:63-72` |
| 通知 ID | 已支持事件后缀，同一角色不同事件 ID 不冲突（测试已覆盖 `#expedition`） | `.../service/NotificationIds.ets`；`features/notification/src/test/StaminaNotificationService.test.ets`（`buildNotificationId` 用例） |
| 代理提醒上限 | 30 条；命中后只写 `Logger.warn` 并 return，不落状态 | `StaminaNotificationService.ets:543-551`、`NotificationModels.ets:105` |

**方案要点（沿用 `HANDOFF` §5 推荐）**

1. 新增事件读取层：按 `gameId` 解析 `rawJson`，返回 `(eventType, nextTriggerTime)` 列表。体力可复用现有 `StaminaNoteReader`，派遣 / 质变仪新写。
2. 每个角色只注册 **1 条**「下一次事件」提醒：取该角色所有事件里最早的一条。
3. 提醒触发后重算：到点的发即时通知，未到点的重新注册下一条。
4. 通知 ID 按事件类型区分；代理提醒槽位不随事件类型增长。
5. 不要做：每个 `(角色, 事件类型)` 各注册一条提醒，会撞 30 条上限。

**待拍板**

| # | 问题 | 建议 |
| --- | --- | --- |
| 1 | 第一批接哪些事件（派遣 / 每日委托 / 质变仪 / 洞天财瓮 / 模拟宇宙） | 先做原神派遣 + 参量质变仪（字段最全） |
| 2 | 设置页是否按事件类型拆开关，或沿用「账号 × 游戏」 | 沿用，减少改动 |
| 3 | STYLE_B（全部角色合并成一条）是否删除 | 与本模型冲突，建议另立产品改动 |
| 4 | 命中 30 条上限时的用户提示（现在静默） | 按「最早事件」方案后槽位≈角色数，仍需提示 |

**验收**

- 单测：事件读取层纯函数（给定 `rawJson` → 触发时间）；每角色取最早事件的挑选逻辑。
- 真机：一个角色体力与派遣先后到点时，收到两条独立通知，各自可撤回；提醒总数 ≤ 角色数。

### 2.2 NF-02 自动签到

**目标**：替用户完成米游社大别野签到与三游戏每日签到，并给出结果反馈。

**现状（已核对代码）**

| 项 | 现状 | 位置 |
| --- | --- | --- |
| API 层 | 已有：大别野签到、游戏签到、签到状态、今日奖励（4 个方法） | `core/src/main/ets/MihoyoKit/api/SignApiService.ets`、`SignApiPath.ets` |
| 仓库层 | 已有：`SignRepository`（不写 DB，封装签到与 Geetest 重试） | `core/src/main/ets/MihoyoKit/repository/SignRepository.ets` |
| 调用方 | **全工程零业务调用**，只在文档里出现 | 全仓检索 `SignRepository` / `SignApiService` 无 `features/`、`entry/` 命中 |
| UI | 无签到页、无签到开关、无结果提示 | — |
| Mock | 签到 fixture 缺失，接口统一返回空成功 | `mock-service/README.md` §签到 Mock |
| 定时能力 | 无（通知用 `reminderAgentManager`，未用于签到） | — |

**待定**

| # | 问题 | 影响 |
| --- | --- | --- |
| 1 | 签到范围：只大别野、只游戏、还是都做 | 决定 UI 与循环结构 |
| 2 | 触发时机：App 启动 / 手动 / 系统定时 | 系统定时需 `reminderAgent` 或后台任务，另有配额与耗电成本 |
| 3 | 多账号多角色：失败一个是否继续 | 结果页设计 |
| 4 | Geetest 触发后如何处理（弹验证 / 跳过 / 下次重试） | 影响成功率 |
| 5 | 是否需要签到记录（DB）与连续天数展示 | 需要新表 |

**已知风险**

- `SIGN` profile 与 `x-rpc-signgame` header 只在静态参考里核对过，运行时未采集（`Documents/Core-Kits-Refactor/API-Baseline.md` §8）。
- `getSignInfo` / `getSignReward` 参数与参考实现不同，目前无调用方所以未暴露（`Documents/Core-Kits-Refactor/Known-Issues.md` D-01）。
- 签到可能触发人机验证（`core/src/main/ets/common/constants/MihoyoRetcode.ets` 的验证码 retcode），需与现有 `verification` 模块对齐。

**验收**

- 单测：签到结果分类（成功 / 已签到 / 需验证 / 网络失败）纯函数。
- 真机：三游戏各签到一次；已签到账号重跑不报错；触发 Geetest 时有明确提示。

---

## 3. 已完成

（暂无）

---

## 4. 非新功能（修复项，不在这里排期）

| 项 | 现状 | 归属 |
| --- | --- | --- |
| ~~删除账号后 `widget_configs` 里指向该账号的 slot 无人清理~~ | ✅ 已修（2026-12-10）：表单配置与各尺寸预配置一起清，清完重建推送 | `AccountCleanupHook` |
| ~~删除账号后通知提醒未取消~~ | ✅ 已修（2026-12-10）：`cancelByAccount` 取消提醒与已发布通知，并清状态表 key | `StaminaNotificationService.cancelByAccount` |
| ~~修改阈值 / 一键满值后只取消提醒、不重新调度~~ | ✅ 已修（2026-12-10）：改完立即 `onDailyNotesSynced()` | `NotificationSettingsViewModel` |
| ~~删账号后仍会弹出该账号的 Cookie 过期弹框~~ | ✅ 已修（2026-12-10）：`deleteAccount` 新增 `username` 参数，删除成功后 `clearExpired` | `AccountDetailViewModel` |
| ~~通知状态表与系统提醒不对账（失效 `reminderId` 残留）~~ | ✅ 已修（2026-12-10）：每轮同步用系统快照做差集清理 | `NotificationStateStore.pruneStaleEntries` |
| ~~每个角色都查一次系统提醒（O(N) 次 IPC）~~ | ✅ 已修（2026-12-10）：`ValidReminderCache` 每轮只查一次 | `StaminaNotificationService` |
| ~~配额命中 30 条时只逐条打日志，看不出影响了哪些角色~~ | ✅ 已修（2026-12-10）：本轮结束汇总一条 warn（含跳过角色 key）；设置页提示仍只在打开时弹 | `StaminaNotificationService` |
| ~~`HomeViewModel.loadData` 无重入保护，`viewState` 会 DATA → LOADING 回跳~~ | ✅ 已修（2026-12-10）：`isLoading` 标记 + 已有数据不置 LOADING | `HomeViewModel` |
| ~~角色详情元素标签背景色硬编码 7 个色值（TODO）~~ | ✅ 已修（2026-12-10）：`TransparentColorCache` 启动时按 `color.json` 元素色 + 15% 透明度生成，随深浅色重算 | `ColorUtil` / `CharDetailLevelAndFetterRow` |
| ~~Cookie 过期弹框会叠加 / 同账号提示被丢弃~~ | ✅ 已修（2026-12-10）：`isCookieDialogShowing` 串行化，关闭后才弹下一个；dedup 挡住时 1 秒后放回队首重试 | `entry/utils/MainDialogArbiter` |
| ~~本地 DB 读失败被当成空态（“没有账号 / 没有材料”，无重试入口）~~ | ✅ 已修（2026-12-10）：工具页 / 角色选择页 / 三游戏材料页改置 `ViewState.ERROR`，共用 `common_load_failed_*` 文案 + 重试 | `ToolsViewModel`、`*MaterialListViewModel`、`MaterialListScaffold` |
| ~~工具页多账号时默认落到第一个账号（该账号没这个游戏角色时显示空列表）~~ | ✅ 已修（2026-12-10）：`entry.accountId` 改为该游戏第一个角色所属账号，`init(gameId, accountId)` 按它选中账号 | `ToolsViewModel`、`MaterialCharacterSelectViewModel` |
| ~~`HomeDataLoader.loadDailyNoteSnapshot` 里 `expeditions.length >= 0` 等恒真判断~~ | ✅ 已修（2026-12-10）：派遣 / 洞天宝钱 / 委托三行改为按接口字段是否存在（`maxExpeditionNum` / `maxHomeCoin` / `totalTaskNum` > 0）决定是否展示 | `HomeDataLoader` |
| ~~`MainDialogArbiter` 重生成设备指纹时 `getHostContext()` 未判空就强转~~ | ✅ 已修（2026-12-10）：新增 `getAbilityContext()` 返回 null 时提示「重新生成失败」，不再把 `undefined` 强转成 context | `entry/utils/MainDialogArbiter` |
| ~~元素背景色取色大小写不匹配~~ | ✅ 已修（2026-12-10）：枚举值是 `'Pyro'`、缓存 key 是 `'pyro'`，`elementBackground` 改为不区分大小写（否则全部退回灰色兜底）；basic 单测 35 条通过 | `ColorUtil.elementBackground` |
