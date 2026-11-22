# devices-widgets

## Purpose

小智音箱绑定与引导、桌面 Widget 交互，以及 Web 首页输入模式相关行为。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: web-home-enter-submit -->

### Requirement: Web 端 Enter 提交

The system SHALL, on Web only, treat the **Enter** key as submitting the primary natural-language input when the input is in a submittable state, with behavior equivalent to pressing the visible submit control.

#### Scenario: 单行输入按 Enter 提交

- **WHEN** Web 主输入为单行模式且文本非空，用户按下 Enter
- **THEN** 系统必须触发与点击「提交」相同的指令发送（Mock 或真实接口）

#### Scenario: 多行模式下的换行与提交

- **WHEN** 产品采用多行输入且约定 Shift+Enter 换行
- **THEN** Enter 仍必须触发提交，而 Shift+Enter 必须插入换行且不提前提交

### Requirement: 非 Web 端行为不变

The system SHALL NOT change mobile press-to-talk submission semantics beyond what this change explicitly adds.

#### Scenario: 移动端不受影响

- **WHEN** 用户在 Android 或 iOS 上使用语音主输入
- **THEN** Enter 键行为不得破坏既有按住说话流程

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: widget-hero-skip -->

### Requirement: Hero skip button SHALL use label 跳过 on small and large

On Android and iOS home widgets that display a prediction hero (small and large), the client MUST show a control labeled exactly「跳过」adjacent to the hero row, separate from the widget launch affordance. Medium widgets without a hero MUST NOT show this control. 在展示预测 hero 的 small/large 桌面小组件上，客户端 **必须** 在 hero 行旁展示文案恰为「跳过」的控件，且与打开 App 的点击分离；无 hero 的 medium **不得** 展示该控件。

#### Scenario: large 展示跳过

- **WHEN** large 小组件处于 ready 且存在 hero
- **THEN** UI MUST 显示文案为「跳过」的控件

#### Scenario: medium 无跳过

- **WHEN** medium 小组件展示 tip/recent
- **THEN** UI MUST NOT 显示「跳过」控件

### Requirement: Skip SHALL suppress event from hero only until new history

When the user activates「跳过」for the current hero `eventId`, the client MUST record a local skip for that id (S1) and MUST rebuild the widget payload so that hero excludes any still-skipped `eventId` (promoting the next non-skipped prediction when available), while `recentLast`（后续留意）MUST still be allowed to include skipped event ids. 用户对当前 hero 激活「跳过」时，客户端 **必须** 按 S1 记录本机 skip，并重建 payload，使 hero **不** 包含仍被 skip 的 `eventId`（有下一未 skip 预测则提升为 hero）；`recentLast`（后续留意）**必须** 仍可包含已 skip 的事件。

#### Scenario: 跳过后下一事件升为 hero

- **WHEN** 预测序列为 A、B、C（按 nextAt）且 hero 为 A
- **AND** 用户点击「跳过」
- **THEN** 新 payload 的 hero MUST 为 B（若 B 未 skip）
- **AND** `recentLast` MUST 仍可包含 A

#### Scenario: 跳过事件仍出现在后续留意

- **WHEN** 某 `eventId` 处于 skip 状态
- **AND** 客户端构建小组件 payload
- **THEN** hero MUST NOT 使用该 id
- **AND** `recentLast` MAY 包含该 id（按预测/lastAt 编排）

### Requirement: Skip lifetime SHALL clear on new history for that event

A skipped `eventId` MUST remain suppressed from hero until a newer history record for that event is observed (relative to the skip baseline) or the user logs out (skip store cleared). 被 skip 的 `eventId` **必须** 对 hero 保持抑制，直到观测到该事件相对 skip 基线更新的历史记录，或用户登出并清除 skip 存储。

#### Scenario: 新记录解除 skip

- **WHEN** 事件 A 已被跳过
- **AND** 本地历史出现 A 的更新记录（lastAt 新于 skip 基线）
- **AND** 随后刷新小组件
- **THEN** A MUST 重新有资格出现在 hero

#### Scenario: 登出清除 skip

- **WHEN** 用户登出
- **THEN** 本机 hero skip 存储 MUST 被清除

### Requirement: Skip interaction MUST NOT require opening the app UI

Activating「跳过」MUST invoke the home_widget interactivity / background path to update skip state and refresh the widget, and MUST NOT rely solely on launching the full foreground home UI as the only update path. 激活「跳过」**必须** 经 home_widget 交互/后台路径更新 skip 并刷新小组件，**不得** 仅依赖拉起前台首页作为唯一更新路径。

