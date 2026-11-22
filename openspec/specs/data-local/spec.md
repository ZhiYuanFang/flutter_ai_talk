# data-local

## Purpose

本地磁盘缓存、历史 outbox、账号切换擦除，以及会话侧本地状态隔离约定。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: account-local-wipe -->

### Requirement: Switch-account and deregistration SHALL wipe local baby and feeding caches

When the user confirms switch-account or successfully completes account deregistration, the client MUST wipe local state that could leak the previous account’s baby identity or feeding history into the next session. The wipe MUST include at least: session tokens, sign-in channel, cached `deviceNo`, feeding-history disk cache and in-process history memory (including any process-wide history memory cache and the home-history notifier state), local baby profile prefs for the outgoing device, and local baby avatar copy for that baby when identifiable. The client MUST invalidate Riverpod providers that surface baby profile/display so UI does not keep stale async data. The wipe MUST NOT clear the credential history store used for login suggestions. Navigation back to login MUST remain possible after the account sheet is dismissed (host/container-safe). After wipe, in-flight or queued home-history mutations that began before the wipe MUST NOT re-apply the previous account’s records into `homeHistory` state.

用户确认切换账号，或注销成功后，客户端 **必须** 擦除可能把上一账号宝宝身份或喂养历史带入下一会话的本地状态，至少包括：会话 token、登录渠道、缓存 `deviceNo`、喂养历史磁盘与进程内历史内存（含进程级历史 memory cache 与 homeHistory 状态）、该设备对应的宝宝 prefs 画像、可识别时的宝宝头像本地副本；**必须** invalidate 宝宝画像/展示相关 Provider；**不得**清除登录凭据历史 store；Sheet 关闭后仍 **必须** 能安全跳转登录。擦除完成后，**擦除前已启动**的 in-flight / 队列中的历史写回 **不得** 再把上一账号记录写回 `homeHistory`。

#### Scenario: 切换账号后无旧历史内存

- **WHEN** 用户确认切换账号并完成本地擦除
- **THEN** 喂养历史磁盘缓存 MUST 为空（或等价已清除），且进程内历史 memory / homeHistory 展示态 MUST NOT 仍持有上一账号的记录列表

#### Scenario: 擦除后迟到的刷新不得复活列表

- **WHEN** 切换账号擦除开始前已有 `refreshFromRemote`（或等价）在途，且擦除已清空 homeHistory
- **THEN** 该在途刷新完成时 MUST NOT 将上一账号记录写回 homeHistory

#### Scenario: 切换账号后无旧宝宝画像缓存

- **WHEN** 用户确认切换账号并完成本地擦除，且擦除前存在可用的 `deviceNo`
- **THEN** 该 `deviceNo` 对应的本地宝宝 prefs 画像 MUST 被移除；宝宝展示 Provider MUST 不再提供上一账号的有效画像（未绑定空态除外）

#### Scenario: 不得清凭据历史

- **WHEN** 用户执行切换账号本地擦除
- **THEN** 客户端 MUST NOT 清除凭据历史 store（账号建议列表）

#### Scenario: 注销成功共用擦除

- **WHEN** 用户注销账户成功
- **THEN** 客户端 MUST 执行与切换账号同等范围的本地宝宝/喂养擦除（凭据条目移除按既有注销规格另行处理），并导航至登录

### Requirement: Logged-in session without deviceNo SHALL show empty feeding history

When the user is logged in and local `deviceNo` is missing or empty, the home feeding history list MUST be empty. The client MUST NOT keep displaying records from a previous device or account solely because a remote refresh returned early.

已登录且本地无有效 `deviceNo` 时，首页喂养历史列表 **必须** 为空；**不得** 因远端 refresh early-return 而继续展示上一设备/账号的记录。

#### Scenario: 切号后登录未绑定账号

- **WHEN** 用户完成切换账号擦除并登录一个尚未绑定宝宝（无 `deviceNo`）的账号
- **THEN** 首页 MUST 展示未绑定空态（或等价绑定引导）
- **AND** MUST NOT 展示上一账号的喂养时间线
---
---
---
---
---
---
---
---
---

<!-- migrated-from: event-catalog-cache -->

### Requirement: 事件目录 API 字段消费

