# 开发交接与下一步（全项目）

> **用途**：换一台电脑、换一个 OpenCode 会话后，读完这一份就能知道「现在在哪、还剩什么、下一步怎么做」。
> **最后更新**：2026-12-18
> **工作分支**：`bugfix/refactor-entry-module`（不要直接在 `main` 上改）
> **当前 HEAD**：以 `git log -1` 为准；写文档时最新提交是 `76179e7`（2026-12-18，Widget 1x2 卡片 UID 与调试模式文案资源化），此前未 push 的提交已全部 push。
> **2026-12-18 i18n 补齐**：`3c69ac1` 补齐 common/basic、material、entry 的 en/zh_HK 缺失翻译键；`76179e7` `Widget1x2ContentView` 的 UID 改用 `common_uid_format`，`WidgetEmptyContent` 的 DEBUG MODE 新增 `widget_debug_mode` 资源；同步 9 份旧文档、README 源行数与本文档领先提交数。未在模拟器人工点验；`assembleHap`（default/debug）BUILD SUCCESSFUL。
> **2026-12-18 后续修复**：`a377743` 通知文案改用多语言资源（`StaminaNotificationService` 8 处硬编码文案，补齐 6 条三语资源）；`df64e2c` 货币数量单位改用多语言资源（中文 万/亿，英文 K/M/B，`material` 新增 2 条单测）；`a2f4100` `WidgetDataUtil` 绝区零降级行内部 key 改为英文标识。`material` 121 / `widgetbase` 102 条单测通过，`assembleHap`（default/debug）BUILD SUCCESSFUL；未在模拟器人工点验。
> **2026-12-17~18 修复**：`293f4c3` 首页 / 角色页同步失败提示改用多语言资源（网络错误原文只写日志，页面统一显示 `feedback_refresh_error`）；`a6b74e8` Widget 卡片硬编码文案（游戏名、体力标签、探索派遣、绝区零备用数据行）改用资源，补齐 base / en / zh_HK 资源。`home` 53 / `characters` 35 / `widgetbase` 102 / `entry` 49 条单测通过，`assembleHap`（default/debug）BUILD SUCCESSFUL；未在模拟器人工点验。
> **2026-12-10 更新**：L4 已通过编译、`notification@default` **88 条**与全量 14 模块 **920 条**单测；`uat` 与 `default` 构建均通过（`default` 曾因签名绝对路径在 `SignHap` 失败，已在 `a816a5b` 改为相对路径，2026-12-10 复测通过）。GAP-13 已关闭（材料卡片只做展示，非需求）。删账号现在会取消该账号的通知并清掉卡片配置里的 slot（`AccountCleanupHook`），改阈值 / 一键满值后会立即重建提醒。**真机 6 步仍未验证**（`hdc list targets` 为空，无设备）。
> **2026-12-10 第二轮代码修复**：Cookie 过期弹框改为串行（M8 关闭）；本地 DB 读失败改置 `ViewState.ERROR` + 重试（工具页 / 角色选择页 / 三游戏材料页）；工具页多账号默认落到有该游戏角色的账号；元素背景色取色大小写回归已修。`basic` 35 条、`material` 119 条单测通过，`assembleHap` 通过。
> **2026-12-15~16 代码修复**：账号 / 登录/ 角色详情 / 卡片配置提示改用三语资源；`WidgetSettingsViewModel` 摘要改为返回 slots，由 `WidgetConfigDone` 用 `getGameNameByStr` 按当前语言渲染（单测同步更新）；`MyViewModel.clearCache()` 失败给提示并补日志，确认框按钮色改用主题色；角色详情解析/读取失败改多语言提示并补错误态重试；材料汇总重算失败提示、切换账号弹窗节点释放、`MainPage` 弹窗打开失败释放、隐私同意页与启动页上下文判空、`EntryAbility` 错误日志保留异常信息、首页无障碍读游戏名、通知 `describeError` 统一等；`run.sh` 自动识别本地手机模拟器（当前 Mate 90 Pro）并配置 `JAVA_HOME`、`--no-daemon`。本轮相关模块分析文档已同步。`assembleHap`（default/debug）通过，`account` 29 / `widget` 81 / `chardetail` 34 条单测通过。`MyViewModel.loadAccounts()` 失败显示空态按用户决定不改；`backup_config.json` 明文 Cookie 备份按用户确认保留；首页 / 角色页把 `error.message` 原文弹 Snackbar 已于 `293f4c3` 改为多语言提示。`102244e` 复核清理了本轮冗余（角色详情页未使用变量 / 空态视图去重、Widget 摘要行合并、`MyViewModel` 错误提取与日志大小保留旧值、`run.sh` 探测保护）；2026-12-16 复盘文档并修正各模块计数与状态，全量 14 模块单测 **921 条全绿**。
> **2026-12-10 第三轮代码修复**：首页 `HomeDataLoader` 原神派遣 / 洞天宝钱 / 委托三行的恒真判断改为按字段是否存在展示；`getDailyNoteLastSyncTime` 空 catch 补日志；`MainDialogArbiter` 的 `getHostContext()` 强转改为判空取 `UIAbilityContext`。`home` 53 条单测 + `assembleHap` 通过，仍未在设备查看。
> 真机验证失败时直接在 `fe721e2` 上修或 revert，不要带着红灯继续 P1。
> **测试口径**：除必须依赖设备的项（代理提醒真实到点 / 响铃、通知栏表现、桌面卡片渲染与增删），所有测试一律在**模拟器**完成——单测、`ohosTest`、UI 用例、安装启动、即时通知。不要因为没真机就跳过模拟器能跑的验证。

