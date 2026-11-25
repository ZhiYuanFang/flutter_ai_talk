# network-transport

## Purpose

鉴权业务 HTTP 与 WebSocket 韧性传输、副作用 HTTP 治理，以及会话令牌与 WS 协调。

## Requirements

<!-- migrated-from: api-gateway-json-keys -->

### Requirement: 网关 JSON 键名采用 lowerCamelCase

The client SHALL serialize outbound gateway JSON object keys in **lowerCamelCase** (e.g. `deviceNo`, `accessToken`, `downloadUrl`) and SHALL NOT introduce new **snake_case** keys for HTTP request bodies, WebSocket auth envelopes, or query parameters that are part of the documented API contract. 客户端向网关发送的 JSON 对象键名、以及作为契约一部分的 query 参数名，必须使用 **lowerCamelCase**；不得以新代码路径再引入 `device_no`、`access_token` 等 snake 作为正式字段名。

#### Scenario: 胖宝号登录请求体

- **WHEN** 客户端调用 `POST /device/app/api/device_login` 提交设备号
- **THEN** 请求 JSON 中标识设备号的键名必须为 **`deviceNo`**，不得再使用 **`device_no`** 作为唯一键名

#### Scenario: WebSocket 鉴权首帧

- **WHEN** 客户端向历史 WebSocket 发送首帧鉴权 JSON
- **THEN** 承载访问令牌的键名必须为 **`accessToken`**（与 camelCase 约定一致），不得仅发送 **`access_token`**

### Requirement: 入站解析以 camelCase 为准

The client SHALL read successful API `data` fields using camelCase keys first; snake_case aliases MAY be supported only during an explicit compatibility window documented in tasks or design. 解析网关返回的 `data` 对象时，必须**优先**读取 camelCase 键；仅在经产品/后端确认的兼容期内，可保留对 snake_case 的第二候选读取，且应集中在可移除的辅助实现中。

#### Scenario: 版本检查响应

- **WHEN** 客户端解析 `version/check` 返回的 `data` 中下载地址
- **THEN** 必须读取 **`downloadUrl`**；若兼容期内存在旧网关仅返回 `download_url`，允许经统一辅助函数回退读取

### Requirement: 用户可见字段说明与代码注释一致

The client SHALL align user-facing copy and developer comments that mention wire-format field names with the camelCase contract (e.g. label text uses `deviceNo`, not `device_no`). 界面标签、README 中若展示「接口字段名」，必须与 camelCase 契约一致，不得误导为 snake_case。

#### Scenario: 登录页胖宝号说明

- **WHEN** 登录页展示输入项说明文案
- **THEN** 不得将 `device_no` 作为推荐或唯一字段名展示；应使用 **`deviceNo`**（或中文「胖宝号」而不写错误键名）

### Requirement: 历史 WebSocket JSON 心跳帧键名

The client and gateway SHALL use JSON object frames with lowerCamelCase keys and `type` values **`ping`** / **`pong`** for history WebSocket heartbeat; no snake_case `type` aliases for heartbeat. 历史 WebSocket 心跳**必须**使用 JSON 对象帧，键名为 lowerCamelCase；心跳 **`type`** 取值**必须**为 **`ping`**（客户端发送）与 **`pong`**（服务端响应）；**不得**为心跳引入 snake_case 字段或纯文本帧。

#### Scenario: 客户端发送 ping

- **WHEN** 客户端在历史 WebSocket 上发送心跳
- **THEN** 帧内容**必须**为 JSON 对象且包含 **`"type":"ping"`**
- **AND** **不得**发送裸字符串 `ping` 或非 JSON  payload

#### Scenario: 服务端响应 pong

- **WHEN** 网关（go_ai_talk `gateway_app_history_ws.go` read loop）收到合法 JSON 且 `type` 为 `ping`（大小写按实现 trim/lower 约定）
- **THEN** 网关**必须**回复 JSON **`{"type":"pong"}`**
- **AND** 响应键名**必须**为 camelCase **`type`**，**不得**仅回复 `pong` 纯文本

#### Scenario: 客户端解析 pong

- **WHEN** 客户端收到历史 WebSocket 文本帧
- **AND** 解析为 JSON 且 `type` 为 `pong`
- **THEN** 客户端**必须**将该帧视为心跳响应
- **AND** **不得**依赖 snake_case 键（如 `message_type`）作为心跳契约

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

<!-- migrated-from: force-ipv4-network -->

### Requirement: Native builds SHALL optionally force IPv4 for dart:io HTTP and WebSocket connections

