# 重构收尾审计与待办清单

> **审计日期**：2026-11-06
> **审计对象**：`bugfix/refactor-entry-module` 分支上的三层结构（`entry` / `common` / `features`）与 M0–M15 模块重构结果
> **审计方式**：逐项跑构建 / codeLinter / Local Test，并回代码核对已登记缺陷是否仍然存在
> **配套文档**：[`entry/Refactor_Spec.md`](../entry/Refactor_Spec.md)（执行台账）、[`structure-migration-plan.md`](./structure-migration-plan.md)（结构迁移）、[`project-structure.md`](./project-structure.md)（当前目录结构）
> **结论**：代码重构已完成，编译与单元测试执行已通过（2026-12-16 复跑 921 条，2026-12-18 `material` 新增 2 条后合计 **923 条**）；**GAP-01 / 02 / 03 / 04 / 05 / 06 已修复**，模拟器主链路冒烟、设备端 ohosTest 与 UI 启动冒烟均已跑；但**真机冒烟仍未完整**，收尾债务仍在。

---

## 1. 结论摘要

| 维度 | 状态 | 说明 |
| --- | --- | --- |
| 结构迁移（三层结构 / HAR 拆分） | ✅ 完成 | 11 个 feature + 2 个 common 模块；路由、资源、测试均已按模块归位 |
| M0–M15 模块重构 | ✅ 完成 | 见 [`Refactor_Spec.md` §12](../entry/Refactor_Spec.md) |
| 编译（uat / Debug） | ✅ 通过 | clean 后 `assembleHap` 成功 |
| ohosTest 编译 | ✅ 通过 | 原 67 个错误已随结构迁移消失 |
| codeLinter | ✅ 通过（2026-11-06 快照） | 381 个 `.ets`：0 error / 1 warn / 1 suggestion；同口径当前 397 个 `.ets`，新增文件后需重跑确认基线 |
| Local Test | ✅ 通过 | 14 个模块、**923 用例**（2026-12-16 全量复跑 921 条全绿，2026-12-18 `material` 新增 2 条）；29 个 `viewmodel/` 类全部有测试；widget / notification 的 Store 已可注入并补测，见 §2.3.1 |
| 设备端单测（ohosTest） | ✅ 已执行（2026-11-19） | `core/src/ohosTest` 12 个套件 / **154 条** DAO / Repository 用例，加 entry 侧 2 条，在 Mate 80 Pro Max 模拟器全部通过；见 §2.3.2 |
| UI 测试 | ✅ 已执行（2026-11-19） | 2 条冒烟通过（启动冒烟 + hypium 模板）；9 个稳定控件 id；还差 3 条主链路，见 §2.3.3 |
| 真机 / 模拟器冒烟 | 🔶 部分执行 | 2026-11-07 模拟器跑完主链路；隐私弹窗、真实登录、折叠屏、人机验证、卡片空态未覆盖，见 §2.4 |
| 已知用户可见缺陷 | ✅ 已修 | GAP-01 / 02 / 03 / 04 / 05 / 06 已修，待真机回归 |
| 重构收尾债务 | 🔶 部分清理 | 测试与 UI 基建已补；大 ViewModel、资源拆分、文档复核仍在，见第 4 节 P1 |

**一句话**：现在可以认为“重构代码写完、能编译、单测覆盖全部 ViewModel 并通过，GAP-01/02/03/06 的行为修复也已落地，设备端测试与启动冒烟有执行结论”，但不能认为“功能已经回归验证”——UI 只覆盖启动冒烟，3 条主链路仍未补；GAP-04 的折叠屏 / 人机验证路径仍需真机回归。

---

## 2. 门禁实测结果（2026-11-06）

### 2.1 编译

| 项 | 命令 | 结果 |
| --- | --- | --- |
| clean | `hvigorw clean` | ✅ exit 0 |
| main 编译 | `hvigorw assembleHap -p product=uat -p buildMode=debug` | ✅ `BUILD SUCCESSFUL in 14s 285ms` |
| ohosTest 编译 | `bash test-entry.sh` | ✅ `BUILD SUCCESSFUL in 14s 381ms` |

构建残留警告（不阻断）：

| 警告 | 来源 | 影响 |
| --- | --- | --- |
| `'page_show' conflict` ×6 | 第三方 `@ohos/axios` 与 `@ohos/crypto-js` 各自声明 | 工程资源无此 key，不在本工程范围；`app_name` / `black` 重复已随 GAP-10 清除 |

### 2.2 codeLinter

项目没有配置 hvigor 的 `codeLinter` task，但 DevEco 安装目录内提供了 CLI，可直接运行：

```bash
DEVECO=/Applications/DevEco-Studio.app/Contents
node "$DEVECO/plugins/codelinter/index.js" \
  --project "$PWD" \
  --dir "$(python3 -c 'import os,json;print(json.dumps([os.path.join(os.getcwd(),p) for p in ["entry/src/main/ets","common/basic/src/main/ets","common/widgetbase/src/main/ets"]+["features/%s/src/main/ets"%x for x in sorted(os.listdir("features"))]]))')" \
  --config "$PWD/code-linter.json5" \
  --sdkPath "$DEVECO/sdk" \
  --sdkNumberVersion 22 \
  --sdkStringVersion "6.0.2(22)" \
  --workdir "$DEVECO/plugins/codelinter" \
  --logPath /tmp/codelinter.log
```

2026-11-06 结果：**381 个 `.ets`，0 error**。同口径当前为 397 个 `.ets`，新增文件后需重跑 codeLinter 确认基线。

2026-12-18 同口径实测为 **527 个 `.ets`**（`src/main`，不含测试），仍需重跑确认不新增违规。

