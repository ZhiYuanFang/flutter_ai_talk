# settings-legal

## Purpose

设置中心入口、反馈列表与提交，以及应用内法律文档与隐私文案展示表面。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: app-legal-docs -->

### Requirement: 隐私政策 SHALL 披露 UGC 社区与第三方 AI 数据处理

`resource/public/privacy-policy.html` MUST document UGC community data collection, third-party AI processing (DashScope polish, Green moderation), related-party disclosure, and a collect vs not-collect matrix aligned with actual app behavior.

`resource/public/privacy-policy.html` MUST 增补：UGC 社区模块收集的资料与内容；AI 润笔与内容审核涉及的第三方服务（具名 DashScope、Green）；利害关系说明；「我们收集 / 我们不收集」对照表。文档 MUST 更新生效日期。When-In-Use precise location for UCG distance display MUST be documented as optionally collected with user consent; denial MUST NOT block core app use.

#### Scenario: 用户阅读 UGC 数据收集说明

- **WHEN** 用户打开 `/privacy-policy.html`
- **THEN** 页面 MUST 说明收集 UGC 个人资料（昵称、头像等）、帖子/评论/点赞/关注、私信、互动通知
- **AND** MUST 说明媒体文件存储于 OSS/CDN 及内容 hash 去重机制
- **AND** MUST 说明 IP 仅解析为属地标签，不持久化原始 IP

#### Scenario: 用户阅读第三方 AI 披露

- **WHEN** 用户阅读隐私政策第三方服务章节
- **THEN** MUST 披露 AI 润笔将所选图片与正文发送至 DashScope 生成文案
- **AND** MUST 披露 Green 内容安全用于文本/图片审核
- **AND** MUST 说明喂养 AI 对话为独立场景（输入与近期喂养记录）

#### Scenario: 用户阅读定位收集说明

- **WHEN** 用户阅读「我们收集」或 UGC 定位相关章节
- **THEN** MUST 说明在用户授权「使用时定位」后，App 会读取设备坐标用于 UCG 广场展示动态距离及发帖附带位置
- **AND** MUST 说明拒绝定位仍可使用 UGC，仅不展示距离

#### Scenario: 用户阅读不收集声明

- **WHEN** 用户阅读「我们不收集」或等效章节
- **THEN** MUST 明确不收集通讯录、IDFA/第三方追踪、Apple 邮箱姓名
- **AND** MUST NOT 声明「不收集 GPS 精确定位」（已改为可选使用时收集）
- **AND** MUST 说明 UGC 模块不使用麦克风
- **AND** MUST 说明发帖草稿仅保存在用户设备本地

### Requirement: 用户协议 SHALL 包含 UGC 社区行为规范

`resource/public/user-agreement.html` MUST include community conduct rules for the UGC module. Document MUST include an updated effective date.

`resource/public/user-agreement.html` MUST 增补 UGC 社区行为规范（禁止违法、侵权、骚扰、 spam 等）；MUST 更新生效日期。

#### Scenario: 用户阅读社区规范

- **WHEN** 用户打开 `/user-agreement.html`
- **THEN** 页面 MUST 包含社区发帖、评论、互动的行为准则与违规处理说明

### Requirement: 合规文档 URL SHALL 保持不变

gateway-app exposed legal document paths MUST remain `/privacy-policy.html` and `/user-agreement.html`; clients MUST NOT need URL changes for this revision.

gateway-app 暴露路径 MUST 仍为 `/privacy-policy.html` 与 `/user-agreement.html`（`gateway_app_register.go`）；客户端 WebView 加载 URL MUST NOT 变更。

#### Scenario: 客户端加载合规文档

- **WHEN** 客户端请求既有隐私政策或用户协议 URL
- **THEN** gateway MUST 返回更新后的 HTML 内容
- **AND** 路径 MUST 与修订前相同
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

<!-- migrated-from: feedback-admin -->

### Requirement: Admin feedback list API SHALL paginate and support unreplied filter

`GET /device/admin/api/feedback/list` MUST require admin authentication (`X-Admin-Password` or documented equivalent). It SHALL accept `page` (default 1), `pageSize` (default 20, max 100), and `unrepliedOnly` (boolean). Results MUST be ordered by `created_at` descending and include pagination fields `list`, `total`, `page`, `pageSize`. Each list item MUST expose `id`, `wxId`, `question`, `officialReply`, `status`, `createdAt`, `repliedAt`.

Admin 反馈列表 API 须分页、支持仅未回复筛选，按时间倒序。

#### Scenario: 默认分页列表
- **WHEN** 管理员请求 `GET /device/admin/api/feedback/list?page=1&pageSize=20`
- **THEN** 响应 SHALL 返回最多 20 条记录及 `total`
- **AND** 记录 SHALL 按 `createdAt` 从新到旧排序

#### Scenario: 仅未回复筛选
- **WHEN** 管理员请求 `unrepliedOnly=true`
- **THEN** 响应 `list` SHALL 仅包含 `status=0`（或 `officialReply` 为空）的记录

### Requirement: Admin reply API SHALL allow exactly one official reply per feedback

