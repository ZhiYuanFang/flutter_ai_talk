# Proposal

## Why

运行中 access token 过期且 refresh 明确失败时，客户端已清会话并 Toast「登录已过期，请重新登录」，但因游客可访问 `/home` 等壳路由，用户会留在原页变成游客态，与手动退出登录（显式 `go('/login')`）不一致，也容易让用户误以为仍可操作需登录的功能。

## What Changes

- 当用户**曾处于登录态**且在**运行中**因 refresh 明确无效而硬登出时，App **必须**导航至 `/login`（可保留现有过期 Toast）。
- **不改变**冷启动 Splash 路径：残留无效 token 仍静默清会话并进 `/home`，不弹过期 Toast、不强制进登录页。
- **不改变**纯网络瞬时失败（`transientFailure`）：不登出、不跳转。
- **不改变**游客可访问 `/home` / `/trends` / `/settings` 的既有门禁；仅「运行中会话过期硬登出」这条路径强制进登录页。

## Capabilities

### New Capabilities

（无）

### Modified Capabilities

- `identity-auth`: 将「真实登录态鉴权失败须 Toast + 清会话」扩展为运行中硬登出后 **MUST** 导航至 `/login`；明确排除冷启动静默清理。
- `network-transport`: 将 WS 侧 hard refresh 失败的登录 UX 从 MAY 对齐为与 HTTP 401 一致的强制进登录页（或统一由会话层触发导航）。

## Impact

- `authorizedApiClientProvider`（HTTP 401 → refresh 失败）及 WS hard-fail 路径（`ws_auth_error_handler` / `prepareDeviceWsConnectContext` 调用方）需在硬登出后触发 `/login` 导航。
- 可能在 `app.dart` 的 `isLoggedIn` 监听或会话层增加「运行中过期需跳登录」的单点协调，避免与手动退出 / 冷启动冲突或重复 `go`。
- 不改后端 API、不改 refresh 协议本身。
