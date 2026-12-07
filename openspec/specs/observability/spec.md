# observability

## Purpose

诊断日志白名单、客户端使用上报、测试文件策略、dynamic Ref 约定与 OpenSpec 工作流。

## Requirements

<!-- migrated-from: api-http-debug-log -->

### Requirement: Debug builds SHALL emit only ApiHttpLog for network diagnostics

In `kDebugMode`, the Flutter app MUST NOT emit console diagnostic output for WebSocket connections, home history cache/sync, voice ASR, UCG media, push registration, event catalog, or IPv4 overrides. The ONLY permitted console network diagnostic logs MUST be those from `ApiHttpLog` invoked by `ApiClient` (and its multipart path), prefixed with `[ApiHttp]`.

Debug 构建下 MUST NOT 向控制台输出 WS、主页历史、语音、UCG 等诊断日志；唯一允许的网络诊断输出 MUST 为 `ApiClient` 触发的 `[ApiHttp]` 日志。

#### Scenario: Debug 运行无 HomeHistory 日志

- **WHEN** 开发者在 debug 模式下打开主页并触发历史加载/刷新
- **THEN** 控制台 MUST NOT 出现 `[HomeHistory]` 前缀日志

#### Scenario: Debug 运行无 WebSocket 连接日志

- **WHEN** 开发者在 debug 模式下建立 history 或 ucg-chat WebSocket
- **THEN** 控制台 MUST NOT 出现 `history connect` / `ucg-chat` 等 WS 调试行

### Requirement: ApiHttpLog lines SHALL include ISO8601 timestamps

Each `ApiHttpLog` request, response, and 401-retry line MUST prefix an ISO8601 timestamp with millisecond precision before the `[ApiHttp]` marker or immediately after it in the form `[ApiHttp] <timestamp> …`.

每条 `[ApiHttp]` 日志 MUST 含 ISO8601 毫秒时间戳。

#### Scenario: HTTP 请求日志含时间

- **WHEN** `ApiClient` 在 debug 模式发起 `GET /ucg/app/api/...`
- **THEN** 控制台 SHALL 输出一行含 ISO8601 时间戳与 `→ GET` 的请求日志

#### Scenario: HTTP 响应日志含时间

- **WHEN** 上述请求返回 HTTP 200
- **THEN** 控制台 SHALL 输出一行含 ISO8601 时间戳、`← 200` 与耗时毫秒数的响应日志

### Requirement: ApiHttpLog SHALL retain redaction and kDebugMode guard

`ApiHttpLog` MUST continue to no-op outside `kDebugMode` and MUST redact sensitive headers and JSON body keys (Authorization, tokens, password, etc.) as implemented before this change.

`ApiHttpLog` MUST 仅在 `kDebugMode` 输出，并 MUST 保持既有脱敏规则。

#### Scenario: Release 无 HTTP 日志

- **WHEN** 应用以 release/profile 模式运行并发 HTTP 请求
- **THEN** 控制台 MUST NOT 输出 `[ApiHttp]` 日志

#### Scenario: Authorization 脱敏

- **WHEN** debug 模式下请求带 Bearer token
- **THEN** 请求日志 MUST 显示 `Authorization=Bearer ***` 而非明文 token

### Requirement: Third-party SDK debug logging SHALL be disabled in default dev config

Project-configurable native SDK debug flags that emit console noise unrelated to HTTP diagnostics MUST be disabled in the default repository configuration. At minimum, `fluwx.debug_logging` in `pubspec.yaml` MUST be `false`.

项目内可配置的第三方 SDK debug 开关 MUST 默认关闭；至少 `fluwx.debug_logging` MUST 为 `false`。

#### Scenario: 默认 clone 后 fluwx 不刷 SDK 日志

- **WHEN** 开发者使用仓库默认 `pubspec.yaml` 构建 debug APK
- **THEN** fluwx MUST NOT 因 `debug_logging: true` 额外输出微信 Open SDK 调试日志

### Requirement: README SHALL document ApiHttp-only logcat workflow

The app README MUST describe that Dart-side diagnostics are limited to `[ApiHttp]` (see `api-http-debug-log` baseline) and MUST provide at least one command or script example to filter device logcat for `[ApiHttp]` while developing on Android.

README MUST 说明 Dart 侧仅 `[ApiHttp]`，并 MUST 提供 Android 开发时过滤 logcat 查看 HTTP 日志的示例命令或脚本。

#### Scenario: 新开发者查阅 README

- **WHEN** 开发者打开 `app/README.md` 查找调试 HTTP 日志方法
- **THEN** 文档 SHALL 包含 `[ApiHttp]` 过滤示例（如 `adb logcat` + 关键字）

### Requirement: OEM and system logcat noise is out of app elimination scope

Android log lines not emitted by Dart `ApiHttpLog` (including OEM tags such as `ScreenUtils`, system GC messages, and Flutter engine verbose output) SHALL NOT be required to be removed from device logcat by application code. Documentation MUST state this boundary explicitly.

OEM/系统 logcat 噪声（如 `ScreenUtils`）SHALL NOT 要求应用代码消除；文档 MUST 明确该边界。

#### Scenario: vivo 机仍见 ScreenUtils

- **WHEN** 开发者在 vivo 设备上 `flutter run` 且已合并 Dart 日志收口变更
- **THEN** `D/ScreenUtils` MAY 仍出现
- **AND** 该现象 MUST NOT 视为 `api-http-debug-log` 回归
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

<!-- migrated-from: client-usage-report -->

### Requirement: Logged-in client MUST silently report usage with featureId and description

The client SHALL call `POST /device/app/api/client-usage/report` with a valid Bearer session and JSON body containing non-empty trimmed `featureId` and `description`. Both fields MUST NOT contain `|`. The client MUST NOT show toast or other user-visible errors when the report fails (network, business error, or rate limit); failures MUST be discarded from the user perspective. Unauthenticated sessions MUST NOT invoke the report API.

