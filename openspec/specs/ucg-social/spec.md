# ucg-social

## Purpose

UCG 广场、辩论、消息、资料与邀请等社交面（媒体上传播放等横切能力见 media 域）。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: ucg-ai-config -->

### Requirement: ucg_ai_config SHALL be managed in go_ai_talk ai_config.go

Runtime AI settings MUST be loaded by `go_ai_talk/internal/services/ucg/ai_config.go` from table `ucg_ai_config` (singleton id=1) in database `ai_voice_ucg`. Table MUST be registered in `hack/config.yaml` and accessed via `gf gen dao` generated DAO. YAML defaults MUST come from `manifest/config/config.ucg-service.yaml` under `ucg.ai`.

AI 配置运行时须由 go_ai_talk `ai_config.go` 读取 DB 单例行；表在 hack/config.yaml 注册。

#### Scenario: gen dao 注册
- **WHEN** 开发者执行 `gf gen dao` 于 go_ai_talk 根目录
- **THEN** 生成物 SHALL 包含 `ucg_ai_config` 的 dao 与 entity

### Requirement: ucg_ai_config SHALL store singleton runtime AI settings

The database MUST contain table `ucg_ai_config` with singleton row `id = 1` holding `vision_model`, `max_images_per_request`, `updated_at`, and `updated_by`. Deployment MUST seed defaults when row missing.

数据库须含 `ucg_ai_config` 单例行，字段含 vision 模型与单次最大图片数；部署须 seed 默认值。

#### Scenario: 初始 seed
- **WHEN** migration 后无 id=1 行
- **THEN** 部署脚本或 migration SHALL 插入 YAML fallback 默认值

### Requirement: Runtime SHALL load AI config with TTL cache

The ucg-service runtime MUST load `ucg_ai_config` id=1 into memory with approximately 60 seconds TTL. On Admin PUT success, the cache MUST be invalidated immediately. When DB row unavailable, service MUST fall back to YAML/env defaults.

运行时须 ~60s TTL 缓存 AI 配置；Admin PUT 后须立即失效；DB 不可用时回退 YAML。

#### Scenario: 缓存命中
- **WHEN** polish 请求在 TTL 内且缓存未失效
- **THEN** 服务 SHALL 使用缓存的 visionModel 与 maxImagesPerRequest

#### Scenario: PUT 后失效
- **WHEN** Admin 成功 PUT ai-config
- **THEN** 下一次 polish 请求 SHALL 读取最新 DB 值

### Requirement: Admin UI SHALL expose UCG AI configuration card

The go_ai_talk admin site MUST add a navigation card on `admin.html` linking to `ucg-admin.html`. The UCG admin page MUST provide a form to view and edit `visionModel` (dropdown from hardcoded allowlist) and `maxImagesPerRequest` (positive integer), saving via PUT `/ucg/admin/api/ai-config`.

Admin 须在 admin.html 增加 UCG 入口；ucg-admin.html 须提供模型下拉（硬编码 allowlist）与 max images 编辑。

#### Scenario: Admin 打开 UCG AI 页
- **WHEN** 管理员从 admin.html 进入 UCG AI 配置
- **THEN** 页面 SHALL 展示当前 visionModel 与 maxImagesPerRequest

#### Scenario: Admin 保存配置
- **WHEN** 管理员选择 allowlist 内模型并保存
- **THEN** 页面 SHALL 调用 PUT 并展示成功状态

#### Scenario: 非法模型前端约束
- **WHEN** Admin UI 渲染模型下拉
- **THEN** 选项 SHALL 仅包含服务端 allowlist 中的模型

### Requirement: DashScope API key SHALL use dedicated ucg config block in config.ucg-service.yaml

The ucg-service MUST read DashScope API key from `go_ai_talk/manifest/config/config.ucg-service.yaml` block `ucg.ai.dashscope_api_key`, overridable by environment variable `UCG_DASHSCOPE_API_KEY` (legacy `UCG_DEEPSEEK_API_KEY` MAY be accepted for backward compatibility). The key and `ucg.ai.vision_endpoint` MUST target **Alibaba DashScope Qwen vision** via OpenAI-compatible chat completions (`https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions`). Admin password MUST use env `UCG_ADMIN_PASSWORD` or yaml `ucg.admin.password`.

DashScope Key 须位于 config.ucg-service.yaml `ucg.ai` 块；须配合 Qwen vision endpoint；env `UCG_DASHSCOPE_API_KEY`；Admin 口令 `UCG_ADMIN_PASSWORD`。

#### Scenario: env 覆盖 yaml
- **WHEN** 环境变量 `UCG_DASHSCOPE_API_KEY` 已设置
- **THEN** polish 模块 SHALL 使用该 env 值而非 yaml 明文

#### Scenario: 独立配置块
- **WHEN** ucg-service 启动
- **THEN** polish 模块 SHALL 读取 `ucg.ai` 配置块而非 voice 运行时共享变量

#### Scenario: 缺 key 时 polish 失败
- **WHEN** ucg.ai.dashscope_api_key 与 `UCG_DASHSCOPE_API_KEY` 均为空
- **THEN** POST /posts/polish SHALL 返回 503

### Requirement: Default vision model SHALL be qwen3-vl-plus

The default `vision_model` in YAML seed and DB migration MUST be `qwen3-vl-plus`. The Admin allowlist MUST include Qwen VL variants (e.g. `qwen3-vl-plus`, `qwen3-vl-flash`, `qwen-vl-plus`, `qwen-vl-max`) and MUST NOT include text-only models such as `deepseek-chat`.

默认 vision 模型须为 `qwen3-vl-plus`；allowlist 须含 Qwen VL 变体且不含纯文本模型。

#### Scenario: Seed 默认值
- **WHEN** migration seed 插入 ucg_ai_config id=1
- **THEN** vision_model SHALL 为 `qwen3-vl-plus`

#### Scenario: Admin allowlist
- **WHEN** Admin GET ai-config 返回 allowedModels
- **THEN** 列表 SHALL 包含 `qwen3-vl-plus` 且 SHALL NOT 包含 `deepseek-chat`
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

<!-- migrated-from: ucg-ai-polish-consent -->

### Requirement: UGC AI 润笔首次使用前 MUST 展示独立同意告知

The app SHALL gate the UGC compose AI polish action behind a one-time, device-local consent dialog that is separate from the feeding AI chat consent (`ai_chat_data_consent_v1`).

客户端 MUST 在用户首次触发 UGC 发帖页「AI 润笔」时，展示独立于喂养 AI 对话的同意弹窗；同意状态 MUST 持久化于设备本地（`SharedPreferences`，key `ucg_ai_polish_consent_v1`），MUST NOT 同步至服务端。

#### Scenario: 首次点击 AI 润笔

- **WHEN** 用户在 UGC 发帖页点击「AI 润笔」且本地尚未记录同意（`UcgAiPolishConsentStore.load()` 为 false）
- **THEN** 系统 MUST 展示玻璃风格确认弹窗，标题为「使用 AI 润笔前请知悉」，正文为「您所选图片及当前正文将发送至第三方 AI 服务，用于生成润色文案。」
- **AND** 确认按钮文案 MUST 为「同意并继续」
- **AND** 弹窗 MUST NOT 包含隐私政策链接
- **AND** 弹窗 MUST NOT 包含勾选框

#### Scenario: 用户拒绝润笔同意

- **WHEN** 用户在润笔同意弹窗中选择取消或关闭
- **THEN** 系统 MUST NOT 调用 `polishPost` API
- **AND** MUST NOT 写入同意标记

#### Scenario: 用户同意后再次润笔

- **WHEN** 用户曾点击「同意并继续」且 `UcgAiPolishConsentStore.load()` 为 true
- **THEN** 再次点击「AI 润笔」时 MUST NOT 重复展示同意弹窗
- **AND** MUST 直接执行润笔请求

#### Scenario: 润笔同意与喂养 AI 同意互不影响

- **WHEN** 用户已同意喂养 AI 对话（`ai_chat_data_consent_v1`）但未同意 UGC AI 润笔
- **THEN** 首次使用 AI 润笔时 MUST 仍展示润笔同意弹窗
- **AND** 反之亦然：仅同意润笔不影响喂养 AI 对话的门控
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

<!-- migrated-from: ucg-api-contract -->

### Requirement: UcgApiClient SHALL use canonical ucg-service HTTP paths and methods

Flutter UCG HTTP calls MUST align with `go_ai_talk` ucg-service routes exposed via gateway `/ucg/app/api`. `UcgApiClient` SHALL use real HTTP verbs: GET for reads, POST for creates, PUT for updates, DELETE for removals. Paths MUST include at minimum: `GET /feed/recommend` (not `/feed/recommended`), `GET /feed/following`, `GET/PUT /profile/me`, `GET /profile/{wxId}`, `POST /posts`, `POST /media/presign`, `POST/DELETE /posts/{id}/like`, `POST /posts/{id}/vote`, `GET/POST /posts/{id}/comments`, `DELETE /comments/{id}`, `POST/DELETE /follow/{wxId}`, `GET /follow/following`, `GET/POST /conversations`, `GET /conversations/{id}/messages`, `PUT /conversations/{id}/pin`, `DELETE /conversations/{id}`. Feed GETs for square MUST pass `type=debate`. Like endpoints MUST NOT be invoked by client for `type=debate` posts.

Flutter UCG HTTP 须对齐 gateway 路径；新增 `POST /posts/{id}/vote`；广场 Feed GET MUST 带 `type=debate`；debate 帖客户端 MUST NOT 调用 like。

#### Scenario: 推荐流使用正确路径

- **WHEN** App 请求推荐 Feed 第一页

- **THEN** Client SHALL 调用 `GET /ucg/app/api/feed/recommend?page=1&pageSize=20&type=debate`，且 SHALL NOT 使用 `/feed/recommended`

#### Scenario: 取消点赞使用 DELETE

- **WHEN** 已登录用户对 **moment** 帖长按撤销自己的点赞

- **THEN** Client SHALL 发送 `DELETE /ucg/app/api/posts/{postId}/like`，且 SHALL NOT 用 POST 冒充 DELETE

#### Scenario: 辩论帖不调用 like

- **WHEN** UI 展示 `type=debate` 帖子

- **THEN** Client MUST NOT 发送 like POST/DELETE

#### Scenario: 置顶会话使用 PUT

- **WHEN** 用户在会话列表左滑置顶

- **THEN** Client SHALL 发送 `PUT /ucg/app/api/conversations/{id}/pin` 且 body 含 `pinned` 字段

### Requirement: ApiClient SHALL expose putJsonEnvelope and deleteEnvelope

The shared `ApiClient` MUST implement `putJsonEnvelope` using `http.put` and `deleteEnvelope` using `http.delete` (empty body), with the same envelope decode, 401 refresh-retry, and error handling as existing GET/POST methods.

#### Scenario: PUT 资料更新走真实 HTTP PUT
- **WHEN** 用户保存个人资料
- **THEN** `UcgApiClient.put` SHALL 委托 `ApiClient.putJsonEnvelope`，底层 HTTP 方法 MUST 为 PUT

#### Scenario: DELETE 删会话走真实 HTTP DELETE
- **WHEN** 用户左滑删除会话
- **THEN** `UcgApiClient.delete` SHALL 委托 `ApiClient.deleteEnvelope`，底层 HTTP 方法 MUST 为 DELETE

### Requirement: UCG DTOs SHALL map canonical backend field names

Request bodies MUST send backend-canonical fields: post body `content` (not only `text`), `type`, `debateLeft`, `debateRight` for debate posts, comment `content`, presign fields per ucg-service spec. Response parsing MUST accept `wxId` / `userId`, `authorWxId` / `authorId`, `content` / `text` as aliases. Post `status` MUST support integer enum from API with mapping to `UcgPostStatus`. Debate posts MUST expose vote fields `leftVoteCount`, `rightVoteCount`, `myVoteSide`. Author MUST expose `forceValue`.

请求体须含 `type`、`debateLeft`、`debateRight`；响应须解析投票与原力字段。

#### Scenario: 发帖请求体含 content

- **WHEN** 用户提交辩论动态

- **THEN** `POST /posts` body SHALL 包含 `content`、`type`、`debateLeft`、`debateRight`

#### Scenario: 解析他人帖子作者 wxId

- **WHEN** Feed 响应含 `authorWxId` 而无 `authorId`

- **THEN** `UcgPost.fromJson` SHALL 正确填充作者标识供 UI 与跳转使用

#### Scenario: 解析整型帖子状态

- **WHEN** API 返回 `status: 2` 表示已发布

- **THEN** Client SHALL 映射为 `UcgPostStatus.published` 并在公开 Feed 展示

### Requirement: UCG WebSocket frames SHALL match gateway and ucg-service contract

WS client MUST send auth first frame per gateway proxy expectation (JWT in agreed JSON shape). Outbound chat messages MUST use canonical `type` and field names defined by ucg-service (implementation SHALL verify against `go_ai_talk` source). Inbound parsing MAY tolerate legacy alias `type` values during transition.

#### Scenario: WS 鉴权首帧
- **WHEN** 已登录用户连接 `/ucg/app/ws/chat`
- **THEN** Client SHALL 在连接后首条消息发送含 access token 的 auth 帧，格式与 gateway 代理一致

#### Scenario: 发送文本消息字段
- **WHEN** 用户在聊天页发送文本
- **THEN** WS payload SHALL 使用 ucg-service 约定的 `type` 与正文字段名（非仅 Flutter 草稿字段）

### Requirement: Gateway SHALL inject trusted client IP for UCG IP location

gateway-app `HookBeforeServe` SHALL strip client-spoofed `X-Internal-Client-IP`, `X-Internal-Wx-Id`, and `X-Internal-Device-No`, then inject `X-Internal-Client-IP` from `X-Forwarded-For` first hop or `RemoteAddr`. ucg-service SHALL read this header for IP-to-region resolution; clients MUST NOT send `ipLocation` in profile or post bodies.

#### Scenario: 网关注入客户端 IP
- **WHEN** 任意请求经 gateway-app 转发至 ucg-service
- **THEN** 下游请求 SHALL 携带网关解析的 `X-Internal-Client-IP`，且 SHALL NOT 信任客户端伪造值

#### Scenario: 删除帖子使用 DELETE
- **WHEN** 作者删除自己的帖子
- **THEN** Client SHALL 调用 `DELETE /ucg/app/api/posts/{id}`

#### Scenario: device internal 更新 IP 属地
- **WHEN** ucg-service 解析出用户 IP 属地且节流窗口已过
- **THEN** ucg-service SHALL 调用 `PUT /device/internal/api/ucg/wx/{wxId}/ip-location` 写入 `wx.ip_location`

### Requirement: ucg-service SHALL expose server-owned image thumbnail URLs in DTOs

The ucg-service MUST centralize CDN URL construction via `BuildCdnURL(objectKey)` and `BuildImageThumbnailURL(objectKey)` using OSS process string `image/auto-orient,1/resize,m_lfit,w_200/quality,q_90/format,jpg`. Image-bearing responses SHALL populate thumbnail fields; video media MUST NOT receive server-generated poster URLs. List-surface avatar enrichment (Feed author, liker grid, follow list, conversation list, chat peer) SHALL expose `avatarThumbnailUrl` (or `peerAvatarThumbnailUrl`) alongside full `avatarUrl` for profile-header-only consumption.

#### Scenario: Feed post image media includes thumbnailUrl
- **WHEN** `GET /feed/recommend` or `/feed/following` returns a post with `mediaKind=image`
- **THEN** each image media item SHALL include `cdnUrl` (full resolution) and `thumbnailUrl` (server-built OSS thumb URL)
- **AND** video media items SHALL include `cdnUrl` only and MUST NOT include `thumbnailUrl` or `thumbKey`

#### Scenario: Profile responses include avatarThumbnailUrl
- **WHEN** `GET /profile/me` or `GET /profile/{wxId}` returns a user with `avatarKey`
- **THEN** response SHALL include `avatarUrl` (full resolution, for profile header/home only) and `avatarThumbnailUrl` built by `BuildImageThumbnailURL`

#### Scenario: List enrichment exposes avatarThumbnailUrl
- **WHEN** Feed posts, liker grids, follow lists, or conversation list items include author/peer avatar enrichment
- **THEN** each enriched user object SHALL include `avatarThumbnailUrl` for list-surface display
- **AND** Client list surfaces MUST consume `avatarThumbnailUrl`, not full `avatarUrl`

#### Scenario: Chat image messages include mediaThumbnailUrl
- **WHEN** `GET /conversations/{id}/messages` returns an image message with `imageKey`
- **THEN** each message SHALL include `mediaCdnUrl` and `mediaThumbnailUrl` for list/bubble display
- **AND** video messages SHALL include `mediaCdnUrl` only without `mediaThumbnailUrl`

#### Scenario: Flutter MUST NOT append client-side OSS for images
- **WHEN** Flutter parses UCG media for list display
- **THEN** Client SHALL use API `thumbnailUrl` / `avatarThumbnailUrl` / `mediaThumbnailUrl` when present
- **AND** Client MUST NOT append `x-oss-process` via `UcgMediaUrl.ossProcessUrl` or equivalent

### Requirement: Comment notification DTO SHALL expose postThumbUrl and postMediaKind

`GET /notifications/comments` list items and Flutter `UcgCommentNotification` SHALL include `postThumbUrl` (string) and `postMediaKind` (int: 0=none, 1=image, 2=video) sourced from notification row columns written at insert time. These fields SHALL be optional for backward compatibility with rows created before migration (empty thumb, kind 0).

#### Scenario: API 返回封面快照
- **WHEN** 客户端拉取含图片或视频帖的通知
- **THEN** 响应 item SHALL 含非空 `postThumbUrl`（视频为 OSS snapshot URL）及正确 `postMediaKind`

#### Scenario: Flutter 模型映射
- **WHEN** Flutter 解析 notification JSON
- **THEN** `UcgCommentNotification` SHALL 映射 `postThumbUrl` 与 `postMediaKind` 供 Inbox 缩略图渲染

### Requirement: ucg-service SHALL expose GET /posts/{id} with likedByMe enrichment

Flutter and gateway MUST support `GET /ucg/app/api/posts/{id}` returning a single published post DTO (same shape as feed item plus engagement fields). When the request carries a valid logged-in wxId, the response SHALL include `likedByMe: true|false` from `ucg_post_like`. Anonymous access MAY be allowed for published posts per gateway whitelist (consistent with public profile reads).

#### Scenario: 已登录拉取单帖
- **WHEN** 已登录用户请求 `GET /posts/{id}` 且该帖已发布
- **THEN** 响应 SHALL 含完整帖子字段、`author` enrichment 及正确 `likedByMe`

#### Scenario: 未登录拉取已发布帖
- **WHEN** 匿名请求 `GET /posts/{id}` 且 gateway 白名单允许
- **THEN** 响应 SHALL 返回帖子内容且 `likedByMe` SHALL 为 false

#### Scenario: gateway 白名单
- **WHEN** gateway-app 配置 UCG 匿名可读路由
- **THEN** `GET /posts/{id}` SHALL 出现在白名单中且转发至 ucg-service

### Requirement: Feed and post DTOs SHALL expose authorBio with profile fallback

Post list and single-post responses SHALL include `author.bio` (alias `authorBio`). When the post snapshot lacks bio text, ucg-service SHALL fallback to `GetPublicProfile(authorWxId).Bio` so clients never receive an omitted bio field for feed rendering. Empty profile bio MAY return empty string.

#### Scenario: Feed 作者 bio 回填
- **WHEN** 帖子 DB 快照无 bio 但作者 profile 有简介
- **THEN** Feed DTO `author.bio` SHALL 等于 profile 简介

#### Scenario: 客户端解析 authorBio
- **WHEN** Flutter 解析 Feed 或 `GET /posts/{id}` 响应
- **THEN** `UcgPost` SHALL 映射 `authorBio` 供卡片与详情展示

### Requirement: UcgApiClient SHALL call notification and single-post endpoints

`UcgApiClient` paths MUST include: `GET /posts/{id}`, `GET /notifications/comments`, `POST /notifications/comments/read`. Methods SHALL use canonical gateway prefix `/ucg/app/api` and existing envelope decode.

#### Scenario: fetchPost 路径
- **WHEN** App 打开帖子详情
- **THEN** Client SHALL 调用 `GET /ucg/app/api/posts/{postId}`

#### Scenario: 拉取互动消息
- **WHEN** 用户打开 `UcgInteractionInboxScreen`
- **THEN** Client SHALL 调用 `GET /ucg/app/api/notifications/comments` 并解析分页 envelope

### Requirement: ucg-service SHALL expose GET /posts/user/{wxId} for published posts by author

The ucg-service MUST provide `GET /ucg/app/api/posts/user/{wxId}` returning a paginated list of **published-only** posts (`status=2`) for the given author. Response envelope and item DTO MUST match `GET /ucg/app/api/posts/mine` (`PostDTO` list with `total`, `page`, `pageSize`). When the request carries a valid logged-in wxId, each item SHALL include correct `likedByMe` via the same enrichment path as Feed and `ListMyPosts`. Anonymous access MAY be allowed per gateway whitelist.

ucg-service 必须提供按作者 wxId 分页拉取**已发布**帖子的接口；响应结构与 `posts/mine` 一致；可选登录态 enrichment `likedByMe`。

#### Scenario: 拉取他人已发布动态
- **WHEN** 客户端请求 `GET /ucg/app/api/posts/user/{wxId}?page=1&pageSize=20` 且该作者有已发布帖
- **THEN** 响应 SHALL 返回 `list` 仅含 `status=2` 帖子，按 `createdAt` 降序
- **AND** `total` SHALL 等于该作者已发布帖总数

#### Scenario: 已登录 likedByMe
- **WHEN** 已登录用户请求 `GET /posts/user/{wxId}`
- **THEN** 每条 `PostDTO` SHALL 含正确 `likedByMe` 字段

#### Scenario: 未登录匿名拉取
- **WHEN** 匿名请求 `GET /posts/user/{wxId}` 且 gateway 白名单允许
- **THEN** 响应 SHALL 返回已发布帖子列表
- **AND** 每条 `likedByMe` SHALL 为 false

#### Scenario: 不含草稿或审核中帖
- **WHEN** 作者存在 `status!=2` 的帖子
- **THEN** `GET /posts/user/{wxId}` 响应 SHALL NOT 包含这些帖子

### Requirement: gateway-app SHALL whitelist anonymous GET /posts/user/

Gateway configuration MUST allow unauthenticated `GET` requests under prefix `/ucg/app/api/posts/user/` to reach ucg-service, consistent with public profile read policy.

gateway 必须将 `/ucg/app/api/posts/user/` 前缀加入 UCG 匿名可读白名单。

#### Scenario: 匿名网关转发
- **WHEN** 未携带 Authorization 的请求访问 `GET /ucg/app/api/posts/user/{wxId}`
- **THEN** gateway SHALL 转发至 ucg-service 并返回 200（作者存在且有已发布帖时）

### Requirement: UcgApiClient SHALL call fetchUserPosts

`UcgRepository` / `UcgApiClient` MUST expose `fetchUserPosts({required String wxId, required int page})` calling `GET /ucg/app/api/posts/user/{wxId}` with canonical gateway prefix and existing envelope decode into `UcgPagedPosts`.

Flutter 客户端必须新增 `fetchUserPosts` 并解析与 `fetchMyPosts` 相同的分页模型。

#### Scenario: 他人主页拉取动态
- **WHEN** App 打开 `UcgUserProfileScreen` 的动态 Tab
- **THEN** Client SHALL 调用 `GET /ucg/app/api/posts/user/{wxId}`

#### Scenario: DTO 映射一致
- **WHEN** Flutter 解析 `fetchUserPosts` 响应
- **THEN** `UcgPost` 列表 SHALL 使用与 `fetchMyPosts` 相同的 JSON 映射逻辑

### Requirement: ucg-service SHALL implement media delete in go_ai_talk oss_delete.go

The delete flow MUST be implemented in `go_ai_talk/internal/services/ucg/oss_delete.go` as `DeleteOwnedMedia`, invoked by `UcgAppCtrl.MediaDelete` in `internal/controller/ucg_app_api.go`. Route registration MUST use OpenAPI struct tags in `api/v1/ucg_app_http.go` at path `POST /ucg/app/api/media/delete`. The handler MUST NOT be listed in gateway-app anonymous auth exempt prefixes.

媒体删除逻辑须位于 `go_ai_talk` ucg-service `oss_delete.go`；由 App controller 暴露；不得加入 gateway 匿名白名单。

#### Scenario: 服务层删除孤儿对象
- **WHEN** App handler 收到有效 JWT 用户的 delete 请求
- **THEN** `DeleteOwnedMedia` SHALL 校验 `ucg_media_upload.wx_id` 并删除未在 `ucg_post_media` 引用的 OSS 对象

### Requirement: ucg-service SHALL expose POST /media/delete for owned orphan objects

The ucg-service MUST provide `POST /ucg/app/api/media/delete` accepting authenticated requests with body `{ "objectKeys": string[] }`. For each key, the service MUST verify ownership via `ucg_media_upload.wx_id == caller wxId`. If the key exists in `ucg_post_media`, the service MUST skip deletion for that key. Otherwise the service MUST remove the `ucg_media_upload` row, decrement `ucg_media_blob.ref_count` when a blob row exists, and delete the OSS object only when post decrement `ref_count` is zero. Response MUST include lists of deleted and skipped keys.

ucg-service 必须提供媒体删除 API；校验所有权；已发帖引用须 skip；否则删除 ownership、递减 blob ref_count（若存在），且仅 ref_count 为 0 时删 OSS。

#### Scenario: 删除自有孤儿对象
- **WHEN** 已登录用户请求删除其拥有且未在 `ucg_post_media` 引用的 objectKey，且 blob ref_count 为 1
- **THEN** 服务 SHALL 删除 OSS 对象与 blob 行
- **AND** 响应 `deleted` SHALL 包含该 key

#### Scenario: 已发帖 media 跳过
- **WHEN** objectKey 已存在于 `ucg_post_media`
- **THEN** 服务 SHALL NOT 删除 OSS
- **AND** 响应 `skipped` SHALL 包含该 key

#### Scenario: 非所有者拒绝
- **WHEN** 用户请求删除他人 upload 记录中的 objectKey
- **THEN** 服务 SHALL NOT 删除
- **AND** 该 key SHALL 出现在 `skipped` 或错误明细中

#### Scenario: 共享 blob 部分 delete
- **WHEN** blob ref_count > 1 且用户 delete 其 ownership
- **THEN** ref_count SHALL 递减
- **AND** OSS SHALL 保留
- **AND** 响应 `deleted` MAY 包含该 key（ownership 已移除）

### Requirement: ucg-service SHALL implement polish in go_ai_talk compose_ai.go

The polish flow MUST be implemented in `go_ai_talk/internal/services/ucg/compose_ai.go` as `PolishPostText`, reading model settings via `internal/services/ucg/ai_config.go` `LoadAIConfig`. Route registration MUST use `api/v1/ucg_app_http.go` at path `POST /ucg/app/api/posts/polish`. DashScope API key MUST be read from `manifest/config/config.ucg-service.yaml` block `ucg.ai.dashscope_api_key` with env override `UCG_DASHSCOPE_API_KEY`.

润笔逻辑须位于 `compose_ai.go`；配置经 `ai_config.go`；API Key 来自 ucg yaml/env。

#### Scenario: 配置来源
- **WHEN** ucg-service 处理 polish 请求
- **THEN** 服务 SHALL 使用 `LoadAIConfig` 返回的 visionModel 与 maxImagesPerRequest
- **AND** DashScope HTTP 调用 SHALL 使用 env `UCG_DASHSCOPE_API_KEY` 或 yaml `ucg.ai.dashscope_api_key`

### Requirement: ucg-service SHALL expose POST /posts/polish for AI text polish

The ucg-service MUST provide `POST /ucg/app/api/posts/polish` accepting `{ "imageKeys": string[], "text"?: string }`. The service MUST resolve imageKeys to CDN URLs, load vision model settings from `ucg_ai_config`, enforce `max_images_per_request`, call DashScope Qwen vision via an OpenAI-compatible endpoint, and return `{ "polishedText": string }`. Request MUST require authenticated session.

必须提供 AI 润笔接口；将 imageKeys 转为 CDN URL；读取 AI 配置；调用 DashScope Qwen vision；返回润笔正文。

#### Scenario: 润笔成功
- **WHEN** 客户端提交有效 imageKeys 与可选 text
- **THEN** 响应 SHALL 返回非空 `polishedText`

#### Scenario: 超过 max_images_per_request
- **WHEN** imageKeys 数量超过配置上限
- **THEN** 服务 SHALL 返回 400 及可读错误信息

#### Scenario: AI 未配置
- **WHEN** DashScope API key 未配置
- **THEN** 服务 SHALL 返回 503

### Requirement: ucg-admin SHALL implement ai-config in go_ai_talk ucg_admin_api.go

Admin AI config MUST be implemented in `go_ai_talk/internal/controller/ucg_admin_api.go` with route structs in `api/v1/ucg_admin_http.go`. Authentication MUST use Header `X-Admin-Password` validated against env `UCG_ADMIN_PASSWORD` (or yaml `ucg.admin.password`). Admin static UI MUST live at `resource/public/ucg-admin.html` with entry card on `resource/public/admin.html`. Gateway MUST proxy `/ucg/admin/api/*` to ucg-service.

Admin AI 配置须由 ucg_admin_api 实现；静态页 ucg-admin.html；gateway 代理 Admin 前缀。

#### Scenario: Admin 路由与鉴权
- **WHEN** 客户端请求 `GET /ucg/admin/api/ai-config` 无有效口令
- **THEN** ucg-service SHALL 返回 401

#### Scenario: gateway Admin 代理
- **WHEN** 请求经 gateway-app 访问 `/ucg/admin/api/ai-config`
- **THEN** gateway SHALL 转发至 ucg-service Admin handler

### Requirement: ucg-admin SHALL expose GET/PUT /ai-config

The ucg admin API MUST provide `GET /ucg/admin/api/ai-config` and `PUT /ucg/admin/api/ai-config` for singleton row `ucg_ai_config` (id=1) fields: `visionModel`, `maxImagesPerRequest`, `updatedAt`, `updatedBy`. PUT MUST validate `visionModel` against a hardcoded server-side allowlist.

Admin 须提供 AI 配置读写；PUT 须校验模型 allowlist。

#### Scenario: 读取 AI 配置
- **WHEN** Admin 请求 GET ai-config
- **THEN** 响应 SHALL 返回当前 visionModel 与 maxImagesPerRequest

#### Scenario: 更新 AI 配置
- **WHEN** Admin PUT 合法 visionModel 与 maxImagesPerRequest
- **THEN** 服务 SHALL 持久化并 invalidate 运行时缓存

#### Scenario: 非法模型拒绝
- **WHEN** Admin PUT 不在 allowlist 的 visionModel
- **THEN** 服务 SHALL 返回 400

### Requirement: UcgRepository SHALL call deleteMedia and polishPost

`UcgRepository` / `UcgApiClient` MUST expose `deleteMedia({required List<String> objectKeys})` and `polishPost({required List<String> imageKeys, String? text})` calling the canonical gateway-prefixed endpoints with existing envelope decode. Media upload MUST use resolve/register flow in addition to presign for OSS PUT on miss.

Flutter 仓库层必须封装 delete 与 polish API；媒体上传 miss 路径须经 resolve → presign → register 编排。

#### Scenario: 客户端删除媒体
- **WHEN** compose 移除图片或放弃草稿
- **THEN** Client SHALL 调用 `POST /ucg/app/api/media/delete`

#### Scenario: 客户端润笔
- **WHEN** 用户点击 AI 润笔
- **THEN** Client SHALL 调用 `POST /ucg/app/api/posts/polish`

#### Scenario: 上传经 resolve register
- **WHEN** 客户端上传媒体
- **THEN** Client SHALL 先调用 `POST /ucg/app/api/media/resolve`
- **AND** on miss SHALL 调用 `POST /ucg/app/api/media/presign` 与 PUT
- **AND** SHALL 调用 `POST /ucg/app/api/media/register` 完成上传

### Requirement: ucg-service SHALL expose POST /media/resolve for content hash lookup

The ucg-service MUST provide `POST /ucg/app/api/media/resolve` accepting authenticated requests with body `{ "contentHash": string, "transformVersion": string, "mediaKind": int }`. When `(contentHash, transformVersion)` exists in `ucg_media_blob`, response MUST be `{ "hit": true, "objectKey": string, "cdnUrl": string }`. When not found, response MUST be `{ "hit": false }`.

ucg-service 必须提供 `POST /media/resolve`，按 `(contentHash, transformVersion)` 查询 blob 索引；命中返回 objectKey 与 cdnUrl，未命中返回 `hit: false`。

#### Scenario: resolve 命中
- **WHEN** 已登录用户提交已存在 blob 的 contentHash 与 transformVersion
- **THEN** 响应 SHALL 含 `hit: true`、`objectKey`、`cdnUrl`

#### Scenario: resolve 未命中
- **WHEN** contentHash 与 transformVersion 无 blob 记录
- **THEN** 响应 SHALL 含 `hit: false`

#### Scenario: resolve 须登录
- **WHEN** 请求无有效 JWT
- **THEN** gateway/ucg-service SHALL 返回 401

### Requirement: ucg-service SHALL expose POST /media/register for blob and ownership

The ucg-service MUST provide `POST /ucg/app/api/media/register` accepting `{ "objectKey": string, "contentHash": string, "transformVersion": string, "mediaKind": int, "dedupHit": bool }`. For `dedupHit: false`, service MUST verify OSS object exists, insert `ucg_media_blob` with `ref_count=1`, and insert `ucg_media_upload`. For `dedupHit: true`, service MUST verify blob exists, increment `ref_count`, and insert `ucg_media_upload`. Response MUST be `{ "objectKey": string, "cdnUrl": string }`.

ucg-service 必须提供 `POST /media/register`；miss 路径验证 OSS 后建 blob 与 ownership；hit 路径递增 ref_count 并写 ownership。

#### Scenario: register miss 路径
- **WHEN** 客户端提交 `dedupHit: false` 且 OSS 对象已存在
- **THEN** 服务 SHALL insert `ucg_media_blob` 与 `ucg_media_upload`
- **AND** 响应 SHALL 返回 objectKey 与 cdnUrl

#### Scenario: register hit 路径
- **WHEN** 客户端提交 `dedupHit: true` 且 blob 已存在
- **THEN** 服务 SHALL increment `ref_count`
- **AND** SHALL insert `ucg_media_upload` for caller

#### Scenario: register OSS 不存在拒绝
- **WHEN** `dedupHit: false` 且 OSS 无对应 objectKey
- **THEN** 服务 SHALL 返回 400 或 404

### Requirement: UcgRepository SHALL orchestrate resolve register upload flow

`UcgRepository` MUST expose `resolveMedia` and `registerMedia` and MUST update `uploadMediaBytes` to: compute hash (caller-provided or internal), call resolve, on miss call presign + PUT then register with `dedupHit: false`, on hit call register with `dedupHit: true`. Presign alone MUST NOT be treated as upload completion.

`UcgRepository` 必须封装 resolve/register，并更新 `uploadMediaBytes` 为 resolve →（miss：presign + PUT + register | hit：register）；不得将 presign  alone 视为上传完成。

#### Scenario: 客户端 miss 上传编排
- **WHEN** resolve 返回 miss
- **THEN** Client SHALL presign、PUT OSS、register（dedupHit: false）

#### Scenario: 客户端 hit 跳过 PUT
- **WHEN** resolve 返回 hit
- **THEN** Client SHALL register（dedupHit: true）且不得 PUT OSS
---
---
---
---
---

### Requirement: UcgApiClient SHALL expose vote and debate post fields

`UcgApiClient` MUST add `POST /posts/{id}/vote` with body `{ "side": "left"|"right" }`. Post and author DTOs MUST parse `type`, `debateLeft`, `debateRight`, `leftVoteCount`, `rightVoteCount`, `myVoteSide`, and `author.forceValue`. Feed fetch methods MUST append `type=debate` for square tabs.

`UcgApiClient` MUST 暴露 vote 接口与 debate 相关 DTO 字段；广场 Feed MUST 传 `type=debate`。

#### Scenario: 投票请求路径

- **WHEN** App 对帖子投 right 票
- **THEN** Client SHALL `POST /ucg/app/api/posts/{id}/vote` body `{ "side": "right" }`

#### Scenario: 解析辩论帖 DTO

- **WHEN** Feed 返回 `type: "debate"` 与 `debateLeft`/`debateRight`
- **THEN** `UcgPost.fromJson` SHALL 填充对应字段供 `UcgDebateVsBar` 使用

### Requirement: App UCG client SHALL use v1 feed and comment paths

The Flutter `UcgApiClient` repository layer MUST call v1 paths for recommend feed, following feed, post create, and comments. The following v2 paths MUST NOT be used by App after this change: `/ucg/app/api/v2/feed/recommend`, `/ucg/app/api/v2/feed/following`, `/ucg/app/api/v2/posts`, `/ucg/app/api/v2/posts/{id}/comments`.

App MUST 停用 UCG v2 Feed/创建/评论路径。

#### Scenario: 推荐 Feed v1

- **WHEN** App 加载推荐广场
- **THEN** GET MUST target `/ucg/app/api/feed/recommend` without `v2` base
- **AND** MUST NOT expect `comments[]` on items

#### Scenario: 创建帖 v1