`POST /device/admin/api/feedback/reply` MUST accept `{ "id": <int64>, "officialReply": "<text>" }`. `officialReply` MUST be non-empty after trim and MUST NOT exceed 2000 characters. The server SHALL set `official_reply`, `status=1`, and timestamps only when the target row is currently unreplied. If the row already has an official reply (`status=1` or `official_reply` non-null), the API MUST reject the request with a business error and MUST NOT modify existing reply text.

Admin 回复 API 每条反馈仅允许回复一次；已回复记录 MUST 拒绝二次回复。

#### Scenario: 首次回复成功
- **WHEN** 管理员对 `status=0` 的记录 POST 合法 `officialReply`
- **THEN** 服务 SHALL 返回 `code=0`
- **AND** 该记录 `status` SHALL 变为 1 且 `officialReply` 持久化

#### Scenario: 二次回复拒绝
- **WHEN** 管理员对已回复记录再次 POST `officialReply`
- **THEN** 服务 SHALL 返回 `code≠0` 及明确错误信息
- **AND** 数据库中 `officialReply` SHALL 保持原值不变

### Requirement: Admin feedback-records page SHALL mirror qa-records independent page pattern

The system MUST serve `resource/public/feedback-records.html` at `/device/admin/feedback-records`. The page MUST use admin password login, call `/device/admin/api/feedback/*`, display a paginated table (newest first), provide an「仅未回复」filter toggle, show reply action only for unreplied rows, and include a link back to `/device/admin`. `admin.html` MUST include a card entry (with「展开更多」link to the full page when applicable) consistent with the QA card pattern.

Admin 须提供独立 `feedback-records.html` 分页管理页，并在 `admin.html` 提供入口卡片。

#### Scenario: 独立页访问
- **WHEN** 管理员打开 `/device/admin/feedback-records` 并输入正确口令
- **THEN** 页面 SHALL 展示分页反馈表格
- **AND** SHALL 提供「仅未回复」筛选与刷新操作

#### Scenario: 已回复行不可再编辑
- **WHEN** 列表中某行 `status=1`
- **THEN** 页面 SHALL NOT 展示可编辑回复表单或提交按钮
- **AND** SHALL 只读展示已有 `officialReply`

#### Scenario: admin 卡片入口
- **WHEN** 管理员在 `/device/admin` 主页查看设备管理
- **THEN** 页面 SHALL 展示「用户反馈」相关卡片
- **AND** SHALL 提供跳转 `/device/admin/feedback-records` 的链接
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

<!-- migrated-from: feedback-api -->

### Requirement: App feedback APIs SHALL require JWT and scope data by wx_id

All `/device/app/api/feedback/*` endpoints MUST require a valid access_token (JWT). The server SHALL derive `wx_id` from the token `sub` claim and MUST only return or create feedback rows for that `wx_id`. Unauthenticated requests MUST return 401.

App 反馈 API 须 JWT 鉴权，数据 MUST 按 token 内 `wx_id` 作用域隔离；未登录返回 401。

#### Scenario: 未登录访问列表
- **WHEN** 客户端请求 `GET /device/app/api/feedback/list` 且无有效 JWT
- **THEN** 服务 SHALL 返回 401
- **AND** SHALL NOT 返回任何反馈数据

#### Scenario: 用户无法查看他人反馈
- **WHEN** 用户 A 的 JWT 请求反馈列表
- **THEN** 响应 SHALL 仅包含 `wx_id` 等于用户 A 的记录
- **AND** SHALL NOT 包含其他用户的反馈

### Requirement: App SHALL list current user feedback in reverse chronological order

`GET /device/app/api/feedback/list` SHALL return all feedback rows for the authenticated `wx_id`, ordered by `created_at` descending. Each item MUST include `id`, `question`, `officialReply` (nullable), `status`, `createdAt`, and `repliedAt` (nullable when applicable).

App 须提供当前用户反馈历史列表 API，按提交时间倒序。

#### Scenario: 有历史记录
- **WHEN** 已登录用户请求反馈列表且存在 3 条历史
- **THEN** 响应 `code=0` 且 `data.list` SHALL 含 3 项
- **AND** 列表 SHALL 按 `createdAt` 从新到旧排序

#### Scenario: 无历史记录
- **WHEN** 已登录用户请求反馈列表且无记录
- **THEN** 响应 `code=0` 且 `data.list` SHALL 为空数组

### Requirement: App SHALL submit new feedback with validated question text

`POST /device/app/api/feedback/submit` MUST accept JSON body `{ "question": "<text>" }`. `question` MUST be non-empty after trim and MUST NOT exceed 2000 characters. On success the API SHALL create a new `feedback` row with `status=0` and return the created record (or its `id`).

App 须提供提交反馈 API，校验问题正文非空且长度合法。

#### Scenario: 成功提交
- **WHEN** 已登录用户 POST `{ "question": "希望增加夜间模式" }`
- **THEN** 服务 SHALL 返回 `code=0`
- **AND** 数据库 SHALL 新增一条该用户的待回复反馈

#### Scenario: 空问题拒绝
- **WHEN** 已登录用户 POST `{ "question": "   " }`
- **THEN** 服务 SHALL 返回业务错误（`code≠0`）
- **AND** SHALL NOT 插入记录

