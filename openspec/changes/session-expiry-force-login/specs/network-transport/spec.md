# Spec Delta

## MODIFIED Requirements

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

## ADDED Requirements

### Requirement: WS hard refresh failure MUST force login like HTTP 401

After a WebSocket auth failure where silent refresh ends with hard invalid refresh while the user was logged in at runtime, the client MUST sign out and navigate to `/login`, aligned with the authorized HTTP 401 path. 运行中 WS 鉴权失败且 refresh 明确无效时，客户端 MUST 登出并导航至 `/login`，与 HTTP 401 硬失败路径一致。

#### Scenario: History WS 40301 hard refresh failure

- **WHEN** 历史 WS 收到 40301、`trySilentRefresh` 失败且 `shouldHardSignOutAfterRefreshFailure` 为 true
- **THEN** 客户端 MUST 清除本地 session（若尚未清除）
- **AND** 客户端 MUST 导航至 `/login`
