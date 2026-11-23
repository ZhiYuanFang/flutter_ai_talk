# Spec Delta

## MODIFIED Requirements

### Requirement: 真实登录态下的鉴权失败 MUST 仍提示重新登录

When the user is actively logged in and an authorized request or WS connect fails after silent refresh with a hard invalid refresh outcome, the client SHALL show「登录已过期，请重新登录」（或等价文案）, sign out, and navigate to `/login`. 用户处于有效登录态且运行中鉴权请求在静默 refresh 仍明确失败时，App MUST 登出、Toast 提示重新登录，并 MUST 导航至 `/login`；不得仅清会话后留在游客可访问的壳路由。

#### Scenario: 已登录发送评论时 token 过期

- **WHEN** 已登录用户发表评论且 access 已失效且 refresh 明确失败
- **THEN** App MUST 展示「登录已过期，请重新登录」Toast
- **AND** App MUST 清除本地 session
- **AND** App MUST 导航至 `/login`

#### Scenario: 已登录喂养主动操作时 WS token 准备失败

- **WHEN** 已登录用户已在主页完成历史初始加载且 WS 建连前 refresh 明确失败
- **THEN** App MUST 展示会话过期或刷新失败 Toast（与现网一致）
- **AND** App MUST 清除本地 session（若尚未清除）
- **AND** App MUST 导航至 `/login`
- **AND** App MUST NOT 将此类失败与游客后台路径同等静默

#### Scenario: 运行中硬登出不得留在游客主页

- **WHEN** 用户曾处于登录态且位于 `/home`（或其它游客可访问壳路由）
- **AND** 运行中发生 refresh 明确无效导致硬登出
- **THEN** App MUST `go('/login')`（或等价导航）
- **AND** App MUST NOT 仅以游客态继续停留在原壳路由作为最终态

## ADDED Requirements

### Requirement: 冷启动无效会话清理 MUST NOT 因本变更强制进登录页

Cold-start silent cleanup of invalid residual tokens SHALL remain navigate-to-`/home` without expired-login toast or forced `/login`. 冷启动路径在 Splash 阶段因 refresh 失败或 refresh 缺失而静默清会话时，MUST 仍导航至 `/home`，MUST NOT 因本变更改为强制 `/login`，MUST NOT 弹出「登录已过期，请重新登录」。

#### Scenario: 冷启动残留过期 token

- **WHEN** 冷启动 Splash 恢复本地过期 access 且 refresh 失败或 refresh token 为空
- **THEN** App SHALL 静默 `signOut` 并导航至 `/home`
- **AND** App MUST NOT 导航至 `/login` 作为该路径的默认结果
- **AND** App MUST NOT 展示「登录已过期，请重新登录」Toast

### Requirement: 瞬时 refresh 失败 MUST NOT 强制进登录页

When silent refresh fails with a transient (retryable) outcome rather than an explicitly invalid refresh token, the client MUST NOT hard sign-out solely for that reason and MUST NOT navigate to `/login`. 静默 refresh 仅因网络/5xx 等瞬时失败时，App MUST NOT 因此硬登出并强制进登录页。

#### Scenario: 网络抖动导致 refresh 瞬时失败

- **WHEN** 已登录用户触发 refresh 且结果为瞬时失败（非 refresh 明确无效）
- **THEN** App MUST NOT 仅因此导航至 `/login`
- **AND** App MUST NOT 将瞬时失败与硬登出路径同等处理