客户端在已登录会话下必须上报 `featureId` 与运维可读的 `description`；失败必须静默丢弃、用户无感知；未登录不得调用。

#### Scenario: Successful silent report

- **WHEN** 用户已登录且业务触发一次合法上报
- **THEN** 客户端必须向 `POST /device/app/api/client-usage/report` 提交含非空 `featureId` 与 `description` 的 JSON，且不得因本次上报向用户展示错误提示

#### Scenario: Failure is user-invisible

- **WHEN** 上报因网络错误、业务错误或服务端限流失败
- **THEN** 客户端必须丢弃该次结果，不得 toast，不得阻断当前 UI 流程

#### Scenario: Guest does not report

- **WHEN** 用户未登录
- **THEN** 客户端不得调用 client-usage report 接口

### Requirement: Page show events MUST cover home pager, UCG surfaces, and all routed screens

The client SHALL emit a page-show usage report when each distinct product surface becomes visible, including: home shell PageView pages (feeding, prediction, UCG shell entry), UCG tabs (square/home, messages, profile), UCG compose screen when opened, and **all** GoRouter-reachable product screens that users can open after login (including settings and other non-pager routes). KeepAlive / IndexedStack pages MUST report on becoming the current visible page, not only on first `initState`. Cold start landing on the home pager MUST still report the **actual** landing page’s show event (feeding or prediction per `home-pager-last-landing`) even if `onPageChanged` does not fire.

客户端必须在独立产品页变为可见时上报展示事件，覆盖主壳 PageView、UCG 子表面与发布页、以及全部路由页（含设置）；KeepAlive 页须在再次可见时按可见切换上报；冷启落在主壳哪一页就必须补报哪一页（喂养或预测）。

#### Scenario: Home pager page show

- **WHEN** 用户滑入喂养页、预测页或 UCG 壳页（含冷启已停在喂养或预测页）
- **THEN** 客户端必须分别上报对应页的展示事件（含稳定 `featureId` 与中文 `description`）

#### Scenario: Cold start lands on remembered feeding

- **WHEN** 冷启主壳因 lastPage 停在喂养且 `onPageChanged` 未因 initial 触发
- **THEN** 客户端 MUST 仍上报喂养页展示事件
- **AND** MUST NOT 仅因历史「默认预测」而误报预测展示

#### Scenario: Cold start lands on prediction

- **WHEN** 冷启主壳停在预测页且 `onPageChanged` 未因 initial 触发
- **THEN** 客户端 MUST 仍上报预测页展示事件

#### Scenario: UCG tab and compose show

- **WHEN** 用户切换到 UCG 广场、消息或我的 Tab，或打开发布动态页
- **THEN** 客户端必须上报对应表面的展示事件

#### Scenario: Settings and other routed screens show

- **WHEN** 用户进入设置页或其它 GoRouter 产品页（如 AI 分析、开通中心、VIP、绑宝宝、趋势等）
- **THEN** 客户端必须上报该页展示事件，不得仅覆盖主壳 pager 页

### Requirement: Prediction card toggle MUST report on/off with list order and event type

When the user successfully toggles a prediction card forecast switch (non-demo), the client SHALL report `prediction_card_toggle_on` or `prediction_card_toggle_off` with a `description` that includes: (1) on/off wording, (2) **1-based index** equal to the card’s index in the current `rows` array plus one, and (3) the event’s display name (fallback to `eventId` if unnamed). Demo skeleton cards without a real toggle MUST NOT emit toggle reports.

用户切换真实预测卡片开关时，客户端必须上报 on/off，且 description 必须含列表数据序（rows 下标+1）与事件类型显示名；演示骨架不得上报开关事件。

#### Scenario: Enable forecast on first list row

- **WHEN** 用户开启 `rows` 中下标为 0 的卡片预测开关，且该行事件显示名为「喝奶」
- **THEN** 客户端必须上报 `featureId=prediction_card_toggle_on`，且 `description` 必须同时体现开启、顺序 1、以及「喝奶」（或等价显示名）

#### Scenario: Disable forecast preserves order and event

- **WHEN** 用户关闭 `rows` 中下标为 4 的卡片预测开关
- **THEN** 客户端必须上报 `featureId=prediction_card_toggle_off`，且 `description` 必须含顺序 5 与该行事件类型信息

### Requirement: Layout, theme, and baby-avatar actions MUST be reported

The client SHALL report when the user toggles prediction cards layout (list vs grid/waterfall) and when the user toggles UCG square feed layout. The client SHALL report when the theme palette entry is opened, and separately when a theme change is successfully applied (including clear-to-classic). The client SHALL report when a baby avatar change is successfully persisted locally. Failed avatar picks or cancelled theme sheets MUST NOT emit success events.

客户端必须上报：预测/UCG 列表形态切换、主题入口点击、主题切换成功、宝宝头像更换成功；取消或失败不得报成功事件。

#### Scenario: Layout toggle

- **WHEN** 用户在预测页或 UCG 广场成功切换列表/瀑布（或等价布局）
- **THEN** 客户端必须上报对应布局切换事件，description 须表明切换后的形态

#### Scenario: Theme open vs success

- **WHEN** 用户点击调色盘入口
- **THEN** 客户端必须上报主题入口事件
- **WHEN** 用户成功应用某一主题预设、自定义色或恢复经典
- **THEN** 客户端必须另报主题切换成功事件（与入口事件区分）

#### Scenario: Baby avatar success

- **WHEN** 用户成功将新宝宝头像落盘到本地存储
- **THEN** 客户端必须上报宝宝头像更换成功事件
- **WHEN** 用户取消选图或落盘失败
- **THEN** 客户端不得上报成功事件
---
---