#### Scenario: 超长问题拒绝
- **WHEN** 已登录用户 POST 超过 2000 字符的 `question`
- **THEN** 服务 SHALL 返回业务错误
- **AND** SHALL NOT 插入记录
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

<!-- migrated-from: feedback-data-model -->

### Requirement: Feedback table SHALL persist user questions and official replies in ai_voice_device

The system MUST create a `feedback` table in the `ai_voice_device` database (and `ai_voice_device_test` for test environments) with at least: `id` (PK), `wx_id` (NOT NULL, indexed), `question` (NOT NULL, max 2000 chars), `official_reply` (nullable, max 2000 chars), `status` (0=pending, 1=replied), `created_at`, `updated_at`, and optionally `replied_at`. Each row MUST belong to exactly one `wx.id`.

系统须在 `ai_voice_device` 库创建 `feedback` 表，持久化用户问题与官方回复，并按 `wx_id` 关联账号。

#### Scenario: 新反馈入库
- **WHEN** App 成功提交一条合法反馈
- **THEN** 系统 SHALL 插入一行 `feedback`，`wx_id` 为当前用户，`status=0`，`official_reply` 为 NULL
- **AND** `created_at` SHALL 记录提交时间

#### Scenario: 官方回复后状态更新
- **WHEN** Admin 对 `status=0` 的记录执行首次回复
- **THEN** 系统 SHALL 写入 `official_reply` 并将 `status` 设为 1
- **AND** `updated_at`（及 `replied_at` 若存在）SHALL 更新为回复时间

### Requirement: Feedback indexes SHALL support user list and admin unreplied filter

The table MUST have an index on `(wx_id, created_at)` for per-user history queries and an index on `(status, created_at)` for admin unreplied filtering.

表须具备支持按用户查历史与按未回复状态筛选的索引。

#### Scenario: 按用户查历史
- **WHEN** 服务按 `wx_id` 查询反馈列表
- **THEN** 查询 SHALL 可利用 `(wx_id, created_at)` 索引按时间倒序返回

#### Scenario: Admin 仅未回复筛选
- **WHEN** Admin 请求 `unrepliedOnly=true`
- **THEN** 查询 SHALL 可利用 `(status, created_at)` 索引筛选 `status=0` 记录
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

<!-- migrated-from: feedback-list-screen -->

### Requirement: Feedback list screen SHALL use settings glass morphism visual system

The feedback list screen MUST NOT use raw UCG minimal cards (`UcgSurfaceCard` or equivalent) as primary containers. It MUST use the settings-center glass visual system: gradient scaffold background (shell → primaryContainer blend), transparent `AppBar`, and `_SettingsGlassPanel` (or extracted shared equivalent) for list cards, empty state, and bottom input dock. Blur, border radius (~22), and gradient border styling MUST match `settings_screen.dart` conventions.

反馈列表页 MUST 使用设置中心玻璃拟态，不得使用裸 UCG 简约卡片。

#### Scenario: 页面背景与 AppBar
- **WHEN** 用户打开反馈列表页
- **THEN** Scaffold SHALL 使用与设置中心一致的渐变背景
- **AND** AppBar SHALL 为透明样式、标题「反馈建议」

#### Scenario: 列表项玻璃卡片
- **WHEN** 页面展示一条或多条历史反馈
- **THEN** 每条记录 SHALL 包裹在玻璃 panel 内（圆角、blur、渐变描边）
- **AND** SHALL NOT 使用 UCG 白底简约卡片作为主容器

#### Scenario: 底部输入 dock 玻璃样式
- **WHEN** 用户查看页面底部提交区域
- **THEN** 输入区与「提交」按钮 SHALL 置于玻璃 panel dock 内
- **AND** 提交按钮 SHALL 使用 `ColorScheme.primary` 胶囊样式

### Requirement: Feedback list screen SHALL display history with question and official reply

The screen MUST load the current user's feedback via `GET /device/app/api/feedback/list` on open (and after successful submit). Each item MUST show the user's `question`. If `officialReply` is present, it MUST be displayed as the official response; otherwise the UI MUST show a subdued「等待官方回复」(or equivalent) placeholder. Items MUST be ordered newest first (matching API).

反馈列表页须展示用户问题与官方回复（或等待回复占位）。

#### Scenario: 展示已回复记录
- **WHEN** 某条反馈 `officialReply` 非空
- **THEN** 列表项 SHALL 同时展示用户问题与官方回复正文

#### Scenario: 展示待回复记录
- **WHEN** 某条反馈尚无官方回复
- **THEN** 列表项 SHALL 展示用户问题
- **AND** SHALL 展示弱化文案表明等待官方回复

#### Scenario: 提交后刷新列表
- **WHEN** 用户成功提交新反馈
- **THEN** 列表 SHALL 刷新并置顶显示新记录
- **AND** 输入框 SHALL 清空

### Requirement: Feedback list screen SHALL provide empty state welcome text

When the user has no feedback history, the screen MUST show a welcome message inside a glass panel (e.g. encouraging the user to share suggestions), instead of a blank list.

无历史记录时须展示玻璃容器内的欢迎引导文案。