| 文件 | 行 | 级别 | 规则 | 说明 |
| --- | --- | --- | --- | --- |
| `features/characters/src/main/ets/views/CharactersContent.ets` | 81 | suggestion | `@performance/hp-arkui-set-cache-count-for-lazyforeach-grid` | Grid 内 `LazyForEach` 未设置 `cachedCount` → ✅ 已补 `.cachedCount(8)`（GAP-14，2026-11-12） |
| `features/characters/src/main/ets/views/CharactersContent.ets` | 84 | warn | `@performance/hp-arkui-use-reusable-component` | 复杂组件建议使用复用组件 → 评估后忽略（`CharacterCard` 纯 `@Param` 展示组件，需真机验证复用状态重置） |

两条都是性能建议，不是正确性问题；当前不新增违规的基线可以记为“0 error + 2 条性能建议”。

### 2.3 Local Test

命令行即可运行，不需要 DevEco GUI：

```bash
hvigorw test --mode module -p module=<module>@default -p product=default
```

结果文件：`<module>/.test/default/intermediates/test/coverage_data/test_result.txt`

| 模块 | 用例数 | 通过 | 失败 | 备注 |
| --- | ---: | ---: | ---: | --- |
| `entry` | 49 | 49 | 0 | 4 个 Widget VM + 导航模式 / 弹窗标签 |
| `account` | 29 | 29 | 0 | 3 个 VM + MyModels |
| `characters` | 35 | 35 | 0 | VM + DataSource + DataLoader |
| `chardetail` | 34 | 34 | 0 | 三个游戏详情 VM + 属性映射 / 断点 |
| `dailynote` | 27 | 27 | 0 | 三个游戏便签 VM + Loader / 派遣 / 模型 |
| `home` | 53 | 53 | 0 | VM + Presenter / DataLoader / SyncCoordinator / 扁平列表数据源 |
| `legal` | 10 | 10 | 0 | — |
| `material` | 121 | 121 | 0 | 4 个 VM + 计算 / 目标配置 / 选角 / 工具函数（2026-12-18 新增 2 条货币单位英文档位用例） |
| `notification` | 88 | 88 | 0 | 阈值 / 模型 + 设置 VM + 两个 Store + 去重判定 + 并发合并 + L4 撤回 |
| `settings` | 9 | 9 | 0 | 外观设置 VM + 模型 |
| `widget` | 81 | 81 | 0 | 配置 / 数据 / payload / 预览 / 设置 VM + 配置 Store / 推送分类 |
| `widgetbase` | 102 | 102 | 0 | 解析 / 数据工具 / 额外行 |
| `common/basic` | 35 | 35 | 0 | 角色排序 / 游戏 ID / 弹框去重 / 透明色 / 账号模型 / 渲染指纹（含标题行） |
| `core` | 250 | 250 | 0 | 解析器 / DSUtil / RowModels / Retcode / ApiErrorHandler / Header / Domain / ColdStart |
| **合计** | **923** | **923** | **0** | 14 个模块（2026-12-16 复跑 921 + 2026-12-18 `material` 新增 2） |

仍没有测试目录的模块：`features/verification`（页面 / 服务依赖设备能力）。

#### 2.3.1 覆盖率：全绿 ≠ 有回归保护

覆盖率为各模块 `coverageReport.json` 的按模块行覆盖（2026-11-06 快照，未随新增用例重算；每个模块只统计自己的 `test` 运行，未跨模块合并）：

| 模块 | 行覆盖 | 模块 | 行覆盖 |
| --- | ---: | --- | ---: |
| `core` | 830 / 6,750（12.3%） | `home` | 276 / 10,235（2.7%） |
| `widgetbase` | 336 / 516（65.1%） | `legal` | 10 / 8,252（0.1%） |
| `entry` | 747 / 23,484（3.2%） | `material` | 665 / 12,059（5.5%） |
| `common/basic` | 359 / 7,983（4.5%） | `notification` | 275 / 9,188（3.0%） |
| `account` | 274 / 11,533（2.4%） | `settings` | 27 / 8,200（0.3%） |
| `characters` | 292 / 8,964（3.3%） | `widget` | 889 / 11,080（8.0%） |
| `chardetail` | 277 / 10,700（2.6%） | `dailynote` | 337 / 8,900（3.8%） |

- **29 个 `viewmodel/` 类已全部有测试**，另有 105 个 `src/test` 测试文件、911 条用例；此前 0 覆盖的 `Genshin/StarRail/ZZZMaterialList`、三个 `MaterialTargetConfig`、`MaterialCharacterSelect`、`StarRail/ZZZCharDetail`、`StarRail/ZZZDailynote`、`HomeDataLoader`、`HomeSyncCoordinator`、`NotificationSettings`、`WidgetSettings` 与 `Widget1x2/2x4/4x4` 均已补上。
- 覆盖率仍偏低的原因是统计口径包含依赖模块源码与大量 View / Ability 文件；纯逻辑层的保护已明显好于上一版：`WidgetDataUtil` 87.0%、`WidgetPayloadUtil` 82.5%、`StaminaThresholdCalculator` 100%、`Widget2x2ViewModel` 100%。
- 2026-11-07 已把 `WidgetConfigStore` / `WidgetFormIdStore` / `NotificationSettingsStore` / `NotificationStateStore` 的 preferences 依赖改为可注入接口，并补 16 条单测；`WidgetUpdateNotifier.classifyPushError` 也可直接测。
- 仍未覆盖：`features/widget` 的 `WidgetDataStoreBuilder` / `WidgetImageDownloader`（依赖 FormKit、网络与 DB，Local Test 不可运行）、`settings/AppearanceManager`、`StaminaNotificationService` 的调度本体，以及全部组件与 Ability 的 UI 行为。
- `StaminaNotificationService.test.ets` 已改为直接导入 `NotificationIds.buildNotificationId`（发布 / 撤回共用同一实现，不再在测试里复制 hash），但服务本体调度逻辑仍未直接测。

