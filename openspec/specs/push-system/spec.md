# push-system

## Purpose

推送 token 注册、通知横幅与偏好、Live Activity，以及点击路由与角标行为。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: app-global-push-registration -->

### Requirement: Client SHALL register push tokens via global app API when logged in
The client SHALL register and unregister vendor push tokens using `POST /app/api/push/register` and `POST /app/api/push/unregister` with Bearer auth, body fields `channel`, `token`, and `deviceKey`. Registration MUST be treated as an app-global capability and MUST NOT depend on UCG home session activation, UCG chat WebSocket readiness, or WeChat-binding checks. JWT `wxId` on the server means the logged-in user id only. 推送注册 **必须** 走全局 `/app/api/push/*`；**必须** 仅以已登录为门闸；**不得** 依赖 UCG 会话/WS/绑微信。

#### Scenario: Register after login without WeChat bind check
- **WHEN** 用户已登录（含未绑定微信社区能力的账号）且设备可取得厂商 token
- **THEN** 客户端 MUST 允许调用 `POST /app/api/push/register`（在 channel 可映射时）

#### Scenario: Must not use deleted UCG push paths
- **WHEN** 客户端发起推送注册或注销
- **THEN** 请求 path MUST 为 `/app/api/push/register` 或 `/app/api/push/unregister`；MUST NOT 调用 `/ucg/app/api/push/*`

#### Scenario: Decoupled from UCG session
- **WHEN** UCG chat WebSocket 未就绪或 `activateUcgHomeSession` 未完成
- **THEN** 客户端仍 MUST 允许在已登录条件下尝试全局 push 注册

#### Scenario: Logout unregisters
- **WHEN** 用户登出
- **THEN** 客户端 MUST 调用（或尝试）`POST /app/api/push/unregister` 并清理本地注册缓存

### Requirement: Global push registration SHALL keep operational safeguards
The global registration flow SHALL keep a stable `deviceKey`, single-flight in-flight protection, and failure circuit-breaking / short cooldown, and MUST skip duplicate POSTs when channel, token, and deviceKey are unchanged. 全局注册 **必须** 保留 deviceKey、single-flight 与失败熔断；指纹未变 **必须** 跳过重复 POST。

#### Scenario: Skip duplicate register
- **WHEN** channel、token、deviceKey 与上次成功注册一致
- **THEN** 客户端 MUST NOT 重复 POST register

### Requirement: Global push registration MUST respect app notification preference

The client’s global push registration bootstrap and manual sync paths MUST NOT register a vendor push token when the persisted app message-notification preference is disabled, even if the user is logged in and OS notification permission is granted. When the preference is enabled, existing login-gated register behavior remains in force. 全局 push register **必须** 在应用层通知偏好关闭时跳过注册。

#### Scenario: Bootstrap skips register when preference off

- **WHEN** 用户已登录但消息通知偏好为关闭
- **THEN** `syncAppPushRegistration` / bootstrap MUST NOT 调用成功路径的 `POST /app/api/push/register`
- **AND** MUST NOT 仅因登录态而覆盖用户关闭偏好

#### Scenario: Preference on allows register

- **WHEN** 消息通知偏好开启且用户已登录且通道/token 可用
- **THEN** 客户端 MAY 按既有全局注册流程调用 `POST /app/api/push/register`
---
---
---
---
---
---
---
---
---

<!-- migrated-from: app-notification-preference -->

### Requirement: App SHALL persist a message-notification preference that gates push registration

The client SHALL maintain a persisted application-level preference for message notifications (default enabled). When the preference is disabled, the client MUST call push unregister (or equivalent) and MUST NOT automatically register vendor push tokens via the global push bootstrap/register path. When the preference is enabled and the user is logged in, registration MAY proceed subject to OS notification permission and existing channel/token rules. The message-notification preference MUST NOT gate iOS Live Activity token listening or `POST /app/api/push/live-activity/register`; when the preference is disabled and the user remains logged in, the client MUST still be allowed to listen for ActivityKit tokens and register them on the live-activity path. 客户端 **必须** 持久化消息通知偏好（默认开启）；偏好关闭时 **必须** 对设备推送 unregister 且 **不得** 自动 register 厂商/APNs 设备 token。消息通知偏好 **必须不得** 阻断 iOS Live Activity 监听与 `live-activity/register`；偏好关闭且仍已登录时，客户端 **必须** 仍可监听并上报 LA token。

#### Scenario: User turns preference off in settings

- **WHEN** 已登录用户在消息通知设置将总开关关闭
- **THEN** 客户端 MUST 将偏好持久化为关闭
- **AND** MUST 发起 `POST /app/api/push/unregister`（或既有 unregister 封装）
- **AND** 随后的登录态 bootstrap / sync register MUST NOT 在偏好仍关闭时成功注册新的**设备**推送 token

#### Scenario: User turns preference on with OS permission granted

- **WHEN** 用户将总开关打开且系统通知已授权且已登录
- **THEN** 客户端 MUST 允许走既有全局 push register 路径

#### Scenario: Message preference off does not stop Live Activity register

- **WHEN** 已登录用户关闭消息通知偏好且系统仍可提供 Live Activity Push-to-Start token
- **THEN** 客户端 MUST NOT 仅因消息偏好关闭而停止 LA 监听
- **AND** MUST 仍允许将 token 经 `POST /app/api/push/live-activity/register` 上报

### Requirement: Settings SHALL expose a notifications page explaining scope and toggle

When the user is logged in, Settings Center MUST show an entry that navigates to a notifications settings page. That page MUST explain what message notifications include (at least predict-imminent event reminders, and that other server-visible pushes sharing the same token are covered by the same switch) and MUST provide the master preference toggle. When OS permission is denied, the page MUST offer a path to request permission or open system settings as appropriate. 已登录时设置中心 **必须** 提供消息通知入口与说明子页及总开关；系统未授权时 **必须** 提供授权或跳转系统设置的路径。

#### Scenario: Open notifications settings

- **WHEN** 已登录用户从设置中心进入消息通知
- **THEN** 客户端 MUST 展示通知范围说明与总开关
- **AND** MUST NOT 暗示可单独关闭预测而保留其它同源推送（一期总开关）

#### Scenario: Guest has no settings entry

- **WHEN** 用户未登录
- **THEN** 设置中心 MUST NOT 展示需登录才能生效的消息通知管理入口（或等价：进入后无法开启有效推送注册）