When `FORCE_IPV4` is `true` at compile time, Android and iOS native builds MUST install a global `HttpOverrides` that resolves outbound hostnames with `InternetAddressType.IPv4` only and MUST NOT attempt IPv6 for connections created through `dart:io` `HttpClient` or `WebSocket.connect`. 编译期 `FORCE_IPV4=true` 时，Android/iOS 原生构建必须通过全局 `HttpOverrides` 仅使用 IPv4 解析并建立 `HttpClient` 与 `WebSocket.connect` 的 TCP 连接，不得回退 IPv6。

#### Scenario: FORCE_IPV4 开启时安装覆盖

- **WHEN** 应用运行于 Android 或 iOS 且 `AppEnv.forceIpv4` 为 true
- **THEN** `main()` 在首包网络请求之前 MUST 设置 `HttpOverrides.global` 为 IPv4-only 实现

#### Scenario: 默认构建保持双栈

- **WHEN** 未传入 `FORCE_IPV4` 或其为 false
- **THEN** App MUST NOT 安装 `ForceIpv4HttpOverrides`，且网络行为与变更前一致

#### Scenario: Web 平台不安装

- **WHEN** 应用运行于 Web（`kIsWeb`）
- **THEN** App MUST NOT 引用 `dart:io` 或安装 `HttpOverrides`

### Requirement: IPv4-only override MUST cover gateway HTTP and WebSocket without repository API changes

The IPv4-only `HttpOverrides` MUST affect existing `package:http` calls (including `ApiClient`, `session_controller`, `IosNetworkPermissionProbe`, and `ucg_repository` OSS PUT) and `WebSocketChannel.connect` used for history, UCG chat, and voice ASR, without changing public method signatures on those repositories. IPv4-only 覆盖必须作用于现有 `package:http` 与三条 WebSocket 建连路径，且不得修改 Repository 对外方法签名。

#### Scenario: ApiClient 请求走 IPv4

- **WHEN** `FORCE_IPV4=true` 且 `ApiClient` 请求 `AppEnv.apiBaseUrl` 下路径
- **THEN** 底层 TCP 连接 MUST 仅使用目标主机 A 记录解析出的 IPv4 地址

#### Scenario: 历史 WebSocket 走 IPv4

- **WHEN** `FORCE_IPV4=true` 且 `RemoteFeedRepository` 连接 `wsHistoryUrlEffective`
- **THEN** WebSocket 升级请求的 TCP 连接 MUST 仅使用 IPv4

#### Scenario: UCG 与语音 WebSocket 走 IPv4

- **WHEN** `FORCE_IPV4=true` 且 `UcgRepository` 或 `VoiceAsrWsClient` 建立 WebSocket
- **THEN** 连接 MUST 仅使用 IPv4，与历史 WS 策略一致

### Requirement: AppEnv SHALL expose forceIpv4 compile-time flag

`AppEnv` MUST define `forceIpv4` as `bool.fromEnvironment('FORCE_IPV4', defaultValue: false)` for use at startup and in build documentation. `AppEnv` 必须提供 `forceIpv4` 编译期常量，默认 false。

#### Scenario: dart-define 注入

- **WHEN** 构建命令包含 `--dart-define=FORCE_IPV4=true`
- **THEN** `AppEnv.forceIpv4` MUST 为 true

#### Scenario: 未注入时默认 false

- **WHEN** 构建命令未包含 `FORCE_IPV4`
- **THEN** `AppEnv.forceIpv4` MUST 为 false

### Requirement: Flutter engine and third-party native network stacks are out of scope

`FORCE_IPV4` MUST NOT be documented or implemented as affecting `NetworkImage` / `UcgNetworkImage`, `video_player` network URLs, or `fluwx` SDK traffic. `FORCE_IPV4` 不得声称或实现为覆盖 Flutter 引擎图片加载、视频播放或微信 SDK 的网络栈。

#### Scenario: CDN 图片不受 HttpOverrides 影响

- **WHEN** `FORCE_IPV4=true` 且界面加载 `resorce.cuplay.top` 等 CDN `UcgNetworkImage`
- **THEN** 图片请求 MAY 仍使用平台默认双栈解析（非本能力保证范围）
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

<!-- migrated-from: gateway-absolute-url -->

### Requirement: 网关相对路径解析为绝对 URL

The client SHALL resolve gateway resource paths that lack a scheme by prefixing the same base URL used for HTTP API calls (`AppEnv.apiBaseUrl`). 当服务端返回的资源路径**不含** `http://` 或 `https://`  scheme（例如以 `/` 开头的 `/ai_talk_images/...`、`/device/app/apk/...`）时，客户端必须使用与 HTTP API **相同**的基址 `AppEnv.apiBaseUrl`（去掉末尾 `/`）与路径（去掉开头 `/`）拼接为绝对 URL；若输入已是绝对 URL，必须原样返回（trim 后）。