### Requirement: Landscape surface events MUST report prediction cast and trends orientation

The client SHALL report a usage event when the user confirms entering prediction cast/landscape lock (after the cast confirm dialog succeeds). The client SHALL report a usage event when the trends screen transitions from portrait to landscape orientation (including cold start already in landscape while the trends screen is shown). Landscape→portrait transitions MUST NOT emit the trends landscape show event. Prediction layout list/grid toggles remain separate events and MUST NOT substitute for the cast landscape event.

客户端必须在预测页确认进入投屏横屏时上报；必须在趋势页竖→横（含展示时已是横屏的冷启补报）时上报；趋势横→竖不得报该事件；不得用列表/瀑布切换代替投屏横屏事件。

#### Scenario: Prediction cast landscape confirmed

- **WHEN** 用户在预测页确认「已投屏」且客户端开始锁定横屏
- **THEN** 客户端必须上报稳定 `featureId`（如 `page_prediction_landscape_cast`）与表明进入投屏横屏的中文 `description`
- **AND** 上报调用不得阻塞投屏锁定流程（fire-and-forget）

#### Scenario: Trends portrait to landscape

- **WHEN** 趋势页可见且设备方向从竖屏变为横屏
- **THEN** 客户端必须上报稳定 `featureId`（如 `page_trends_landscape_show`）
- **WHEN** 趋势页在横屏下冷启或首次挂载且当前已是横屏
- **THEN** 客户端必须补报一次趋势横屏展示事件

### Requirement: Voice habit events MUST distinguish wake sources and report truncated user ASR only

The client SHALL report distinct usage events for: (1) keyword-spotting wake from idle waiting-to-wake, (2) listen-chip / portrait edge-dock tap that actually starts a wake listen (excluding mic-retry-only, TTS-playing ignore, and force-reset dismiss paths), and (3) barge-in wake during the thinking window. Portrait and landscape prediction voice MUST share the same reporting paths via the shared voice controller. On each successful user `asr_final` with non-empty text, the client SHALL report a turn event whose `description` includes only the user utterance (MUST NOT include assistant reply text), truncated to the report field length limit. Empty ASR MUST NOT emit a turn report. All voice reports MUST be fire-and-forget and MUST NOT await on the wake/listen critical path.

客户端必须分别上报：待唤醒 KWS、真正开听的点击唤醒、思考窗 barge-in；竖横同一 controller；仅对非空用户 ASR 截断上报且不得含 AI 回复；语音热路径不得 await 上报。

#### Scenario: KWS wake from idle

- **WHEN** 用户在待唤醒状态通过唤醒词进入对话开听
- **THEN** 客户端必须上报 `voice_wake_kws`（或等价稳定 id），且不得同时记为点击唤醒或 barge-in

#### Scenario: Tap wake starts listen

- **WHEN** 用户点击横屏监听 chip 或竖屏贴边球且路径真正触发开听唤醒
- **THEN** 客户端必须上报 `voice_wake_tap`
- **WHEN** 点击仅用于麦克风重试、TTS 播中被忽略、或强制退下假死复位
- **THEN** 客户端不得上报 `voice_wake_tap`

#### Scenario: Barge-in during thinking

- **WHEN** 思考窗内用户以唤醒词打断并进入 barge-in 重开听
- **THEN** 客户端必须上报独立 `voice_wake_barge_in`，不得并入 `voice_wake_kws`

#### Scenario: User ASR truncated only

- **WHEN** 语音会话收到非空用户 `asr_final`
- **THEN** 客户端必须上报 `voice_turn_user`（或等价），`description` 须体现用户话语且长度遵守 report 上限
- **AND** `description` 不得包含 AI 回复正文
- **WHEN** ASR 文本为空
- **THEN** 客户端不得上报该轮用户对话事件

### Requirement: Xiaozhi speaker funnel clicks MUST report on intent taps

The client SHALL report when the Xiaozhi speaker settings page becomes visible. The client SHALL report on tap of: the add-speaker button, the Xiaozhi console hyperlink (any surface using the shared open helper), the buy-howto help icon, and the add-dialog submit「添加」button. These click reports MUST emit even when subsequent unlock/bind/validation fails or the user cancels later. Success of binding MUST NOT be required for click reports.

客户端必须上报小智音箱页展示，以及添加音箱、控制台链接、购买问号、弹窗添加确认的点击；点击后失败或取消仍须已报点击；不得以绑定成功为点击上报前提。

#### Scenario: Page show and add button

- **WHEN** 用户进入小智音箱页
- **THEN** 客户端必须上报 `page_xiaozhi_speaker_show`（或等价）
- **WHEN** 用户点击页底「添加音箱」（含需先绑机/开通文案态）
- **THEN** 客户端必须上报 `xiaozhi_add_btn_click`

#### Scenario: Console, buy help, dialog submit

- **WHEN** 用户点击小智控制台超链接
- **THEN** 客户端必须上报 `xiaozhi_console_link_click`
- **WHEN** 用户点击「如何购买」问号入口
- **THEN** 客户端必须上报 `xiaozhi_buy_help_click`
- **WHEN** 用户在添加弹窗点击「添加」
- **THEN** 客户端必须上报 `xiaozhi_add_dialog_submit_click`，即使随后校验或网络失败

### Requirement: Notification preference toggle MUST report on and off

When the user changes the in-app message notification preference switch, the client SHALL report `notification_pref_on` or `notification_pref_off` (or equivalent stable ids) matching the new preference value. The report MUST be fire-and-forget and MUST NOT block preference persistence or push register/unregister side effects.

用户切换应用内消息通知总开关时，客户端必须按新值上报开/关事件；不得因上报阻塞偏好落盘或推送注册副作用。

#### Scenario: Toggle on and off