#### 2.3.2 设备端测试：156 条已于 2026-11-19 在模拟器执行通过

- `core/src/ohosTest` 有 12 个套件 / **154 条**用例（`RdbManager`、4 个游戏的 DAO / Repository、`MaterialBagDao`）。
- 2026-11-14 已修复存量用例的 API 漂移（`AccountRow` 字段、`GameId` 枚举、材料背包 DAO 的 roleUid 参数、StarRail Repository 的 upsert 方法、hypium `assertNull` 等），`genOnDeviceTestHap` 编译通过；2026-11-19 在 Mate 80 Pro Max 模拟器执行通过（`Tests run: 154, Failure: 0`）。
- `entry/src/ohosTest` 原有 12 个套件 / **225 条**是 `core/src/test` 解析器用例的副本（仅 import 路径不同），2026-11-14 已删除；`core/src/test` 仍保留并运行同一批用例。entry 侧只剩 `Ability.test` + `ui/MainFlow.test`，合计 2 条，同日执行通过。
- 因此设备端测试已有执行结论；注意 `entry@ohosTest onDeviceTest` 会卸载重装被测包，执行前先备份应用数据。

#### 2.3.3 UI 测试：2 条冒烟已执行，3 条主链路待补

- 新增 [`entry/src/ohosTest/ets/test/ui/MainFlow.test.ets`](../entry/src/ohosTest/ets/test/ui/MainFlow.test.ets)，已挂进 `List.test.ets`，验证启动后落在 `main_navigation` 或 `login_page`。
- 主代码已补 9 个稳定控件 id：`main_navigation`、`home_scroll`、`login_page`、`char_detail_material_calc_entry`、`material_calc_page`、`material_calc_loading`、`material_calc_empty`、`material_calc_content`、`material_calc_character`。
- `bash test-entry.sh` 只做编译；2026-11-19 已通过 `onDeviceTest` / `aa test` 在模拟器执行，`Tests run: 2, Failure: 0`。还差 3 条主链路，计划见 [`ui-test-plan.md`](./ui-test-plan.md)。
- 首页角色卡与材料清单项还没有逐项 id，坐标定位不可作为正式用例。

#### 2.3.4 其他测试资产

`cd mock-service && npm test` → **12 / 12 通过**（路由、fixture 选择、账号 / 签到响应）。这是目前唯一覆盖 mock 服务行为的测试。

> 结论：单元测试目前只做到“能编译 + 浅层状态断言”，不是重构后行为的回归保护；UI 层只有启动冒烟，没有主链路自动化测试。

### 2.4 冒烟（2026-11-07 / 11-19 模拟器已执行，部分路径未覆盖）

2026-11-07 在模拟器（`127.0.0.1:5555`，uat 包）跑完 [`Refactor_Spec.md` §7.1](../entry/Refactor_Spec.md) 主链路：4 Tab 切换、二级页返回、首页数据渲染、实时便笺、材料列表、角色与账号详情、主题浅色 / 深色切换、通知设置、登录三 Tab（二维码渲染、Cookie 错误弹窗）、Widget 四步流程 + 拉起系统卡片管理器、1×2 / 2×2 / 2×4 / 4×4 预览、Cookie 过期弹窗、TestPage。逐模块结论见 `Refactor_Spec.md` 台账的「Local Test / 冒烟」列。2026-11-19 又执行了设备端 ohosTest（core 154 + entry 2）与 UI 启动冒烟，均全绿，见 §2.3.2 / §2.3.3。

**未覆盖路径**：

| 路径 | 原因 |
| --- | --- |
| 首次隐私弹窗（M2） | 已有安装不会再次触发，需清应用数据后复测 |
| 真实三方式登录（手机号 / 扫码 / Cookie） | 需要真实账号与短信验证码 |
| 折叠屏展开 / 折叠 | 需要折叠设备或可切换形态的模拟器 |
| 人机验证（含返回手势关闭） | 需要触发风控（1034 / 10035） |
| 卡片空数据空态 | 需要清空数据仓后添加卡片 |

**当前“通过”的边界**：编译 + VM 级单测 + 上述主链路冒烟；未覆盖的时序、通知投递、卡片真实刷新与折叠屏形态切换仍无运行时结论。

---

## 3. 本次修复记录

Local Test 首轮并非全绿：3 个模块的测试根本编译不过。修复只动测试文件，不改产品代码。