#### Scenario: 相对路径 logo

- **WHEN** `event/options` 列表项 `logo` 为 `"/ai_talk_images/event_1.png"`
- **THEN** 用于下载与展示的最终 URL 必须为 `{apiBaseUrl}/ai_talk_images/event_1.png`（与当前 `API_BASE_URL` 一致）

#### Scenario: 相对路径 APK 下载地址

- **WHEN** 版本检查 `data.downloadUrl` 为 `"/device/app/apk/foo.apk"`
- **THEN** `VersionInfo` 中供 Android 下载的 URL 必须为 `{apiBaseUrl}/device/app/apk/foo.apk`，且不得因缺少 scheme 被判定为「下载地址无效」

#### Scenario: 已是绝对 URL

- **WHEN** 字段值为 `https://cdn.example.com/app.apk`
- **THEN** 客户端不得修改该字符串（除 trim）

#### Scenario: 空值

- **WHEN** 字段为空、null 或仅空白
- **THEN** 解析结果必须为 null 或空，且不得发起下载

### Requirement: 统一解析入口

The system MUST implement a single shared resolver function for gateway-relative asset URLs and MUST use it for event logo resolution and version APK download URL resolution. 系统必须提供**单一**共享解析函数（如 `resolveGatewayAbsoluteUrl`），事件 logo 与版本 `downloadUrl` **必须**经该函数处理，不得在多处复制拼接逻辑。

#### Scenario: 事件目录与版本检查

- **WHEN** 实现或修改事件目录缓存或版本检查仓库
- **THEN** 必须调用共享解析函数，不得单独维护第二套 base+path 规则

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

<!-- migrated-from: http-api-envelope -->

### Requirement: HTTP 响应 JSON 外壳

The client and server SHALL use a unified JSON envelope for REST responses: top-level keys `code` (int), `message` (string), and `data` (object or null). 所有约定中的「请求体 / 响应体字段」均指 **`data` 内** 的 JSON（除非显式写明顶层字段）。服务端 **HTTP 状态码必须为 200**（网络栈仍可能产生非 200，客户端按异常处理）。

#### Scenario: 业务成功

- **WHEN** 服务端返回 `code` 为 `0` 且 `data` 非空（或成功分支允许的空对象）
- **THEN** 客户端必须按各接口契约解析 `data` 并继续业务流程

#### Scenario: 业务失败

- **WHEN** 服务端返回 `code` 非 `0`
- **THEN** 客户端必须使用 **`message`** 作为用户可见文案通过 **Toast** 提示，且不得将失败误判为成功

### Requirement: 失败时 data 可为 null

The server MAY set `data` to null when `code` is non-zero; the client MUST tolerate null `data` and MUST NOT assume `data` is always an object. 当 `data` 为 `null` 时，用户可见失败原因仍 **仅依赖 `message`**，并以 Toast 展示。

#### Scenario: data 为 null 的 Toast

- **WHEN** 响应为 `{"code":1,"message":"设备未绑定","data":null}`
- **THEN** 客户端必须弹出 Toast 显示「设备未绑定」且不得访问 `data` 的子字段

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

<!-- migrated-from: resilient-websocket-client -->

### Requirement: Client SHALL provide a shared resilient WebSocket transport

The Flutter app MUST implement a reusable `ResilientWebSocketClient` (or equivalent) that owns WebSocket connect/teardown, auth handshake, JSON ping/pong heartbeat, exponential backoff reconnect, 3-strike gave-up phase, token preparation hook, and app lifecycle resume reconnect. Domain repositories for **feeding history**, **UCG chat**, and **Pangbao clinic** MUST delegate transport to this client and only handle application-level frames. Voice ASR WebSocket (`/voice/asr/ws`, no auth) is the documented exception and MAY use a separate lightweight client.

客户端 MUST 提供共享韧性 WS 传输层；**喂养历史、UCG 聊天、胖宝诊疗** 三通道 MUST 委托该客户端；仅处理应用层帧。语音 ASR WS（无鉴权）为文档化例外。

#### Scenario: 胖宝 clinic 使用共享传输

- **WHEN** 用户进入胖宝诊疗且 WS desired 为 true
- **THEN** `ClinicWsClient` MUST 通过 `ResilientWebSocketClient` 建连
- **AND** MUST NOT 使用独立 `WebSocketChannel.connect` 循环作为传输层

#### Scenario: 通道注入不同鉴权帧