---

## 接手（换电脑 / 换 Agent 先看这里）

### 1. 新机器准备

```bash
git clone <repo>
cd Mihoyo-Tool
git checkout bugfix/refactor-entry-module
git pull
git log -1 --oneline
```

确认 HEAD 至少包含 `fe721e2`（L4 代码）与 `d568c02`（本交接文档的接手章节）。工作区应为干净；不要提交 submodule / 锁文件 / `mock-service-vapor`。

需要：DevEco Studio、HarmonyOS SDK、真机（通知与代理提醒）、可用账号、签名凭据（`Certificates/` 已入库，勿外传）。没有 DevEco 时只能做文档核对与静态检查，不能声称 L4 已验证。

### 2. 把下面整段复制给下一个 Agent

```text
你在 Mihoyo-Tool 仓库工作，分支必须是 bugfix/refactor-entry-module。

先完整阅读 docs/HANDOFF-next-steps.md，再读 AGENTS.md、.opencode/rules/01-check-rules.md，以及与任务相关的 .opencode/skills/。不要凭记忆猜项目状态。

然后按顺序做：
1. 确认 git status 干净、HEAD 包含 fe721e2 和 d568c02；检查 hvigorw / hdc / ohpm 是否存在。
2. 如果工具链齐全：先做 P0-1（L4 编译 + notification 88 条 + 全量 923 条 + default/uat 构建 + 真机 §4.4 六步）。失败先修，不要继续 P1。
3. 如果工具链不齐全：只做剩余 4 份文档的单线核对，明确说明 L4 未验证。
4. 每完成一项：更新对应文档 + 单独提交；不要提交 submodule / 锁文件 / mock-service-vapor。
5. 遇到真机、账号、产品决策时停下来问用户，不要猜。
6. 最后汇报：HEAD、工作区状态、工具链、做了什么、改了哪些文件 / 提交、验证结果、阻塞项。
7. 签名路径必须保持相对工程根目录（`./Certificates/...`），不要写本机绝对路径；换机器会失败。

当前剩余：L4 真机验证、真机回归 35 项、3 条 UI 主链路用例、codeLinter 重跑、合并 main / 改版本号 / 打 v2.1.1。
新功能（通知事件类型、自动签到）本轮不做，见 docs/new-features.md。除真机专项外，测试一律在模拟器完成。
```

### 3. 不同客户端的用法

- **OpenCode**：在仓库根目录开新会话，把上面整段贴进去即可。
- **其他 Agent**：让它先读 `docs/HANDOFF-next-steps.md`，再贴上面的提示词；如果它不认识 `.opencode/skills/`，直接要求它按文档里的命令和边界执行。
- **只想让它做文档**：保留提示词第 3 条，其余 P0 / P1 / 真机项明确说「本轮不做」。

### 4. 接手后的验收

下一个 Agent 应至少回报：

1. `git status` / `git log -1` / 当前分支
2. `hvigorw`、`hdc`、`ohpm` 是否存在
3. 实际跑了哪些命令、结果如何
4. 改了哪些文件、提交哈希
5. 哪些事被阻塞、需要用户决定什么

> **这份文档不能替代的 4 件事**：真机与账号、签名凭据轮换 / CI Secret、产品决策（§6）、合并与发版。

---

## 0. 30 秒速览

| 项 | 状态 |
| --- | --- |
| Widget 子系统技术债 | **已清零**：0 Critical / 0 High / 0 Medium / 0 Low |
| 通知服务层 | M2（配额静默跳过）已缓解：设置页打开时用量达上限会弹提示；M6（状态表不对账）已修：删账号时按账号前缀清 key + 全量差集对账；Low 0（L4 已于 `fe721e2` 修复；L1/L2/L3 于 2026-12-15 修复，未真机验证） |
| 待拍板（产品） | ① 通知 M2：配额满 30 条被跳过的角色是否展示（当前只记 warn，设置页只在打开时提示配额已满）；② STYLE_B 合并通知是否删除（当前保留，按角色 × 事件另有 STYLE_A） |
| 真机回归 | 37 项中已勾 2 项，**还剩 35 项**（`docs/device-regression-checklist.md`） |
| 文档核对 | 8 份重点文档 **已全部完成**（2026-12-09）；2026-12-18 已同步至 `76179e7`，并同步 9 份旧文档、README 源行数与通知 / 材料 / Widget 计数修正 |
| **分支 / 发版** | 本分支比 `main` 领先（以 `git rev-list --count main..HEAD` 为准；2026-12-18 文档同步后为 **217** 个提交，含本提交）；`AppScope/app.json5` 仍是 `2.0.1`，`v2.1.1` 未发布 |
| 下一步 | ① L4 真机 6 步（编译 / 单测已完成）；② 真机回归 35 项；③ 补 3 条主链路 UI 用例并在模拟器执行；④ 新功能按 [`new-features.md`](./new-features.md) 接力（本轮不做） |