#### Scenario: 空列表欢迎态
- **WHEN** API 返回空列表
- **THEN** 页面 SHALL 在玻璃 panel 内展示欢迎/引导文案
- **AND** 底部提交 dock SHALL 仍可用

### Requirement: Feedback list screen SHALL allow submitting new feedback from bottom input

The screen MUST provide a text input and「提交」button in the bottom glass dock. Submit MUST call `POST /device/app/api/feedback/submit` with trimmed `question`. Empty submit MUST be disabled or rejected with user-visible feedback. The dock SHOULD adjust for keyboard `viewInsets`.

底部须提供输入框与提交按钮，调用提交 API。

#### Scenario: 成功提交
- **WHEN** 用户输入非空问题并点击「提交」
- **THEN** App SHALL 调用提交 API
- **AND** 成功时 SHALL toast 或等价提示并刷新列表

#### Scenario: 空内容不可提交
- **WHEN** 输入框仅为空白
- **THEN**「提交」SHALL 为 disabled 或点击后提示不可为空
- **AND** App SHALL NOT 调用提交 API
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

<!-- migrated-from: invite-code-howto -->

### Requirement: How-to page explains invite code sources and acquisition paths
The client SHALL provide a dedicated screen titled「如何获取邀请码」that explains invite-code sources and acquisition methods. The page MUST state that users who have activated the square can view their own invite code on 广场 → 我的 for others to redeem. The page MUST offer method 1: enter the square to obtain a code from other users, with a button that closes the how-to page and clears the feature-unlock hub from the navigation stack by navigating to `/home` and requesting `HomePagerPage.ucg`. The page MUST offer method 2: join the official WeChat group, shown only when catalog `inviteGroupQrUrl` is non-empty after URL resolution, including the QR image (tap opens fullscreen lightbox). When `inviteGroupQrUrl` is empty or the image fails to load, method 2 MUST NOT be shown (or the QR block MUST be fully hidden). UCG eligibility MUST NOT be pre-checked on this button; unqualified users MUST still land on the UCG pager page and be blocked by the existing eligibility shell. 客户端必须提供标题为「如何获取邀请码」的独立页：说明广场激活用户可在广场→我的查看邀请码；方式 1 进广场拿码（按钮清掉 howto 与开通中心栈，go `/home` 并切 UCG）；方式 2 仅当 `inviteGroupQrUrl` 非空展示微信群二维码（失败整块隐藏）；进广场不做资格预检。

#### Scenario: Page title and source copy
- **WHEN** the user opens the invite how-to screen
- **THEN** the AppBar or page title MUST be「如何获取邀请码」
- **AND** the body MUST explain that activated square users can find their invite code under 广场 → 我的

#### Scenario: Enter square clears hub stack
- **WHEN** the user taps「进入广场」（或等价文案）on the how-to page, possibly after opening how-to from the unlock hub
- **THEN** the client MUST navigate such that neither the how-to page nor `/features/unlock` remains on the stack
- **AND** MUST show the home shell on the UCG page index

#### Scenario: WeChat group only when QR URL present
- **WHEN** catalog `inviteGroupQrUrl` is non-empty and the image loads
- **THEN** the how-to page MUST show the WeChat group acquisition method with the QR image

#### Scenario: No QR when URL empty
- **WHEN** `inviteGroupQrUrl` is missing or empty
- **THEN** the how-to page MUST NOT show the WeChat group QR block

#### Scenario: Unqualified UCG still switches page
- **WHEN** the user is not UCG-qualified and taps enter-square
- **THEN** the client MUST still switch to the UCG home page index
- **AND** the existing eligibility UI MUST block square content (no extra gate on the how-to page)

### Requirement: Shared invite-code dialog lives in feature_unlock UI module
The client SHALL implement a shared glass invite-code input dialog under `app/lib/ui/feature_unlock/` for the feature unlock hub (and any other non-slot invite unlock callers that still exist). The dialog MUST NOT be required by a prediction slot-full flow (that product capability is removed). The dialog MUST accept injectable title, body/subtitle, and confirm-button label. The left action MUST be labeled「获取邀请码」and MUST return a distinct how-to result (not a redeem code). The confirm action MUST pop the trimmed input string (including empty). The `TextEditingController` MUST be owned and disposed by the dialog body `State` (MUST NOT dispose after `await show*` returns). Callers MUST use this shared dialog rather than private duplicate widgets. 共享邀请码弹窗必须落在 `app/lib/ui/feature_unlock/`，服务于开通中心等现存邀请开通调用方；**不得**再绑定预测槽位满额流程；标题/正文/确认文案可注入；左键「获取邀请码」；确认弹出修剪后字符串；controller 归弹层 State。

#### Scenario: How-to action from dialog
- **WHEN** the user taps「获取邀请码」in the shared dialog
- **THEN** the dialog MUST close with a how-to result
- **AND** the caller MUST navigate to the「如何获取邀请码」screen

#### Scenario: Confirm returns trimmed code
- **WHEN** the user taps the confirm button with input「  ABC  」
- **THEN** the dialog MUST pop with「ABC」