- **WHEN** 喂养历史配置 `{type, accessToken, deviceNo}`，UCG 配置 `{type:auth, token}`，clinic 配置 `{type, accessToken, deviceNo}`
- **THEN** 共享客户端 SHALL 在握手就绪后发送各通道 `buildAuthFrame` 结果
- **AND** SHALL 使用相同 ping/pong 与退避语义

#### Scenario: 业务帧回调

- **WHEN** 共享客户端收到非 `auth_ok`/`pong`/`error` 的 JSON 帧
- **THEN** 客户端 SHALL 转发至通道 `onApplicationFrame`
- **AND** SHALL NOT 在传输层解析 history/chat/clinic 业务语义

### Requirement: Shared client SHALL implement JSON ping/pong heartbeat

The shared client MUST send periodic `{"type":"ping"}` after ready and MUST treat only `{"type":"pong"}` as valid heartbeat response. After 2 consecutive missed pongs within timeout, the client MUST tear down the socket and schedule reconnect unless in gave-up phase.

（保持原有 ping/pong 语义；胖宝迁入后 MUST 同样适用。）

#### Scenario: 胖宝通道就绪后 heartbeat

- **WHEN** 胖宝 clinic WS 完成 auth 并就绪
- **THEN** 共享客户端 SHALL 启动与 history/UCG 相同的 ping/pong 周期与 miss 重连规则

### Requirement: Shared client SHALL use exponential backoff and 3-strike gave-up

On disconnect, the shared client MUST reconnect with exponential backoff and 3-strike gave-up unless reset or user retry. Pangbao clinic MUST NOT use a fixed-interval-only reconnect as the primary transport strategy after migration.

胖宝迁入后 MUST 使用指数退避与 gave-up，不得再以固定 3s 重连作为唯一传输策略。

#### Scenario: 胖宝连续握手失败 gave-up

- **WHEN** 胖宝 clinic 通道连续 3 次完整握手失败
- **THEN** phase SHALL 变为 gave-up 并停止自动重连，直至 reset 或用户重试

### Requirement: Shared client SHALL refresh session token before connect

Before each connect attempt, the shared client MUST invoke the channel's `prepareToken()` hook. For device-bound authenticated channels (history, clinic), the hook MUST use a shared `prepareDeviceWsConnectContext` that calls `ensureFreshSession` and deviceNo alignment. For UCG chat, the hook MUST call session refresh equivalent to `ensureFreshSession`. When refresh is in flight (`isRefreshInFlight`), prepareToken MUST abort without user-visible login prompts.

每次建连前 MUST 调用 `prepareToken()`；history/clinic MUST 共用 device 建连 helper；`isRefreshInFlight` 时 MUST 静默 abort，不得 toast/弹登录。

#### Scenario: Refresh in-flight 时不打扰用户

- **WHEN** `SessionController.isRefreshInFlight` 为 true 且某通道 attempt 建连
- **THEN** `prepareToken()` SHALL return null 中止本次 attempt
- **AND** MUST NOT 展示「登录已过期」或「去登录」类提示

#### Scenario: Token 过期后静默刷新再连

- **WHEN** access 将过期且 refresh 成功
- **THEN** `prepareToken()` SHALL 使用新 token 发送 auth 帧

### Requirement: Shared client SHALL reconnect on app lifecycle resume

When the app returns to foreground, the shared client MUST attempt reconnect for channels with `connectionDesired == true` if not ready and not gave-up. Pangbao clinic lifecycle MUST align with this behavior (via shared client or equivalent `onAppLifecycleResumed`).

App resume 时 desired 且未就绪、未 gave-up 的通道 MUST 尝试重连，含胖宝 clinic。

#### Scenario: 胖宝后台回前台

- **WHEN** App resumed 且用户已 consent、已登录、clinic desired 为 true 但未就绪
- **THEN** 共享客户端 SHALL 调度重连 attempt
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

<!-- migrated-from: session-token-ws-coordination -->

### Requirement: Session SHALL expose refresh in-flight state

The client MUST expose whether a silent token refresh (`POST /device/app/api/token/refresh` or equivalent) is currently in flight via `SessionController` (e.g. `isRefreshInFlight`). The flag MUST be true for the duration of deduplicated refresh work and false when refresh completes (success or non-in-flight terminal outcome). UI and WebSocket layers MUST be able to read this state without polling HTTP.

客户端 MUST 通过 `SessionController` 暴露静默 refresh 是否进行中（如 `isRefreshInFlight`）；在单飞 refresh 执行期间为 true，结束后为 false；UI 与 WS 协调层 MUST 可读取该状态。

#### Scenario: Refresh starts and ends

- **WHEN** 客户端开始 deduplicated silent refresh
- **THEN** `isRefreshInFlight` MUST 为 true
- **AND** refresh 完成（成功或结束单飞）后 MUST 变为 false