---

## 1. 仓库、分支与提交边界

```bash
git clone <repo>
cd Mihoyo-Tool
git checkout bugfix/refactor-entry-module
git pull
```

- **不要提交** submodule 指针：`PizzaHelperUnited`、`TeyvatGuide`、`mihoyo-api-sdk`、`harmonyos-ai-skill`、`harmonyos-ai-workspace`；`mihoyo-api-collect` 是未映射的遗留目录，也不要提交。
- 工作区里如果出现 `entry/oh-package-lock.json5` / `features/account/oh-package-lock.json5` 的依赖条目被删，以及未跟踪的 `mock-service-vapor/`，**都不是本轮改动**，不要顺手提交。
- 提交粒度：一项一个 commit；行为变更先和用户确认。

最近代码提交（从新到旧）：

| 提交 | 内容 |
| --- | --- |
| `76179e7` | Widget 1x2 卡片 UID 与调试模式文案改用多语言资源 |
| `3c69ac1` | 补齐 en/zh_HK 缺失翻译键 |
| `a2f4100` | Widget 额外数据行内部 key 改为英文标识 |
| `df64e2c` | 货币数量单位改用多语言资源 |
| `a377743` | 通知文案改用多语言资源 |
| `a6b74e8` | Widget 卡片硬编码文案改用多语言资源 |
| `293f4c3` | 首页 / 角色页同步失败提示改用多语言资源 |
| `c266286` | 复盘并修正过时的状态、计数与结论 |
| `ec5d52d` | 同步分栏阈值 560vp 的导航模式用例 |
| `102244e` | 清理最近修复中的冗余代码与边界问题 |
| `68566ac` | 同步 2026-12-15~16 修复记录与状态 |
| `e60b701` | 卡片配置完成页摘要按当前语言显示游戏名 |
| `825719e` | 清理缓存确认框按钮颜色跟随主题 |
| `5a8859c` | `run.sh` 自动识别模拟器并配置 Java 环境 |
| `8ae65d4` | 角色详情读取失败改用多语言提示并提供重试 |
| `d8c5cdb` | 清理缓存失败时提示用户并刷新日志大小 |
| `79ae262` | 启动页获取上下文时判空 |

> 更早的提交（`fe721e2` 通知 L4、`0d71bf1` 页面级预览等）见 `git log`。

### 1.1 分支与发版状态

- `main` 是当前 HEAD 的祖先：本分支 = `main` + **217 个提交**（2026-12-18 文档同步后，以 `git rev-list --count main..HEAD` 为准），**尚未合并回 `main`**。
- `main` 最新是 `d40d9d0 chore: release v2.0.1`；`AppScope/app.json5` 的 `versionName` 仍是 `2.0.1`。
- `CHANGELOG.md` 的 `v2.1.1（未发布，2026-11-13）` 已写好，但版本号没改、没打 tag。
- 所以「重构代码完成」≠「项目已发版」：还差合并、版本号、真机回归。

### 1.2 文档核对进度（单线循环）

按 `.opencode/rules/01-check-rules.md`：一次只核对一份文档，对照 `.opencode/skills/` 与当前代码修正，文末加 `【已核对代码一致性】`，再用 `VIBE_CURRENT_FILE=<doc> python3 scripts/check-docs.py` 校验。

| 文档 | 状态 |
| --- | --- |
| `HANDOFF-next-steps.md` | ✅ 2026-12-07 已核对 |
| `ui-test-plan.md` | ✅ `8aeb548` |
| `refactor-completion-audit.md` | ✅ `2a672c7` |
| `project-structure.md` | ✅ `a09ac1c` |
| `naming-conventions.md` | ✅ 2026-12-09 已核对（命名规则 0 违规；`model/` 3 个例外已记录） |
| `naming-rename-map.md` | ✅ 2026-12-09 已核对（旧名 0 残留；`hashNotifId` 现为 `buildNotificationId`） |
| `structure-migration-plan.md` | ✅ 2026-12-09 已核对（路由 20 / 21、entry 目录、Local Test 已跑通） |
| `structure-proposal.md` | ✅ 2026-12-09 已核对（Ability 3 个、路由 21 条、core 为 HAR） |

上述 8 份及后续模块分析文档已在 2026-12-15~16 追加复核记录（见各文档末尾；2026-12-16 复盘修正了过时状态与计数）；2026-12-18 同步了首页 / 角色页多语言与卡片文案资源化的记录。

---

## 2. 环境与命令

### 2.1 需要

- DevEco Studio（macOS 默认路径 `/Applications/DevEco-Studio.app`）
- HarmonyOS SDK（随 DevEco 安装）
- 真机（通知响铃 / 代理提醒配额 / 桌面卡片渲染只能真机验证）