#### Scenario: 点击跳过刷新小组件

- **WHEN** 用户在桌面点击「跳过」
- **THEN** 客户端 MUST 更新 skip 状态并刷新小组件展示
- **AND** MUST NOT 将打开前台 App 作为完成跳过的唯一必要步骤

### Requirement: Older iOS without interactive widgets MUST keep launch-only behavior

On iOS versions where interactive widget buttons are unavailable, the widget MUST omit the「跳过」control and MUST retain existing tap-to-open behavior. 在不支持交互按钮的 iOS 版本上，小组件 **必须** 省略「跳过」控件，并 **必须** 保留既有点击打开行为。

#### Scenario: 旧系统无跳过按钮

- **WHEN** 系统不支持小组件交互 Button
- **THEN** small/large MUST NOT 展示「跳过」
- **AND** 整卡打开 App 行为 MUST 保持可用

### Requirement: Android release build MUST pass after native widget changes

Changes under `app/android/**` for the skip control MUST be verified with a successful `flutter build apk --release` before merge, and ProGuard rules MUST be updated if R8 reports missing classes for new receivers/components. 为跳过控件改动 `app/android/**` 时，合并前 **必须** 以成功的 `flutter build apk --release` 验证；若 R8 报 Missing class，**必须** 更新 proguard 规则。

#### Scenario: 合并前 release 构建

- **WHEN** 本变更包含 Android 原生小组件跳过相关改动
- **THEN** 合并前 MUST 完成 release APK 构建通过
---

### Requirement: Home prediction tip skip SHALL share widget hero skip store

When the feeding-home prediction tip bar activates「跳过」for the current tip `eventId`, the client MUST use the same local skip store, baseline, reconcile, and lifetime rules as desktop widget hero skip (`WidgetHeroSkipStore` / existing hero skip requirements). After skip, both the tip bar and the widget hero MUST exclude still-skipped ids and promote the next eligible prediction when available.

喂养顶栏预测贴士「跳过」**必须** 与桌面小组件 hero skip 共用存储与生命周期；跳过后顶栏与 hero **必须** 同步排除仍 skip 的事件并提升下一条。

#### Scenario: 顶栏跳过写入同一 store

- **WHEN** 用户在喂养顶栏对事件 A 点击「跳过」
- **THEN** 客户端 MUST 以与小组件 hero 相同的 skip 映射记录 A
- **AND** 顶栏 MUST 不再展示 A 直至 skip 按既有规则解除

#### Scenario: 小组件跳过影响顶栏

- **WHEN** 用户在桌面小组件对 hero 事件 A 点击「跳过」且 App 内 history/预测状态随后刷新
- **THEN** 喂养顶栏「最近下一步」MUST NOT 选用仍处于 skip 的 A

### Requirement: Background hero skip SHALL rebuild from prediction result snapshot not home pagination

When the user activates「跳过」on the desktop widget and the Flutter background interactivity callback runs, the client MUST rebuild the widget payload from the persisted prediction-result snapshot (plus `WidgetHeroSkipStore` S1 rules), and MUST NOT use feeding-home pagination disk cache (`HomeHistoryStore` / equivalent first-page history) as the default successful path to re-run `predictAllUpcoming`. Hero MUST exclude still-skipped ids and promote the next non-skipped prediction when available; `recentLast` MUST still be allowed to include skipped event ids. This path MUST be shared by Android and iOS (same Dart callback).

用户在桌面激活「跳过」且后台回调执行时，客户端 **必须** 基于已持久化的预测结果快照（叠加 S1 skip）重建 payload；**不得** 将喂养分页磁盘历史作为默认成功路径整包重算预测。hero **必须** 排除仍 skip 的 id 并在可用时提升下一条；`recentLast` **必须** 仍可含已 skip id。Android 与 iOS **必须** 共用同一 Dart 回调。

#### Scenario: 有快照时跳过不读喂养分页主路径

- **WHEN** 本地已存在前台 sync 写出的预测结果快照
- **AND** 用户在 Android 或 iOS 桌面 large/small 小组件点击「跳过」
- **THEN** 后台重建 MUST 使用该快照生成新 hero / `recentLast`
- **AND** MUST NOT 以 `HomeHistoryStore.loadSnapshot`（或等价分页缓存）作为本次成功重建的主历史输入

#### Scenario: large 跳过后仍保持 large 预算深度