#### Scenario: Concurrent refresh callers share one in-flight flag

- **WHEN** 多个调用方同时触发 refresh 且共享同一 dedupe 单飞
- **THEN** `isRefreshInFlight` MUST 在整个单飞完成前保持 true
- **AND** MUST NOT 在首个 HTTP 返回后立即变 false 而其它 waiter 仍在等待

### Requirement: WebSocket channels SHALL reconnect after access token rotation

When `SessionController.persistTokens` writes a new non-empty access token that differs from the previous non-empty access token while the user remains logged in, the client MUST proactively reconnect applicable WebSocket channels with the new token. Applicable channels: history WebSocket, Pangbao clinic WebSocket (via `ResilientWebSocketClient` after migration), and UCG chat WebSocket when each channel's preconditions are satisfied.

（保持轮换 reconnect 语义；胖宝 MUST 在迁入共享传输后仍满足本需求。）

#### Scenario: Silent refresh rotates access token

- **WHEN** silent refresh 成功并写入新 access token
- **THEN** 历史、胖宝 clinic（已 consent）、UCG chat（wx 已绑定）MUST 各自 reconnect

### Requirement: WebSocket auth failures MUST NOT prompt login during refresh in-flight

When `SessionController.isRefreshInFlight` is true, WebSocket connect preparation and WS error frames indicating auth failure (e.g. business code 40301) MUST NOT show login-expired toasts or login navigation dialogs. The client MUST defer user-visible auth failure UX until refresh completes or MUST attempt silent refresh and reconnect once before prompting login.

`isRefreshInFlight` 为 true 时，WS prepare 与 40301 错误路径 MUST NOT 展示登录过期 toast 或「去登录」弹框；MUST 等待 refresh 完成或先 silent refresh + reconnect。

#### Scenario: Refresh 进行中 history prepare 失败

- **WHEN** 历史 WS `prepareToken` 因 refresh in-flight 或并发 refresh 中止
- **THEN** MUST NOT toast「登录已过期，请重新登录」
- **AND** MAY 在 refresh 完成后由 token 轮换或 resume 触发 reconnect

#### Scenario: WS 40301 during refresh in-flight

- **WHEN** 任鉴权 WS 收到 40301 且 `isRefreshInFlight` 为 true
- **THEN** MUST NOT 调用 `handleAiQuotaBusinessCode` 或等价登录引导
- **AND** MUST NOT 立即 tearDown 作为最终态（可忽略至 refresh 结束）

#### Scenario: WS 40301 after refresh with valid session

- **WHEN** WS 收到 40301、refresh 不在进行中、且 `trySilentRefresh` 成功
- **THEN** 客户端 MUST reconnect 该 WS 通道
- **AND** MUST NOT 展示登录引导，除非 reconnect 后仍鉴权失败且 refresh 无效

#### Scenario: Hard refresh failure still prompts login

- **WHEN** `trySilentRefresh` 失败且 `shouldHardSignOutAfterRefreshFailure` 为 true 且用户曾处于登录态（运行中路径）
- **THEN** 客户端 MUST 展示登录过期/去登录 UX（与 HTTP 401 路径一致）
- **AND** 客户端 MUST 导航至 `/login`

### Requirement: Listener-triggered HTTP MUST use in-flight deduplication

When the Flutter client initiates an HTTP request to any app API host (`pangbao.cuplay.top`, `notify.cuplay.top`, or future gateway bases) from a Riverpod `ref.listen`, native SDK callback, `Stream.listen`, or app lifecycle handler, the client MUST coalesce concurrent invocations of the same logical operation into a single in-flight request (single-flight). Subsequent callers MUST await the same `Future` rather than opening a new connection.

当 listener / 回调 / lifecycle 触发同一逻辑的 HTTP 时，客户端必须 single-flight 合并并发调用，后续调用须 await 同一 Future，不得并行重复建连。

#### Scenario: 并发 session 变化仅一次 register

- **WHEN** `sessionProvider.isLoggedIn` 与 `ucgCurrentUserIdProvider` 在短窗口内各触发一次 push register
- **THEN** 客户端 SHALL 仅发起一次 in-flight `POST /push/register`
- **AND** 两路调用 SHALL await 同一 Future 完成后返回

#### Scenario: unread sync 并发合并（既有范例）

- **WHEN** 多路代码同时调用 `syncUcgUnreadFromServer`
- **THEN** 客户端 SHALL 仅发起一次未读 HTTP 请求
- **AND** 后续调用 SHALL await 完成

### Requirement: Listener-triggered HTTP MUST circuit-break after repeated failures