```bash
export DEVECO_SDK_HOME='/Applications/DevEco-Studio.app/Contents/sdk'
# 系统 PATH 里没有 java，命令行构建必须指向 DevEco 自带的 JBR，否则报 "Unable to locate a Java Runtime"
export JAVA_HOME='/Applications/DevEco-Studio.app/Contents/jbr/Contents/Home'
export PATH="$JAVA_HOME/bin:$PATH"
HV=/Applications/DevEco-Studio.app/Contents/tools/hvigor/bin/hvigorw
```

### 2.2 构建

```bash
# default 调试包（有签名）
$HV assembleHap -p product=default -p buildMode=debug

# UAT 调试包（设备实测用；无 signingConfig，通常只产出 unsigned）
$HV assembleHap -p product=uat -p buildMode=debug
```

产物：`entry/build/<product>/outputs/<product>/entry-<product>-signed.hap`；
`uat` / `mock` 未配置签名时只有 `entry-<product>-unsigned.hap`（模拟器可装，真机需签名）。
想一条命令完成「装依赖 → clean → 构建 → 安装 → 启动」，用 `bash run.sh uat`。

> **2026-12-09 实测**：`-p product=uat` 与 `-p product=default` 均构建成功，
> 产物 `entry/build/default/outputs/default/entry-default-signed.hap`。
> 之前 `default` 在 `SignHap` 失败，原因是 `signingConfigs.release` 的 `certpath` / `profile` / `storeFile`
> 写了旧机器绝对路径 `/Users/cain/DevEcoStudioProjects/...`；现已改为相对工程根目录的 `./Certificates/...`。
> **改签名相关路径时一律用相对路径**，否则换机器就编不过。

### 2.3 单元测试

```bash
# 单模块
$HV --mode module -p module=notification@default -p product=default test
tail -1 features/notification/.test/default/intermediates/test/coverage_data/test_result.txt

# 全量 14 模块（在仓库根目录执行）
for d in common/basic common/widgetbase features/account features/characters \
         features/chardetail features/dailynote features/home features/legal \
         features/material features/notification features/settings features/widget \
         core entry; do
  m=$(basename "$d")
  $HV --mode module -p module=$m@default -p product=default test >/dev/null 2>&1
  tail -1 "$d/.test/default/intermediates/test/coverage_data/test_result.txt"
done
```

**基线**：`0d71bf1` 上全量 **909 条全绿**（`notification` 82 条、`entry` 49 条）；L4 后 911 条。
**2026-12-16 复跑**：全量 14 模块 **921 条全绿**（basic 35 · widgetbase 102 · account 29 · characters 35 · chardetail 34 · dailynote 27 · home 53 · legal 10 · material 119 · notification 88 · settings 9 · widget 81 · core 250 · entry 49）。
**2026-12-17~18 相关模块复跑**：`home` 53 / `characters` 35 / `widgetbase` 102 / `entry` 49 全绿，合计覆盖 `293f4c3`、`a6b74e8`。
**2026-12-18 复跑与新增**：`material` 119 → **121 条**（货币单位英文档位用例），`widgetbase` 102 条通过；按各模块最近一次结果合计 **923 条**（`notification` 88 条为 2026-12-16 结果，本次未改其单测；`assembleHap` 通过）。

### 2.4 设备

```bash
HDC=/Applications/DevEco-Studio.app/Contents/sdk/default/openharmony/toolchains/hdc
$HDC list targets
# 真机：装签名包；模拟器也可装 unsigned
$HDC install -r entry/build/uat/outputs/uat/entry-uat-signed.hap
$HDC shell hilog -x | grep -E "StaminaNotificationService|WIDGET"
```

模拟器冷启动（`run.sh` 会自动读取 `Emulator -list -details`，优先选正在运行的 phone 实例，当前本机为 `Mate 90 Pro`，一般无需手动启动）：

```bash
/Applications/DevEco-Studio.app/Contents/tools/emulator/Emulator -start "<模拟器名称>" \
  -instancePath "$HOME/.Huawei/Emulator/deployed" -imageRoot "$HOME/Library/Huawei/Sdk"
$HDC tconn 127.0.0.1:5555
```

---

## 3. 已完成（Widget 子系统）

Widget 侧各批修复已全部提交，债务清零。细节见
[`widget-subsystem-modules-analysis.md`](./widget-subsystem-modules-analysis.md) 末尾的「复核记录」。

| 项 | 结论 |
| --- | --- |
| H1 / H2 / H3 | 配置误删、Mock 数据、无新鲜度标识 —— 全部关闭 |
| M1 / M4 / M6 / M7 / M8 | 重复解析、`onAddForm` 同步读 + 10 秒预算、头像永不更新、并发锁、formId 空转 —— 全部关闭 |
| M2 / M3 / M5 | 随 `WidgetSyncAbility` 删除关闭 |
| L1 / L2 / L3 | logger 合并、`onFormEvent` 校验、页面级 `@Preview` —— 全部关闭 |

关键结论（改 Widget 前必读）：