### Requirement: Client SHALL detect OS notification authorization status

On supported mobile platforms the client SHALL be able to read whether the app’s notification capability is currently authorized (granted/limited vs denied/permanently denied), and MUST refresh that status when the app returns to foreground (resume). Web MAY treat notifications as unsupported and MUST NOT claim OS authorization. 移动端 **必须** 能探测系统通知授权并在 resume 时刷新。

#### Scenario: Resume after enabling in system settings

- **WHEN** 用户从系统设置打开通知后回到 App
- **THEN** 客户端 MUST 重新探测授权状态
- **AND** 若已授权且偏好开启且已登录，MAY 触发 push register 同步
---
---
---
---
---
---
---
---
---

<!-- migrated-from: app-notify-banner -->

### Requirement: App SHALL fetch notify banner from NOTIFY_BASE_URL on home entry

客户端 MUST 通过 `--dart-define=NOTIFY_BASE_URL` 配置独立基址（`AppEnv.notifyBaseUrl`），与 `API_BASE_URL` 分离。若 `NOTIFY_BASE_URL` 为空，MUST 回退 legacy `--dart-define=STATUS_BASE_URL`（默认 `https://status.pangbao.cuplay.top`）。进入 `/home` 且 **`UcgHomeShell` 挂载后** MUST 在 postFrameCallback（或等价首帧回调）发起 `GET {notifyBaseUrl}/app/api/status/banner`（无鉴权），**未登录用户 MUST 同样执行**。该拉取与弹窗 MUST 由主壳启动编排触发，MUST NOT 依赖喂养页 `HomeScreen` mount。拉取与展示 MUST **先于**版本更新弹窗，且若展示了 notify 弹窗则 MUST **await 关闭后** 再进入版本步骤。App lifecycle resume 与主壳已挂载期间的登录成功 MUST NOT 再次自动拉取/弹 notify。

#### Scenario: logged out user sees maintenance

- **WHEN** 用户未登录且 notify 服务返回 `active=true`
- **THEN** 主页 MUST 展示维护弹窗

#### Scenario: legacy STATUS_BASE_URL still works

- **WHEN** 构建仅传入 `STATUS_BASE_URL` 且未传 `NOTIFY_BASE_URL`
- **THEN** `AppEnv.notifyBaseUrl` MUST 使用该 legacy 值

#### Scenario: 预测页着陆也拉 notify

- **WHEN** 用户进入 `/home` 且当前页为智能预测（喂养页可能尚未构建）
- **THEN** 客户端 MUST 仍发起 notify banner 拉取（并在 active 时弹窗）

#### Scenario: resume 不自动弹 notify

- **WHEN** 应用 resume 且主壳仍挂载
- **THEN** 客户端 MUST NOT 仅因 resume 再次自动展示 notify 弹窗

#### Scenario: 登录中途不自动弹 notify

- **WHEN** 主壳已挂载期间用户登录成功
- **THEN** 客户端 MUST NOT 因此再次自动展示 notify 弹窗

### Requirement: dismissible banner SHALL support never-again with contentKey

当 `dismissible=true` 时，弹窗 MUST 可关闭并 MAY 勾选「不再提示」。勾选关闭时 MUST 将 `contentKey`（`trim(title)+\n+trim(message)`）写入 SharedPreferences 键 `status_banner_dismiss_content_key_v1`。当 `dismissible=false` 时，弹窗 MUST NOT 可点遮罩关闭，MUST NOT 因 Android/iOS 系统返回关闭，MUST 仅提供「退出」按钮并调用 `SystemNavigator.pop()`；MUST NOT 提供「刷新」或任何关闭弹窗而不退出 App 的控件。

#### Scenario: same content re-activated

- **WHEN** 用户已对某 contentKey 勾选不再提示，且服务端再次 `active=true` 且文案未变
- **THEN** 客户端 MUST NOT 再次展示该弹窗

#### Scenario: Android back during blocking banner

- **WHEN** 强阻断弹窗展示中用户按系统返回
- **THEN** 弹窗 MUST 保持可见

#### Scenario: user taps exit on blocking banner

- **WHEN** 用户点击「退出」
- **THEN** App MUST 调用 `SystemNavigator.pop()` 退出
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

<!-- migrated-from: live-activity-clear-activity-on-app-open -->

### Requirement: Client MUST NOT post Live Activity update ack

The client MUST NOT decode ContentState.`ack` for delivery receipt purposes, MUST NOT observe ActivityKit content updates solely to acknowledge delivery, and MUST NOT call `POST /app/api/push/live-activity/ack` from native or Dart. Lock-screen UI MUST continue to render from `phase` / `items` (and other business fields) without depending on `ack`. 客户端 MUST NOT 再为送达回执解码或上报 `ack`；MUST NOT 调用 ack HTTP。

#### Scenario: No ack HTTP after ContentState update

- **WHEN** 统一 Live Activity 收到 ContentState 更新
- **THEN** 客户端 MUST NOT `POST /app/api/push/live-activity/ack`

#### Scenario: ContentState without ack still renders

- **WHEN** ContentState 不含 `ack` 键
- **THEN** 锁屏/Island MUST 仍按业务字段正常展示且 MUST NOT 因缺 `ack` 失败

### Requirement: App open without local Live Activity MUST clear server activity token

When the Flutter app is in a logged-in state (Bearer available) and reaches a cold-start ready point or `AppLifecycleState.resumed`, the client MUST query whether any `BabyLiveActivityAttributes` Live Activity currently exists on device via ActivityKit (through native bridge as needed). If none exists, the client MUST `POST /app/api/push/live-activity/activity/clear` with Bearer authentication and JSON body `deviceKey` equal to this device’s push/live-activity device key. If at least one such Live Activity exists, the client MUST NOT call clear for that check. If the user is not logged in, the client MUST skip clear and MUST run the check again after login becomes available. Clear MUST NOT locally start a new Live Activity. 登录态打开/回前台且本机无统一 LA 时 MUST 鉴权 clear；有 LA MUST NOT clear；未登录跳过并在登录后补跑。

#### Scenario: No local activity triggers authenticated clear

- **WHEN** 用户已登录且 App resumed（或冷启动就绪），本机无 `BabyLiveActivityAttributes` 活动
- **THEN** 客户端 MUST `POST .../app/api/push/live-activity/activity/clear`，带 Bearer 与本机 `deviceKey`