The client SHALL parse each item of `GET /device/history/api/event/options` `data.list[]` with at least `id`, `name`, `logo`, and `color` (lowerCamelCase). 客户端必须从事件目录接口的 `data.list[]` 解析 **`id`**、**`name`**、**`logo`**（图片 URL 字符串）、**`color`**（品牌色字符串）；缺省或空字符串视为该字段未提供。

#### Scenario: 完整列表项

- **WHEN** 接口返回 `code` 为 0 且列表项包含 `id`、`name`、`logo`、`color`
- **THEN** 客户端必须将四项均纳入内存中的事件定义，且 `id` 字符串化后作为全局查找主键

#### Scenario: 缺省 logo 或 color

- **WHEN** 某列表项的 `logo` 或 `color` 为空、缺失或无法解析
- **THEN** 客户端必须仍保留该事件条目，且不得因缺字段丢弃整项

### Requirement: 主页启动加载本地缓存

The system MUST load the persisted event catalog from local storage into global app state before or during home screen initialization, without waiting for network; Splash MUST await this disk load for logged-in users before navigating to home. 系统必须在主页初始化阶段**优先**从本地存储加载事件目录到全局可读状态（Riverpod 等），**不得**阻塞 UI 直到网络返回；已登录用户 Splash 在 `go(/home)` 前 **MUST** `await` 等价的磁盘加载，使老用户首帧可读到含 `localLogoPath` 的缓存。

#### Scenario: 存在本地缓存

- **WHEN** 用户进入主页且磁盘存在有效 `catalog` JSON
- **THEN** 全局事件目录必须立即反映缓存内容，供历史区与今日汇总读取；且该内容 MUST 在 Splash 结束前已注入内存（非仅依赖进主页后的异步 warm）

#### Scenario: 无本地缓存

- **WHEN** 首次安装或缓存被清空
- **THEN** 全局目录可为空列表，应用不得崩溃；主页壳 MUST 仍可展示，后台 sync 填充目录

### Requirement: 远端对比与缓存更新

The system SHALL request `event/options` after the home shell is shown (when logged in with valid `deviceNo`), compare with local snapshot, and persist updates when tracked fields differ; this remote work MUST NOT block Splash navigation. 当用户已登录且具备有效 `deviceNo` 时，系统**必须在主页展示之后**请求 `event/options`，按 **`id`** 与本地快照对比（至少 **`name`**、**`color`**、**`logo`** URL）；任一事件上述字段变化则必须更新本地 JSON 元数据；该远端流程 **MUST NOT** 阻塞 Splash 到 `/home` 的跳转。

#### Scenario: 目录无变化

- **WHEN** 远端列表与本地快照在 tracked 字段上完全一致
- **THEN** 系统不得重写 JSON 或重复下载未变化的 logo 文件

#### Scenario: 目录有变化

- **WHEN** 某 `id` 的 `name`、`color` 或 `logo` URL 与本地不同，或出现新增/删除事件
- **THEN** 系统必须写入更新后的 catalog JSON，并删除已移除事件对应的本地 logo 文件

#### Scenario: 网络失败

- **WHEN** `event/options` 请求失败或 `code` 非 0
- **THEN** 系统必须保留当前内存与磁盘中的旧目录，且主页仍可展示

### Requirement: Logo 本地文件存储

The system MUST download each event `logo` URL to a local file under application documents asynchronously after home is shown, update catalog metadata incrementally, and MUST NOT block Splash on downloads. 系统必须将每个非空 `logo` URL **异步**下载为本地文件（路径记录在 catalog 元数据中）；UI 必须优先使用本地文件展示；下载 **MUST NOT** 阻塞 Splash；每个 logo 成功落盘后 **MUST** 增量更新内存 catalog state 以便 UI 自动换图。

#### Scenario: 首次下载成功

- **WHEN** 某事件 `logo` URL 非空且下载成功
- **THEN** 元数据必须包含可用的 `localLogoPath`，且文件必须位于约定目录 `logos/` 下；对应 `EventLogo` MUST 在不重启应用的情况下从占位切换为本地图

#### Scenario: logo URL 变更

- **WHEN** 同一 `id` 的 `logo` URL 与本地记录不同
- **THEN** 系统必须重新下载并覆盖或替换对应本地文件

#### Scenario: 下载失败

- **WHEN** logo 下载失败或 URL 为空
- **THEN** 系统不得清除既有本地文件（若存在）；UI 必须使用占位图

### Requirement: 全局目录查找