- **WHEN** App 发布动态或辩论帖
- **THEN** POST MUST target `/ucg/app/api/posts`
- **AND** MUST NOT call `/ucg/app/api/v2/posts`

### Requirement: v1 UcgCommentItem SHALL include voteSide fields

OpenAPI/DTO for v1 comments MUST add `voteSide` and `voteSideLabel` optional JSON fields matching debate comment snapshots.

v1 评论 DTO MUST 扩展 voteSide 字段。

#### Scenario: 评论 JSON 含 voteSide

- **WHEN** 服务端返回辩论帖评论
- **THEN** JSON item MAY include `voteSide` and `voteSideLabel`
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

<!-- migrated-from: ucg-chat-ui -->

### Requirement: 消息 Tab SHALL connect WebSocket via gateway-app on same host as apiBaseUrl

Chat WebSocket MUST connect to gateway-app path `/ucg/app/ws/chat` on the same host as `AppEnv.apiBaseUrl`. URL SHALL be derived via `wsUcgChatUrlEffective` (mirroring `wsHistoryUrlEffective`), with optional override via `WS_UCG_CHAT_URL` (`--dart-define`). Connection SHALL follow auth-first-frame pattern similar to `RemoteFeedRepository` with frame format per `ucg-api-contract`. Client MUST NOT connect directly to ucg-service or use a separate UCG WS domain.

#### Scenario: WS 经 gateway 同域
- **WHEN** 已登录用户进入消息 Tab 且 `apiBaseUrl` 为 `https://api.example.com`
- **THEN** Client SHALL 连接 `wss://api.example.com/ucg/app/ws/chat`（或含 path 前缀的等价 URL），且 SHALL NOT 直连 ucg-service 独立域名

#### Scenario: WS URL 可选手动覆盖
- **WHEN** 构建时设置 `--dart-define=WS_UCG_CHAT_URL=wss://custom.example/ucg/app/ws/chat`
- **THEN** `wsUcgChatUrlEffective` SHALL 返回该 override 值

### Requirement: 消息列表 SHALL support WeChat-style swipe actions

Conversation list behavior unchanged (pin, delete, unread dot). The private-message (`GET /conversations`) list SHALL support pagination consistent with inbox pagination. When comment notification `unreadCount > 0` **or** any conversation has unread messages, the shell bottom **消息** tab icon SHALL show an unread indicator (OR logic). The virtual 互动消息 system row MAY show its own unread badge in addition to the shell-level dot.

#### Scenario: Shell 未读红点
- **WHEN** 存在未读会话或未读互动消息（任意 UCG Tab）
- **THEN** 底部「消息」图标 SHALL 显示红点或角标

#### Scenario: 私信列表分页
- **WHEN** 用户滚动消息 Tab 私信列表至底部且仍有下一页
- **THEN** App SHALL 请求下一页 conversations 并 append

### Requirement: Messaging SHALL require login

Opening 消息 tab or chat MUST require logged-in session with non-zero wxId. Device-only `sub=0` SHALL show bind-wechat message.

#### Scenario: 未登录消息
- **WHEN** 未登录用户点击消息 Tab
- **THEN** App SHALL 引导登录

#### Scenario: 设备态无法私信
- **WHEN** `sub=0` 用户打开消息 Tab
- **THEN** App SHALL 展示绑定微信提示，且 SHALL NOT 建立 WS 连接

### Requirement: 聊天窗口 SHALL 展示对方昵称与消息发送者头像

1:1 聊天页顶栏 MUST 左对齐展示对方头像 + 昵称（WeChat 风格）：昵称优先 `ConversationDTO.peerNickname`；空则 `GET /profile/{peerWxId}` 兜底；仍空则「用户 {wxId}」/「用户」。昵称超出顶栏可用宽度时 MUST 尾部省略（`TextOverflow.ellipsis`）。头像与昵称尺寸 MUST 与返回按钮行高一致（约 32dp 圆形头像 + 紧凑标题字号）。顶栏 MUST NOT 展示副标题或营销文案（如「一起聊聊育儿日常」）。每条消息气泡旁 MUST 展示发送者头像：对方消息头像在气泡左侧，自己消息头像在气泡右侧。自己头像来自当前用户 profile；对方头像优先 `peerAvatarCdnUrl`/`peerAvatarKey`，缺失时经 `GET /profile/{peerWxId}` 补全。

#### Scenario: 聊天页标题为对方昵称
- **WHEN** 用户进入与 wxId=123 的会话且 `peerNickname` 为「小明妈妈」
- **THEN** 聊天页顶栏 SHALL 左对齐显示对方头像与「小明妈妈」

#### Scenario: 顶栏昵称过长时省略
- **WHEN** 对方昵称超出顶栏可用宽度
- **THEN** 昵称文本 SHALL 以尾部省略号截断，且头像仍可见

#### Scenario: 聊天顶栏无副标题
- **WHEN** 用户进入 1:1 聊天页
- **THEN** 顶栏 SHALL NOT 显示「一起聊聊育儿日常」或任何副标题文案

#### Scenario: 消息气泡旁展示头像
- **WHEN** 聊天页加载历史或收到新消息
- **THEN** 对方消息左侧、自己消息右侧 SHALL 各显示对应 CircleAvatar；缺图时显示默认人像图标

#### Scenario: 会话缺 peer 资料时补拉 profile
- **WHEN** 从他人主页 `POST /conversations` 进入聊天且响应未带 `peerNickname` 或头像
- **THEN** App SHALL 调用 `GET /profile/{peerWxId}` 补全顶栏头像、昵称与消息气泡旁头像展示

### Requirement: 聊天窗口顶栏 SHALL 提供关注/取关快捷入口

1:1 聊天页顶栏右侧 MUST 展示关注切换按钮（非本人会话）：未关注显示「关注」，已关注显示「已关注」；点击 SHALL 调用 `POST /follow/{peerWxId}` 或 `DELETE /follow/{peerWxId}` 并即时更新按钮文案。进入聊天时 App SHALL 经 `GET /profile/{peerWxId}`（已登录带 Bearer）读取 `isFollowing` 初始化按钮态。关注/取关成功后 SHALL `invalidate` 当前用户 profile 以刷新「我的」`followingCount`。`sub=0` 点击 SHALL 走绑定微信门控；与自己会话 SHALL NOT 展示该按钮。

#### Scenario: 聊天顶栏关注未关注用户
- **WHEN** 已登录用户进入与未关注用户的聊天且 `isFollowing` 为 false
- **THEN** 顶栏右侧 SHALL 显示「关注」；点击后 SHALL 调用 `POST /follow/{wxId}` 并切换为「已关注」

#### Scenario: 聊天顶栏取关已关注用户
- **WHEN** 已登录用户进入与已关注用户的聊天且 `isFollowing` 为 true
- **THEN** 顶栏右侧 SHALL 显示「已关注」；点击后 SHALL 调用 `DELETE /follow/{wxId}` 并切换为「关注」

#### Scenario: 聊天关注后刷新 followingCount
- **WHEN** 用户在聊天顶栏成功关注或取关
- **THEN** App SHALL 刷新「我的」页 `followingCount`（`ucgMyProfileProvider`）

### Requirement: 消息列表 SHALL 在离开聊天或聚焦 Tab 时刷新

会话列表 MUST 在以下时机重新拉取 `GET /conversations` 并同步未读角标：用户从 `UcgChatScreen` 返回（无论从消息 Tab、他人主页私信或广场等入口）；用户切换到消息 Tab。实现 SHALL 使用共享刷新信号（如 `ucgConversationsChangedProvider`）而非仅在消息 Tab 内 `Navigator.push` 的 `.then` 回调。

#### Scenario: 从他人主页私信返回后列表更新
- **WHEN** 用户在广场/他人主页发起私信、聊天后返回并切换到消息 Tab
- **THEN** 会话列表 SHALL 展示最新 `lastPreview`、时间与已读状态，且 SHALL NOT 要求退出 UCG 模块才刷新

#### Scenario: 聚焦消息 Tab 时刷新
- **WHEN** 用户点击底部「消息」Tab
- **THEN** App SHALL 触发会话列表重新拉取

### Requirement: 消息列表 SHALL 展示对方昵称与头像

列表行 MUST 展示对方（非本人）`peerWxId` 对应的昵称与头像：优先 `ConversationDTO.peerNickname` / `peerAvatarUrl`；缺失时 SHALL 调用 `GET /profile/{peerWxId}` 补全（与聊天页 `_ensurePeerProfile` 一致）。`GET /conversations` 响应 MUST 透出 `peerNickname`、`peerAvatarKey`、`peerAvatarUrl`（经 `GetPublicProfile` enrichment）。

#### Scenario: 列表 API 含对方资料
- **WHEN** `GET /conversations` 返回 `peerNickname` 与 `peerAvatarUrl`
- **THEN** 消息列表行 SHALL 展示对应昵称与头像

#### Scenario: 列表缺对方资料时客户端补拉
- **WHEN** 会话项缺 `peerNickname` 或头像
- **THEN** App SHALL 调用 `GET /profile/{peerWxId}` 补全列表行展示

### Requirement: App SHALL support creating conversations via POST /conversations

Before or when starting a 1:1 chat, the client MUST be able to call `POST /ucg/app/api/conversations` with peer `wxId` (per ucg-service body schema) to obtain or resolve `conversationId` for subsequent message fetch and WS send.

#### Scenario: 从他人主页发起私信
- **WHEN** 已登录用户（wxId 非零）点击「发消息」
- **THEN** App SHALL 调用 `POST /conversations` 获取会话 id，再进入聊天页

### Requirement: Chat UI SHALL display image message thumbnails from server mediaThumbnailUrl

Chat message bubbles and history lists MUST load image content via API `mediaThumbnailUrl` when rendering thumbnails or constrained previews; full-resolution `mediaCdnUrl` SHALL be used only when the user opens or expands the image. Video messages MUST NOT expect server `mediaThumbnailUrl`; chat video bubbles MUST show a client-extracted first-frame poster using the same approach as Feed video tiles.

#### Scenario: Chat bubble shows image thumb
- **WHEN** 聊天历史含图片消息且 API 返回 `mediaThumbnailUrl`
- **THEN** 气泡内图片预览 SHALL 加载 `mediaThumbnailUrl`
- **AND** Client MUST NOT 对 `mediaCdnUrl` 追加客户端 OSS 处理参数

#### Scenario: Chat video bubble shows client first-frame poster
- **WHEN** 聊天历史含视频消息且用户尚未点击播放
- **THEN** 气泡内 SHALL 在客户端本地提取视频首帧作为静态封面（与 Feed `UcgMomentsVideoTile` 同方案：可见时懒加载、滚出视口释放）
- **AND** Server MUST NOT 返回 `mediaThumbnailUrl`；Client MUST NOT 使用 OSS `video/snapshot`
- **AND** 用户点击后 SHALL 用完整 `mediaCdnUrl` 初始化播放器并开始播放
- **AND** 首帧提取失败时 SHALL 回退渐变占位与播放按钮

#### Scenario: Chat HTTP history exposes media thumb fields
- **WHEN** App 调用 `GET /conversations/{id}/messages`
- **THEN** 图片消息 JSON SHALL 含 `mediaCdnUrl` 与 `mediaThumbnailUrl`（经 ucg-service DTO 映射，HTTP 层不得剥离）

### Requirement: Chat avatars SHALL use avatarThumbnailUrl in list and bubbles

Conversation list rows, chat app bar, and message bubble avatars MUST use `avatarThumbnailUrl` / `peerAvatarThumbnailUrl` (or equivalent enriched field) for display; full `avatarUrl` MUST NOT be loaded on chat list surfaces.

#### Scenario: Message list peer avatar uses thumb
- **WHEN** `GET /conversations` 返回 `peerAvatarThumbnailUrl`
- **THEN** 消息列表行 SHALL 用缩略图 URL 展示对方头像

#### Scenario: Chat bubble sender avatar uses thumb
- **WHEN** 聊天页展示消息旁发送者头像
- **THEN** App SHALL 使用 profile / 会话 enrichment 的 `avatarThumbnailUrl`
- **AND** Client MUST NOT 在聊天气泡或 AppBar 加载全分辨率 `avatarUrl`

### Requirement: 消息 Tab SHALL show virtual 互动消息 system conversation row

The 消息 tab conversation list SHALL include a **virtual system row** pinned at the top titled **互动消息**, aggregating comment and `@` mention notifications (unified inbox entry). This row SHALL NOT map to a real `ucg_conversation` id. It SHALL display an unread badge when `unreadCount > 0` from `GET /notifications/comments`. Tapping the row SHALL navigate to `UcgInteractionInboxScreen`. The flat inline notification list previously embedded above conversations is **superseded** and MUST NOT remain.

#### Scenario: 展示虚拟系统行
- **WHEN** 已登录用户打开消息 Tab
- **THEN** App SHALL 在会话列表顶部展示「互动消息」系统行（位于私信会话之上）

#### Scenario: 系统行未读角标
- **WHEN** 存在未读 comment/mention 通知
- **THEN** 系统行 SHALL 展示未读角标

#### Scenario: 点击进入 Inbox
- **WHEN** 用户点击「互动消息」系统行
- **THEN** App SHALL 打开 `UcgInteractionInboxScreen`

### Requirement: UcgInteractionInboxScreen SHALL list notifications with post thumb and pagination

`UcgInteractionInboxScreen` SHALL fetch `GET /notifications/comments` with pagination (load more on scroll). The AppBar SHALL include **全部已读** which calls `POST /notifications/comments/read` with `{ "all": true }`. Each list row SHALL show: actor avatar, nickname, **2-line** comment preview (display layer hides `#wxId` suffix), relative time, unread dot when applicable, and a **square** post thumbnail from `postThumbUrl` on the trailing edge (placeholder when empty). Tapping a row SHALL navigate to `UcgPostDetailScreen(postId)` and mark that notification read via `{ "ids": [id] }`.

#### Scenario: Inbox 列表行布局
- **WHEN** 用户打开互动消息 Inbox 且存在通知
- **THEN** 每行 SHALL 展示 actor 头像、昵称、最多 2 行 preview 及右侧方形帖子缩略图

#### Scenario: 全部已读
- **WHEN** 用户点击 Inbox 顶栏「全部已读」
- **THEN** App SHALL POST `{ "all": true }` 并刷新列表与未读计数

#### Scenario: Inbox 分页
- **WHEN** 用户滚动至 Inbox 列表底部且仍有下一页
- **THEN** App SHALL 请求下一页 `GET /notifications/comments` 并 append

#### Scenario: 点击 Inbox 条目进详情
- **WHEN** 用户点击某条互动消息
- **THEN** App SHALL 打开对应 `postId` 的 `UcgPostDetailScreen` 且 SHALL NOT 打开私信页

#### Scenario: @ 通知不打开私信
- **WHEN** 用户收到 `mention_in_comment` 通知并点击
- **THEN** App SHALL 打开帖子详情且 SHALL NOT 自动进入与 mentioner 的聊天页

### Requirement: Chat input dock SHALL use minimal flat styling and keyboard bridge

The 1:1 chat screen input area MUST use flat `UcgInputDock` wired through `keyboardInputBridgeController` with all `KeyboardOverlayConfig` flags false. The dock MUST include an inline emoji toggle on the input row. `onSend` on the dock send button SHALL send the message. The global overlay MUST NOT appear for chat.

聊天 dock 必须扁平样式、bridge attach 且四 config false；行内 emoji；发送由 dock 按钮执行；不得展示全局浮层。

#### Scenario: 聊天无全局浮层
- **WHEN** 已登录用户在聊天页聚焦消息输入
- **THEN** 全局 `KeyboardInputConfirmBarOverlay` SHALL NOT 可见
- **AND** 消息输入 dock SHALL 保持可编辑

#### Scenario: dock 发送消息
- **WHEN** 用户点击 dock「发送」且消息非空
- **THEN** App SHALL 执行现有发送逻辑

### Requirement: Conversation list rows SHALL use minimal surfaces

Conversation list items in 消息 Tab MUST NOT use glass card wrappers; they SHALL use flat list rows or light-surface dividers per `ucg-visual-system`.

消息列表会话行不得使用玻璃卡片包裹，应采用简约列表行或轻分割线样式。

#### Scenario: 消息列表无玻璃行卡
- **WHEN** 用户打开消息 Tab 浏览会话列表
- **THEN** 列表项 SHALL NOT 使用 `BackdropFilter` 玻璃行卡

### Requirement: Chat dock SHALL host inline emoji panel below input row

For `ucg.chat`, the client MUST render an emoji toggle on the dock row and an emoji panel directly below the dock. When the user opens emoji while the system keyboard is hidden and no prior keyboard inset was recorded, the panel MUST use a preset minimum height (`KeyboardOverlayMetrics.emojiPanelMinHeight`). When `lastKeyboardInset` is greater than zero, panel height SHOULD approximate that inset.

聊天须在 dock 行展示 emoji 切换，并在 dock 下方展示 emoji 面板；无键盘历史高度时使用预设最小高度。

#### Scenario: 无键盘时 emoji 面板预设高度
- **WHEN** 用户在聊天页未唤起系统键盘时点击 emoji 切换
- **THEN** 系统 SHALL 在 dock 正下方展示 emoji 面板
- **AND** 面板高度 SHALL 不小于 `emojiPanelMinHeight`（约 200 逻辑像素）

#### Scenario: emoji 面板在 dock 下方
- **WHEN** 用户在聊天页点击 dock emoji 切换且系统键盘已弹出
- **THEN** 系统 SHALL 收起系统软键盘
- **AND** SHALL 在 dock 正下方展示 emoji 面板
- **AND** binding SHALL 保持有效

#### Scenario: emoji 面板高度随键盘历史
- **WHEN** emoji 面板展开且 `lastKeyboardInset` 大于零
- **THEN** 面板高度 SHOULD 近似最近一次键盘 inset 高度

### Requirement: Chat media selection SHALL use top prefab strip before send

For `ucg.chat`, media picked via attach MUST appear as a pending attachment strip **immediately above the input dock** (same visual layer as the composer, below the message list). The client MUST display **local thumbnails** as soon as selection completes. The client MUST **NOT** start OSS upload or video normalize when selection completes. Upload and normalize MUST begin only when the user presses dock **send**; the client MUST NOT send media until send is pressed. When send is pressed, the send button MUST show an in-button loading indicator and the client MUST await upload completion before calling `sendChatMessage`. While a pending attachment exists and send is not in progress, the message input and attach control SHALL remain usable.

聊天 attach 所选媒体须出现在输入 dock 正上方；选完即本地缩略图；**选完不得** OSS upload 或视频 normalize；**仅** 用户点击 **发送** 时 upload/转码并 await，完成后 `sendChatMessage`。待发送条存在且未在发送时，输入框与 attach 须保持可用。

#### Scenario: 选图后 dock 上方本地预览

- **WHEN** 用户在聊天页通过 attach 选择图片或视频
- **THEN** UI SHALL 在输入 dock 正上方展示可删除的本地缩略预制
- **AND** SHALL NOT 在消息列表顶部展示待发送条
- **AND** SHALL NOT 阻塞至 upload 完成才展示预览
- **AND** App MUST NOT 在选入时启动 upload

#### Scenario: 选入后输入仍可用

- **WHEN** 用户已选待发送媒体但尚未点击发送
- **THEN** 消息输入框与 attach 按钮 SHALL 保持可用
- **AND** App SHALL NOT 在待发送条展示「后台 uploading」作为选入后的常态（发送 await 期间除外）

#### Scenario: 发送等待上传

- **WHEN** 用户点击 dock 发送且待发送媒体尚未 upload
- **THEN** 发送按钮内 SHALL 显示 `CircularProgressIndicator`
- **AND** App SHALL 执行 upload（含视频 normalize）完成后调用 `sendChatMessage`

#### Scenario: 发送携带已上传媒体

- **WHEN** 用户点击发送且 upload 已在本次发送 await 中成功完成
- **THEN** App SHALL 按现有逻辑提交 `imageKey` 或 `videoKey`

#### Scenario: 上传失败阻止发送

- **WHEN** 发送前 await upload 失败且重试仍失败
- **THEN** App SHALL 停止发送按钮 loading
- **AND** App SHALL 展示可读错误且不得发送该条消息

#### Scenario: 清除待发送未产生 OSS

- **WHEN** 用户选入待发送媒体后点击清除且尚未点击发送
- **THEN** App MUST NOT 已产生 OSS objectKey
- **AND** App SHALL NOT 需要调用 deleteMedia 清理该选入

### Requirement: Chat component lift SHALL anchor input dock region

When chat input is focused, component lift MUST anchor the dock region (including emoji panel when visible) above the keyboard.

聊天顶组件必须锚定 dock 区域（含 emoji 面板）。

#### Scenario: 键盘不遮挡 dock
- **WHEN** 用户在聊天页聚焦输入且系统键盘弹出
- **THEN** 消息输入 dock SHALL 完整可见且不被键盘遮挡

### Requirement: Chat message list SHALL sync scroll when input chrome resizes

When the chat message list viewport height changes because the input dock grows or shrinks (system keyboard inset, inline emoji panel, or dock bottom padding), the client MUST adjust list scroll so content remains readable.

When the user is scrolled near the latest messages (within a bottom threshold), the list MUST re-anchor to the latest message. When the user has scrolled up to read history, the list MUST compensate scroll offset by the viewport height delta so previously visible messages stay visible.

键盘/emoji 改变消息区可视高度时，消息列表必须同步滚动：贴底时跟到最新消息；看历史时按视口高度差补偿 offset，避免刚读到的消息被键盘挡住。

#### Scenario: 读历史时键盘弹出
- **WHEN** 用户向上滚动查看历史消息且聚焦输入框
- **AND** 系统键盘或 dock emoji 面板使消息列表可视高度减小
- **THEN** 消息列表 SHALL 增加 scroll offset（约等于可视高度减小量）
- **AND** 键盘弹出前可见的消息区域 SHOULD 仍保持可见

#### Scenario: 贴底时键盘弹出
- **WHEN** 用户已在最新消息附近（距底部不超过阈值）且聚焦输入框
- **AND** 输入 dock 因键盘或 emoji 面板变高
- **THEN** 消息列表 SHALL 滚动到底部以跟住最新消息

### Requirement: Chat pure media messages SHALL render without bubble background

For messages that contain image and/or video attachment(s) and **no non-empty text**, the client MUST render media without glass/card bubble background for both peer and self messages. Delivery status icon for self pure-media messages MAY appear adjacent to media without wrapping media in the primary gradient bubble.

纯图片或纯视频消息（无正文）必须不包文字气泡底色，自己与对方发送均适用。

#### Scenario: 纯图片无气泡
- **WHEN** 聊天消息仅含图片、无文字
- **THEN** UI SHALL 展示裸图片缩略图（可圆角）
- **AND** SHALL NOT 用 `UcgSurfaceCard` 或渐变玻璃气泡包裹媒体

#### Scenario: 纯视频无气泡
- **WHEN** 聊天消息仅含视频、无文字
- **THEN** UI SHALL 展示裸视频预览/播放器
- **AND** SHALL NOT 包裹文字气泡底色

#### Scenario: 自己纯媒体无气泡
- **WHEN** 当前用户发送纯媒体消息
- **THEN** UI SHALL 同样不包裹 primary 渐变气泡
- **AND** 送达状态图标 MAY 贴于媒体旁

#### Scenario: 图文混合
- **WHEN** 消息同时含媒体与非空文字
- **THEN** 媒体 SHALL 无气泡底色展示
- **AND** 文字部分 SHALL 保留现有文字气泡样式

### Requirement: Chat avatars SHALL navigate to user profile

In the 1:1 chat screen, tapping the peer avatar in the app bar title, tapping either message-row avatar (peer or self), MUST navigate to the corresponding user profile screen (`UcgUserProfileScreen` or owner profile equivalent).

聊天顶栏对方头像与消息行双方头像点击须进入对应用户主页。

#### Scenario: 点击对方消息行头像
- **WHEN** 用户点击对方消息旁头像
- **THEN** App SHALL 打开 `UcgUserProfileScreen(userId: peerId)`

#### Scenario: 点击自己消息行头像
- **WHEN** 用户点击自己消息旁头像
- **THEN** App SHALL 打开当前用户资料页（owner 模式或等价路由）

#### Scenario: 点击顶栏对方头像或昵称区
- **WHEN** 用户点击 AppBar 中对方头像或昵称区域
- **THEN** App SHALL 打开 `UcgUserProfileScreen(userId: peerId)`

#### Scenario: 顶栏自己聊天
- **WHEN** 会话为与自己聊天（peerId 等于当前用户）
- **THEN** 顶栏与消息行头像点击 SHALL 进入当前用户资料页

### Requirement: Chat input blur without confirm SHALL soft-sync draft

For `ucg.chat`, when the user taps outside the input/emoji region while the emoji panel is visible, the client MUST hide the emoji panel and system keyboard equivalent to dismissing input chrome, while preserving the draft text in the dock controller.

聊天在表情模式下点击输入区外部须收起 emoji 面板（等同收键盘），且须保留输入框草稿文本。

#### Scenario: 表情模式点外部收起
- **WHEN** 用户在聊天页 emoji 面板可见
- **AND** 用户在输入区与 emoji 面板之外点击
- **THEN** emoji 面板 SHALL 隐藏
- **AND** 输入框文本 SHALL 保留

#### Scenario: 表情模式点消息列表收起
- **WHEN** 用户在聊天页 emoji 面板可见且点击消息列表区域
- **THEN** emoji 面板 SHALL 隐藏
---

### Requirement: UCG chat WebSocket SHALL stay connected while logged in with bound wxId

The client MUST keep the UCG chat WebSocket `connectionDesired` true whenever the user is logged in with non-zero wxId (`isUcgWxAccountBound`), including while the user remains on feeding page 0 of `UcgHomeShell`. Transport MUST use the shared `ResilientWebSocketClient` with the same heartbeat, backoff, gave-up, token refresh, and lifecycle resume semantics as feeding history WebSocket. Individual screens such as `UcgChatScreen` MUST NOT be the sole owner of `connectionDesired`; connection lifecycle MUST be centralized in `ucgRepositoryProvider`.

已登录且 wxId 已绑定时，客户端必须保持 UCG 聊天 WebSocket 长连接（含停留喂养页）；`UcgChatScreen` 等页面不得作为唯一 desired 入口，须由 `ucgRepositoryProvider` 统一管理。

#### Scenario: 停留喂养页仍维持 WS

- **WHEN** 已登录用户打开 `/home` 且停留在 page 0（喂养 HomeScreen）
- **THEN** UCG 聊天 WebSocket SHALL 在 wxId 已绑定条件下尝试建连并保持 desired
- **AND** SHALL NOT 要求用户先滑入 UCG Shell

#### Scenario: 登出断开 WS

- **WHEN** 用户登出或 wxId 不再绑定
- **THEN** 客户端 SHALL 将 UCG 通道 `connectionDesired` 设为 false 并 tearDown

#### Scenario: 退出聊天页不断开全局 WS

- **WHEN** 用户从 `UcgChatScreen` pop 返回消息 Tab 或喂养页
- **THEN** UCG 聊天 WebSocket SHALL 保持 `connectionDesired` true（仍登录且 wx 已绑定）
- **AND** SHALL NOT 因聊天页 dispose 而 tearDown 全局连接

### Requirement: Chat send SHALL correlate optimistic rows via clientMsgId

The client MUST generate a single `clientMsgId` per outbound chat message, send it in the WebSocket `message` frame, store it on the optimistic local row, and parse `clientMsgId` from `message_delivered.message` and top-level `message_ack` / `audit_failed`. The chat list MUST upsert by `clientMsgId` instead of blindly appending server echoes.

每条外发聊天消息必须生成并发送唯一 `clientMsgId`，乐观行须携带该字段；收到 `message_delivered`/`message_ack`/`audit_failed` 时必须按 `clientMsgId` upsert，不得盲追加导致重复气泡。

#### Scenario: 发送后不出现重复气泡

- **WHEN** 用户发送一条文本消息且服务端推送 `message_delivered` 给发送方
- **THEN** 聊天列表 SHALL 仅展示一条该消息
- **AND** SHALL 用服务端 `message.id` 替换乐观行而保留同一列表位置

#### Scenario: message_ack 快速确认

- **WHEN** 发送方收到 `{"type":"message_ack","clientMsgId":"..."}`
- **THEN** 客户端 SHALL 将匹配 `clientMsgId` 的乐观行标为已确认（或等待 delivered 合并）
- **AND** SHALL NOT 插入第二条同内容消息

#### Scenario: audit_failed 标失败

- **WHEN** 发送方收到 `{"type":"audit_failed","clientMsgId":"..."}`
- **THEN** 客户端 SHALL 将匹配行标为失败或移除
- **AND** SHALL 向用户展示可读错误

#### Scenario: 重进聊天列表与服务端一致

- **WHEN** 用户发送消息后留在聊天页或重新进入同一会话
- **THEN** 列表行数 SHALL 与 `GET /conversations/{id}/messages` 一致
- **AND** SHALL NOT 出现仅本地存在的重复 `local-*` 行

### Requirement: New DM delivery SHALL trigger launcher badge push on server

When ucg-service (or gateway chat pipeline) successfully delivers a new direct message to a recipient, the server MUST invoke the launcher badge push hook: send a visible push to the recipient's registered devices with alert body derived from sender nickname (e.g.「{nickname}发来一条私信」) and `badge = ComputeTotalUnread(recipient_wx_id)`. v1 MUST send push even if the recipient has an active chat WebSocket. v1 MUST NOT collapse multiple messages in the same conversation.

新私信成功投递给收件人后，服务端必须触发可见启动器角标推送（含发送方昵称文案与绝对 badge）；v1 WS 在线仍推送；v1 不折叠同会话消息。

#### Scenario: 收到私信推送

- **WHEN** 用户 B 收到来自 A 的新私信且 B 已 register 推送设备
- **THEN** ucg-service SHALL 向 B 发送可见推送且 alert 含 A 昵称
- **AND** `badge` SHALL 为 B 的 `totalUnread`

#### Scenario: 会话已读后发静默角标

- **WHEN** 用户打开聊天或标记会话已读导致会话 unread 减少
- **THEN** ucg-service SHALL 发送静默 badge 推送至新 `totalUnread`

#### Scenario: 在线 WS 仍发推送

- **WHEN** B 的 UCG chat WebSocket 已连接且 `message_delivered` 已下发
- **THEN** 服务端 SHALL 仍发送启动器角标推送

### Requirement: Client SHALL align in-app unread with server on resume after push

The Flutter client MUST continue to sync `ucgUnreadCountProvider` via WebSocket events and HTTP (`syncUnreadFromWs`, conversation list refresh) on `AppLifecycleState.resumed`. In-app unread indicators (message tab, enter-square tab) MUST use the same OR semantics as server `totalUnread` (conversation unread sum + notification unread). Push callbacks MUST NOT be the sole source of in-app badge state.

客户端 resume 时必须继续经 WS/HTTP 校准应用内未读；语义须与服务端 totalUnread 一致；不得仅依赖推送回调更新应用内状态。

#### Scenario: resume 后 HTTP 校准

- **WHEN** 用户从后台恢复 App（含点击推送冷启动）
- **THEN** App SHALL 触发 `syncUnreadFromWs` 或等价 HTTP 拉取
- **AND** `ucgUnreadCountProvider` SHALL 与会话未读加互动未读 OR 逻辑一致

#### Scenario: 杀进程后角标由推送更新

- **WHEN** App 进程已被杀死且用户收到新私信推送
- **THEN** 系统启动器角标 SHALL 显示推送 payload 中的 `badge` 数字
- **AND** 用户打开 App 后应用内未读 SHALL 经 HTTP/WS 与角标对齐

### Requirement: 聊天消息气泡下方 SHALL 展示 formatHistoryInstant 发送时间

Each message row in `UcgChatScreen` SHALL display a muted timestamp label directly below the message bubble (text, image, video, or combined), aligned with the bubble column (start for peer messages, end for own messages). The label MUST be computed exclusively via `formatHistoryInstant(message.createdAt.toLocal(), DateTime.now())` from `history_line_format.dart`. The client MUST NOT use `DateFormat`, `formatHistoryRelativeAgo`, or chat-specific duplicate formatters for this label.

1:1 聊天页每条消息气泡正下方必须以小号弱化文字展示发送时间；文案必须且仅能调用 `formatHistoryInstant(createdAt.toLocal(), DateTime.now())`；不得使用 `DateFormat`、`formatHistoryRelativeAgo` 或聊天专用重复实现。

#### Scenario: 今日消息显示时分

- **WHEN** 用户查看 `createdAt` 落在本地「今天」的消息
- **THEN** 气泡下方 SHALL 显示 `formatHistoryInstant` 的今日格式（`HH:mm`，24 小时制、两位补零）
- **AND** 时间文字 MUST 位于气泡下方且与气泡同侧对齐

#### Scenario: 昨日消息显示昨天前缀

- **WHEN** 用户查看 `createdAt` 落在本地「昨天」的消息
- **THEN** 气泡下方 SHALL 显示 `昨天HH:mm` 格式（与 `formatHistoryInstant` 一致，无额外空格）

#### Scenario: 同年更早日期

- **WHEN** 用户查看 `createdAt` 与当前同年且早于昨天的消息
- **THEN** 气泡下方 SHALL 显示 `M月D日 HH:mm` 格式（与 `formatHistoryInstant` 一致）

#### Scenario: 跨年消息

- **WHEN** 用户查看 `createdAt` 年份早于当前本地年的消息
- **THEN** 气泡下方 SHALL 显示 `Y年M月D日 HH:mm` 格式

#### Scenario: 己方消息含发送状态

- **WHEN** 用户查看自己发送的消息（含 pending / delivered / failed 状态图标）
- **THEN** 时间标签 SHALL 位于气泡与状态图标整体下方并右对齐
- **AND** SHALL NOT 挤占状态图标与气泡同一行

#### Scenario: 纯媒体与图文混排

- **WHEN** 消息仅含图片或视频，或同时含媒体与文字
- **THEN** 时间标签 SHALL 位于该条消息整块内容（媒体 + 文字）的最下方
- **AND** 仍 MUST 使用 `formatHistoryInstant`

#### Scenario: 会话列表时间不受影响

- **WHEN** 用户在消息 Tab 查看会话列表 `lastMessageAt`
- **THEN** 列表行时间展示 MUST 保持既有 `DateFormat('MM-dd HH:mm')` 行为
- **AND** MUST NOT 改为 `formatHistoryInstant`

### Requirement: 消息 Tab 手动刷新 MUST NOT 重复请求首屏数据
The messages tab manual refresh actions (retry button and pull-to-refresh) SHALL fetch the conversation first page and comment-notification first page at most once each per user action.

用户在消息 Tab 点击「重试」或下拉刷新时，系统对 `GET /conversations?page=1` 与 `GET /notifications/comments?page=1`（或等价首屏接口）各 MUST 最多发起 **1 次** HTTP 请求；不得因 provider bump、Shell 监听或本地加载叠加导致同接口短时间重复请求。

#### Scenario: 错误页点击重试仅一轮请求
- **WHEN** 消息 Tab 处于加载失败错误态且用户点击「重试」
- **THEN** 客户端 MUST 各发起至多 1 次会话列表首屏请求与 1 次互动通知首屏请求
- **AND** MUST NOT 因 `bumpUcgNotificationsRefresh` 或 Shell 未读同步而额外重复相同接口

#### Scenario: 下拉刷新仅一轮请求
- **WHEN** 用户在消息 Tab 已加载列表上触发下拉刷新
- **THEN** 行为 MUST 与「重试」一致：每个首屏接口至多 1 次请求

#### Scenario: 刷新后未读角标仍正确
- **WHEN** 手动刷新成功完成
- **THEN** Shell 底部「消息」未读红点 MUST 仍反映会话未读与互动 `unreadCount` 的 OR 逻辑

### Requirement: Chat local video attachment upload SHALL use ucgUploadLocalVideo

When `AppEnv.ucgVideoUploadEnabled` is `true` and the user sends a chat message with a locally picked video, the client MUST upload media through `ucgUploadLocalVideo` before posting the message with `videoKey`. Chat MUST NOT upload unprepared raw video bytes through any path other than `ucgUploadLocalVideo`. When `ucgVideoUploadEnabled` is `false`, the chat composer MUST NOT offer a local video pick action; existing messages with `videoKey` MUST remain playable.

当 `ucgVideoUploadEnabled` 为 true 且用户发送本地视频时，MUST 经 `ucgUploadLocalVideo`（v1）上传后再发 `videoKey`。为 false 时 MUST NOT 提供本地视频附件入口；已有 `videoKey` 消息 MUST 仍可播放。

#### Scenario: Chat pick then send uses v1 gate

- **WHEN** 用户在聊天中选择本地视频并发送且上传开关为 true
- **THEN** Client SHALL 调用 `ucgUploadLocalVideo` 获取 objectKey
- **AND** MUST 使用 `transform_version` `v1`

#### Scenario: Upload disabled hides video attach

- **WHEN** `ucgVideoUploadEnabled` 为 false 且用户打开聊天附件菜单
- **THEN** UI MUST NOT 展示「视频」选项
- **AND** MUST NOT 调用 `ucgUploadLocalVideo`

#### Scenario: Existing chat video still plays when upload disabled

- **WHEN** 聊天消息已含服务端 `videoKey` 且上传开关为 false
- **THEN** Client MUST 仍展示并可播放该视频气泡

### Requirement: UCG WebSocket application events SHALL drive global unread resync