#### Scenario: Empty confirm still pops empty string
- **WHEN** the user taps confirm with empty input
- **THEN** the dialog MUST pop with an empty string (caller decides silent dismiss vs navigate)

#### Scenario: Prediction page MUST NOT use slot-full invite dialog
- **WHEN** 用户在智能预测页开启事项预测开关
- **THEN** 客户端 MUST NOT 因「预测槽位已满」打开共享邀请码弹窗
- **AND** 预测页 MUST NOT 保留仅服务于该流程的无用 invite_code_dialog 引用

### Requirement: Shared invite-code dialog MUST consume optional brand accent and logo

The shared glass invite-code dialog under `app/lib/ui/feature_unlock/` MUST accept optional `eventAccent` and `logoUrl` parameters (in addition to injectable title, body, and confirm label). When provided, the dialog MUST pass `eventAccent` to the glass shell and FeatureLogo, and MUST use that accent for the confirm FilledButton background (`ColorScheme.primary` when null). Existing how-to / confirm / empty-code pop semantics MUST remain unchanged. 共享邀请码弹窗 **必须** 支持可选功能色与 logo；有色时玻璃边、Logo、确认钮跟色；业务结果语义不变。

#### Scenario: Brand parameters forwarded

- **WHEN** a caller opens the shared dialog with `eventAccent` and `logoUrl`
- **THEN** the glass panel MUST receive that accent
- **AND** FeatureLogo MUST receive that logoUrl and accent
- **AND** the confirm button background MUST use that accent

#### Scenario: Controller lifecycle unchanged

- **WHEN** the shared invite dialog is shown
- **THEN** the TextEditingController MUST still be owned and disposed by the dialog body State
---
---
---
---
---
---
---
---
---

<!-- migrated-from: settings-center -->

### Requirement: 单宝宝信息展示

The system SHALL display exactly one linked baby’s summary for the signed-in account (server or mock fields). 系统必须展示与当前登录账户关联的**唯一**宝宝信息（字段由服务端或 Mock 提供）。

#### Scenario: 已登录用户查看设置

- **WHEN** 用户在已登录状态下打开设置中心
- **THEN** 系统必须展示仓库返回的该宝宝摘要字段

### Requirement: 设置内打开隐私政策

The system SHALL open the privacy policy URL in-app from Settings using the same approach as login (WebView on mobile; embedded web on Web). 设置中心必须提供隐私政策入口，打开方式与登录页一致（移动端 WebView；Web 端页内嵌入）。

#### Scenario: 从设置打开隐私政策

- **WHEN** 用户在设置中选择隐私政策
- **THEN** 系统必须在应用内打开所配置的隐私政策 URL

### Requirement: 账号生命周期操作

The system SHALL surface switch-account and deregister actions and MUST require confirmation before destructive steps (local session teardown minimum). 设置中心必须向用户展示 **切换账号** 与 **注销账户** 操作。破坏性操作在执行不可逆的本地会话清理前**必须**至少经过用户确认；远程销号行为在对接后端后须遵循接口契约。

#### Scenario: 切换账号

- **WHEN** 用户选择切换账号
- **THEN** 系统必须按认证设计清除或轮换会话，并返回登录流程

#### Scenario: 注销前确认

- **WHEN** 用户选择注销账户
- **THEN** 系统在继续前必须展示确认步骤

### Requirement: 主题默认值与自定义背景

The system SHALL default theme tones from baby sex (male deep blue, female green `#2CB771`) and SHALL let users override background color in Settings with custom background taking precedence until cleared. 系统必须根据宝宝性别推导默认主题色：**男 → 深蓝系**，**女 → 绿色系（`#2CB771`）**。用户必须能在设置中选择自定义背景色；一旦保存自定义背景，其在产品约定的一级体验表面上必须优先于性别默认背景，直至用户清除或修改。

#### Scenario: 男性默认主题

- **WHEN** 宝宝记录为男性且未保存自定义背景
- **THEN** 应用必须应用深蓝取向的默认主题

#### Scenario: 女性默认主题

- **WHEN** 宝宝记录为女性且未保存自定义背景
- **THEN** 应用必须应用基于 `#2CB771` 的默认主题

#### Scenario: 自定义背景优先

- **WHEN** 用户保存了自定义背景色
- **THEN** 该颜色必须作为用户可见的背景偏好使用，直至被清除或更改

### Requirement: 设置中心 MUST 提供历史媒体缓存清理

The settings center SHALL expose a "清除历史媒体缓存" action with confirmation that clears only local history event media copies and mappings per `event-media-local-cache`.

设置中心 MUST 提供「清除历史媒体缓存」入口，经用户确认后仅清理本地历史事件媒体副本与路径映射（见 `event-media-local-cache`）。

#### Scenario: 从设置进入清理

- **WHEN** 用户在设置中心点击「清除历史媒体缓存」
- **THEN** 系统 MUST 展示确认对话框，说明将删除本机复制的历史媒体且不影响广场帖子

#### Scenario: 确认后执行清理

- **WHEN** 用户确认清理
- **THEN** 系统 MUST 调用 `EventMediaLocalStore` 全量清理逻辑，且 MUST NOT 调用 `feedRepository.clearCache()`
---
---
---
---
---
---