- **WHEN** 跳过前 large 小组件展示的 `recentLast` 长度为 6（或第二行已可见）
- **AND** 快照中可重建的候选不少于跳过前深度
- **AND** 用户点击「跳过」
- **THEN** 新 payload 的 `recentLast` 长度 MUST 仍达到 large 预算（最多 6，在候选充足时）
- **AND** native large 渲染 MUST 仍可展示两行后续留意（不得无故塌成仅 3 槽可视）

#### Scenario: 双端同一 Dart 路径

- **WHEN** 分别在 Android 与 iOS 上对 large 小组件执行「跳过」
- **THEN** 两端 MUST 均进入同一 `homeWidgetInteractiveCallback` / `applyWidgetHeroSkipAndRefresh`（或等价共享实现）
- **AND** 槽位深度与 hero 晋升语义 MUST 一致（不依赖单端 native 特例逻辑）

### Requirement: Snapshot-missing skip SHALL degrade without shallow full repredict as success

When the prediction-result snapshot is missing or unreadable, background skip MUST still record the S1 skip, MUST prefer rebuilding from the last pushed widget payload (promote next from `recentLast` when possible) so large slot count does not collapse solely due to missing snapshot, and MUST log the degradation via `AppDebugLog.homeWidget`. The client MUST NOT treat a full `predictAllUpcoming` run seeded only by feeding-home pagination cache as the preferred successful recovery.

快照缺失或不可读时，后台跳过 **必须** 仍写入 S1 skip，**必须** 优先基于上一份已推送 payload 重建（在可能时从 `recentLast` 晋升），避免仅因缺快照导致 large 槽位塌缩，并 **必须** 经 `AppDebugLog.homeWidget` 记录降级。客户端 **不得** 将仅以喂养分页缓存为输入的整包 `predictAllUpcoming` 当作首选成功恢复路径。

#### Scenario: 无快照时用上一 payload 晋升

- **WHEN** 预测结果快照为空或损坏
- **AND** 上一份 ready payload 含 hero A 与非空 `recentLast`
- **AND** 用户点击「跳过」
- **THEN** 客户端 MUST 记录 A 的 skip
- **AND** 新 hero MUST 为 `recentLast` 中下一条可用预测（若存在）
- **AND** MUST 打 `AppDebugLog.homeWidget` 降级日志
- **AND** MUST NOT 将「仅 HomeHistoryStore + predictAllUpcoming」作为该次首选成功路径
---
---
---
---
---
---
---
---
---

<!-- migrated-from: widget-skip-interactivity-wiring -->

### Requirement: Android host SHALL register home_widget background components

The Android application manifest MUST declare `es.antonborri.home_widget.HomeWidgetBackgroundReceiver` (exported, intent-filter action `es.antonborri.home_widget.action.BACKGROUND`) and `es.antonborri.home_widget.HomeWidgetBackgroundService` (with `BIND_JOB_SERVICE` permission) so that widget「跳过」background broadcasts can start the Flutter interactivity callback. Android 应用 Manifest **必须** 声明 `HomeWidgetBackgroundReceiver`（exported，action `BACKGROUND`）与 `HomeWidgetBackgroundService`（`BIND_JOB_SERVICE`），使小组件「跳过」后台广播能启动 Flutter 交互回调。

#### Scenario: Manifest 含后台 Receiver 与 Service

- **WHEN** 检查合并后的应用 AndroidManifest
- **THEN** MUST 存在 `HomeWidgetBackgroundReceiver` 与对应 BACKGROUND intent-filter
- **AND** MUST 存在 `HomeWidgetBackgroundService`

#### Scenario: 跳过可触发交互回调

- **WHEN** 已安装含上述组件的构建，且 App 曾冷启并完成 `registerInteractivityCallback`
- **AND** 用户点击 small/large 小组件「跳过」
- **THEN** Dart interactivity 路径 MUST 被调用（可经 Debug 日志 `interactivity skip` 观测）
- **AND** 小组件 hero MUST 按既有 skip 规则更新（有下一预测时前置）

### Requirement: Skip control MUST NOT be the sole launch-app click target conflict

After background wiring is fixed, the「跳过」control MUST retain a dedicated background PendingIntent and MUST NOT rely only on a parent view whose only action is launching the app. 后台接线修复后，「跳过」控件 **必须** 保留独立的后台 PendingIntent，**不得** 仅依赖「唯一动作为打开 App」的父级点击。

#### Scenario: 跳过不依赖整卡打开作为唯一路径

- **WHEN** 用户点击「跳过」
- **THEN** 完成跳过 MUST NOT 以打开前台 App 为唯一必要步骤