When the shared UCG chat WebSocket receives inbound chat message frames (`message`, `message_delivered`, `chat_message`) where the message is not from the current user (`!isMine`), or receives `comment_notification`, the client MUST increment `ucgUnreadCountProvider` locally by one immediately. The client MUST NOT require a synchronous HTTP unread fetch before updating in-app badges for these live events. Absolute unread authority MUST remain HTTP calibration (`syncUcgUnreadFromServer`): it MUST run once per session as a baseline when UCG WebSocket first becomes ready after login, and MUST overwrite local counts on app resume, login transition, after marking conversations or notifications read, when the user opens the 消息 tab, and when the user pull-to-refreshes the messages list. After a successful `markConversationRead`, the client MUST trigger HTTP overwrite even if a prior overwrite already ran in the same chat screen visit.

UCG WebSocket 收到他人私信或 `comment_notification` 时须立即本地 +1；绝对值以 HTTP 为准。本会话首次 WS ready 须 HTTP baseline；resume、登录切换、已读、**进入消息 Tab**、**消息列表下拉刷新** 后须 HTTP 覆盖。同一聊天页多次已读成功后仍须能再次 HTTP 覆盖，不得因「只清一次」长期虚高。

#### Scenario: 他人私信 WS 乐观 +1

- **WHEN** WS 推送 `message_delivered` 且 `senderWxId` 不等于当前登录 wxId
- **THEN** `ucgUnreadCountProvider` SHALL 立即加 1
- **AND** SHALL NOT 阻塞于 `GET /conversations` 完成

#### Scenario: 互动通知 WS 乐观 +1

- **WHEN** WS 推送 `comment_notification`
- **THEN** `ucgUnreadCountProvider` SHALL 立即加 1

#### Scenario: 本人消息不递增

- **WHEN** WS 推送当前用户自己发送的消息确认
- **THEN** 客户端 SHALL NOT 对 `ucgUnreadCountProvider` 做乐观递增

#### Scenario: WS 首次 ready baseline

- **WHEN** 已登录 wx 已绑定且本会话 UCG WebSocket 首次 `ready`
- **THEN** 客户端 SHALL 调用 `syncUcgUnreadFromServer` 一次作为 baseline
- **AND** SHALL NOT 将喂养 Home `_init` 作为 baseline 触发点

#### Scenario: WS 重连不重复 baseline

- **WHEN** 同一会话内 WebSocket 断线重连并再次 ready
- **AND** baseline 已在本会话执行过
- **THEN** 客户端 SHALL NOT 因 ready 再次 baseline HTTP

#### Scenario: 标记已读后 HTTP 覆盖

- **WHEN** 用户打开聊天并 `markConversationRead` 成功
- **THEN** 客户端 SHALL 通过 HTTP 校准更新 `ucgUnreadCountProvider` 以反映已读
- **AND** SHALL NOT 长期保留因乐观 +1 产生的虚高未读

#### Scenario: 同一聊天内再次已读仍覆盖

- **WHEN** 用户在同一 `UcgChatScreen` 访问中再次因新消息成功 `markConversationRead`
- **THEN** 客户端 SHALL 再次触发 HTTP 校准覆盖全局未读
- **AND** MUST NOT 因首次已读标志而跳过后续覆盖

#### Scenario: 消息 Tab 下拉刷新覆盖全局未读

- **WHEN** 用户在消息 Tab 下拉刷新且会话列表与互动首屏均显示无未读
- **THEN** 成功的 HTTP 校准 MUST 将 `ucgUnreadCountProvider` 写为 0（在服务端权威为 0 时）
- **AND** 消息 Tab 红点、悬浮球红点与桌面角标 MUST 随之清除

#### Scenario: 进入消息 Tab 校准

- **WHEN** 用户切换到消息 Tab 且 UCG 主壳会话已激活
- **THEN** 客户端 SHALL 触发 HTTP 未读校准（可与列表刷新合并，但 MUST 写入 `ucgUnreadCountProvider`）

#### Scenario: resume 校准覆盖乐观值

- **WHEN** App 从后台 resume 且 UCG 主壳会话已激活
- **THEN** 客户端 SHALL HTTP 校准未读并覆盖 `ucgUnreadCountProvider`

### Requirement: Messages tab SHALL refresh conversation state on WebSocket while mounted

While `UcgMessagesTab` is mounted, the client MUST subscribe to UCG repository WebSocket streams for inbound messages and comment notifications and refresh the conversation list and/or unread badge so that returning from `UcgChatScreen` does not require re-entering UCG module to see updates.

`UcgMessagesTab` 挂载期间必须订阅 UCG WS 事件并刷新会话列表/未读，使用户从聊天页返回后仍能看到最新未读，无需再次进入 UCG 模块。

#### Scenario: 退出聊天后会话列表更新

- **WHEN** 用户在消息 Tab 打开聊天页后返回，且期间收到新私信 WS 推送
- **THEN** 会话列表 SHALL 反映最新预览与未读数
- **AND** SHALL NOT 依赖用户再次进入 UCG Shell 才刷新

#### Scenario: 订阅在 Tab dispose 时释放

- **WHEN** `UcgMessagesTab` dispose
- **THEN** WS 流订阅 SHALL 取消
- **AND** SHALL NOT 影响全局 UCG WebSocket 连接 desired 状态
---

### Requirement: 消息 Tab 主列表 refresh MUST 保持可见并增量更新

When the user pull-to-refreshes the messages tab main list, when WebSocket events trigger a conversation list reload while the tab is mounted, or when returning from `UcgChatScreen` triggers a reload, the client MUST keep the existing list visible (including the interaction system row) and MUST merge the fetched first-page conversations into the displayed list by `conversation.id` rather than replacing the entire body with a full-screen loading indicator. The client MUST NOT set `_convLoading`-style initial-load flags for these refresh paths. This requirement applies to the messages tab main list only and MUST NOT require incremental refresh inside `UcgInteractionInboxScreen`.

用户在消息 Tab **主列表**下拉 refresh、WS 触发会话 reload、或从聊天页返回触发 reload 时，客户端 **MUST** 保持列表现状可见（含互动系统行），并按 `conversation.id` **增量 merge** 首屏会话数据；**MUST NOT** 用全屏 loading 替换整个 body；**MUST NOT** 对这些路径使用首屏 `_convLoading` 语义。本 Requirement 不涵盖 `UcgInteractionInboxScreen`。

#### Scenario: 下拉 refresh 列表不闪灭

- **WHEN** 用户于已展示会话的主列表上触发下拉 refresh
- **THEN** 客户端 MUST NOT 将 body 替换为仅含 `CircularProgressIndicator` 的全屏占位
- **AND** 会话 tile MUST 保持可见直至新数据 merge 完成

#### Scenario: 按 id 增量 merge 会话

- **WHEN** refresh 返回的首页会话与当前列表存在相同 `id`
- **THEN** 客户端 MUST 更新该会话的 preview、未读、pinned、peer 展示等字段
- **AND** MUST 按服务端顺序调整列表顺序
- **AND** MUST NOT 无差别丢弃未变化 tile 的 widget 状态（应使用 stable `Key(conversation.id)`）

#### Scenario: 互动行 unread 刷新不触发全页 loading

- **WHEN** 下拉 refresh 同时刷新互动通知 unreadCount
- **THEN** 互动系统行 MAY 更新角标数字
- **AND** MUST NOT 因 `ucgCommentNotificationsProvider` 进入 loading 而隐藏整个会话列表

#### Scenario: 首屏仍可使用全屏 loading

- **WHEN** 用户首次进入消息 Tab 且本地尚无会话数据
- **THEN** 客户端 MAY 展示全屏 loading 直至首屏数据返回

#### Scenario: 与手动刷新单轮请求并存

- **WHEN** 用户触发消息 Tab 手动 refresh
- **THEN** 行为 MUST 仍满足「消息 Tab 手动刷新 MUST NOT 重复请求首屏数据」
- **AND** MUST 同时满足本 Requirement 的可见性与增量 merge 语义

#### Scenario: WS 挂载刷新不闪动

- **WHEN** `UcgMessagesTab` 挂载期间 WS 推送触发会话 reload
- **THEN** 客户端 MUST 使用增量 merge 路径
- **AND** MUST NOT 触发全屏 loading 替换
---
---
---
---

### Requirement: Messages tab visible unread SHALL drive shell badges

When the messages tab successfully refreshes or reloads its visible conversation list and interaction unread, the client MUST set `ucgUnreadCountProvider` to the sum of visible conversation `unreadCount` values plus the interaction system row `unreadCount`. If that sum is zero, message-tab and square-ball unread indicators MUST clear. This visible-list overwrite MUST run after optional HTTP sync on pull-to-refresh so list parity wins over stale optimistic or failed sync values.

消息 Tab 成功刷新/重载可见会话与互动未读后，**必须**用「可见会话 unread 之和 + 互动 unreadCount」写入 `ucgUnreadCountProvider`；合计为 0 时消息 Tab 与悬浮球角标 **必须** 熄灭。下拉刷新时该覆盖 **必须** 在可选 HTTP sync 之后执行，以保证列表所见优先于虚高乐观值或失败 sync。

#### Scenario: 列表无未读则角标必灭

- **WHEN** 用户下拉刷新消息 Tab 后，各会话行 unread 均为 0 且互动消息行无未读数字
- **THEN** `ucgUnreadCountProvider` MUST 为 0
- **AND** 底部「消息」红点与广场悬浮球红点 MUST 消失

#### Scenario: 离开聊天后列表对齐角标

- **WHEN** 用户从聊天页返回消息 Tab 且首屏会话已重载为无未读、互动亦无未读
- **THEN** 客户端 MUST 按可见列表将全局未读写为 0
- **AND** MUST NOT 因先前 WS 乐观 +1 残留而保持红点
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-compose-ai-polish -->

### Requirement: Compose AI polish action SHALL be visible only with images

The compose screen MUST render an「AI润笔」control whenever at least one image slot exists and no video is selected. The control MUST remain visible during background upload. The control MUST be hidden in text-only entry mode and when a video slot is present.

「AI润笔」须在「有图片且无视频」时显示，后台上传期间不得隐藏。

#### Scenario: 有图显示按钮
- **WHEN** compose 页至少有一张图片（含仅本地预览未上传）
- **THEN** UI SHALL 显示「AI润笔」

#### Scenario: 上传中仍显示
- **WHEN** 图片仍在后台上传
- **THEN** UI SHALL 仍显示「AI润笔」

#### Scenario: 视频模式隐藏
- **WHEN** compose 页含视频 slot
- **THEN** UI SHALL NOT 显示「AI润笔」

### Requirement: AI polish SHALL send CDN URLs derived from uploaded image keys

The client MUST call `POST /ucg/app/api/posts/polish` with `imageKeys` currently selected in compose order and optional current body `text`. The server MUST convert keys to CDN URLs via fixed CDN base (`ucg-media-cdn` helper) before DashScope Qwen vision invocation using OpenAI-compatible multimodal messages (`image_url` parts first, then `text` part; no separate system role).

润笔请求须提交 compose 内 imageKeys 顺序与可选正文；服务端须将 key 转为 CDN URL 再调用 DashScope Qwen vision（OpenAI 兼容多模态格式；先图后文）。

#### Scenario: 请求含 keys 与正文
- **WHEN** 用户点击「AI润笔」
- **THEN** Client SHALL POST imageKeys 与当前正文 text

#### Scenario: 服务端 vision 输入
- **WHEN** `go_ai_talk/internal/services/ucg/compose_ai.go` 处理 polish 请求
- **THEN** vision 调用 SHALL 使用 `BuildCdnURL` 生成的公网 CDN URL 列表（非 raw objectKey）
- **AND** 请求体 messages user content SHALL 为 multimodal array（`type: image_url` 在前，`type: text` 在后）
- **AND** 默认 text 文案 SHALL 为「作为宝宝家长，你正在发朋友圈，选择了这些图，说点什么吧。」（有草稿时附带草稿上下文）

### Requirement: AI polish result SHALL update compose body text

On user tap, the client MUST show in-button loading on the「AI润笔」control, await all image uploads to complete, then call `POST /ucg/app/api/posts/polish` with uploaded `imageKeys` in compose order. Upload wait and polish request MUST share the same button loading state without separate progress UI. On success, replace body text with `polishedText`.

点击润笔须在按钮内转圈，先等待全部图片上传完成再调 polish API；上传等待与润笔请求共用同一 loading。

#### Scenario: 润笔前等待上传
- **WHEN** 用户点击「AI润笔」且存在未完成上传的图片
- **THEN** 「AI润笔」按钮内 SHALL 显示 loading
- **AND** App SHALL await 全部图片上传完成后才发起 polish 请求

#### Scenario: 成功更新正文
- **WHEN** polish API 返回 polishedText
- **THEN** compose 正文 SHALL 更新为该文本

#### Scenario: 请求中禁用重复点击
- **WHEN** 润笔 loading 进行中（含等待上传）
- **THEN** 「AI润笔」按钮 SHALL 禁用重复点击

#### Scenario: API 失败提示
- **WHEN** polish API 返回错误
- **THEN** App SHALL 展示可读错误且保留用户原正文

### Requirement: Server polish SHALL respect max_images_per_request from ucg_ai_config

The polish handler MUST truncate or reject imageKeys count exceeding `ucg_ai_config.max_images_per_request`. Vision model name MUST come from `ucg_ai_config.vision_model`.

服务端须 enforce max_images_per_request；须使用配置的 vision_model。

#### Scenario: 截断或拒绝超限
- **WHEN** 请求 imageKeys 数量大于 max_images_per_request
- **THEN** 服务 SHALL 返回 400 或仅处理前 N 张（实现须与 API 契约一致；本变更默认 400 拒绝）

#### Scenario: 使用配置模型
- **WHEN** 执行 DashScope Qwen vision 调用
- **THEN** 服务 SHALL 使用 ucg_ai_config.vision_model
---
---
---
---
---

### Requirement: Compose polish MUST NOT show quota remaining or degraded toast

The compose screen MUST NOT display polish AI monthly remaining quota UI (`AiQuotaRemainingHint` or equivalent). On polish success or failure, the client MUST NOT toast「本月润笔额度已用完，已降速」or equivalent quota-degraded copy. 发布页 **不得** 展示润笔额度剩余；**不得** 因 `quotaDegraded` 弹出额度/降速 toast（客户端先行）。

#### Scenario: 无润笔额度 hint

- **WHEN** 用户打开 compose 且「AI润笔」可见
- **THEN** UI MUST NOT 渲染润笔额度剩余提示

#### Scenario: 润笔成功无降速 toast

- **WHEN** polish API 返回成功（无论 `quotaDegraded` 字段真假）
- **THEN** 客户端 MUST NOT 展示「额度已用完，已降速」类 toast
- **AND** 仍 MUST 按既有规则更新正文为 `polishedText`（成功时）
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

<!-- migrated-from: ucg-compose-post -->

### Requirement: Compose SHALL support text with image or video limits

The compose screen for **`type=moment`** SHALL retain existing behavior: (a) text + up to 9 images, OR (b) text + 1 video with max duration 15 seconds and max size 20MB. **Debate compose** is a separate screen without media per ADDED requirement above. User MUST NOT submit both multi-image set and video in one moment post.

**moment** 发帖保留图文/视频规则；**debate** 发帖走独立无媒体流程。

#### Scenario: moment 超过 9 张图片

- **WHEN** 用户在 moment compose 尝试选择第 10 张图片

- **THEN** App SHALL 阻止并提示上限 9 张

#### Scenario: 辩论 compose 无九宫格

- **WHEN** 用户打开辩论 compose

- **THEN** App MUST NOT 展示图片九宫格或视频预览

### Requirement: Compose SHALL persist and restore local drafts

The app SHALL save compose draft locally (text, selected objectKeys, media type) to SharedPreferences only via explicit user actions: exit dialog「保存草稿」、keyboard confirm bar「确定」on compose body, or successful publish clearing draft. The app MUST NOT auto-save draft in `dispose()`. On re-entry with existing draft, short-tap「+」SHALL skip the entry bottom sheet and open compose in full edit mode with draft restored. Long-press「+」SHALL open text-only compose mode (hide new media picker UI; existing draft media MAY display read-only with remove allowed).

客户端必须将草稿（正文、objectKeys、媒体类型）写入 SharedPreferences，且仅通过显式「保存草稿」、正文确认条「确定」或发布成功清除；不得在 `dispose()` 自动保存。有草稿时短按「+」须跳过入口 sheet 并恢复草稿；长按「+」须进入纯文字模式。

#### Scenario: 显式保存草稿
- **WHEN** 用户在有内容的 compose 页点击关闭且选择「保存草稿」
- **THEN** App SHALL 将当前正文与 media keys 写入 SharedPreferences
- **AND** OSS objectKey SHALL 保留

#### Scenario: 放弃草稿
- **WHEN** 用户在有内容的 compose 页选择「放弃」
- **THEN** App SHALL 清除 SharedPreferences 草稿
- **AND** App SHALL 调用 media delete API 清理本会话孤儿 OSS（服务端跳过已发帖引用）

#### Scenario: 空内容直接退出
- **WHEN** 用户关闭 compose 且 trim 后正文为空且无图片且无视频
- **THEN** App SHALL 直接退出，不展示对话框

#### Scenario: 有草稿短按加号
- **WHEN** 本地存在非空 compose 草稿且用户短按底部「+」
- **THEN** App SHALL 直接进入 compose 并恢复草稿
- **AND** App SHALL NOT 展示媒体来源 bottom sheet

#### Scenario: 长按纯文字模式
- **WHEN** 用户长按底部「+」
- **THEN** App SHALL 打开 compose 且隐藏新媒体选择 UI
- **AND** 若存在草稿则 SHALL 恢复正文；草稿内已有媒体可只读展示或移除，但不得新增媒体

#### Scenario: dispose 不自动保存
- **WHEN** compose 页面 widget 被 dispose（含系统杀进程前正常 dispose 路径）
- **THEN** App MUST NOT 写入 SharedPreferences 草稿

#### Scenario: 键盘确认条确定仍保存
- **WHEN** 用户在 `ucg.compose.body` 场景点击确认条「确定」
- **THEN** App SHALL 执行本地草稿持久化（与 `ucg-keyboard-input-enhancements` 一致）

#### Scenario: 失焦未确定不写本地草稿
- **WHEN** 用户在发布页编辑正文但未点「确定」即失焦
- **THEN** App SHALL soft-sync 至 controller
- **AND** App MUST NOT 触发 SharedPreferences 草稿持久化

### Requirement: Posting SHALL require login

Submitting a post MUST require logged-in session; unauthenticated users SHALL be redirected to login.

未登录用户发布帖子必须跳转登录。

#### Scenario: 未登录发帖
- **WHEN** 未登录用户尝试发布
- **THEN** App SHALL 跳转登录页

### Requirement: Authors SHALL delete own posts from 我的动态

`DELETE /ucg/app/api/posts/{id}` SHALL remove the author's post. 我的动态 list SHALL NOT offer inline swipe delete; delete SHALL be available from post detail screen with confirmation; success SHALL refresh the list.

#### Scenario: 删除我的动态
- **WHEN** 作者在「我的动态」详情页点击右上角删除并确认
- **THEN** App SHALL 调用 `DELETE /posts/{id}`、返回列表并刷新

### Requirement: CreatePost SHALL snapshot ip_location server-side

`POST /posts` SHALL NOT accept client `ipLocation`. ucg-service SHALL resolve `X-Internal-Client-IP` at create time and persist `ucg_post.ip_location` as an immutable snapshot for feed display.

#### Scenario: 发帖属地服务端快照
- **WHEN** 用户发帖且网关注入有效客户端 IP
- **THEN** 新帖 `ipLocation` SHALL 由服务端写入，请求 body SHALL NOT 含 `ipLocation`

### Requirement: createPost and presign SHALL use ucg-service canonical request fields

Posting flow MUST call `POST /ucg/app/api/media/presign` with field names expected by ucg-service, then `POST /ucg/app/api/posts` with body field `content` for text (plus `imageKeys` / `videoKey` as applicable). Response post `status` MUST be parsed as integer or string per `ucg-api-contract`.

#### Scenario: presign 后发帖
- **WHEN** 用户选择图片并完成 presign 上传
- **THEN** `POST /posts` body SHALL 含 `content` 与 `imageKeys`，且 SHALL NOT 仅发送非 canonical 字段名导致 4xx

#### Scenario: 超大媒体自动压缩
- **WHEN** 用户选择的图片或视频超过客户端目标大小（图片 10MB / 视频 20MB）
- **THEN** App SHALL 在后台压缩至服务端可接受范围（硬上限 25MB）后再上传，且 SHALL NOT 因原始文件过大直接失败（Web 视频除外：无压缩能力时提示用户选择更小文件）

#### Scenario: 审核中状态展示
- **WHEN** 发帖成功且 API 返回 `status: 1`（pending）
- **THEN** 我的动态 SHALL 展示审核中状态文案

#### Scenario: 审核状态水平角标
- **WHEN** 作者在「我的动态」查看 pending 或 rejected 帖子
- **THEN** 时间轴右列顶部 SHALL 展示 **水平** 半透明角标（pending / rejected 分态底色与描边），文案分别为「审核中」「已下架」
- **AND** SHALL NOT 使用对角线/旋转角旗叠于卡片左上角

#### Scenario: 我的动态朋友圈式时间轴
- **WHEN** 作者在「我的动态」Tab 浏览已发帖子列表
- **THEN** 每条帖子 SHALL 以双列行展示：左列中文月份与大号日期（**不**展示 IP 属地）；右列正文与媒体（九宫格/视频/单图复用广场组件）
- **AND** 同一自然日内仅列表中该日**首条**帖子左列展示月/日，同日后续帖子左列 SHALL 留空（不重复日期）
- **AND** 每条帖子正文/媒体下方 SHALL 展示当日时刻（`HH:mm` 24 小时制）
- **AND** SHALL NOT 展示头像行、per-post 玻璃 Feed 卡片样式或 per-post 背景色
- **AND** 相邻帖子间 SHALL 以 1px 极低对比度灰色（opacity 约 0.18）分割线分隔，且分割线仅覆盖右列内容区（不跨越左列日期列）

#### Scenario: 我的动态详情页
- **WHEN** 作者点击「我的动态」时间轴某条帖子
- **THEN** App SHALL 打开详情页（AppBar 标题「详情」），正文区复用 `UcgFeedCard` 完整样式（头像、正文、媒体、点赞、评论）
- **AND** pending/rejected 帖子 SHALL 在详情页展示水平审核角标
- **WHEN** 用户在详情页点击右上角删除并确认
- **THEN** App SHALL 调用 `DELETE /posts/{id}`、返回列表并刷新

#### Scenario: 我的动态下拉刷新
- **WHEN** 作者在「我的动态」Tab 下拉列表（含内容不足一屏、Web 与移动端）
- **THEN** App SHALL 通过 `RefreshIndicator` 包裹 `CustomScrollView`（`AlwaysScrollableScrollPhysics`）可靠触发下拉手势
- **AND** `TabBarView` SHALL 使用 `NeverScrollableScrollPhysics` 避免横向滑动手势抢占纵向下拉
- **AND** 刷新 SHALL 调用 `ref.refresh(ucgMyPostsProvider.future)` 并保留已有列表直至新数据返回（`skipLoadingOnReload`）

#### Scenario: 违规下架原因
- **WHEN** rejected 帖子含 `rejectReason`
- **THEN** 角标 SHALL 展示「已下架」，原因文案 SHALL 展示于头像行下方正文区

### Requirement: Compose screen SHALL use minimal surface sections

The compose screen form sections (text, media preview, action chips) MUST use a single `HistoryEditGlassPanel` (feeding-module glass morphism) wrapping body text, 9-grid media, and AI polish action together. The compose screen MUST NOT use separate `UcgSurfaceCard` wrappers for these sections. Drag-to-delete overlay at screen bottom MAY remain non-glass (WeChat-style red bar).

发布页正文、九宫格与 AI润笔须包在同一块喂养风格 `HistoryEditGlassPanel` 内，不得再用分散的 `UcgSurfaceCard`。底部拖拽删除条可保持微信红条非玻璃样式。

#### Scenario: 单块玻璃编辑区
- **WHEN** 用户打开发布页
- **THEN** 正文、九宫格与 AI润笔（若可见）SHALL 位于同一块 `HistoryEditGlassPanel` 内
- **AND** App SHALL NOT 为上述区域分别使用 `UcgSurfaceCard`

#### Scenario: 九宫格玻璃圆角
- **WHEN** 发布页展示图片缩略图格
- **THEN** 每个图片 cell SHALL 使用约 12–14px 圆角与玻璃语言轻描边（非 2px 微信直角）

### Requirement: Compose text input SHALL use keyboard bridge

The compose body `TextField` MUST remain implemented via `ManagedKeyboardTextField` with `scene: ucg.compose.body` and `resizeToAvoidBottomInset: false`. Glass styling MUST NOT break keyboard confirm bar attachment. Placeholder SHOULD use copy such as「这一刻的想法…」.

正文须继续使用 `ManagedKeyboardTextField` 与键盘确认条；玻璃样式不得破坏 bridge；占位符建议「这一刻的想法…」。

#### Scenario: 玻璃内键盘确认条
- **WHEN** 用户在 glass panel 内聚焦正文
- **THEN** 键盘顶部 SHALL 仍显示确认条
- **AND** 页面主体 SHALL NOT 因键盘整体上移

### Requirement: Compose body input SHALL support emoji and newline via confirm bar

The compose body input (`scene: ucg.compose.body`) MUST support Unicode emoji insertion and newline insertion through the keyboard-top confirm bar. The compose form MUST NOT add inline emoji buttons beside the body field.

发布正文输入必须经键盘顶部确认条支持 emoji 与换行；发布表单不得在正文字段旁增加 inline emoji 按钮。

#### Scenario: 发布正文插入 emoji
- **WHEN** 用户在发布页聚焦正文并通过确认条表情面板插入 emoji
- **THEN** 正文 controller 与 draft SHALL 更新
- **AND** 点击「确定」 SHALL 执行既有草稿保存与 unfocus 逻辑

#### Scenario: 发布正文长按换行
- **WHEN** 用户在 `ucg.compose.body` 场景长按确认条草稿并选择「换行」
- **THEN** 系统 SHALL 在正文当前选区插入换行符

### Requirement: Compose blur without confirm SHALL soft-sync without local draft persistence

When the compose body input loses focus without confirm bar「确定」, the client MUST soft-sync `draftText` to the body controller, MUST NOT invoke compose `onConfirm`, and MUST NOT write to the local compose draft file. Navigating away from the compose screen MAY discard in-field text per existing product rules.

发布正文在未点「确定」而失焦时，必须 soft-sync draft 至 controller，不得调用 `onConfirm`，不得写入本地草稿文件；离开发布页时可按既有规则丢弃页内未确认文本。

#### Scenario: 失焦不写本地草稿
- **WHEN** 用户在发布页编辑正文但未点「确定」即失焦
- **THEN** 正文输入框 SHALL 显示当前 draft 文本
- **AND** App SHALL NOT 触发本地草稿文件持久化

#### Scenario: 确定仍保存草稿
- **WHEN** 用户在发布正文场景点击确认条「确定」
- **THEN** App SHALL 回填文本、执行本地草稿持久化，并收起键盘（与变更前行为一致）

### Requirement: Compose page SHALL have body-only input without title field

The compose screen MUST provide a single editable body text field inside the glass panel. The compose screen MUST NOT include a separate title field.

发布页仅在 glass panel 内提供正文输入，不得有独立标题字段。

#### Scenario: 无标题输入框
- **WHEN** 用户打开发布页
- **THEN** UI SHALL 仅展示正文输入，无标题输入框

### Requirement: Compose exit dialog SHALL offer three explicit actions when content exists

When the user attempts to close compose with non-empty content, the app MUST show a dialog with exactly three actions: save draft (保存草稿), discard (放弃), and cancel (取消). Cancel MUST keep the user on compose.

有内容时关闭发布页必须展示「保存草稿 / 放弃 / 取消」三选项；取消须留在当前页。

#### Scenario: 取消关闭
- **WHEN** 用户在有内容时选择「取消」
- **THEN** App SHALL 关闭对话框且保持 compose 页打开

### Requirement: Compose SHALL expose AI polish when images are selected

The compose screen MUST show an「AI润笔」action only when at least one image is selected and no video-only mode applies. The action MUST NOT appear for text-only or video-only compose.

仅在有图片选中时显示「AI润笔」按钮；纯文字或纯视频模式不得显示。

#### Scenario: 有图显示润笔
- **WHEN** compose 页至少有一张已选图片且无视频
- **THEN** App SHALL 显示「AI润笔」按钮

#### Scenario: 无图隐藏润笔
- **WHEN** compose 页无图片或仅为视频
- **THEN** App SHALL NOT 显示「AI润笔」按钮

#### Scenario: 润笔更新正文
- **WHEN** 用户点击「AI润笔」且 API 成功
- **THEN** App SHALL 用返回的 polishedText 更新正文 controller

### Requirement: Compose header SHALL use WeChat-style cancel and publish row without title

The compose screen MUST NOT display a page title or subtitle. The top bar MUST show「取消」on the left and a primary-filled「发表」capsule on the right in the same row. The publish button MUST use `ColorScheme.primary` / `onPrimary` from the baby theme.

发布页不得展示标题/副标题；顶栏须为同排「取消 | 发表」；发表按钮须使用宝宝主题 primary 胶囊。

#### Scenario: 无标题顶栏
- **WHEN** 用户打开发布页
- **THEN** UI SHALL NOT 展示「发布动态」等标题或副标题文案
- **AND** 顶栏 SHALL 仅含取消与发表操作

#### Scenario: 发表按钮主题色
- **WHEN** 用户查看发表按钮
- **THEN** 按钮背景 SHALL 使用 `Theme.of(context).colorScheme.primary`

### Requirement: Compose exit dialog SHALL use glass styling when content exists

When closing compose with non-empty content, the three-action dialog (save draft / discard / cancel) MUST use glass dialog styling (`showGlassDialog` or equivalent), not Material `AlertDialog`.

有内容时关闭发布页的三选对话框须使用玻璃 dialog，不得使用 Material `AlertDialog`。

#### Scenario: 玻璃三选对话框
- **WHEN** 用户在有内容时触发关闭
- **THEN** App SHALL 展示玻璃风格对话框，含保存草稿、放弃、取消

### Requirement: Compose text input SHALL use keyboard bridge with emoji-only overlay

The compose body `ManagedKeyboardTextField` with `scene: ucg.compose.body` MUST attach with default config: `showEmoji` true; `showMultimedia`, `showInputField`, and `showConfirmButton` false. The page body field MUST remain editable. Local draft persistence MUST NOT bind to overlay confirm; it remains on exit dialog, publish success, and explicit save paths only.

发布正文必须仅启用全局 emoji 浮层；页面正文可编辑；不得将本地草稿持久化绑定到浮层「确定」。

#### Scenario: compose 无浮层输入与确定
- **WHEN** 用户在发布页聚焦正文
- **THEN** 全局浮层 SHALL 仅展示 emoji accessory 与面板
- **AND** SHALL NOT 展示浮层输入框或「确定」按钮
- **AND** 玻璃 panel 内正文 Field SHALL 可编辑

#### Scenario: compose emoji 插入正文
- **WHEN** 用户在 compose emoji 面板点选 emoji
- **THEN** 系统 SHALL 插入至正文 controller 当前选区

#### Scenario: compose 失焦不写 SP
- **WHEN** 用户在 compose 正文输入后失焦且未通过退出对话框或发表保存
- **THEN** 系统 SHALL NOT 因 overlay 失焦 alone 写入本地草稿 SP

### Requirement: 客户端 MUST 支持 updatePost

`UcgRepository` SHALL implement `updatePost` calling `PUT /ucg/app/api/posts/{id}` with the same canonical body shape as `createPost` (`content`, `mediaType`, `media`, `submit`).

`UcgRepository` MUST 实现 `updatePost`，调用 `PUT /ucg/app/api/posts/{id}`，请求体字段与 `createPost` 一致（`content`、`mediaType`、`media`、`submit`）。

#### Scenario: 更新帖子正文与媒体

- **WHEN** 调用方传入 `postId`、新 `text` 与上传后的 `imageKeys`/`videoKey`
- **THEN** `updatePost` MUST 发送 PUT 请求并返回解析后的 `UcgPost`

#### Scenario: 更新失败错误透传

- **WHEN** 网关返回 4xx/5xx
- **THEN** `updatePost` MUST 抛出可展示错误，且 MUST NOT 静默成功

### Requirement: 帖子详情 MUST 提供作者编辑入口

For posts authored by the current user, the post detail screen SHALL show an Edit action to the left of Delete in `UcgMomentsActionMenu`, opening compose in edit mode with AppBar title「更新」.

作者查看自己的帖子详情时，操作区 MUST 在删除左侧提供「编辑」入口，打开 compose **编辑模式**，顶栏标题 MUST 为「更新」。

#### Scenario: 作者看到编辑按钮

- **WHEN** 当前用户为帖子作者且打开 `ucg_post_detail_screen`
- **THEN** `UcgMomentsActionMenu` MUST 展示「编辑」与「删除」，且编辑 MUST 位于删除左侧

#### Scenario: 编辑保存更新

- **WHEN** 作者在编辑模式修改正文或媒体并点击「更新」
- **THEN** App MUST 调用 `updatePost` 并在成功后返回详情或列表且 MUST 刷新帖子数据

#### Scenario: 非作者无编辑

- **WHEN** 当前用户非帖子作者
- **THEN** 详情页 MUST NOT 展示「编辑」入口

### Requirement: Compose media SHALL preview locally and upload in background

The compose screen MUST display selected media using local thumbnails (`Image.file` or equivalent) immediately after selection. The app MUST NOT start OSS upload or video normalize when a new local slot is added from album, camera, or compose append flow. Upload and normalize MUST begin only when the user commits via **publish**, **update post**, **AI polish** (images only), or **save draft** from the exit dialog—each path MUST await `ensureComposeMediaUploaded` (or equivalent) before calling downstream APIs or persisting draft objectKeys. The app MUST NOT show full-screen upload overlays, grid add-tile spinners, or inline「上传中…」copy while the user is only selecting or editing media; preparing/uploading affordances MAY appear on the commit action or media slot during an active commit await.

发布页须在选入媒体后立即以本地缩略图展示；**选入时不得**启动 OSS upload 或视频 normalize。上传/转码 **仅** 在用户 **发表**、**更新帖子**、**AI 润笔**（仅图片）或退出对话框 **保存草稿** 时触发，且须 await 全部 pending slot 完成后再调用发帖 API 或写入草稿 objectKeys。用户仅选图/编辑正文期间不得展示全屏上传遮罩或九宫格「+」转圈；commit await 期间可在发表/存草稿/润笔按钮或媒体槽展示 preparing/uploading 状态。

#### Scenario: 选图后立即本地展示且不上传

- **WHEN** 用户从相册或拍摄选入图片
- **THEN** compose 九宫格 SHALL 在 1 秒内展示本地缩略图
- **AND** App MUST NOT 发起 OSS upload 直至用户执行 commit 动作

#### Scenario: 选视频后立即本地首帧且不上传

- **WHEN** 用户选入本地视频
- **THEN** compose 页 SHALL 展示本地首帧预览
- **AND** App MUST NOT 启动 ffmpeg normalize 或 OSS upload 直至 commit 动作

#### Scenario: 后台上传不阻塞发表按钮（选入阶段）

- **WHEN** 用户已选入本地媒体但尚未执行任何 commit 动作
- **THEN** 「发表」按钮 SHALL 保持可点击（除非正在发表、润笔或存草稿 await）
- **AND** App SHALL NOT 因「选入即后台 upload」占用资源

#### Scenario: 发表前等待未完成上传

- **WHEN** 用户点击「发表」或「更新」且存在未完成 upload 的本地媒体
- **THEN** 「发表」按钮内 SHALL 显示 `CircularProgressIndicator`
- **AND** App SHALL await 全部媒体 upload（含视频 normalize）完成后调用 `createPost` 或 `updatePost`

#### Scenario: 上传失败阻止发表

- **WHEN** 发表前 await upload 时某条媒体失败且重试仍失败
- **THEN** App SHALL 停止发表按钮 loading
- **AND** App SHALL 展示可读错误提示且不得调用发帖 API

#### Scenario: AI 润笔触发图片 upload

- **WHEN** 用户点击「AI润笔」且存在本地未上传图片 slot
- **THEN** App SHALL await 图片 upload 完成后调用 `polishPost`
- **AND** App MUST NOT 在用户仅选图未点润笔时 upload

### Requirement: Save draft SHALL await media upload before persisting keys

When the user chooses「保存草稿」from the compose exit dialog, the app MUST show an in-button loading indicator on the save-draft action, await all pending uploads, then persist draft `imageKeys`/`videoKey` to SharedPreferences. The app MUST NOT persist draft with missing objectKeys for local-only slots. **Save draft** is a commit action that MAY trigger first-time upload for local slots; selecting media alone MUST NOT upload.

用户选择「保存草稿」时，保存按钮内须转圈并等待全部媒体 upload 完成，再将 objectKeys 写入草稿。选入媒体 alone 不得 upload；存草稿为允许的 commit 触发点（策略 A）。

#### Scenario: 保存草稿等待上传

- **WHEN** 用户在有本地未上传完成的媒体时选择「保存草稿」
- **THEN** 「保存草稿」按钮内 SHALL 显示 loading
- **AND** 草稿 SHALL 在所有 upload 成功后写入 objectKeys

