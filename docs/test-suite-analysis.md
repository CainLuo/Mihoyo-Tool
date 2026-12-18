# 测试套件分析（专项）

> **分析对象**：单测已按模块拆分到 14 个模块的 `src/test/`（`entry/src/test/` 9 文件 / 49 条 + 各模块 `src/test/`），合计 **923 条 `it` 用例**（2026-12-18 复核）
> **分析日期**：2026-10-24（下表为当时的 `entry/src/test/` 基线：20 个文件 / 2,312 行 / 286 条用例）
> **代码版本**：`105c8d3`
> **性质**：专项（测试资产索引 + 覆盖缺口），**不单独评级**
> **为什么需要这份文档**：`Refactor_Spec` 把"Local Test 全绿"写成每个模块的验收门禁，但仓库里**没有一处**说明这套测试实际覆盖了什么、当前能不能跑。本文件补齐这一层。
> **2026-12-18 现状**：测试已迁移并补齐到 14 模块 / 923 条（basic 35 · widgetbase 102 · account 29 · characters 35 · chardetail 34 · dailynote 27 · home 53 · legal 10 · material 121 · notification 88 · settings 9 · widget 81 · core 250 · entry 49）；2026-12-16 全量复跑 921 条全绿，2026-12-18 `material` 121 / `widgetbase` 102 复跑通过；原红色基线 T1 / T6 均已修复。

---

## 1. 现状一句话（2026-10-24 基线；现状态见页首 2026-12-18 说明）

**基线时 286 条用例，一条也跑不起来**（历史记录，T1 / T6 已修复）：`List.test.ets` 汇总的 19 个套件里，`HomeViewModel.test.ets:4` 从 `../main/ets/components/home/HomeModels` 导入，而该文件实际是 `models/HomeModels.ets`（`components/home/` 下没有 `HomeModels`）；**且 `GAME_GENSHIN` / `GAME_STARRAIL` / `GAME_ZZZ` 在 entry 与 core 中都没有定义**（`models/HomeModels.ets` 只导出 4 个 VM 类），只改路径仍编译不过。除此之外，`HomeViewModel.test.ets` 自身的 `KEYS` 以及另外 4 个测试文件也引用了源码中已不存在的符号（见 §2 标红行与 T1 / T6）。任一处都会让整个 Local Test 套件编译失败——这就是 `Refactor_Spec` §0.4 记的"已知红色基线"（§8 Q-9 / Q-10）。

---

## 2. 文件清单（2026-10-24 基线：20 / 2,312 行 / 286 用例）

| 文件 | 行数 | 用例数 | 被测对象 |
| --- | --- | --- | --- |
| `WidgetDataHelper.test.ets` | 286 | 41 | `WidgetDataHelper`（体力比例/颜色/恢复文案） |
| `StaminaNotificationService.test.ets` | 220 | 26 | `NotificationModels` 常量 + `hashNotifId`（**测试内复制版**：`StaminaNotificationService.test.ets:18` 自写一份；源方法 `StaminaNotificationService.ets:684` 为 `private static`，服务类本身未被导入） |
| `WidgetPayloadParser.test.ets` | 195 | 23 | `WidgetPayloadParser` |
| `CharactersViewModel.test.ets` | 182 | 24 | `CharactersViewModel`（**红**：`:2` 从 VM 导入 `AccountOption`，但 VM 只 import 未导出，类在 `models/AccountOption.ets:9`；`:53` `vm.gameTabs` 不存在（只有 private `gameTabsInternal`）；`:174/178` `KEYS` 不存在；`:132/133/143/152` 给 `accountId: string` 传 number） |
| `Widget2x2ViewModel.test.ets` | 182 | 19 | `Widget2x2ViewModel` |
| `StaminaThresholdCalculator.test.ets` | 179 | 23 | `StaminaThresholdCalculator` |
| `LoginViewModel.test.ets` | 162 | 22 | `LoginViewModel` |
| `WidgetDataHelperExtraRows.test.ets` | 159 | 13 | 额外数据行排序/截断（三游戏） |
| `HomeViewModel.test.ets` | 111 | 16 | `HomeViewModel`（**红**：`:4` 导入路径失效且 `GAME_*` 全仓无定义；`:103/107` `HomeViewModel.KEYS` 不存在，VM 只有顶层 const `HOME_VM_*`（`HomeViewModel.ets:71-79`）） |
| `MaterialCalcViewModel.test.ets` | 100 | 13 | `MaterialCalcViewModel` |
| `GenshinCharacterDetailViewModel.test.ets` | 90 | 13 | 原神详情 VM（**红**：`:58-79` `propertyTypeToResource` 已迁为 `utils/GenshinPropertyUtil.ets:56` 的 `genshinPropertyTypeToResource`；`:86` `KEYS` 不存在（VM 只有 `GENSHIN_CHAR_DETAIL_VM_*` 常量）；`:51` `init(1, …)` 与 `init(accountId: string, …)` 不符） |
| `GenshinDailyDetailViewModel.test.ets` | 87 | 11 | 原神便签 VM（**红**：`:34-82` 索引访问的 `formatSeconds` / `formatTransformer` 已迁到 `utils/TimeFormatUtil.ets:38/63`；`:25` `init(1, 'uid1')` 传 number） |
| `WidgetExtraRowConfig.test.ets` | 67 | 11 | 优先级配置 |
| `PrivacyConsentViewModel.test.ets` | 63 | 10 | 隐私同意 VM |
| `ToolsViewModel.test.ets` | 47 | 4 | 工具页 VM |
| `WidgetExtraRowType.test.ets` | 47 | 8 | 行类型常量 |
| `List.test.ets` | 40 | 0 | 汇总入口（19 个套件） |
| `MyViewModel.test.ets` | 32 | 4 | 我的页 VM |
| `LocalUnit.test.ets` | 32 | 1 | hypium 模板用例（`assertContain`） |
| `AccountDetailViewModel.test.ets` | 31 | 4 | 账号详情 VM（**红**：`:22-27` `KEYS` 不存在，VM 只有 `ACCOUNT_DETAIL_VM_*` 常量） |