### Requirement: iOS skip wiring SHALL keep background intent prerequisites

For iOS builds that include interactive widgets, the project MUST keep (or restore if missing): dual-target `WidgetBackgroundIntent` (or equivalent) calling `HomeWidgetBackgroundWorker`, AppDelegate `setPluginRegistrantCallback` for iOS 17+, and a Widget Extension link against `home_widget` / the Flutter-generated plugin package as required by the integration path (CocoaPods or SPM). 含交互小组件的 iOS 构建 **必须** 保持（缺失则恢复）：双 target 的 `WidgetBackgroundIntent`（或等价）调用 `HomeWidgetBackgroundWorker`、iOS 17+ AppDelegate `setPluginRegistrantCallback`，以及 Extension 按集成路径链接 `home_widget` / Flutter 生成插件包。

#### Scenario: Intent 与插件注册仍在

- **WHEN** 审查 iOS Runner 与 PangbaoWidget 源与 CI target 脚本
- **THEN** AppIntent 源 MUST 属于 Runner 与 Extension（或等价双 target）
- **AND** AppDelegate MUST 在可用系统版本注册 `HomeWidgetBackgroundWorker.setPluginRegistrantCallback`

#### Scenario: Extension 可解析 home_widget

- **WHEN** 构建含「跳过」Button 的 Widget Extension
- **THEN** Extension MUST 能链接/导入 `home_widget`（构建不得因缺少该模块而失败）

### Requirement: Android release build MUST pass after manifest wiring

After adding the background receiver/service declarations, `flutter build apk --release` MUST succeed before merge, and ProGuard keep rules for the background classes MUST remain in effect if R8 would otherwise strip them. 增加后台 receiver/service 声明后，合并前 **必须** `flutter build apk --release` 成功；若 R8 会剥离后台类，ProGuard keep **必须** 继续生效。

#### Scenario: release 构建通过

- **WHEN** 完成本 change 的 Android Manifest 改动
- **THEN** 合并前 MUST 完成 release APK 构建通过
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: xiaozhi-speaker-binding -->

### Requirement: 小智音箱绑定管理页

The client SHALL provide a logged-in「小智音箱」management screen that lists the current user's Xiaozhi MCP bindings and supports add, rename alias, and delete. The client MUST call gateway App APIs under `/device/app/api/xiaozhi-mcp/bindings` and MUST NOT connect directly to `xiaozhi-mcp-service`. 客户端 **必须** 提供已登录「小智音箱」管理页，经 gateway 完成绑定列表与增删改，**不得**直连 mcp 服务。

#### Scenario: 进页加载列表

- **WHEN** 已登录用户打开小智音箱管理页
- **THEN** 客户端 MUST 请求绑定列表并展示每条的备注、脱敏 token、音箱 MAC
- **AND** 响应 MUST NOT 在 UI 中展示完整 mcpToken 明文（添加表单提交前输入除外）

#### Scenario: 连接态绿红灯

- **WHEN** 列表项 `connected` 为 true
- **THEN** 客户端 MUST 以「已连接」视觉（如绿灯）展示
- **WHEN** `connected` 为 false 或字段缺失按未连接处理
- **THEN** 客户端 MUST 以「未连接」视觉（如红灯）展示，且 MUST NOT 引入第三态黄灯

#### Scenario: 改备注与删除

- **WHEN** 用户更新某条自有绑定的备注或删除该绑定
- **THEN** 客户端 MUST 分别调用 PUT alias / DELETE 接口
- **AND** 成功后 MUST 刷新或更新列表

### Requirement: 添加绑定必填字段与落点

When adding a binding, the client MUST submit non-empty `alias`, `speakerMac`, and `mcpToken` to `POST /device/app/api/xiaozhi-mcp/bindings`. The client MUST NOT send a client-chosen `deviceNo`; feeding device fallthrough MUST remain server-derived. 添加时 **必须** 提交备注、MAC、mcpToken；**不得**由客户端指定他人 deviceNo。

#### Scenario: 成功添加

- **WHEN** 用户已具备添加资格（已开通或试用可用）、已绑宝宝，并提交合法三字段
- **THEN** 客户端 MUST POST 绑定并在成功后刷新列表

#### Scenario: 未绑宝宝禁止添加

- **WHEN** 当前账号未绑定宝宝设备
- **THEN** 客户端 MUST 禁用或拒绝添加，并引导前往绑机流程
- **AND** MUST NOT 在未绑机时成功发出添加请求（或发出后仅展示服务端错误且不假装成功）