#### Scenario: Local activity present skips clear

- **WHEN** 用户已登录且 App resumed，本机仍有至少一条统一 LA
- **THEN** 客户端 MUST NOT 调用 clear

#### Scenario: Logged out skips clear

- **WHEN** App resumed 但无可用 Bearer
- **THEN** 客户端 MUST NOT 调用 clear
- **AND** 登录成功后 MUST 再执行一次有无 LA 检查（并在无 LA 时 clear）

#### Scenario: Clear does not locally start Live Activity

- **WHEN** clear 请求已发出（成功或失败）
- **THEN** 客户端 MUST NOT 因此调用 `Activity.request` 或等价本地 start

### Requirement: Clear side-effect HTTP MUST be single-flight and observable

Lifecycle or login-triggered clear MUST reuse an in-flight request for the same device key (single-flight), MUST coalesce bursty resume events within a short window, MUST NOT silently swallow errors (MUST log via approved debug/API log outlets), and MUST NOT be started unconditionally from provider construction alone. clear 副作用 HTTP MUST single-flight、短窗合并、可观测失败，MUST NOT 在 provider 创建时无条件自动连打。

#### Scenario: Concurrent resume shares one clear

- **WHEN** 短时间内多次 resumed 且均判定需 clear
- **THEN** 客户端 MUST 至多保持一次 in-flight clear（其余复用或合并），MUST NOT 无界并发连打
---
---
---
---
---

<!-- migrated-from: live-activity-update-ack -->

### Requirement: ContentState SHALL decode optional ack alongside phase and items

The iOS unified Live Activity ContentState (`BabyLiveActivityAttributes.ContentState`) MUST decode an optional opaque string field `ack` that arrives in the same APNs update ContentState payload as `phase` and `items` (twin Go injects `ack` only on `event=update`). Missing or empty `ack` MUST decode to an empty value without failing the whole ContentState. Lock-screen and Dynamic Island UI MUST ignore `ack` for rendering. ContentState 必须解码与 phase/items 同包下发的可选 `ack`；缺省不得导致解码失败；UI 必须忽略该字段。

#### Scenario: Update payload with ack decodes

- **WHEN** 系统向统一 Live Activity 投递 ContentState 含非空 `ack` 与 `items`
- **THEN** 客户端 MUST 成功解码 `ack` 为该非空字符串
- **AND** 锁屏/Island MUST 仍仅按 `items`/`phase` 展示，MUST NOT 因 `ack` 改变视觉

#### Scenario: Start or end without ack still decodes

- **WHEN** ContentState 缺少 `ack` 键或 `ack` 为空
- **THEN** 客户端 MUST 将 `ack` 视为空且 MUST NOT 因缺键抛错或拒绝更新

### Requirement: iOS native SHALL POST live-activity ack when ContentState ack is non-empty

When the main app Runner observes a ContentState update (including reading the current `activity.content.state` when attaching an observer) for `BabyLiveActivityAttributes` and the decoded `ack` is non-empty, the iOS **native** layer MUST immediately `POST /app/api/push/live-activity/ack` with JSON body fields `wxId` (non-zero, from the same cached register context as live-activity register), `deviceKey`, and `ack` equal to that ContentState value. The request MUST NOT require Bearer/JWT. The client MUST NOT implement Dart/Flutter supplemental transmission of this ack. Failure to POST MUST NOT crash the app. Empty `ack` MUST NOT trigger the request. 主 App 原生在 ContentState.`ack` 非空时 MUST 立即免鉴权 POST ack；MUST NOT 经 Dart 补传；空 ack MUST NOT 请求；失败 MUST NOT 崩溃。

#### Scenario: Non-empty ack triggers native POST

- **WHEN** ActivityKit 向 Runner 交付统一 LA 的 ContentState 且 `ack` 非空，且本地已缓存非零 `wxId`、非空 `deviceKey` 与 apiBase
- **THEN** 原生 MUST `POST .../app/api/push/live-activity/ack`，body 含该 `wxId`、`deviceKey` 与同一 `ack`
- **AND** MUST NOT 依赖 Flutter 引擎已启动或 MethodChannel 投递

#### Scenario: Empty ack does not POST

- **WHEN** ContentState 更新且 `ack` 为空或缺失
- **THEN** 客户端 MUST NOT 调用 `live-activity/ack`

#### Scenario: No Dart supplemental ack path

- **WHEN** 任意 Live Activity ContentState 含非空 `ack`
- **THEN** 客户端 MUST NOT 要求 Dart 侧再发一次 ack 补传作为成功条件

#### Scenario: Missing register context skips without crash

- **WHEN** ContentState.`ack` 非空但本地无可用 `wxId` 或 `deviceKey` 或 apiBase
- **THEN** 原生 MUST 跳过本次 POST 且 MUST NOT 崩溃
---
---
---
---
---

<!-- migrated-from: push-click-home-route -->

### Requirement: Notification tap SHALL be stored until the home shell can route it

The client MUST record the latest notification-tap `bizType` and MUST NOT push a feature route directly from the tap callback. If the current location is not `/home`, the client MUST navigate to `/home` first. The home shell MUST consume the pending value only after `/home` is the active location and the session login state is known. The client MUST NOT wait for prediction lists, history, or unread HTTP before consuming. A newer tap MUST replace an unconsumed value rather than queue. 点击回调 **必须** 只暂存最新 `bizType` 并先进入 `/home`；主页在会话已知后消费，**不得** 排队，**不得** 等预测或未读接口。

#### Scenario: Tap while a child route is open

- **WHEN** 用户在非 `/home` 页面点击一条带可识别 `bizType` 的可见通知
- **THEN** 客户端 MUST 先进入 `/home`
- **AND** MUST 在主页会话状态已知后再按该 `bizType` 分流

#### Scenario: A second tap replaces the first

- **WHEN** 上一次点击的 `bizType` 尚未被主页消费，又收到一次新的点击
- **THEN** 客户端 MUST 只保留最新的 `bizType`

#### Scenario: Cold start does not drop the tap

- **WHEN** 应用进程未在运行，用户点击一条可见通知从而冷启动
- **THEN** 客户端 MUST 在主页就绪后仍能读到该次点击的 `bizType`（或确认该载荷没有可识别 `bizType`）

### Requirement: Home SHALL route known biz types and ignore the rest