If a listener-triggered HTTP operation fails repeatedly within the same authenticated session (or until explicit session reset such as logout or transport release), the client MUST stop automatic retries for that operation until a reset condition occurs. Reset conditions MUST include at least: user logout, explicit session deactivate, or material input change (e.g. new push token).

listener 触发的 HTTP 在同一会话内连续失败后，客户端必须熔断自动重试，直至登出、显式 deactivate 或输入实质变更（如新 push token）。

#### Scenario: push register 连续失败后熔断

- **WHEN** `POST /push/register` 连续失败达到熔断阈值且用户仍登录
- **THEN** 客户端 SHALL NOT 再自动发起 register
- **AND** SHALL 记录 Debug 日志含 gaveUp 原因

#### Scenario: 登出重置熔断

- **WHEN** 用户登出
- **THEN** push register 熔断状态 SHALL 清零
- **AND** 成功 token 缓存 SHALL 清除

### Requirement: Self-triggering callbacks MUST be ignored during in-flight side-effect HTTP

When a native or SDK callback (e.g. iOS APNs `onTokenRefresh`) can be emitted as a side effect of the same HTTP operation (e.g. `registerForRemoteNotifications` during push register), the client MUST ignore such callbacks while that operation is in-flight. After completion, the client MAY process at most one deferred refresh if the token materially changed.

可能由同一 HTTP 操作触发的原生/SDK 回调（如 register 过程中的 `onTokenRefresh`），在该操作 in-flight 期间客户端必须忽略；完成后若 token 实质变更，最多处理一次 deferred refresh。

#### Scenario: register 进行中忽略 token refresh

- **WHEN** push register HTTP 正在进行
- **AND** 原生层回调 `onTokenRefresh`
- **THEN** 客户端 SHALL NOT 立即发起第二次 register
- **AND** SHALL 在当前 in-flight 结束后再评估是否需要 register

### Requirement: Successful side-effect HTTP SHOULD skip duplicate identical requests

After a successful listener-triggered HTTP call, the client SHOULD cache the stable request identity (e.g. channel + token + deviceKey for push register) and MUST skip a subsequent identical request until the identity changes or the session resets.

成功 POST 后客户端应缓存请求身份（如 push 的 channel+token+deviceKey），身份未变时 MUST 跳过重复 POST，直至身份变更或会话重置。

#### Scenario: 相同 token 跳过重复 register

- **WHEN** push register 已成功且 channel、token、deviceKey 未变
- **AND** session listen 再次触发 register
- **THEN** 客户端 SHALL NOT 发送 `POST /push/register`
- **AND** SHALL 视为已注册成功

#### Scenario: token 变更后重新 register

- **WHEN** 厂商 SDK 上报新 token 且与缓存不同
- **THEN** 客户端 SHALL 再次 POST register（upsert 语义）
---
---

### Requirement: Widget history prefetch MUST comply with side-effect HTTP governance

Background history fetch for home-screen widget prediction (seven-day range ensure, replacing `ensureWidgetHistoryDepth` page loops over `loadMoreHistory`) MUST use single-flight deduplication shared with other range-history consumers (e.g. smart prediction page), MUST circuit-break after three consecutive range HTTP failures in the same session until logout or explicit retry, and MUST NOT be started from Riverpod provider construction without an idempotent guarded starter. Successful range readiness SHOULD cache `widgetHistoryDepthReady` (or equivalent) to skip redundant full range prefetch until history invalidation or logout.

小组件预测用历史拉取 **必须** 走 7 日 range、与预测页共享 single-flight，遵守失败熔断；**不得** 再与 UI `loadMoreHistory` 共用分页预拉；**不得** 在 provider 构造时无防护启动。

#### Scenario: range 预拉 single-flight

- **WHEN** 两路代码同时 ensure 七日报 range 历史
- **THEN** 客户端 MUST 仅运行一个 in-flight range Future
- **AND** 后续调用 MUST await 同一 Future

#### Scenario: 连续失败熔断

- **WHEN** range 拉取连续 3 次 HTTP 失败
- **THEN** 客户端 MUST 停止自动继续 range 预拉直至登出或用户显式重试
- **AND** MUST 使用已有缓存刷新小组件为非 loading 态

#### Scenario: ready 跳过重复全量预拉

- **WHEN** range ready / `widgetHistoryDepthReady` 已为 true 且未被历史变更失效
- **THEN** 客户端 MUST NOT 再次自动全量 range 预拉
- **AND** MAY 仍允许喂养页用户触顶 loadMore（仅影响喂养列表）

### Requirement: 历史 outbox flush MUST 遵守副作用 HTTP 治理