---

## 3. 覆盖矩阵

### 3.1 页面 ViewModel（24 个 → 10 个有测试）

| 有测试（10） | 无测试（14） |
| --- | --- |
| `AccountDetail` · `Characters` · `GenshinCharacterDetail` · `GenshinDailyDetail` · `Home` · `Login` · `MaterialCalc` · `My` · `PrivacyConsent` · `Tools` | `AppearanceSettings` · `NotificationSettings` · `WidgetConfig` · `MaterialCharacterSelect` · `Genshin/StarRail/ZZZMaterialList` · `Genshin/StarRail/ZZZMaterialTargetConfig` · `StarRail/ZZZCharacterDetail` · `StarRail/ZZZDailyDetail` |

### 3.2 其他层

| 层 | 有测试 | 无测试 |
| --- | --- | --- |
| widget ViewModel（4） | `Widget2x2ViewModel` | `Widget1x2` / `Widget2x4` / `Widget4x4` |
| widget utils（16） | `WidgetPayloadParser` · `WidgetDataHelper` · `WidgetExtraRowConfig` · `WidgetExtraRowType` | `WidgetPayloadBuilder`(358) · `WidgetDataStoreBuilder`(365) · `WidgetImageDownloader`(479) · `WidgetUpdateNotifier`(146) 等（另 `widget/models/WidgetDataStore`(452) 同样无测试；`WidgetUtils` 只被借用 `WIDGET_GAME_ID` 常量） |
| notification（5） | `StaminaThresholdCalculator` · `NotificationModels` 常量 | `StaminaNotificationService`（调度逻辑与 `hashNotifId` 均未直接测，见 §2）· 两个 Store |
| 共享层（52） | 仅被间接引用（`ViewStates` / `LoginTabEnum` / 3 个 models） | `utils/` 22 个文件全部无直接测试 |
| 组件（188） | — | 全部无测试（`@Preview` 是唯一的手工验证手段）；188 个组件 13,881 行（各 feature `views/`） |
| Ability（4） | — | 全部无测试（只能冒烟） |

### 3.3 关键结论

- **重构的主战场（组件目录）完全没有测试**：188 个组件 13,881 行（2026-10-24 基线为 195 个 / 14,931 行），靠"编译 + 冒烟"兜底。
- **有测试的 10 个 ViewModel 恰好是 M1–M12 的主要对象**（基线时）；2026-12-18 已扩展到 14 模块 / 923 条、29 个 ViewModel 全部有测试，原 5 个与实现脱节的测试（Home / AccountDetail / Characters / GenshinCharacterDetail / GenshinDailyDetail）均已修复。
- **M14 的 3 个 High 所在文件基本无测试**（见 [widget-subsystem-modules-analysis.md](./widget-subsystem-modules-analysis.md) §6 / §7）：H1 `WidgetUpdateNotifier`、H2 `EntryFormAbility` / `WidgetMockData` 无测试；H3 链路中只有 `WidgetPayloadParser` 有单测（只测解析，不涉及新鲜度渲染）。

---

## 4. 运行方式与现实约束