After consuming a tap, the home shell MUST apply exactly these outcomes: missing, empty, unknown, or `ucg_silent_badge` values MUST NOT request a page change; when the user is not logged in the shell MUST remain on the prediction page and MUST NOT present the UCG messages-tab login prompt; `predict_imminent` MUST request the prediction page and MUST NOT open UCG; `ucg_alert` while logged in MUST request the UCG pager page. Foreground notification-banner taps MUST use this same path. 主页 **必须** 只对 `predict_imminent` 与已登录的 `ucg_alert` 切页；未登录、未知类型与静默角标 **不得** 额外跳转，前台横幅点击走同一路径。

#### Scenario: Predict-imminent opens the prediction page

- **WHEN** 已消费的 `bizType` 为 `predict_imminent`
- **THEN** 主页 MUST 切到预测主页
- **AND** MUST NOT 进入 UCG 页或消息 Tab

#### Scenario: Logged-out UCG tap stays on prediction

- **WHEN** 用户未登录且已消费的 `bizType` 为 `ucg_alert`
- **THEN** 主页 MUST 留在预测主页
- **AND** MUST NOT 弹出登录提示

#### Scenario: Unknown payload only opens the app

- **WHEN** 点击载荷没有 `bizType`，或值不是 `ucg_alert` 与 `predict_imminent`
- **THEN** 客户端 MUST NOT 因该次点击请求切页

### Requirement: Logged-in UCG tap SHALL open the messages tab after the UCG shell is mounted

When `bizType` is `ucg_alert` and the user is logged in, the client MUST switch to the UCG home page and, once `UcgShell` is mounted, MUST invoke the same handler used by tapping the messages tab (conversation refresh, interaction refresh, and unread sync). The client MUST NOT wait for those HTTP calls to finish before selecting the tab, and MUST NOT synthesize a pointer event. If UCG eligibility is not qualified, the existing lock overlay MUST remain the visible surface; the client MUST NOT navigate to a separate lock route. If the shell is already mounted, the client MUST select the messages tab without waiting for another load cycle. 已登录的 UCG 点击 **必须** 在壳挂载后走消息 Tab 的既有处理；资格未过时可见表面仍是锁层。

#### Scenario: Qualified user reaches the messages list

- **WHEN** 已登录且 UCG 资格已通过的用户点击 `ucg_alert` 通知
- **THEN** 客户端 MUST 切到 UCG 页并进入消息列表
- **AND** MUST 触发与用户点消息 Tab 相同的会话、互动与未读刷新

#### Scenario: Unqualified user stops on the lock overlay

- **WHEN** 已登录但 UCG 资格未通过的用户点击 `ucg_alert` 通知
- **THEN** 可见表面 MUST 为 UCG 页上的既有锁层
- **AND** 客户端 MUST NOT 打开独立的锁页路由

#### Scenario: Shell already mounted

- **WHEN** 用户已停留在已挂载的 UCG 壳上并点击 `ucg_alert` 通知
- **THEN** 客户端 MUST 直接执行消息 Tab 处理
- **AND** MUST NOT 等待新的一轮页面加载完成
---

### Requirement: iOS notification tap SHALL deliver bizType to Flutter reliably

On iOS, a user tap on a visible remote notification MUST deliver a parseable `bizType` (when present at the APNs userInfo root as a string, per push-service contract) into the same Flutter tap inbox used by Android. The client MUST cover warm taps via the notification-center receive callback and cold starts via both legacy launch options and UIScene connection `notificationResponse` when applicable. If the MethodChannel is not ready at tap time, the client MUST retain the pending `bizType` and MUST expose it to Dart after the handler binds (including a post-bind fetch), and MUST NOT silently discard a known tap solely because the first invoke failed. 在 iOS 上，可见远程通知点击 **必须** 把根级字符串 `bizType`（当载荷含该字段时）送入与 Android 相同的 Flutter 点击收件箱；热点击走通知中心回调，冷启 **必须** 覆盖 launchOptions 与 UIScene `notificationResponse`；channel 未就绪时 **必须** 暂存并在绑定后可被 Dart 拉取，**不得** 因首次 invoke 失败而静默丢弃已知点击。

#### Scenario: Warm tap while already on home UCG page

- **WHEN** 应用已在运行且用户位于主壳 UCG 页，点击通知栏中 `bizType` 为 `predict_imminent` 的可见通知
- **THEN** Flutter 点击收件箱 MUST 记录到该 `bizType`
- **AND** 主壳 MUST 按既有分流切到预测页

#### Scenario: Cold start via UIScene notification response

- **WHEN** 应用进程未运行，用户点击可见通知冷启动，且系统通过 UIScene connection options 提供 `notificationResponse`
- **THEN** 客户端 MUST 从该响应提取并暂存点击载荷中的 `bizType`（若存在）
- **AND** Dart 在绑定通知点击后 MUST 仍能读到该次点击

#### Scenario: Channel not ready on first invoke

- **WHEN** 原生已收到通知点击并解析出 `bizType`，但当时 Flutter MethodChannel 尚未可投递
- **THEN** 原生 MUST 保留 pending `bizType`
- **AND** Dart 在绑定 handler 之后 MUST 能取得该 pending 值并写入收件箱

### Requirement: Push-click delivery failures SHALL toast in release builds

When the client determines that an iOS (or shared) notification-tap handling step failed—including MethodChannel / getInitial errors, or a confirmed tap callback whose payload cannot yield a `bizType` key—the client MUST present an error toast via the existing app toast entry (`showAppToast` or `apiToastProvider`) in **both** debug and release builds. Ordinary app launch with no tap (null initial payload) MUST NOT toast. Successful inbox record and successful home routing MUST NOT toast. 当客户端判定通知点击处理失败（含 channel/getInitial 异常，或已确认的点击回调无法解析出 `bizType` 键）时，**必须** 经既有 Toast 入口在 Debug **与** Release 弹出错误提示；无点击的普通启动 **不得** Toast；成功入收件箱与成功分流 **不得** Toast。

#### Scenario: Parse failure after confirmed tap

- **WHEN** iOS 已确认一次通知点击回调到达 Dart，但载荷无法解析出 `bizType` 键
- **THEN** 客户端 MUST 弹出错误 Toast（Release 包同样弹出）
- **AND** MUST 经 `AppDebugLog.ucgPush`（或既有 ucgPush 日志路径）记录原因

#### Scenario: getInitial or channel error