#### Scenario: 选入后放弃不写草稿

- **WHEN** 用户选入本地媒体但未保存草稿且选择「放弃」
- **THEN** App MUST NOT 因该选入产生 OSS upload
- **AND** App SHALL NOT 需要 deleteMedia 清理未 upload 的本地 slot

### Requirement: New post publish success SHALL signal shell to open profile tab

On successful `createPost` (not edit mode), compose MUST `Navigator.pop` with a result indicating new post published. `UcgShell` MUST switch bottom navigation to「我的」and rely on `ucgPostsChangedProvider` to refresh the owner's post list.

新帖 `createPost` 成功后须向 shell 返回「已发表新帖」结果；shell 须切换至「我的」并刷新动态列表。

#### Scenario: 新帖发表跳转我的
- **WHEN** 用户从底栏「+」发表新帖成功
- **THEN** App SHALL 关闭 compose
- **AND** 底栏 SHALL 选中「我的」
- **AND** 我的动态列表 SHALL 包含新帖（首屏刷新）

#### Scenario: 编辑帖发表不切换 Tab
- **WHEN** 用户从帖子详情进入编辑模式并 `updatePost` 成功
- **THEN** App SHALL pop 回详情或原页面
- **AND** App MUST NOT 切换底栏至「我的」

### Requirement: Compose video SHALL preview with first frame not file path

When the user selects a video for compose, the screen MUST show a visual preview (first frame or CDN poster for remote slots) with a play affordance **within the orientation-aware preview card** described above. The app MUST NOT display the raw local file path or objectKey filename as the primary video label.

用户选视频后须在**方案 B 视频卡片内**展示首帧/封面与播放图标，不得用文件路径作为主展示。

#### Scenario: 本地视频首帧预览

- **WHEN** 用户选入本地视频
- **THEN** compose 页 SHALL 在视频卡片内展示首帧缩略图（或 loading 占位）
- **AND** SHALL NOT 展示完整文件路径作为主文案

#### Scenario: 点击 compose 视频全屏

- **WHEN** 用户点击 compose 页视频卡片预览区
- **THEN** App SHALL 打开全屏视频播放器
- **AND** 用户 MAY 播放/暂停与下滑关闭

### Requirement: Compose video preview SHALL prefer local first frame over CDN URL

When a compose video slot has a non-empty `localPath`, the client MUST render the preview using local first-frame thumbnail (`UcgLocalVideoThumb` / `UcgComposeLocalPreview`) regardless of whether `objectKey` is already populated from background upload. The client MUST NOT switch the preview widget to `UcgNetworkImage` using the video CDN URL when `localPath` is still available.

当 compose 视频槽存在 `localPath` 时，预览必须始终使用本地首帧，不得因后台上传完成而改用视频 CDN URL 的 `UcgNetworkImage`（避免闪烁与首帧丢失）。

#### Scenario: 后台上传完成后仍显示本地首帧
- **WHEN** 用户在 compose 或编辑帖模式选入本地视频且后台上传写入 `objectKey`
- **THEN** 视频卡片预览 SHALL 仍展示本地首帧缩略图
- **AND** UI SHALL NOT 因 objectKey 就绪而闪切网络图

#### Scenario: 仅远程视频槽
- **WHEN** 编辑帖加载的 video slot 仅有 `objectKey`、无 `localPath`
- **THEN** App SHALL 使用可渲染的远程预览（网络 poster 或占位 + 播放图标）
- **AND** SHALL NOT 假设视频 CDN URL 可直接作为 `Image.network` 源
---

### Requirement: Compose media preview SHALL avoid visible flash after background upload

When a compose or edit-post slot completes background OSS upload, the UI MUST NOT perform a full-screen or full-grid visible flash. The client MUST keep showing the local thumbnail while `objectKey`/`cdnUrl` become available, MUST stabilize grid cell keys per slot id, and MUST refresh only the affected slot until a network image is precached (optional cross-fade).

compose/编辑帖后台上传完成后，界面不得出现明显全屏或整网格闪烁；须优先保持本地缩略图、稳定 cell key、仅刷新受影响 slot，网络图 precache 后再切换（可淡入）。

#### Scenario: 编辑帖加图上传完成不闪

- **WHEN** 用户在编辑动态 compose 页添加本地图片且后台上传在数秒内完成
- **THEN** 九宫格 SHALL 持续展示本地预览而无整页白闪或全网格同时重建
- **AND** 用户 SHALL NOT 感知明显「过了一会闪一下」

#### Scenario: 单格刷新

- **WHEN** 仅一个 slot 的上传状态从 pending 变为 done
- **THEN** App SHALL 仅重建该格或该 slot 的 listenable
- **AND** SHALL NOT 对无关格子重新发起缩略图 Future

#### Scenario: 网络图就绪后切换

- **WHEN** slot 已有本地预览且 CDN URL 可用
- **THEN** App MAY 在 precache 成功后切换为网络图
- **AND** 切换 SHOULD 使用短淡入或无缝替换，不得先空白占位再加载

### Requirement: 新发视频帖选定后不可删除视频

When the user is composing a **new** post (not editing an existing post) and has selected a video, the compose screen MUST NOT offer a control to remove or replace that video. The user MUST exit compose and re-enter to choose different media.

用户新发视频动态时，选定视频后 compose 页不得提供删除/替换视频的控件；须退出后重新进入方可换媒资。

#### Scenario: 新发视频帖无删除按钮

- **WHEN** 用户在无 `editingPost` 的 compose 页已选定视频
- **THEN** 视频预览区 SHALL NOT 显示删除（×）按钮
- **AND** 用户 SHALL 仍可通过点击预览全屏播放

#### Scenario: 视频封面播放按钮与动态列表一致

- **WHEN** 用户在 compose 页预览已选视频封面
- **THEN** 播放按钮 SHALL 使用与动态列表 `UcgInlineVideoPlayer` 相同的图标（`play_circle_filled_rounded`）、主题色半透明样式与 44px 尺寸

#### Scenario: 编辑帖可删除视频

- **WHEN** 用户在编辑已有动态的 compose 页
- **THEN** 若帖含视频，App MAY 保留删除视频控件（与编辑图片行为一致）

### Requirement: Compose publish SHALL request UCG location consent before post API

Before calling `createPost` or `updatePost` from `UcgComposeScreen`, the client MUST invoke the UCG location consent flow and pass returned coordinates when available. Denial MUST NOT block publish; the API call MUST proceed without lat/lng.

`UcgComposeScreen` 在调用 `createPost`/`updatePost` 前 MUST 走 UCG 定位同意流程；有坐标则传入；拒绝后 MUST 仍允许发表（无 lat/lng）。

#### Scenario: 新帖发表前申请定位

- **WHEN** 用户在 compose 点击「发表」且媒体上传已完成
- **THEN** App SHALL 先执行定位同意流程
- **AND** 随后 SHALL 调用 `createPost`（lat/lng 可选）

#### Scenario: 拒绝定位仍发表成功

- **WHEN** 用户在发表流程中拒绝定位
- **THEN** App MUST 仍调用 `createPost` 或 `updatePost` 且无 lat/lng
- **AND** App MUST NOT 因拒绝定位而阻止发表

#### Scenario: 编辑更新帖同样走定位

- **WHEN** 用户在编辑模式点击「更新」
- **THEN** App SHALL 在 `updatePost` 前执行相同定位同意流程

### Requirement: Compose video slot upload SHALL use ucgUploadLocalVideo

When a compose video slot uploads from `localPath`, the client MUST invoke `ucgUploadLocalVideo` inside the slot upload pipeline. While normalize runs, the slot MUST expose a preparing state distinct from uploading so UI can show「正在处理视频…」.

compose 视频槽从 `localPath` 上传时 MUST 调用 `ucgUploadLocalVideo`；normalize 期间 MUST 有 preparing 状态，UI 可展示「正在处理视频…」。

#### Scenario: Background slot upload normalizes before OSS

- **WHEN** compose 视频槽后台上传开始且 `localPath` 有效
- **THEN** Client SHALL 经 `ucgUploadLocalVideo` 完成 normalize 与 upload
- **AND** MUST NOT 使用旧 `ucgPrepareVideoBytes` 早退逻辑

#### Scenario: Preparing state visible during ffmpeg

- **WHEN** native ffmpeg normalize 进行中
- **THEN** 槽位状态 MUST 为 preparing 或等价语义
- **AND** 完成后 SHALL 进入 uploading/done
---

### Requirement: Compose screen SHALL support image-only publish when video upload disabled

When `AppEnv.ucgVideoUploadEnabled` is `false`, the UCG compose flow MUST support text and up to nine images only. The compose entry sheet MUST NOT offer camera video capture or album video selection. The compose screen MUST NOT show controls to add or replace a local video slot. When `ucgVideoUploadEnabled` is `true`, existing compose video slot behavior MUST apply using `ucgUploadLocalVideo` v1. Editing a post that already has a remote `videoKey` MAY display that remote video read-only but MUST NOT allow attaching a new local video while the flag is `false`.

当 `ucgVideoUploadEnabled` 为 false 时，发布动态 MUST 仅支持图文（最多 9 图）。MUST NOT 提供录像/选视频/添加视频槽。为 true 时恢复视频槽与 v1 上传。编辑已有远程视频帖 MAY 只读展示，为 false 时 MUST NOT 允许新本地视频。

#### Scenario: 默认 compose 仅图文入口

- **WHEN** 用户从 UCG 发布入口进入且上传开关为 false
- **THEN** 入口 MUST 仅提供拍照（图片）与相册选图
- **AND** MUST NOT 提供「录像」选项

#### Scenario: Compose 内不可添加视频槽

- **WHEN** 用户在 compose 页且上传开关为 false
- **THEN** UI MUST NOT 展示「添加视频」或等价控件
- **AND** MUST NOT 创建本地视频 `UcgComposeMediaSlot`

#### Scenario: 开关开启后恢复视频 compose

- **WHEN** `ucgVideoUploadEnabled` 为 true
- **THEN** 用户 MUST 可经统一入口选择或拍摄一条视频
- **AND** 上传 MUST 经 `ucgUploadLocalVideo` v1
---
---
---

### Requirement: Debate compose SHALL capture topic and stance labels without media

The app MUST provide `UcgDebateComposeScreen` (or equivalent) reachable from the square FAB. Fields: topic `content` (unlimited length), `debateLeft` and `debateRight` (max 5 chars each, required). The screen MUST NOT show album picker, video picker, or presign upload controls. Successful publish MUST call `POST /posts` with `type: debate`.

辩论发帖页 MUST 仅含话题与左右标签，MUST NOT 含媒体选择。

#### Scenario: 发布辩论帖

- **WHEN** 用户填写话题与左右标签并提交

- **THEN** App SHALL POST `type: debate` 且无 `mediaKeys`

#### Scenario: 标签超长阻止提交

- **WHEN** 用户输入 6 字的立场标签

- **THEN** App SHALL 阻止提交并提示每侧最多 5 字

### Requirement: Square FAB SHALL replace dock compose entry

The square tab MUST show a floating action button for debate compose. The UCG bottom dock MUST NOT expose a compose/post entry for publishing (moment compose MAY remain reachable from profile or history sync only).

广场 MUST 以 FAB 发辩论；底部 Dock MUST NOT 再提供发帖入口。

#### Scenario: 广场 FAB 打开发帖

- **WHEN** 用户在广场点击 FAB

- **THEN** App SHALL 打开辩论 compose 屏

#### Scenario: Dock 无发帖

- **WHEN** 用户查看 UCG 底部 Dock

- **THEN** MUST NOT 展示原「发帖/发布」compose 入口

### Requirement: Compose entry bottom sheet SHALL offer capture and gallery sources

When the user adds media **from within** `UcgComposeScreen` (image grid add control), the app MAY present capture/gallery flows per existing album picker rules. **Dock short-tap「+」** MUST NOT present `showUcgComposeEntrySheet` before compose; it MUST open `UcgComposeScreen` directly (draft-first when local draft exists).

Dock 短按 MUST 直达 compose；入口 sheet 仅作为 compose 内加媒体的可选路径，而非 Dock 必经步骤。

#### Scenario: Dock 短按直达 compose

- **WHEN** 用户在 UCG Shell 短按 Dock「+」且无本地草稿
- **THEN** App SHALL push `UcgComposeScreen` 全功能编辑页
- **AND** MUST NOT 先弹出拍摄/相册入口 sheet

#### Scenario: 有草稿跳过 sheet

- **WHEN** 用户短按 Dock「+」且存在非空本地草稿
- **THEN** App SHALL 直接打开 compose 并恢复草稿
- **AND** MUST NOT 弹出入口 sheet

#### Scenario: compose 内添加媒体

- **WHEN** 用户在 compose 页点击媒体添加控件
- **THEN** App MAY 打开拍摄或相册流程
- **AND** SHALL 将本地媒体预填至 compose grid

### Requirement: The compose screen SHALL allow text media and gated debate labels

The compose screen SHALL allow: (a) text + up to 9 images, OR (b) text + 1 video, in the primary content panel. **Debate** stance inputs MUST live in a **separate panel** below titled「辩论」with an adjacent Switch defaulting **OFF**. When Switch is OFF, stance fields MUST NOT be shown and publish MUST create a moment (MUST NOT send debate labels). When Switch is ON, stance fields MUST be shown; both `debateLeft` and `debateRight` (each max 5 chars) MUST be non-empty to publish—empty both sides MUST block publish with user-visible prompt; exactly one side non-empty MUST fail with complete-other-side message. Publish MUST use v1 `POST /ucg/app/api/posts` only.

发布页 MUST 图文与辩论分 panel；Switch 默认关；Switch ON 时双方立场必填。

#### Scenario: Switch OFF 发 moment

- **WHEN** 用户未开启辩论 Switch 并发布
- **THEN** App SHALL 创建 moment 帖
- **AND** MUST NOT 发送 debateLeft/debateRight

#### Scenario: Switch ON 双方为空拦截

- **WHEN** 用户开启辩论 Switch 但两侧立场均为空并点击发布
- **THEN** App SHALL 提示需填写双方立场
- **AND** MUST NOT 成功发帖

#### Scenario: 半填立场创建失败

- **WHEN** 用户开启辩论 Switch 且仅填写一侧立场并发布
- **THEN** App SHALL 展示需补全另一方的提示
- **AND** MUST NOT 成功发帖

#### Scenario: 辩论帖带图发布

- **WHEN** 用户开启 Switch、填写两侧立场并选择图片后发布
- **THEN** App SHALL POST v1 `/posts` 含 content、debateLeft、debateRight 与 media
- **AND** 服务端 SHALL 接受媒体与辩论标签共存

### Requirement: Compose draft SHALL persist debate switch and labels

`UcgComposeDraft` MUST persist `debateEnabled`, `debateLeft`, and `debateRight` alongside text and media keys. Restoring draft on compose open MUST restore Switch state and stance text. Legacy drafts without these fields MUST default to Switch OFF and empty labels.

草稿 MUST 记住辩论 Switch 与立场文案。

#### Scenario: 草稿恢复辩论状态

- **WHEN** 用户存草稿后关闭 App 再打开 compose
- **THEN** App SHALL 恢复 debateEnabled 与左右立场文案
- **AND** Switch ON 时 SHALL 展示立场输入区

### Requirement: Compose debate inputs SHALL remain visible above keyboard

When debate Switch is ON and the user focuses a stance field, the compose scroll view MUST lift using the **entire debate panel** (title, Switch, and stance inputs) as the scroll anchor bottom, so the whole module sits above the system keyboard and emoji accessory bar. The page MUST use explicit scroll control with dynamic bottom padding that grows with keyboard inset.

辩论立场输入聚焦时 MUST 以整个辩论 panel 外框底边为锚点顶起，避免模块被键盘或 emoji 条遮挡。

#### Scenario: 辩论输入不被键盘遮挡

- **WHEN** 用户开启辩论 Switch 并聚焦左方或右方立场输入
- **THEN** App SHALL 滚动 compose 列表使整个辩论 panel 位于键盘与 accessory 上方可见
- **AND** 键盘 inset 动画期间 SHALL 再次顶起以保持可见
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

<!-- migrated-from: ucg-debate-miniprogram -->

### Requirement: Mini program SHALL support debate vote and arguments

The `wx_ai_talk` mini program MUST display debate posts with topic, left/right labels, `UcgDebateVsBar` equivalent (percentages only, same minDisplayRatio and zero-vote rules), vote taps, and flat comments as arguments. Comment compose MUST support `@mention` reply consistent with App wire format.

小程序 MUST 支持辩论展示、投票与论点评论，VS 条规则与 App 一致。

#### Scenario: 小程序投票

- **WHEN** 已登录用户在小程序点击 VS 条左侧
- **THEN** 小程序 SHALL `POST /ucg/app/api/posts/{id}/vote` with `side: left`

#### Scenario: 小程序发论点

- **WHEN** 用户提交评论
- **THEN** 小程序 SHALL `POST /posts/{id}/comments` 且 body 含 `content`

### Requirement: Mini program login SHALL use jscode2session platform miniprogram

The mini program MUST call `wx.login`, then `POST /device/app/api/login` with `{ "platform": "miniprogram", "code": "<jscode>" }`. The backend MUST implement jscode2session for `wx_ai_talk` credentials and issue JWT bound to the same unionid as App fluwx login.

小程序 MUST 经 `platform=miniprogram` 登录，与 App fluwx 共享 unionid 账号体系。

#### Scenario: 首次小程序登录

- **WHEN** 用户打开小程序且本地无有效 JWT
- **THEN** 小程序 SHALL `wx.login` 并 POST device login
- **AND** 返回 JWT MUST 与同一微信 unionid 的 App 账号一致

### Requirement: Mini program SHALL CTA to Pangbao App for publishing debates

A persistent bottom CTA on detail MUST guide users to install/open Pangbao App to publish or browse more debates. Mini program MUST NOT implement compose.

详情 MUST 展示去 App CTA；MUST NOT 发帖。

#### Scenario: 详情底部 CTA

- **WHEN** 用户浏览分享落地详情
- **THEN** UI SHALL 展示「去胖宝 App 参与更多辩论」或同等语义 CTA

### Requirement: Mini program SHALL be share landing detail only

The `wx_ai_talk` mini program MUST expose only the debate **detail** page as a registered route for user-facing navigation. List/feed pages MUST NOT be registered in `app.json` as entry pages. Share links MUST land on `pages/debate/detail?id={postId}`. The mini program is a **traffic funnel** to Pangbao App, not a full UCG client.

小程序 MUST 仅详情页引流；MUST NOT 提供 Feed 列表主页。

#### Scenario: app.json 仅详情

- **WHEN** 小程序启动配置加载
- **THEN** 首个页面 MUST 为 `pages/debate/detail` 或等价单页配置
- **AND** MUST NOT 注册 `pages/debate/list` 为首页

#### Scenario: 分享路径进详情

- **WHEN** 用户打开分享卡片
- **THEN** 小程序 SHALL 打开对应帖子详情

### Requirement: Mini program SHALL use v1 UCG comment API

Mini program MUST call `GET|POST /ucg/app/api/posts/{id}/comments` (v1). MUST NOT call `/ucg/app/api/v2/posts/{id}/comments`. Comment rows MUST display `voteSideLabel` when present.

小程序评论 MUST 走 v1 路径。

#### Scenario: 详情拉评论 v1

- **WHEN** 详情页加载论点
- **THEN** `utils/ucg.js` MUST 请求 v1 comments 路径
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

<!-- migrated-from: ucg-debate-post -->

### Requirement: Post type SHALL distinguish debate from moment

The system MUST persist `type` on each UCG post as `debate` or `moment`. `moment` SHALL retain existing media-post behavior. `debate` SHALL require topic text in `content`, `debateLeft` and `debateRight` labels (each max 5 Unicode characters), and MUST NOT attach `ucg_post_media` rows. Public square and following feeds MUST request only `debate` posts.

系统 MUST 为每条 UCG 帖子持久化 `type`（`debate`|`moment`）。`debate` 须含话题正文与左右立场标签且不得有媒体；广场与关注 Feed MUST 仅拉取 `debate`。

#### Scenario: 创建辩论帖

- **WHEN** 已登录用户提交辩论 compose 且左右标签均 ≤5 字、正文非空
- **THEN** `POST /posts` body SHALL 含 `type: "debate"`、`content`、`debateLeft`、`debateRight`
- **AND** 服务端 MUST NOT 创建 `ucg_post_media` 行

#### Scenario: 辩论帖拒绝媒体

- **WHEN** 客户端尝试为 `type=debate` 的帖子附带 presign 媒体 keys
- **THEN** 服务端 SHALL 返回 400 且 MUST NOT 发布该帖

#### Scenario: 广场 Feed 仅 debate

- **WHEN** App 请求推荐或关注 Feed
- **THEN** Client SHALL 传 query `type=debate`
- **AND** 响应列表 MUST NOT 含 `type=moment` 项

#### Scenario: 个人时间线含全部类型

- **WHEN** 客户端请求 `GET /profile/{wxId}/posts`
- **THEN** 服务端 SHALL 返回作者的 debate 与 moment 帖子（按时间排序）

### Requirement: Client debate detection SHALL use left and right labels only

The App MUST treat a post as debate when `debateLeft.trim()` and `debateRight.trim()` are both non-empty. The client MUST NOT use `type == 'debate'` as the primary UI gate. Server MAY still store `type` for indexing; client display logic MUST follow label rule.

前端 MUST 以左右标签均非空判定辩论帖，MUST NOT 依赖 type 字段。

#### Scenario: 有标签无 type 仍渲染辩论卡

- **WHEN** Feed 项含非空 debateLeft 与 debateRight
- **THEN** App SHALL 使用辩论 UI（VS 条、全宽 span）
- **AND** SHALL NOT 因 type 缺失降级为 moment 卡

#### Scenario: 仅一侧标签视为 moment

- **WHEN** Feed 项仅一侧标签非空
- **THEN** App SHALL 按 moment 展示
- **AND** 创建路径 MUST 已被服务端拒绝

### Requirement: Debate posts MAY include media

Debate posts MUST be allowed to attach images or one video on create/update. Feed debate cards MUST render media between topic text and `UcgDebateVsBar` when media present.

辩论帖 MUST 允许媒体；Feed 辩论卡 MUST 文案下展示媒体再 VS 条。

#### Scenario: 有图辩论帖 Feed 布局

- **WHEN** 辩论帖含图片
- **THEN** 全宽卡 SHALL 顺序展示：作者行 → 文案 → 媒体 → VS 条

#### Scenario: 个人中心辩论帖展示媒体

- **WHEN** 用户在「我的动态」或他人主页时间轴浏览含媒体的辩论帖
- **THEN** App SHALL 顺序展示：文案 → 媒体（同广场最多 3 图 +N 规则）→ VS 条
- **AND** 点击媒体 MUST 进入详情页（与 moment 一致）

### Requirement: Create post SHALL reject partial debate labels

When create request has exactly one of `debateLeft` / `debateRight` non-empty after trim, server MUST reject with invalid parameter and message indicating both sides required. When both non-empty, server MUST create debate post. When both empty, server MUST create moment post.

创建 MUST 拒绝半填立场；两侧均有值为辩论帖。

#### Scenario: 半填拒绝

- **WHEN** POST `/posts` 仅含 `debateLeft`
- **THEN** 服务端 MUST 返回 4xx 且提示补全另一方

#### Scenario: 双填成功

- **WHEN** POST `/posts` 含 debateLeft 与 debateRight
- **THEN** 服务端 MUST 持久化为辩论帖并 MAY 含 media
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

<!-- migrated-from: ucg-debate-server-api -->

### Requirement: go_ai_talk SHALL migrate schema for debate and votes

`go_ai_talk` ucg-service MUST add migrations: `ucg_post.type` (`debate`|`moment`, default `moment`), `debate_left_label` / `debate_right_label` VARCHAR(5), table `ucg_post_vote` with unique `(post_id, voter_wx_id)`, and `wx.force_value INT DEFAULT 0`.

go_ai_talk MUST 提供 debate 字段、投票表、原力值列的数据库迁移。

#### Scenario: 迁移兼容存量

- **WHEN** 部署 migration 后查询历史帖子
- **THEN** 未设置 type 的行 MUST 表现为 `moment`

### Requirement: Feed APIs SHALL filter by type query parameter

`GET /feed/recommend` and `GET /feed/following` MUST accept optional `type` query (`debate`|`moment`). When App sends `type=debate`, responses MUST only include matching posts. Vote counts and `myVoteSide` MUST be included per debate item when viewer is authenticated.

Feed API MUST 支持 `type` 过滤；辩论项 MUST 返回投票计数与 `myVoteSide`。

#### Scenario: 推荐流 debate 过滤

- **WHEN** `GET /feed/recommend?type=debate&page=1`
- **THEN** 每项 `type` MUST 为 `debate`
- **AND** 每项 SHALL 含 `leftVoteCount`、`rightVoteCount`

### Requirement: device-service SHALL add miniprogram jscode2session login path

`go_ai_talk` device-service MUST accept `platform=miniprogram` on `POST /device/app/api/login`, exchange `code` via WeChat `jscode2session`, upsert wx user by unionid, and return the same token shape as App OAuth login.

device-service MUST 实现小程序 jscode2session 登录路径。

#### Scenario: 小程序 code 换 token

- **WHEN** 合法 `platform=miniprogram` 与有效 `code`
- **THEN** 响应 SHALL 含 access token 且 unionid MUST 与微信开放平台一致

### Requirement: NotifyOnVote SHALL write debate_vote notifications

When a user votes on a debate post and the voter is not the author, ucg-service MUST insert `ucg_notification` with `type=debate_vote`, snapshot post topic for thumb fields per notifications capability, and recipient = post author.

非作者投票时 MUST 向帖主写入 `debate_vote` 通知。

#### Scenario: 他人投票通知帖主

- **WHEN** 用户 B 对用户 A 的辩论帖投票
- **THEN** 系统 SHALL 为用户 A 插入 `debate_vote` 通知行

### Requirement: Feed assembly SHALL not enrich comment preview

`ListRecommendFeed` and `ListFollowingFeed` MUST NOT call `enrichPostsWithCommentsPreview`. Feed DTOs returned to v1 controllers MUST omit embedded comment arrays. Vote enrichment (`enrichPostsWithVoteData`) MUST remain.

Feed 组装 MUST NOT 填充评论预览；MUST 保留投票 enrichment。

#### Scenario: 推荐 Feed 无 comments 字段

- **WHEN** 客户端 GET v1 `/feed/recommend`
- **THEN** 每项 MUST NOT 含 `comments` 数组

#### Scenario: 仍返回投票字段

- **WHEN** 登录用户拉取含辩论帖的 Feed
- **THEN** 项 MUST 含 `leftVoteCount`、`rightVoteCount`、`myVoteSide`（若已投）

### Requirement: Feed type filter default SHALL be mixed

When query `type` is empty or omitted, feed MUST NOT default to debate-only; `normalizeFeedTypeFilter` MUST return empty filter (all published types). Explicit `type=moment|debate` MAY still filter when provided.

Feed 默认 MUST 混排；空 type MUST NOT 等同 debate-only。

#### Scenario: 无 type 混排

- **WHEN** GET feed 不带 type 参数
- **THEN** 结果 MUST 含 moment 与 debate 帖

### Requirement: Create post SHALL infer debate from labels

Server create handler MUST reject partial debate labels; accept both labels as debate with optional media; accept neither as moment. MUST remove validation forbidding media on debate posts.

创建 MUST 按标签推断类型；辩论帖 MUST 允许媒体。

#### Scenario: 辩论带媒体入库

- **WHEN** 创建请求两侧标签有效且含 media
- **THEN** 服务端 MUST 写入 debate 行与 media 行

### Requirement: v1 comment list SHALL expose voteSide

`ListComments` (v1 handler) MUST map `debate_vote_side` to DTO `VoteSide` and compute `VoteSideLabel`. Implementation MAY internally use Redis read model (`ListCommentsFromRedis`) but HTTP contract MUST remain v1.

v1 评论读路径 MUST 返回 voteSide。

#### Scenario: MySQL 评论含 debate_vote_side

- **WHEN** v1 GET comments 返回已发布评论
- **THEN** JSON MUST include voteSide when column set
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

<!-- migrated-from: ucg-debate-share -->

### Requirement: WeChat share title SHALL use debate topic content

When sharing a debate post to WeChat friends or moments via fluwx, the share title MUST be the post `content` (topic text). Moment posts SHALL keep existing share title rules.

fluwx 分享辩论帖时标题 MUST 为帖子 `content`（话题正文）。

#### Scenario: 好友分享标题

- **WHEN** 用户在辩论详情触发分享到微信好友
- **THEN** fluwx share payload title SHALL 等于 `post.content`

### Requirement: Share cover SHALL use client-rendered screenshot uploaded via UCG presign

The App MUST render an offscreen debate detail layout (topic, `UcgDebateVsBar` with macaron fake-glass styling, optional argument snippets) wrapped in the same `UcgFeedFakeGlassPanel` visual as square feed cards, into a PNG via `RenderRepaintBoundary`, upload bytes through the existing UCG presign + PUT OSS flow, and use the returned CDN URL as the WeChat share image URL. The offscreen layout MUST NOT use a plain white full-bleed background disconnected from in-app feed styling.

App MUST 离屏渲染与 Feed 一致的假玻璃卡 + 可爱 VS 条截图，经 presign 上传。

#### Scenario: 截图上传成功

- **WHEN** 用户分享辩论帖且 presign 与 PUT 成功
- **THEN** App SHALL 将 CDN URL 填入 fluwx 图片分享参数
- **AND** 分享图 MUST 包含假玻璃卡边框与马卡龙 VS 条

#### Scenario: 上传失败降级

- **WHEN** presign 或 PUT 失败
- **THEN** App SHALL 仍允许纯文字分享（无图）
- **AND** MUST 经 `AppDebugLog` 记录 `err=`

#### Scenario: 分享图与 App 内卡片一致

- **WHEN** 用户对比 App 内广场辩论卡与生成的分享 PNG
- **THEN** 两者 MUST 使用同一 VS 条组件与假玻璃 panel token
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

<!-- migrated-from: ucg-debate-vote -->

### Requirement: Users SHALL vote once per debate post per side

Authenticated users MUST be able to cast exactly one vote per debate post via `POST /ucg/app/api/posts/{id}/vote` with body `{ "side": "left" | "right" }`. Re-posting the same side SHALL be idempotent. Changing side SHALL update the existing vote row. Debate posts only; moment posts MUST reject vote with 400.

已登录用户对每条辩论帖 MUST 仅能投一票；换边须更新原投票；moment 帖 MUST NOT 接受投票。

#### Scenario: 首次投票

- **WHEN** 已登录用户首次对辩论帖 POST vote `{ "side": "left" }`
- **THEN** 服务端 SHALL 写入 `ucg_post_vote` 行
- **AND** 响应 SHALL 含更新后的 `leftVoteCount`、`rightVoteCount`、`myVoteSide: "left"`

#### Scenario: 重复同边投票

- **WHEN** 用户已对某帖投 left 再次 POST `{ "side": "left" }`
- **THEN** 服务端 SHALL 返回 200 且不新增重复行

#### Scenario: 换边投票

- **WHEN** 用户已投 left 后 POST `{ "side": "right" }`
- **THEN** 服务端 SHALL UPDATE 该用户投票为 right
- **AND** 左右计数 MUST 相应增减

#### Scenario: moment 帖拒绝投票

- **WHEN** 用户对 `type=moment` 帖子调用 vote API
- **THEN** 服务端 SHALL 返回 400

### Requirement: Author vote SHALL increment force value by one

When a vote is successfully recorded and `voter_wx_id` equals the post author's `wx_id`, the system MUST increment `wx.force_value` by 1 for that author. Comment actions MUST NOT increment force value.

当投票者即帖子作者且投票成功时，系统 MUST 将该作者 `force_value` +1；评论 MUST NOT 触发原力变更。

#### Scenario: 作者给自己帖投票

- **WHEN** 帖子作者对自己的辩论帖成功投票
- **THEN** `wx.force_value` SHALL 增加 1

#### Scenario: 他人投票不加作者原力

- **WHEN** 非作者用户对辩论帖投票
- **THEN** 帖子作者 `force_value` MUST NOT 变化

#### Scenario: 评论不加原力

- **WHEN** 任意用户对辩论帖发表评论
- **THEN** 作者 `force_value` MUST NOT 因评论增加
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

<!-- migrated-from: ucg-debate-vs-bar -->

### Requirement: UcgDebateVsBar SHALL be the single VS visualization across surfaces

The Flutter app MUST implement `UcgDebateVsBar` as the only widget rendering debate stance bars on square feed cards, profile timeline cards, post detail header, and offscreen share capture. All surfaces MUST pass consistent `leftLabel`, `rightLabel`, vote ratios, `myVoteSide`, and `interactive` flags.

Flutter MUST 以 `UcgDebateVsBar` 作为广场、个人时间线、详情、分享截图的唯一 VS 条组件。

#### Scenario: 广场与详情使用同一组件

- **WHEN** 用户浏览广场卡片与打开同帖详情
- **THEN** 两处 VS 条 MUST 由 `UcgDebateVsBar` 渲染且视觉参数一致

### Requirement: VS bar SHALL display percentages only never raw counts

The widget MUST render left and right percentages (rounded integer `%` text) when total votes > 0. It MUST NOT display `leftVoteCount`, `rightVoteCount`, or any absolute vote number in the UI.

UI MUST 仅展示百分比整数，MUST NOT 展示原始票数。

#### Scenario: 有票时展示百分比

- **WHEN** 左 3 票右 7 票
- **THEN** UI SHALL 展示约 `30%` 与 `70%`
- **AND** MUST NOT 展示 `3` 或 `7`

#### Scenario: 零票对称无数字

- **WHEN** `leftVoteCount + rightVoteCount == 0`
- **THEN** 条带 SHALL 50/50 对称
- **AND** MUST NOT 渲染任何百分比数字

### Requirement: VS bar SHALL enforce minDisplayRatio and VS icon placement

When total votes > 0, each side's visual width MUST be at least `max(minDisplayRatio × barWidth, labelIntrinsicWidth + padding)` so stance labels (≤5 chars) MUST render fully without ellipsis. An emoji center badge MUST be centered on the color boundary between left and right macaron fills. When total votes is 0, the bar MUST be symmetric and MUST NOT show percentage numbers.

有票时每侧宽度 MUST ≥ max(12% 条宽, 文案完整宽)；立场标签 MUST 完整展示且 MUST NOT ellipsis；0 票 MUST 对称且无百分比数字。

#### Scenario: 极端比例钳制

- **WHEN** 左 1 票右 99 票
- **THEN** 左侧视觉宽度 MUST NOT 小于条宽的 12%
- **AND** emoji 徽章 SHALL 位于分界处

#### Scenario: 零票对称

- **WHEN** 总票数为 0
- **THEN** VS 条 MUST 左右对称
- **AND** MUST NOT 显示百分比数字

#### Scenario: 极端票差仍完整展示立场文案

- **WHEN** 一侧票数为 1、另一侧为 99 且立场标签为 5 字
- **THEN** 两侧色带 MUST 完整展示立场文字（MUST NOT 使用 ellipsis）
- **AND** 窄侧宽度 MUST 至少容纳该侧文案（可 scaleDown 缩小字号）

#### Scenario: 中心 emoji 不遮挡立场文案

- **WHEN** VS 条渲染且两侧均有立场标签
- **THEN** 每侧布局 MUST 为中心徽章半宽（18 logical px）保留内缘安全区
- **AND** 立场文字 MUST NOT 被 emoji 徽章遮挡

### Requirement: VS bar interactive mode SHALL gate tap-to-vote

When `interactive=true`, tapping the left or right colored segment MUST invoke vote for that side; the tap target width MUST match the segment's visual width (including `minDisplayRatio` clamping), not a fixed 50/50 split. When `interactive=false`, the bar MUST NOT respond to taps. Square feed and detail SHALL use `interactive=true`; profile timeline list SHALL use `interactive=false`.

`interactive=true` 时点击对应色带须触发投票，热区宽度 MUST 与色带视觉宽度一致；个人时间线列表 MUST 使用 `interactive=false`。

#### Scenario: 广场可点击投票

- **WHEN** 已登录用户在广场卡片点击 VS 条右侧
- **THEN** App SHALL 调用 vote API `side: right`

#### Scenario: 个人列表不可投票

- **WHEN** 用户在个人时间线浏览自己的辩论帖
- **THEN** VS 条 SHALL `interactive=false` 且 MUST NOT 触发 vote

### Requirement: VS bar SHALL use macaron soft-candy visual style without blur

`UcgDebateVsBar` MUST render left and right stance segments with macaron pastel gradients (default雾蓝 `#A8D4F0` family and coral `#FFB5C5` family), large corner radius (~20 logical px), and increased bar height (~52–56 logical px) for a soft-candy appearance suited to the target audience. The widget MUST NOT use `BackdropFilter` on any VS bar surface (feed, detail, profile, share).

VS 条 MUST 采用马卡龙软糖渐变色带与大圆角，且 MUST NOT 使用 blur。

#### Scenario: 广场 VS 条可爱态

- **WHEN** 用户在推荐 Feed 浏览辩论卡 VS 条
- **THEN** 色带 MUST 呈现马卡龙渐变软糖形态
- **AND** MUST NOT 使用 `BackdropFilter`

#### Scenario: 选中侧视觉反馈

- **WHEN** 用户已投票且 `myVoteSide` 为 `left` 或 `right`
- **THEN** 对应色带 MUST 展示加强白边或轻阴影以标示选中
- **AND** MUST NOT 展示原始票数