Background flush triggered by `historyWsReadyStream` MUST use a single in-flight Future shared by all concurrent ready events, MUST NOT loop-retry within the same WS ready session on transport failure, and MUST NOT be started from Riverpod provider `build` without an idempotent lazy starter. 由 WS ready 触发的 outbox flush MUST single-flight 去重；同一 ready 周期内传输失败 MUST 结束本次 flush、不得 tight loop；不得在 provider 构造中无防护地 `unawaited` 启动 flush。

#### Scenario: flush single-flight

- **WHEN** `isHistoryWebSocketReady` 上升沿在 200ms 内触发两次或 flush 进行中再次 ready
- **THEN** 客户端 MUST 仅运行一个 in-flight flush Future
- **AND** 后续触发 MUST await 同一 Future 或 no-op

#### Scenario: 传输失败不 tight loop

- **WHEN** flush 中某条 ADD 因网络失败
- **THEN** 客户端 MUST 停止当前 flush 批次内后续重试该条
- **AND** MUST 保留 outbox 直至下一次 WS ready 上升沿

#### Scenario: provider 构造不得裸发 flush

- **WHEN** `feedRepositoryProvider` 首次创建
- **THEN** MUST NOT 在无 session/device 守卫的情况下自动 POST add/update
- **AND** flusher 启动 MUST 绑定 `watchLatest` 订阅或等价的显式 home 激活路径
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

<!-- migrated-from: ws-transport-governance -->

### Requirement: Business WebSocket transport MUST use shared resilient client

All authenticated application WebSocket channels in `app/lib` MUST delegate connect/teardown, auth handshake, JSON ping/pong, exponential backoff, gave-up, token preparation, and lifecycle resume to `ResilientWebSocketClient` with `WsConnectionConfig`. The client MUST NOT introduce new hand-written `WebSocketChannel.connect` transport loops for business features without an approved OpenSpec change that documents the exception.

`app/lib` 内鉴权类业务 WebSocket MUST 使用 `ResilientWebSocketClient` + `WsConnectionConfig`；未经 OpenSpec change 明确授权，MUST NOT 新增手写 WS 建连/重连/心跳/鉴权循环。

#### Scenario: 新增鉴权 WS 通道

- **WHEN** 开发者新增需要登录/access token 的 WebSocket 功能
- **THEN** MUST 通过 OpenSpec change 设计并复用 `ResilientWebSocketClient`
- **AND** MUST NOT 在 feature 模块内复制另一通道的 WS 循环代码

#### Scenario: 文档化例外

- **WHEN** 某通道因协议原因无法使用共享传输（如 `/voice/asr/ws` 无鉴权）
- **THEN** OpenSpec change MUST 在 proposal/design 中列出例外及理由
- **AND** 仓库 MUST 在 `app/README.md` WS 架构小节记录该例外

### Requirement: Repository SHALL maintain WS transport governance artifacts

The project MUST maintain a Cursor rule (`.cursor/rules/ws-resilient-transport.mdc`) and an `app/README.md` section describing the shared WebSocket architecture, allowed exceptions, and the requirement for OpenSpec approval before custom transport code.

项目 MUST 维护 Cursor rule 与 README WS 小节，说明共享架构、允许例外及 OpenSpec 审批要求。

#### Scenario: Agent 或开发者查阅规范

- **WHEN** 在 `app/lib` 内实现或评审 WebSocket 相关代码
- **THEN** MUST 可在一处文档中找到「仅允许 ResilientWebSocketClient」的明确说明
- **AND** rule 文件 MUST 对 `app/lib/**` 生效或等价全局约束

### Requirement: `/voice/chat/ws` MUST 列为无鉴权传输例外

The App client MUST treat `/voice/chat/ws` as a documented unauthenticated voice WebSocket exception alongside `/voice/asr/ws`: it MUST NOT require a JWT `auth` first frame via `ResilientWebSocketClient`, and MUST identify the session with `deviceNo` (and PCM metadata) in a JSON `start` frame. New authenticated business channels that remain on WebSocket MUST continue to use `ResilientWebSocketClient`. Feeding history realtime MUST use SSE instead of authenticated WebSocket. App 客户端 MUST 将 `/voice/chat/ws` 与 `/voice/asr/ws` 列为无鉴权语音 WS 例外；仍存的鉴权业务 WS MUST 用 `ResilientWebSocketClient`；喂养历史实时 MUST 改 SSE。

#### Scenario: chat WS 不走鉴权韧性客户端模板

- **WHEN** 客户端建立预测横屏硬件对话连接 `/voice/chat/ws`
- **THEN** 连接流程 MUST NOT 发送 JWT `auth` 首帧
- **AND** MUST 在 `start` 中携带 `deviceNo` 与音频参数