- **WHEN** Dart 调用 iOS `getInitialNotificationTap`（或等价补拉）抛错，或热点击 channel 投递向 Dart 上报失败
- **THEN** 客户端 MUST 弹出错误 Toast（Release 包同样弹出）

#### Scenario: Normal launch without tap

- **WHEN** 用户普通冷启动且不存在待处理的通知点击 pending
- **THEN** 客户端 MUST NOT 因「初始点击为空」弹出 Toast
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-launcher-badge-push -->

### Requirement: Server SHALL compute absolute total unread for push badge

ucg-service MUST compute `totalUnread(wxId)` as the sum of all conversation `unread_count` for the recipient plus the count of `ucg_notification` rows where `recipient_wx_id = wxId` and `read_at IS NULL`. Every push payload `badge` field MUST be this absolute total, not a delta.

服务端必须按会话未读之和加未读互动通知数计算绝对未读总数；推送 badge 必须为绝对值而非增量。

#### Scenario: 私信与互动合计

- **WHEN** 用户有 2 条会话未读且 1 条未读互动通知
- **THEN** `totalUnread` SHALL 等于 3
- **AND** 下一条推送的 `badge` SHALL 为 3

#### Scenario: 全部已读为零

- **WHEN** 用户所有会话与互动通知均已读
- **THEN** `totalUnread` SHALL 为 0

### Requirement: Server SHALL send visible push with alert and badge on new unread events

On new DM delivery to a recipient and on new `comment_on_post` / `mention_in_comment` notification insert, ucg-service SHALL send a **visible** push to all registered devices for that `wx_id` via the device's `channel` (APNs, HMS, or MiPush). The push MUST include localized alert body (e.g.「{nickname}发来一条私信」「{nickname}评论了你的动态」) and `badge = totalUnread`. v1 MUST send push even when the recipient has an active WebSocket session. v1 MUST NOT collapse multiple DMs in the same conversation into one notification.

新私信或新互动通知写入后，服务端必须向该用户全部已注册设备发送可见推送（含 alert 文案与绝对 badge）；v1 在线 WS 已投递仍推送；v1 不折叠同会话多条 DM。

#### Scenario: 新私信可见推送

- **WHEN** 用户 B 收到来自用户 A 的新私信且 B 已 register 设备
- **THEN** ucg-service SHALL 向 B 的各设备发送可见推送
- **AND** alert body SHALL 含 A 的昵称与「发来一条私信」类文案
- **AND** `badge` SHALL 为 B 的当前 `totalUnread`

#### Scenario: 新评论通知可见推送

- **WHEN** `NotifyOnComment` 成功插入 `comment_on_post` 通知
- **THEN** ucg-service SHALL 向收件人发送可见推送
- **AND** alert body SHALL 含 actor 昵称与「评论了你的动态」类文案

#### Scenario: WS 在线仍推送

- **WHEN** 收件人 WebSocket 已连接且 `message_delivered` 已下发
- **THEN** ucg-service SHALL 仍发送启动器角标推送

#### Scenario: 多设备 fan-out

- **WHEN** 同一 wxId 在 iPhone 与华为手机各 register 一台设备
- **THEN** ucg-service SHALL 向两条 `ucg_push_device` 记录各发一次推送

### Requirement: Server SHALL send silent badge-only push on read degradation

When unread count decreases (single notification marked read, all notifications marked read, or conversation marked read), ucg-service SHALL send a **silent** push updating `badge` to the new `totalUnread` without alert/title text. When `totalUnread` is 0, `badge` MUST be 0.

未读减少或全部已读时，服务端必须发送静默推送仅更新 badge，不得展示打扰性 alert；全部已读时 badge 为 0。

#### Scenario: 单条互动通知已读

- **WHEN** 用户 POST `/notifications/comments/read` 含单条 id
- **THEN** ucg-service SHALL 发送静默推送且 `badge` 等于更新后 `totalUnread`
- **AND** SHALL NOT 含可见 alert 文案

#### Scenario: 全部已读角标清零

- **WHEN** 用户 POST `{ "all": true }` 且所有会话也已读
- **THEN** 静默推送 `badge` SHALL 为 0

#### Scenario: 打开聊天标记会话已读

- **WHEN** 业务层将会话 unread 清零
- **THEN** ucg-service SHALL 发送静默 badge 更新

### Requirement: Push dispatcher SHALL use channel-specific senders without FCM

ucg-service MUST implement `ApnsSender`, `HmsSender`, and `MipushSender` behind a common dispatcher. The system MUST NOT use FCM. On vendor-reported invalid token, ucg-service SHALL delete the corresponding `ucg_push_device` row.

推送必须经过 APNs/HMS/MiPush 适配层发送，不得使用 FCM；无效 token 须清理设备行。

#### Scenario: APNs 发送 iOS 设备

- **WHEN** 目标行 `channel=apns`
- **THEN** dispatcher SHALL 使用 APNs 协议发送且 payload 含 `badge`

#### Scenario: 无效 token 清理

- **WHEN** 厂商 API 返回 token 无效
- **THEN** ucg-service SHALL 删除该 `ucg_push_device` 行
- **AND** SHALL 记录错误日志

#### Scenario: 不使用 FCM

- **WHEN** 任意推送发送路径
- **THEN** 系统 SHALL NOT 调用 Firebase Cloud Messaging
---
---
---
---
---

### Requirement: Killed-app visible pushes SHALL still depend on server notification payloads
When the app process is killed, visible system notifications (including UCG badge-related and predict-imminent alerts) SHALL continue to be delivered by vendor channels using server-sent notification payloads; the Android client MUST NOT reintroduce a parallel self-managed OEM push SDK beside `china_push`; tokens MUST come from global `POST /app/api/push/register`. 杀进程可见通知仍依赖服务端可见 payload；Android **不得** 在 china_push 之外再维护并行自研厂商推送 SDK；token **必须** 来自全局注册。

#### Scenario: No parallel Android OEM stack
- **WHEN** 检查 Android 工程推送实现
- **THEN** 自研 HMS/MiPush token 路径 MUST 已移除；厂商通道经 china_push 接入；注册 path MUST 为 `/app/api/push/register`

### Requirement: Live visible pushes SHALL expose bizType to the notification tap