- **WHEN** 用户将「接收消息通知」从关切换为开
- **THEN** 客户端必须上报开启事件
- **WHEN** 用户将开关从开切换为关
- **THEN** 客户端必须上报关闭事件

### Requirement: Habit usage reports MUST never block primary flows

For all habit events introduced by this change (landscape, voice, xiaozhi, notification), the client SHALL invoke reporting asynchronously without awaiting on UI or voice critical paths, SHALL discard failures silently without user-visible errors, and SHALL prefer missing a report over delaying or failing the primary user action (cast lock, wake/listen, navigation, preference update). Rate-limit drops remain acceptable.

本变更新增习惯事件必须异步上报、失败静默、宁丢点不阻碍投屏/开麦/导航/偏好更新等主流程；限流丢点可接受。

#### Scenario: Voice critical path not awaited

- **WHEN** 客户端在唤醒或开听路径触发上报
- **THEN** 主路径不得因等待 report HTTP 完成而延迟 `beginListen` 或麦克风切换
- **AND** 上报失败时用户不得看到 toast 或对话中断

### Requirement: Growth predict button clicks MUST report on tap

When a logged-in user taps the growth-trajectory workspace primary button labeled「轨迹预测」, the client MUST report `growth_predict_btn_click` immediately, including when the tap only opens the unlock dialog because the feature is locked. The description MUST distinguish that locked tap (for example「点击轨迹预测（未开通）」) from a tap that starts prediction. When a logged-in user taps「重新预测」(existing result, or restart during the question step), the client MUST report `growth_predict_restart_click`. These reports MUST be fire-and-forget: the client MUST NOT wait for `startPredict` to succeed, MUST NOT block the unlock dialog, and MUST NOT show a toast if the report fails. The client MUST NOT require a successful prediction before emitting the click report. The feeding-analysis「AI智能分析」button MUST NOT emit these events.

已登录用户点击成长轨迹「轨迹预测」时，客户端 MUST 立即上报 `growth_predict_btn_click`；未开通、只打开开通窗的点击也 MUST 上报，且 description MUST 与真正开始预测区分（例如「点击轨迹预测（未开通）」）。点击「重新预测」时 MUST 上报 `growth_predict_restart_click`。上报 MUST 不等 `startPredict` 成功、不得挡住开通窗、失败不得 toast。喂养「AI智能分析」MUST NOT 使用这两条事件。

#### Scenario: Start prediction click

- **WHEN** 已登录用户在成长轨迹工作台点击「轨迹预测」且该次点击会发起预测
- **THEN** 客户端 MUST 上报 `featureId=growth_predict_btn_click`，description 为「点击轨迹预测」
- **AND** MUST NOT 等待预测接口成功后才上报

#### Scenario: Locked predict click

- **WHEN** 已登录用户点击「轨迹预测」且该次点击只打开开通窗
- **THEN** 客户端 MUST 上报 `featureId=growth_predict_btn_click`，description 标明未开通
- **AND** MUST NOT 改走 `growth_predict_restart_click`

#### Scenario: Restart click

- **WHEN** 已登录用户点击「重新预测」（已有结果，或提问阶段重来）
- **THEN** 客户端 MUST 上报 `featureId=growth_predict_restart_click`，description 为「点击重新预测」
- **AND** 即使随后预测失败也 MUST 已经发出该点击上报

#### Scenario: Feeding analyze button stays unreported

- **WHEN** 用户在喂养记录分析点击「AI智能分析」
- **THEN** 客户端 MUST NOT 上报 `growth_predict_btn_click` 或 `growth_predict_restart_click`

### Requirement: Feeding analyze button click MUST report on tap

When a logged-in user taps the feeding-analysis workspace button labeled「AI智能分析」, the client MUST immediately report `feeding_analyze_btn_click` with description「点击AI智能分析」. The client MUST emit this report on every such tap, including a tap while analysis is already running that the existing flow rejects without starting a second generation. The report MUST be fire-and-forget: the client MUST NOT wait for `refreshDailyManual` (or equivalent) to succeed, MUST NOT block analysis, and MUST NOT show a toast if the report fails. The client MUST NOT use `growth_predict_btn_click` or `growth_predict_restart_click` for this button. The locked body copy「喂养记录已达标，点击开通智能分析」MUST NOT emit this event.

已登录用户点击喂养记录分析「AI智能分析」时，客户端 MUST 立即上报 `feeding_analyze_btn_click`，description 为「点击AI智能分析」。分析进行中再点、且现有流程不发第二次生成时，该次点击也 MUST 上报。上报 MUST 不等分析成功、不得挡住分析、失败不得 toast。该按钮 MUST NOT 使用 `growth_predict_btn_click` 或 `growth_predict_restart_click`。正文「喂养记录已达标，点击开通智能分析」MUST NOT 上报本事件。

#### Scenario: Analyze button click

- **WHEN** 已登录用户在喂养记录分析点击「AI智能分析」且该次点击会发起分析
- **THEN** 客户端 MUST 上报 `featureId=feeding_analyze_btn_click`，description 为「点击AI智能分析」
- **AND** MUST NOT 等待分析接口成功后才上报

#### Scenario: Tap while analysis is running

- **WHEN** 已登录用户在分析进行中再次点击「AI智能分析」，且该次点击不发起第二次生成
- **THEN** 客户端 MUST 仍上报 `feeding_analyze_btn_click`

#### Scenario: Locked copy is not this button

- **WHEN** 用户点击正文「喂养记录已达标，点击开通智能分析」
- **THEN** 客户端 MUST NOT 上报 `feeding_analyze_btn_click`
---

### Requirement: Feeding day-summary chart open MUST report usage asynchronously