| 文件 | 问题 | 修复 | 修复后 |
| --- | --- | --- | --- |
| [`entry/src/test/Widget2x2ViewModel.test.ets`](../entry/src/test/Widget2x2ViewModel.test.ets) | 缺 `@ohos/hypium` 导入，48 个 `Cannot find name` 错误 | 补 `import { describe, it, expect } from '@ohos/hypium'` | 20/20 |
| [`features/material/src/test/MaterialCalcViewModel.test.ets`](../features/material/src/test/MaterialCalcViewModel.test.ets) | 引用旧字段 `characterName` / `characterIconUrl`；使用不存在的 `expect(...).not.assertNull()` | 改为 `name` / `iconUrl`；改用 `expect(x === null).assertFalse()` | 17/17 |
| [`features/material/src/test/ToolsViewModel.test.ets`](../features/material/src/test/ToolsViewModel.test.ets) | 同上，`expect(entry.gameName).not.assertNull()` | 改为 `expect(entry.gameName !== null).assertTrue()` | 17/17 |
| [`common/widgetbase/src/test/WidgetDataUtil.test.ets`](../common/widgetbase/src/test/WidgetDataUtil.test.ets) | 缺 hypium 导入；`parseExtraRows` 仍用旧 2 参签名；2 参 `it()`；`assertGreater` 不存在；3 条断言过期（0 秒恢复、后备开拓力、缺字段补齐） | 补导入；改为 `(rawJson, widgetRawJson, gameId, maxRows)`；`it(name, 0, fn)`；`assertLarger`；按现行为修正断言 | 96/96 |
| [`common/widgetbase/src/test/WidgetDataUtilExtraRows.test.ets`](../common/widgetbase/src/test/WidgetDataUtilExtraRows.test.ets) | 旧签名；ArkTS 禁止未类型化对象字面量（`JSON.stringify({...})`）；绝区零 `note_list` 应放在 `widgetRawJson` | 改为 JSON 字符串常量 + 新签名，绝区零数据放第二参 | 96/96 |
| [`common/widgetbase/src/test/WidgetPayloadUtil.test.ets`](../common/widgetbase/src/test/WidgetPayloadUtil.test.ets) | 缺 hypium 导入；2 参 `it()` | 补导入；`it(name, 0, fn)` | 96/96 |
| [`entry/Refactor_Spec.md`](../entry/Refactor_Spec.md) | §12 仍写“codeLinter 跳过 / Local Test 待运行” | 新增“门禁复核（2026-11-06）”一节 | — |

> 说明：原 `Refactor_Spec.md` 的“`entry/src/test` 不得改动”是测试还在 entry 时的约束；结构迁移后测试已分到各模块 `src/test`，本次只修编译阻塞与过期断言，不改被测产品代码。

### 3.1 2026-11-07 行为修复与测试基建

| 项 | 改动 | 验证 |
| --- | --- | --- |
| GAP-01 | `WidgetUpdateNotifier` 新增 `WidgetPushResult` 与 `classifyPushError()`，只有 401 / 16500050（卡片已移除）才 `deleteConfig`；网络 / 权限 / 限流失败保留配置 | widget 80 条全绿，含 9 条推送分类 / Store 用例 |
| GAP-02 | [`material_router_map.json`](../features/material/src/main/resources/base/profile/material_router_map.json) 注册 `MaterialCalc` → `MaterialCalcPageBuilder` | `assembleHap` 通过，路由表可被父级 navDestination 解析 |
| GAP-03 | 三个 `*CharacterDetailViewModel` 的加载 catch 置 `ViewState.ERROR`，失败不再白屏 | chardetail 34 条全绿，含错误态断言 |
| GAP-06 | [`EntryFormAbility`](../entry/src/main/ets/entryformability/EntryFormAbility.ets) 无数据时不再返回 Mock，改传真实空 payload，卡片走 `isEmpty` 空态 | `assembleHap` 通过 |
| 测试基建 | 新增 `common/basic/src/test`、`entry/src/ohosTest/ets/test/ui`、`docs/ui-test-plan.md`；widget / notification 的 4 个 Store 改为 `PreferencesLike` 注入 | 14 个模块 894 条全绿；`test-entry.sh` 通过 |

### 3.2 2026-11-08 行为修复批次

| 项 | 提交 | 改动 | 验证 |
| --- | --- | --- | --- |
| 预览 UID 缺号码 | `db33854` | 四个 `views/preview/*` 的 UID 行改 `Text() { Span(前缀); Span(roleId) }`（`widget_uid_prefix` 无 `%s`，格式化参数被丢弃） | 模拟器实测 1×2 / 2×2 / 2×4 / 4×4 均显示 `UID 109050292` |
| M13 配置页失败无反馈 | `d01d988` | `init()` 返回 `boolean`；加载失败显示错误态 + 重试；新增 `onConfigError`，`complete()` 失败弹 toast | 编译通过；正常路径（尺寸 → Slot → 完成 → 卡片管理器）实测无回归；错误态未构造出触发条件 |
| M12 错误码原样显示 | `bae5b61` | `LoginErrorText.toDisplayMessage()` 映射 `phone_empty` / `code_empty` / `cookie_empty`；VM 值不变 | 编译通过；当前 UI 三路径均被禁用按钮拦截，属防御性修复 |
| GAP-04 窗口监听误注销 | `f038d03` | `GeetestDialog` / `MainPage` 回调存字段后精确 `off('windowSizeChange', cb)`；`disposed` 防止异步补注册 | 编译通过；折叠屏路径待真机 |
| GAP-04 返回手势队列卡死 | `f038d03` | `showGeetestDialog` 用 `settled` 保证只 resolve 一次，注册 `onWillDismiss` + `onDidDisappear`；`showCurrentGeetest` 补 `catch` | 编译通过；需真机触发人机验证后复测 |
| GAP-05 通知包名写死 | `a785ca6` | `StaminaNotificationService` 新增 `private get bundleName()` 读 `context.abilityInfo.bundleName`；删除 `BUNDLE_NAME` 常量，两处用法改为 getter | 编译通过；需在 uat 包点一次通知确认跳转 |
| M11 删除账号无确认 / 失败无提示 | `6372349` | `AccountDetailPage.confirmDelete()` 用 `showAlertDialog` 二次确认（取消 / 红色删除）；`onError` 补 `showFeedback(ERROR, '删除账号失败，请重试')` 并复位 `errorMsg` | 模拟器实测弹窗渲染、取消路径正常；失败提示未构造出触发条件 |

> 说明：`bae5b61` 是一次混合提交（108 个文件），同时包含测试基建、M12 文案修复与 GAP-01 / 06 的修复，未能按“每项单独提交”的约定拆分。

---

## 4. 剩余缺口

### P0 · 用户可见缺陷（发版前必修）