- `onAddForm` 必须在卡片宿主 **10 秒**内同步返回；只有 2×4 / 4×4（`dimension` 3 / 4）需要读派遣头像 fd，1×2 / 2×2 直接返回空 map。
- `dimension` 语义：1 = 1×2、2 = 2×2、3 = 2×4、4 = 4×4。
- 全仓只有 `Widget2x4SingleGame` / `Widget4x4ExpeditionBlock` 渲染 `WidgetExpeditionAvatar`。
- 卡片侧 `updateDuration: 1` 只重绘本地缓存；App 内 30 分钟联网刷新在 `HomeViewModel.startAutoRefresh()`。

---

## 4. 待验证：通知 L4（关闭开关时撤回已发布通知）

### 4.1 问题

`notificationManager.publish` 发出的即时通知不在 `reminderAgentManager` 管理范围内。
原来的 `cancelAll()` 只取消代理提醒 + 清状态，`cancelByAccountGame()` 只处理 `reminderId >= 0` 的条目，
所以用户关掉总开关 / 单个游戏后，通知栏里已弹出的提醒仍会留着。

### 4.2 方案（已提交 `fe721e2`，未验证）

| 文件 | 改动 |
| --- | --- |
| `features/notification/src/main/ets/model/service/NotificationIds.ets`（新增） | 抽出 `buildNotificationId(key)` 与 `MERGED_NOTIFICATION_KEY`，发布与撤回共用同一个 ID；纯函数，无 Kit 依赖，可单测 |
| `StaminaNotificationService.ets` | `cancelAll()` 增加 `notificationManager.cancelAll()`（取消提醒 / 清通知 / 清状态分三段 try/catch）；`cancelByAccountGame(accountId, gameId, cancelPublished)` 新增第三个参数，`true` 时按角色 `notificationManager.cancel(buildNotificationId(key))` 并撤回合并通知，单个撤回失败只记日志 |
| `NotificationSettingsViewModel.ets` | 关闭单个游戏时传 `cancelPublished = true` |
| `StaminaNotificationService.test.ets` | 改为 import 真实 `buildNotificationId`，删除测试内的重复哈希；新增 2 条用例（事件类型后缀不冲突、合并 key 稳定） |

**为什么阈值变更不传 `true`**：`cancelByAccountGame` 也被 `onThresholdChange` / `onFullValueShortcut` 调用。
阈值变化只需要重建提醒，已弹出的通知文案是「当前/上限」，并没有过期，不应该跟着消失。

### 4.3 验证进度（P0）

2026-12-09 在本机（有 DevEco）执行结果：

| # | 项 | 结果 |
| --- | --- | --- |
| 1 | `notification@default` 单测 | ✅ **88 条全绿**（`test_result.txt`：Tests run 88, Pass 88） |
| 2 | 全量 14 模块单测 | ✅ **923 条**（2026-12-16 全量复跑 921 条全绿；2026-12-18 `material` 121 条通过，新增 2 条）：basic 35 · widgetbase 102 · account 29 · characters 35 · chardetail 34 · dailynote 27 · home 53 · legal 10 · material 121 · notification 88 · settings 9 · widget 81 · core 250 · entry 49 |
| 3 | `uat` 构建 | ✅ 通过（unsigned） |
| 3 | `default` 构建 | ✅ 通过（2026-12-10 复测，产出 `entry-default-signed.hap`；签名路径已在 `a816a5b` 改为相对路径） |
| 4 | 设备实测（§4.4） | ⬜ 真机 6 步未做：本机已连接模拟器 Mate 90 Pro（`127.0.0.1:5555`，HarmonyOS 7.0.0 / API 26），但模拟器代理提醒配额为 0，定时提醒需真机 |
| 5 | 文档计数 | ✅ 2026-12-16 已同步：`notification-service-modules-analysis.md` 将 L4 标为已修、执行摘要 Low 0（真机 6 步仍待验证） |

编译与单测已排除 L4 的静态风险；关闭开关后通知栏是否清空只能真机确认。

### 4.4 设备验收步骤

前置：已登录账号；系统允许本应用通知（锁屏 / 横幅 / 响铃）。

| 步骤 | 操作 | 预期 |
| --- | --- | --- |
| 1 | 打开通知总开关，把某游戏阈值调到当前体力以下 | 通知栏出现该角色即时通知 |
| 2 | 关闭总开关 | 通知栏中本应用的通知**全部消失**；代理提醒也清空 |
| 3 | 重新打开总开关，等通知再次出现 | 通知恢复 |
| 4 | 只关闭该游戏开关 | 该角色通知消失，其他游戏通知保留 |
| 5 | 切到样式 B，让 2~3 个游戏达标，再关闭其中一个游戏 | 合并通知消失；其余游戏在下一次阈值跨越时重新合并发布 |
| 6 | 调整阈值（不关开关） | 通知**不应**消失，只重建代理提醒 |

日志关键字：`cancelAll` / `cancelPublishedNotification` / `cancelMergedNotification` / `cancelByAccountGame failed`。

> 注意：模拟器的代理提醒配额为 0（`code=1700002`），定时提醒必须在真机验证；
> 即时通知在模拟器可以验证。

---

## 5. 下一步任务

### P0 · L4 收尾

#### P0-1 通知 L4 验证（本文档 §4）