When the user taps a feeding home per-day summary chip and the client opens the single-day `TrendDayDetailChart` sheet, the client SHALL report a stable usage event (recommended `featureId=feeding_day_summary_chart_open`) with a Chinese `description` that indicates opening the day summary chart (MAY include the event display name; MUST NOT contain `|`). The report MUST be fire-and-forget and MUST NOT block sheet open; failures MUST be silent per existing client-usage rules. Unauthenticated sessions MUST NOT report.

用户点击喂养主页按日汇总 chip 并打开单日汇总图 Sheet 时，客户端 MUST 异步上报稳定 `featureId`（建议 `feeding_day_summary_chart_open`）与表明「打开当日汇总图」的中文 `description`；MUST NOT 阻塞 Sheet；失败静默；未登录不得报。

#### Scenario: 打开当日汇总图上报

- **WHEN** 已登录用户点击按日汇总 chip 并打开 `TrendDayDetailChart` Sheet
- **THEN** 客户端 MUST 调用 `POST /device/app/api/client-usage/report`（经既有 reporter），且 MUST NOT `await` 该调用作为打开 Sheet 的前置条件

#### Scenario: 未打开 Sheet 不报本事件

- **WHEN** 用户交互未导致打开该单日汇总图 Sheet
- **THEN** 客户端 MUST NOT 上报本条 `feeding_day_summary_chart_open`（或等价）事件
---
---
---
---
---

### Requirement: Predict Pro idea and prediction entry taps MUST use stable client-usage featureIds

The client SHALL register and emit the following stable `featureId` values (or documented equivalents) through the existing client-usage reporter, with Chinese `description` values that MUST NOT contain `|`: `predict_pro_idea_submit`, `predict_pro_idea_like`, `predict_pro_idea_unlike`, `predict_pro_idea_delete`, `predict_next_three_hours_card_tap`, `prediction_go_record_fab_tap`, `feeding_next_predict_cta_far`, `feeding_next_predict_cta_within`, `feeding_next_predict_cta_overdue`. Pro-idea action events MUST be emitted only after the corresponding API succeeds. The three prediction-entry tap events (next-three-hours card, go-record pill, feeding next-predict CTA family) MUST be emitted on user tap (fire-and-forget). All emissions MUST follow existing client-usage rules (Bearer required, silent failure, MUST NOT block UI). 上述 featureId **必须** 稳定；想法类 **必须** 成功后报；入口点击类 **必须** 点击即报。

#### Scenario: Dictionary covers all scoped actions

- **WHEN** 实现本变更的 usage 挂钩
- **THEN** `ClientUsageEvents`（或等价字典）MUST 含上表各 featureId

#### Scenario: Silent and non-blocking

- **WHEN** 任一条本变更 usage 上报失败
- **THEN** 客户端 MUST NOT Toast 且 MUST NOT 回滚已成功的业务 UI
---

<!-- migrated-from: debug-log-whitelist -->

### Requirement: Dart debug diagnostics SHALL use whitelist tags filterable by logcat script

In debug builds, all Dart-side diagnostic console output in `app/lib/**` MUST go through `ApiHttpLog` or `AppDebugLog` only. Each `AppDebugLog` method MUST emit lines prefixed with a fixed bracket tag (e.g. `[UcgCompose]`) and ISO8601 timestamp. Direct `debugPrint` or `print` for diagnostics MUST NOT be used in application code. Every tag MUST be listed in `app/scripts/logcat_api_http.ps1` `$Tags` and documented in `app/README.md` Debug section.

Debug 构建下，`app/lib/**` 诊断日志 MUST 仅经 `ApiHttpLog` / `AppDebugLog` 输出；tag MUST 为 `[PascalCase]` 且 MUST 可被 `logcat_api_http.ps1` 过滤；禁止裸 `debugPrint`/`print`。

#### Scenario: New tag is script-filterable

- **WHEN** 开发者新增 `AppDebugLog.ucgCompose` 输出 `[UcgCompose]`
- **THEN** 同一变更 MUST 将 `[UcgCompose]` 加入 `logcat_api_http.ps1` `$Tags`
- **AND** 运行脚本时 MUST 能在终端 B 看到对应行

#### Scenario: No raw debugPrint in app lib

- **WHEN** 评审 `app/lib` 变更
- **THEN** MUST NOT 引入裸 `debugPrint`/`print` 作 Debug 诊断（白名单类除外）

### Requirement: Repository SHALL document whitelist workflow in Cursor rules

The project MUST maintain an always-applied Cursor rule (`.cursor/rules/debug-log-whitelist.mdc`) stating the whitelist policy and the three-way sync (AppDebugLog, logcat script, README).

项目 MUST 在 `.cursor/rules/debug-log-whitelist.mdc` 中成文白名单策略与三联同步要求。

#### Scenario: Agent implements new debug log

- **WHEN** AI 或开发者添加新的 Debug 日志需求
- **THEN** MUST 遵循 Cursor 规则经 `AppDebugLog` 添加 tag
- **AND** MUST 同步脚本与 README

### Requirement: UcgPlay tag SHALL be included in debug whitelist sync

The project MUST add `AppDebugLog.ucgPlay` emitting `[UcgPlay]` and MUST include `[UcgPlay]` in the three-way sync: `app/scripts/logcat_api_http.ps1` `$Tags`, `app/README.md` Debug tag table, and `.cursor/rules/debug-log-whitelist.mdc` tag examples.

项目 MUST 新增 `[UcgPlay]` tag，并与脚本、README、Cursor 规则三联同步。

#### Scenario: Script filters UcgPlay

- **WHEN** 运行 `logcat_api_http.ps1`
- **THEN** 输出 MUST 包含匹配 `[UcgPlay]` 的 flutter 行

#### Scenario: README documents UcgPlay scope