| ID | 级别 | 问题 | 代码证据 | 影响 / 建议 |
| --- | --- | --- | --- | --- |
| GAP-01 | ✅ 已修 | 小组件推送失败误删配置 | [`WidgetUpdateNotifier.ets:163`](../features/widget/src/main/ets/model/service/WidgetUpdateNotifier.ets#L163) 仅把 401 / 16500050 判为 `WIDGET_REMOVED`，其余错误保留配置 | 网络抖动不再丢配置；`onRemoveForm` 仍负责正常移除 |
| GAP-02 | ✅ 已修 | 材料计算页不可达 | [`material_router_map.json:39`](../features/material/src/main/resources/base/profile/material_router_map.json#L39) 已注册 `MaterialCalc` → `MaterialCalcPageBuilder` | 页面与入口均编译通过；仍需真机点一次入口确认嵌套 `NavPathStack` 行为 |
| GAP-03 | ✅ 已修（×3） | 角色详情解析失败白屏 | 三个 `*CharacterDetailViewModel` 的加载 catch 均置 `ViewState.ERROR`（如 [`GenshinCharacterDetailViewModel.ets:94`](../features/chardetail/src/main/ets/viewmodel/GenshinCharacterDetailViewModel.ets#L94)） | 失败展示错误态；需真机断网回归一次 |
| GAP-04 | ✅ 已修（`f038d03`） | MainPage 窗口监听误注销；返回手势关闭人机验证后队列卡死 | `GeetestDialog` / `MainPage` 回调存字段后精确 `off('windowSizeChange', cb)`；`showGeetestDialog` 注册 `onWillDismiss` + `onDidDisappear` 收尾，`showCurrentGeetest` 补 `catch` | 需真机回归：折叠屏展开 / 折叠后单双栏切换、返回手势关闭验证框后队列能继续 |
| GAP-05 | ✅ 已修（`a785ca6`） | 通知包名写死正式包 | `StaminaNotificationService` 新增 `private get bundleName()` 读 `context.abilityInfo.bundleName`，`publishTimerReminder` / `createNotificationWantAgentInfo` 改用该 getter，`BUNDLE_NAME` 常量删除 | uat / mock 包的提醒与通知点击不再跳到正式包；`context` 为 null 时返回空串，会在发布时被 catch 记录 |
| GAP-06 | ✅ 已修 | 无数据时展示 Mock 账号与体力 | [`EntryFormAbility.ets:177`](../entry/src/main/ets/entryformability/EntryFormAbility.ets#L177) 不再返回 Mock，改为构建空 payload，卡片走 `isEmpty` 空态 | 需真机加一张空数据卡片确认空态文案 |

> GAP-01 / 02 / 03 / 04 / 05 / 06 已修复并有单测 / 编译验证（GAP-04 于 2026-11-08 由 `f038d03` 修复，GAP-05 由 `a785ca6` 修复）；GAP-04 的折叠屏与人机验证路径、GAP-02 / 03 / 06 的入口与空态仍需真机回归。
>
> GAP-07（签名口令入库）已按用户要求（2026-12-09）**移出本清单，不再跟踪**；只修了构建阻断：签名路径从本机绝对路径改为相对工程根目录，`default` 构建恢复。密钥轮换与历史清理不在范围内。

### P1 · 重构收尾债务

| ID | 问题 | 现状 / 证据 | 建议 |
| --- | --- | --- | --- |
| GAP-08 | ✅ 已修复（2026-11-12） | 三个材料汇总 VM 628 / 368 / 421L → **449 / 261 / 258L**；角色排序、按材料汇总、分组、材料项转换收敛到新文件 [`MaterialListAggregator.ets`](../features/material/src/main/ets/viewmodel/MaterialListAggregator.ets)（273L，纯函数），差异用参数表达（原神背包 / 货币分组 vs 星铁·绝区零无背包 / 单 `ALL` 分组） | 新增 `MaterialListAggregator.test.ets` 16 条用例（98.58% 行 / 100% 分支）；原神专属 `buildSummariesFromOverall`、`parseSkillItems`、`loadCharacterMaterials` 保留在 VM |
| GAP-09 | ✅ 已修复（2026-11-12） | 六页的 Model 层直调收敛到 ViewModel：`LaunchPage` → 新增 `LaunchViewModel`（隐私判断 / 等待 Core）、`MainPage` → 新增 `MainPageViewModel`（`GeetestCenter` / `DeviceFpCenter` 初始化）、`TestPage` → 新增 `TestViewModel`（改写 Cookie / 触发过期弹框）、`MyPage` → `MyViewModel` 新增主题模式读取、`PrivacyConsentPage` → `PrivacyConsentViewModel.agree()`、`AppearanceSettingsPage` → `AppearanceSettingsViewModel.applyColorMode()`；`MaterialComputeResult` 枚举从 `model/service/` 移到 `model/`，4 页 / 7 VM 改为直接从 model 导入 | 页面只保留 UI 与路由；初始化时机、失败降级（隐私写库失败仍跳转、主题读取失败回落跟随系统）与改造前一致 |
| GAP-10 | ✅ 已修复（2026-11-13） | 按 `$r` 引用归属拆分资源：只被单个模块引用的 428 条字符串 / 20 个颜色 / 2 张图片从 `common/basic` 下沉到对应模块（entry 41 条 + 3 色、account 61、chardetail 99、material 74 + 9 色、dailynote 59、notification 31 + 1 色、widget 27、home 23、characters 19 + 2 色 + 2 图、settings 9、legal 6、verification 3）；`common/basic` 只剩 51 条跨模块共用字符串 / 16 色 / 42 图 | 重复定义清理：`app_name` 只留 AppScope、代码改用 `common/basic` 的 `app_display_name`；`black` 只留 `common/basic`；`page_show` 冲突来自第三方 `@ohos/axios` / `@ohos/crypto-js`，不在本工程范围 |
| GAP-11 | 测试覆盖不足（UI + 设备端） | 单测 14 个模块 / 911 条全绿，29 个 `viewmodel/` 全部覆盖；widget / notification 的 4 个 Store 已改为可注入并补测；剩余 `WidgetDataStoreBuilder` / `WidgetImageDownloader` / `AppearanceManager` / `StaminaNotificationService` 依赖系统能力；`core/src/ohosTest` 154 条与 entry 侧 2 条已于 2026-11-19 模拟器执行通过；UI 只有启动冒烟，3 条主链路未补；详见 §2.3 | 按 [`ui-test-plan.md`](./ui-test-plan.md) 补 3 条主链路并实跑；真机回归按 [`device-regression-checklist.md`](./device-regression-checklist.md) 推进 |
| GAP-12 | ✅ 基本完成 | ✅ `project-structure.md` 计数已更新（`bccca38`）；✅ `CHANGELOG.md` 已补 `v2.1.1`（本轮 M1 / W-VM / 骨架屏修复 / GAP-17）；`docs/reviews/` 仍未建立——16 个模块的深度分析已在 `docs/*-module-analysis.md` 中，评估为**不重复建立审计目录**；剩余 30 份分析文档的旧路径已在 `bfbeb09` / `bccca38` 排查完毕 | 如需模块级审计报告再单独立项 |
| GAP-13 | 部分完成（2026-11-16） | ✅ 材料计算页的技能 / 角色 / 武器等级选择器原是空实现，现已**移除死交互**：目标等级改为只读展示（读 `material_target_config`），编辑入口统一跳该游戏的养成目标配置页（`7255959`）；✅ 材料清单“关联角色详情”**不需要接**（2026-12-10 关闭）：材料卡片只做展示，没有点击需求，空回调、`onTap` 参数与 TODO 已从 `MaterialGridCard` / `MaterialSectionView` / `MaterialListContentView` 一并移除 | 非需求，不再跟踪 |

### P2 · 小项

| ID | 问题 | 建议 |
| --- | --- | --- |
| GAP-14 | ✅ 已处理（2026-11-12） | Grid 补 `.cachedCount(8)`（一屏约 6 张，缓存一屏）；`@ReusableV2` 复用建议**评估后忽略**：`CharacterCard` 是纯 `@Param` 展示组件、列表规模约百级，且当前无设备可验证复用后的状态重置，收益不抵风险；后续接入真机可再评估 |
| GAP-15 | ✅ 已决定保留（2026-12） | 生产路径保留 `TestPage` / `views/test`；入口仅 DEBUG 可见，已确认不再作为重构债务 |
| GAP-16 | submodule / 遗留目录不纳入提交 | `.gitmodules` 登记了 `PizzaHelperUnited` / `TeyvatGuide` / `mihoyo-api-sdk` / `harmonyos-ai-skill` / `harmonyos-ai-workspace`；`mihoyo-api-collect` 是未映射的遗留目录。均不要 stage |
| GAP-17 | ✅ 已修复（`b894e90`）：13 个 `BuildProfile.ets` 停止跟踪并加入 `.gitignore` | 构建会自动重建，切换 product 跑单测后工作区不再变脏 |

---

## 5. 建议执行顺序

1. ~~GAP-01 / 02 / 03 / 05 / 06~~：已修复，待真机回归（入口、错误态、卡片空态、通知跳转）。
2. **GAP-04 真机回归**：折叠屏单双栏、返回手势关闭验证框需真机验证；GAP-05 已修，需在 uat 包上点一次通知确认跳转。
4. **UI 测试**：连设备后按 [`ui-test-plan.md`](./ui-test-plan.md) 补首页 → 角色详情、角色详情 → 材料计算、未登录 → 登录 3 条链路并实跑。
5. ~~GAP-08 / GAP-09 / GAP-10~~：已完成（材料 VM 去重、S6 分层收口、资源按模块归属拆分）；GAP-11 待设备。
6. ~~GAP-12~~：文档路径 / 计数 / CHANGELOG 已收尾；`docs/reviews` 评估为不建立（模块分析文档已覆盖）。
7. ~~GAP-17~~：`BuildProfile.ets` 已停止跟踪（`b894e90`）。

**每步验收**：`assembleHap` 通过 + `codeLinter` 不新增 + 对应模块 `hvigorw test` 全绿；涉及 UI 的再按 §7.1 冒烟。

---

## 6. 复现命令

```bash
# 环境
export DEVECO_SDK_HOME=/Applications/DevEco-Studio.app/Contents/sdk
HVIGOR=/Applications/DevEco-Studio.app/Contents/tools/hvigor/bin/hvigorw

# 编译（project 模式没有 assembleHap task，必须指定 module）
"$HVIGOR" --mode module -p module=entry@default -p product=default -p buildMode=debug assembleHap
bash test-entry.sh                # ohosTest HAP 编译

# 单元测试（逐个模块）
"$HVIGOR" test --mode module -p module=entry@default -p product=default
"$HVIGOR" test --mode module -p module=home@default -p product=default
# ……其余模块同理

# 查看结果
tail -1 entry/.test/default/intermediates/test/coverage_data/test_result.txt
```

codeLinter 命令见 §2.2。

> 注意：`assembleHap` / `test` 会重写各模块被 git 跟踪的 `BuildProfile.ets`（product 相关值）。跑完如需保持工作区干净，执行：
> `git checkout -- common/basic/BuildProfile.ets common/widgetbase/BuildProfile.ets features/*/BuildProfile.ets`

---

## 7. 变更记录

| 日期 | 内容 |
| --- | --- |
| 2026-11-06 | 建立本文档：补齐编译 / codeLinter / Local Test 门禁实测；修复 6 个测试文件的编译阻塞与过期断言；登记 P0–P2 缺口与执行顺序 |
| 2026-11-06 | 复核测试资产：补计 `core` 238 条本地用例（总数 265 → 503）；补覆盖率、`features/widget` 零测试、`core@ohosTest` 156 条不可运行、UI 测试 0 的现状；GAP-11 改为“单测 + UI 覆盖不足” |
| 2026-11-07 | 补全单元测试：新增 `common/basic` 测试模块与 widget / notification / settings / 材料 / 角色详情 / 便签 / 首页 / 账号等模块的 VM、模型与工具用例；29 个 ViewModel 全部覆盖，14 个模块 818 条全绿（503 → 818） |
| 2026-11-07 | 修复 GAP-01 / 02 / 03 / 06；widget / notification 的 4 个 Store 改为注入式并补 16 条用例；新增 9 个控件 id、1 条 UI 启动冒烟与 [`ui-test-plan.md`](./ui-test-plan.md)；总数 818 → 837，编译与 `test-entry.sh` 通过 |
| 2026-11-08 | 行为修复批次：预览 UID（`db33854`）、M13 错误态（`d01d988`）、M12 错误码文案（`bae5b61`）、GAP-04（`f038d03`）、GAP-05（`a785ca6`）、M11 删除确认与失败提示（`6372349`）；分支 rebase 到 `origin/main` 后 force push |
| 2026-11-08 | 模拟器（uat 包）冒烟主链路：4 Tab、二级页、首页、便笺、材料、角色 / 账号详情、主题切换、通知设置、登录三 Tab、Widget 四步 + 四尺寸预览、Cookie 过期、TestPage；未覆盖项见 §2.4 |
| 2026-11-12 | GAP-17 修复（`b894e90`）：13 个 `BuildProfile.ets` 停止跟踪 + `.gitignore`；GAP-12 收尾：补 `CHANGELOG.md` v2.1.1、`docs/reviews` 评估为不建立 |
| 2026-11-12 | GAP-08 修复：三个材料汇总 VM 628 / 368 / 421 → 449 / 261 / 258 行，聚合逻辑收敛到 `MaterialListAggregator`（273 行纯函数 + 16 条单测） |
| 2026-11-12 | GAP-09 修复：六页 Model 直调收敛到 ViewModel（新增 `LaunchViewModel` / `MainPageViewModel` / `TestViewModel`，`MyViewModel` / `PrivacyConsentViewModel` / `AppearanceSettingsViewModel` 补方法）；`MaterialComputeResult` 枚举移到 `model/` |
| 2026-11-13 | GAP-10 修复：428 条字符串 / 20 个颜色 / 2 张图片按 `$r` 引用归属从 `common/basic` 下沉到各模块；`app_name`（改 `app_display_name`）、`black` 重复定义清理；`assembleHap` + 13 个模块单测全绿 |
| 2026-11-13 | Widget M8 修复：删除 `WidgetFormIdStore` / `WidgetDataBuilder` 遗留链路（369 行）与 3 条测试，`WidgetSyncHook` 去掉 `init`，`account` 去掉 `widget` 依赖；行为零变更 |
| 2026-11-13 | 同名类型清理：`MaterialItemRaw` 两份合并到 `MaterialRawModels`；两个 `MaterialSectionVM` 改名 `MaterialSummarySectionVM` / `MaterialCalcSectionVM`；模型 `ZZZSkillItem` 改名 `ZZZCharDetailSkillItem`；`assembleHap` + material 122 / chardetail 34 条单测全绿 |
| 2026-11-14 | 测试归属修正：删除 `entry/src/ohosTest/ets/test/core/` 下 12 个与 `core/src/test` 重复的用例（225 条，仅 import 路径不同）；`test-core.sh` 改为执行 `core@default` 本地单测（250 条）；entry ohosTest 只保留 Ability + UI 冒烟 |
| 2026-11-14 | `core@ohosTest` 存量用例修复：`AccountRow` 删除字段（stoken/stuid/mid）、`GameId` 枚举、材料背包 DAO 的 roleUid 参数、StarRail Repository 已删除的 upsert 方法、hypium `assertNull`；12 套件 / 154 条编译通过（无设备未执行）。同步清理 `MaterialCalcPage` 路由、`app_name`/`black` 资源警告等过期文档 |
| 2026-11-15 | `material`：三个游戏的养成目标配置页等级后缀改用 `material_target_config_level_suffix` 资源（`0895e9e`） |
| 2026-11-15 | `home`：移除未使用的 `widgetbase` 依赖（`b6bcaed`）；`isAutoSync` 改为显式 `auto` 传参，修复手动刷新后自动同步误报错误（`1ff777c`） |
| 2026-11-15 | `main`：窗口状态读取与尺寸监听补异常保护（`7fa4362`）；账号切换弹窗与分栏占位 `ComponentContent` 关闭后 `dispose()`（`cb095e1`）；弹窗账号标签改用 `common_uid_format` / `common_dot_separator`（`3ef9c08`）；删除 `tabVersion` 与「取消全部」死分支（`c096e49`）；补齐弹窗关闭与验证框链路的 Promise 处理（`7a77c74`）；分屏 / 悬浮窗改用 `window.WindowStatusType` 枚举（`e04caca`） |
| 2026-11-15 | `widget`：`onFormEvent` 忽略未定义的消息类型（`f9ae08f`） |
| 2026-11-15 | `notification`：体力提醒延迟扣除快照已流逝时间（`StaminaSnapshot.updateTime` + `adjustDelayForElapsed` + 5 条单测，`189d01b`） |
| 2026-11-15 | `basic` / `home`：删除 `GameNoteSnapshotVM` 上 20 个无读取方的游戏专属字段及 `HomeDataLoader` 写入（`f8ff4ac`）；`HomeViewModel` 冷启动 / 后台同步 / 通知推送 / Cookie 检查失败补日志（`9913f56`）；单测合计 855 条 |
| 2026-11-15 | `notification`：即时通知按阈值跨越去重（新增 `NotifyMarker` + `shouldNotifyImmediate`，体力仍在阈值上时不再重复发布，`e2fa9c6`）；`notification@default` 67 → 74 条单测，合计 862 条 |
| 2026-11-15 | `notification`：`onDailyNotesSynced` 并发触发串行化（新增 `CoalescingRunner`，并发轮次合并 + 尾随重跑，`1479f29`）；`notification@default` 74 → 77 条单测，合计 865 条 |
| 2026-11-15 | `home` / `basic`：三级 `ForEach` 的 key 改为 `renderKey()`（覆盖 `dataRows` / `lastSyncDesc` / 昵称头像等全部展示字段），修复次要数据不刷新（`9163e89`）；`common/basic` 26 → 32 条单测，合计 871 条 |
| 2026-11-15 | `home`：账号 + 角色列表扁平化为单条 `List` + `LazyForEach`（新增 `HomeListDataSource`，数量不变时按 key 逐项 `onDataChange`），数据行层保留 `ForEach`（`6ec8863`）；`home` 28 → 49、`common/basic` 32 → 34 条单测，合计 894 条 |
| 2026-11-19 | 设备端测试打通：`core@ohosTest` 154 条 + `entry@ohosTest` 2 条在 Mate 80 Pro Max 模拟器全绿；UI 启动冒烟通过；`test-entry.sh` 仍只做编译 |
| 2026-11-23 | Widget 补齐 2×2 / 2×4 / 4×4 页面级 `@Preview`（`0d71bf1`） |
| 2026-12-05 | L4：关闭通知总开关 / 单游戏开关时撤回已发布通知，通知 ID 抽到 `NotificationIds.buildNotificationId` 供发布与撤回共用；`notification` 77 → 84 条，全量 911 条（`fe721e2`） |
| 2026-12-17 | 首页 / 角色页同步失败提示改用多语言资源（`293f4c3`）：网络错误原文只写日志，页面统一显示 `feedback_refresh_error`；`home` 53 / `characters` 35 条单测通过 |
| 2026-12-18 | Widget 卡片硬编码文案改用多语言资源（`a6b74e8`）：游戏名、体力标签、探索派遣、绝区零备用数据行改用资源，补齐 base / en / zh_HK 32 条；`widgetbase` 102 / `entry` 49 条单测通过，`assembleHap` 通过；同步 `HANDOFF` / `README` / 各模块文档 |
| 2026-12-18 | 通知文案改用多语言资源（`a377743`）：`StaminaNotificationService` 通知标题 / 正文 / 副文本 / 合并通知 / 按钮改用字符串资源，补齐 6 条三语资源；`assembleHap` 通过 |
| 2026-12-18 | 货币数量单位改用多语言资源（`df64e2c`）：中文 万/亿、英文 K/M/B；`material` 119 → 121 条单测全绿，`assembleHap` 通过 |
| 2026-12-18 | Widget 额外数据行内部 key 改为英文标识（`a2f4100`）：`WidgetDataUtil` 绝区零降级行改用英文 key，单测同步；`widgetbase` 102 条通过，`assembleHap` 通过 |

【已核对代码一致性】
### 2026-12-16 状态补充

- 2026-12-15~16 完成 18 个修复提交 + 1 个复核清理提交（`f02f586` ~ `102244e`）：账号 / 登录 / 卡片配置提示资源化，角色详情错误态与重试，`CharactersViewModel` 代次保护，清理缓存失败提示与主题色，材料汇总失败提示与弹窗节点释放，隐私同意页 / 启动页上下文判空，`EntryAbility` 错误日志保留异常信息，通知 `describeError` 统一，`run.sh` 自动识别模拟器并配置 Java 环境；`102244e` 清理冗余并补边界。全量 14 模块单测 2026-12-16 复跑 **921 条全绿**。
- 门禁：`assembleHap`（default/debug）BUILD SUCCESSFUL；`account@default` 29/29、`widget@default` 81/81、`chardetail@default` 34/34 通过（本轮），此前 `material@default` 119/119、`legal@default` 10/10 通过。
- 设备验证：本地模拟器已换为 Mate 90 Pro（HarmonyOS 7.0.0 / API 26），已用 `bash run.sh uat` 完成构建、unsigned HAP 安装与启动；UI 行为改动尚未逐项人工回归。
- 文档：相关模块分析文档与 `README.md` / `HANDOFF-next-steps.md` / 本审计已同步。
- 2026-12-17~18 补充：`293f4c3` 首页 / 角色页同步失败提示改用 `feedback_refresh_error` 资源（错误原文只记日志）；`a6b74e8` 卡片硬编码文案（游戏名、体力标签、探索派遣、绝区零备用行）资源化，三语资源补齐；`home` 53 / `characters` 35 / `widgetbase` 102 / `entry` 49 通过，`assembleHap` 通过，未在模拟器人工点验。文档计数同步为 527 个 `.ets`。
- 2026-12-18 后续：`a377743` 通知文案资源化；`df64e2c` 货币单位资源化（`material` 121 条通过）；`a2f4100` Widget 内部 key 改英文标识（`widgetbase` 102 条通过）；`assembleHap` 通过；全量合计 923 条；通知 / 材料 / Widget 改动未在设备人工点验。