### Requirement: VS bar center badge SHALL use emoji instead of VS text

The center badge on the color boundary MUST display an emoji character (default `✨`, overridable by a shared constant) inside a white or semi-transparent circular capsule. The badge MUST use `IgnorePointer` so taps pass through to the underlying colored segments. Each colored segment MUST have its own tap target aligned with visual width (50/50 hot zones when interactive).

VS 条中心 MUST 使用 emoji 徽章；左右色带 MUST 各自接收点击。

#### Scenario: 中心 emoji 展示

- **WHEN** VS 条渲染于任意表面（广场、详情、分享离屏）
- **THEN** 中心 MUST 展示 emoji 徽章而非纯文字 "VS"

#### Scenario: 点击左半区投票

- **WHEN** 用户点击 VS 条左半可视区域且 `interactive=true`
- **THEN** App SHALL 触发 `side: left` 投票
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

<!-- migrated-from: ucg-emoji-input -->

### Requirement: UCG managed inputs SHALL support Unicode emoji insertion at cursor

UCG and eligible feeding managed inputs MUST allow Unicode emoji insertion at the current selection. Insertion MAY occur via global overlay emoji panel when `showEmoji` is true, or via inline dock emoji panel for `ucg.chat`. Inserted emoji MUST be plain UTF-8 text in the bound controller.

UCG 与符合条件的喂养输入必须支持 Unicode emoji；入口为全局浮层或聊天 dock，视 config 而定。

#### Scenario: compose 经浮层 emoji 插入
- **WHEN** 用户在 `ucg.compose.body` 打开全局 emoji 面板并点选 emoji
- **THEN** 系统 SHALL 在正文 controller 当前选区插入 emoji

#### Scenario: 聊天经 dock emoji 插入
- **WHEN** 用户在 `ucg.chat` 打开 dock 下方 emoji 面板并点选 emoji
- **THEN** 系统 SHALL 在消息 controller 当前选区插入 emoji
- **AND** 全局浮层 SHALL NOT 展示

### Requirement: UCG emoji input SHALL NOT include custom stickers

The UCG emoji capability MUST be limited to Unicode emoji characters selectable from an emoji panel. Custom sticker packs, image stickers, and animated stickers are out of scope for this capability.

本能力仅涵盖 Unicode emoji 面板选择；自定义贴纸、图片表情、动图贴纸不在范围内。

#### Scenario: 面板仅提供 Unicode emoji
- **WHEN** 用户打开 UCG 表情面板
- **THEN** 面板 SHALL 仅展示可插入的 Unicode emoji 选项
- **AND** SHALL NOT 提供贴纸 Tab 或图片表情上传入口

### Requirement: Auth feeding scenes SHALL NOT show overlay emoji

For scenes `login.*`, `register.*`, `change-password.*`, `baby-bind.*`, and `baby-profile.nickname`, the default overlay config MUST disable all overlay flags (no global overlay).

登录/注册/改密/绑定/宝宝资料等 scene 默认不渲染全局浮层。

#### Scenario: 登录页无浮层
- **WHEN** 用户在登录、改密或宝宝资料昵称输入框聚焦
- **THEN** 全局浮层 SHALL NOT 渲染

### Requirement: Non-auth feeding scenes MAY show overlay emoji

For `home.text`, `home.history-edit.remark`, and `home.number.remark`, the default overlay config MUST set `showEmoji` to true unless explicitly overridden.

非 auth 喂养备注与 Web home.text 默认必须允许浮层 emoji。

#### Scenario: 历史备注 emoji 浮层
- **WHEN** 用户在 `home.history-edit.remark` 聚焦
- **THEN** 全局浮层 SHALL 展示 emoji accessory
- **AND** 页面备注 Field SHALL 保持可编辑
---

### Requirement: Chat emoji toggle SHALL open panel without prior keyboard focus

For scene `ucg.chat`, when the system keyboard is hidden and no binding exists yet, tapping the dock emoji toggle MUST attach the chat controller to `keyboardInputBridgeController`, MUST NOT show the system IME, and MUST display the inline emoji panel below the dock at `KeyboardOverlayMetrics.emojiPanelMinHeight` or greater.

`ucg.chat` 场景下，系统键盘未唤起且无 binding 时，点击 dock 表情按钮必须先 attach controller、不得弹出系统键盘，并在 dock 下方展示 emoji 面板（高度不小于预设最小值）。

#### Scenario: 无键盘点表情出面板

- **WHEN** 用户在聊天页未聚焦输入框且系统键盘未显示
- **THEN** 用户点击 dock 表情图标后 SHALL 在 dock 正下方展示 emoji 面板
- **AND** 系统键盘 SHALL 保持隐藏

### Requirement: Chat emoji mode SHALL dismiss panel on outside tap

For scene `ucg.chat` with inline emoji panel displayed (`KeyboardOverlayConfig` all false), tapping outside the keyboard-interaction exclude region MUST call `collapseInputChrome()` and MUST hide the emoji panel. `shouldSuppressOutsideDismiss` MUST NOT block dismiss solely because `_target == InputTarget.emoji` for page-inline composer scenes.

聊天 inline emoji 模式下，点击输入交互区外部必须收起 emoji 面板；`shouldSuppressOutsideDismiss` 不得仅因 emoji 模式而阻止外部 dismiss。

#### Scenario: 表情模式点消息列表收起

- **WHEN** 用户在聊天页处于 emoji 面板模式且点击消息列表空白区域
- **THEN** emoji 面板 SHALL 隐藏
- **AND** binding 草稿 SHALL 保留在 controller 中

#### Scenario: 表情模式点顶栏收起

- **WHEN** 用户在聊天页 emoji 面板展开时点击顶栏或返回区域（非输入 exclude 区）
- **THEN** emoji 面板 SHALL 收起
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

<!-- migrated-from: ucg-entry-gate -->

### Requirement: UCG entry gate SHALL lock square until eligibility is qualified

When the user navigates to the UCG home pager page and `GET /cash/app/api/ucg/eligibility` reports `qualified=false` (or the gate cannot confirm qualification), the client MUST allow the PageView swipe to mount `UcgShell` and MUST present a full-screen lock overlay that blocks interaction with the square feed. The overlay MUST show feeding-day progress from the eligibility response (`requiredDays`, `effectiveDays`, `remainingDays`, and `message` when present). The overlay MUST provide「返回预测页」navigating the home pager to prediction. When `qualified=true`, the client MUST NOT show the full-screen lock. The client MUST NOT clear the UCG lock solely because `isVip` is true or because a catalog feature is unlocked.

当用户进入 UCG 且 eligibility 未合格（或无法确认合格）时，客户端 **必须** 允许横滑挂载 `UcgShell` 并展示全屏锁与天数进度，并 **必须** 提供「返回预测页」。`qualified=true` 时 **必须 NOT** 展示全屏锁。**不得** 仅因 `isVip` 或 catalog 已开通而解除 UCG 锁。

#### Scenario: 未合格时滑入广场见全屏锁

- **WHEN** 用户从预测页横滑进入 UCG 且 `qualified=false`
- **THEN** 客户端 MUST 挂载 UCG 壳并展示全屏锁定浮层
- **AND** MUST 展示 API 返回的天数信息（或等价 N/X/Y 拼装）
- **AND** MUST 阻断广场 Feed 操作

#### Scenario: 返回预测页

- **WHEN** 用户在 UCG 全屏锁上点击「返回预测页」
- **THEN** 主壳 PageView MUST 回到预测页

#### Scenario: 合格后无全屏锁

- **WHEN** eligibility 返回 `qualified=true`
- **THEN** 进入 UCG 时 MUST NOT 展示全屏锁定浮层

#### Scenario: VIP 不能绕过 UCG 门槛

- **WHEN** `isVip=true` 且 `qualified=false`
- **THEN** 进入 UCG 时 MUST 仍展示全屏锁定浮层

### Requirement: UCG lock gate SHALL NOT request location or load square feed until qualified

While the UCG entry gate is locked (`qualified` is not true, including loading and fail-closed states), the client MUST NOT request device location permission for the square, MUST NOT call `ensureUcgLocationForDistance` (or equivalent) from the locked square surface, and MUST NOT refresh the square recommended/following feed. The underlay `UcgShell` MAY remain mounted for blur sampling, but MUST gate those side effects until `qualified=true`. When eligibility becomes qualified, the client MAY then request location and load the feed as on a normal square entry. Compose / history-sync location paths outside the locked gate MUST NOT be blocked by this rule.

UCG 入场锁未解除（含校验中与 fail-closed）时，客户端 **必须 NOT** 为广场请求定位权限、**必须 NOT** 从锁定广场面触发定位 ensure、**必须 NOT** 刷新广场 Feed；锁下挂载的壳 **必须** 闸住上述副作用，直至 `qualified=true`。发帖/历史同步等闸门外路径不受本条阻断。

#### Scenario: 未合格滑入不弹定位

- **WHEN** 用户滑入 UCG 且 `qualified=false`（或尚未确认为合格）
- **THEN** 客户端 MUST NOT 弹出定位权限/rationale
- **AND** MUST NOT 发起依赖定位的广场 Feed 刷新

#### Scenario: 合格后才允许广场定位与拉 Feed

- **WHEN** eligibility 变为 `qualified=true` 且用户在 UCG 广场面
- **THEN** 客户端 MAY 按既有广场逻辑请求定位并加载 Feed

### Requirement: UCG gate progress SHALL be cache-first then async refresh keyed by deviceNo

The client MUST key eligibility cache by the current `deviceNo`. On entering the gated UCG surface **or** when the home shell enters / shows the smart-prediction page (so a qualified square EdgeDock ball can appear without first swiping into UCG), the client MUST render from cache first when available, then MUST refresh asynchronously from `GET /cash/app/api/ucg/eligibility` via `ensureLoaded` (or equivalent). Concurrent automatic refreshes MUST be single-flight; repeated failures MUST circuit-break. Provider create MUST NOT auto-fire eligibility HTTP solely on provider construction without session/home activation or an explicit enter-prediction / enter-UCG path. On eligibility HTTP failure, the client MUST NOT treat the user as qualified (fail-closed UX). Full-screen lock, VIP non-bypass, and location/feed gating while locked remain unchanged.

客户端 **必须** 以 `deviceNo` 键控 eligibility 缓存；进入 UCG **或** 主壳进入/展示预测页时 **必须** 缓存优先再异步 `ensureLoaded`；**必须** single-flight/熔断；**不得** 仅因 provider 构造自动打 HTTP；接口失败时 **不得** 当作已合格放行。全屏锁 / VIP 不绕过 / 锁下定位与 Feed 闸门语义不变。

#### Scenario: 有缓存先展示再刷新

- **WHEN** 本地存在该 `deviceNo` 的 eligibility 缓存且用户进入 UCG 闸门态
- **THEN** 全屏锁 MUST 先用缓存天数渲染
- **AND** MUST 异步请求最新 eligibility 并更新展示

#### Scenario: 进入预测页也刷新 eligibility

- **WHEN** 已登录用户进入或展示主壳预测页
- **THEN** 客户端 MUST 触发 eligibility `ensureLoaded`（single-flight）
- **AND** 当随后 `qualified=true` 时预测竖屏 MAY 展示广场球（见 `ucg-square-edge-dock`）

#### Scenario: 切换宝宝换键

- **WHEN** 当前 `deviceNo` 从 A 变为 B
- **THEN** 闸门展示 MUST 使用 B 的缓存/接口数据

#### Scenario: 接口失败不放行

- **WHEN** eligibility 请求失败且无可用的合格缓存
- **THEN** 客户端 MUST NOT 解除全屏锁放行广场
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-feed-fake-glass -->

### Requirement: Feed fake-glass panel SHALL replace BackdropFilter with gradient fill

The Flutter app MUST provide a shared feed fake-glass container (e.g. `UcgFeedFakeGlassPanel` / `UcgFeedFakeGlassCard`) for square debate feed cards. The container MUST use semi-transparent white blend over `AppVisualTokens.recordsCardColor`, a light primary-tinted linear gradient, a white border (alpha ≥ 0.78), and MAY use a soft outer shadow. The container MUST NOT use `BackdropFilter` or any background blur on feed list items.

Feed 假玻璃容器 MUST 使用半透明白底 + primary 轻渐变 + 白边；列表项 MUST NOT 使用 `BackdropFilter`。

#### Scenario: 推荐 Feed 卡片无 blur

- **WHEN** 用户在广场推荐 Tab 浏览辩论帖列表
- **THEN** 每张卡片外层 MUST 由假玻璃 panel 包裹
- **AND** MUST NOT 对卡片调用 `BackdropFilter`

#### Scenario: 与 compose 真玻璃职责分离

- **WHEN** 用户打开发帖 compose 页
- **THEN** compose 页 MAY 继续使用 `UcgComposeLightGlassPanel`（含 blur）
- **AND** Feed 假玻璃 panel MUST NOT 被 compose 页复用为唯一容器（避免列表误用 blur）

### Requirement: Fake-glass tokens SHALL be shared across feed surfaces

Feed fake-glass visual tokens (corner radius ~16 logical px, border color, gradient stops, optional shadow) MUST be defined once and reused by `UcgDebateFeedCard`, argument pills, and share offscreen layout wrappers so recommend and following tabs render identically.

假玻璃圆角、边框与渐变 MUST 集中定义并在 Feed 卡、论点 pill、分享布局间复用。

#### Scenario: 关注与推荐 Tab 视觉一致

- **WHEN** 用户切换广场「关注」与「推荐」子 Tab
- **THEN** 辩论卡假玻璃样式 MUST 一致（同一 panel 组件与 token）

### Requirement: Feed fake glass panel SHALL provide debate card surface without blur

The App MUST provide a shared fake-glass panel for square debate full-width cards (`UcgFeedFakeGlassPanel` or equivalent): semi-transparent white fill, thin light border, optional primary-tint gradient, and light shadow. The panel MUST NOT use `BackdropFilter` or real-time backdrop blur. Moment masonry cards MUST continue using light-surface `UcgSurfaceCard` per v2.0.3.

Feed 辩论全宽卡 MUST 使用无 blur 假玻璃 panel；moment 双列卡 MUST 保持轻表面。

#### Scenario: 列表滚动无 BackdropFilter

- **WHEN** 用户在广场滚动含多条辩论全宽卡
- **THEN** 辩论卡容器 SHALL NOT 使用 `BackdropFilter`
- **AND** Web 与离屏分享路径 SHALL 使用同一假玻璃绘制逻辑

#### Scenario: moment 卡仍为轻表面

- **WHEN** 用户在广场浏览非辩论 masonry 帖
- **THEN** 卡片 SHALL 使用 `UcgSurfaceCard` 或等价轻表面
- **AND** SHALL NOT 套用辩论假玻璃 panel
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

<!-- migrated-from: ucg-force-detail -->

### Requirement: Force tier icon opens points detail
The client SHALL make the UCG force/level icon on 我的 tappable and SHALL open a points detail screen. The detail screen MUST show current `forceValue`, a ledger of point events, how points are earned (debate +1, acquisition ×100), and points remaining to the next tier computed **on the client** from local thresholds. The client MUST NOT require a server `nextTierAt` field.

#### Scenario: Below first tier
- **WHEN** forceValue is below 500
- **THEN** the detail still shows the numeric score and remaining points to bronze

#### Scenario: Ledger entries
- **WHEN** the ledger API returns debate and acquisition rows
- **THEN** both reason types are visible with deltas
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-force-value -->

### Requirement: Force value SHALL persist on wx profile and expose in author DTOs

The backend MUST store `force_value` (non-negative integer) on the wx user record. Feed and profile author objects MUST include `forceValue`. Tier MAY be computed server-side as `forceTier` or client-side from `forceValue` using frozen thresholds.

后端 MUST 在 wx 表存储 `force_value`；Feed 与 profile 作者 DTO MUST 返回 `forceValue`。

#### Scenario: Feed 作者含原力

- **WHEN** 客户端加载辩论 Feed
- **THEN** 每项 `author` SHALL 含 `forceValue` 字段

### Requirement: Force tier icons SHALL follow frozen thresholds with no placeholder below bronze

Tier mapping MUST be: `[0,500)` → none (no icon, no placeholder space); `[500,1000)` → bronze; each additional 500 → next tier through diamond. UI MUST render the tier icon only when tier ≥ bronze.

档位：[0,500) 无图标无占位；[500,1000) 青铜；每 +500 升档至钻石。

#### Scenario: 低于 500 不展示

- **WHEN** 作者 `forceValue` 为 499
- **THEN** UI MUST NOT 渲染原力图标或空白占位

#### Scenario: 青铜展示

- **WHEN** 作者 `forceValue` 为 500
- **THEN** UI SHALL 在广场作者昵称旁与个人页「关注 N」左侧展示青铜图标

#### Scenario: 每 500 升档

- **WHEN** 作者 `forceValue` 为 1500
- **THEN** tier SHALL 对应第三档（银）图标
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

<!-- migrated-from: ucg-home-entry -->

### Requirement: Home route SHALL use PageView with feeding and UCG pages

App `/home` SHALL render a PageView with **exactly three** pages when `kUcgHomePagerEnabled` is true: index 0 feeding `HomeScreen`, index 1 smart prediction (default landing / home hub), index 2 UCG shell. The client MUST allow horizontal navigation into UCG and MUST mount `UcgShell` on first navigation to the UCG index (lazy mount MAY remain). `requestPage(ucg)` MUST animate to the UCG page. Switching pages MUST NOT destroy feeding/prediction State (`AutomaticKeepAliveClientMixin` or equivalent). Android back from UCG MUST return to prediction (home hub) rather than exiting. This requirement supersedes the temporary two-page pause gate from `pause-ucg-vip-slim-prediction-chrome`.

当 `kUcgHomePagerEnabled` 为 true 时，`/home` SHALL 使用三页 PageView：0 喂养、1 智能预测（默认着陆）、2 UCG；**必须** 允许横滑进入并懒挂载 `UcgShell`；本 Requirement **supersede** 暂停期两页闸门。

#### Scenario: 默认进入预测页且可进 UCG

- **WHEN** 用户导航至 `/home` 且 UCG 主壳闸门已翻回
- **THEN** PageView SHALL 显示 page 1（智能预测）
- **AND** PageView itemCount MUST 为 3
- **AND** 用户横滑向 UCG 方向 MUST 能进入 page 2（门槛浮层见 `ucg-entry-gate`）

#### Scenario: requestPage 可进 UCG

- **WHEN** 业务调用 `requestPage(HomePagerPage.ucg)` 且闸门已翻回
- **THEN** 主壳 MUST 切到 UCG 页，不得强制落到预测页

#### Scenario: UCG 返回预测

- **WHEN** 用户在 UCG 页触发返回主页（系统返回或壳内返回/闸门「返回预测页」）
- **THEN** PageView SHALL animateTo page 1（智能预测）

#### Scenario: 从喂养返回预测

- **WHEN** 用户在喂养页触发返回主页（系统返回）
- **THEN** PageView SHALL animateTo page 1（智能预测）

### Requirement: Feeding page Android back SHALL require double confirmation within 3 seconds to exit

On **Android**, when the user presses the system back button at the **prediction** module root (PageView prediction index and the root `Navigator` cannot pop), the client MUST NOT exit on the first press within a new confirmation window. The client MUST show a global **AppToast** with message「再试一次退出胖宝」on the first press (or when the previous press was more than 3 seconds ago). The client MUST call `SystemNavigator.pop()` only when a second back press occurs within 3 seconds of the previous back press at the same root context. When the current page is the feeding page, the first back MUST return to the prediction page instead of exiting. While the UCG home pause gate is active, there is no UCG pager page; back handling MUST NOT depend on navigating from UCG.

在 **Android** 上，双击退出逻辑作用于**预测主页**；在喂养页按返回 **必须** 先回到预测页。UCG 暂停期间 **不得** 依赖从 UCG 页返回的分支。

#### Scenario: 预测页首次按返回提示 Toast

- **WHEN** Android 用户在预测页根层且 `Navigator.canPop` 为 false 时首次按物理返回键
- **THEN** App SHALL 通过 `apiToastProvider` / AppToast 展示「再试一次退出胖宝」
- **AND** App SHALL NOT 退出应用

#### Scenario: 喂养页返回预测

- **WHEN** Android 用户在喂养页按返回
- **THEN** PageView MUST 回到预测页
- **AND** MUST NOT 直接退出应用

### Requirement: UCG square tab re-tap SHALL return to feeding page

When the UCG bottom dock「广场」tab is already selected, a subsequent tap on the same「广场」tab MUST invoke the same navigation as「返回喂养」: PageView SHALL animate to the feeding page (index 1). When another UCG tab is selected, tapping「广场」SHALL only switch to the square tab as today.

当 UCG 底部 Dock「广场」Tab 已选中时，用户再次点击「广场」**必须** 切回喂养页（index 1）。

#### Scenario: 广场 Tab 再点回喂养

- **WHEN** 用户在 PageView UCG 页且 UCG Dock 当前 Tab 为「广场」（index 0）时再次点击「广场」
- **THEN** PageView SHALL animateTo 喂养页（index 1）

#### Scenario: 从其他 Tab 点广场仅切换

- **WHEN** 用户在 UCG 页且 UCG Dock 当前 Tab 为「消息」或「我的」时点击「广场」
- **THEN** UCG Shell SHALL 切换到广场 Tab
- **AND** PageView SHALL 保持在 UCG 页

### Requirement: Compose entry bottom sheet SHALL offer capture and gallery sources (variant 2)

When no local draft exists, short-tap「+」SHALL present a glass-styled bottom sheet with at least「拍摄」and「从手机相册选择」. Camera capture MUST return local media to compose with immediate local preview. Gallery on native MUST use album picker with `deferUpload: true`. OSS upload for compose local media MUST NOT start at entry sheet or album picker completion; upload MUST defer to compose **commit** actions per `ucg-compose-post`. Mutual exclusion MUST be enforced in the album picker before compose opens.

入口 sheet 拍摄/相册须返回本地媒体进 compose 并即时本地预览；原生相册须 deferUpload；**不得**在进 compose 时立即 upload，须 defer 至 compose commit（发表/更新/润笔/存草稿）。

#### Scenario: 拍摄照片本地进 compose

- **WHEN** 用户在 glass sheet 选择「拍摄」并拍摄照片
- **THEN** App SHALL 以本地路径进入 compose 并展示缩略图
- **AND** App MUST NOT 在选入时启动 OSS upload

#### Scenario: 拍摄视频本地进 compose

- **WHEN** 用户选择「拍摄」并录制视频
- **THEN** App SHALL 校验时长与大小后以本地路径进入 compose
- **AND** App MUST NOT 在选入时启动 normalize 或 OSS upload

#### Scenario: 相册进入自建页 deferUpload

- **WHEN** 用户选择「从手机相册选择」（原生）
- **THEN** App SHALL push 自建相册页且 `deferUpload` 为 true
- **AND** 完成后 SHALL 本地预填 compose 且 MUST NOT upload 直至 commit

### Requirement: Feeding page SHALL bootstrap UCG unread count via HTTP when repo becomes active

The client MUST invoke HTTP unread calibration (`syncUcgUnreadFromServer` or equivalent) when the user is logged in with bound wxId and the **home pager shell** (`UcgHomeShell` or equivalent) activates the UCG home session, without requiring the user to enter UCG Shell first and **without** requiring the feeding `HomeScreen` to mount. The feeding page MUST NOT be the owner of UCG chat WebSocket `setConnectionDesired` activation.

已登录且 wxId 已绑定时，**主壳**激活 UCG 会话后必须主动 HTTP 校准未读（会话 + 互动 OR），不得要求用户先进入 UCG Shell，也 **不得** 依赖喂养页挂载才建连 / 校准。喂养页 **必须 NOT** 再作为 UCG chat desired 的激活所有者。

#### Scenario: 冷启动主壳拉取未读

- **WHEN** 已登录且 wxId 已绑定用户冷启动进入主壳（默认可落在预测页）
- **THEN** 客户端 SHALL 在主壳会话激活路径发起 HTTP 未读校准
- **AND** 服务端存在未读时 `ucgUnreadCountProvider > 0` 且消息 Tab / 广场悬浮球未读指示 SHALL 可反映该计数

#### Scenario: 未绑定 wx 时不请求

- **WHEN** 用户已登录但 wxId 未绑定（`sub` 为 0 或空）
- **THEN** 客户端 SHALL NOT 发起 UCG 未读 HTTP 校准
- **AND** SHALL NOT 显示 UCG 未读红点

#### Scenario: 喂养页不再激活 UCG 传输

- **WHEN** 用户首次挂载喂养 `HomeScreen`
- **THEN** 客户端 MUST NOT 仅因喂养页 mount 调用 `activateUcgHomeSession` / `mountUcgHomeTransportsIfEligible`
- **AND** UCG 会话激活 MUST 已由主壳路径负责（或随后由主壳补齐）

### Requirement: Feeding page SHALL bootstrap UCG unread count via HTTP when UCG WebSocket becomes ready

The client MUST invoke HTTP unread calibration (`syncUcgUnreadFromServer` or equivalent) once per logged-in session when UCG chat WebSocket transitions to ready (`wsReadyStream` false→true after `auth_ok` and handshake pong), without requiring the user to enter UCG Shell first and without requiring feeding page mount. The client MUST NOT rely on `HomeScreen._init()` immediate HTTP fetch as the cold-start baseline. Each session MUST perform at most one such baseline until logout; WebSocket reconnect alone MUST NOT repeat baseline sync.

已登录且 wxId 已绑定时，UCG 聊天 WebSocket 本会话**首次 ready** 后必须 HTTP 校准未读一次作为 baseline；不得依赖喂养页 `_init`。断线重连 alone 不得重复 baseline；登出后重新登录可再走一次。

#### Scenario: 冷启动 WS ready 后拉取历史未读

- **WHEN** 已登录且 wxId 已绑定用户冷启动进入主壳，且 UCG WebSocket 完成握手变为 ready
- **THEN** 客户端 SHALL 发起一次 HTTP 未读 baseline 校准
- **AND** 服务端存在未读时 `ucgUnreadCountProvider > 0`

#### Scenario: WS ready 前不把 Home._init 当 baseline

- **WHEN** UCG WebSocket 尚未 ready
- **THEN** 客户端 SHALL NOT 因喂养 `HomeScreen._init` 单独发起冷启动未读 baseline HTTP

#### Scenario: WS 重连不重复 baseline

- **WHEN** 同一会话内 UCG WebSocket 断线后重连并再次 ready
- **AND** 本会话 baseline 已成功触发过
- **THEN** 客户端 SHALL NOT 再次因 ready 事件发起 baseline HTTP
- **AND** 实时未读仍 SHALL 依赖 WS 乐观 +1 与显式 reconcile（resume/已读/刷新等）

#### Scenario: WS 不可用时不 fallback baseline

- **WHEN** 冷启动后 UCG WebSocket 无法 ready（含 gaveUp）
- **THEN** 客户端 SHALL NOT 因 baseline 失败而额外发起超时或 gaveUp HTTP fallback
- **AND** 未读指示 MAY 在 resume、进入消息 Tab 刷新或其他显式 reconcile 路径后再对齐

#### Scenario: 未绑定 wx 时不请求

- **WHEN** 用户已登录但 wxId 未绑定（`sub` 为 0 或空）
- **THEN** 客户端 SHALL NOT 发起 UCG 未读 HTTP baseline

### Requirement: Feeding page MUST NOT show companion or square edge pull tabs

While PageView is on the feeding page, the client MUST NOT render left-edge「进入陪伴」/「进入预测」or right-edge「进入广场」expandable pull tabs (or equivalent edge strips). Navigation MUST rely on PageView horizontal swipe (and other non-tab entry points).

喂养页 **不得** 渲染左缘进入预测/陪伴或右缘进入广场的可展开拉条；导航依赖横滑与其它非拉条入口。

#### Scenario: 喂养页无拉条

- **WHEN** PageView 位于喂养页（index 0）
- **THEN** UI MUST NOT 展示进入预测或陪伴的拉条
- **AND** MUST NOT 展示「进入广场」拉条

### Requirement: Feeding page MUST allow horizontal swipe into companion and UCG

While on the feeding page and PageView scrolling is not blocked by an existing guard, the user MUST be able to horizontally swipe to the smart prediction page (index 1). While on the prediction page, the user MUST be able to swipe to feeding (index 0) and UCG (index 2).

喂养页在未被既有禁滑守卫挡住时，用户 **必须** 能横滑进入智能预测页；预测页 **必须** 能横滑进入喂养与 UCG。

#### Scenario: 从喂养右滑回预测

- **WHEN** PageView 位于喂养页（index 0）且横滑未禁用
- **THEN** 用户 MUST 能横滑进入预测页（index 1）

#### Scenario: 从预测左滑进喂养、右滑进 UCG

- **WHEN** PageView 位于预测页（index 1）且横滑未禁用
- **THEN** 用户 MUST 能横滑进入喂养页（index 0）与 UCG 页（index 2）

### Requirement: UCG PageView slot SHALL keep alive after first mount

After the user first navigates to the UCG page on the `/home` PageView and `UcgShell` has been mounted, the client MUST keep the UCG page State alive across subsequent horizontal page switches away from and back to UCG (`AutomaticKeepAliveClientMixin` or equivalent), matching the keep-alive behavior already required for the feeding page. The client MUST still defer the first build/mount of `UcgShell` until the first navigation to the UCG index (lazy mount). Leaving UCG and returning MUST NOT dispose and remount `UcgShell` solely due to PageView index change, and MUST NOT re-run the square「推荐」initial full refresh (`_load(refresh: true)` / equivalent) solely because of that remount.

用户首次进入 `/home` PageView 的 UCG 页并挂载 `UcgShell` 之后，客户端 **必须** 在之后离开再返回 UCG 时保活 UCG 页 State（`AutomaticKeepAliveClientMixin` 或等价），与喂养页保活一致。首次进入前仍 **必须** 懒挂载。仅因 PageView 切页离开再返回 **不得** dispose/remount `UcgShell`，也 **不得** 仅因此再次触发广场「推荐」整表首刷。

#### Scenario: 预测与 UCG 往返保留推荐列表

- **WHEN** 用户已进入 UCG 且「推荐」Feed 已加载出非空列表
- **AND** 用户横滑到智能预测页再横滑回 UCG
- **THEN** 客户端 MUST 保留广场推荐列表内容（不得呈现整表清空后的完整首刷加载态作为唯一路径）
- **AND** MUST NOT 仅因本次切页再次调用推荐 Feed 的 refresh 首页请求

#### Scenario: 冷启仍懒挂载 UCG

- **WHEN** 用户冷启动停留在预测页（或喂养页）且从未进入 UCG
- **THEN** 客户端 MUST NOT 构建 `UcgShell`
- **AND** MUST NOT 因 `/home` 挂载而发起广场推荐首刷或 UCG 定位授权

#### Scenario: 首次进入 UCG 仍允许首刷

- **WHEN** 用户会话内首次横滑进入 UCG 且资格合格
- **THEN** 客户端 MAY 挂载 `UcgShell` 并执行广场「推荐」初始 `_load(refresh: true)`（或等价）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-interactions -->

### Requirement: MVP interactions SHALL include like, comment, delete own comment, long-press undo own like

The app SHALL support **voting** on debate posts (square inline and detail), **commenting** as arguments (square inline expand, detail full list, profile list hidden), deleting own comments, and follow/unfollow on detail header. **Moment** posts SHALL retain liking from detail page; feed cards for moment MAY show read-only like count. **Debate** feed cards MUST NOT perform like API. Long-press undo own like applies to moment only. Block and report MUST NOT be included in MVP.

辩论帖须支持投票与论点评论；moment 保留点赞；辩论 Feed MUST NOT 调用 like API。

#### Scenario: 详情页 moment 点赞

- **WHEN** 已登录用户在 **moment** 详情页点击心形

- **THEN** App SHALL 调用 `POST/DELETE /posts/{id}/like` 并更新 UI

#### Scenario: Feed 辩论卡只读点赞展示

- **WHEN** 用户在广场查看辩论帖

- **THEN** App MUST NOT 展示点赞 UI 且 MUST NOT 调用 like API

#### Scenario: 详情页评论

- **WHEN** 已登录用户在详情页通过 overflow Comment 或底部输入框提交评论

- **THEN** App SHALL 调用 `POST /posts/{id}/comments` 并 append 至全量评论列表

#### Scenario: 删除自己的评论

- **WHEN** 用户在本人评论上触发删除

- **THEN** App SHALL 调用 `DELETE /comments/{commentId}` 并从列表移除

### Requirement: Interactions SHALL require login

Vote, like (moment only), and comment actions MUST require logged-in session with non-zero wxId. Device-only sessions SHALL show bind-wechat gate per `ucg-wxid-identity`.

投票、评论、moment 点赞均须登录且 wxId 非零。

#### Scenario: 未登录投票

- **WHEN** 未登录用户点击辩论 VS 条

- **THEN** App SHALL 引导登录

#### Scenario: 未登录点赞

- **WHEN** 未登录用户对 moment 帖点击点赞

- **THEN** App SHALL 引导登录

### Requirement: Feed posts SHALL expose likedByMe for authenticated viewers

When feed or `GET /posts/{id}` carries logged-in wxId, responses SHALL include `likedByMe` per post. Client SHALL drive feed card heart and detail heart highlight from this field after load/reload.

#### Scenario: 已登录重新进入广场
- **WHEN** 已登录用户点赞后重新加载 Feed 或详情
- **THEN** UI SHALL 展示已赞态心形

### Requirement: Detail page SHALL show full liker avatars without count and full comments without folding

`UcgPostDetailScreen` for **moment** posts SHALL load and display all likers as an avatar grid beside a heart icon reflecting `likedByMe`, without numeric like count. For **debate** posts, the detail header MUST show `UcgDebateVsBar` instead of liker grid. Comments (arguments) SHALL list **all** items without fold for both types. There SHALL be no「共 N 条评论」title row.

moment 详情展示点赞头像区；debate 详情以 VS 条替代；评论均全量无折叠。

#### Scenario: 辩论详情无点赞区

- **WHEN** 用户打开辩论帖详情

- **THEN** UI SHALL 展示 `UcgDebateVsBar` 且 MUST NOT 展示点赞头像网格

#### Scenario: 评论全量展示

- **WHEN** 帖子评论数大于 5

- **THEN** 详情页 SHALL 默认展示全部评论且无折叠控件

### Requirement: Long-press comment SHALL prefill reply with @nickname wire format

On detail page, long-pressing a comment SHALL open the comment composer with wire text prefilled `@${authorNickname}#${authorWxId} ` (trailing space) when wxId is known, else `@${authorNickname} `. User MAY edit before send. Mention text SHALL be included in `POST /posts/{id}/comments` body for server mention parsing.

#### Scenario: 长按他人评论回复
- **WHEN** 用户在详情页长按**他人**评论
- **THEN** App SHALL 弹出输入框且 wire 内容预填 `@昵称#wxId `（有 wxId 时）

#### Scenario: 长按本人评论删除
- **WHEN** 用户在详情页长按**本人**评论
- **THEN** App SHALL 在评论上方展示删除操作（图标 +「删除」标签，与详情 ··· 菜单项样式一致）且 SHALL NOT 预填 @ 回复
- **AND WHEN** 用户点击该删除操作
- **THEN** App SHALL 立即调用 `DELETE /comments/{commentId}` 且无二次确认弹窗

#### Scenario: 禁止 @ 自己
- **WHEN** 用户发送的评论 mention 指向当前登录 wxId
- **THEN** App SHALL strip 该 @ 片段且 POST body SHALL NOT 含 `@自己#wxId`

### Requirement: Comment composer SHALL separate display layer from submit wire for @mentions

The detail comment composer and comment list display layer SHALL show `@nickname` only (strip `#wxId` suffix). The submitted `POST /posts/{id}/comments` body SHALL retain `@nickname#wxId` wire tokens. `@mention` spans in the composer SHALL be visually highlighted. Backspace at the end of or inside a mention token SHALL delete the entire `@nickname#wxId` segment (including trailing space) atomically in one keystroke.

#### Scenario: 展示层隐藏 wxId
- **WHEN** 用户在 Composer 或评论列表查看含 `@昵称#123` 的内容
- **THEN** UI SHALL 仅渲染 `@昵称`

#### Scenario: 提交层保留 wxId
- **WHEN** 用户发送含 @ 回复的评论
- **THEN** POST body SHALL 含 `@昵称#wxId` 供服务端解析

#### Scenario: @ 高亮
- **WHEN** Composer 含有效 @ mention
- **THEN** `@昵称` 片段 SHALL 以主题色或 TextSpan 高亮

#### Scenario: Backspace 原子删除 mention
- **WHEN** 光标位于 `@昵称#wxId ` 块内或块尾且用户按 Backspace
- **THEN** App SHALL 一次删除整段 mention（含 `#wxId` 与尾空格）

### Requirement: Post author SHALL delete own post from detail only

Delete post control SHALL appear on detail page only when viewer is post author. Feed cards SHALL NOT expose delete. Successful delete SHALL pop detail and invalidate feed providers.

#### Scenario: 作者删除帖子
- **WHEN** 作者在详情页点击删除并确认
- **THEN** App SHALL 调用 `DELETE /posts/{id}` 并返回上一页

#### Scenario: 非作者无删除
- **WHEN** 非作者查看详情
- **THEN** UI SHALL NOT 展示删除按钮