### Requirement: 同 MAC 再添加视为更新

The client SHALL treat re-submitting the same speaker MAC as a save that may update the token on the server (upsert). After success the client MUST refresh the list so the user sees a single row for that MAC. 同 MAC 再提交视为服务端可更新 token；成功后 **必须** 刷新列表，同一 MAC 仍为一条。

#### Scenario: 换密后列表仍一条

- **WHEN** 用户对已存在的音箱 MAC 再次提交新的 mcpToken（及备注）且服务端成功
- **THEN** 客户端 MUST 刷新列表且该 MAC 不得因客户端逻辑被展示为两条

### Requirement: 未连接绑定 MUST 可手动重连

When a binding row reports `connected=false`, the client MUST present a reconnect affordance. On user confirm/tap, the client MUST call `POST /device/app/api/xiaozhi-mcp/bindings/{id}/reconnect` with the authenticated App session. On success, the client MUST notify the user that reconnect was triggered and MUST refresh the bindings list. Success MUST NOT be interpreted as immediate `connected=true`. When `connected=true`, the client MUST NOT require showing the reconnect affordance. 未连接绑定 **必须** 提供重连入口并调用 go reconnect API；成功仅表示已触发，**不得** 假定立刻已连接；已连接 **不得** 强制展示重连。

#### Scenario: 未连接显示重连

- **WHEN** 绑定列表项 `connected=false`
- **THEN** UI MUST 展示可点击的「重连」入口

#### Scenario: 点击触发 API 并刷新

- **WHEN** 用户点击某绑定的「重连」且请求成功
- **THEN** 客户端 MUST 调用 `POST /device/app/api/xiaozhi-mcp/bindings/{id}/reconnect`
- **AND** MUST 提示已触发重连
- **AND** MUST 刷新绑定列表

#### Scenario: 已连接无重连入口

- **WHEN** 绑定列表项 `connected=true`
- **THEN** UI MUST NOT 展示「重连」作为必要操作（可不渲染该按钮）
---
---
---
---
---
---

### Requirement: Xiaozhi solid primary actions SHALL use AppColor.onFill like the feeding sheet

On the Xiaozhi speaker management screen, solid primary actions including「添加音箱」and the alias-edit dialog「保存」(and equivalent solid confirm actions on the same surfaces) SHALL set label color with `AppColor.onFill(context, fill)` where `fill` is the button’s painted background (typically `colorScheme.primary` or a deliberate alpha variant of primary used as the fill). They MUST follow the same pairing pattern as the feeding event-record sheet confirm button, and MUST NOT use only `AppColor.onPrimary` when that would ignore the painted fill. 小智「添加音箱」/改备注「保存」等实心主钮字色 **必须** 为 `AppColor.onFill(context, fill)`，与喂养记录确认钮同范式。

#### Scenario: 添加音箱夜空可读

- **WHEN** 夜空主题下展示「添加音箱」实心钮
- **THEN** 文案色 MUST 为相对其绘制底的 `AppColor.onFill`
- **AND** 与喂养弹窗保存/确认钮调用形态一致

#### Scenario: 改备注保存夜空可读

- **WHEN** 用户打开改备注弹层并看到「保存」
- **THEN** 「保存」文案色 MUST 为 `AppColor.onFill(context, fill)`（`fill` 为该钮背景）
---

<!-- migrated-from: xiaozhi-speaker-buy-howto -->

### Requirement: 小智音箱页须说明硬件自购前提

The Xiaozhi speaker management screen SHALL show a short capability note that the user must purchase a Xiaozhi speaker themselves before using binding, and that the App provides unlock/binding only (not hardware). The note MUST include a help control (e.g. `?`) that navigates to the purchase howto surface. 小智音箱管理页 **必须** 展示「须自行采购音箱」类能力说明，并提供进入购买说明的帮助入口。

#### Scenario: 进页可见说明与帮助

- **WHEN** 已登录用户打开小智音箱管理页
- **THEN** 页面 MUST 展示自行采购硬件相关说明
- **AND** MUST 提供可进入「如何购买」说明的帮助控件

#### Scenario: 点击帮助进入购买说明

- **WHEN** 用户点击该帮助控件
- **THEN** 客户端 MUST 导航至购买说明页（如 `/settings/xiaozhi-speaker/howto-buy`）

### Requirement: 购买说明页短文与群二维码