- **WHEN** 开发者查阅 `app/README.md` Debug 节
- **THEN** MUST 可见 `[UcgPlay]` 用途（CDN 内联播放与外链兜底诊断）
- **AND** MUST 说明 CDN 播放失败排查顺序（UcgPlay → 必要时 UcgVideo upload 对齐）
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

<!-- migrated-from: device-model-report -->

### Requirement: Logged-in client MUST report device model string to server

The client SHALL, after a valid Bearer session is established on Android or iOS, resolve a human-display device model string via `device_info_plus` (or equivalent) and call `PUT /device/app/api/user/device-model` with JSON body `{ "deviceModel": "<string>" }`. The string MUST be trimmed, MUST NOT contain `|` (replace with `/` if needed), and MUST be at most 128 characters. On Android the string SHOULD include brand (or manufacturer) and model when available, and MUST append a space plus the literal `API` plus a space plus `Build.VERSION.SDK_INT` / `version.sdkInt` (e.g. `samsung SM-F7310 API 36`, `Xiaomi 2201123G API 33`); the client MUST NOT use `version.release` in place of the API level integer for this suffix, and MUST NOT format the suffix as `android{n}` or `Android {n}` (sdkInt is an API level, not a marketing OS major version). On iOS the string MUST be a marketing name resolved from `utsname.machine` via a client-side map (e.g. `iPhone 12`, `iPad Air 2`) and MUST NOT append an OS-version suffix; if the map misses, the client MUST treat resolution as failed and MUST NOT call the API (MUST NOT upload raw hardware identifiers such as `iPhone13,2`). The server MUST receive the client string as-is for display; the client MUST NOT require a server-side brand enum. Failures MUST be silent (debug log only, no user-visible error). Unauthenticated sessions MUST NOT call the API. Web (and platforms where model cannot be resolved) MUST skip the call. Provider create MUST NOT automatically invoke the report.

客户端在 Android/iOS 已登录会话下 MUST 解析机型展示字符串并调用上述 PUT；Android 宜含品牌+型号，且 MUST 后缀 `API {sdkInt}`（如 `samsung SM-F7310 API 36`），MUST NOT 用 `version.release` 代替 API level，MUST NOT 拼成 `android36` / `Android 36`；iOS MUST 仅为营销名且 MUST NOT 拼系统版本，map 失败 MUST NOT 上报硬件码；失败静默；未登录与 Web MUST NOT 调用；provider 创建 MUST NOT 自动上报。

#### Scenario: 登录后上报

- **WHEN** 用户在 Android/iOS 完成登录且解析到非空型号（Android 例 `Xiaomi 2201123G API 33`；iOS 例 `iPhone 12`）
- **THEN** 客户端 MUST 异步调用 `PUT /device/app/api/user/device-model` 且 body 含该 `deviceModel`，MUST NOT 因上报阻塞登录成功 UI

#### Scenario: Android 型号含 API level 后缀

- **WHEN** 运行于 Android，且 `brand`/`manufacturer` 与 `model` 可解析，且 `version.sdkInt` 为 36
- **THEN** 上报的 `deviceModel` MUST 匹配「品牌与型号拼接结果 + 空格 + `API 36`」形态（例 `samsung SM-F7310 API 36`），且 MUST NOT 使用 `android36`、`Android 36` 或 `API 8.1` 这类替代形态

#### Scenario: 未登录不报

- **WHEN** 当前无有效登录会话
- **THEN** 客户端 MUST NOT 调用 device-model 上报接口

#### Scenario: Web 跳过

- **WHEN** 运行平台为 Web 或无法解析型号
- **THEN** 客户端 MUST NOT 调用该上报接口

#### Scenario: iOS map 未命中不报硬件码

- **WHEN** iOS 设备 `utsname.machine` 不在客户端营销名映射表中
- **THEN** 客户端 MUST NOT 调用 device-model 上报接口，且 MUST NOT 将 `iPhone13,2` 类硬件码写入请求

#### Scenario: 上报失败静默

- **WHEN** 上报返回业务错误、HTTP 错误或网络失败
- **THEN** 客户端 MUST NOT 向用户展示 Toast/对话框，仅可写 Debug 日志

### Requirement: Device model report MUST be locally throttled per account

The client SHALL key throttle state by the logged-in account identity from JWT `sub` (`wxId`) together with the last successfully reported model and success timestamp (persisted locally). If for the same `wxId` the resolved model equals the last success value and the last success was within 24 hours, the client MUST NOT call the API again. When `wxId` changes or the resolved model changes, the client MAY report immediately (still fire-and-forget). Concurrent calls MUST be single-flight. Repeated failures MUST apply a short cooldown circuit-break before retrying.

客户端 MUST 按账号（JWT wxId）节流：同账号同型号成功后 24h 内不重复；换号或型号变化可再报；并发 MUST single-flight；失败 MUST 短熔断。

#### Scenario: 24 小时内同账号同值不重复

- **WHEN** 同一 `wxId` 在 1 小时前已成功上报 `Huawei ALN-AL10 API 31` 且本次解析仍为该值
- **THEN** 客户端 MUST NOT 再次发起 PUT

#### Scenario: 换号可再报

- **WHEN** 本机上一成功上报属于账号 A，当前登录为账号 B，且解析到非空型号
- **THEN** 客户端 MUST 允许为账号 B 发起 PUT（不得因账号 A 的 24h 窗跳过）

#### Scenario: Android 格式变更可再报

- **WHEN** 同一 `wxId` 曾成功上报旧串（如无后缀的 `samsung SM-F7310`，或旧后缀 `samsung SM-F7310 android27`），且本次解析为 `API {sdkInt}` 新串（如 `samsung SM-F7310 API 27`）
- **THEN** 客户端 MUST 允许再次发起 PUT（型号变化，不得因旧值 24h 窗跳过）

<!-- migrated-from: ucg-compose-debug-log -->

### Requirement: Compose media slot upload failures SHALL emit UcgCompose logs

