# Design

## Context

见 `proposal.md` Why。当前硬登出分布在：

- HTTP：`authorizedApiClientProvider.onUnauthorizedFailed` → `signOut` + Toast
- Session：`ensureFreshSession` 在 `shouldHardSignOutAfterRefreshFailure` 时 `signOut`（冷启动与 WS prepare 共用）
- WS：`handleWsAuthOrQuotaError` → `requestLoginDialog`；`prepareDeviceWsConnectContext` 可 Toast

Router 将 `/home` 等标为游客可进，故仅 `signOut` 不会触发 redirect 到 `/login`。手动退出（账号管理）显式 `go('/login')`，与运行中过期路径不一致。

## Goals / Non-Goals

**Goals:**

- 运行中「曾登录 + refresh 明确无效」硬登出后，统一导航到 `/login`
- 单点或可去重的导航触发，避免 HTTP/WS 并发重复 `go`
- 与现有 Toast / 清 deviceNo / signInChannel 行为兼容

**Non-Goals:**

- 不改冷启动 Splash：`ensureFreshSession` 失败仍静默清会话 → `/home`
- 不改游客壳路由门禁本身
- 不改 refresh 协议、重试次数或 `transient` vs `invalid` 判定
- 不强制运行中过期走完整 `wipeAccountLocalState`（与手动退出擦除范围可保持现状差异，除非实现时发现必须对齐）

## Decisions

### 1. 用「过期导航意图」标志，而不是裸听 `isLoggedIn`

**选择**：在会话或薄协调层设置一次性意图（例如 `pendingForceLoginAfterExpiry` / 等价 bus），由 `app.dart`（或 router 旁路）在硬登出后 `go('/login')` 并清除意图。

**理由**：`isLoggedIn` true→false 也会发生在冷启动静默清会话与手动退出；裸监听无法区分。手动退出已自行 `go('/login')`；冷启动必须进 `/home`。

**备选**：

- 仅在各失败回调里直接 `go('/login')` — 简单但易漏路径、易重复导航
- 改 router：游客禁止 `/home` — **拒绝**，破坏 guest-home 规格

### 2. 谁置位意图

**选择**：所有「运行中硬登出」出口在调用 `signOut`（或紧随其后）时置位；冷启动 bootstrap **不得**置位。

最小集合：

| 出口 | 置位？ |
|------|--------|
| `authorizedApiClientProvider.onUnauthorizedFailed` | 是 |
| WS hard-fail（`requestLoginDialog` / prepare hard toast 路径）在确认 `shouldHardSignOut` 并清会话后 | 是 |
| Splash / `cold_start_bootstrap` 内 `ensureFreshSession` | 否 |
| 账号管理手动退出 / 改密成功 | 否（已有显式 `go('/login')`） |

若 `ensureFreshSession` 自身在硬失败时 `signOut`，调用方须区分：冷启动不置位；运行中 WS prepare / 其它运行时调用方在 hard-fail 分支置位。

### 3. UX 顺序

**选择**：先完成清会话与（可选）Toast，再 `go('/login')`；Toast 可与导航同帧或紧随，文案保持「登录已过期，请重新登录」。

WS 现有 `requestAiQuotaDialog(kAiCodeNotLoggedIn)` 可改为与 HTTP 同一过期导航路径，避免弹框与强制跳登录叠床架屋；若保留弹框，也不得阻止 `/login` 导航。优先：**Toast + 强制 `/login`**，弱化单独「去登录」弹框。

### 4. 与 router refreshListenable 的关系

`SessionController` 已是 `GoRouter.refreshListenable`；登出后 redirect **不会**把用户从 `/home` 赶到 `/login`。本变更依赖显式 `go('/login')`，不修改 `guestAllowed` 列表。

## Risks / Trade-offs

- **[Risk] 冷启动误置位** → Mitigation：bootstrap 路径禁止置位；用「仅运行中出口置位」而非全局 `signOut` 钩子。
- **[Risk] 并发 HTTP + WS 双次导航** → Mitigation：意图标志消费一次即清；`go` 幂等到同一 location。
- **[Risk] 用户正在登录页时又触发** → Mitigation：已在 `/login` 则跳过或 no-op。
- **[Trade-off] 打断游客式浏览** → 产品已确认：运行中过期必须进登录页。

## Migration Plan

- 纯客户端行为；无数据迁移。
- 回滚：去掉意图置位与消费即可恢复「清会话留主页」。