For visible (non-silent) pushes on channels that are already in production use (APNs and HMS), the push-service MUST place `bizType` where the client tap callback can read it. APNs MUST include `bizType` in the notification payload delivered as `userInfo`. HMS MUST include `bizType` in the click Intent extras that the Android push plugin enumerates; storing it only inside a data blob that the tap path does not surface is not sufficient. Silent badge pushes MUST NOT be required to support tap routing. The register API allowlist MUST remain `apns`, `hms`, and `mipush`. 已上线的 APNs 与 HMS 可见推送 **必须** 让点击回调读到 `bizType`；静默推送不要求点击路由；register 白名单 **不得** 因此扩大。

#### Scenario: APNs visible push includes bizType

- **WHEN** push-service 经 APNs 发送 `bizType` 为 `ucg_alert` 或 `predict_imminent` 的可见通知
- **THEN** 通知 payload MUST 含该 `bizType`，且用户点击后 iOS MUST 能把该字段交给 Flutter

#### Scenario: HMS tap extras include bizType

- **WHEN** push-service 经 HMS 发送上述可见通知且用户点击通知
- **THEN** 打开应用的 Intent extras MUST 含可解析的 `bizType`
- **AND** 若默认 click action 不能把该字段带入 extras，发送侧 MUST 改用能带入 extras 的 click intent

#### Scenario: Silent badge is not a tap target

- **WHEN** 发送的是 `ucg_silent_badge`
- **THEN** 系统 MUST NOT 为此增加可见通知条或点击路由字段要求

### Requirement: Unpublished vendor channels SHALL be placeholders only

The push dispatcher MUST reserve sender slots for vivo and oppo that log and skip without calling vendor APIs. The system MUST NOT add vivo or oppo to the push register allowlist in this change, and the Flutter client MUST NOT register tokens for those manufacturers. This change MUST NOT require a Xiaomi click payload and MUST NOT treat Xiaomi delivery or tap routing as an acceptance criterion. vivo 与 oppo **必须** 仅为跳过式占位；本变更 **不得** 把它们纳入 register，也 **不得** 把小米点击作为验收。

#### Scenario: Vivo or oppo send is a no-op

- **WHEN** dispatcher 选中 vivo 或 oppo 占位 Sender
- **THEN** 该 Sender MUST 记录日志并跳过
- **AND** MUST NOT 调用对应厂商推送 API

#### Scenario: Register still rejects vivo and oppo

- **WHEN** 客户端以 channel `vivo` 或 `oppo` 调用 push register
- **THEN** 服务端 MUST 拒绝该 channel
- **AND** Flutter 客户端 MUST NOT 为 OPPO 或 VIVO 厂商发起 register
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-push-token-registration -->

### Requirement: Client SHALL register push token on login with bound wxId

The Flutter app MUST detect the device push channel (`apns` on iOS, `hms` on Huawei Android, `mipush` on Xiaomi Android) and obtain the vendor token. When the user is logged in with non-zero wxId (`isUcgWxAccountBound`), the client SHALL call `POST /ucg/app/api/push/register` with `{ channel, token, deviceKey }`. The client MUST NOT use FCM or register on unsupported Android OEMs. On logout, the client SHALL call `POST /ucg/app/api/push/unregister` for the same `deviceKey` (and channel). Push register triggered from session listeners, token refresh callbacks, or UCG home session activation MUST use single-flight deduplication, MUST circuit-break after repeated failures within the same session, MUST ignore self-triggered token refresh events while register is in-flight, and MUST skip duplicate POST when channel, token, and deviceKey are unchanged since the last successful register.

已登录且 wxId 已绑定时，客户端必须检测厂商通道、获取 token 并调用 register；登出必须 unregister。由 session listen、token 回调或 UCG 会话激活触发的 register 必须 single-flight、失败熔断、in-flight 忽略自触发 refresh、成功且身份未变时跳过重复 POST。

#### Scenario: iOS 登录后注册 APNs

- **WHEN** 用户在 iOS 登录且 wxId 非零
- **THEN** App SHALL 获取 APNs device token
- **AND** SHALL POST register body `{ "channel": "apns", "token": "...", "deviceKey": "..." }`

#### Scenario: 华为设备登录后注册 HMS

- **WHEN** 用户在华为 Android 设备登录且 wxId 非零
- **THEN** App SHALL 获取 HMS Push token
- **AND** SHALL POST register with `"channel": "hms"`

#### Scenario: 小米设备登录后注册 MiPush

- **WHEN** 用户在小米 Android 设备登录且 wxId 非零
- **THEN** App SHALL 获取 MiPush token
- **AND** SHALL POST register with `"channel": "mipush"`

#### Scenario: 登出注销 token

- **WHEN** 用户登出
- **THEN** App SHALL POST `/push/unregister` 含当前 `deviceKey`
- **AND** SHALL NOT 在登出后继续持有有效注册行
- **AND** SHALL 清除 push register 熔断状态与成功 token 缓存

#### Scenario: 非华为小米 Android 不注册

- **WHEN** 用户在非华为、非小米 Android 设备登录
- **THEN** App SHALL NOT 调用 push register
- **AND** SHALL NOT 集成 FCM 作为替代

#### Scenario: token 刷新后重新注册

- **WHEN** 厂商 SDK 回调 token 变更且用户仍登录
- **AND** 新 token 与上次成功 register 缓存不同
- **THEN** App SHALL 再次 POST register（upsert 语义）

#### Scenario: register 失败不得无限重试

- **WHEN** `POST /push/register` 连续失败达到客户端熔断阈值
- **THEN** App SHALL NOT 在无 reset 条件下继续自动 register
- **AND** SHALL NOT 因 iOS `onTokenRefresh` 自触发形成重试环

#### Scenario: 相同 token 不重复 POST

- **WHEN** register 已成功且 channel、token、deviceKey 未变
- **AND** UCG home session 或 session listen 再次触发 register
- **THEN** App SHALL NOT 发送重复 `POST /push/register`

### Requirement: Push register API SHALL persist device tokens in ucg-service

`POST /ucg/app/api/push/register` MUST require Bearer auth with non-zero wxId. ucg-service SHALL upsert into `ucg_push_device` on `(wx_id, device_key, channel)` with columns `token` and `updated_at`. `POST /ucg/app/api/push/unregister` SHALL delete matching rows for the authenticated wxId. Gateway SHALL forward both routes with standard UCG Bearer enforcement.

register/unregister API 必须由 gateway 鉴权转发至 ucg-service，token 持久化于 `ucg_push_device` 表，按 wxId+deviceKey+channel 幂等 upsert。