| 项 | 事实 | 影响 |
| --- | --- | --- |
| 套件类型 | 各模块 `src/test` 是 **Local Test**（宿主机运行，不能碰 `@kit.*` 系统 API）；2026-10-24 基线时全部在 `entry/src/test` | 只能测纯逻辑；任何依赖 preferences / reminderAgent / UI 的代码都测不到 |
| 入口 | 基线时 `entry/src/test/List.test.ets` 的 `testsuite()` 依次调用 19 个套件 | 任一文件编译失败 → 整套失败（基线时即如此，已修复） |
| CLI | 2026-10-24 基线时 `hvigorw tasks --mode module -p module=entry@default` 没有 test 任务；2026-12-18 单测已按模块拆分，可执行 `hvigorw --mode module -p module=<module>@default -p product=default test --no-daemon`（14 模块 / 923 条） | 当前可在命令行直接跑单测 |
| 脚本 | `test-entry.sh` 只 `assembleHap` entry@ohosTest HAP（编译验证）；`test-core.sh` 改为执行 `core@default` 本地单测 | `test-entry.sh` 仍不是测试执行器 |
| ohosTest | `entry/src/ohosTest/ets/test/core/*` 的 12 个 core 用例副本已于 2026-11-14 删除（与 `core/src/test` 重复，仅 import 路径不同）；entry 侧只保留 `Ability.test` + `ui/MainFlow.test`。2026-11-19 已补齐 `testrunner/OpenHarmonyTestRunner`、`TestAbility`、`module.json5` 与资源，`core@ohosTest` 154 条 / `entry@ohosTest` 2 条均可在模拟器执行且全绿（§7） | 设备端门禁已可执行；仍需真机复跑 |

---

## 5. 风险与建议

| # | 问题 | 影响 | 建议 |
| --- | --- | --- | --- |
| T1 | ~~`HomeViewModel.test.ets:4` 导入路径失效……~~ ✅ 已修复（2026-12-18 复核）：测试已迁入模块 `src/test`，`HomeViewModel.test.ets` 16 条通过 | 原为 **286 条用例全部无法编译** | — |
| T2 | 14 个 ViewModel 无测试（基线时） | 重构这些模块时只有冒烟 | ✅ 已修复（2026-12-18 复核）：29 个 ViewModel 全部有测试，合计 923 条 |
| T3 | 组件层 0 测试 | 拆分组件（M9/M10/M7）几乎没有自动回归 | 同上；短期靠 `@Preview` + 真机冒烟 |
| T4 | 测试与实现的耦合是"相对路径 + 导出名" | 任何文件移动/改名都会打断测试 | 已成为 §2.5 白名单；重构时必须保留 facade |
| T5 | `LocalUnit.test.ets` 是模板残留 | 1 条 `assertContain('abc','b')`，不验证任何业务 | 可保留（成本为零），但不要把它计入覆盖率 |
| T6 | ~~另外 4 个测试文件引用已不存在 / 未导出的符号……~~ ✅ 已修复（2026-12-18 复核）：测试侧已对齐现有导出，全量单测通过 | 原与 T1 同样阻塞整套编译 | — |

---

## 6. 与 Refactor_Spec 的关系

1. **§2.5 测试白名单**（24 个导入路径 + 导出符号）来自本文件的覆盖矩阵。路径层面：白名单记的是 `models/HomeModels`，测试实际导入的 `components/home/HomeModels` 不存在；符号层面：T1 / T6 列出的 `GAME_*`、`KEYS`、`AccountOption`（从 VM 导入）、`propertyTypeToResource`、`formatSeconds` / `formatTransformer` 在源码中不存在或未导出。
2. **§0.1 基线表**的 "Local Test" 一行已记为"已知失败（T1）"；原因描述只提 T1，需补 T6。
3. **每个模块的验收**：有测试的 10 个模块写"Local Test 通过"，其余 14 个只能写"冒烟"。各模块文档的"重构执行备注 → 验收"已按此区分。
4. **T1 + T6 是 Phase 0 的前置**：不修这些引用，"测试全绿"这条门禁无法成立；修它属于改 `entry/src/test`，必须由用户批准（Q-9 / Q-10）。

---

*本文档仅索引，不修改代码。*

### 复核记录（2026-10-26 第 4 轮）

| 检查项 | 结论 |
| --- | --- |
| 文件数 | 20 个 `*.test.ets`（含 `List.test.ets` 汇总入口），与 `find entry/src/test -name '*.test.ets'` 一致 |
| 用例数 | 逐文件 `grep -c "^\s*it("` 求和 = **286**；修正原表 2 行（`GenshinCharacterDetailViewModel.test.ets` 14→13、`GenshinDailyDetailViewModel.test.ets` 12→11） |
| 行数 | 20 个文件行数与表格逐行一致（最大 `WidgetDataHelper.test.ets` 286 行） |
| 红色基线 | `HomeViewModel.test.ets:4` 导入路径失效、`AccountDetailViewModel.test.ets:22-28` 引用不存在的 `KEYS`、`GenshinDailyDetailViewModel.test.ets` 索引调用已迁走的方法，三处均在 `List.test.ets` 注册链路上 |