When `uploadComposeMediaSlot` or `ensureComposeMediaUploaded` handles video or image slots, the client MUST log slot lifecycle events under `[UcgCompose]` via `AppDebugLog.ucgCompose`. On failure, MUST log the error message (not swallow in silent `catch (_)`).

compose 槽上传 MUST 用 `[UcgCompose]` 记录 start/phase/ok/fail；失败 MUST 记录错误信息。

#### Scenario: Video slot normalize upload fails

- **WHEN** compose 视频槽调用 `ucgUploadLocalVideo` 抛出异常
- **THEN** logcat MUST 包含 `[UcgCompose] compose slot fail: …`
- **AND** 同次尝试 SHOULD 已有 `[UcgVideo]` 转码/upload 阶段日志

#### Scenario: Ensure retry after slot failure

- **WHEN** `ensureComposeMediaUploaded` 发现 failed 槽并重试
- **THEN** MUST 输出 `[UcgCompose] compose ensure retry failed=N`

### Requirement: Compose publish flow SHALL emit staged UcgCompose logs

The compose screen publish handler MUST log publish start, success, and failure with stage identifier (`upload`, `location`, `createPost`) under `[UcgCompose]`.

发帖 `_publish` MUST 用 `[UcgCompose]` 记录 start/ok/fail 及失败阶段。

#### Scenario: Publish fails at media upload

- **WHEN** 用户点发布且 `ensureComposeMediaUploaded` 抛出
- **THEN** MUST 输出 `[UcgCompose] compose publish fail stage=upload err=…`
- **AND** 用户 UI MAY 仍显示泛化「发布失败」

#### Scenario: Publish succeeds after video upload

- **WHEN** 视频帖发布成功
- **THEN** MUST 输出 `[UcgCompose] compose publish ok postId=…`（或等价标识）
- **AND** `[ApiHttp]` MUST 可见 `POST /v2/posts`

### Requirement: Video transcode gate SHALL remain under UcgVideo tag

Video validate, ffmpeg normalize, and `ucgUploadLocalVideo` byte upload diagnostics MUST use `[UcgVideo]` only, not `[UcgCompose]`. Failures in those steps MUST log under `[UcgVideo]`.

视频转码/upload 门闸 MUST 仅用 `[UcgVideo]`；失败 MUST 在该 tag 下可观测。

#### Scenario: FFmpeg normalize failure

- **WHEN** `ucgNormalizeVideoNative` 失败
- **THEN** logcat MUST 包含 `[UcgVideo] normalize fail: …`
- **AND** MUST NOT 将 ffmpeg 细节仅写入 `[UcgCompose]`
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

<!-- migrated-from: ucg-playback-debug-log -->

### Requirement: CDN inline playback failures SHALL emit UcgPlay debug logs

In debug builds, when UCG CDN/network video playback via `VideoPlayerController.networkUrl` fails (poster extract, initialize, play, or runtime `hasError`) or when external fallback is invoked, the client MUST emit structured logs through `AppDebugLog.ucgPlay` with tag `[UcgPlay]` and ISO8601 timestamp. Logs MUST include failure stage, optional scene, truncated error description, elapsed milliseconds where applicable, and external route (`intent` | `browser` | `browser-fallback`). Logs MUST NOT include full URLs with secrets; only host and media key basename.

Debug 构建下，CDN/网络视频内联播放失败或外链兜底时 MUST 经 `AppDebugLog.ucgPlay` 输出 `[UcgPlay]` 日志，含 stage、err、elapsedMs、external route；不得输出完整敏感 URL。

#### Scenario: Inline init failure is logged

- **WHEN** `UcgInlineVideoPlayer` 对 CDN `videoUrl` 执行 `initialize` 失败
- **THEN** logcat MUST 可见 `[UcgPlay]` 行含 `stage=init` 与 `err=`（来自 `errorDescription` 或 exception）
- **AND** MUST 含 `elapsedMs=`

#### Scenario: External open logs route on Android

- **WHEN** Android 用户点击「用系统播放器打开」CDN https URL
- **THEN** `[UcgPlay]` MUST 记录 `stage=external` 与 `route=intent|browser|browser-fallback`
- **AND** MUST 记录 `ok` 或 `fail`

#### Scenario: Runtime playback error is logged

- **WHEN** 全屏或内联播放中 `VideoPlayerController.value.hasError` 变为 true
- **THEN** `[UcgPlay]` MUST 记录 `stage=runtime` 与 `err=`

#### Scenario: UcgPlay is script-filterable

- **WHEN** 开发者运行 `app/scripts/logcat_api_http.ps1`
- **THEN** `$Tags` MUST 包含 `[UcgPlay]`
- **AND** 终端 MUST 能过滤播放失败行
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

### Requirement: OpenSpec source of truth SHALL be per-domain spec files

The repository MUST keep OpenSpec behavior in `openspec/specs/<domain>/spec.md` for the eighteen project domains. The repository MUST NOT treat `openspec/specs/v*.md` monolith files as the source of truth.

仓库 OpenSpec 真相 MUST 为十八域的 `openspec/specs/<domain>/spec.md`；MUST NOT 再以 `v*.md` 巨石作为真相。

#### Scenario: CLI lists domain specs

- **WHEN** 维护者运行 `openspec list --specs`
- **THEN** 输出 MUST 包含全部十八域
- **AND** MUST NOT 依赖 `v*.md` 巨石

### Requirement: OpenSpec archive SHALL merge then delete the change

After a change is complete, archival MUST merge pending deltas into main specs unless skip-specs is explicit because mains were already updated, then MUST delete `openspec/changes/<change-id>/`. Archival MUST NOT keep dated copies under `openspec/changes/archive/` by default.

归档 MUST 合并 delta（或显式 skip-specs），然后 MUST 删除该 change 目录；默认 MUST NOT 保留 `changes/archive/` 历史副本。