The system SHALL expose a single global catalog lookup by `eventId` (string or int normalized to string) for all features. 系统必须通过单一全局 Provider/仓库，按 **`eventId`** 提供 `EventDefinition` 查找；历史记录、今日汇总、趋势、详情必须共用该查找，不得维护互不一致的第二份目录。

#### Scenario: 按 eventId 命中

- **WHEN** 历史记录 `rawPayload.eventId` 在目录中存在
- **THEN** 必须返回对应 `logo` 路径与解析后的 `color`

#### Scenario: 未命中目录

- **WHEN** `eventId` 不在目录中
- **THEN** 查找必须返回空定义，UI 层使用占位 logo；色调按 `event-branded-ui` 主色规则处理

### Requirement: 后台 sync 不得重复阻塞

The system SHALL use a single background sync entry with in-flight deduplication for catalog and history remote refresh after cold start. When the user is logged in, catalog and history remote refresh MUST NOT run in unbounded parallel against the same API host; they MUST complete (serially or with bounded concurrency) before the history WebSocket connect handshake begins. 系统 MUST 通过单一后台入口（如 `ColdStartBackgroundSync`）在进主页后触发 catalog/history 远端 sync，且 MUST 用 in-flight guard 避免 Splash 与 `HomeScreen` 重复并发相同 sync。**已登录**时 catalog 与 history 远端 refresh MUST 错峰（串行或限并发），且 MUST 在历史 WebSocket 开始 handshake **之前**完成或释放对 `AppEnv.apiBaseUrl` 同 host 的连接占用。

#### Scenario: 冷启动与 Home 双路径

- **WHEN** Splash 已 `unawaited` 后台 sync 且 `HomeScreen` 初始化再次请求 sync
- **THEN** 系统 MUST 复用进行中的 Future 或跳过重复请求，不得对 `event/options` 或 history 列表发起无必要的并行重复拉取

#### Scenario: 已登录 catalog 与 history 错峰

- **WHEN** 用户已登录且 `ColdStartBackgroundSync` 触发 catalog 与 history 远端 refresh
- **THEN** 系统 MUST NOT 对 `AppEnv.apiBaseUrl` 无上限并行发起 catalog 与 history 两路 HTTP（MUST 串行或限并发 ≤2）
- **AND** 历史 WebSocket MUST NOT 在该 sync 完成前通过 `setConnectionDesired(true)` 开始新的 connect handshake

#### Scenario: 未登录仍仅 bootstrap catalog

- **WHEN** 用户未登录且进入 `/home`
- **THEN** 系统 MUST 仍仅 bootstrap event catalog（或等价游客路径）
- **AND** MUST NOT 因本变更而阻塞 notify banner 或游客 UI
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

<!-- migrated-from: event-last-at-cache -->

### Requirement: Client SHALL persist per-baby per-root latest real occurrence time

The Flutter client SHALL maintain a device-scoped local cache mapping catalog **root** `eventId` → latest real feeding occurrence instant previously observed on this device. Persistence MUST be keyed by `deviceNo` (e.g. SharedPreferences `event_last_at_v1_<deviceNo>`). The cache MUST NOT store recall-seed synthetics, MUST NOT share storage or clear-on-sample-gate logic with `PredictionRecallSeed`, and MUST NOT invent `HistoryRecord` rows. 客户端 **必须** 按 `deviceNo` 持久化目录根 → 本机曾见真喂养最新发生时刻；**不得** 写入回忆种子伪记录；**不得** 与 `PredictionRecallSeed` 混存或共用达标清理；**不得** 合成伪历史行。

#### Scenario: 按宝宝隔离

- **WHEN** 设备 A 与设备 B 先后绑定且各有不同发生时刻写入
- **THEN** 客户端 MUST 读写各自 `deviceNo` 下的 map，MUST NOT 串读另一宝宝缓存

#### Scenario: 键为目录根

- **WHEN** 一条子节点真喂养记录进入观察路径
- **THEN** 客户端 MUST 解析为目录根 eventId 后再写入/刷新该根缓存

### Requirement: Client SHALL refresh cache on real history observe and invalidate tip on delete