编译与单测已完成（§4.3），相关文档已在 2026-12-16 把
[`notification-service-modules-analysis.md`](./notification-service-modules-analysis.md)
的 L4 标为已修复、执行摘要 Low 0。剩余真机 6 步（§4.4）；通过后补真机验证记录。

### P1 · 通知事件模型扩展（体力 → 派遣 / 参量质变仪）

> 本轮不做。已转入 [`new-features.md`](./new-features.md) §2.1（NF-01），后续在那里接力。

**产品口径（用户已确认）**：通知粒度是 **账号 × 角色 × 事件类型**。
哪个角色的哪个事件好了就发哪条，不合并不同角色 / 不同事件。

示例：

- 账号 A 原神体力满 → 一条通知
- 5 分钟后同一角色派遣全满 → 再一条
- 1 小时后参量质变仪好了 → 再一条
- 其他角色、其他账号同理

**槽位复用（重要，别踩坑）**：三种资源要分开看，不要被「6 个」吓到。

| 资源 | 是否随「账号×角色×事件」增长 | 说明 |
| --- | --- | --- |
| 通知渠道 `SlotType` | **否** | 全应用共用 `SERVICE_INFORMATION`，不需要按账号 / 事件注册 |
| 通知 ID（`notificationId`） | 是（只是命名空间） | 同一 ID 再次 `publish` 是**覆盖更新**，不占代理提醒槽位；按 `{accountId}_{roleUid}_{gameId}` + 事件后缀生成即可 |
| 代理提醒 `reminderId` | 是（**真实上限 30**） | 每条「未触发的定时提醒」占 1 个；这是唯一需要收敛的资源 |

**推荐实现**：每个角色只注册 **1 条「下一次事件」提醒**。

1. 计算该角色所有事件类型（体力 / 派遣 / 质变仪）的下一次触发时间，取最早的一条。
2. 只注册这一条代理提醒，内容用通用文案（或最早事件的文案）。
3. 提醒触发后，重算该角色所有事件：到点的发即时通知，未到点的重新注册下一条。
4. 通知 ID 仍按事件类型区分，保证体力 / 派遣 / 质变仪的通知可以同时存在、各自可撤回。

这样槽位数 = 角色数，**不随事件类型数量线性增长**；如果以后角色特别多，还可以进一步收敛为
「全局 1 条最早事件提醒」，槽位 O(1)，代价是单条提醒失败会影响全部（每次同步都会重算，可接受）。

**不要做**：每个 `(角色, 事件类型)` 各注册一条提醒——3 个事件 × 多账号 × 多角色很快就会撞 30 条上限，
而现有实现命中上限时只打一行日志（M2），用户无感知。

**落地前需要确认**：

- 体力之外，第一批要接哪些事件？（派遣 / 每日委托 / 参量质变仪 / 洞天财瓮 / 模拟宇宙）
- 每种事件的「好了」判定与触发时间从哪个字段取？
- 设置页是否要按事件类型分别开关，还是沿用「账号 × 游戏」粒度？

### P2 · 验证缺口（真机回归 + 设备端测试 + UI 测试）

#### P2-1 真机回归（35 项）

清单：[`device-regression-checklist.md`](./device-regression-checklist.md)

优先级最高的三组：

1. **通知**（9 项）：M1 提醒时间不后移、定时提醒真实到达、App 被杀后仍生效、即时通知去重、STYLE_B 合并、30 条配额、关闭单游戏撤回（L4 修完后重点验）。
2. **Widget**（6 项）：六尺寸添加、新鲜度角标、空态、派遣头像、删除卡片后清理、1×2 直达。
3. **折叠屏 / 弱网**（4 项）：展开折叠、分屏、断网启动、弱网同步。

执行后把结果写回对应模块文档的「验证记录」，不要只勾选。

#### P2-2 设备端 ohosTest（154 条，已在模拟器跑通）

`core/src/ohosTest` 12 个套件 / 154 条 DAO / Repository 用例已在 **2026-11-19 模拟器**上跑通
（`core` 154 条 + `entry` 2 条全绿，见 [`README.md`](./README.md) §4「文档深度说明」第 4 条）。
真机复跑可选，建议在正式回归时再跑一次。注意 `test-entry.sh` **只编译不执行**，
真正执行要用 `onDeviceTest` / `aa test`（设备端测试固定在 default 包，会清空应用数据）：

```bash
HV=/Applications/DevEco-Studio.app/Contents/tools/hvigor/bin/hvigorw
HDC=/Applications/DevEco-Studio.app/Contents/sdk/default/openharmony/toolchains/hdc

# 1) entry 测试（onDeviceTest 会卸载重装）
$HV --mode module -p module=entry@ohosTest -p product=default onDeviceTest

# 2) core 测试追加进同一个包（-r 不卸载）
$HDC install -r core/build/default/outputs/ohosTest/core-ohosTest-signed.hap
$HDC shell "aa test -b com.cainluo.miyoyo.tools -m core_test \
  -s unittest OpenHarmonyTestRunner -s timeout 240000"
```

完整说明与「为什么不用 UAT 包」见 [`ui-test-plan.md`](./ui-test-plan.md) §1。

#### P2-3 UI 测试（启动冒烟已跑通，主链路待补）