### 复核记录（2026-10-27 第 5 轮）

| 检查项 | 结论 |
| --- | --- |
| 用例数 / 行数 | 逐文件 `grep -cE '^\s*it\('` 与 `wc -l` 复算：286 条 / 2,312 行，表格 20 行全部一致；修正页首 288→286 |
| 红色基线 | 脚本比对测试中所有 `Class.member` / `vm.member` / 具名导入与源码声明：除第 4 轮 3 处外，另有 `HomeViewModel.KEYS`、`GAME_*` 全仓无定义、`CharactersViewModel`（`AccountOption` 未导出 / `gameTabs` / `KEYS`）、`GenshinCharacterDetailViewModel`（`propertyTypeToResource` / `KEYS`），补为 T6 |
| 其他 | ohosTest 已不再引用 `parsers/*`；`WidgetDataStore` 位于 `widget/models/`；`hashNotifId` 为测试内复制版 |

### 复核记录（2026-11-19 第 6 轮：设备端测试首次跑通）

| 检查项 | 结论 |
| --- | --- |
| 跑不起来的原因 | `core/src/ohosTest` 与 `entry/src/ohosTest` 都缺 `ets/testrunner/OpenHarmonyTestRunner.ets`，`aa test -s unittest OpenHarmonyTestRunner` 找不到入口 → `TestFinished-ResultMsg: App died` |
| 补齐的骨架 | 两个模块各补 `testrunner/OpenHarmonyTestRunner.ets`、`testability/TestAbility.ets`、`testability/pages/Index.ets`、`resources/base/{element,media,profile}`；`module.json5` 补 `mainElement` / `abilities` / `pages` |
| `core@ohosTest` | **154 条 / Pass 154 / Failure 0 / Error 0**，连续两次复跑一致（模拟器 Mate 80 Pro Max） |
| `entry@ohosTest` | **2 条 / Pass 2 / Failure 0 / Error 0**（`assertContain` 模板用例 + 主链路启动冒烟） |
| 测试代码缺陷 1 | 外键是 `FOREIGN KEY (account_id) REFERENCES account_table(uid)`，测试却用自增 `id` 当 `accountId` → 大面积 `SQLite: Abort due to constraint violation`。统一改为 `acc.uid = TEST_ACCOUNT_ID` / `row.uid` |
| 测试代码缺陷 2 | 顶层（`describe` 外）的 `beforeAll` / `beforeEach` 在 hypium 1.0.25 下不生效，测试账号与清理逻辑没执行。8 个文件的钩子全部移入 `describe` |
| 测试代码缺陷 3 | 测试给 `AccountRow` 设了 `acc.id = 1000x/2000x`，而 `AccountDao.upsert` 在 `id > 0` 时走 UPDATE（避免 REPLACE 级联删角色），库里没有该行时静默影响 0 行。删掉测试里的 id 预设 |
| UI 冒烟前置 | `onDeviceTest` 每次卸载重装，应用数据为空 → 启动先落隐私协议页。测试在 `beforeAll` 写 entry 模块的 `legal_prefs`（`haps/entry/preferences`，不是应用级 `/preferences`）再启动；`Want` 还必须带 `moduleName: 'entry'`，否则报 `16000001` |
| 安装顺序 | `onDeviceTest` 会卸载整包，`core_test` / `entry_test` 不能各跑一次。先 `onDeviceTest` 装主 HAP + 一个测试模块，另一个用 `hdc install -r` 追加 |
| 产品代码改动 | 无。以上全部是测试资产修复 |
| 已知噪音 | `onDeviceTest` 末尾 `getInitCoverageData failed, SyntaxError: ...` 属 hvigor coverage 插件问题，不影响用例执行与统计 |

### 复核记录（2026-12-18 第 7 轮：现状同步）

| 检查项 | 结论 |
| --- | --- |
| 测试分布 | 14 个模块有 `src/test`（core 16 文件 250 · entry 9 文件 49 · basic 6/35 · widgetbase 7/102 · account 5/29 · characters 4/35 · chardetail 6/34 · dailynote 7/27 · home 6/53 · legal 2/10 · material 15/121 · notification 7/88 · settings 3/9 · widget 12/81），合计 923 条 | 
| 运行结果 | 2026-12-16 全量复跑 921 条全绿；2026-12-18 `material` 121 / `widgetbase` 102 复跑通过（`material` 新增 2 条货币单位用例） |
| 历史基线 | §2 / §3 表格与 T1–T6 为 2026-10-24 `entry/src/test` 基线记录；T1 / T6 红色阻塞项已修复 |
| 设备端 | `core@ohosTest` 154 条 + `entry@ohosTest` 2 条（2026-11-19 模拟器首跑全绿） |

【已核对代码一致性】