#### Scenario: Solo archive leaves no archive folder entry

- **WHEN** 维护者按项目约定归档一个已完成 change
- **THEN** `openspec/changes/<change-id>/` MUST 不存在
- **AND** MUST NOT 新建 `openspec/changes/archive/YYYY-MM-DD-<change-id>/` 作为默认结果

### Requirement: OpenSpec artifacts SHALL be Simplified Chinese with normative English

OpenSpec Markdown artifacts MUST be written primarily in Simplified Chinese, and every `### Requirement` body MUST include the English word SHALL or MUST.

OpenSpec 制品 MUST 以简体中文为主；每条 `### Requirement` 正文 MUST 含英文 SHALL 或 MUST。

#### Scenario: New requirement wording

- **WHEN** 作者新增一条 Requirement
- **THEN** 正文 MUST 含 SHALL 或 MUST
- **AND** 说明性文字 MUST 为简体中文（专有名词除外）

### Requirement: Automated test files MUST NOT be added unless requested

Implementers MUST NOT create or expand `**/test/**` test files for product or OpenSpec work unless the user explicitly requests tests in the current conversation.

除非用户在本轮对话明确要求，实现者 MUST NOT 新建或扩展 `**/test/**` 测试文件。

#### Scenario: Default implementation without tests

- **WHEN** 实现功能或 OpenSpec 任务且用户未要求测试
- **THEN** 工作区 MUST NOT 新增 `*_test.dart`（或同级测试文件）

### Requirement: dynamic Ref AsyncValue reads MUST be typed

Functions that accept `dynamic ref` MUST NOT call AsyncValue-only members such as `.asData` directly on `ref.read(...)` results; they MUST first cast to `AsyncValue<T>` or read via `ProviderContainer`.

接受 `dynamic ref` 的函数 MUST NOT 对 `ref.read` 结果直接链式 `.asData`；MUST 先 `as AsyncValue<T>` 或经 `ProviderContainer` 读取。

#### Scenario: Avoid NoSuchMethodError on asData

- **WHEN** 辅助函数以 `dynamic ref` 读取 AsyncValue provider
- **THEN** 代码 MUST 在调用 `.asData` / `.value` 前完成静态类型收窄

### Requirement: Baby entertainment manage funnel MUST use stable client-usage featureIds

The client SHALL register stable baby-play manage-funnel `featureId` values in the client-usage dictionary and emit them with Chinese `description` values that MUST NOT contain `|`. All emissions MUST follow existing client-usage auth, silent-failure, and non-blocking rules.

幼儿娱乐管理漏斗 MUST 登记稳定 featureId 并上报；中文 description MUST NOT 含 `|`；上报 MUST 遵循既有 client-usage 鉴权与静默失败规则。

#### Scenario: Dictionary covers manage funnel

- **WHEN** 实现本变更的 usage 挂钩
- **THEN** `ClientUsageEvents`（或等价字典）MUST 含：`baby_play_dock_tap`、`page_baby_play_manage_show`、`baby_play_mode_sequential`、`baby_play_mode_shuffle`、`baby_play_auto_next_on`、`baby_play_auto_next_off`、`baby_play_color_picker_open`、`baby_play_import_ok`、`baby_play_record_start`、`baby_play_record_save_ok`、`baby_play_builtin_enable`、`baby_play_builtin_disable`、`baby_play_preview_start`、`baby_play_rename_ok`、`baby_play_delete_ok`、`baby_play_enter_play_tap`（或文档等价名）

#### Scenario: Silent and non-blocking

- **WHEN** 任一条本变更 usage 上报失败
- **THEN** 客户端 MUST NOT Toast 且 MUST NOT 回滚已成功的业务 UI

### Requirement: Baby entertainment manage actions MUST report on tap or success as specified

Dock tap, manage page show, mode and auto-next toggles, color-picker open, record start, builtin enable/disable, preview start, and enter-play MUST emit fire-and-forget on the user action. Import, record-save, rename, and delete MUST emit only after the local operation succeeds. Cancelled pickers and failed ops MUST NOT emit success events.

入口与切换类 MUST 动作即报；导入/录音保存/重命名/删除 MUST 成功后报；取消或失败 MUST NOT 冒充成功事件。

#### Scenario: Dock tap reports

- **WHEN** 已登录用户 interactive 点按幼儿娱乐 EdgeDock
- **THEN** 客户端 MUST 异步上报 `baby_play_dock_tap`（或等价）

#### Scenario: Manage page show reports

- **WHEN** 已登录用户打开幼儿娱乐管理页且页面变为可见
- **THEN** 客户端 MUST 上报 `page_baby_play_manage_show`（或等价）

#### Scenario: Enter play tap reports

- **WHEN** 已登录用户点击管理页「进入娱乐界面」
- **THEN** 客户端 MUST 异步上报 `baby_play_enter_play_tap`（或等价）且 MUST NOT 等待上报完成再导航

#### Scenario: Success-only for import rename delete record-save

- **WHEN** 用户取消文件选择、录音未保存成功、或重命名/删除失败
- **THEN** 客户端 MUST NOT 上报对应的 `*_ok` / `record_save_ok` 成功事件

### Requirement: Entertainment play-screen gestures MUST NOT emit baby-play manage featureIds

Press, release, follow-finger ball motion, and double-back exit on the entertainment fullscreen play screen MUST NOT emit the baby-play manage-funnel featureIds listed for this change.

娱乐全屏触控与双返回 MUST NOT 上报本变更管理漏斗 featureId。

#### Scenario: Play-screen gestures excluded

- **WHEN** 用户仅在娱乐全屏页触控播停或双返回
- **THEN** 客户端 MUST NOT 上报本变更所列 baby_play manage featureId