2026-11-19 模拟器已跑通 2 条用例（启动冒烟 + hypium 模板 `Ability.test`），
见 [`ui-test-plan.md`](./ui-test-plan.md)。当前 9 个稳定控件 id 已就位，
还差 3 条主链路用例：首页 → 角色详情、角色详情 → 材料计算、未登录 → 登录。

#### P2-4 codeLinter

审计基线：2026-11-06 的 381 个 `.ets`，0 error + 1 warning + 1 suggestion（`CharactersContent` 的 `@ReusableV2` 已评估忽略）。当前同口径为 527 个 `.ets`（2026-12-18 实测，`src/main` 不含测试），本轮改动后需重跑，确认不新增违规。

### P3 · 功能缺口与模块债务

#### 明确功能缺口

- ~~**GAP-13**：材料清单「关联角色详情」未接通~~ → **已关闭（2026-12-10）**：材料卡片只做展示，没有点击需求；空回调、`onTap` 参数与 `TODO` 已移除。不再跟踪。
- ~~**删除账号后 `widget_configs` 的 slot 清理**~~ → **已关闭（2026-12-10）**：`deleteAccount` 经 `AccountCleanupHook` 清理卡片配置与各尺寸预置的 slot 并重建推送（见 §1、`project-structure.md`）。
- **GAP-15**：生产路径保留 `TestPage` / `views/test`；已决定**保留**
  （DEBUG 入口，Cookie 过期手工测试用），不再作为债务。

#### 模块债务

> 全量表见 [`docs/README.md`](./README.md) §2。注意：该表多数是 2026-11-18 的计数
> （Widget 行已更新为 0/0/0/0），部分项已随近期提交关闭（Shared 的 Low 已全修），
> 以各文档「执行摘要」+ 最新提交为准。

| 模块 | 评级 | Medium | Low | 主要项 |
| --- | --- | --- | --- | --- |
| Tools / 材料入口 | A | 2 | 1 | DAO 重复查询 / N+1 批量查询待 core 支持（LIFE-002、加载失败错误态、PARAM-DEFAULT、DEAD-PARAM 已修；当前无 B 级模块） |
| `MainPage` | A | 0 | 0 | M10 返回键拦截待真机回归；M1–M11 / L1 已修 |
| 共享层 `common/basic` | A | 5 | 0（Low 已全修） | M1 已修；M2–M5 多为记录 / 规则；M6 部分已修，M7 / M8 已移出共享层 |
| Ability | A | 5 | 4 | M1 初始化失败不可见、M3 `loadContent` 兜底、L1 窗口监听 |
| Login | A | 5 | 2 | 安全加固 / 错误提示（魔法数字已随 M12 收敛） |
| Characters | A | 2 | 3 | M-3 代次与错误态、L-4 死参数已修；剩 M-1 / M-2 与 3 Low |
| 材料选角色 | A | 3 | 3 | |
| 通知服务层 | A | 2 | 0 | M2 配额静默跳过（设置页配额提示已做，跳过角色可见性待拍板）；M6 状态对账、L1–L4 已修 |
| Home | A | 0 | 1 | 仅 L3（SkeletonBlock 无限动画，按确认不改）；L1 / L2 / L4 / L5 已修 |
| 其余（详情 / 材料 / 我的 / 设置 / WebView 等） | A | 1–2 | 1–6 | 见 `docs/README.md` §2 |

### 「重构完成」到底完成到什么程度

**已经完成**：

- ✅ 结构迁移：`entry` / `common` / `features` 三层 + 11 个 feature HAR
- ✅ M0–M15 模块重构、主要 High / Medium 修复（GAP-01/02/03/04/05/06/08/09/10/12/14/17）
- ✅ 14 模块单测（`0d71bf1` 基线 909 条，L4 后 911，缺陷修复后 **921**，2026-12-16 复跑全绿；2026-12-18 `material` 新增 2 条后合计 **923**）
- ✅ Widget 子系统债务清零（0/0/0/0）

**还不能算「项目完成」**：

- ❌ 主链路 UI 用例（首页 → 角色详情 → 材料计算、未登录 → 登录）尚未补写
- ❌ 35 项真机回归未跑
- ❌ 分支未合并回 `main`，版本号仍是 `2.0.1`，`v2.1.1` 未发布
- ⚠️ 文档里仍有约 50+ Medium / 60+ Low 记录（部分已关闭但计数未回写）

一句话：**重构代码基本写完，离「可发版」还差一个 Critical + 一轮验证 + 合并发版。**

---

## 6. 待拍板

| # | 问题 | 现状 / 建议 |
| --- | --- | --- |
| 1 | **STYLE_B（所有角色合并成一条）是否删除** | 用户明确要「按角色 × 事件」发通知，合并样式与该模型冲突。删除会动设置页、字符串、`NotificationStyleAPreview/BPreview`，属于独立产品改动；L4 已按「两种样式都能正确撤回」实现，不阻塞 |
| 2 | 第一批要接的事件类型 | 见 P1 |
| 3 | 通知设置页是否按事件类型拆分开关 | 见 P1 |

---

## 7. 关键文件地图

### 7.1 Widget