### Requirement: Post detail SHALL use immersive chromeless layout with blurred background

`UcgPostDetailScreen` SHALL NOT use a standard Material AppBar or bottom TabBar. The page SHALL render a full-bleed blurred background derived from theme shell color, first post image, or video poster/thumbnail. Post content SHALL NOT sit inside a rounded card container. Top overlay SHALL provide: back control, author avatar, nickname, and follow pill (solid primary **关注** vs outlined **已关注** styles). A time/IP row SHALL align「···」to the far right opening a detached Like/Comment/Delete floating pill with **icon + Chinese label** per action (see labeled action menu requirement). Square feed and 我的动态 MUST share this single detail implementation.

#### Scenario: 无 AppBar 沉浸式详情
- **WHEN** 用户从广场或我的动态进入帖子详情
- **THEN** 页面 SHALL 无传统 AppBar/TabBar 且背景为模糊图/主题色

#### Scenario: 顶栏关注 pill
- **WHEN** 已登录用户查看他人帖子详情且未关注作者
- **THEN** 顶栏 SHALL 展示实心「关注」pill；已关注时 SHALL 展示「已关注」浅色描边样式

#### Scenario: 时间行菜单
- **WHEN** 用户点击详情页时间行右侧「···」
- **THEN** App SHALL 展示带中文标签（点赞、评论、及作者时的删除）的 Like/Comment/Delete 浮层 pill

### Requirement: Detail time-row action menu pill SHALL show icon with Chinese labels

详情页时间行 `UcgMomentsActionMenu` 展开后的 detached pill MUST 为每个操作项同时展示图标与中文标签，横向排列（图标在左、标签在右）。点赞项标签 MUST 为「点赞」；评论项 MUST 为「评论」；删除项（仅作者可见时）MUST 为「删除」。已赞态 MAY 将心形图标切换为实心并用主题色高亮，但标签文案 MUST 仍为「点赞」。每项整行（图标+标签）MUST 可点击并触发与现有一致的回调；浮层 MUST 保留点外收起行为。

#### Scenario: 非作者展开菜单见点赞与评论标签
- **WHEN** 已登录用户查看他人帖子详情并点击时间行右侧「··」
- **THEN** 浮层 pill SHALL 展示两项：带「点赞」标签的点赞项、带「评论」标签的评论项
- **AND** pill SHALL NOT 展示删除项

#### Scenario: 作者展开菜单见三项标签
- **WHEN** 作者查看自己的帖子详情并点击时间行右侧「··」
- **THEN** 浮层 pill SHALL 展示三项：「点赞」「评论」「删除」，均含对应图标与中文标签

#### Scenario: 点击带标签的操作项
- **WHEN** 用户点击浮层中带标签的任一项
- **THEN** App SHALL 收起浮层并执行对应操作（点赞/打开评论/确认删除动态）

### Requirement: Detail post body SHALL collapse beyond five lines with one-way expand

`UcgPostDetailScreen` SHALL display `post.text` collapsed to at most **five lines** when longer. When collapsed text exceeds five lines, UI SHALL show tappable「展开」below the text. Tapping SHALL reveal the full body and SHALL NOT offer「折叠」. When text fits within five lines, UI SHALL NOT show「展开」.

#### Scenario: 长正文默认折叠
- **WHEN** 帖子正文在详情页布局宽度下超过 5 行
- **THEN** UI SHALL 展示前 5 行与「展开」链接

#### Scenario: 短正文无展开
- **WHEN** 正文不超过 5 行
- **THEN** UI SHALL 全量展示且 SHALL NOT 显示「展开」

#### Scenario: 展开后无折叠
- **WHEN** 用户点击「展开」
- **THEN** UI SHALL 展示全文且 SHALL NOT 显示「折叠」
---
---
---
---
---

### Requirement: Debate posts SHALL use vote instead of like

For `type=debate` posts, the app MUST NOT render like buttons, like counts, or liker avatar grids. Interaction MUST use vote via `UcgDebateVsBar` on square (interactive) and detail (interactive). Moment posts SHALL retain existing like behavior.

辩论帖 MUST 以投票替代点赞；moment 保持点赞。

#### Scenario: 广场辩论卡无点赞

- **WHEN** 用户浏览广场辩论帖

- **THEN** UI MUST NOT 展示心形或 likeCount

#### Scenario: 详情辩论帖可投票

- **WHEN** 已登录用户打开辩论帖详情

- **THEN** 详情 SHALL 展示 `UcgDebateVsBar` 且 `interactive=true`

### Requirement: Debate posts SHALL disable like interactions

Debate posts (both labels non-empty) MUST NOT expose like button or call like API on 广场 debate cards and detail. Moment cards on 广场 MUST NOT show like controls on debate posts.

辩论帖 MUST 禁用点赞；moment 帖在广场可就地点赞。

#### Scenario: 辩论卡无点赞

- **WHEN** 用户浏览广场辩论全宽卡
- **THEN** UI MUST NOT 展示可点的点赞控件

#### Scenario: moment 卡 meta 行就地 toggle 点赞

- **WHEN** 用户在广场 moment 卡 meta 行点击心形
- **THEN** App SHALL 调用 `POST/DELETE /posts/{id}/like` 并 optimistic 更新 `likedByMe` 与 `likeCount`
- **AND** MUST NOT 导航详情页
- **AND** 0 赞时 MUST 仍展示空心 ♡；已赞 MUST 展示实心 ♥
- **AND** `likeCount > 0` 时 MUST 在心形左侧展示数字；MUST NOT 展示「0」

#### Scenario: moment 卡其他区域进详情

- **WHEN** 用户点击 moment 卡正文、媒体或 meta 行左侧（非心形热区）
- **THEN** App SHALL 打开 `UcgPostDetailScreen`

### Requirement: Square debate cards SHALL vote inline

Debate full-width cards on 广场 MUST allow vote via `UcgDebateVsBar` without navigating to detail. Moment cards MUST navigate to detail on card tap per masonry rules.

辩论卡 MUST 就地投票；moment 卡 MUST 进详情。

#### Scenario: 辩论卡点击 VS 不跳详情

- **WHEN** 用户在辩论卡点击 VS 色带
- **THEN** App SHALL 提交投票
- **AND** MUST NOT push 详情页

#### Scenario: moment 卡点击进详情

- **WHEN** 用户点击 moment masonry 卡空白或媒体
- **THEN** App SHALL 打开 `UcgPostDetailScreen`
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

<!-- migrated-from: ucg-invite-center -->

### Requirement: Profile shows invite code entry
The client SHALL show the current user's invite code on the UCG profile ("我的") surface and SHALL open an invite detail screen on tap. The detail screen MUST explain that the code lets friends unlock invite-capable features (prediction +1 per redeem) and MUST list invitees with UCG nickname and redeem time from the cash invitees API.

#### Scenario: Open invite detail
- **WHEN** the owner taps the invite code on 我的
- **THEN** the app navigates to the invite detail with explanation and invitee list

#### Scenario: Empty invitees
- **WHEN** redeemedCount is 0
- **THEN** the list MAY be empty with a clear empty state
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-local-video-fullscreen -->

### Requirement: Android local fullscreen video SHALL letterbox centered

On Android, when `showUcgVideoFullscreen` plays a local `filePath` or `contentUri` via the native `UcgAndroidLocalVideoView` / `VideoView` path, the visible video frame MUST be scaled with **contain** fit and centered both horizontally and vertically within the fullscreen black container. Letterbox padding MUST be symmetric (equal top/bottom or equal left/right), matching the visual behavior of CDN fullscreen playback that uses `Center` + `AspectRatio` + `VideoPlayer`.

Android 本地全屏预览（原生 `VideoView` 路径）必须按 contain 缩放并在黑色全屏容器内水平、垂直居中；黑边必须对称，视觉与 CDN 全屏（`Center` + `AspectRatio`）一致。不得再出现仅贴顶、下方大块黑边而不对称的布局。

#### Scenario: Compose local video fullscreen is centered

- **WHEN** 用户在发布/编辑动态页选中本地视频（尚未上传或仅有 `localPath`）并点击预览播放
- **THEN** 全屏播放器 SHALL 将视频画面居中显示
- **AND** 若视频宽高比与屏幕不一致，上下或左右黑边 SHALL 对称

#### Scenario: Album asset preview local video is centered

- **WHEN** 用户在 `UcgAlbumPickerScreen` 点击本地视频缩略图进入全屏预览
- **THEN** 视频画面 SHALL 同样居中 contain，不得贴顶

#### Scenario: Landscape video on portrait screen

- **WHEN** 竖屏设备全屏播放横屏拍摄的本地视频
- **THEN** 视频 SHALL 按宽度 fit 并在垂直方向居中
- **AND** 顶部与底部黑边高度 SHALL 近似相等

#### Scenario: CDN fullscreen behavior unchanged

- **WHEN** 全屏播放使用 `videoUrl`（CDN/远程）而非仅本地路径
- **THEN** 现有 `video_player` 全屏居中行为 MUST 保持不变
- **AND** 本需求 MUST NOT 强制 Android 本地路径改用 ExoPlayer 作为主播放器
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

<!-- migrated-from: ucg-location-consent -->

### Requirement: UCG location consent SHALL gate coordinate reads with stated purpose

The client MUST expose a single UCG location consent entry (e.g. `ensureUcgLocationForDistance`) used before reading device coordinates for UCG feed/post APIs. On native mobile, when permission is not yet granted and the user has not denied location for the current app process, the client SHALL show an in-app rationale dialog stating that location is used to display distance to posts (e.g.「用于展示动态与你的距离；拒绝后仍可使用，只是不显示距离」) before calling the system location permission request. On Web, the helper MUST return null without prompting.

客户端 MUST 提供统一的 UCG 定位同意入口；原生端在未授权且本进程尚未拒绝时，必须先展示用途说明对话框，再调用系统定位权限；Web MUST 直接返回 null。

#### Scenario: 首次进入需定位场景展示说明

- **WHEN** 用户在原生 App 首次触发需坐标的 UCG 操作且 `checkPermission` 为 denied
- **THEN** App SHALL 先展示 in-app 用途说明对话框
- **AND** 用户确认后才 SHALL 调用系统 `requestPermission`

#### Scenario: 本进程已拒绝不再弹系统框

- **WHEN** 用户在本 App 进程内已拒绝定位且再次触发需坐标的 UCG 操作
- **THEN** App MUST NOT 再次调用 `requestPermission`
- **AND** App SHALL 返回 null 坐标并继续无 lat/lng 的 API 调用

#### Scenario: 永久拒绝仅引导设置

- **WHEN** `checkPermission` 为 deniedForever
- **THEN** App MUST NOT 调用 `requestPermission`
- **AND** App SHALL 返回 null 坐标

### Requirement: Square entry SHALL offer settings hint after location denial

When the user has denied UCG location for the current process or has `deniedForever`, and the user enters the UCG square tab with no available coordinates, the client SHALL display a non-blocking「去设置」 affordance (banner, chip, or equivalent) on the square surface. Tapping it MUST open system app settings. The client MUST NOT block feed loading while the hint is shown.

当用户已拒绝定位并进入广场 Tab 且无可用坐标时，客户端 MUST 在广场界面展示非阻塞的「去设置」入口；点击 MUST 跳转系统设置；Feed 加载 MUST NOT 被阻断。

#### Scenario: 拒绝后进广场展示去设置

- **WHEN** 用户在本进程内拒绝定位后进入 UCG 广场 Tab
- **THEN** App SHALL 展示「去设置」入口
- **AND** App SHALL 仍加载推荐 Feed（无 lat/lng）

#### Scenario: 点击去设置

- **WHEN** 用户点击「去设置」
- **THEN** App MUST 打开系统 App 设置页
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

### Requirement: Store release builds MUST NOT ship the geolocator native SDK while UCG location is stubbed

While UCG location is product-disabled (Dart stub / no live GPS), the client MUST NOT depend on the `geolocator` package in `pubspec` for store release builds, and the release APK MUST NOT contain the `com.baseflow.geolocator` native plugin. Call sites MAY keep calling `ensureUcgLocationForDistance` (or equivalent), which MUST return null without requesting location permission or reading coordinates. Re-enabling UCG location MUST restore the SDK, Manifest location permissions, and privacy disclosure before shipping a GPS-enabled build.

在 UCG 定位为桩/未启用期间，上架 release MUST NOT 依赖 `geolocator`，正式 APK MUST NOT 含该原生插件；定位入口 MUST 安全返回 null。重开 UCG 定位前 MUST 恢复 SDK、权限与隐私披露。

#### Scenario: Stub returns null without permission prompt

- **WHEN** 业务调用 UCG 定位入口且定位为发布桩实现
- **THEN** 客户端 MUST 返回 null 坐标
- **AND** MUST NOT 弹出定位用途框或系统定位权限请求

#### Scenario: Release APK has no geolocator plugin

- **WHEN** 对用于上架的 Android release APK 检查插件/类名
- **THEN** MUST NOT 发现 `com.baseflow.geolocator`（或等价 geolocator_android 插件注册）

<!-- migrated-from: ucg-messages-ws-status -->

### Requirement: Messages tab SHALL show UCG chat WebSocket connecting and failed states

While the user is on `UcgMessagesTab` with a logged-in bound wxId and the UCG home session is active, the client MUST show an inline status banner above the conversation list that reflects `UcgRepository` / chat `WsConnectionPhase`: **connecting** when phase is `autoReconnecting`, or `disconnected` while connection remains desired; **failed** when phase is `gaveUp`. When phase is `ready`, the banner MUST NOT show. The client MUST NOT change `ResilientWebSocketClient` retry, strike, or gaveUp policy for this requirement—UI mapping only.

已登录且 wx 已绑定、UCG 主壳会话已激活时，消息 Tab **必须**在会话列表上方展示 chat WS 连接态：连接中（`autoReconnecting`，或 desired 仍为 true 时的 `disconnected`）、连接失败（`gaveUp`）；`ready` 时 **必须 NOT** 展示横条。本需求 **不得** 修改传输层重试 / strike / gaveUp 策略。

#### Scenario: 连接中展示横条

- **WHEN** 用户在消息 Tab 且 chat WS phase 为 `autoReconnecting`
- **THEN** 客户端 MUST 展示连接中文案横条（如「正在连接…」/「正在重连…」）
- **AND** MUST NOT 因展示横条而改变 strike 或退避参数

#### Scenario: 连接失败展示横条

- **WHEN** 用户在消息 Tab 且 chat WS phase 为 `gaveUp`
- **THEN** 客户端 MUST 展示连接失败横条
- **AND** 用户点击横条 MUST 调用既有 `reconnectChatWebSocket(resetStrike: true)`（或等价 resetStrike+reconnect）
- **AND** MUST NOT 引入新的自动 SilentHeal 预算逻辑

#### Scenario: ready 隐藏横条

- **WHEN** chat WS phase 变为 `ready`
- **THEN** 消息 Tab 连接态横条 MUST 消失

#### Scenario: 未激活会话不误报

- **WHEN** 用户未登录、wx 未绑定、或 UCG 主壳会话未激活
- **THEN** 消息 Tab MUST NOT 展示「连接失败」横条误导用户
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-notifications -->

### Requirement: Notification insert SHALL snapshot post cover thumb at write time

Each notification row written by `NotifyOnComment` (for `comment_on_post` and `mention_in_comment`) and `NotifyOnVote` (for `debate_vote`) SHALL include denormalized post cover fields: `post_thumb_url` VARCHAR(512) and `post_media_kind` TINYINT where `0=none`, `1=image`, `2=video`, `3=debate_topic` (text snapshot or rendered thumb URL). For debate posts without media, ucg-service SHALL set `post_media_kind=3` and `post_thumb_url` to a topic-derived snapshot URL or designated debate placeholder CDN path.

通知写入须快照封面；辩论帖无媒体时使用 `post_media_kind=3` 与话题衍生缩略图。

#### Scenario: 图片帖通知封面

- **WHEN** 被评论 moment 帖首条媒体为图片（`media_kind=1`）

- **THEN** 写入的 `post_thumb_url` SHALL 等于 `BuildImageThumbnailURL(objectKey)` 且 `post_media_kind=1`

#### Scenario: 辩论帖投票通知缩略

- **WHEN** 写入 `debate_vote` 通知且帖为 `type=debate` 无媒体

- **THEN** `post_media_kind` SHALL 为 `3`
- **AND** `post_thumb_url` SHALL 非空（话题摘要图或统一辩论占位图）

#### Scenario: 无媒体 moment 帖

- **WHEN** moment 帖子无 `ucg_post_media` 行

- **THEN** `post_thumb_url` SHALL 为空串且 `post_media_kind=0`

### Requirement: Notification list SHALL NOT batch-enrich posts on read

`GET /notifications/comments` SHALL return stored `postThumbUrl` and `postMediaKind` from each notification row. The list handler MUST NOT batch `loadPostMedia`, join `ucg_post`, or recompute thumbs at read time.

#### Scenario: 列表直接返回快照字段
- **WHEN** 客户端分页拉取互动消息
- **THEN** 每条 DTO SHALL 含 `postThumbUrl` / `postMediaKind` 且值来自 DB 列而非运行时 enrich

### Requirement: ucg-service SHALL persist comment and mention notifications in ucg_notification

The backend MUST store in-app notifications for post comments and `@` mentions in a dedicated `ucg_notification` table. Each row SHALL include at minimum: `id`, `recipient_wx_id`, `type` (`comment_on_post` | `mention_in_comment`), `post_id`, `comment_id`, `actor_wx_id`, `preview` (comment excerpt), `read_at` (nullable), and `created_at`. Notifications MUST NOT create or send 1:1 DM conversations (Option A: inbox-only).

#### Scenario: 评论通知写入
- **WHEN** 用户 A 在用户 B 的帖子下发表评论且 A ≠ B
- **THEN** ucg-service SHALL 插入一条 `type=comment_on_post`、`recipient_wx_id=B` 的通知记录

#### Scenario: @ 提及通知写入
- **WHEN** 评论内容解析出 @ 用户 C 且 C ≠ 评论者
- **THEN** ucg-service SHALL 插入一条 `type=mention_in_comment`、`recipient_wx_id=C` 的通知记录

#### Scenario: 不自动发私信
- **WHEN** AddComment 触发任意通知
- **THEN** ucg-service SHALL NOT 调用 `POST /conversations` 或向被 @ 用户发送聊天消息

### Requirement: AddComment SHALL trigger notification hooks with self-skip rules

On successful `POST /posts/{id}/comments`, ucg-service SHALL asynchronously or synchronously: (1) notify the post author when commenter ≠ author; (2) parse `@mentions` in `content` and notify each distinct mentioned user except the commenter. Duplicate recipients for the same comment SHALL receive at most one row per `(recipient, comment_id, type)` tuple.

#### Scenario: 作者评论自己的帖
- **WHEN** 帖子作者在自己帖子下评论
- **THEN** ucg-service SHALL NOT 为 `comment_on_post` 向该作者写入通知

#### Scenario: 评论者 @ 自己
- **WHEN** 评论内容 @ 了评论者本人
- **THEN** ucg-service SHALL NOT 向评论者写入 `mention_in_comment`

### Requirement: Clients SHALL list comment notifications via paginated REST API

Authenticated users MUST be able to fetch inbox items via `GET /ucg/app/api/notifications/comments?page=&pageSize=`. Response SHALL include `list[]` with notification DTOs (actor profile enrichment, `postId`, `commentId`, `type`, `preview`, `read`, `createdAt`) and MAY include `unreadCount`. Gateway SHALL require Bearer for this route (no anonymous access).

#### Scenario: 分页拉取互动消息
- **WHEN** 已登录用户请求 `GET /notifications/comments?page=1&pageSize=20`
- **THEN** 响应 SHALL 按 `created_at` 降序返回通知列表及分页元数据

#### Scenario: 未登录不可访问
- **WHEN** 请求不带有效 Bearer
- **THEN** gateway SHALL 返回 401

### Requirement: Clients SHALL mark comment notifications as read

ucg-service SHALL expose `POST /ucg/app/api/notifications/comments/read` accepting `{ "ids": [number] }` and/or `{ "all": true }` to set `read_at` for the authenticated recipient. Only rows owned by the caller's wxId SHALL be updated.

#### Scenario: 标记单条已读
- **WHEN** 用户 POST read body 含某通知 id
- **THEN** 该条 `read_at` SHALL 被设置且后续列表 `read=true`

#### Scenario: 全部已读
- **WHEN** 用户 POST `{ "all": true }`
- **THEN** 该用户所有未读 comment/mention 通知 SHALL 标记已读
---

### Requirement: NotifyOnComment SHALL trigger launcher badge push after notification insert

After `NotifyOnComment` successfully inserts one or more `ucg_notification` rows (`comment_on_post` or `mention_in_comment`), ucg-service MUST invoke the launcher badge push hook: send a visible push to the recipient's registered devices with alert body derived from actor nickname (e.g.「{nickname}评论了你的动态」) and `badge = ComputeTotalUnread(recipient_wx_id)`. This MUST occur in the same business flow as notification insert and MUST NOT be skipped when the recipient is WebSocket-connected.

`NotifyOnComment` 成功写入通知行后，必须触发启动器角标可见推送（含 actor 昵称文案与绝对 badge）；收件人 WS 在线时仍须推送。

#### Scenario: 评论帖主后推送

- **WHEN** 用户 A 评论用户 B 的帖子且插入 `comment_on_post` 通知
- **THEN** ucg-service SHALL 向 B 的已注册设备发送可见推送
- **AND** `badge` SHALL 反映 B 更新后的 `totalUnread`

#### Scenario: @ 提及后推送

- **WHEN** 评论解析出 @用户 C 且插入 `mention_in_comment` 通知
- **THEN** ucg-service SHALL 向 C 发送可见推送

#### Scenario: 作者评论自己帖不推送

- **WHEN** 帖子作者在自己帖下评论且不插入通知行
- **THEN** ucg-service SHALL NOT 为此事件发送启动器推送

#### Scenario: 标记已读后发静默推送

- **WHEN** 用户通过 `POST /notifications/comments/read` 减少未读互动数
- **THEN** ucg-service SHALL 按 `ucg-launcher-badge-push` 静默 badge 规则发送推送

### Requirement: HTTP 未读校准 MUST 合并并发触发

The client SHALL coalesce concurrent HTTP unread calibration (`syncUcgUnreadFromServer` or equivalent) so that overlapping triggers within the same in-flight window share one round of `GET /conversations` (page 1) and one `GET /notifications/comments` (page 1). If additional sync requests arrive while that round is in flight, the client MUST run **one** follow-up calibration after the in-flight round completes so that later authority (e.g. mark-read) is not discarded by joining a stale in-flight Future alone.

当 `syncUcgUnreadFromServer` 因 App `resumed`、已读、消息刷新、进消息 Tab 等被并发触发时，客户端 MUST 合并为同一 in-flight 任务；若 in-flight 期间又有校准请求，完成后 MUST 再跑至多一轮补校准，MUST NOT 仅 await 旧 Future 导致已读后的权威结果丢失。

#### Scenario: Web 失焦再获焦不重复校准

- **WHEN** 用户在 Web 上先点击浏览器外部使应用失焦，再点击页面空白区域使应用 `resumed`
- **THEN** 未读 HTTP 校准 MUST 至多执行合理轮次（无未决脏标记时 1 轮；有未决时 1+1 补跑）
- **AND** MUST NOT 因链式回调无界叠加为大量相同接口请求

#### Scenario: 并发 sync 调用共享同一 Future

- **WHEN** 同一帧或短窗口内多处调用 `syncUcgUnreadFromServer` 且无后续未决
- **THEN** 实现 MUST 复用同一 in-flight Future
- **AND** 完成后所有调用方 MUST 观察到一致的未读计数结果

#### Scenario: in-flight 期间已读后补跑

- **WHEN** 一轮 `syncUcgUnreadFromServer` 正在进行
- **AND** 期间用户成功 `markConversationRead` 并再次请求校准
- **THEN** 客户端 MUST 在当前 in-flight 结束后再执行至少一轮 HTTP 校准
- **AND** `ucgUnreadCountProvider` MUST 反映已读后的服务端权威值（不为虚高乐观值）

### Requirement: Interaction inbox SHALL support debate_vote notification type

The existing UCG interaction notification inbox (方案 A) MUST accept `type=debate_vote` rows. List UI MUST render copy indicating who voted and which side label was chosen. Tapping MUST navigate to the debate post detail.

互动收件箱 MUST 支持 `debate_vote` 类型并跳转辩论详情。

#### Scenario: 展示投票通知

- **WHEN** 收件箱含 `debate_vote` 且投票者昵称为「小红」、side 为 left、标签为「母乳」

- **THEN** 文案 SHALL 表明「小红」支持了「母乳」或同等语义

#### Scenario: 点击投票通知

- **WHEN** 用户点击 `debate_vote` 通知行

- **THEN** App SHALL 打开对应 `UcgPostDetailScreen`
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

<!-- migrated-from: ucg-post-comment -->

### Requirement: Post comment SHALL use full overlay editor with send label

For `ucg.post.comment`, attach MUST use default config: `showEmoji`, `showInputField`, and `showConfirmButton` true; `showMultimedia` false; `confirmLabel` MUST be「发送」. The page comment field MUST be read-only while editing; overlay confirm MUST invoke comment send.

帖子评论必须使用完整浮层编辑；最右按钮文案为「发送」；页面只读。

#### Scenario: 评论浮层发送
- **WHEN** 用户在评论 Sheet 聚焦且点击浮层「发送」
- **THEN** App SHALL 执行与 Sheet 发送等价的评论提交逻辑

#### Scenario: 评论浮层含 emoji 无多媒体
- **WHEN** 用户在评论 Sheet 聚焦
- **THEN** 浮层 SHALL 展示 emoji 与输入框
- **AND** SHALL NOT 展示多媒体缩略条（`showMultimedia` false）
---
---
---
---
---

### Requirement: Long-press comment SHALL prefill reply with @nickname wire format (variant 2)

On detail page and square inline composer, long-pressing a comment SHALL open the comment composer with wire text prefilled `@${authorNickname}#${authorWxId} ` (trailing space) when wxId is known, else `@${authorNickname} `. User MAY edit before send. Mention text SHALL be included in `POST /posts/{id}/comments` body for server mention parsing.

详情与广场内联输入均须支持长按评论预填 @ 回复。

#### Scenario: 长按他人评论回复

- **WHEN** 用户在详情页或广场内联区长按**他人**评论

- **THEN** App SHALL 弹出输入框且 wire 内容预填 `@昵称#wxId `（有 wxId 时）

#### Scenario: 长按本人评论删除

- **WHEN** 用户在详情页长按**本人**评论

- **THEN** App SHALL 在评论上方展示删除操作且 SHALL NOT 预填 @ 回复

### Requirement: Comment composer SHALL separate display layer from submit wire for @mentions (variant 2)

The comment composer and comment list display layer on square and detail SHALL show `@nickname` only (strip `#wxId` suffix). The submitted `POST /posts/{id}/comments` body SHALL retain `@nickname#wxId` wire tokens. `@mention` spans in the composer SHALL be visually highlighted. Backspace at the end of or inside a mention token SHALL delete the entire segment atomically.

展示层隐藏 wxId；提交层保留 wire；广场与详情行为一致。

#### Scenario: 展示层隐藏 wxId

- **WHEN** 用户在 Composer 或评论列表查看含 `@昵称#123` 的内容

- **THEN** UI SHALL 仅渲染 `@昵称`

#### Scenario: 提交层保留 wxId

- **WHEN** 用户发送含 @ 回复的评论

- **THEN** POST body SHALL 含 `@昵称#wxId` 供服务端解析

### Requirement: Arguments display SHALL differ by surface for debate posts

Debate post comments (arguments) MUST use existing flat comment API and `@mention` wire format. Display rules: **square feed** — inline first 5 with expand for remainder; **profile timeline** — MUST NOT show argument list on debate cards; **detail** — show all arguments without folding per `ucg-interactions`.

辩论论点复用评论 API；广场内联可展开；个人列表隐藏；详情全量。

#### Scenario: 广场展开论点

- **WHEN** 辩论帖有 8 条评论且用户在广场点击「展开」

- **THEN** 卡片 SHALL 就地展示全部 8 条且 MUST NOT 跳转详情

#### Scenario: 个人时间线隐藏论点

- **WHEN** 用户在个人主页时间线浏览 debate 帖

- **THEN** 卡片 MUST NOT 渲染论点列表

### Requirement: v1 comment items SHALL expose debate vote side

v1 `UcgCommentItem` MUST include optional `voteSide` (`left`|`right`) and `voteSideLabel` (human-readable stance label snapshot). `GET /ucg/app/api/posts/{id}/comments` and `POST` comment responses MUST populate these fields for debate-post comments. App and mini program MUST call v1 comment endpoints only (`v2: false` / no `/api/v2/` prefix).

v1 评论 MUST 返回 voteSide；客户端 MUST 停用 v2 评论 API。

#### Scenario: 拉取辩论论点含立场

- **WHEN** App 请求 v1 评论列表且帖为辩论帖
- **THEN** 每条已发布评论 MAY 含 `voteSide` 与 `voteSideLabel`
- **AND** App SHALL 解析并展示立场标签

#### Scenario: App 不使用 v2 评论路径

- **WHEN** App 调用 `fetchComments` 或 `addComment`
- **THEN** HTTP path MUST be `/ucg/app/api/posts/{id}/comments`
- **AND** MUST NOT use `/ucg/app/api/v2/posts/{id}/comments`

### Requirement: Debate arguments SHALL load only after viewer voted

For debate posts on 广场 feed cards and detail, the client MUST NOT fetch or display the full comment list until `myVoteSide` is non-empty (except detail author moderation paths unchanged). Feed API MUST NOT supply comment preview arrays.

辩论评论列表 MUST 在投票后才加载；Feed MUST NOT 带评论预览。

#### Scenario: 详情页未投票不拉评论

- **WHEN** 用户打开辩论帖详情且未投票
- **THEN** App SHALL NOT 展示论点列表
- **AND** MAY 展示 VS 条引导投票

#### Scenario: 投票后拉评论

- **WHEN** 用户完成投票
- **THEN** App SHALL 调用 v1 评论 GET 并渲染论点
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

<!-- migrated-from: ucg-profile -->

### Requirement: 我的页 SHALL use Xiaohongshu-style profile layout

Profile pages (owner **我的** tab and viewer `UcgUserProfileScreen`) MUST share a single `UcgProfileShell` with `NestedScrollView` + collapsing `SliverAppBar`. When scrolled, the profile header collapses upward; the pinned toolbar SHALL show **only a centered shrunk avatar** and MUST NOT show nickname in the collapsed toolbar. When `kUcgTreasureEnabled` is `true`, both owner and viewer pages MUST expose tabs **动态** and **宝藏**. When `kUcgTreasureEnabled` is `false`, pages MUST show only the posts list (**动态** content) without a `TabBar`, for both owner and viewer. Layout and surfaces MUST follow `ucg-visual-system` minimal style.

资料壳层在宝藏开关开启时为「动态」「宝藏」双 Tab；关闭时仅展示动态列表（主人与访客一致）。

#### Scenario: 折叠顶栏仅头像
- **WHEN** 用户在资料页向上滚动使 header 折叠
- **THEN** 顶栏 SHALL 在居中位置展示缩小头像
- **AND** 顶栏 SHALL NOT 展示昵称文字

#### Scenario: 展开态完整资料
- **WHEN** 用户位于资料页顶部或未折叠状态
- **THEN** UI SHALL 展示头像、昵称、简介、统计与操作区（主人/访客按模式区分）

#### Scenario: 他人主页与我的页一致（宝藏关闭）
- **WHEN** `kUcgTreasureEnabled` 为 `false` 且用户打开我的 Tab 或 `UcgUserProfileScreen`
- **THEN** UI SHALL 仅展示动态帖子列表
- **AND** UI SHALL NOT 展示「宝藏」Tab

#### Scenario: 宝藏关闭时资料头与动态列表无额外间距
- **WHEN** `kUcgTreasureEnabled` 为 `false` 且用户位于资料页顶部
- **THEN** 资料卡片与动态列表之间 SHALL NOT 为原 TabBar 预留额外空白高度
- **AND** `NestedScrollView.body` SHALL 直接挂载动态列表（非单 Tab `TabBarView`）
- **AND** `NestedScrollView.floatHeaderSlivers` SHALL 为 `false`
- **AND** 动态列表 SHALL NOT 遮挡资料卡操作区（关注/私信等）

#### Scenario: 他人主页关注按钮可点击
- **WHEN** 用户打开他人 `UcgUserProfileScreen` 且 `kUcgTreasureEnabled` 为 `false`
- **THEN** 展开态关注与私信按钮 SHALL 不被动态列表遮挡
- **AND** 资料头 `expandedHeight` SHALL 容纳含操作行的资料卡（含简介时增高）

#### Scenario: 编辑资料
- **WHEN** 已登录用户在**主人态**修改昵称/头像/简介并保存
- **THEN** App SHALL 调用 `PUT /ucg/app/api/profile/me` 并展示审核中或成功状态

#### Scenario: 我的动态点击进详情
- **WHEN** 用户在动态列表点击帖子行或图片
- **THEN** App SHALL 打开与广场相同的沉浸式详情页

### Requirement: Profile viewing SHALL gate edits to owner

Only the profile owner SHALL see edit controls. Other users' profiles MAY be viewed read-only via `GET /profile/{wxId}` when API allows (including anonymous when gateway whitelist enabled).

#### Scenario: 查看他人主页
- **WHEN** 用户从 Feed 点击他人头像（`authorWxId`）
- **THEN** App SHALL 打开只读 profile 页（`GET /profile/{wxId}`），且 SHALL NOT 显示编辑按钮

### Requirement: Profile API SHALL expose social stats and avatar update

`GET /profile/me` and `GET /profile/{wxId}` responses SHALL include `followingCount`, `followerCount`, and `postCount` when computed server-side. Authenticated requests to `GET /profile/{wxId}` SHALL include `isFollowing` for the viewer relative to the profile owner. Avatar change on 我的页 SHALL use single-image picker (`pickImage`) and `PUT /profile/me` with `avatarKey`. When `avatarKey` is present, responses MUST also include `avatarThumbnailUrl` built server-side via `BuildImageThumbnailURL` for list-surface display alongside full-resolution `avatarUrl` for profile header/home only.

#### Scenario: 我的页关注数展示
- **WHEN** 已登录用户打开「我的」且已关注他人
- **THEN** 关注 stat chip SHALL 显示服务端 `followingCount`（非零），关注/取关后 SHALL 刷新

#### Scenario: 点头像换头像
- **WHEN** 已绑定微信用户在「我的」页点击头像并选择图片
- **THEN** App SHALL 打开系统选图器、上传并调用 `PUT /profile/me` 更新头像

#### Scenario: 他人主页取关
- **WHEN** 已登录用户打开已关注用户的主页
- **THEN**「关注」按钮 SHALL 展示「已关注」且为浅色底；点击后 SHALL 调用 `DELETE /follow/{wxId}` 并更新为实心「关注」

#### Scenario: Profile header avatar uses full resolution
- **WHEN** 「我的」或他人主页头部展示头像（`ucg_profile_header.dart`）
- **THEN** App SHALL 加载全分辨率 `avatarUrl`
- **AND** Client MUST NOT 对 `avatarUrl` 自行追加 OSS resize

#### Scenario: List surface avatars use thumbnail
- **WHEN** Feed 作者头像、点赞网格、关注/粉丝列表、消息 Tab、会话列表、聊天 AppBar 或聊天气泡等列表 surface 展示用户头像
- **THEN** App SHALL 加载 `avatarThumbnailUrl`（或 `peerAvatarThumbnailUrl`）
- **AND** Client MUST NOT 在列表 surface 加载全分辨率 `avatarUrl`

### Requirement: 我的 Tab profile header SHALL omit marketing title and use left-aligned identity layout

The 我的 tab SHALL NOT display the page title「我的」or subtitle「记录与分享你的育儿故事」. Profile header SHALL show avatar left-aligned, nickname to the upper-right of the avatar, a following-count pill chip below nickname (tapping opens follow list per §11.10), and IP location below the chip. Owner SHALL see「编辑资料」instead of follow/DM actions; other users' profiles SHALL show compact「关注」+「私信」action row per interaction rules.

#### Scenario: 我的 Tab 无顶栏营销文案
- **WHEN** 用户打开「我的」Tab
- **THEN** 顶栏 SHALL NOT 展示「我的」标题与「记录与分享你的育儿故事」副标题

#### Scenario: 资料头图布局
- **WHEN** 已登录用户查看「我的」或他人主页
- **THEN** 头像左对齐、昵称在头像右上、关注数 pill 可点击（本人）或只读展示（他人）、IP 属地展示 API 字段或「IP属地：未知」

#### Scenario: 他人主页关注与私信
- **WHEN** 已登录用户打开他人主页且未关注
- **THEN**「关注」按钮 SHALL 实心主色、「私信」浅色透明底；已关注时两按钮均为浅色透明底

### Requirement: UCG UI SHALL use theme tokens instead of hardcoded colors

All widgets under `app/lib/ucg/` SHALL derive foreground, surface, border, scrim, and on-primary colors from `Theme.of(context).colorScheme` and `AppVisualTokens` via `ucg_theme.dart` helpers; hardcoded `Colors.*` and fixed hex values are prohibited except fully transparent sentinels.

#### Scenario: 主题切换下 UCG 可读
- **WHEN** 用户切换喂养主题 preset / 深浅 shell
- **THEN** UCG 卡片、chip、按钮、Feed 灰块与聊天气泡 SHALL 随主题色更新且无硬编码色残留