### Requirement: Settings center SHALL show unlocked capabilities under avatar with remaining days

Below the baby avatar in the settings center profile card, the client MUST show a compact summary of unlocked commercial capabilities and remaining days (or「永久」when `expiresAt` is permanent). Tapping this summary MUST navigate to the feature unlock hub. When `isVip` is true, the summary MUST prefer「月卡 · 剩余 X 天」(derived from VIP `expireAt`) over listing every feature. When not VIP, the summary MUST reflect device_no entitlements (e.g. count + nearest expiry, or empty CTA「暂无已开通能力 · 去开通」). The summary tap target MUST be split from the baby-edit InkWell so tapping the summary MUST NOT open `/settings/baby`, and tapping baby identity fields MUST still open baby edit.

设置中心头像下方 **必须** 展示已开通能力与剩余天数摘要；点击 **必须** 进入开通中心。VIP 时 **必须** 优先「月卡 · 剩余 X 天」。摘要点击 **必须** 与宝宝编辑 InkWell 分离。

#### Scenario: VIP 优先月卡文案

- **WHEN** 用户已登录绑定且 `isVip` 为 true、VIP 未过期
- **THEN** 头像下摘要 MUST 展示「月卡 · 剩余 X 天」类文案
- **AND** 点击该摘要 MUST 进入开通中心
- **AND** MUST NOT 打开宝宝编辑页

#### Scenario: 非 VIP 展示设备权益摘要

- **WHEN** 用户非 VIP 且存在至少一项未过期的 device 权益
- **THEN** 摘要 MUST 反映已开通能力与剩余/永久信息
- **AND** 点击 MUST 进入开通中心

#### Scenario: 空态去开通

- **WHEN** 用户非 VIP 且无有效设备权益
- **THEN** 摘要 MUST 展示可点击的空态去开通指引（如「暂无已开通能力 · 去开通」）

#### Scenario: 宝宝资料区仍进编辑

- **WHEN** 用户点击头像卡内昵称/性别/生日等资料区域（非开通摘要）
- **THEN** 客户端 MUST 导航至 `/settings/baby`（或既有宝宝编辑路由）

### Requirement: Settings SHALL show feature-unlock card below baby card when logged in

When the user is logged in, the settings center MUST NOT show a「功能开通」card below the baby profile card and MUST NOT navigate to `/features/unlock` from settings. The settings UI MUST NOT restore the previous unlock summary copy under the baby avatar as an unlock entry. Pro unlock entry MUST be via the next-3-hours Free/Pro wall only（see `predict-free-pro-chrome`）.

登录后设置中心 **不得** 再展示「功能开通」卡或跳转开通中心；**不得** 恢复头像下开通摘要；Pro 开通入口 **必须** 仅经 3h 两档墙。

#### Scenario: Logged-in no unlock card

- **WHEN** 已登录用户打开设置中心
- **THEN** 宝宝卡片下方 MUST NOT 出现「功能开通」卡片

#### Scenario: Logged-out hidden

- **WHEN** 未登录用户打开设置中心
- **THEN** MUST NOT 展示该「功能开通」卡片

#### Scenario: Avatar summary removed

- **WHEN** 已登录用户查看宝宝头像区域
- **THEN** MUST NOT 再展示原「已开通 N 项 / 去开通」类头像下摘要作为开通入口

### Requirement: Settings Center SHALL link to message notification settings when logged in

When the user is logged in, the Settings Center list MUST include a「消息通知」（or equivalent）entry that navigates to the message notification settings page defined by `app-notification-preference`. 已登录时设置中心 **必须** 提供进入消息通知设置页的入口。

#### Scenario: Logged-in user sees entry

- **WHEN** 用户已登录并打开设置中心
- **THEN** 客户端 MUST 展示可进入消息通知说明与开关页的入口
---
---

### Requirement: Settings SHALL expose Xiaozhi speaker entry when logged in

When the user is logged in, the settings center MUST show a glass list tile labeled「小智音箱」（or equivalent product copy with that meaning）that navigates to the Xiaozhi speaker management route (e.g. `/settings/xiaozhi-speaker`). The entry MUST use the same glass tile pattern as adjacent settings items and MUST be hidden when logged out. Route access MUST require login consistently with other settings subpages. 已登录时设置中心 **必须** 展示「小智音箱」入口并进入管理页；未登录 **不得** 展示；路由须登录门禁。

#### Scenario: 已登录显示入口

- **WHEN** 用户已登录并打开设置中心
- **THEN** 页面 MUST 展示「小智音箱」玻璃列表项
- **AND** 点击 MUST 进入小智音箱管理页

#### Scenario: 未登录不显示入口

- **WHEN** 用户未登录并打开设置中心
- **THEN** 页面 MUST NOT 展示「小智音箱」入口

#### Scenario: 未登录不可直达

- **WHEN** 未登录用户试图打开小智音箱管理路由
- **THEN** 客户端 MUST 按既有登录门禁拦截或引导登录，MUST NOT 在无会话下展示可写绑定管理
---
---
---
---
---
---

### Requirement: Settings center MUST retain clear history media cache entry