#### Scenario: 历史/UCG/clinic 仍走韧性客户端

- **WHEN** 客户端需要喂养历史实时增量
- **THEN** MUST 使用历史 SSE，MUST NOT 再要求历史走鉴权 `ResilientWebSocketClient`
- **AND** UCG 聊天 WS 与 clinic WS MUST NOT 作为本变更后的生产实时通道（已拆除/退休）

### Requirement: Feeding history realtime MUST use SSE not WebSocket

The client MUST subscribe to feeding-history realtime updates via Server-Sent Events (SSE) over HTTPS against the gateway path agreed with `go_ai_talk` (`GET /device/app/sse/history` or equivalent), with `Authorization: Bearer <accessToken>` and `deviceNo` aligned to the authenticated session. The client MUST NOT open WebSocket Upgrade to `/device/app/ws/history` for production history sync. 喂养历史实时增量 MUST 经网关历史 SSE 订阅（Bearer + deviceNo）；生产路径 MUST NOT 再 Upgrade `/device/app/ws/history`。

#### Scenario: 登录用户订阅历史 SSE

- **WHEN** 用户已登录且主壳允许历史实时订阅且 `deviceNo` 就绪
- **THEN** 客户端 MUST 发起历史 SSE 请求（Accept `text/event-stream`）
- **AND** MUST 携带有效 Bearer access token

#### Scenario: 硬切后不再连历史 WS

- **WHEN** 应用构建未启用已废弃的 history WS 覆盖
- **THEN** 客户端 MUST NOT 对 `/device/app/ws/history` 发起 WebSocket 连接

### Requirement: History SSE auth failure MUST follow HTTP session-expiry UX

When history SSE connect or stream ends with HTTP 401 (or equivalent unauthorized) and silent refresh hard-fails, the client MUST apply the same runtime session-expiry force-login behavior as authorized HTTP (sign out, toast as applicable, navigate to `/login`). The client MUST NOT enter an indefinite reconnect loop solely because SSE auth failed. 历史 SSE 鉴权失败且 refresh 硬失败时 MUST 走与鉴权 HTTP 一致的运行中过期登出；MUST NOT 仅因 SSE 鉴权失败而无限重连。

#### Scenario: SSE 401 且 refresh 无效

- **WHEN** 历史 SSE 返回 401 且 `shouldHardSignOutAfterRefreshFailure` 为 true
- **THEN** 客户端 MUST 登出并导航至 `/login`（或等价强制登录路径）
- **AND** MUST NOT 持续空转重试该 SSE

### Requirement: Voice ASR and chat WebSockets remain unauthenticated exceptions

The client MUST continue to use WebSocket for `/voice/asr/ws` and `/voice/chat/ws` as documented unauthenticated PCM uplink/downlink channels. This change MUST NOT convert voice realtime to SSE. 语音 ASR/Chat MUST 继续使用无鉴权 WebSocket；本变更 MUST NOT 将语音改为 SSE。

#### Scenario: 横屏语音仍走 Chat WS

- **WHEN** 用户在横屏语音回合上行 PCM
- **THEN** 客户端 MUST 使用 `/voice/chat/ws`（或既有等价 WS）
- **AND** MUST NOT 要求历史 SSE 承载 PCM

### Requirement: History realtime MUST NOT use ResilientWebSocketClient

Feeding history realtime MUST be implemented via the history SSE client path and MUST NOT be added as a new authenticated `ResilientWebSocketClient` channel. 喂养历史实时 MUST 走历史 SSE，MUST NOT 再作为鉴权 Resilient WS 通道实现。

#### Scenario: 禁止为历史新建鉴权 WS 循环

- **WHEN** 开发者实现喂养历史实时增量
- **THEN** MUST 使用历史 SSE 客户端路径
- **AND** MUST NOT 为历史新增手写或 Resilient 鉴权 WS 传输循环

### Requirement: WS hard refresh failure MUST force login like HTTP 401

After a WebSocket auth failure where silent refresh ends with hard invalid refresh while the user was logged in at runtime, the client MUST sign out and navigate to `/login`, aligned with the authorized HTTP 401 path. 运行中 WS 鉴权失败且 refresh 明确无效时，客户端 MUST 登出并导航至 `/login`，与 HTTP 401 硬失败路径一致。

#### Scenario: History WS 40301 hard refresh failure

- **WHEN** 历史 WS 收到 40301、`trySilentRefresh` 失败且 `shouldHardSignOutAfterRefreshFailure` 为 true
- **THEN** 客户端 MUST 清除本地 session（若尚未清除）
- **AND** 客户端 MUST 导航至 `/login`