#### Scenario: 非 classicLight preset 主色与 shell 一致
- **WHEN** 用户选择 softBlue / softGreen 等 swatch preset 或自定义背景色（非 classicLight）
- **THEN** `ColorScheme.primary` SHALL 从当前 bundle 种子推导，且 SHALL NOT 仍固定为性别主色（如女宝红色）

#### Scenario: 昵称编辑图标对齐
- **WHEN** 已绑定用户在「我的」查看资料头
- **THEN** 昵称旁编辑图标 SHALL 紧贴昵称且与昵称文字垂直居中

### Requirement: 我的 Tab SHALL use inline profile editing without separate edit screen

Owner profile SHALL edit nickname via small icon at nickname top-right and bio via tap below avatar row (placeholder「点击编辑个人简介」when empty). App SHALL NOT show「编辑资料」button or `UcgProfileEditScreen`. `PUT /profile/me` body SHALL NOT include `ipLocation`.

#### Scenario: 内联编辑昵称
- **WHEN** 已绑定用户点击昵称旁编辑图标并保存
- **THEN** App SHALL 调用 `PUT /profile/me` 仅含 `nickname`（及可选 `avatarKey`/`bio`），无独立编辑页

#### Scenario: 内联编辑简介
- **WHEN** 用户点击简介占位或现有简介
- **THEN** App SHALL 展示内联输入并保存至 `PUT /profile/me`

### Requirement: 我的 Tab SHALL omit postCount stat chip

The 我的 tab profile header SHALL NOT display a separate `postCount` stat chip; post list in「我的动态」tab is the canonical count surface.

#### Scenario: 无动态数 chip
- **WHEN** 用户打开「我的」Tab
- **THEN** UI SHALL NOT 展示独立的「动态」计数卡片

#### Scenario: 我的动态时间轴布局
- **WHEN** 用户切换到「我的动态」Tab 且存在帖子
- **THEN** 列表 SHALL 采用 WeChat「我的朋友圈」式双列时间轴（日期左、内容右），左列不展示 IP 属地，无 per-post 背景色
- **AND** 同日仅首条左列展示日期；每条右列底部展示 `HH:mm`；帖子间极低对比度分割线（opacity 约 0.18）仅覆盖右列；点击行打开详情页（详情页右上角删除）；下拉刷新在短列表与 Web 上须可靠触发

### Requirement: Profile IP location SHALL come from gateway resolution

`GET /profile/me` SHALL resolve client IP via `X-Internal-Client-IP`, throttle-update `wx.ip_location` via device internal API, and return `ipLocation`. `GET /profile/{wxId}` SHALL read `ipLocation` from device batch. Following count SHALL use smaller plain text without pill background.

#### Scenario: 我的页 IP 属地
- **WHEN** 已登录用户打开「我的」
- **THEN** 资料头 SHALL 展示 API `ipLocation` 或「IP属地：未知」

### Requirement: Feed and detail SHALL display author bio from API

Public feed cards SHALL show truncated author bio (2 lines). Detail page SHALL show author bio as a **single line** under the nickname in the **header row** (same Column as nickname, vertically centered with avatar). Detail SHALL NOT repeat bio in the scrollable body. Bio text SHALL come from `authorBio` / `author.bio` on post DTO.

#### Scenario: 详情顶栏单行简介
- **WHEN** 用户打开含非空 `authorBio` 的帖子详情
- **THEN** 顶栏昵称下方 SHALL 展示一行小字简介（ellipsis）
- **AND** 昵称与简介 Column SHALL 与头像纵向居中对齐

#### Scenario: 详情无简介
- **WHEN** `authorBio` 为空
- **THEN** 顶栏 SHALL 仅展示昵称且不预留空行

#### Scenario: Feed 卡片仍为两行
- **WHEN** 用户在广场 Feed 查看卡片
- **THEN** authorBio SHALL 仍为最多 2 行 ellipsis（不变）

### Requirement: Profile inline edit fields SHALL use keyboard bridge

Nickname and bio inline edit `TextField`s on owner profile header MUST use `ManagedKeyboardTextField` with `onConfirm` mapped to the existing commit/save handlers.

主人态资料页昵称与简介 inline 编辑必须接入键盘确认条。

#### Scenario: 编辑昵称键盘确认
- **WHEN** 用户在资料页进入昵称编辑并聚焦输入框
- **THEN** 键盘顶部 SHALL 显示确认条，且 SHALL NOT 顶起整个资料页布局

#### Scenario: 确定提交昵称
- **WHEN** 用户在昵称编辑场景点击确认条「确定」
- **THEN** App SHALL 回填昵称并执行保存逻辑

### Requirement: Profile nickname input SHALL NOT allow newline insertion

The profile nickname managed input (`scene: ucg.profile.nickname`) MUST NOT offer newline insertion via long-press draft menu or any other confirm bar affordance.

资料昵称输入不得提供换行插入能力（含长按草稿「换行」菜单）。

#### Scenario: 昵称场景无换行菜单
- **WHEN** 用户在 `ucg.profile.nickname` 场景尝试长按确认条草稿
- **THEN** 系统 SHALL NOT 展示「换行」菜单

### Requirement: Profile bio input SHALL allow newline via confirm bar

The profile bio managed input (`scene: ucg.profile.bio`) MUST allow newline insertion via the confirm bar long-press draft「换行」menu, consistent with other multiline-eligible UCG scenes.

资料简介输入必须允许通过确认条长按草稿「换行」菜单插入换行，与其他允许多行的 UCG 场景一致。

#### Scenario: 简介长按换行
- **WHEN** 用户在 `ucg.profile.bio` 场景长按确认条草稿并选择「换行」
- **THEN** 系统 SHALL 在简介当前选区插入换行符

### Requirement: UcgProfileShell SHALL differentiate owner and viewer modes