The settings center MUST continue to expose「清除历史媒体缓存」for logged-in users with confirmation, clearing only `EventMediaLocalStore` history media copies/mappings. Account switch / wipe MUST NOT be required to clear that media cache as part of this change. 设置中心 **必须** 保留「清除历史媒体缓存」入口；本变更 **不得** 以切号 wipe 替代该入口。

#### Scenario: 清媒体入口仍在

- **WHEN** 已登录用户打开设置中心
- **THEN** UI MUST 仍可进入「清除历史媒体缓存」确认与清理流程
---

<!-- migrated-from: settings-feedback-entry -->

### Requirement: Settings center SHALL expose feedback entry for logged-in users only

The settings screen MUST show a「反馈建议」entry using the same glass tile pattern as other settings items (`_SettingsGlassPanel` + `_buildGlassTile` style). The entry MUST appear only when `sessionProvider.isLoggedIn` is true, consistent with「账号管理」login gating. Tapping the entry MUST navigate to `/settings/feedback`.

设置中心须在已登录状态下展示「反馈建议」玻璃 tile，点击跳转反馈列表页。

#### Scenario: 已登录显示入口
- **WHEN** 用户已登录并打开设置中心
- **THEN** 页面 SHALL 展示「反馈建议」玻璃列表项
- **AND** 视觉样式 SHALL 与相邻设置项（如「账号管理」）一致

#### Scenario: 未登录不显示入口
- **WHEN** 用户未登录并打开设置中心
- **THEN** 页面 SHALL NOT 展示「反馈建议」入口
- **AND** SHALL NOT 允许未登录直达反馈列表（路由层亦须门禁）

#### Scenario: 点击跳转
- **WHEN** 已登录用户点击「反馈建议」
- **THEN** App SHALL 导航至 `/settings/feedback`

### Requirement: Feedback route SHALL enforce login gate

The `/settings/feedback` route MUST verify login before rendering feedback content. If the user is not logged in, the app MUST redirect to login or block access equivalent to account management flows.

反馈路由须登录门禁，未登录不得查看或提交反馈。

#### Scenario: 未登录直达路由
- **WHEN** 未登录用户通过深链或手动导航访问 `/settings/feedback`
- **THEN** App SHALL 引导至登录或返回，不得展示反馈数据或提交控件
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

<!-- migrated-from: settings-live-activity -->

### Requirement: Settings Center SHALL expose an iOS-only lock-screen Live Activity status page

When the user is logged in on iOS, Settings Center MUST NOT show a「锁屏通知」（or equivalent）entry. The entry MUST NOT appear on Android or Web either. The dedicated Live Activity status page MAY remain reachable via an existing non-Settings-Center route (e.g. `/settings/live-activity`) for diagnostics; when that page is shown, it MUST still present the current Live Activity token-registration status in user-visible form and MUST provide a control to manually retry enabling/registration, with registration failure details below the primary controls. The page MUST NOT introduce a separate persisted Off switch for lock-screen notifications. 已登录 iOS 设置中心 MUST NOT 展示「锁屏通知」入口；Android/Web 亦 MUST NOT。诊断页 MAY 经非设置中心路由保留；打开时 MUST 仍展示注册显态与手动重试，失败信息 MUST 在下方；MUST NOT 新增独立持久化关闭开关。

#### Scenario: Logged-in iOS Settings Center has no lock-screen entry

- **WHEN** 已登录用户在 iOS 打开设置中心
- **THEN** 客户端 MUST NOT 展示「锁屏通知」管理入口

#### Scenario: Non-iOS has no entry

- **WHEN** 用户在 Android 或 Web 打开设置中心
- **THEN** 客户端 MUST NOT 展示锁屏通知管理入口

#### Scenario: Guest has no lock-screen entry

- **WHEN** 用户未登录
- **THEN** 设置中心 MUST NOT 展示需登录才能生效的锁屏通知管理入口

#### Scenario: Diagnostic route still shows status when opened

- **WHEN** 已登录用户经非设置中心入口打开既有锁屏诊断页（如 `/settings/live-activity`）
- **THEN** 客户端 MUST 展示当前注册/开通显态
- **AND** MUST 提供可触发手动重试的操作
- **AND** 若最近开通过程失败，MUST 在下方展示失败信息

### Requirement: Lock-screen status UI SHALL expose diagnosable registration stages

The lock-screen settings page MUST make it possible, without system logs, to distinguish at least: unsupported OS version for Push-to-Start, system Live Activities disallowed, listening not started / waiting for system token, whether a Push-to-Start **event was received** for the unified `BabyLiveActivityAttributes` versus whether `live-activity/register` **succeeded** for `tokenKind=push_to_start`, HTTP/register failures, and timeout-while-keeping-prior-success. The page MUST show a human-readable failure summary and MUST also expose a compact copyable diagnostic summary (OS major version, listening flag, optional native push-to-start deliver count, unified seen/ok flags, error category code). The client MUST NOT display the raw push token. When a retry ends in timeout, if an HTTP/register error was already recorded for that attempt, the client MUST NOT overwrite it with a generic 「waiting for system token」 message. 「已开通」MUST require successful unified Push-to-Start registration under the client's recorded success criteria (MUST NOT require both legacy `imminent` and `timing` attributes kinds).