| 路径 | 作用 |
| --- | --- |
| `entry/src/main/ets/entryformability/EntryFormAbility.ets` | `onAddForm` / `onUpdateForm` / 卡片事件入口；10 秒窗口 |
| `entry/src/main/ets/widget/pages/Widget{1x2Genshin,1x2StarRail,1x2ZZZ,2x2,2x4,4x4}.ets` | 6 个卡片页面（`form_config.json` 的 `src`） |
| `entry/src/main/ets/widget/views/` | 17 个卡片组件 |
| `entry/src/main/ets/widget/viewmodel/` | 5 个 ViewModel（`WidgetRoleStateBuilder` 共用） |
| `entry/src/main/ets/widget/preview/WidgetPreviewPayload.ets` | 页面级 `@Preview` 的示例 payload |
| `features/widget/src/main/ets/model/service/` | 数据构建 / 存储 / 图片下载 / 推送 |
| `common/widgetbase/src/main/ets/` | 卡片进程共享的解析、工具、主题 |
| `entry/src/main/resources/base/profile/form_config.json` | 6 张卡片声明（`updateDuration: 1`） |

### 7.2 通知

| 路径 | 作用 |
| --- | --- |
| `features/notification/src/main/ets/model/service/StaminaNotificationService.ets` | 调度核心：权限 → 设置 → 读便签 → 算延迟 → 发布 / 取消 |
| `.../model/service/NotificationIds.ets` | 通知 ID 计算（L4 新增） |
| `.../model/service/NotificationSettingsStore.ets` | 全局设置 + 每游戏设置（preferences） |
| `.../model/service/NotificationStateStore.ets` | 代理提醒状态 + 即时通知去重标记 |
| `.../model/service/StaminaThresholdCalculator.ets` | 纯函数：阈值、延迟、复用、去重判定 |
| `.../model/service/StaminaNoteReader.ets` | 读便签数据 |
| `.../model/service/CoalescingRunner.ets` | 并发同步串行化 |
| `.../viewmodel/NotificationSettingsViewModel.ets` | 设置页 ViewModel（总开关 / 单游戏开关 / 阈值 / 样式） |
| `features/notification/src/main/ets/views/` | 设置页组件 + 样式 A/B 预览 |

---

## 8. 已知坑 / 注意事项

- **卡片宿主 10 秒窗口**：`onAddForm` 里不要做无界同步 IO；图片 fd 读取已有 3 秒预算保护，小尺寸直接跳过。
- **`dimension` 语义**：1 = 1×2、2 = 2×2、3 = 2×4、4 = 4×4；不要按「宽高比」猜。
- **只有 2×4 / 4×4 有派遣头像**：改小尺寸时不要顺手加图片读取。
- **代理提醒上限 30**：`GameStaminaConstants.REMINDER_LIMIT`；命中后本轮汇总记一条 warn（含跳过的角色 key），设置页只在打开时提示配额已满（M2 的 UI 展示仍待拍板）。扩展事件类型时必须按 §5 P1 收敛槽位。
- **通知 ID ≠ 提醒槽位**：同一 ID 重复 `publish` 是覆盖更新；不要为了「复用」把不同角色的通知塞进同一个 ID。
- **模拟器限制**：代理提醒配额 0，定时提醒只能真机验证；即时通知可在模拟器验证。
- **锁文件漂移**：`entry/oh-package-lock.json5` 与 `features/account/oh-package-lock.json5` 可能显示依赖被删，与 `oh-package.json5` 不一致；不是本轮改动，别提交。
- **submodule**：`PizzaHelperUnited` / `mihoyo-api-collect` 的指针变动不要提交。
- **UAT 包账号数据为空**：设备实测前先登录；桌面旧卡片可能仍有缓存数据，不代表新包有数据。

---

## 9. 交接检查清单

新会话开始后按顺序确认：

- [x] `git branch --show-current` 是 `bugfix/refactor-entry-module`（2026-12-09 确认）
- [ ] `git log --oneline | grep fe721e2` 能找到 L4 提交（已确认）；工作区干净（2026-12-09：仍有 2 个锁文件变动与未跟踪的 `mock-service-vapor/`，按约定不提交）
- [x] 有 DevEco Studio 与 HarmonyOS SDK，`DEVECO_SDK_HOME` / `JAVA_HOME` 已设置（2026-12-09）
- [x] `notification@default` 单测 88 条通过（2026-12-10）
- [x] 全量 14 模块 923 条通过（2026-12-16 跑 921，2026-12-18 `material` +2）
- [x] default / uat 构建通过（2026-12-09：签名路径改为相对路径后均通过）
- [ ] 真机按 §4.4 验证 6 步
- [x] 更新 `notification-service-modules-analysis.md` 的 L4 与计数（2026-12-16，Low 0）
- [x] 8 份重点文档按单线规则逐份核对并加 `【已核对代码一致性】`（2026-12-09 全部完成）
- [ ] 再决定 P1（事件模型）、P2（验证）、P3（功能缺口 / 债务）的顺序
- [ ] 全部完成后再合并回 `main`、改 `AppScope/app.json5` 版本号、打 `v2.1.1` tag

【已核对代码一致性】