The purchase howto page SHALL explain self-purchase of compatible Xiaozhi speakers and that users may join the official WeChat group to ask about buying. When feature catalog `inviteGroupQrUrl` is non-empty after load, the page MUST show the group QR image (resolved like invite howto). When the URL is empty/absent, the page MUST still show the text guidance and MUST NOT show a broken QR placeholder. When the QR image fails to load, the client MUST hide the entire QR block including its caption. 购买说明页 **必须** 含自购与进群咨询说明；有非空群 URL 时展示二维码；URL 空或加载失败时 **不得** 展示破损占位。

#### Scenario: 有群 URL 展示二维码

- **WHEN** catalog 已加载且 `inviteGroupQrUrl` 非空
- **THEN** 购买说明页 MUST 展示可扫码的群二维码（或等价全屏预览入口）
- **AND** 文案 MUST 引导用户进群咨询购买相关问题

#### Scenario: 无群 URL 仅文字

- **WHEN** catalog 无 `inviteGroupQrUrl` 或为空
- **THEN** 购买说明页 MUST 仍展示自购/咨询相关文字
- **AND** MUST NOT 展示无效二维码框

#### Scenario: 图片加载失败隐藏整块

- **WHEN** 群二维码图片加载失败
- **THEN** 客户端 MUST 隐藏该二维码区块（含其标题/说明），不得只留空图框

### Requirement: 购买说明与字段帮助分离

The purchase howto MUST NOT be merged into the MAC or MCP token field-help screens; those screens MUST remain focused on console copy-paste guidance. 购买说明 **不得** 与 MAC/MCP 字段帮助页合并。

#### Scenario: 字段帮助不含购买主路径

- **WHEN** 用户从添加表单打开 MAC 或 MCP 接入点帮助
- **THEN** 该帮助页 MUST NOT 以购买硬件/群购为主内容（购买入口保留在管理页能力说明）

### Requirement: 购买说明路由须登录门禁

Access to the purchase howto route MUST require login consistently with the Xiaozhi speaker management routes. 购买说明路由 **必须** 与小智音箱管理页同样要求登录。

#### Scenario: 未登录不可直达

- **WHEN** 未登录用户试图打开购买说明路由
- **THEN** 客户端 MUST 按既有登录门禁拦截或引导登录
---
---
---
---
---
---
---

<!-- migrated-from: xiaozhi-speaker-field-help -->

### Requirement: MAC 与 MCP 接入点字段帮助入口

On the add-binding form, the speaker MAC field and the Xiaozhi MCP endpoint/token field MUST each expose a help control (e.g. `?` icon). Tapping the control MUST open a field-explanation surface with short copy and instructional images so the user can see where to copy the value in the Xiaozhi console. 添加表单中 MAC 与 MCP 接入点字段旁 **必须** 提供帮助入口，点击后展示说明与步骤图。

#### Scenario: 打开 MAC 帮助

- **WHEN** 用户在添加表单点击 MAC 字段帮助
- **THEN** 客户端 MUST 展示如何从「小智控制台」智能体「设备」列表获取 MAC 的说明
- **AND** MUST 展示本地图 `assets/images/mac_1.png` 与 `assets/images/mac_2.png`（顺序对应进入设备页 → 定位 MAC）

#### Scenario: 打开 MCP 接入点帮助

- **WHEN** 用户在添加表单点击 MCP 接入点/token 字段帮助
- **THEN** 客户端 MUST 展示如何从智能体「配置」→「扩展能力」→「MCP接入点」复制接入点的说明
- **AND** MUST 展示本地图 `assets/images/token_1.png` 与 `assets/images/token_2.png`（顺序对应进入配置 → 复制接入点）

#### Scenario: 帮助不泄露完整 token

- **WHEN** 用户查看字段帮助页
- **THEN** 帮助内容 MUST NOT 写入或回显用户已输入的完整 mcpToken
- **AND** 步骤图可为控制台截图（含脱敏示例）

### Requirement: 添加表单输入控制器生命周期

Any dialog, glass overlay, or modal sheet used to collect alias / MAC / mcpToken MUST own its `TextEditingController`（and FocusNode if created）in that overlay's `State.dispose`, consistent with `dialog-text-controller-lifecycle`. 含输入的添加弹层 **必须** 由弹层 State 持有并释放 controller。

#### Scenario: 关闭添加表单无 disposed 断言

- **WHEN** 用户打开添加表单后取消或提交关闭
- **THEN** 客户端 MUST NOT 抛出 `TextEditingController was used after being disposed`
---
---
---
---
---
---
---