When real feeding history enters memory (home/range merge, successful add/update, authenticated history WS insert/update), the client MUST set `cache[root] = max(cache[root], occurrenceAt)` for that root (skipping records without a resolvable occurrence instant and skipping recall-seed synthetics). When a real record is deleted and its occurrence instant is at or after the cached tip for that root, the client MUST recompute the tip from still-visible home∪range real records for that root, or remove the cache entry if none remain. Deletes older than the tip MUST NOT clear a newer tip. 真历史入内存时 MUST 以 max 刷新；删除可能打到 tip 时 MUST 按仍可见真记录重算或清键；更早删除 MUST NOT 清掉更新的 tip。

#### Scenario: 窗外历史曾见过则保留 tip

- **WHEN** 某根记录曾进入内存并写入缓存，随后离开当前 home∪range 窗口但仍未删除 tip
- **THEN** 该根缓存条目 MUST 仍保留该发生时刻（直至被更新的 max 或 tip 失效逻辑改变）

#### Scenario: 删除 tip 后窗口仍有更早记录

- **WHEN** 用户删除该根当前缓存 tip 对应记录，且 home∪range 仍有该根其它真记录
- **THEN** 客户端 MUST 将缓存更新为仍可见真记录中的最新发生时刻

#### Scenario: 删除 tip 后窗口无该根记录

- **WHEN** 用户删除该根缓存 tip 且乐观同步后 home∪range 该根无真发生
- **THEN** 客户端 MUST 移除该根缓存键

### Requirement: Prediction row lastAt MUST fall back to cache on window miss

When building hot smart-prediction rows, `SmartPredictionRow.lastAt` MUST be `latestOccurrenceAtForRecords(windowRecords) ?? cache[root]`. A non-null value from either source MUST count as real `lastAt` for「上一次」copy and for forecast-on CTA / card-tap branches that gate on `lastAt == null`. The client MUST NOT treat cache miss + window miss as proof the event never occurred beyond showing「暂无」/supplement affordances already specified. 组行 `lastAt` MUST 为窗口最新 ?? 缓存；任一非空 MUST 视为真 lastAt 供文案与有无 lastAt 分支；两者皆无时保持既有「暂无」/补充流。

#### Scenario: 窗口未命中用缓存展示

- **WHEN** 热态某根在 home∪range 无真记录，但该 `deviceNo` 缓存有该根时刻 T
- **THEN** 该卡 `lastAt` MUST 为 T，「上一次」MUST 展示 T 的本地可读文案（不得为「暂无」）

#### Scenario: 窗口命中优先于更旧缓存

- **WHEN** 窗口最新真发生为 T2，缓存为更早的 T1
- **THEN** 该卡 `lastAt` MUST 为 T2

#### Scenario: 仅缓存时不开放编辑 Sheet

- **WHEN** 卡上 `lastAt` 仅来自缓存且 home∪range 无法解析该根真 `HistoryRecord`
- **THEN** 「上一次」文案 MUST NOT 打开 `showHomeHistoryEditSheet`
---
---
---
---
---
---
---

<!-- migrated-from: home-history-disk-cache -->

### Requirement: 按 deviceNo 持久化主页历史列表

The system SHALL persist the home history list (first page, up to 50 records) to local storage keyed by `deviceNo`, and SHALL restore it on subsequent launches when the user is logged in with the same `deviceNo`. 系统必须将主页历史列表（与现网 `page=1&pageSize=50` 等价）按 **`deviceNo`** 持久化到本地；用户已登录且 `deviceNo` 有效时，下次进入必须能恢复该宝宝的上次列表快照。

#### Scenario: 冷启动有缓存

- **WHEN** 用户已登录、本地存在该 `deviceNo` 的历史 JSON 且进入主页
- **THEN** 必须在网络请求完成前用缓存数据渲染历史列表（升序 `_items` 规则与现网一致）

#### Scenario: 无 deviceNo

- **WHEN** 用户未登录或 `deviceNo` 为空
- **THEN** 不得读取或写入历史磁盘缓存；列表保持空或当前内存态

### Requirement: stale-while-revalidate 异步刷新

The home screen MUST load cached history first and asynchronously fetch the latest list from `GET /device/history/api/list`; when the remote snapshot differs from cache, it MUST overwrite local storage and update the UI. 主页必须先展示缓存，再异步请求 **`GET /device/history/api/list`**；远端快照与本地不一致时必须覆盖磁盘并刷新 UI；一致时必须避免多余 UI 重绘。

#### Scenario: 远端有更新

- **WHEN** 缓存已展示且远端返回的记录集与本地快照不等价
- **THEN** 必须用远端数据更新 `_items` 并持久化新快照