锁屏通知页 MUST 可区分上述阶段（统一 Attributes 的 PTS 事件 vs register 成功、HTTP 失败、保留上次成功的超时）；MUST 提供人话失败摘要与可复制诊断摘要；MUST NOT 展示原始 token；本轮已有 HTTP 错误时 MUST NOT 被笼统「等系统 token」覆盖。「已开通」MUST 以统一轨 Push-to-Start 成功为准，MUST NOT 再要求双 attributesKind 均成功。

#### Scenario: Unified push-to-start registered

- **WHEN** 客户端已成功为统一 Attributes 完成 `tokenKind=push_to_start` 的 `live-activity/register`
- **AND** 系统允许 Live Activities 且系统版本支持 Push-to-Start
- **THEN** 页面 MUST 将锁屏通知展示为已开通（或等价绿态）

#### Scenario: HTTP register failure visible and not overwritten by timeout

- **WHEN** 用户触发手动重试且本轮已收到系统 token 但 `live-activity/register` 返回错误
- **THEN** 页面下方 MUST 展示可读的 HTTP/业务失败信息
- **AND** MUST NOT 展示完整 token 字符串
- **AND** 即使随后等待超时，MUST NOT 用「未收到系统 token」类文案覆盖该 HTTP 失败信息

#### Scenario: System token timeout when no token event

- **WHEN** 用户触发手动重试且在约定超时内未收到任何 Push-to-Start token 事件
- **THEN** 页面下方 MUST 展示表明未收到系统 token 的失败信息
- **AND** 可复制诊断摘要 MUST 能反映未见 PTS 事件（或原生 deliver 计数为 0，若可得）

#### Scenario: Copyable diagnostic summary

- **WHEN** 用户打开锁屏通知页或完成一次手动重试
- **THEN** 页面 MUST 提供可选择/复制的诊断摘要（含错误类别或短码、统一轨 seen/ok，且不含 token 明文）

### Requirement: Manual retry SHALL reuse existing listen-and-register pipeline

Tapping enable/retry on the lock-screen settings page MUST reuse the existing ActivityKit listen → token event → `POST /app/api/push/live-activity/register` pipeline. The client MUST NOT add new automatic register triggers solely for this settings feature (cold-start/version one-shot channels are out of scope). Retry MAY force-restart native listening so a fresh token delivery can be observed. 手动开通/重试 MUST 复用既有 listen→token→register 管线；MUST NOT 仅因本设置页新增自动 register 触发点；重试 MAY 强制重启原生监听。

#### Scenario: Retry after upgrade without re-login

- **WHEN** 已登录用户升级后未重新登录、未改动消息通知偏好，并在锁屏通知页点击重试
- **THEN** 客户端 MUST 尝试重新监听并在收到 token 后走 `live-activity/register`
- **AND** MUST 根据结果更新显态或下方失败信息

### Requirement: Client SHALL record per-attributes Push-to-Start event seen separately from register success

For the unified Live Activity attributes type, the iOS client MUST track whether a `tokenKind=push_to_start` event was observed in-process (or since last explicit reset of the retry attempt) separately from whether `POST /app/api/push/live-activity/register` succeeded. The client MUST NOT require separate seen/ok flags for legacy `imminent` and `timing` attributes kinds.

对统一 Attributes，客户端 MUST 分别记录「是否见过 push_to_start 事件」与「是否 register 成功」；MUST NOT 再强制维护双 attributesKind 分轨 seen/ok。

#### Scenario: Token arrived but register failed

- **WHEN** 统一轨已收到 push_to_start 事件但 register 失败
- **THEN** 「已见事件」MUST 为真且「register 成功」MUST 为假
- **AND** 锁屏通知显态 MUST 能反映该分离状态

### Requirement: Lock-screen diagnosis SHALL distinguish native-delivered tokens that Dart did not observe

When a manual retry times out, if the native Push-to-Start deliver count is greater than zero and Dart recorded no `push_to_start` event for the unified attributes type in that attempt, the client MUST classify the failure as a dedicated category (code `native_deliver_dart_miss` or equivalent) and MUST NOT present it as a legacy dual-kind partial success. Native deliver count MUST increment only after a successful native-to-Dart `invokeMethod` of the token event, not when the channel object is nil.

手动重试超时且原生 PTS deliver 计数 > 0、本轮 Dart 未见统一轨事件时，客户端 MUST 使用独立错误类别 `native_deliver_dart_miss`（或等价），MUST NOT 展示为旧双轨「仅部分类型开通成功」。原生 deliver 计数 MUST 仅在成功 invoke 到 Dart 后增加。

#### Scenario: Native counted delivers but Dart saw none

- **WHEN** 用户手动重试超时
- **AND** 原生 `pushToStartDeliverCount` > 0
- **AND** 本轮统一轨 `ptsEventSeen` 为假
- **THEN** 锁屏通知页 MUST 展示表明「原生已投递、应用未收到」的失败信息与错误短码 `native_deliver_dart_miss`（或等价）
- **AND** MUST NOT 使用旧双轨「仅部分类型开通成功」类文案
---
---
---
---
---