`UcgProfileShell` MUST accept an explicit mode. **Owner** (我的 Tab): inline edit fields, follow-list entry, posts from `GET /posts/mine` (all statuses). **Viewer** (others' profile): follow + DM actions, posts from `GET /posts/user/{wxId}` (published only). When the current user opens their own profile from Feed via `UcgUserProfileScreen`, the App MUST NOT switch to the 我的 tab; it MUST use the same screen with owner post source (`posts/mine`) and owner header actions.

统一壳层必须区分主人态与访客态的数据源与操作区；Feed 点自己头像不得跳转我的 Tab。

#### Scenario: 主人态动态含全状态
- **WHEN** 用户在「我的」Tab 查看动态
- **THEN** App SHALL 调用 `GET /posts/mine` 并 MAY 展示非 published 状态帖

#### Scenario: 访客态仅已发布
- **WHEN** 用户查看他人 `UcgUserProfileScreen` 动态 Tab
- **THEN** App SHALL 调用 `GET /posts/user/{wxId}` 且列表 SHALL 仅含已发布帖

#### Scenario: Feed 点自己头像
- **WHEN** 用户在广场 Feed 点击自己的头像
- **THEN** App SHALL push `UcgUserProfileScreen(userId: selfId)`
- **AND** App SHALL NOT navigate to Shell「我的」Tab

#### Scenario: 访客关注与私信
- **WHEN** 用户查看他人资料且非本人
- **THEN** header SHALL 展示关注与私信操作
- **AND** SHALL NOT 展示 inline 编辑控件

#### Scenario: 动态 Tab 复用时间线组件
- **WHEN** 资料页「动态」Tab 渲染帖子列表
- **THEN** App SHALL 复用 `UcgMyPostTimelineItem`（或等效抽取组件）

### Requirement: Profile nickname and bio editing SHALL use overlay full editor

For `ucg.profile.nickname` and `ucg.profile.bio`, attach MUST use default config: `showEmoji`, `showInputField`, and `showConfirmButton` true; `showMultimedia` false; `confirmLabel`「确定」. Static profile display MUST remain read-only while editing; overlay TextField MUST be the primary editor.

资料昵称/简介必须使用完整浮层编辑（含 emoji）；页面只读；浮层「确定」提交。

#### Scenario: 资料编辑浮层完整
- **WHEN** 用户点击编辑昵称或简介
- **THEN** 全局浮层 SHALL 展示 emoji、浮层输入框与「确定」
- **AND** 资料页静态文本 SHALL 只读展示当前 draft

#### Scenario: 昵称失焦丢弃
- **WHEN** 用户在昵称编辑中未点「确定」即失焦
- **THEN** 系统 SHALL 恢复 attach 快照
- **AND** SHALL NOT 调用保存 `onConfirm`

### Requirement: Profile without treasure tab SHALL have zero TabBar placeholder height

When `kUcgTreasureEnabled` is false, the profile shell MUST NOT reserve vertical space for a removed `TabBar` or empty `TabBarView` between the profile header card and the posts list. The posts list MUST begin immediately below the header card within normal layout padding.

宝藏 Tab 关闭时，资料卡与动态列表之间 MUST NOT 保留 TabBar 占位空白。

#### Scenario: 资料卡与动态列表间距正常
- **WHEN** `kUcgTreasureEnabled` 为 false 且用户打开我的 Tab 资料页
- **THEN** 动态列表顶部与资料卡底部之间 SHALL NOT 出现大块空白（原 TabBar 高度量级）
- **AND** `NestedScrollView.body` SHALL 直接挂载动态列表

#### Scenario: 操作按钮不被列表遮挡
- **WHEN** 用户位于资料页顶部且宝藏关闭
- **THEN** 资料卡内关注/私信/编辑等操作区 SHALL 仍完整可点
- **AND** 动态列表 SHALL NOT 覆盖资料卡操作行

### Requirement: Profile post timeline text SHALL collapse to two lines

On the owner profile「我的动态」timeline (`UcgMyPostTimelineItem`), post body text MUST display at most **two lines** with tail ellipsis (`TextOverflow.ellipsis`). Full text remains available on post detail navigation.

个人主页动态时间轴正文最多展示两行，超出省略；完整正文在详情页查看。

#### Scenario: 长文动态列表省略
- **WHEN** 某条动态正文超过两行
- **THEN** 时间轴行 SHALL 仅展示两行并以 `…` 截断
- **AND** 点击该行 SHALL 仍可进入详情查看全文

#### Scenario: 短文不受影响
- **WHEN** 动态正文不足两行
- **THEN** UI SHALL 展示完整正文且无多余省略号

### Requirement: Profile header SHALL use compact top spacing

The unified profile shell (`UcgProfileShell`) MUST reduce excessive top whitespace in expanded header layout by tightening flexible top padding and/or expanded header height constants so profile content sits higher on screen while preserving pinned collapse behavior and avatar morph animation.

个人主页资料头须收紧顶部留白，使内容整体上移，且保留折叠顶栏与头像 morph 行为。

#### Scenario: 展开态顶部留白减少
- **WHEN** 用户打开「我的」或他人资料页且 header 处于展开态
- **THEN** 资料卡相对屏幕顶部的空白 SHALL 明显小于变更前
- **AND** 返回按钮/leading 与资料卡 SHALL 仍不重叠

#### Scenario: 折叠滚动仍正常
- **WHEN** 用户向上滚动动态列表
- **THEN** 资料头 SHALL 仍折叠为 pinned 顶栏
- **AND** 头像 morph 动画 SHALL 保持流畅

#### Scenario: 有 bio 与无 bio
- **WHEN** 用户资料含简介或为空
- **THEN** 两种情况下 header 高度 MAY 不同
- **AND** 均须满足紧凑顶部间距要求
---
---
---
---
---

### Requirement: Feed avatar tap SHALL open UcgUserProfileScreen for all authors including self

Tapping the author avatar on square Feed cards MUST navigate to `UcgUserProfileScreen(userId: authorId)` for every author. Square debate cards MUST show `forceTier` icon beside nickname when tier ≥ bronze. The App MUST NOT switch Shell tab to 我的 for self avatar tap.

广场卡片头像统一进 profile；昵称旁展示原力图标（≥青铜）。

#### Scenario: 点击他人头像

- **WHEN** 用户在广场 Feed 点击帖子作者头像且作者非本人

- **THEN** App SHALL push `UcgUserProfileScreen(userId: authorId)`

#### Scenario: 作者行原力图标

- **WHEN** 帖子作者 `forceValue` ≥ 500

- **THEN** 广场卡片作者行 SHALL 在昵称旁展示档位图标

### Requirement: Profile timeline debate cards SHALL navigate to detail on tap

Tapping a **debate** post card on profile timeline (self or others) MUST open `UcgPostDetailScreen`. VS bar on timeline MUST use `interactive=false`. Tapping **moment** media on profile MAY continue to navigate to detail per baseline.

个人时间线点击辩论帖 MUST 进详情；VS 条 `interactive=false`。

#### Scenario: 点击时间线辩论帖

- **WHEN** 用户在个人主页点击 debate 卡片非头像区域

- **THEN** App SHALL push `UcgPostDetailScreen(postId)`

#### Scenario: 时间线 VS 不可投票

- **WHEN** 用户在个人时间线查看 debate VS 条

- **THEN** `UcgDebateVsBar` SHALL `interactive=false`

### Requirement: Profile header SHALL show force tier icon left of following count

On `UcgUserProfileScreen`, when `forceValue >= 500`, the client MUST render the tier icon immediately left of the「关注 N」label. When `forceValue < 500`, MUST NOT render icon or placeholder.

个人页原力图标 MUST 在「关注 N」左侧；低于 500 无展示。

#### Scenario: 个人页青铜图标

- **WHEN** 用户 `forceValue` 为 600

- **THEN** 个人页 SHALL 在「关注 N」左侧展示对应档位图标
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

<!-- migrated-from: ucg-profile-header-extent -->

### Requirement: Profile collapsing header maxExtent SHALL be driven by measured card height

The `UcgProfileShell` collapsing header (`SliverPersistentHeader` / equivalent) MUST set its expanded `maxExtent` from the **measured** height of the expanded profile card content plus the pinned toolbar height and flexible top padding. After a successful measurement, the client MUST NOT use owner magic constants (e.g. `248`) or visitor hand-estimated block sums as the final `maxExtent`. Adding rows inside the card (e.g. invite entry) MUST increase measured height and `maxExtent` so the card is NOT clipped by the header’s hard clip.

资料折叠头展开 `maxExtent` **必须** 由实测资料卡高度 + toolbar + 顶垫推导；测高成功后 **不得** 再用主人魔法高或访客手估块高作终值；卡内加行 **必须** 反映到 `maxExtent`，**不得** 被硬裁切。

#### Scenario: 邀请行完整可见

- **WHEN** 主人已绑定微信且资料卡含「我的邀请码」入口行
- **THEN** 展开态折叠头 MUST 完整展示该行（含标题与副文案可视区域）
- **AND** MUST NOT 因固定 maxExtent 过矮而裁切该行

#### Scenario: 测高后不以 248 为终值

- **WHEN** 主人资料卡已完成至少一次成功测高
- **THEN** `maxExtent` MUST 等于 toolbar + flexibleTopPad + 实测卡高（允许亚像素舍入）
- **AND** MUST NOT 仅因历史常量 `248` 而截断更高内容

#### Scenario: 访客 bio 变高同步 maxExtent

- **WHEN** 访客资料卡因简介等导致实测高度变化且测高成功
- **THEN** 折叠头 `maxExtent` MUST 更新为与新实测一致

### Requirement: Async header measure SHALL use a placeholder maxExtent to avoid flash

Until the first successful card-height measurement for the current profile layout inputs, the client MUST apply a **placeholder** `maxExtent` that is stable and MUST NOT be intentionally shorter than the typical expanded card (so the header does not flash from a too-short clip to the correct height). After measurement succeeds, the client MUST switch to the measured `maxExtent`. When layout inputs change (including async invite summary affecting card height), the client MUST remeasure; during remasure the previous measured height MAY remain until the new measure commits, to avoid a short flash.

在首次成功测高前，客户端 **必须** 使用稳定占位 `maxExtent`，**不得** 故意使用过矮占位导致先裁后撑的闪屏；测高成功后 **必须** 切到实测值；输入变更须重测，重测期间 MAY 保持上一实测值直至新值提交。

#### Scenario: 冷启无过矮闪裁

- **WHEN** 用户打开「我的」资料且测高尚未完成
- **THEN** 折叠头 MUST 使用占位 `maxExtent`
- **AND** MUST NOT 先以明显过矮高度展示以致资料卡底部被裁后再跳到全高

#### Scenario: 邀请异步变高不闪回矮高度

- **WHEN** 邀请摘要从 loading 变为 data 导致卡高增加
- **THEN** 客户端 MUST 重测并更新 `maxExtent`
- **AND** 更新过程 MUST NOT 先回退到过矮占位再升高（可保持旧实测直至新实测）

### Requirement: Profile header measure MUST preserve collapse morph behavior

Pinned collapse to the mini toolbar and avatar morph driven by `shrinkOffset` relative to `(maxExtent - minExtent)` MUST remain. Changing `maxExtent` via measure MUST NOT remove the collapsing header or show nickname in the collapsed toolbar (baseline `ucg-profile` collapse chrome unchanged).

测高改 `maxExtent` **必须** 保留 pinned 折叠与头像 morph；折叠顶栏仍 **必须 NOT** 显示昵称（与基线一致）。

#### Scenario: 仍可折叠到仅小头像

- **WHEN** 用户在资料页向上滚动至折叠完成
- **THEN** 顶栏 MUST 仍为居中缩小头像形态（无昵称）
- **AND** 展开态曾完整显示的资料卡内容在滚动过程中按既有 opacity/morph 收起
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-shell-navigation -->

### Requirement: UCG shell SHALL provide five-item bottom navigation

UCG page SHALL provide bottom navigation with items: 广场、宝藏（若启用）、+（发布）、消息、我的。中间「+」SHALL open compose flow without switching to a permanent fifth tab index. Short tap on「+」MUST open media entry flow per draft state. After a **new post** is successfully published from compose, the shell MUST switch selection to「我的」.

底栏五栏不变；**新帖**发表成功后须自动选中「我的」。

#### Scenario: 新帖发表后选中我的
- **WHEN** 用户通过「+」发表新帖且 compose 返回 published 结果
- **THEN** 底栏 SHALL 选中「我的」
- **AND** IndexedStack SHALL 展示个人主页内容

#### Scenario: 编辑帖返回不打乱 Tab
- **WHEN** 用户从详情编辑帖子并返回
- **THEN** 底栏 SHALL 保持进入编辑前的 Tab 选中态

#### Scenario: 点击加号进入 compose 后取消
- **WHEN** 用户通过「+」进入 compose 后取消且未发表新帖
- **THEN** App SHALL 恢复先前 Tab 选中态

#### Scenario: 切换广场与我的
- **WHEN** 用户点击底部「我的」
- **THEN** 壳 SHALL 显示个人页内容，且底部「我的」为选中态

### Requirement: UCG shell SHALL maintain WebSocket while shell is mounted

UCG chat WebSocket `setConnectionDesired(true)` MUST be owned by the **home pager shell session** (`activateUcgHomeSession` from `UcgHomeShell` after login gate), not by mounting the feeding page and not solely by selecting the 消息 tab. While the home session is active and the user has a bound wxId, desired MUST remain true when the user is on prediction, feeding, or UCG pages. Leaving the UCG PageView page back to prediction MUST NOT by itself set desired false. Desired MUST become false on home shell release / logout (`deactivateUcgHomeSession`). WebSocket connection MUST NOT be gated solely on selecting the 消息 tab index. Inbound `comment_notification` frames MUST still refresh notification providers and unread badge counts in addition to chat message frames.

UCG chat WS desired **必须** 由主壳会话激活持有，**不得** 绑喂养页 mount，也 **不得** 仅因选中消息 Tab 才连接。主壳会话活跃且 wx 已绑定时，预测 / 喂养 / UCG 页均应保持 desired；仅离开 UCG 子页回预测 **必须 NOT** 单独断连；主壳 release / 登出才 deactivate。`comment_notification` 仍须刷新未读。

#### Scenario: 预测页仍保持 WS

- **WHEN** 已登录 wx 已绑定且主壳 UCG 会话已激活，用户停留在智能预测页
- **THEN** App SHALL 保持 chat WS connection desired=true

#### Scenario: 非消息 Tab 仍保持 WS

- **WHEN** 已登录用户在 UCG Shell 且当前 Tab 为广场或我的
- **THEN** App SHALL 保持 WS 连接 desired=true

#### Scenario: comment_notification 刷新未读

- **WHEN** UCG chat WS 收到 `type=comment_notification`
- **THEN** App SHALL invalidate 互动消息 provider 并更新 Shell 底部「消息」未读红点

#### Scenario: 离开主壳才断开 WS

- **WHEN** 用户离开主壳（登出或 `releasePangbaoHomeTransports`）
- **THEN** App SHALL 经由 `deactivateUcgHomeSession` 设置 desired=false

#### Scenario: 仅离开 UCG 页不断连

- **WHEN** 用户从 UCG PageView 页滑回预测页且主壳仍挂载
- **THEN** App MUST NOT 仅因此将 chat WS desired 设为 false

### Requirement: Shell bottom navigation 消息 item SHALL reflect combined unread

The bottom navigation **消息** item unread dot SHALL use OR logic: show when any conversation has unread messages **or** comment/mention notification `unreadCount > 0` (via `ucgUnreadCountProvider`). This indicator SHALL be visible regardless of which shell tab is selected. The dot color MUST follow `ucg-unread-badge-chrome` (fixed red via `AppColor`), not theme primary.

底部「消息」未读点仍为会话未读与互动未读 OR（经 `ucgUnreadCountProvider`）；任意 Tab 可见。颜色须符合 `ucg-unread-badge-chrome` 固定红。

#### Scenario: 广场 Tab 时互动未读仍显示红点

- **WHEN** 用户位于广场 Tab 且存在未读互动消息
- **THEN** 底部「消息」图标 SHALL 显示未读红点

#### Scenario: 红点为固定红

- **WHEN** 消息 Tab 显示未读红点
- **THEN** 红点颜色 MUST 为 `AppColor` 未读语义固定红
- **AND** MUST NOT 使用主题 primary

### Requirement: Compose entry bottom sheet SHALL offer capture and gallery sources (variant 3)

When no local draft exists, short-tap「+」SHALL present a **glass-styled** bottom sheet (`showGlassAdaptiveBottomSheet` + `HistoryEditGlassPanel`) with at least「拍摄」and「从手机相册选择」. Camera capture sub-sheet MUST also use glass styling.「从手机相册选择」SHALL navigate to the custom `ucg-album-picker` full-screen page on native platforms.

无草稿时入口 sheet 与拍摄子 sheet 须为玻璃风格；相册须进入自建相册页（见 `ucg-album-picker`）。

#### Scenario: 玻璃入口 sheet
- **WHEN** 用户短按「+」且无草稿
- **THEN** App SHALL 展示玻璃风格 bottom sheet
- **AND** sheet SHALL NOT 使用默认 Material 不透明底

#### Scenario: 玻璃拍摄子 sheet
- **WHEN** 用户选择「拍摄」
- **THEN** App SHALL 展示玻璃风格拍照/录像子选项 sheet

#### Scenario: 相册跳转自建页
- **WHEN** 用户选择「从手机相册选择」（原生）
- **THEN** App SHALL push 自建相册页而非系统 picker 或二次分流 sheet

### Requirement: UCG shell SHALL provide bottom navigation with optional treasure tab

UCG page（PageView index 1）SHALL provide bottom navigation. When `kUcgTreasureEnabled` is `true`, items MUST be: 广场、宝藏、+（发布）、消息、我的（五栏）。When `kUcgTreasureEnabled` is `false`, items MUST be: 广场、+（发布）、消息、我的（四栏），且 MUST NOT 展示「宝藏」入口。中间「+」SHALL open compose flow without switching to a permanent tab index. Bottom navigation MUST use `ucg-visual-system` **flat embedded bar** styling (full-width on `shellColor`, lightweight primary selection, no glass pill), not default Material `BottomNavigationBar` and not glass dock.

UCG 壳底栏在宝藏开关开启时为五栏，关闭时为四栏（无宝藏）；中间发布为动作槽，不切 stack index。

#### Scenario: 切换广场与我的（宝藏关闭）
- **WHEN** `kUcgTreasureEnabled` 为 `false` 且用户点击底部「我的」
- **THEN** 壳 SHALL 显示个人页内容，且底部「我的」为选中态
- **AND** 底栏 SHALL NOT 展示「宝藏」项

#### Scenario: 点击加号打开发布
- **WHEN** 用户点击底部「发布」
- **THEN** App SHALL 打开发布页（全屏 route），且返回后 SHALL 恢复先前 Tab 选中态

#### Scenario: 底栏嵌入 shell 无玻璃 pill
- **WHEN** 用户查看 UCG 壳任意 Tab
- **THEN** 底部导航 SHALL 全宽嵌入 `shellColor`，且 SHALL NOT 呈现悬浮磨砂 pill
---

### Requirement: UCG shell tab lazy data loading

The UCG shell SHALL mount tab content lazily: on first entry to the UCG module, only the 广场 tab widget and square feed requests SHALL run. The 消息 and 我的 tab widgets MUST NOT be built until the user selects those bottom-nav items (or programmatic navigation such as post-publish switch to 我的). After first mount, tab state MAY be retained via the existing IndexedStack slot pattern.

#### Scenario: Enter UCG on square tab

- **WHEN** the user opens the UCG page with default 广场 selected
- **THEN** the client MUST request square feed data and MAY request unread calibration (conversations page 1 + comment notifications page 1) for the message badge
- **AND** MUST NOT request my profile, my posts list, or full messages tab list enrichment until those tabs are visited

#### Scenario: User opens messages tab

- **WHEN** the user taps the 消息 bottom-nav item
- **THEN** the messages tab widget SHALL mount and load conversations and interaction notifications as today
---
---
---
---

### Requirement: UCG shell bottom dock SHALL not include compose entry

The bottom navigation dock MUST provide tabs for square, messages, and profile (or equivalent baseline tabs) but MUST NOT include a center or dedicated「发帖/发布」compose action. Publishing debates MUST occur only via square FAB.

底部 Dock MUST NOT 包含发帖入口；发帖仅经广场 FAB。

#### Scenario: Dock 无发布按钮

- **WHEN** 用户查看 UCG Shell 底部 Dock

- **THEN** MUST NOT 存在 compose/发布 按钮或 Tab

### Requirement: Square tab SHALL expose FAB for debate compose

The UCG square tab MUST render a floating action button that opens debate compose. FAB placement MUST NOT obstruct primary feed scroll or sub-tab pills.

广场 Tab MUST 提供辩论发帖 FAB。

#### Scenario: FAB 可见

- **WHEN** 用户位于广场 Tab 浏览 Feed

- **THEN** FAB SHALL 可见且点击打开 `UcgDebateComposeScreen`

### Requirement: UCG shell bottom navigation SHALL include compose entry

UCG page SHALL provide bottom navigation with 广场、+（发布）、消息、我的（及可选宝藏）。中间「+」SHALL open compose flow without switching tab index. **`showComposeEntry` MUST be true** on `UcgBottomDock`. Short tap on「+」MUST open compose per `ucg-compose-post` (direct `UcgComposeScreen`, draft-first). After successful **new post** publish, shell MUST switch to「我的」. The 广场 tab MUST NOT show a floating action button for debate compose.

Shell MUST 恢复 Dock 发帖；广场 MUST NOT 有辩论 FAB。

#### Scenario: Dock 展示发帖入口

- **WHEN** 用户进入 UCG Shell
- **THEN** 底栏 SHALL 展示「+」发帖按钮
- **AND** 短按 SHALL 进入 compose 流程

#### Scenario: 广场无 FAB

- **WHEN** 用户在广场 Tab 浏览 Feed
- **THEN** UI MUST NOT 展示 `FloatingActionButton` 发帖入口
- **AND** MUST NOT 打开 `UcgDebateComposeScreen`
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

<!-- migrated-from: ucg-square-edge-dock -->

### Requirement: Prediction portrait SHALL show a UCG square EdgeDock ball when eligibility is qualified

When `kUcgHomePagerEnabled` is true, the user is on the home smart-prediction page in **portrait**, and `ucgEligibilityStateProvider` reports `qualified=true`, the client MUST show a draggable EdgeDock square-entry ball (peek / engage / floating via `EdgeDockShell`). The ball MUST NOT appear in landscape, on the feeding page, or when `qualified` is not true (including loading and fail-closed). The ball face MUST be graphic-only (icon on glass circle) with NO text label or caption overlay.

当 UCG 主壳开启、用户在预测页竖屏且 eligibility `qualified=true` 时，客户端 **必须** 展示可拖 EdgeDock 广场入口球；横屏、喂养、未合格（含加载/fail-closed）**必须 NOT** 展示；球面 **必须** 纯图形、无文字。

#### Scenario: 合格后预测竖屏见球

- **WHEN** 用户在主壳预测页竖屏且 `qualified=true`
- **THEN** 客户端 MUST 展示广场 EdgeDock 球

#### Scenario: 未合格不展示

- **WHEN** `qualified` 不为 true
- **THEN** 预测页 MUST NOT 展示广场球

#### Scenario: 横屏与喂养不展示

- **WHEN** 设备为横屏或用户在喂养页
- **THEN** 客户端 MUST NOT 展示广场球

#### Scenario: 球面无文字

- **WHEN** 广场球可见（含 peek）
- **THEN** 球面 MUST NOT 展示文字标签或旁挂 caption

### Requirement: Square EdgeDock ball tap SHALL navigate to the UCG pager page

An interactive tap on the square EdgeDock ball (engaged / floating interactive tap path; NOT peek light-tap) MUST call `homePagerRequestProvider.requestPage(HomePagerPage.ucg)` (or equivalent) so the home PageView animates to the UCG page. While the pointer occupies the EdgeDock hit target for drag/reposition, the client MUST block home PageView horizontal swipes until release/cancel (same pattern as prediction voice EdgeDock).

交互点按广场球 **必须** 请求切到 UCG 页；拖动热区占用期间 **必须** 禁止主壳 PageView 横滑直至抬起。

#### Scenario: 点按进广场

- **WHEN** 用户对广场球完成 interactive 点按且 `qualified=true`
- **THEN** 主壳 PageView MUST 动画到 UCG 页

#### Scenario: 拖球不切页

- **WHEN** 用户在广场球热区按下并拖动 reposition
- **THEN** 在指针抬起前 PageView MUST NOT 因该手势横滑切页

### Requirement: Square ball unread indicator SHALL mirror message-tab unread without a count

When `ucgUnreadCountProvider` (or the same aggregate used by the UCG bottom「消息」tab badge) is greater than zero, the square ball MUST show a small red-dot indicator **inside** a corner of the ball circle with NO numeric badge. When unread is zero, the red dot MUST NOT show. The corner MUST flip with `DockEdge` so that in edge peek the dot remains on the on-screen half of the ball: right-edge peek → inward top-left; left-edge peek → inward top-right; floating → default top-right (top/bottom edges MUST use an inward corner). Clearing unread via existing message/inbox sync MUST clear the ball dot without a separate read model.

未读合计 > 0 时广场球 **必须** 在球内角落显示无数字红点，并与消息 tab 同源；贴边 peek 时红点角落 **必须** 朝屏内换位；未读清零后红点 **必须** 消失。

#### Scenario: 有未读显示红点

- **WHEN** 聚合未读 > 0 且广场球可见
- **THEN** 球 MUST 显示无数字红点

#### Scenario: 无未读无红点

- **WHEN** 聚合未读 = 0 且广场球可见
- **THEN** 球 MUST NOT 显示红点

#### Scenario: 右贴边 peek 红点在屏内

- **WHEN** 球为右侧 peek 且有未读
- **THEN** 红点 MUST 落在球内朝屏内的角落（左上），不得落在屏外半圆

#### Scenario: 左贴边 peek 红点在屏内

- **WHEN** 球为左侧 peek 且有未读
- **THEN** 红点 MUST 落在球内朝屏内的角落（右上），不得落在屏外半圆

### Requirement: Square EdgeDock placement SHALL default to right-center peek and persist last placement

On first launch with no stored placement, the square ball MUST initialize as `DockEdge.right` with vertical `along` ≈ 0.5 in edge peek. After the user repositions the ball, the client MUST persist edge+along or floating free-center in a dedicated prefs namespace (MUST NOT reuse prediction-voice dock keys). Subsequent mounts MUST restore the last saved placement when valid.

无存档时 **必须** 默认右侧纵向居中 peek；用户拖放后 **必须** 用独立 prefs 记住；再次进入 **必须** 还原有效存档。

#### Scenario: 首启默认右中 peek

- **WHEN** 无广场球位置 prefs 且球首次展示
- **THEN** 球 MUST 以右侧、along≈0.5 的 peek 出现

#### Scenario: 记住贴边位置

- **WHEN** 用户将球拖到左侧某 along 并松手吸附
- **THEN** 下次进入预测竖屏 MUST 还原为该左侧 along

#### Scenario: 记住浮空位置

- **WHEN** 用户将球置于 floating 并松手
- **THEN** 下次进入 MUST 还原该 free-center（在有效范围内）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-square-feed -->

### Requirement: 广场 SHALL provide 关注 and 推荐 tabs with paginated feeds

The 广场 tab SHALL contain two sub-tabs: 关注 and 推荐. Each SHALL load paginated **mixed** post lists (moment and debate) via v1 APIs `GET /ucg/app/api/feed/recommend` and `GET /ucg/app/api/feed/following` without `type=debate` filter by default. Layout MUST use a **single-column vertical list** (`SliverList`): both moment and debate posts render full width in feed order; debate cards use `UcgDebateFeedCard`, moment cards use `UcgMasonryFeedCard`. Debate detection on client MUST use non-empty `debateLeft` AND `debateRight`, NOT `type`. Feed responses MUST NOT include inline `comments[]` preview. Sub-tab switching MUST comply with `ucg-visual-system` immersive layout.

广场 MUST 以 v1 混排纵向列表展示 moment 与辩论帖；Feed MUST NOT 附带评论预览。

#### Scenario: 推荐 Feed 分页加载

- **WHEN** 用户在推荐 Tab 滚动至列表底部
- **THEN** App SHALL 以 v1 cursor 请求下一页并 append
- **AND** MUST NOT 传 `type=debate` 作为唯一过滤

#### Scenario: 未登录浏览推荐

- **WHEN** 用户未登录并打开推荐 Tab
- **THEN** App SHALL 允许加载并展示混排 Feed

#### Scenario: 混排纵向列表布局

- **WHEN** Feed 同时含 moment 与辩论帖
- **THEN** App SHALL 在同一 `SliverList` 中按服务端顺序纵向排列
- **AND** moment 与 debate 卡片 MUST 各占全宽一行

#### Scenario: Feed 无评论预览

- **WHEN** App 解析推荐或关注 Feed 响应
- **THEN** 帖子项 MUST NOT 依赖 `comments[]` 字段展示论点
- **AND** 辩论论点 SHALL 仅在用户投票后由评论 API 加载

### Requirement: Feed SHALL hide non-published posts from non-authors

Client SHALL only render posts with `status=published` for other users' content. Author's own pending/rejected posts SHALL appear only in 我的动态, not in public feeds.

#### Scenario: 他人审核中帖子不可见

- **WHEN** 推荐 Feed 返回的数据不含他人 pending 帖
- **THEN** UI SHALL NOT 展示他人审核中内容

### Requirement: Feed cards SHALL display post IP location snapshot

`UcgPostItem` and feed DTOs SHALL expose `ipLocation` (server snapshot at post creation). Feed cards SHALL render IP location adjacent to post time (e.g. `MM-dd HH:mm · 广东 深圳`); when absent, time alone is sufficient. Client MUST NOT send `ipLocation` in request bodies. For distance display, when the user has granted When-In-Use location, the client MAY send device `lat`/`lng` query parameters on feed and post read APIs; server MAY return `distanceMeters` for masonry/detail display via `distanceDisplay`. When location is unavailable or denied, the client MUST still load feeds without coordinates and MUST omit distance badges.

Feed DTO MUST 暴露服务端 `ipLocation` 快照并展示；客户端 MUST NOT 在请求体发送 `ipLocation`。用户授权「使用时定位」后，客户端 MAY 在 Feed/详情读 API 附带 `lat`/`lng` 以获取 `distanceMeters` 距离展示；无坐标时 MUST 仍可加载 Feed 且不展示距离角标。

#### Scenario: 帖子展示发帖属地

- **WHEN** Feed 项含非空 `ipLocation`
- **THEN** 卡片时间行 SHALL 在日期旁展示属地文案

#### Scenario: 授权后展示距离角标

- **WHEN** Feed 项含非空 `distanceMeters` 且用户已授权定位
- **THEN** masonry 卡片 SHALL 展示格式化的距离角标（如 `500m`、`1.2km`）

#### Scenario: 拒绝定位仍可浏览推荐

- **WHEN** 用户拒绝或未授权定位并打开推荐 Tab
- **THEN** App SHALL 以无 lat/lng 请求 Feed 并展示帖子列表
- **AND** 距离角标 MAY 为空

### Requirement: UCG CDN images SHALL use CORS-safe Web loading

All remote images from UCG CDN (`https://resorce.cuplay.top/...`) SHALL load via `UcgNetworkImage` or `UcgAvatar` (which applies `WebHtmlElementStrategy.prefer` on Web). Feed media, liker avatar grids, and profile/chat/message avatars MUST NOT use `CircleAvatar` with `backgroundImage: NetworkImage` or raw `Image.network` without the Web HTML-element strategy. Client-side fix is preferred when CDN omits CORS headers; gateway/CDN `Access-Control-Allow-Origin` remains an optional server enhancement.

#### Scenario: Web avatar display without CDN CORS headers
- **WHEN** 用户在 Chrome Web 浏览含 CDN 头像的广场、资料、消息或点赞网格
- **THEN** App SHALL 通过 `UcgAvatar`/`UcgNetworkImage` 正常展示头像，不因 Same-Origin Policy 抛出图片解码错误

### Requirement: Feed media SHALL support photo lightbox and inline video playback

Feed cards on **广场** (moment and debate) MUST open fullscreen photo lightbox (`showUcgPhotoLightbox`) when the user taps image thumbnails in the 3-up preview row; taps MUST NOT navigate to detail for image taps. **Moment** cards: video preview tap MAY navigate to `UcgPostDetailScreen`; non-media card areas SHALL still navigate to detail. **Debate** cards: image lightbox only; VS bar and vote remain inline; video preview tap MUST NOT navigate to detail unless product adds explicit handler. **Profile** timeline (`UcgMyPostTimelineItem`): media taps (moment or debate) SHALL navigate to detail via row `InkWell`; MUST NOT open feed lightbox. Post detail retains existing media viewer rules.

广场图片 MUST lightbox；个人中心 MUST 点图进详情。

#### Scenario: 广场 moment 图片 lightbox

- **WHEN** 用户在广场 moment 卡点击预览图
- **THEN** App SHALL 打开 `showUcgPhotoLightbox`
- **AND** MUST NOT push 详情页

#### Scenario: 广场 moment 视频进详情

- **WHEN** 用户在广场 moment 卡点击视频封面
- **THEN** App SHALL 打开 `UcgPostDetailScreen`

#### Scenario: 广场辩论图片 lightbox

- **WHEN** 用户在广场辩论卡点击预览图
- **THEN** App SHALL 打开 lightbox
- **AND** MUST NOT 因点图跳转详情

#### Scenario: 个人中心点图进详情

- **WHEN** 用户在「我的动态」或他人主页时间轴点击 moment 或辩论帖媒体
- **THEN** App SHALL 打开 `UcgPostDetailScreen`
- **AND** MUST NOT 打开 lightbox

#### Scenario: 辩论卡展示媒体在 VS 条之上

- **WHEN** 辩论帖含 `media` 且左右标签均非空
- **THEN** 全宽卡 SHALL 在话题文案下方展示媒体
- **AND** SHALL 在媒体下方展示 `UcgDebateVsBar`

### Requirement: Square feed masonry cards SHALL use light-surface containers

Masonry feed cards on 广场 SHALL wrap **debate** content in a **fake-glass** container (`UcgFeedFakeGlassPanel` / `UcgFeedFakeGlassCard` or equivalent): semi-transparent white blend over `AppVisualTokens`, `surfaceRadius` (~16 logical px), padding ~12, white border, light primary gradient fill, and optional soft shadow. Cards MUST NOT use `BackdropFilter`. Inline argument rows MAY use light primary-tint pills without blur. Cards SHALL contain topic + `UcgDebateVsBar` + optional inline arguments instead of media cover.

广场辩论卡 MUST 使用假玻璃容器（渐变+白边，无 blur）包裹话题、VS 条与论点。

#### Scenario: 推荐 Feed 假玻璃卡片

- **WHEN** 用户在广场推荐或关注 Feed 浏览辩论帖
- **THEN** 每张卡片 SHALL 展示为假玻璃圆角矩形（可读白边与轻渐变）
- **AND** MUST NOT 使用磨砂 blur

#### Scenario: 卡片交互为就地投票

- **WHEN** 用户与广场辩论卡 VS 条交互
- **THEN** 行为 SHALL 触发 vote API 且 MUST NOT 导航至详情

#### Scenario: 论点区轻 tint 不 blur

- **WHEN** 卡片展示内联论点行
- **THEN** 每条论点 MAY 使用 primary 低透明度圆角 pill 背景
- **AND** MUST NOT 对论点行单独使用 `BackdropFilter`

### Requirement: Square feed masonry cards SHALL show multi-image count badge on cover

When a post on 广场 masonry Feed has more than one image, the cover thumbnail SHALL display a bottom-right badge with text `×N` where N is the total image count (`imageUrls.length`). The badge SHALL use a semi-transparent dark rounded pill background and light foreground text so it remains readable on varied image backgrounds. Single-image and video posts SHALL NOT show the badge. Tapping the cover (including the badge area) SHALL navigate to `UcgPostDetailScreen` (not lightbox).

#### Scenario: 角标区域进详情

- **WHEN** 用户点击含多图角标的封面
- **THEN** App SHALL 打开 `UcgPostDetailScreen` 且 SHALL NOT 打开 lightbox

### Requirement: Feed avatar tap SHALL open UcgUserProfileScreen for all authors including self (variant 2)

Tapping the author avatar on square Feed masonry cards (recommended and following) MUST navigate to `UcgUserProfileScreen(userId: authorId)` for **every** author, including when `authorId` equals the current user's wxId. The App MUST NOT switch Shell tab to 我的 and MUST NOT use a separate self-only navigation branch.

广场 Feed 卡片头像点击必须统一进入 `UcgUserProfileScreen`，含点击自己头像，不得跳转「我的」Tab。

#### Scenario: 点击他人头像
- **WHEN** 用户在广场 Feed 点击帖子作者头像且作者非本人
- **THEN** App SHALL push `UcgUserProfileScreen(userId: authorId)`

#### Scenario: 点击自己头像
- **WHEN** 用户在广场 Feed 点击帖子作者头像且 `authorId` 等于当前登录 wxId
- **THEN** App SHALL push `UcgUserProfileScreen(userId: authorId)`
- **AND** App SHALL NOT 切换 Shell 至「我的」Tab
- **AND** App SHALL NOT 使用仅针对本人的特殊路由分支

#### Scenario: 与详情页头像行为一致
- **WHEN** 用户从 Feed 或详情页点头像
- **THEN** 两者 SHALL 使用相同的 `UcgUserProfileScreen` 导航方式

### Requirement: 关注 Tab empty state SHALL guide discovery without login wall

When the user is on the 关注 sub-tab and either (a) is not logged in, or (b) is logged in and the following feed API returns an empty list, the app SHALL show a unified empty state with discovery copy and MUST NOT show a login prompt page or primary action button on that empty state. 关注 Tab 在未登录或已登录但关注列表为空时，MUST 展示统一发现引导空态：`title` 为「还没有关注的人」，`subtitle` 为「去推荐看看，点击动态中的头像进入主页，关注你感兴趣的人」；不得展示「去登录」按钮或其他 `action` 按钮。

#### Scenario: 未登录切换到关注 Tab

- **WHEN** 未登录用户切换到关注 Tab
- **THEN** App SHALL 展示上述统一空态，且 SHALL NOT 发起 `/feed/following` 请求，且 SHALL NOT 展示推荐 Tab 的帖子列表

#### Scenario: 已登录关注列表为空

- **WHEN** 已登录用户位于关注 Tab 且 `/feed/following` 返回空列表
- **THEN** App SHALL 展示与未登录相同的统一空态文案（无按钮）

#### Scenario: 已登录关注列表有内容

- **WHEN** 已登录用户位于关注 Tab 且 following feed 返回帖子
- **THEN** App SHALL 展示瀑布流列表（行为不变）

### Requirement: 瀑布流 Masonry 卡片 MUST 展示客户端视频首帧封面

Masonry layout feed cards (`UcgMasonryFeedCard` and equivalent dual-column square feeds) SHALL display video post covers using the API-provided `media[].thumbnailUrl` (OSS `video/snapshot` still image) with a play icon overlay when the user has not started inline playback. The masonry card MUST NOT initialize `VideoPlayerController` solely to render a list-surface poster. When `thumbnailUrl` is missing, the client SHALL show a gradient placeholder with play icon and MUST NOT download the mp4 for poster extraction.

瀑布流双列 Feed 卡片在展示视频帖且用户尚未点击播放时，必须使用 API 返回的 `thumbnailUrl`（OSS 视频截帧静态图）作为封面，并叠加播放图标；不得仅为封面而初始化 `VideoPlayerController` 或拉取 mp4。无 `thumbnailUrl` 时展示渐变占位与播放图标。

#### Scenario: 瀑布流展示视频帖 snapshot 封面

- **WHEN** 用户在广场推荐瀑布流浏览含视频的帖子且尚未点击播放
- **THEN** 视频区域 SHALL 通过 `UcgNetworkImage`（或等价缓存组件）加载 `thumbnailUrl`
- **AND** MUST NOT 为封面调用 `VideoPlayerController.networkUrl` / `initialize()`
- **AND** 封面区域 SHALL 展示播放图标叠层

#### Scenario: 瀑布流视频点击不进内联播放

- **WHEN** 用户点击瀑布流视频帖卡片
- **THEN** App SHALL 导航至帖子详情（或既定详情路由）
- **AND** 瀑布流卡片内 MUST NOT 开始内联有声播放

#### Scenario: 瀑布流视频封面缺失时降级

- **WHEN** 视频帖 API 未提供 `thumbnailUrl`
- **THEN** 瀑布流 SHALL 展示渐变占位与播放图标
- **AND** MUST NOT 回退为拉取 mp4 提取首帧

#### Scenario: 瀑布流视频与朋友圈式 Feed 封面策略一致

- **WHEN** 同一视频帖在瀑布流与朋友圈式时间轴 Feed 中仅作封面展示（未播放）
- **THEN** 两者 MUST 使用相同的 API `thumbnailUrl` 静态封面策略
- **AND** MUST NOT 在列表表面单独保留 VideoPlayer 首帧 poster 路径

### Requirement: Square feed initial load SHALL use UCG location consent

When the square tab performs its first feed refresh (recommended or following), the client MUST invoke the UCG location consent flow before attaching coordinates to the feed request. Denial MUST NOT prevent the feed request.

广场 Tab 首屏或刷新加载 Feed 前 MUST 走 UCG 定位同意流程；拒绝后 MUST 仍发起无坐标 Feed 请求。

#### Scenario: 进广场后首屏拉 Feed

- **WHEN** 用户首次进入 UCG 广场且推荐 Tab 触发 refresh load
- **THEN** App SHALL 先执行 `ensureUcgLocationForDistance`（或等价）
- **AND** 随后 SHALL 调用 `fetchRecommendedFeed`（带或不带 lat/lng）

### Requirement: Post detail read SHALL use ucgPostDetailProvider with coordinates when granted

When loading a single post for `UcgPostDetailScreen`, the client MUST fetch the post via `ucgPostDetailProvider(postId)` (or equivalent that calls `readCurrentCoordsIfGranted` and `fetchPost` with optional `lat`/`lng`). The screen MUST NOT call `fetchPost` directly without coordinates. When When-In-Use location is already granted, the detail request MUST include device `lat`/`lng` query parameters. The detail screen MUST NOT invoke the UCG location consent dialog (`ensureUcgLocationForDistance`); denial or missing permission MUST still load the post without coordinates.

帖子详情 MUST 经 `ucgPostDetailProvider` 加载；已授权定位时 MUST 附带 `lat`/`lng`；详情页 MUST NOT 弹定位 consent；无坐标时 MUST 仍可加载详情。

#### Scenario: 已授权用户打开详情

- **WHEN** 用户已授予「使用时定位」并打开 `UcgPostDetailScreen`
- **THEN** Client SHALL 通过 `ucgPostDetailProvider` 调用 `GET /posts/{id}` 且 query 含 `lat` 与 `lng`
- **AND** 响应含 `distanceMeters` 时详情 meta 行 SHALL 展示距离

#### Scenario: 下拉刷新详情

- **WHEN** 用户在详情页触发下拉刷新
- **THEN** App SHALL `invalidate` `ucgPostDetailProvider(postId)` 并重新拉取
- **AND** 已授权时重新请求 MUST 仍附带 `lat`/`lng`

#### Scenario: 未授权定位打开详情

- **WHEN** 用户未授权定位并从任意入口打开详情
- **THEN** App SHALL 经 Provider 以无 `lat`/`lng` 请求 `GET /posts/{id}`
- **AND** 详情 MUST 正常展示（距离 MAY 为空）

#### Scenario: 从 Feed 带 seedPost 进入

- **WHEN** 导航传入 `seedPost` 且 Provider 仍在 loading
- **THEN** 详情 MAY 先展示 `seedPost` 占位
- **AND** Provider 成功后 SHALL 以网络帖子覆盖（含更新后的 `distanceMeters`）

### Requirement: Square feed loading status

While the square recommended or following feed is loading and waiting for location consent or GPS, the client MUST display a user-visible status message indicating the current step (e.g. obtaining location vs loading feed). When the user pull-to-refreshes an already-initialized feed (`_initialLoaded == true`), the client MUST NOT display locating or feed-loading phase banners or extra grid loading tiles; the standard `RefreshIndicator` MUST be the sole user-visible loading affordance for that gesture on both 推荐 and 关注 tabs.

广场 Feed 在首屏或滚动加载更多等待定位/GPS 时 MUST 展示阶段文案；当用户对已初始化 Feed 下拉 refresh 时，客户端 **MUST NOT** 再展示定位/拉 Feed 的 phase banner 或网格尾 loading tile；**推荐**与**关注** Tab 的下拉 refresh MUST 仅以 `RefreshIndicator` 作为该手势的唯一 loading 反馈。

#### Scenario: First load on recommended tab

- **WHEN** the user opens the square tab and location is being resolved before the feed request
- **THEN** the UI MUST show a locating status message before switching to a feed-loading message

#### Scenario: Pull refresh with cached location

- **WHEN** the recommended feed has already loaded and location coordinates are cached
- **AND** the user pull-to-refreshes the feed
- **THEN** the client MUST NOT show locating or feed-loading phase banners
- **AND** the standard RefreshIndicator MUST suffice

#### Scenario: Pull refresh without cached location

- **WHEN** the feed has loaded (`_initialLoaded == true`) but location coordinates are not yet cached
- **AND** the user pull-to-refreshes
- **THEN** the client MUST NOT show locating or feed-loading phase banners during the pull refresh
- **AND** the standard RefreshIndicator MUST suffice while location and feed reload occur in the background

#### Scenario: Pull refresh on following tab

- **WHEN** the user pull-to-refreshes the 关注 tab after it has initially loaded
- **THEN** the client MUST NOT show phase banners or extra grid loading tiles
- **AND** the standard RefreshIndicator MUST suffice

#### Scenario: Scroll load-more retains inline status

- **WHEN** the user scrolls to the bottom to load the next page (not pull-to-refresh)
- **THEN** the client MAY show compact feed-loading status at the grid footer
- **AND** MUST NOT suppress pagination loading solely because `_loading == true`

### Requirement: Feed 卡片与详情 SHALL NOT 对本人帖子展示距离

当帖子 `authorId` 等于当前已登录用户 wxId 时，客户端 **MUST NOT** 在推荐/关注 Feed 瀑布流卡片上展示距离角标，**MUST NOT** 在帖子详情 meta 行展示距离文案，即使响应 JSON 仍含 `distanceMeters`（兼容旧服务端）。他人帖子在 `distanceMeters` 非空且已格式化为展示文案时 **SHOULD** 照常展示距离。

#### Scenario: 推荐 Tab 本人帖无距离角标

- **WHEN** 用户在推荐 Tab 浏览 Feed 且某 item 作者为当前登录用户
- **THEN** 该卡片 **MUST NOT** 展示距离角标

#### Scenario: 详情页本人帖 meta 无距离

- **WHEN** 用户打开本人发布的帖子详情
- **THEN** meta 行（时间 · 属地 · 距离）**MUST NOT** 含距离片段

#### Scenario: 他人帖仍展示距离

- **WHEN** Feed 或详情展示他人帖子且 `distanceMeters` 有效
- **THEN** 客户端 **SHOULD** 展示格式化距离（m/km）
---
---
---
---

### Requirement: Square feed cards SHALL use light-surface containers

Feed cards for **non-debate** posts on 广场 SHALL wrap content in a light-surface container (`UcgSurfaceCard` or equivalent): solid low-contrast fill, `surfaceRadius` (~12 logical px), padding ~10, and NO `BackdropFilter`. **Debate** full-width cards SHALL use fake-glass panel per `ucg-feed-fake-glass` instead of `UcgSurfaceCard`.

moment 卡 MUST 轻表面；辩论全宽卡 MUST 假玻璃。

#### Scenario: moment 卡轻表面

- **WHEN** 用户在广场浏览 moment 帖
- **THEN** 卡片 SHALL 展示为轻表面矩形
- **AND** SHALL NOT 使用磨砂 blur

#### Scenario: 辩论全宽卡假玻璃

- **WHEN** 用户在广场浏览辩论帖
- **THEN** 全宽卡 SHALL 使用假玻璃 panel
- **AND** SHALL NOT 使用纯色 `UcgSurfaceCard` 作为外层容器

### Requirement: Square feed media preview SHALL cap at three images

Feed cards on 广场 (moment and debate) MUST show at most **3** image thumbnails in a horizontal row when `maxPreviewImages` is used. When the post has more than 3 images, the third cell MUST display an overflow badge `+N` where `N = totalImages - 3`. Video posts MUST show a single 16:9 preview tile. Distance MUST NOT overlay on media; distance belongs in the feed meta line only.

Feed 预览 MUST 最多 3 图；超出标 +N；距离仅在 meta 行。

#### Scenario: 五图帖展示 +2 角标

- **WHEN** 帖子含 5 张图片并在广场 Feed 渲染
- **THEN** App SHALL 展示前 3 张缩略图
- **AND** 第 3 张 MUST 显示角标 `+2`

#### Scenario: meta 行含时间与距离

- **WHEN** 帖子含 `ipLocationDisplay` 与可展示距离
- **THEN** Feed 卡 meta 行 SHALL 展示 `MM-dd HH:mm · {属地} · {距离}`（缺省字段省略）
- **AND** MUST NOT 在图片 overlay 上重复展示距离

### Requirement: Debate feed cards SHALL lazy-load arguments after vote

Debate full-width cards on 广场 MUST NOT request or render comment lists until the viewer has `myVoteSide` set (after successful vote or server-returned prior vote). After vote, the card SHALL fetch v1 comments and render `UcgDebateArgumentsBlock`. Cards MUST NOT auto-fetch comments based on `commentCount` alone on initial paint.

辩论卡 MUST 投票后才拉评论并展示论点。

#### Scenario: 未投票不展示论点

- **WHEN** 用户浏览辩论卡且 `myVoteSide` 为空
- **THEN** App SHALL NOT 调用评论列表 API
- **AND** SHALL NOT 渲染论点区块

#### Scenario: 投票后加载论点

- **WHEN** 用户在广场辩论卡投票成功
- **THEN** App SHALL 请求 v1 `GET /posts/{id}/comments`
- **AND** SHALL 展示论点列表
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

<!-- migrated-from: ucg-square-layout -->

### Requirement: UCG square SHALL toggle list and waterfall layouts with PK full-width

The UCG square tab MUST provide a top-right layout toggle (before or adjacent to the theme palette action) that switches between a vertical list layout and a waterfall (multi-column) layout. The preference MUST persist locally across launches. In waterfall mode, PK/debate posts (`isDebate`) MUST always occupy the full content width as an interrupting full-width band, not a single masonry cell. In list mode, all posts including debate remain full-width as today.

UCG 广场 **必须** 在右上角提供列表 ↔ 瀑布流切换并本地持久化；瀑布流中 PK/辩论帖 **必须** 始终全宽打断，不得缩成单列瀑布格。

#### Scenario: 切换布局

- **WHEN** 用户点击广场右上角布局切换图标
- **THEN** Feed MUST 在列表与瀑布流之间切换
- **AND** 再次冷启动后 MUST 恢复用户上次选择（本地 prefs）

#### Scenario: 瀑布流 PK 全宽

- **WHEN** 布局为瀑布流且 Feed 中出现辩论/PK 帖
- **THEN** 该帖 MUST 以全宽行展示
- **AND** 其上下普通帖可继续双列瀑布排列

#### Scenario: 列表模式全宽

- **WHEN** 布局为列表
- **THEN** 普通帖与辩论帖 MUST 均为全宽纵向列表项
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-theme-panel-glass -->

### Requirement: UCG feed and debate cards SHALL use panelGlass chrome

UCG square feed fake-glass panels and debate feed/share card shells SHALL resolve background gradients via `AppColor.panelGlassGradient` (or equivalent `panelGlass*` atoms) and MUST pair body/title text with `textOnPanelGlass` / muted variants. They MUST NOT use near-white `contentCard` as the dark-shell card base.

UCG 广场假玻璃与辩论 Feed/分享卡外壳 **必须** 经 `panelGlassGradient` / `panelGlass*` 取底，正文 **必须** 配对 `textOnPanelGlass`；暗壳 **不得** 以近白 `contentCard` 作卡底。

#### Scenario: 广场假玻璃挂 panelGlass

- **WHEN** 广场 Feed 渲染 `UcgFeedFakeGlassPanel`（含辩论动态卡）
- **THEN** 背景渐变 MUST 来自 `AppColor.panelGlassGradient`（可带可选 accent）
- **AND** 卡内主文案色 MUST 来自 `textOnPanelGlass`（或经其转发的 helper）
- **AND** MUST NOT 使用 `AppColor.contentCard` 作为暗壳卡底起笔

#### Scenario: 夜空下广场/辩论卡不发白

- **WHEN** 用户在夜空主题浏览 UCG 广场或辩论卡
- **THEN** 卡面 MUST 呈现主题色暗浮层观感（与预测 chrome 同族）
- **AND** 标题/正文 MUST 与卡底形成可读对比

### Requirement: Debate side category colors SHALL be semantic atoms

Left/right debate macaron gradients, label/percent colors, and VS chip fill/border/foreground SHALL be exposed as semantic atoms on `AppColor` / `AppVisualTokens` (or equivalent). Debate widgets MUST NOT hard-code category colors via `Color(0x…)` or `Colors.white` / `Colors.black` for those roles.

辩论左右侧渐变、标签/百分比字色、VS 中心钮填色/描边/前景 **必须** 经语义原子暴露；辩论 widget **不得** 对上述角色硬编码 `Color(0x…)` 或零散 `Colors.white` / `Colors.black`。

#### Scenario: VS 条取色经原子

- **WHEN** 渲染辩论 VS 条左右侧与中心钮
- **THEN** 渐变与字色 MUST 来自 `AppColor`（或转发原子的 helper）辩论侧角色
- **AND** `ucg_debate_vs_bar.dart` MUST NOT 内联马卡龙 `Color(0x…)` 常量作为填色源

#### Scenario: 左右侧仍可辨

- **WHEN** 经典或夜空主题下查看辩论卡
- **THEN** 左/右侧颜色角色 MUST 仍可区分（原子初值可对齐原品牌观感）

### Requirement: UCG business UI SHALL resolve colors via AppColor contract

UCG feature UI (shell text, panel text, dividers, card chrome) SHALL obtain colors through `AppColor` (or thin wrappers that only forward `AppColor` / tokens). Direct `Theme.extension<AppVisualTokens>()` field reads for those roles and ad-hoc hard-coded greys/whites for card chrome MUST NOT remain in migrated call sites. Immersive media scrims, if retained, MUST go through a single AppColor (or equivalent) atom entry rather than scattered literals.

UCG 业务 UI（壳字、面板字、分割线、卡 chrome）**必须** 经 `AppColor`（或仅转发的薄封装）取色；已迁移调用点 **不得** 再直读 tokens 字段或用零散白/灰硬编码卡 chrome。媒体沉浸遮罩若保留，**必须** 收口到单一原子入口。

#### Scenario: UcgTheme 不另起色源

- **WHEN** 代码经 `UcgTheme` 取壳上主文案色
- **THEN** 实现 MUST 转发 `AppColor.textPrimary`（或等价原子）
- **AND** MUST NOT 独立维护第二套色值表

#### Scenario: 假玻璃 helper 对齐 panelGlass

- **WHEN** 调用 `ucgFeedFakeGlassTextColor` / hint / secondary helpers
- **THEN** 返回色 MUST 派生自 `textOnPanelGlass` 族，而非 `textOnContentCard`
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-unread-badge-chrome -->

### Requirement: In-app UCG unread dots SHALL use fixed red via AppColor

The shell bottom **消息** tab unread indicator and the prediction-page UCG square EdgeDock ball unread indicator MUST use a fixed red color from `AppColor` (e.g. `AppColor.unreadDot`), and MUST NOT use `ColorScheme.primary` / `AppColor.primary` so the dots do not change with the user theme palette. Launcher icon badge color remains OS-controlled and is out of scope.

消息 Tab 未读红点与预测页广场悬浮球未读红点 **必须** 使用 `AppColor` 固定红语义色，**必须 NOT** 跟随主题 primary。桌面图标角标颜色由系统绘制，不在本需求范围。

#### Scenario: 消息 Tab 红点不跟主题

- **WHEN** 用户切换应用主题色且存在 UCG 未读（`ucgUnreadCountProvider > 0`）
- **THEN** 底部「消息」未读点 MUST 仍为固定红
- **AND** MUST NOT 变为新的 primary 色

#### Scenario: 悬浮球红点不跟主题

- **WHEN** 预测页广场球展示未读点且用户已换主题
- **THEN** 球上未读点 MUST 为同一固定红语义色
- **AND** MUST NOT 使用 `AppColor.primary`
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-visual-system -->

### Requirement: UCG UI SHALL reuse feeding-module theme tokens

All UCG screens MUST inherit the app-wide theme from `AppThemeScope` and read colors via `AppVisualTokens` and `Theme.of(context).colorScheme` (especially `primary`). UCG MUST NOT introduce a separate color palette or hardcoded brand colors outside existing theme helpers (`themePrimaryBlend`, `visualTokensOf`).

UCG 必须继承全 App 主题 token；强调色与 shell 背景解析结果与喂养页一致，但 UCG 允许采用与喂养不同的**简约**表面风格（见下文），不得引入独立色板。

#### Scenario: 切换主题预设后 UCG 同步变色
- **WHEN** 用户在设置中切换宝宝主题/背景预设
- **THEN** UCG 壳、广场、消息、我的页的 shell 背景、强调色与选中态 SHALL 与喂养页使用同一套 token 解析结果

#### Scenario: 强调交互使用主题色
- **WHEN** 用户查看底部导航选中项、点赞态、链接或未读红点
- **THEN** UI SHALL 使用 `ColorScheme.primary` 或其 `withValues(alpha: …)` 变体，而非固定 hex

### Requirement: UCG layout SHALL be immersive without separated top tab chrome

UCG pages MUST NOT use a visually separated top TabBar or AppBar color block that splits header from content (different background colors or elevation seam). Page root SHALL use `Scaffold(backgroundColor: shellColor)` with continuous background. Sub-tabs (e.g. 广场 关注/推荐) SHALL be inline segmented controls embedded in the content column below an immersive header (pattern: `HomeImmersiveHeader`), sharing the same `shellColor` as the list below.

#### Scenario: 广场关注/推荐无头身分离
- **WHEN** 用户打开广场 Tab
- **THEN** 关注/推荐切换控件 SHALL 内嵌于顶栏行（轻量文字选中：颜色+字重），且 SHALL NOT 渲染为独立 Material `TabBar` 条叠在 contrasting 背景上

#### Scenario: 无独立 AppBar 色块
- **WHEN** 用户浏览 UCG 任意 Tab 根页面
- **THEN** UI SHALL NOT 显示与 `shellColor` 不一致的 `AppBar` 背景色块；顶栏标题/返回 SHALL 采用沉浸式布局（透明/同 shell 背景）

### Requirement: UCG inline surfaces SHALL use minimal light-surface styling

UCG inline cards, list rows, input docks, and bottom navigation on Tab pages (广场、消息、我的等) MUST continue to use minimal styling without `BackdropFilter` glass. **Exception:** the **publish flow** (compose entry bottom sheet, camera sub-sheet, custom album picker page, compose screen glass panel, compose exit glass dialog) MAY use `HistoryEditGlassPanel` and feeding-module glass morphism. This exception MUST NOT apply to feed cards, message list rows, or profile inline sections.

Tab 内联 UI 仍须简约无玻璃；**例外**：发布动线（入口 sheet、拍摄子 sheet、自建相册页、发布页 glass panel、退出 glass dialog）允许使用喂养模块玻璃拟态；该例外不得扩展到广场 Feed 卡片、消息列表或我的资料内联区。

#### Scenario: 广场 Feed 仍无玻璃
- **WHEN** 用户在广场 Tab 浏览 Feed
- **THEN** 帖子卡片 SHALL NOT 使用 `BackdropFilter` 玻璃容器

#### Scenario: 发布动线允许玻璃
- **WHEN** 用户从「+」进入发布流程（sheet、相册页或 compose）
- **THEN** App MAY 使用 `HistoryEditGlassPanel` 或等价玻璃 overlay 组件

### Requirement: UCG selection states SHALL use lightweight color and weight only

Selected tabs, segmented controls, and bottom navigation items MUST indicate selection via `ColorScheme.primary` and font weight only. They MUST NOT render background pill fills (e.g. `primary.withValues(alpha: 0.12)` rounded boxes) on selected inline nav items.

选中态必须仅通过主题色与字重区分，不得使用圆角底色 pill 块（底栏、顶栏 segmented 均适用）。

#### Scenario: 底栏选中无底色块
- **WHEN** 用户选中底部「广场」或「我的」
- **THEN** 图标与标签 SHALL 使用 primary 色与较重字重，且 SHALL NOT 显示选中底色圆角块

#### Scenario: 广场推荐关注轻量选中
- **WHEN** 用户在广场切换推荐/关注
- **THEN** 选中项 SHALL 仅以 primary 色与字重区分，无独立背景盒

### Requirement: UCG scaffolds SHALL not resize for keyboard inset by default

UCG page scaffolds (`UcgScaffold` and equivalent) MUST default to `resizeToAvoidBottomInset: false` so primary content does not jump when the keyboard opens; text input SHALL be managed via `keyboard-top-input-confirm-bar`.

UCG 页面 Scaffold 默认不得因键盘 inset 顶起主体内容；输入体验由键盘顶部确认条承接。

#### Scenario: 键盘弹出布局稳定
- **WHEN** 用户在 UCG 页面聚焦受管控输入框
- **THEN** 主体内容区域 SHALL 保持位置稳定，键盘顶部 SHALL 显示确认条

### Requirement: UCG post detail MAY retain atmospheric backdrop blur

The immersive post detail screen MAY keep a full-screen atmospheric `BackdropFilter` blur on the hero image or cover for depth. This exception MUST NOT be applied to inline cards, bottom bars, or input docks.

帖子详情页允许保留全屏氛围模糊背景；该例外不得延伸至 Feed 卡片、底栏或输入条。

#### Scenario: 详情氛围 blur 保留
- **WHEN** 用户打开帖子详情且存在封面图
- **THEN** 背景层 MAY 使用 `BackdropFilter` 模糊，内容区仍无圆角玻璃卡包裹

### Requirement: Publish flow glass SHALL reuse feeding-module components

Glass surfaces in the publish flow MUST reuse existing feeding-module primitives (`HistoryEditGlassPanel`, `showGlassAdaptiveBottomSheet`, `showGlassDialog`, `historyEditGlassTextColor`, etc.) rather than introducing a separate UCG-only glass theme. Accent color SHOULD use `ColorScheme.primary` as `eventAccent`.

发布动线玻璃须复用喂养模块现有组件，accent 建议使用 `ColorScheme.primary`，不得另起独立 UCG 玻璃色板。

#### Scenario: 复用 HistoryEditGlassPanel
- **WHEN** 发布页渲染主编辑区
- **THEN** App SHALL 使用 `HistoryEditGlassPanel`（或对其的 thin wrapper）
- **AND** App SHALL NOT 复制一套独立 blur 参数而不复用现有组件

### Requirement: UCG light-surface text SHALL use readable foreground on recordsCardColor

When UCG inline surfaces use `recordsCardColor`, light glass fills, or equivalent high-luminance backgrounds, foreground text and icons MUST use `AppVisualTokens.onRecordsCard` (or a color derived from `_readableOn` of that surface fill). UCG MUST NOT use `onShell` for body text on such light surfaces when `isDarkShell` is true.

UCG 在浅色 records 卡或 light glass 背景上 MUST 使用 `onRecordsCard` 等可读前景色，暗色 shell 下不得白底配 `onShell` 白字。

#### Scenario: 夜空下广场卡片可读
- **WHEN** 用户生效主题为夜空且浏览 UCG 广场 Feed 卡片
- **THEN** 卡片内标题与元信息文字 SHALL 与卡片背景对比度可读（深色字 on 浅色卡）

#### Scenario: 夜空下发布页 light glass 可读
- **WHEN** 用户在夜空主题下打开发布页 `UcgComposeLightGlassPanel` 区域
- **THEN** 正文、占位 hint 与次要文案 SHALL 使用相对 panel 填充色可读的前景色

#### Scenario: 深色 shell 下列表行浅底可读
- **WHEN** `UcgSurfaceCard` 使用 `recordsCardColor` 填充且 `isDarkShell` 为 true
- **THEN** 卡片内文字 SHALL 使用 `onRecordsCard` 而非 `onShell`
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

<!-- migrated-from: ucg-wxid-identity -->

### Requirement: UCG user identity SHALL derive from JWT sub as wxId

The app MUST treat JWT access token `sub` claim as the UCG account identifier (`wxId`), matching gateway injection of `X-Internal-Wx-Id` to ucg-service. `ucgCurrentUserIdProvider` SHALL be synchronized from `sessionProvider` access token on login, refresh, and logout. Profile fetch MAY enrich nickname/avatar but MUST NOT be the sole source of wxId.

#### Scenario: 登录后同步 wxId
- **WHEN** 用户登录成功且 access token `sub` 为 `"12345"`
- **THEN** `ucgCurrentUserIdProvider` SHALL 立即为 `"12345"`，无需等待 `fetchMyProfile` 完成

#### Scenario: 刷新 token 后更新 wxId
- **WHEN** silent refresh 返回新 access token 且 `sub` 变化
- **THEN** UCG 当前用户 ID SHALL 同步更新

#### Scenario: 登出清空 wxId
- **WHEN** 用户登出
- **THEN** `ucgCurrentUserIdProvider` SHALL 置为 null

### Requirement: UCG SHALL NOT require separate login from feeding module

UCG authenticated actions MUST reuse the same `sessionProvider` access token and login flow as the feeding module. The app SHALL NOT introduce a separate UCG login endpoint, token store, or credential prompt beyond existing app login/bind-wechat flows.

#### Scenario: 发帖复用喂养 token
- **WHEN** 已登录用户从 UCG 发布动态
- **THEN** HTTP 请求 SHALL 携带与喂养 API 相同的 Bearer access token

#### Scenario: 无 UCG 独立登录页
- **WHEN** UCG 需要鉴权
- **THEN** App SHALL 引导至现有 `/login` 或绑定流，且 SHALL NOT 展示 UCG 专用账号密码登录

### Requirement: wxId zero device-only sessions SHALL show explicit UCG gate message

When JWT `sub` is `"0"` or empty while `isLoggedIn` may still be true (device-only session), UCG actions requiring a bound WeChat account MUST be blocked with a clear user-facing message (e.g. 请先绑定微信账号后再使用社区功能) and guidance to existing bind/login—not a generic silent failure or misleading「去登录」when already device-authenticated.

#### Scenario: 设备态用户尝试发帖
- **WHEN** 用户已设备登录但 `sub` 为 `"0"` 并尝试发布动态
- **THEN** App SHALL 展示绑定微信提示，且 SHALL NOT 调用 `POST /posts`

#### Scenario: 设备态用户可浏览推荐
- **WHEN** `sub` 为 `"0"` 用户打开推荐 Tab
- **THEN** App SHALL 仍允许匿名加载 `GET /feed/recommend`（与 gateway 白名单一致）

### Requirement: Profile by wxId SHALL support anonymous read via gateway whitelist

`GET /ucg/app/api/profile/{wxId}` MUST be callable without Bearer when gateway anonymous whitelist is configured, enabling read-only他人主页 from Feed avatar tap while logged out.

#### Scenario: 未登录查看他人主页
- **WHEN** 未登录用户从推荐 Feed 点击他人头像
- **THEN** App SHALL 请求 `GET /profile/{wxId}`（`withAuthorization: false` 若网关白名单已配置）并展示只读资料页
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

### Requirement: UCG chat WebSocket client MUST be removed

The App client MUST NOT connect to `/ucg/app/ws/chat` (or equivalent UCG chat WebSocket). Realtime inbound chat via WebSocket MUST be disabled. UCG private-message **HTTP** APIs (conversations list, create, history, send, read/pin/delete) MAY remain callable. 客户端 MUST NOT 连接 UCG 聊天 WebSocket；实时 WS 收信 MUST 停用；私信 HTTP MAY 保留。

#### Scenario: 主壳激活不再拉起 UCG chat WS

- **WHEN** 用户进入主壳且 UCG 会话逻辑运行
- **THEN** 客户端 MUST NOT 将 UCG chat WebSocket `connectionDesired` 设为 true
- **AND** MUST NOT 对 `/ucg/app/ws/chat` 发起 Upgrade

#### Scenario: 私信 HTTP 仍可调用

- **WHEN** 已登录用户打开会话列表并请求会话分页
- **THEN** 客户端 MAY 继续调用既有 conversations HTTP API
- **AND** MUST NOT 依赖聊天 WS 才能完成该 HTTP 列表请求