#### Scenario: 远端无变化

- **WHEN** 远端返回与本地快照等价
- **THEN** 不得因刷新 alone 触发可见列表闪动（允许 no-op setState 以外的稳定展示）

#### Scenario: 远端失败有缓存

- **WHEN** 异步刷新失败但本地有有效缓存
- **THEN** 必须继续展示缓存内容，不得清空列表

### Requirement: 实时变更回写缓存

After WebSocket/SSE merges or a successful local history update on the home screen, the system SHALL persist the current in-memory home list to disk for the active `deviceNo`. 主页因 **WebSocket/SSE** 或 **本地 update/stop** 改变 `_items` 后，必须将当前内存列表写回该 `deviceNo` 的磁盘缓存，以保证下次冷启动一致。

#### Scenario: WS 推送新记录

- **WHEN** `watchLatest` 合并新记录进 `_items`
- **THEN** 必须异步更新磁盘缓存

#### Scenario: 停止计时成功

- **WHEN** 用户在主页成功停止进行中计时并更新 `_items`
- **THEN** 必须异步更新磁盘缓存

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

### Requirement: deviceNo 变更 MUST 在 Provider 层触发 stale-while-revalidate
The client MUST register a global listener on `deviceNoNotifierProvider` for `homeHistoryProvider` so that any material change to the active baby ID triggers cache hydrate and remote refresh, independent of which home pager tab is visible.

客户端 MUST 在 `homeHistoryProvider` 层（而非仅 UI 页 `build`/`listen`）监听 `deviceNoNotifierProvider`；当已登录用户的 `deviceNo` 发生实质变更时，MUST 执行 stale-while-revalidate：先按新 `deviceNo` hydrate 磁盘快照（若有），再异步 `GET /device/history/api/list` 刷新；**不得**因智能预测页为默认着陆页、喂养页未构建而跳过远端拉取。

#### Scenario: 喂养页未挂载时绑定成功
- **WHEN** 用户位于 `/home` 且 PageView 当前页为智能预测，喂养页 `HomeScreen` 尚未 build
- **AND** 用户完成宝宝绑定且 `deviceNo` 从空变为非空
- **THEN** `homeHistoryProvider` MUST 仍触发 bootstrap/refreshFromRemote
- **AND** 磁盘读写 MUST 使用新 `deviceNo` 作为 cache key

#### Scenario: 与冷启动 bootstrap 不重复阻塞
- **WHEN** `deviceNo` 变更触发的 bootstrap 与 `ColdStartBackgroundSync` 或进行中的 `refreshFromRemote` 重叠
- **THEN** 客户端 MUST 通过 single-flight（如 `_refreshFuture`）合并为一次 in-flight 远端拉取
- **AND** MUST NOT 因重复监听导致连接槽占满或列表震荡
---
---

### Requirement: Depth-preserving home refresh MUST persist the full merged snapshot

When home history is refreshed with the preserve-loaded-depth merge (resume / bootstrap path) and the merged in-memory list still contains records beyond page 1, the client MUST persist that full merged snapshot (items + `highestPageLoaded` reflecting retained depth) for the active `deviceNo`. The client MUST NOT overwrite disk cache with a page-1-only snapshot solely because of that depth-preserving refresh. Explicit gesture newest-page refresh MAY continue to persist a page-1-centric snapshot per existing refresh semantics.

保留深度的 home 刷新成功后，客户端 MUST 将完整合并快照（含更深页与对应 `highestPageLoaded`）按 `deviceNo` 落盘；MUST NOT 仅因该路径用 page1-only 覆盖更深磁盘缓存。显式手势刷新最新一页 MAY 仍按既有语义落盘。

#### Scenario: resume 合并后磁盘仍含更深页

- **WHEN** resume/bootstrap 以保留深度模式合并 page 1 成功，且内存仍含 page 1 以外记录
- **THEN** 客户端 MUST 将含这些更旧记录的快照写入该 `deviceNo` 磁盘缓存
- **AND** 下次冷启动 hydrate MUST 能恢复这些更深记录（在未被显式 page1 替换刷新覆盖之前）

#### Scenario: 手势整表刷新仍可瘦快照

- **WHEN** 用户显式下拉/底部上拉以整表替换为最新一页并成功
- **THEN** 客户端 MAY 将磁盘快照更新为该最新一页（加 pending 规则）语义
---
---
---
---
---
---
---