#### Scenario: register 成功 upsert

- **WHEN** 已登录用户 POST 合法 register body
- **THEN** ucg-service SHALL 写入或更新 `ucg_push_device` 行
- **AND** SHALL 返回 200

#### Scenario: 未登录 register 拒绝

- **WHEN** 请求无有效 Bearer 或 wxId 为零
- **THEN** gateway SHALL 返回 401

#### Scenario: unregister 删除设备行

- **WHEN** 已登录用户 POST unregister 含 `deviceKey`
- **THEN** ucg-service SHALL 删除该 wxId 下匹配 `device_key` 的行（channel 省略时删除该 deviceKey 全部通道）

#### Scenario: 不支持的 channel 拒绝

- **WHEN** register body 中 `channel` 不是 `apns`、`hms`、`mipush` 之一
- **THEN** ucg-service SHALL 返回 400

### Requirement: Client SHALL use stable deviceKey per installation

The client MUST generate or load a persistent `deviceKey` (e.g. UUID stored in secure/local prefs) per app installation. The same `deviceKey` MUST be reused across register/unregister and token refresh for that installation.

每个安装实例必须使用稳定 `deviceKey`，register 与 unregister 须使用同一值。

#### Scenario: 重装后新 deviceKey

- **WHEN** 用户卸载并重装 App
- **THEN** App SHALL 生成新 `deviceKey`
- **AND** 旧设备行 SHALL 在服务端因长期无效 token 清理或用户在新设备 register 后共存（多设备）
---
---
---
---
---

### Requirement: Android token pipeline SHALL use china_push while preserving registration gates
The client push token pipeline SHALL obtain Android tokens via `china_push` and iOS tokens via native APNs, and SHALL register them through the global app push API under login-only eligibility as defined by `app-global-push-registration`. 客户端 Android **必须** 经 china_push、iOS **必须** 经原生 APNs 取 token，并经全局 App 推送 API、**仅登录门闸** 注册。

#### Scenario: Login sufficient without WeChat bind gate
- **WHEN** 用户已登录但未满足旧「UCG 绑微信」检查
- **THEN** 客户端 MUST NOT 仅因未绑微信而拒绝推送注册

#### Scenario: iOS still apns
- **WHEN** 在 iOS 上成功取得设备 token 并注册
- **THEN** `channel` MUST 为 `apns`
---
---
---
---
---
---
---
---
---

<!-- migrated-from: unified-live-activity -->

### Requirement: iOS client SHALL use a single BabyLiveActivityAttributes for Live Activity

On iOS, the client MUST provide exactly one ActivityKit Live Activity configuration whose attributes type name is `BabyLiveActivityAttributes` (overridable only to match twin env `PUSH_LA_ATTR_TYPE`). The client MUST NOT register separate ActivityConfigurations for `PredictImminentAttributes` and `PredictTimingAttributes` on the product Live Activity path. Decoding of Attributes and ContentState MUST tolerate missing keys with empty/zero defaults. Attributes MUST NOT require logo/color fields from the push. 客户端 MUST 仅注册统一 `BabyLiveActivityAttributes`；MUST NOT 再注册双轨 Imminent/Timing ActivityConfiguration；解码 MUST 容忍缺键；推送 MUST NOT 被要求带 logo/color。

#### Scenario: Unified attributes type

- **WHEN** 系统以 Push-to-Start / liveactivity start 拉起产品 Live Activity
- **THEN** APNs `attributes-type` 与客户端 Codable 类型 MUST 为 `BabyLiveActivityAttributes`（或与 `PUSH_LA_ATTR_TYPE` 一致的单一名称）

#### Scenario: Dual types removed

- **WHEN** 本变更合入后的 Widget Extension 启动
- **THEN** MUST NOT 再向 WidgetKit 注册 `PredictImminentAttributes` / `PredictTimingAttributes` 的产品 ActivityConfiguration

### Requirement: Live Activity ContentState SHALL decode an ordered items list

ContentState MUST decode an `items` array and a `phase` string. Each item MUST include a `kind` discriminant of `imminent` or `timing` and the display fields supplied by the twin (at least `eventId` plus `nextAt`/`title`/`expect*` for imminent, or `historyId`/`eventName`/`startTime`/`expectEndAt` for timing). The client MUST render list rows in the array order provided by the push (twin sorts predict `nextAt` ascending then timing `startTime` descending). The client MUST NOT require logo/color in ContentState. ContentState MUST 解码 `items` 与 `phase`；按推送顺序渲染；禁止要求视觉 URL 字段。

#### Scenario: Mixed list

- **WHEN** ContentState `items` 含一条 `kind=imminent` 与一条 `kind=timing`
- **THEN** 锁屏 MUST 按数组顺序各渲染一行对应样式

#### Scenario: Missing optional fields

- **WHEN** 某 imminent 项缺 `expectKind` 或某 timing 项缺 `expectEndAt`
- **THEN** 客户端 MUST 仍能解码该行并按既有空态省略 expect 右槽或副行

### Requirement: Lock screen SHALL show a centered theme-colored brand row and dynamic item rows

The lock-screen Live Activity MUST vertically stack one row per ContentState item, using the existing Imminent row chrome for `kind=imminent` and the existing Timing row chrome for `kind=timing` (logo from local `eventId` visuals, titles, expect trailing / expectEndAt subtitle / elapsed timer semantics unchanged). The client MUST NOT render a top brand / App-name row such as「胖宝」(centered or otherwise) inside the Live Activity content, so that vertical space is reserved for item rows. The client MUST NOT invent a fixed three-row template independent of `items`. The client MUST NOT restore nextAt-based countdown copy on Imminent rows. 锁屏 MUST 仅按 `items` 动态堆叠既有 Imminent/Timing 行；MUST NOT 再画内容区「胖宝」或等价 App 名顶栏；MUST NOT 固定三行模板；Imminent 行 MUST NOT 恢复 nextAt 倒计时文案。

#### Scenario: No app brand row on lock screen

- **WHEN** 锁屏展示统一 Live Activity
- **THEN** 内容区 MUST NOT 出现居中或顶栏「胖宝」App 名文案

#### Scenario: Dynamic rows preserve kind styles

- **WHEN** `items` 含 imminent（有 duration expect）与 timing（有 expectEndAt）
- **THEN** imminent 行 MUST 仍为 logo+title+短版预计右槽；timing 行 MUST 仍为 logo+事件名+「预计 HH:mm 结束」副行+右侧已计时