<!-- migrated-from: xiaozhi-speaker-guide-videos -->

### Requirement: Client SHALL load guide videos on Xiaozhi speaker screen

When the user opens the Xiaozhi speaker management screen while logged in, the client SHALL call `GET /cash/app/api/xiaozhi-mcp/guide-videos` with Bearer auth. The client MUST also refresh this list when the screen’s pull-to-refresh runs. The response `list` items MUST be treated as guidance entries with at least `slot`, `title`, and `videoCdnUrl`; `coverCdnUrl` MAY be used as a list cover. Items missing a usable `videoCdnUrl` MUST be omitted from rendering.

进入小智音箱页（已登录）MUST 拉取引导视频清单；下拉刷新 MUST 重拉；无有效 `videoCdnUrl` 的项 MUST NOT 展示。

#### Scenario: Fetch on enter

- **WHEN** 已登录用户进入小智音箱管理页
- **THEN** 客户端 MUST 发起 `GET /cash/app/api/xiaozhi-mcp/guide-videos`

#### Scenario: Refresh reloads list

- **WHEN** 用户在该页下拉刷新
- **THEN** 客户端 MUST 再次拉取引导视频清单

### Requirement: Empty or failed guide list SHALL hide all guide entries

When the guide-videos `list` is empty after a successful response, OR when the request/parse fails, the client MUST NOT render any guide-video entry UI (including placeholders for「了解能力 / 绑定教学」). Fetch failure MUST be treated the same as an empty list for entry visibility (MUST NOT leave a broken entry row). The existing purchase howto help control and「绑定后可以做什么」body copy MUST remain available independently of the guide list.

`list` 空或拉取/解析失败时 MUST 完全不渲染引导视频入口；失败 MUST 视同空列表；购买 `?` 与能力说明正文 MUST 不受影响。

#### Scenario: Empty list hides entries

- **WHEN** GET 成功且 `list` 为空
- **THEN** 「绑定后可以做什么」卡 MUST NOT 展示任何引导视频入口行

#### Scenario: Failure hides entries

- **WHEN** GET 失败或响应无法解析
- **THEN** 客户端 MUST NOT 展示引导视频入口，且 MUST NOT 以破损占位代替

### Requirement: Guide entries SHALL appear at bottom of capability glass card

When at least one valid guide item exists, the client SHALL render those entries at the **bottom** of the existing「绑定后可以做什么」glass panel, below the capability body copy. Each entry MUST display the server-provided `title` (MUST NOT require hard-coded Chinese labels keyed only by `slot` for display). When `coverCdnUrl` is present, the client MAY show it as cover art for the row.

有有效项时 MUST 渲染在能力说明玻璃卡底部；展示 MUST 用服务端 `title`；封面 MAY 用 `coverCdnUrl`。

#### Scenario: Entries under capability copy

- **WHEN** `list` 含两项有效视频
- **THEN** 两行入口 MUST 出现在「绑定后可以做什么」卡内文案下方，且标题分别为各项 `title`

### Requirement: Tapping a guide entry SHALL open fullscreen playback

When the user taps a guide entry, the client SHALL navigate to a fullscreen playback surface that plays that item’s `videoCdnUrl`. The playback route MUST require login consistently with the Xiaozhi speaker management routes. The client MUST dispose the player when leaving the playback surface.

点击入口 MUST 进全屏播放 `videoCdnUrl`；路由 MUST 要求登录；离开 MUST dispose 播放器。

#### Scenario: Open fullscreen player

- **WHEN** 用户点击某引导项且 `videoCdnUrl` 非空
- **THEN** 客户端 MUST 打开全屏播放页并尝试播放该 URL

#### Scenario: Login gate on playback route

- **WHEN** 未登录用户试图打开引导播放路由
- **THEN** 客户端 MUST 按与小智音箱页一致的登录门禁处理
---
---
---
---
---
---
---

<!-- migrated-from: xiaozhi-speaker-unlock -->

### Requirement: 开通态查询与四态展示

The client SHALL load Xiaozhi MCP unlock state via `GET /cash/app/api/xiaozhi-mcp/unlock` and MUST render one of four user-visible states from `unlocked`, `trialAvailable`, and `expiresAt`. This flow MUST NOT depend on `GET /cash/app/api/feature/catalog`. 客户端 **必须** 经独立 unlock 接口展示开通四态，**不得**依赖功能开通 catalog。

#### Scenario: 可免费体验

