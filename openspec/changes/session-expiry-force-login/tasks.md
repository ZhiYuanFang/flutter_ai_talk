# Tasks

## 1. 过期导航意图

- [x] 1.1 增加一次性「运行中过期需强制登录」意图（SessionController 字段或 Riverpod bus），提供置位 / 消费 API，并确认冷启动与手动 `signOut` 默认不置位
- [x] 1.2 在 `app.dart`（或等价根层）消费该意图：若未在 `/login` 则 `go('/login')` 并清除意图；验证连续两次置位只导航一次

## 2. 运行中硬登出出口接线

- [x] 2.1 在 `authorizedApiClientProvider.onUnauthorizedFailed` 硬登出分支置位意图（保留现有 Toast / 清 deviceNo / signInChannel）；用模拟 401 + invalid refresh 验证最终落在 `/login`
- [x] 2.2 在 WS hard-fail 路径（`requestLoginDialog` / `prepareDeviceWsConnectContext` 硬失败且曾登录）确保清会话并置位意图；优先 Toast + `/login`，避免与配额弹框叠床架屋；验证历史/UCG 鉴权失败后进入 `/login`
- [x] 2.3 确认 Splash / `cold_start_bootstrap` 的 `ensureFreshSession` 失败路径不置位意图；验证冷启动残留无效 token 仍进 `/home` 且无过期 Toast

## 3. 回归核对

- [x] 3.1 核对瞬时 refresh 失败不登出、不跳 `/login`（网络断开或 5xx 场景）
- [x] 3.2 核对手动退出 / 改密成功仍正常进 `/login`，无双重异常导航
- [x] 3.3 `openspec validate session-expiry-force-login --strict` 通过

## Workflow follow-up

- 实现完成后归档本 change（合并 delta 进主规格或 `--skip-specs` 后删除 change 目录）。