#### Scenario: Empty expect on imminent row

- **WHEN** imminent 项无可用 expect 字段
- **THEN** 该行右槽 MUST 为空，MUST NOT 用 nextAt 填充倒计时

### Requirement: Dynamic Island SHALL present only the first list item

When presenting Dynamic Island compact/expanded/minimal for the unified Live Activity, the client MUST select a single island item as follows: the first ContentState item whose `kind` is `timing` (array order as delivered by the twin; client MUST NOT re-sort), or if no timing item exists, `items.first`. The client MUST NOT bind Island chrome to a different rule (for example always `items.first` when a timing item exists). If the selected item is `imminent`, Island chrome MUST follow Imminent Island rules (no time trailing slot; title/name from local event catalog when that capability applies). If the selected item is `timing`, Island chrome MUST follow Timing Island rules (elapsed timer in trailing slots; local name when that capability applies). Remaining items MUST remain lock-screen-only. Empty `items` MUST NOT be relied on for a lasting Island (server end clears). Lock-screen stacking MUST continue to use full `items` order unchanged. 灵动岛 MUST 优先绑定数组中第一条 `timing`，否则 `items.first`；MUST NOT 为 Island 重排；锁屏 MUST 仍按完整 `items` 顺序堆叠。

#### Scenario: Prefer first timing over earlier imminent

- **WHEN** `items` 为 `[imminent, …, timing, …]` 且 Island 为 compact
- **THEN** Island MUST 由该第一条 `timing` 驱动（含已计时右槽），MUST NOT 由更靠前的 imminent 驱动

#### Scenario: Fallback to items.first when no timing

- **WHEN** `items` 仅含 `kind=imminent` 且非空
- **THEN** Island MUST 由 `items.first` 驱动（Imminent 样式）

#### Scenario: Lock screen order unchanged

- **WHEN** 同时存在 imminent 与 timing
- **THEN** 锁屏 MUST 仍按推送数组顺序全量堆叠，MUST NOT 因 Island 选条而重排

### Requirement: Client SHALL register Live Activity tokens without attributesKind or activityId slots

The iOS client MUST register Push-to-Start and activity update tokens via `POST /app/api/push/live-activity/register` with body fields `wxId` (non-zero), `deviceKey`, `tokenKind` (`push_to_start` or `activity`), and `token`. The client MUST NOT require or send `attributesKind` or `activityId` for slotting. Successful registration MUST NOT require Bearer/JWT. The client MUST observe Push-to-Start / activity tokens for the single `BabyLiveActivityAttributes` type only. Failure MUST NOT crash the app. 客户端 MUST 按统一单轨 register；MUST NOT 再传 attributesKind/activityId 分槽；MUST 仅观察统一 Attributes 类型。

#### Scenario: Register push_to_start

- **WHEN** 已登录用户收到统一 Attributes 的 Push-to-Start token 且本地有非零 wxId
- **THEN** 客户端 MUST `POST .../live-activity/register` 且 body 含该 wxId、`tokenKind=push_to_start`、`token`，且 MUST NOT 依赖 `attributesKind`

#### Scenario: Register activity token

- **WHEN** 系统已拉起统一 Live Activity 且拿到 activity update token
- **THEN** 客户端 MUST 以 `tokenKind=activity` 上报且 MUST NOT 要求非空 `activityId` 分槽字段

### Requirement: Live Activity deep link SHALL open the prediction surface without client-side dismiss

Tapping the unified Live Activity MUST open the app to the prediction surface family. The client MUST NOT end the Live Activity solely because of the tap; dismissal MUST rely on server-driven end. 点击 MUST 进预测页族；MUST NOT 仅因点击 end。

#### Scenario: Tap opens app

- **WHEN** 用户点击统一 Live Activity
- **THEN** App MUST 打开并进入预测相关表面，且 MUST NOT 仅因该点击结束活动

### Requirement: laEventVisuals SHALL include optional local event name by eventId

The client MUST sync into App Group key `laEventVisuals` a JSON map keyed by `eventId` string, where each entry MAY include `name` (trimmed local catalog display name) in addition to existing `color` / `logoFile`. The Widget Extension MUST read `name` with the same lookup as color/logo. Missing `name` MUST decode as empty without failing the map. Twin push MUST NOT be required to supply Island display names. 客户端 MUST 在 `laEventVisuals` 写入可选本地 `name`；Extension MUST 可按 eventId 读取；缺 `name` MUST 为空且不导致失败；MUST NOT 要求 Go 为 Island 下发名字。

#### Scenario: Name written on catalog sync

- **WHEN** 本机事件目录含 `eventId=42` 且显示名为「母乳亲喂」并执行 visuals 同步
- **THEN** `laEventVisuals["42"]` MUST 含 `name` 为「母乳亲喂」（及既有 color/logo 语义）

#### Scenario: Legacy JSON without name

- **WHEN** App Group 中某 eventId 条目仅有 `color`/`logoFile`、无 `name`
- **THEN** Extension 读取 MUST 得到空名且 MUST NOT 因缺键崩溃

### Requirement: Dynamic Island compact SHALL hug intrinsic width (snug)

When the system presents the unified Live Activity in Dynamic Island **compact**, compactLeading and compactTrailing containers MUST report intrinsic content width (hug) and MUST NOT expand to fill a large system-proposed max width that leaves a large empty gap between content and the TrueDepth cutout. Short local names MUST yield a short leading region. This requirement MUST NOT remove Timing’s short `"00:00:00"` trailing placeholder used to bound timer measurement, and MUST NOT change lock-screen full-width layout. compact leading/trailing MUST 固有宽贴合；短名时 MUST NOT 虚高岛宽或在切口旁留大片空白；MUST NOT 取消 Timing 短计时占位；MUST NOT 改锁屏满宽布局。

#### Scenario: Short local name does not leave a large mid gap

- **WHEN** Island compact 展示首条且本地名为两字短名（有或无 trailing 计时）
- **THEN** leading 区域宽度 MUST 贴近 logo+短名固有宽，MUST NOT 在短名与硬件切口之间留下大片空白

#### Scenario: Missing local name stays logo-only width

- **WHEN** Island compact 展示首条且本地 `name` 为空
- **THEN** compactLeading MUST 仅展示 logo（或既有兜底图），MUST NOT 用推送长 title/eventName 撑宽
---
---
---
---
---