- **WHEN** `unlocked=false` 且 `trialAvailable=true`
- **THEN** 页面 MUST 提示可免费体验约 24 小时，并允许在资格满足时发起添加
- **AND** MUST 同时提供永久开通入口（若返回可售 product）

#### Scenario: 体验进行中

- **WHEN** `unlocked=true` 且 `expiresAt>0`
- **THEN** 页面 MUST 展示体验中及到期相关文案
- **AND** MUST 允许添加绑定并提供永久开通入口（若可售）

#### Scenario: 已永久开通

- **WHEN** `unlocked=true` 且 `expiresAt` 为 0 或表示永久的约定哨兵
- **THEN** 页面 MUST 展示已永久开通
- **AND** MUST NOT 强制用户再次购买才可管理绑定

#### Scenario: 体验已用完

- **WHEN** `unlocked=false` 且 `trialAvailable=false`
- **THEN** 客户端 MUST 禁用添加绑定，直至用户成功永久开通（或服务端再次返回可添加资格）
- **AND** MUST 引导用户走永久开通支付（若 SKU 可售）

### Requirement: 试用在首次添加时开始且须确认

The client MUST NOT call a separate App「claim trial」API. When `trialAvailable` is true and the user is about to add the first binding that would start the trial, the client MUST show a confirmation that adding will start the one-time 24-hour trial. When the user is already `unlocked`, that confirmation MUST be skipped. 客户端 **不得** 调用独立领取试用接口；试用可用且即将添加触发体验时 **必须** 二次确认；已开通则跳过。

#### Scenario: 试用可用时确认

- **WHEN** `trialAvailable=true` 且用户确认提交添加表单
- **THEN** 客户端 MUST 先展示「将开始 24 小时免费体验、每账号一次」类确认
- **AND** 用户取消则 MUST NOT 发出 POST bindings

#### Scenario: 已开通跳过确认

- **WHEN** `unlocked=true` 且用户提交添加
- **THEN** 客户端 MUST NOT 再弹出试用开始确认

### Requirement: 永久开通支付走独立建单

The client SHALL create permanent unlock orders via `POST /cash/app/api/xiaozhi-mcp/orders` with channel `alipay` or `apple_iap`, following the same platform split as other App commerce (Android Alipay; iOS StoreKit with existing Apple verify path). The MCP SKU MUST NOT appear in the feature unlock hub catalog as a managed feature tile. 永久开通 **必须** 走 MCP 专用建单；**不得** 作为开通功能管理 catalog 瓷砖出现。

#### Scenario: Android 支付宝开通

- **WHEN** Android 用户在可售状态下选择永久开通且已安装支付宝
- **THEN** 客户端 MUST 以 `alipay` 建单并调起支付串
- **AND** 支付成功后 MUST 刷新 unlock 态

#### Scenario: iOS Apple 开通

- **WHEN** iOS 用户在可售状态下选择永久开通且 SKU 含有效 `appleProductId`
- **THEN** 客户端 MUST 以 `apple_iap` 建单并走 StoreKit 购买与既有验单路径
- **AND** 成功后 MUST 刷新 unlock 态

#### Scenario: 不进入功能开通 catalog

- **WHEN** 用户打开「功能开通」中心
- **THEN** 客户端 MUST NOT 因本变更而把小智 MCP 永久 SKU 列为 catalog 功能项

### Requirement: 永久开通支付前须确认不含硬件

Before the client creates a permanent unlock order or launches platform payment for Xiaozhi MCP, it MUST show a dismissible confirmation stating that the user must purchase the Xiaozhi speaker hardware separately and that this payment does not include the physical speaker. If the user cancels or dismisses the confirmation, the client MUST NOT create an order or launch payment. 永久开通调起建单/支付前 **必须** 二次确认「须自行购机、付款不含实体」；用户取消则 **不得** 进入支付。

#### Scenario: 主 CTA 确认后支付

- **WHEN** 用户在可售且未永久开通状态下点击「永久开通」并确认硬件免责弹窗
- **THEN** 客户端 MUST 进入既有永久开通支付流程（MCP orders + 平台通道）

#### Scenario: 取消确认不支付

- **WHEN** 用户点击「永久开通」后在硬件免责弹窗选择取消或关闭
- **THEN** 客户端 MUST NOT 调用建单或调起支付宝 / Apple IAP

#### Scenario: 体验用尽引导开通同样确认

- **WHEN** 用户因体验已用完经引导选择永久开通
- **THEN** 客户端在进入支付前 MUST 同样展示硬件免责确认
- **AND** 取消时 MUST NOT 进入支付
