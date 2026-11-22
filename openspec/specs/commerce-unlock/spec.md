# commerce-unlock

## Purpose

功能解锁中心、VIP 与 IAP、邀请码试用，以及权益结算与付费确认相关行为。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: apple-iap-verify-surface-message -->

### Requirement: Apple verify business errors MUST surface server message

The client SHALL, after StoreKit reports purchased/restored and the app calls the shared Apple verify API (`POST /cash/app/api/vip/apple/verify`), surface a non-empty `ApiBusinessException.message` to the user as the payment failure copy for VIP, feature unlock, and Xiaozhi MCP permanent unlock flows.

客户端在 StoreKit 购买/恢复成功后调用服务端 Apple 验单时，若抛出 `ApiBusinessException` 且 `message` 非空，**必须**将该文案作为支付失败提示（含 VIP、功能开通、小智 MCP 永久开通）；**不得**一律替换为固定「验单失败，请稍后重试」。非业务异常（超时、未知错误等）**可以**使用通用失败文案作为 fallback。失败路径 **必须** 经 `AppDebugLog`（或等价白名单日志）记录错误，**不得** `catch (_)` 静默吞错。

#### Scenario: 小智 MCP 异号验单展示服务端文案

- **WHEN** 小智 MCP Apple 验单返回业务失败，且 `ApiBusinessException.message` 为「一个 Apple 账号仅支持开通一个胖宝账号」
- **THEN** 用户可见提示 MUST 为该文案（或以其为主体），MUST NOT 仅为「验单失败，请稍后重试」

#### Scenario: 功能开通异号验单展示服务端文案

- **WHEN** 功能开通 Apple 验单返回业务失败且 `message` 非空
- **THEN** 用户可见提示 MUST 为该 `message`

#### Scenario: 非业务异常仍可用通用文案

- **WHEN** 验单抛出非 `ApiBusinessException`（如超时）
- **THEN** 客户端 MAY 展示「验单失败，请稍后重试」或等价通用文案
---
---
---
---
---
---
---

<!-- migrated-from: cash-vip-client -->

### Requirement: Client SHALL call cash VIP product and status APIs via gateway envelope

The Flutter client MUST request VIP product and status through the App gateway paths `GET /cash/app/api/vip/product` and `GET /cash/app/api/vip/status`, parsing the standard `{ code, message, data }` envelope. Product fields MUST include at least `productCode`, `title`, `priceFen`, `originalPriceFen`, `appleProductId`. Status fields MUST include `isVip` and `expireAt`. The client MUST NOT invent prices locally when the product API succeeds.

客户端 **必须** 经网关拉取 VIP 商品与状态；成功时 **不得** 本地编造价格。

#### Scenario: 商品含划线原价

- **WHEN** product API 返回 `originalPriceFen` 大于 0
- **THEN** 客户端 MUST 将该值作为可选划线原价暴露给 UI 层

#### Scenario: 状态为 VIP

- **WHEN** status API 返回 `isVip` 为 true
- **THEN** 客户端 MUST 将当前账号视为已开通 VIP（直至下次刷新）

### Requirement: Client SHALL create VIP orders with platform channel

When starting payment, the client MUST `POST /cash/app/api/vip/orders` with `productCode` and `channel` of `alipay` or `apple_iap` according to the running platform. On success, Android MUST use `alipayOrderStr` when present; iOS MUST use `appleProductId` and `orderNo` when present.

建单时 channel **必须** 与平台一致，并消费对应支付字段。

#### Scenario: Android 建单

- **WHEN** 用户在 Android 发起开通且建单成功
- **THEN** 响应 data MUST 被解析出 `alipayOrderStr` 供 SDK 调起（若服务端返回）

#### Scenario: iOS 建单

- **WHEN** 用户在 iOS 发起开通且建单成功
- **THEN** 响应 data MUST 被解析出 `appleProductId` 与 `orderNo`

### Requirement: iOS client SHALL verify Apple purchases with the server

After a successful StoreKit purchase, the iOS client MUST `POST /cash/app/api/vip/apple/verify` with `transactionId`, `productId`, and `signedTransaction` when available, and MAY include `orderNo` from the create-order step. After verify succeeds, the client MUST refresh VIP status.

When verify fails with `ApiBusinessException` and a non-empty `message`, the client MUST present that `message` as the user-visible failure copy and MUST NOT replace it with a generic「验单失败，请稍后重试」-only string.

StoreKit 成功后 **必须** 服务端验单并刷新状态；验单业务失败时 **必须** 展示服务端 `message`。

#### Scenario: 验单成功

- **WHEN** Apple verify API 返回成功
- **THEN** 客户端 MUST 再次拉取 status 且以最新 `isVip` 为准

#### Scenario: 验单业务失败展示服务端文案

- **WHEN** Apple verify API 返回业务错误且 envelope `message` 非空（经 `ApiBusinessException` 抛出）
- **THEN** 客户端 MUST 将该 `message` 展示给用户
- **AND** MUST NOT 仅展示固定「验单失败，请稍后重试」而丢弃服务端文案

### Requirement: Cash client SHALL support per-feature SKU purchase via feature orders API

In addition to the monthly VIP product path (`/cash/app/api/vip/*`), the client MUST support creating feature orders via `POST /cash/app/api/feature/orders` with `{ productCode, channel }` where `channel` is `alipay` or `apple_iap`. The `productCode` and display prices MUST come from the same feature’s `products[]` on `GET /cash/app/api/feature/catalog`. After pay/verify succeeds, the client MUST refresh feature/catalog for the current device session. The client MUST NOT invent local prices when catalog returns `priceFen`, MUST NOT hard-code operational product codes when products are present, and MUST NOT call Admin product APIs. VIP purchase MUST continue to use VIP endpoints; feature purchase MUST NOT be sent as a VIP monthly productCode.

除月卡外，客户端 **必须** 经 `POST /cash/app/api/feature/orders` 建单；`productCode` 与标价 **必须** 来自 catalog 同项 `products[]`；成功后 **必须** 刷新 catalog。接口成功时 **不得** 本地编造价格或硬编码运营码；**不得** 调 Admin products。功能单 **不得** 当作月卡 VIP productCode 下单。

#### Scenario: 功能 SKU 下单

- **WHEN** 用户为某功能发起支付且该功能 catalog `products` 含非空 `productCode` 与 `priceFen`
- **THEN** 客户端 MUST 使用该 `productCode` POST `/cash/app/api/feature/orders` 并拉起平台支付
- **AND** MUST NOT 调用 Admin products API
- **AND** MUST NOT 仅用本地写死价格代替接口价

#### Scenario: 支付成功刷新 catalog

- **WHEN** 功能订单支付/验单成功
- **THEN** 客户端 MUST 刷新当前会话的 feature/catalog（开通中心与预测 `allowedCount` 随之更新）

#### Scenario: 与 VIP 路径隔离

- **WHEN** 用户购买月卡
- **THEN** 客户端 MUST 仍走既有 VIP 建单/验单 API
- **AND** MUST NOT 期望服务端为 VIP 写入 feature_entitlement / allowedCount
---
---
---
---
---
---
---
---
---

<!-- migrated-from: feature-catalog-description -->

### Requirement: feature_def description SHALL be TEXT for long Markdown

The cash service `feature_def.description` column MUST be typed as `TEXT`（not `VARCHAR(512)`）for new schema creation. Existing deployments MUST receive an idempotent EnsureSchema migration that `MODIFY`s `description` to `TEXT NOT NULL`（preserving existing values）. Admin Hub update APIs MUST continue to accept a string `description` and persist it without a 512-character hard cap at the column layer. App catalog responses MUST continue to return `description` as a string so clients MAY render Markdown（including multi-line lists）for features such as `predict_capability_pro`.

`feature_def.description` MUST 为 TEXT；EnsureSchema MUST 幂等扩列；Hub/App MUST 透传长字符串，不得再以 512 列宽截断存储。

#### Scenario: 新库建表为 TEXT

- **WHEN** 全新环境执行 cash EnsureSchema 建表
- **THEN** `feature_def.description` MUST 为 TEXT（或等价无限长文本类型），MUST NOT 为 VARCHAR(512)

#### Scenario: 已有库幂等升级

- **WHEN** 已有 `VARCHAR(512)` 的库再次 EnsureSchema
- **THEN** 服务 MUST 将 `description` 升级为 TEXT 且 MUST NOT 因重复执行失败而阻断启动

#### Scenario: Hub 可存长 MD

- **WHEN** 管理员将超过 512 字符的 Markdown `description` 写入 `predict_capability_pro`
- **THEN** 存储 MUST 成功保留全文
- **AND** App catalog 该字段 MUST 返回同等全文供客户端渲染
---

<!-- migrated-from: feature-entitlement-client -->

### Requirement: Feature catalog SHALL be the sole App read model for unlock state

The client MUST load commercial feature state from `GET /cash/app/api/feature/catalog` (login + bound device session). The client MUST NOT call a dedicated App `entitlements` or `allowed-count` endpoint as the primary read path. Each catalog item MUST be modeled with at least: `featureId`, `title`, `description`, `unlockMethods` (comma-separated string), `unlocked`, optional `unlockMethod`, optional `expiresAt`, optional `allowedCount`, and `products` (array, possibly empty) of App-sellable SKUs with `productCode`, `priceFen`, `originalPriceFen`, `durationDays`, `grantKind`, `grantQuantity`, optional `appleProductId`. Cache MUST be keyed by current `deviceNo`. Effective unlock for a **catalog** feature MUST be time-valid `item.unlocked` (respecting `expiresAt`); the client MUST NOT OR `isVip` into effective unlock. The client MUST NOT treat VIP status as unlocking all catalog features or prediction locks. TTL MUST be permanent when `expiresAt` is missing or zero. Settings/hub summary MUST use catalog (and remaining non-VIP commercial status APIs as applicable) without requiring `vip/status`. The client MUST NOT treat UCG entry as a catalog feature.

商业权益主读模型 **必须** 为 feature/catalog；有效开通 **必须** 为时间有效 `unlocked`，**不得** `|| isVip`；**不得** 用 VIP 全开目录或预测锁；UCG **不得** 当作 catalog 项。

#### Scenario: deviceNo 键控

- **WHEN** 用户切换宝宝导致 `deviceNo` 变化
- **THEN** 客户端 MUST 读取新 deviceNo 对应的 catalog 缓存/接口

#### Scenario: unlocked false 即未开通

- **WHEN** 某 catalog 项 `unlocked=false`
- **THEN** 开通中心该项 MUST 视为未开通
- **AND** MUST NOT 因任何 VIP 缓存将其视为已开通

#### Scenario: isVip 不覆盖 UCG 入场

- **WHEN** UCG eligibility `qualified=false`
- **THEN** 客户端 MUST 仍展示 UCG 全屏入场锁（资格由 eligibility API 单独决定）

#### Scenario: 永久 TTL

- **WHEN** 某项 `unlocked=true` 且 `expiresAt` 为 0 或缺失
- **THEN** 客户端 MUST 按永久开通展示

#### Scenario: catalog 含 products

- **WHEN** 某功能存在启用中的功能 SKU
- **THEN** 对应 catalog 项的 `products` MUST 可被客户端解析并用于标价与建单 `productCode`
- **AND** MUST NOT 再请求独立 App products 列表接口

#### Scenario: 无独立 entitlements 主路径

- **WHEN** 设置中心或开通中心需要摘要/列表
- **THEN** 客户端 MUST 使用 feature/catalog 作为主读模型
- **AND** MUST NOT 依赖专用 summary 或独立 entitlements 列表 API 才能渲染
- **AND** MUST NOT 依赖 `vip/status` 才能渲染 catalog 开通态

### Requirement: Catalog and eligibility refreshes SHALL be cache-first and side-effect governed

Automatic catalog/eligibility refreshes MUST be single-flight, MUST circuit-break on repeated failures, and MUST NOT fire on provider create without session activation or entering the gated surface / unlock hub visibility. The client MUST NOT send `deviceNo` in query/body for these cash App APIs (server trusts gateway internal headers).

catalog / eligibility 自动刷新 **必须** single-flight 与失败熔断；provider 创建 **不得** 无会话激活时自动打 HTTP；**不得** 在 query/body 传 `deviceNo`。

#### Scenario: 进入开通中心再刷新

- **WHEN** 用户打开开通中心
- **THEN** 客户端 MAY 用缓存先渲染并异步刷新 catalog
- **AND** 并发刷新 MUST single-flight

### Requirement: Effective unlock side-effect paths SHALL await VIP settlement

Side-effect ensure or automatic refresh paths that branch on catalog effective unlock MUST use time-valid catalog `unlocked` only and MUST NOT await VIP settlement or treat loading VIP as `isVip=false` for unlock decisions. The client MUST NOT introduce per-screen VIP settlement protocols for feature gates. Prediction display MUST NOT be entitlement-gated on VIP or basic.

副作用门闸 MUST 仅看 catalog 时间有效 unlocked；MUST NOT await VIP settle；预测展示 MUST NOT 再按 VIP/basic entitlement 门闸。

#### Scenario: unlocked false 不因 VIP 放行

- **WHEN** 某 catalog 项 `unlocked=false` 且副作用 ensure 运行
- **THEN** 路径 MUST 将该项视为未开通
- **AND** MUST NOT 等待或查询 VIP status 来改写该结论

#### Scenario: 预测展示无 VIP settle

- **WHEN** 智能预测页渲染亲和预测或亲和进度
- **THEN** 客户端 MUST NOT 为展示门闸 await VIP settlement

### Requirement: Client entitlement helpers SHALL prefer user-scoped catalog fields

Client feature entitlement helpers SHALL treat remaining catalog features as unlocked from time-valid catalog `unlocked` and MUST consume `trialAvailable` and `inviteAvailable` for CTA visibility where those features still exist. They MUST NOT depend on VIP overlay, device-scoped care entitlement rows, or `prediction_unlock.allowedCount` for commercial gating. Helpers MUST NOT require care-alert or growth feature ids after those surfaces are retired.

客户端权益辅助 MUST 以 catalog 时间有效 unlocked 为准；MUST NOT 依赖 VIP 覆盖、care 设备权益或预测槽位；退休 care/growth id MUST NOT 再作为必选门闸。

#### Scenario: Trial CTA uses trialAvailable

- **WHEN** 仍存活的 catalog 项 `trialAvailable=true` 且产品允许试用
- **THEN** 开通 CTA MUST 可展示免费体验（按该功能既有规则）

#### Scenario: 无 VIP 合成

- **WHEN** 调用 `isFeatureEffectivelyUnlocked` 或等价 helper
- **THEN** 结果 MUST NOT 因 isVip 变为 true

### Requirement: Client SHALL model predict capability basic and pro catalog ids

The client SHALL recognize feature ids `predict_capability_basic` and `predict_capability_pro` from `GET /cash/app/api/feature/catalog` alongside existing commercial features. Helpers MUST expose time-valid unlock for each id from catalog `unlocked` + `expiresAt` without inventing local prices. The client MUST NOT revive `prediction_unlock` slot gating for these capabilities.

客户端 MUST 识别预测两档 catalog id；MUST NOT 复活 prediction_unlock 槽位门闸。

#### Scenario: catalog 含两档

- **WHEN** catalog 返回 basic 与 pro 两项
- **THEN** 客户端 MUST 可按 featureId 读取 unlocked / expiresAt / trialAvailable / products

### Requirement: Client SHALL support explicit feature trial start API

The client SHALL provide a repository method to `POST /cash/app/api/feature/trial/start` with body `{ featureId }` under the logged-in bound session (deviceNo via gateway headers only). Success MUST be followed by catalog refresh on call sites that claim trial. This path is for predict capability click-trial; care/growth MUST remain on soft access + first-success claim.

客户端 MUST 实现 trial/start；成功后调用方 MUST 刷新 catalog；care/growth MUST NOT 改走本接口改语义。

#### Scenario: basic 点试用

- **WHEN** 客户端对 `predict_capability_basic` 调用 trial/start 且服务端成功
- **THEN** 随后 catalog 刷新 MUST 反映 unlocked 与试用消耗（trialAvailable=false）

### Requirement: Predict display entitlement helper SHALL OR VIP with basic and pro

In addition to catalog `item.unlocked || isVip` used for generic hub chrome, the client SHALL expose a predict-display entitlement helper that is true when basic time-valid OR pro time-valid OR settled isVip. Side-effect paths that branch on this helper MUST await shared VIP settlement before treating isVip as false.

预测展示覆盖 helper MUST = basic∨pro∨VIP；副作用路径 MUST await VIP settle。

#### Scenario: VIP settle 后覆盖

- **WHEN** basic/pro unlocked=false 且 VIP settle 为 true
- **THEN** predict display entitlement MUST 为 true

### Requirement: Client SHALL recognize predict Pro catalog id without basic commercial path

The client SHALL recognize feature id `predict_capability_pro` from catalog. The client MUST NOT require `predict_capability_basic` for prediction chrome, trial, or entitlement helpers. Free-tier prediction MUST NOT be modeled as a catalog unlock. Predict display MUST NOT use a `basic∨pro∨VIP` entitlement helper.

客户端 MUST 识别 Pro catalog id；MUST NOT 依赖 basic 商业路径；免费预测 MUST NOT 建模为 catalog 开通；MUST NOT 再使用 basic∨pro∨VIP 展示覆盖 helper。

#### Scenario: 无 basic 常量路径

- **WHEN** 代码路径计算预测是否可展示
- **THEN** MUST NOT 读取 `predict_capability_basic` 的 unlocked 作为展示前提
- **AND** 亲和 nextAt / 进度 MUST 在未购 Pro 时仍可用
---

<!-- migrated-from: feature-free-trial -->

### Requirement: Catalog SHALL expose trialAvailable per feature
The feature catalog API and client model SHALL expose `trialAvailable` for each commercial feature item. `trialAvailable` MUST be true only when the account has never successfully claimed a free trial for that feature AND the feature is not effectively unlocked (including VIP coverage). 目录项 **必须** 带 `trialAvailable`；已开通或 VIP 覆盖或已 claim 时 **必须** 为 false。

#### Scenario: Unused trial while locked
- **WHEN** 用户从未成功 claim 该功能试用且非 VIP、无有效用户权益
- **THEN** catalog 该项 `trialAvailable` MUST 为 true

#### Scenario: VIP hides trial
- **WHEN** 用户为有效 VIP
- **THEN** 该项 `trialAvailable` MUST 为 false（或客户端按 unlocked 合成后不得展示免费体验）

#### Scenario: After successful claim
- **WHEN** 用户已对该功能成功 claim 试用
- **THEN** `trialAvailable` MUST 为 false

### Requirement: Soft access SHALL allow detail entry without consuming trial
While `trialAvailable` is true (and for care-alert, feeding eligibility is qualified), the client SHALL allow navigation into the feature detail page without writing trial or entitlement rows. Soft access MUST NOT alone mark the trial as used. Care soft access MUST NOT be offered or entered when feeding eligibility is unqualified. 试用资格下进详情 **不得** 消耗资格；care **必须** 喂养达标才可 soft access。

#### Scenario: Free-trial CTA enters detail
- **WHEN** 用户在开通中心点击「免费体验」并在确认弹窗选择「体验」且 care 已喂养达标（若适用）
- **THEN** 客户端 MUST 进入对应详情页，且服务端 trial 状态仍为未使用

#### Scenario: Care trial requires feeding qualification
- **WHEN** care 的 `trialAvailable` 为 true 但喂养未达标
- **THEN** 客户端 MUST NOT 展示「免费体验」按钮
- **AND** MUST NOT 经由 soft access 进入 care 详情
- **AND** MUST NOT claim

### Requirement: First successful generation SHALL claim 24h trial entitlement
On the first successful analysis/prediction persistence for a feature while the request was authorized via unused trial soft access, the server SHALL atomically mark the trial used and grant a user-scoped entitlement of **24 hours** via trial channel. Further successful generations in the soft-access window before claim MUST still be allowed subject to the daily limit; only the first success triggers claim. 试用窗可多次生成；**仅首次成功** claim 并授予 24h。

#### Scenario: First success claims
- **WHEN** soft access 用户首次成功落库 care 或 growth 结果
- **THEN** 服务端 MUST 将 trial 标为已用，MUST 写入 24h 用户权益，随后 catalog `trialAvailable=false` 且 `unlocked` 在有效期内为 true

#### Scenario: Failed generation does not claim
- **WHEN** soft access 用户发起分析但失败未落库
- **THEN** trial MUST 保持未使用

#### Scenario: Second success after claim uses entitlement
- **WHEN** 已 claim 的 24h 内用户再次成功生成
- **THEN** MUST NOT 再次 claim；日额度正常累计

### Requirement: Unlock hub SHALL show free-trial button on the right when eligible
When a catalog item is locked and `trialAvailable` is true (care additionally feeding-qualified), the unlock hub feature card button row SHALL show「免费体验」as the rightmost action. Tapping it MUST open a confirm dialog stating each user has only one free trial; confirming「体验」MUST navigate to the detail page. VIP or unlocked items MUST NOT show the button. When care feeding is unqualified, the entire unlock CTA row (including free-trial) MUST be hidden per `feature-unlock-hub` unqualified rules. 开通页在有资格时 **必须** 在按钮行最右侧展示「免费体验」；care 未达标时整行开通 CTA **不得** 展示。

#### Scenario: Show and confirm
- **WHEN** `trialAvailable` 为 true 且功能未开通且（非 care 或 care 已喂养达标）
- **THEN** 开通卡 MUST 显示最右侧「免费体验」；确认「体验」后 MUST 进入详情

#### Scenario: Hidden when unlocked
- **WHEN** 功能已有效开通或 VIP
- **THEN** MUST NOT 显示「免费体验」

#### Scenario: Hidden when care feeding unqualified
- **WHEN** care 卡 `trialAvailable` 为 true 但喂养未达标
- **THEN** MUST NOT 显示「免费体验」
---
---
---
---
---
---
---

### Requirement: Predict capability trial SHALL use seven-day click start not soft claim

For `predict_capability_basic` and `predict_capability_pro`, the client SHALL treat trial as an explicit click-start that calls `POST /cash/app/api/feature/trial/start` and expects about **7 days** of user entitlement from the click moment, per Go contract. The client MUST NOT apply care/growth soft-detail entry or first-successful-generation 24h claim semantics to these two feature ids. Unlock-hub「免费体验」for basic, when shown, MUST confirm then call trial/start (or equivalent) rather than only opening a detail page that soft-claims later. Pro trial CTA MUST follow hub not-launched rules in this change and MUST NOT successfully start trial while Pro is product-gated as not launched.

预测两档试用 MUST 为 7 日点试用；MUST NOT 套用 care/growth soft+24h；基础版免费体验 MUST 点试用；Pro 本轮未上线 MUST NOT 成功领取。

#### Scenario: 基础版免费体验点试用

- **WHEN** 开通中心 basic 卡 `trialAvailable=true` 且用户确认免费体验
- **THEN** 客户端 MUST 调用 trial/start(featureId=predict_capability_basic)
- **AND** MUST NOT 仅进入某详情页而不领取

#### Scenario: care 语义不变

- **WHEN** 用户对 care_alert_smart_remind 使用免费体验
- **THEN** MUST 仍走既有 soft 进详情与首次成功 claim 24h 路径

### Requirement: Trial success chrome SHALL omit retired unlock-hub expiry guidance

After a successful `trial/start` for predict capability when the client shows a success confirmation, that confirmation MUST NOT instruct the user to view entitlement expiry in the feature unlock hub. Expiry presentation, if any, MUST rely on in-wall / catalog-driven chrome instead of hub navigation.

试用成功确认 MUST NOT 引导用户到开通中心查看到期；到期展示若有 MUST 依赖墙内/catalog 面，不得依赖 Hub。

#### Scenario: 试用成功不进 Hub

- **WHEN** 预测能力试用 start 成功并弹出确认
- **THEN** 客户端 MUST NOT 将用户导航至 `/features/unlock`
- **AND** 确认文案 MUST NOT 要求用户去开通中心查看
---

<!-- migrated-from: feature-grant-duration-catalog -->

### Requirement: Feature catalog SHALL expose invite and ad grant duration days

The App feature catalog API SHALL include per-item grant duration fields `inviteDurationDays` and `adDurationDays` (non-negative integers; `0` means permanent). These values MUST come from server-side feature definition configuration for invite-code and ad channels respectively, and MUST NOT be derived from payment SKU `products[].durationDays`. The Flutter client MUST parse these fields on each catalog item and MUST use `inviteDurationDays` when composing invite-code unlock copy for a feature. 服务端 catalog **必须** 下发 `inviteDurationDays` / `adDurationDays`（0=永久），来源为功能定义上的邀请/广告授予配置，**不得**用付费 SKU 天数冒充；客户端 **必须** 解析并在邀请开通文案中使用邀请授予天数。

#### Scenario: Catalog item includes grant days

- **WHEN** 客户端成功拉取 `GET /cash/app/api/feature/catalog`
- **THEN** 每个目录项 MUST 包含 `inviteDurationDays` 与 `adDurationDays`（整数，≥0）
- **AND** 两字段 MUST NOT 被假定等于任意 `products[].durationDays`

#### Scenario: Invite unlock copy uses inviteDurationDays

- **WHEN** UI 需要展示「邀请码可兑换多久」类文案且该项 `inviteDurationDays` 已知
- **THEN** 客户端 MUST 使用该项的 `inviteDurationDays`（经既有天数字符串规则，含 0→永久）
- **AND** MUST NOT 使用 `products[0].durationDays` 作为邀请授予天数

#### Scenario: Missing grant fields degrade safely

- **WHEN** 某目录项缺少 `inviteDurationDays`（旧服务端或解析失败）
- **THEN** 客户端 MUST NOT 用付费 SKU 天数填补
- **AND** 邀请开通正文 MUST 弱化或省略具体天数，仍允许打开邀请码输入与开通流程

#### Scenario: Unlock hub invite dialog shows grant days

- **WHEN** 用户在开通中心对非预测功能打开邀请码弹框且 `inviteDurationDays` 已知
- **THEN** 弹框正文 MUST 展示该邀请授予有效期（含 0→永久）
- **AND** 预测功能正文 MUST 仍为永久 +1 槽位语义

#### Scenario: Unlock hub ad dialog shows grant days

- **WHEN** 用户在开通中心对非预测功能打开看广告确认框且 `adDurationDays` 已知
- **THEN** 确认文案 MUST 展示该广告授予有效期
- **AND** MUST NOT 使用付费 `products[].durationDays` 冒充

### Requirement: Grant duration copy SHALL follow pay 30d invite 7d trial 24h
Duration-facing catalog fields and client copy helpers SHALL present payment unlock as 30 days and invite unlock as 7 days for care and growth. Trial grant duration after claim MUST be 24 hours. Ad duration fields MUST NOT drive unlock CTAs. 授予天数文案 **必须** 对齐支付 30 天、邀请 7 天、试用 claim 后 24 小时；**不得** 再用广告天数驱动开通 CTA。

#### Scenario: Pay copy
- **WHEN** 客户端展示 care/growth 支付开通说明
- **THEN** 有效期表述 MUST 为 30 天（或等价「一个月」产品已确认用天数 30）

#### Scenario: Invite copy
- **WHEN** 客户端在仍展示邀请入口时说明邀请授予
- **THEN** MUST 使用 7 天

#### Scenario: Trial confirm copy
- **WHEN** 用户点击「免费体验」确认弹窗
- **THEN** 文案 MUST 表明仅一次机会；成功体验后权益为 24 小时（可在弹窗或成功后提示中体现）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: feature-lock-overlay -->

### Requirement: FeatureLockOverlay SHALL use blur and center lock over real content

Wherever a commercial feature lock is shown (UCG full-screen gate or prediction event card), the client MUST render a shared `FeatureLockOverlay` (or equivalent shared widget) over the **real** underlying UI: Gaussian blur of the background content plus a **light translucent scrim** so underlying content remains faintly visible but unreadable, and a center lock affordance **without** crossed-chain decoration. The overlay MUST NOT use an opaque panel-glass fill that fully hides the blurred content. The overlay MUST NOT replace locked prediction events with virtual/skeleton-only placeholders. Prediction card lock copy MUST use「点击开通」. Colors MUST use semantic `AppColor` tokens (e.g. lock scrim / shell-derived tint); hard-coded near-white solid glass for dark shell MUST NOT be used.

商业锁定浮层（UCG 全屏或预测事件卡）**必须** 使用统一 `FeatureLockOverlay`：在真实内容上高斯模糊 + **浅透罩**（底图依稀可辨但看不清）+ **仅中心锁**（**不得** 绘制交叉锁链）；**不得** 用实心 panelGlass 盖死底图；**不得** 用虚拟骨架替换锁定预测事件；预测卡文案 **必须** 为「点击开通」；取色 **必须** 走语义原子。

#### Scenario: 预测锁定卡叠在真实事件上

- **WHEN** 某条真实预测行处于锁定态
- **THEN** 客户端 MUST 仍渲染该事件完整卡面内容
- **AND** MUST 在其上叠加 FeatureLockOverlay
- **AND** MUST 展示文案「点击开通」
- **AND** MUST NOT 仅用骨架卡替代该事件

#### Scenario: 浅透模糊可辨底图

- **WHEN** FeatureLockOverlay 叠在真实内容上
- **THEN** 罩层 MUST 为低透明度 tint（非不透明 panelGlass 渐变）
- **AND** 用户 MUST 能感知底图轮廓/色块但无法清晰阅读底图正文

#### Scenario: UCG 全屏锁复用同一视觉语言

- **WHEN** UCG 入口闸门展示全屏锁
- **THEN** 浮层 MUST 使用与预测锁同一套模糊+浅透+中心锁视觉组件族（可有天数/返回按钮扩展槽；MUST NOT 交叉锁链）

#### Scenario: 浮层无交叉锁链

- **WHEN** FeatureLockOverlay 展示于预测卡或 UCG 全屏闸门
- **THEN** 浮层 MUST 展示中心锁图标
- **AND** MUST NOT 绘制交叉锁链装饰
---
---
---
---
---
---
---
---
---

<!-- migrated-from: feature-pay-confirm-dialog -->

### Requirement: Feature pay confirm shows price beside confirm action
When the user confirms a feature payment from the unlock hub, the client SHALL present a glass confirm dialog via payment-specific `showGlassDialog` (MUST NOT rely on string-only `showGlassConfirmDialog` confirmLabel for this layout). The primary confirm control MUST show the action label「去支付」(or Web「仅 App 可支付」) with the price as smaller text in parentheses immediately to its right, using `¥…/个` for `prediction_unlock` and `¥…` otherwise. The dialog body MUST describe the grant effect and MUST NOT repeat a separate「价格：」line. 开通中心支付确认须用支付专用玻璃弹窗；确认键为「去支付」+ 右侧小字括号价；正文不得再写独立「价格：」行。

#### Scenario: Prediction per-unit confirm
- **WHEN** the user opens pay confirm for `prediction_unlock` with a product price
- **THEN** the confirm button shows「去支付」and a smaller ` (¥{price}/个)` to its right, and the message does not contain「价格：」

#### Scenario: Non-prediction confirm
- **WHEN** the user opens pay confirm for a non-prediction feature
- **THEN** the confirm button shows「去支付」and a smaller ` (¥{price})` to its right

#### Scenario: Web blocks real pay
- **WHEN** the platform is Web and the user confirms
- **THEN** the dialog may show「仅 App 可支付」with the parenthetical price, and the client MUST NOT start a real purchase after confirm
---
---
---
---
---
---
---
---
---

<!-- migrated-from: feature-unlock-dialog-brand -->

### Requirement: Unlock-family glass confirm buttons SHALL use feature accent when provided

When a feature-unlock family glass dialog receives a non-null feature accent (`eventAccent` / resolved catalog color), the primary confirm `FilledButton` background MUST use that accent (falling back to `ColorScheme.primary` when accent is null). The button foreground MUST remain `ColorScheme.onPrimary`. This MUST apply to the shared invite-code dialog, `showGlassConfirmDialog`, and the feature-unlock hub payment confirm dialog. Secondary actions (取消 / 获取邀请码) MUST NOT switch to the feature accent. Dialogs that do not pass an accent MUST keep theme primary. 功能开通家族玻璃弹窗在传入功能色时，主确认钮背景 **必须** 使用该色（空则主题 primary）；前景 **必须** 仍为 onPrimary；次要操作不得跟功能色。

#### Scenario: Invite dialog confirm uses accent

- **WHEN** `showInviteCodeDialog` is opened with a non-null `eventAccent`
- **THEN** the confirm FilledButton background MUST equal that accent
- **AND** the「获取邀请码」TextButton MUST NOT use that accent as its foreground

#### Scenario: Invite dialog without accent stays theme primary

- **WHEN** `showInviteCodeDialog` is opened without `eventAccent`
- **THEN** the confirm button background MUST use `ColorScheme.primary`

#### Scenario: Glass confirm with accent

- **WHEN** `showGlassConfirmDialog` is opened with a non-null `eventAccent`
- **THEN** the confirm FilledButton background MUST equal that accent

#### Scenario: Hub pay confirm uses feature color

- **WHEN** the unlock hub payment confirm dialog is shown for a catalog item
- **THEN** the confirm FilledButton background MUST use `resolveFeatureColor` for that item (same accent already applied to logo / glass edge)

### Requirement: Shared invite dialog SHALL render catalog logo when logoUrl is provided

The shared invite-code dialog MUST show `FeatureLogo` with the injected `logoUrl` and accent. When `logoUrl` is empty or fails to load, the existing placeholder MUST remain. 共享邀请码弹窗 **必须** 在注入 logoUrl 时展示功能 Logo；空或加载失败时保持占位。

#### Scenario: Logo from catalog URL

- **WHEN** the dialog is opened with a non-empty http(s) `logoUrl` and an accent
- **THEN** FeatureLogo MUST attempt to load that URL
- **AND** MUST tint / placehold with the provided accent when falling back
---
---
---
---
---
---
---
---
---

<!-- migrated-from: feature-unlock-hub -->

### Requirement: Unlock hub SHALL list catalog features with configured unlock methods

The client MUST provide a glass-morphism「开通更多功能 / 开通中心」page whose feature list comes from `GET /cash/app/api/feature/catalog`. For each locked feature, the client MUST offer unlock methods present in that item’s `unlockMethods` comma-separated string among `payment`, `ad`, and `invite_code`. Each method dialog MUST show unlock duration when available (`products[].durationDays` for payment; 0 or missing → 永久). The invite-code dialog MUST include the hint「可向群主获取免费激活码」and MUST redeem via `POST /cash/app/api/feature/invite-codes/redeem` with `{ code, featureId }` for the current row. Confirming the ad dialog MUST be treated as watched and MUST `POST /cash/app/api/feature/ad/complete` with `{ featureId }` (optional `idempotencyKey`). Payment MUST use a `productCode` from that feature’s catalog `products[]` and `POST /cash/app/api/feature/orders` with `{ productCode, channel }`, then complete pay/verify via the existing cash stack. The client MUST NOT hard-code operational product codes when catalog returns products, and MUST NOT call Admin product APIs.

客户端 **必须** 提供玻璃拟态开通中心，列表来自 feature/catalog（含 `products[]`）；按 `unlockMethods` 提供 payment / ad / invite_code；支付 **必须** 用同项 `products` 的 `productCode` 建单；弹窗展示时长；邀请码弹窗 **必须** 含指定 hint 且 redeem 带 `featureId`；广告确认 **必须** POST ad-complete。

#### Scenario: 按 unlockMethods 展示开通方式

- **WHEN** 某功能 `unlockMethods` 含 `payment,invite_code,ad` 且 `products` 非空
- **THEN** 锁定卡片 MUST 提供支付、看广告、邀请码（激活码）入口

#### Scenario: products 为空时不展示可支付

- **WHEN** `unlockMethods` 含 `payment` 但 `products` 为空
- **THEN** 客户端 MUST NOT 展示可完成的支付开通入口（或展示不可用态），MUST NOT 硬编码 productCode

#### Scenario: 邀请码提示与兑码

- **WHEN** 用户打开邀请码开通对话框并提交码
- **THEN** 对话框 MUST 展示「可向群主获取免费激活码」
- **AND** 客户端 MUST 调用 invite-codes/redeem 且 body 含该功能 `featureId`

#### Scenario: 广告确认即完成

- **WHEN** 用户在广告开通对话框点击确认
- **THEN** 客户端 MUST 调用 ad/complete（携带 featureId）
- **AND** 成功后 MUST 刷新 catalog 并更新列表态

#### Scenario: 支付走功能建单

- **WHEN** 用户选择支付开通且该功能 `products` 含非空 `productCode`
- **THEN** 客户端 MUST 使用所选 `productCode` POST feature/orders 并拉起平台支付
- **AND** MUST NOT 仅本地假开通
- **AND** MUST NOT 调用 Admin products API

### Requirement: Unlocked feature cards SHALL show method and hide unlock CTAs

When a feature is effectively unlocked (`catalog.unlocked || isVip`), the unlock hub card MUST show「已开通」and a human-readable unlock method label, and MUST hide payment / ad / invite-code CTAs. Method labels MUST map: `payment`→支付开通, `ad`→看广告, `invite_code`→激活码, `vip`→月卡. If unlocked only via `isVip` without catalog unlockMethod, the displayed method MUST be「月卡」.

功能有效开通后 **必须** 展示「已开通」与开通方式并隐藏 CTA；仅 VIP 覆盖时方式 **必须** 为「月卡」。

#### Scenario: 设备权益已开通

- **WHEN** catalog 项 `unlocked=true` 且 `unlockMethod=payment`
- **THEN** 卡片 MUST 显示「已开通」与支付开通类文案
- **AND** MUST NOT 显示开通按钮

#### Scenario: 仅 VIP 覆盖

- **WHEN** 某功能 catalog `unlocked=false` 但 `isVip` 为 true
- **THEN** 卡片 MUST 显示「已开通」且开通方式为「月卡」
- **AND** MUST NOT 显示开通 CTA

### Requirement: Unlock hub bottom SHALL open VIP purchase for unlock-all of catalog features

The unlock hub MUST NOT show「开通月卡解锁所有功能」and MUST NOT navigate to a VIP purchase page for unlock-all. Catalog features that remain sellable MUST unlock via their own payment / invite / trial methods only. 开通中心 **不得** 再提供月卡解锁全部功能入口，也 **不得** 导航至 VIP 购买页。

#### Scenario: 无底部月卡入口

- **WHEN** 用户打开功能开通中心
- **THEN** 页面 MUST NOT 展示「开通月卡解锁所有功能」
- **AND** MUST NOT 提供进入 `/vip/purchase`（或等价 VIP 购页）的底部入口

### Requirement: Unlock hub invite dialog uses shared component and how-to entry
On the feature unlock hub, when a catalog item supports `invite_code`, the client MUST open the shared invite-code dialog from `app/lib/ui/feature_unlock/` (not a hub-private duplicate). The left action MUST be「获取邀请码」and MUST navigate to the「如何获取邀请码」screen. Confirm MUST redeem via existing invite-codes/redeem with the row `featureId` when the popped code is non-empty. When the user confirms with an empty code, the client MUST silently dismiss without redeem and without navigation. The hub MUST NOT show a page-level WeChat group QR block. 开通中心邀请码必须用共享弹窗；左键获取邀请码进如何获取页；非空码兑换；空码静默关闭；页级微信群 QR 不得再出现在开通中心。

#### Scenario: Get invite code from hub dialog
- **WHEN** the user opens「输入邀请码开通」on a hub card and taps「获取邀请码」
- **THEN** the client MUST open the「如何获取邀请码」screen

#### Scenario: Empty redeem on hub is silent
- **WHEN** the user taps confirm/兑换 on the hub invite dialog with an empty code
- **THEN** the client MUST close the dialog without calling redeem and without navigating away

#### Scenario: Non-empty redeem unchanged
- **WHEN** the user submits a non-empty invite code for a hub feature row
- **THEN** the client MUST call invite-codes/redeem with that row’s `featureId`

#### Scenario: Hub has no page-level QR
- **WHEN** the user opens `/features/unlock` and catalog has a non-empty `inviteGroupQrUrl`
- **THEN** the hub list page MUST NOT render a page-level「加入微信群获取邀请码」QR block

### Requirement: Hub pay and ad confirm dialogs MUST tint confirm buttons with feature color

On the feature unlock hub, when opening the payment confirm dialog or the ad confirm dialog for a catalog row, the client MUST pass `resolveFeatureColor` for that row as `eventAccent`. The payment confirm dialog’s confirm FilledButton background MUST use that accent (not a hard-coded theme primary while accent is available). The ad confirm path MUST rely on `showGlassConfirmDialog` consuming the same accent for its confirm button. 开通中心支付 / 广告确认 **必须** 传入该行功能色，且确认钮背景 **必须** 使用该色。

#### Scenario: Pay confirm button matches row accent

- **WHEN** the user opens支付开通 confirm for a catalog item with a valid color
- **THEN** glass edge, FeatureLogo, and confirm button background MUST share that resolved feature color

#### Scenario: Ad confirm button matches row accent

- **WHEN** the user opens看广告开通 confirm for a catalog item with a valid color
- **THEN** the confirm button background MUST use that resolved feature color

### Requirement: Opened care-alert and growth cards SHALL navigate to detail subpages

The unlock hub MUST NOT list or navigate to retired `care_alert_smart_remind` or `growth_trajectory_predict` detail subpages. Whole-card navigation to `/prediction/ai-analysis/feeding` or `/prediction/ai-analysis/growth` MUST NOT be offered. 开通中心 **不得** 再展示或导航至已退休的 care-alert / 成长轨迹详情。

#### Scenario: 无 care/growth 详情导航

- **WHEN** 用户打开功能开通中心
- **THEN** 客户端 MUST NOT 因整卡点击进入 `/prediction/ai-analysis/feeding` 或 `/prediction/ai-analysis/growth`

### Requirement: Hub feature card title, description, CTAs and status MUST use feature accent

On each feature unlock hub card, the feature title, description, interactive CTAs (支付 / 看广告 / 输入邀请码激活，including prediction per-unit price label), and status copy (activation badge such as「已激活 N」/「已全部激活」, and entitlement remaining lines such as「永久」or remaining-days suffix) MUST use the row’s resolved feature accent for text (and for outlined-button border/foreground on CTAs). Title MAY use full accent; description and secondary status MAY use reduced alpha of the same accent. Page-level chrome (AppBar, empty/error list copy) remains out of scope. 开通中心功能卡内标题、介绍、CTA 与状态文案 **必须** 跟该行功能色；页级壳文案不在本 Requirement 范围。

#### Scenario: Pay CTA matches row accent

- **WHEN** a catalog row shows a payment OutlinedButton
- **THEN** that button’s foreground and border MUST use the row’s resolved feature accent

#### Scenario: Activation badge matches row accent

- **WHEN** a prediction row shows an activation badge or an unlocked non-prediction row shows「已全部激活」
- **THEN** that status text color MUST use the row’s resolved feature accent (MAY use reduced alpha for non-complete badges)

#### Scenario: Title and description match row accent

- **WHEN** a feature unlock hub card is rendered with a resolved feature accent
- **THEN** the feature title text color MUST use that accent
- **AND** the description text color MUST use that accent (MAY use reduced alpha)
- **AND** MUST NOT remain neutral `onShell` solely to avoid branding

### Requirement: Unlock hub SHALL omit ad unlock and honor inviteAvailable and trialAvailable
The feature unlock hub SHALL NOT show「看广告」actions. Invite unlock CTAs MUST appear only when the catalog item’s effective invite support is true: `unlockMethods` contains `invite_code`, `inviteAvailable` is true, **and** the runtime is not the native iOS App (`!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS` MUST force invite CTAs hidden regardless of catalog). Free-trial CTAs MUST follow `feature-free-trial` rules and sit as the rightmost button when shown. Payment CTAs MUST remain for locked pay-capable features. 开通中心 **不得** 看广告；邀请按钮须同时满足 catalog 邀请通道与 **非原生 iOS**；体验按钮受 `trialAvailable` 约束。

#### Scenario: No ad button
- **WHEN** 用户打开功能开通页查看未开通 care 或 growth 卡
- **THEN** MUST NOT 出现「看广告」按钮

#### Scenario: Invite hidden after used
- **WHEN** 该项 `inviteAvailable` 为 false
- **THEN** 该卡 MUST NOT 展示邀请码开通按钮

#### Scenario: Invite hidden on native iOS even when catalog allows
- **WHEN** 运行于原生 iOS App，且该项 `unlockMethods` 含 `invite_code` 且 `inviteAvailable` 为 true
- **THEN** 该卡 MUST NOT 展示邀请码开通按钮

#### Scenario: Invite shown on Android when catalog allows
- **WHEN** 运行于 Android App，且该项 `unlockMethods` 含 `invite_code` 且 `inviteAvailable` 为 true 且功能未有效开通
- **THEN** 该卡 MUST 展示邀请码开通按钮

#### Scenario: Invite shown on Web when catalog allows
- **WHEN** 运行于 Web（含 iPhone Safari），且该项 `unlockMethods` 含 `invite_code` 且 `inviteAvailable` 为 true 且功能未有效开通
- **THEN** 该卡 MUST 展示邀请码开通按钮

#### Scenario: Trial on the right
- **WHEN** `trialAvailable` 为 true 且未开通
- **THEN**「免费体验」MUST 在该卡按钮行最右侧

### Requirement: Prediction unlock card SHALL not be offered
The unlock hub MUST NOT offer an active `prediction_unlock` slot product card for purchase or invite. 开通中心 **不得** 再提供预测槽位开通商品卡。

#### Scenario: No slot product
- **WHEN** catalog 不再下发或客户端过滤 `prediction_unlock`
- **THEN** 开通中心列表 MUST NOT 展示可购买/可邀请的预测槽位开通卡

### Requirement: Unlock hub SHALL show unlocked state with method and hide CTAs

When a feature is effectively unlocked (`catalog.unlocked || isVip`), the unlock hub card MUST show「已开通」and a human-readable unlock method label, and MUST hide payment / ad / invite-code CTAs. Method labels MUST map: `payment`→支付开通, `ad`→看广告, `invite_code`→激活码, `vip`→VIP. If unlocked only via `isVip` without catalog unlockMethod, the displayed method MUST be「VIP」.

功能有效开通后 **必须** 展示「已开通」与开通方式并隐藏 CTA；仅 VIP 覆盖时方式 **必须** 为「VIP」（不得再展示「月卡」）。

#### Scenario: VIP 覆盖显示 VIP 方式

- **WHEN** 功能仅因 `isVip` 有效开通
- **THEN** 卡片 MUST 显示「已开通」且开通方式为「VIP」
- **AND** MUST NOT 显示「月卡」作为开通方式标签

### Requirement: Unlock hub SHALL offer VIP purchase entry and VIP page lists catalog titles

The unlock hub MUST show「开通 VIP 解锁所有功能」navigating to the existing VIP purchase page. The VIP purchase page MUST list more-features included with VIP from **catalog titles** (UCG eligibility MUST NOT appear as a VIP-included catalog row). User-visible copy on that entry and the purchase page section title MUST use「VIP」, MUST NOT use「月卡」.

开通中心底部 **必须** 进 VIP 购买页；入口与购买页区块标题 **必须** 使用 VIP 文案（不得使用「月卡」）；VIP 页 **必须** 列出 catalog 标题（不含 UCG 资格项）。

#### Scenario: 底栏开通文案为 VIP

- **WHEN** 用户未开通 VIP 且开通中心底栏可见
- **THEN** 主标题 MUST 为「开通 VIP 解锁所有功能」或等价以 VIP 命名的开通引导
- **AND** CTA MUST 为「去开通 VIP」或等价
- **AND** MUST NOT 出现「月卡」字样

#### Scenario: 购买页包含功能标题

- **WHEN** 用户打开 VIP 购买页且 catalog 有可列标题
- **THEN** 页面 MUST 展示这些标题作为 VIP 包含的更多功能
- **AND** 区块标题 MUST 使用「VIP 包含的更多功能」或等价 VIP 命名
- **AND** MUST NOT 使用「月卡包含的更多功能」
---

### Requirement: Client supportsInviteCode SHALL gate native iOS invite unlock
The Flutter client SHALL compute effective invite unlock support via `FeatureCatalogItem.supportsInviteCode` such that it is false on the native iOS App even when catalog lists `invite_code` and `inviteAvailable` is true. On Android and Web the getter MUST continue to require `invite_code` in `unlockMethods` and `inviteAvailable == true`. UI that offers invite unlock MUST use this getter (or equivalent) and MUST NOT bypass it with raw catalog fields alone. 客户端 **必须** 在 `supportsInviteCode`（或等价）上对原生 iOS 强制关闭邀请开通；Android/Web 仍认 catalog；UI **不得** 绕过该闸门。

#### Scenario: Getter false on native iOS
- **WHEN** 原生 iOS App 解析到含 `invite_code` 且 `inviteAvailable=true` 的 catalog 项
- **THEN** `supportsInviteCode` MUST 为 false

#### Scenario: Getter true on Android with catalog allow
- **WHEN** Android App 解析到含 `invite_code` 且 `inviteAvailable=true` 的 catalog 项
- **THEN** `supportsInviteCode` MUST 为 true

### Requirement: Unlock hub SHALL load care-alert feeding eligibility
When the feature unlock hub becomes visible (initial load and pull-to-refresh), the client SHALL ensure care-alert feeding eligibility is loaded via the existing `care-alert/eligibility` path (single-flight). The hub MUST NOT rely solely on other screens having preloaded eligibility. 开通中心可见时 **必须** 自行 ensure care-alert eligibility，**不得** 仅依赖其它页预热。

#### Scenario: Enter hub loads eligibility
- **WHEN** 已登录用户打开功能开通页
- **THEN** 客户端 MUST 触发 care-alert eligibility ensureLoaded（或等价）

#### Scenario: Pull refresh refreshes eligibility
- **WHEN** 用户在开通中心下拉刷新
- **THEN** 客户端 MUST 再次 ensure/刷新 care-alert eligibility

### Requirement: Care unlock-hub card SHALL hide unlock CTAs and toast when feeding unqualified
On the unlock hub card for `care_alert_smart_remind`, when feeding eligibility is not qualified (`qualified != true`, including still loading without a prior qualified cache), the card MUST NOT show payment, invite-code, or free-trial unlock CTAs. The card bottom MUST show an unqualified hint (prefer progress copy from `effectiveDays`/`requiredDays`/`remainingDays` when data is present; otherwise a short unmet-threshold message). Whole-card tap MUST show a Toast stating the feeding threshold is not met and MUST NOT navigate to the feeding detail route. Growth cards MUST remain unaffected. 智能分析卡喂养未达标时 **不得** 展示开通按钮行，底部 **必须** 未达标提示，整卡点击 **必须** Toast 且 **不得** 进详情；成长轨迹不变。

#### Scenario: Unlocked CTAs hidden when unqualified
- **WHEN** care 卡未商业开通且 `qualified=false` 且 catalog 含 payment/invite
- **THEN** MUST NOT 展示支付 / 邀请码 / 免费体验按钮
- **AND** 底部 MUST 展示未达标提示

#### Scenario: Tap toasts when unqualified
- **WHEN** care 卡喂养未达标且用户点击卡片
- **THEN** 客户端 MUST Toast 提示未达标
- **AND** MUST NOT push `/prediction/ai-analysis/feeding`

#### Scenario: Qualified locked shows CTAs again
- **WHEN** care 卡未开通且 `qualified=true`
- **THEN** 开通按钮行 MUST 按既有 payment/invite/trial 规则恢复展示

### Requirement: Care hub detail entry SHALL require continuous feeding qualification
The unlock hub MUST navigate to `/prediction/ai-analysis/feeding` only when commercial access is allowed **and** care-alert feeding eligibility is qualified. This MUST apply even when the feature is effectively unlocked or VIP-covered. If unlocked (or VIP) but unqualified, the card MUST show the unqualified hint instead of entitlement remaining copy, and tap MUST Toast without navigation. 智能分析进详情 **必须** 持续喂养达标；已开通或 VIP 回落未达标时 **不得** 进详情，底部提示 + Toast。

#### Scenario: Unlocked but unqualified cannot enter
- **WHEN** care 卡 `isFeatureEffectivelyUnlocked` 为 true 但 `qualified=false`
- **THEN** 整卡点击 MUST NOT push feeding 详情
- **AND** MUST Toast 未达标
- **AND** 底部 MUST 为未达标提示而非「已开通」剩余天数主展示

#### Scenario: Unlocked and qualified enters detail
- **WHEN** care 卡已有效开通且 `qualified=true` 且用户点击卡片
- **THEN** 客户端 MUST push `/prediction/ai-analysis/feeding`
---
---
---
---
---
---
---

### Requirement: Unlock hub SHALL list predict capability basic and pro from catalog

The feature unlock hub SHALL render catalog items for `predict_capability_basic` and `predict_capability_pro` when present (including status/下架 rules already applied to catalog). Basic locked cards MUST offer payment and invite CTAs per existing unlockMethods / inviteAvailable rules, and free-trial when `trialAvailable` per predict click-start rules.

开通中心 MUST 展示预测基础版与 Pro catalog 项；基础版 MUST 可支付/邀请/点试用（在资格允许时）。

#### Scenario: 基础版支付

- **WHEN** basic 未开通且 products 非空且 unlockMethods 含 payment
- **THEN** 开通卡 MUST 可发起既有功能建单支付流

### Requirement: Pro unlock and trial CTAs SHALL report not launched

While Pro server-side customized prediction is not product-launched, tapping Pro payment, invite redeem, or free-trial actions on the unlock hub MUST show a user-visible message that the feature is not yet available (e.g.「功能尚未上线」) and MUST NOT create a feature order, redeem an invite code, or call trial/start for `predict_capability_pro`.

Pro 开通/试用点击 MUST 提示尚未上线，MUST NOT 建单/兑码/trial/start。

#### Scenario: 点 Pro 试用

- **WHEN** 用户点击 Pro 卡「免费体验」或等价开通按钮
- **THEN** 客户端 MUST 提示功能尚未上线
- **AND** MUST NOT 调用 trial/start 或 feature/orders

### Requirement: Client SHALL NOT expose feature unlock hub as a product surface

The client MUST NOT present a user-reachable「功能开通」hub screen (`FeatureUnlockHubScreen` or equivalent). Settings MUST NOT navigate to that hub. The client MUST NOT register GoRouter paths `/features/unlock` or `/features/invite-howto` (including redirect-only stubs that only send users to `/home`). Predict Pro payment and trial MUST NOT depend on opening a hub. Attempts to open those locations MUST NOT render a hub list; the router `errorBuilder` (or equivalent) MUST offer a control to return to a safe logged-in home (e.g. `/home`).

客户端 **不得** 再提供可达的功能开通中心页；设置 **不得** 跳转该页；**不得** 再注册 `/features/unlock` 与 `/features/invite-howto`（含仅 redirect 的壳）；Pro 支付/试用 **不得** 依赖 Hub；打开旧路径 MUST NOT 渲染 Hub，且错误页 MUST 可回安全主页。

#### Scenario: 无 Hub 路由注册

- **WHEN** 客户端路由表构建完成
- **THEN** MUST NOT 存在 `/features/unlock` 或 `/features/invite-howto` 的 GoRoute 注册（含 redirect-only）

#### Scenario: 打开旧 Hub 路径

- **WHEN** 用户或深链尝试打开 `/features/unlock`
- **THEN** 客户端 MUST NOT 渲染功能开通中心列表页
- **AND** MUST 能回到安全主页（错误页回主页出口或等价）

#### Scenario: 设置无跳转 Hub

- **WHEN** 已登录用户浏览设置中心
- **THEN** UI MUST NOT 提供进入功能开通中心的入口

### Requirement: Client SHALL NOT register redirect-only stubs for retired commercial routes

The client MUST NOT register GoRouter routes whose sole purpose is redirecting `/companion`, `/prediction/alert`, `/prediction/ai-analysis` (including `feeding` / `growth` children), or `/vip/purchase` to `/home`. The live `/pangbao` deep link (navigate home and request prediction pager) MUST remain. Unmatched retired paths MUST NOT render the retired product screens.

客户端 **不得** 再为上述退休商业路径注册仅 redirect 的 GoRoute；**必须** 保留仍有业务副作用的 `/pangbao`；未匹配路径 **不得** 渲染已退休产品页。

#### Scenario: 路由表无退休 stub

- **WHEN** 客户端路由表构建完成
- **THEN** MUST NOT 注册 `/companion`、`/prediction/alert`、`/prediction/ai-analysis`（含子路径）、`/vip/purchase` 的 redirect-only GoRoute
- **AND** MUST 仍注册带切预测页副作用的 `/pangbao`（或等价）

#### Scenario: 旧 VIP 购页路径

- **WHEN** 深链打开 `/vip/purchase`
- **THEN** 客户端 MUST NOT 渲染 VIP 购买产品页
---

<!-- migrated-from: feature-unlock-hub-prediction -->

### Requirement: Prediction unlock card activation copy
On the feature unlock hub, for `prediction_unlock`, the client SHALL show top-right copy「已激活 X 个」using permanent `allowedCount`, or「已全部激活」when `totalActivatableCount > 0` and `allowedCount >= totalActivatableCount`. The client MUST use server-provided `totalActivatableCount` for the all-activated check, and MUST interpret that field as the device event-dictionary **non-leaf** count from Go catalog aggregation. The client MUST NOT recompute the ceiling from the number of currently visible prediction rows. 开通中心预测卡：「已激活 X 个」用永久 `allowedCount`；「已全部激活」仅当服务端非叶子 `totalActivatableCount > 0` 且 `allowedCount >= total`；不得用当前可见预测行数当天花板。

#### Scenario: Partial
- **WHEN** allowedCount is 3 and totalActivatableCount is 10
- **THEN** the card shows「已激活 3 个」

#### Scenario: Complete
- **WHEN** allowedCount >= totalActivatableCount and total > 0
- **THEN** the card shows「已全部激活」

#### Scenario: Visible rows fewer than dictionary total
- **WHEN** the prediction page shows fewer rows than totalActivatableCount and allowedCount is still below total
- **THEN** the hub MUST still show「已激活 X 个」(not「已全部激活」) and MUST keep accumulation CTAs when not fully activated

### Requirement: Pay and invite CTAs while not fully activated
While prediction is not fully permanently activated, the client MUST keep showing payment CTA formatted as current price with strikethrough original price and「/个」, and an「输入邀请码开通」action, even if the user is VIP. Ad CTA MUST remain if catalog still lists ad unlock.

#### Scenario: VIP still sees unit purchase
- **WHEN** isVip is true and activation is not complete
- **THEN** pay-per-unit and invite CTAs remain visible

### Requirement: VIP card sticky with validity
The hub MUST show the monthly VIP card sticky at the bottom (not only scrolled with the list) and MUST include validity copy (remaining days or expire date / duration after purchase).

#### Scenario: Sticky vip
- **WHEN** user scrolls the feature list
- **THEN** the VIP card remains pinned at the bottom with validity text
---
---
---
---
---
---
---
---
---

<!-- migrated-from: invite-group-qr-hub -->

### Requirement: Hub shows group QR when URL present
The client SHALL parse top-level `inviteGroupQrUrl` from the feature catalog response. The feature unlock hub (`/features/unlock`) MUST NOT show a page-level WeChat group QR block. When the URL is non-empty, the「如何获取邀请码」screen MUST show the WeChat group acquisition method with the QR image (centered caption above the image as product copy allows). When the URL is empty or absent, that WeChat method MUST NOT be shown. When the QR image fails to load, the client MUST hide the entire WeChat QR block including its caption. 有非空 `inviteGroupQrUrl` 时仅在「如何获取邀请码」页展示微信群二维码；开通中心页 MUST NOT 再展示页级群 QR；URL 空或不展示；图片加载失败时整块（含文案）隐藏。

#### Scenario: URL present shows on how-to page not hub
- **WHEN** catalog includes a non-empty `inviteGroupQrUrl`
- **THEN** the unlock hub MUST NOT render the former page-level group-QR block
- **AND** the invite how-to page MUST display the QR image loaded from that URL

#### Scenario: URL absent
- **WHEN** `inviteGroupQrUrl` is missing or empty
- **THEN** neither the hub nor the how-to page shows a WeChat group QR block

#### Scenario: Image load failure
- **WHEN** `inviteGroupQrUrl` is non-empty but the image fails to load on the how-to page
- **THEN** the client MUST NOT show the WeChat QR caption or an empty QR panel

### Requirement: Tap QR opens zoomable fullscreen preview
The client SHALL allow the user to tap the QR image on the「如何获取邀请码」screen to open a fullscreen zoomable preview of the same URL. The client MUST reuse the existing photo lightbox (`showUcgPhotoLightbox`) rather than a one-off dialog. The caption text MUST NOT open the preview when tapped. The client MUST NOT require a separate「点击放大」hint label. 点击如何获取页上的二维码图打开全屏可缩放预览（复用 lightbox）；仅图可点；不加副文案提示。

#### Scenario: Tap image opens lightbox
- **WHEN** the WeChat QR block is visible on the how-to page and the user taps the QR image
- **THEN** the client opens a fullscreen preview of that image that supports pinch-zoom

#### Scenario: Caption alone does not open preview
- **WHEN** the user taps only the WeChat group caption (not the image)
- **THEN** the client MUST NOT open the fullscreen preview
---
---
---
---
---
---
---
---
---

<!-- migrated-from: retire-vip-care-growth-clinic-client -->

### Requirement: Client SHALL remove VIP App surface and isVip overlay

The Flutter client MUST NOT call App VIP commercial APIs (`GET /cash/app/api/vip/product`, `GET /cash/app/api/vip/status`, `POST /cash/app/api/vip/orders`) and MUST NOT ship VIP purchase pages, unlock-hub VIP sticky/bottom unlock-all, or helpers that treat `isVip` as unlocking catalog features or prediction. Existing `unlocked || isVip` synthesis MUST be removed. Bootstrap MUST NOT warm VIP status for prediction or feature gates. Note: `POST /cash/app/api/vip/apple/verify` is a **historical URL** retained by Go for feature/Xiaozhi Apple verify and is governed by the Apple-verify requirement below—not as a VIP API.

客户端 MUST NOT 再调用 VIP 商品/状态/建单 API、购页、sticky，以及 `isVip` 覆盖开通；bootstrap MUST NOT 为预测/功能门闸预热 VIP。`…/vip/apple/verify` 为 Go 历史兼容验单路径（功能/小智），见下方验单 Requirement，**不得**当作 VIP 业务 API。

#### Scenario: 开通中心无 VIP 入口

- **WHEN** 用户打开功能开通中心
- **THEN** UI MUST NOT 展示「开通月卡解锁所有功能」或 VIP sticky
- **AND** MUST NOT 导航至 VIP 购买页

#### Scenario: catalog 开通不依赖 isVip

- **WHEN** 某 catalog 项 `unlocked=false`
- **THEN** 客户端 MUST 视为未开通
- **AND** MUST NOT 因本地 isVip 缓存将其当作已开通

### Requirement: Client SHALL remove care-alert growth clinic and AI analysis hub

The client MUST remove user-reachable care-alert（值得留意）、growth trajectory、clinic/companion、feeding-analysis、and AI analysis hub surfaces, including routes, providers, and prediction-page entries that open them. The「接下来3小时」title row MUST NOT show「AI分析」. The client MUST NOT call retired care-alert / growth / clinic App APIs from these removed surfaces.

客户端 MUST 删除 care-alert、成长轨迹、诊疗/陪伴、喂养分析与 AI 分析 Hub 可达表面；3h MUST NOT 显示「AI分析」；MUST NOT 再打已删表面的退休 API。

#### Scenario: 预测页无 AI分析与值得留意

- **WHEN** 用户打开已绑定智能预测页
- **THEN** 「接下来3小时」标题行 MUST NOT 显示「AI分析」
- **AND** 页内 MUST NOT 展示「值得留意」卡片入口

#### Scenario: 路由不可达

- **WHEN** 用户尝试打开已删除的 `/prediction/ai-analysis`、feeding/growth 子页或 clinic 路由
- **THEN** 客户端 MUST NOT 再提供可正常使用的对应业务页（重定向首页或移除路由）

### Requirement: Feature and Xiaozhi Apple verify SHALL reuse historical vip/apple/verify path

After StoreKit purchase/restore for feature unlock or Xiaozhi MCP permanent unlock, the iOS client MUST `POST /cash/app/api/vip/apple/verify` with `transactionId`, `productId`, and `signedTransaction` when available, and MAY include `orderNo` (Go historical path; fulfills feature/Xiaozhi only, not VIP). When verify fails with `ApiBusinessException` and a non-empty `message`, the client MUST surface that `message` to the user. On success the client MUST refresh feature catalog and/or Xiaozhi unlock state as applicable, and MUST NOT refresh VIP status or treat the call as VIP entitlement.

功能单/小智 IAP 验单 MUST 继续使用历史路径 `POST /cash/app/api/vip/apple/verify`；业务失败 MUST 展示服务端 message；成功后 MUST 刷新 catalog/小智且 MUST NOT 刷新 VIP status。

#### Scenario: 验单成功刷新非 VIP

- **WHEN** 用户完成功能开通或小智的 StoreKit 购买且 verify 成功
- **THEN** 客户端 MUST 刷新 feature catalog 和/或小智 unlock
- **AND** MUST NOT 调用 `GET /cash/app/api/vip/status`

#### Scenario: 验单业务失败展示服务端文案

- **WHEN** verify 返回 `ApiBusinessException` 且 `message` 非空
- **THEN** 用户可见提示 MUST 为该 `message`（或以其为主体）
---

<!-- migrated-from: unlock-hub-vip-entry-visibility -->

### Requirement: Unlock hub VIP sticky SHALL appear only when VIP product is on sale

On the feature unlock hub, the sticky bottom VIP entry bar (`_VipStickyBar` / `bottomNavigationBar` or equivalent) MUST be shown only when `GET /cash/app/api/vip/product` has successfully settled with an on-sale product payload (client `vipProductProvider` / equivalent in `AsyncData` with a product). When the product request is still loading, fails, or the server indicates the SKU is missing or delisted (Go: active product query empty → business error message「商品不存在或已下架」), the client MUST NOT mount that sticky bar and MUST NOT reserve scroll padding solely for that bar. When the product is on sale, existing sticky copy and purchase navigation behavior (including `kVipPurchaseEnabled` gating of the purchase CTA) MUST remain as already specified by prior unlock-hub VIP sticky requirements.

功能开通页底部 VIP 入口卡片 **必须** 仅在 VIP 套餐在售（product 接口成功返回商品）时展示；加载中、失败或后台下架 **必须** 不挂载该底栏且 **不得** 仅为该栏预留滚动留白；在售时既有文案与开通导航（含 `kVipPurchaseEnabled`）保持既有约定。

#### Scenario: 套餐下架隐藏底栏

- **WHEN** 用户打开功能开通页
- **AND** `GET /cash/app/api/vip/product` 因套餐下架返回业务失败（如 message「商品不存在或已下架」）
- **THEN** 页面 MUST NOT 展示底部 VIP 入口卡片（含「开通 VIP 解锁所有功能」/「去开通 VIP」及已 VIP 倒计时 sticky）

#### Scenario: 套餐在售展示底栏

- **WHEN** 用户打开功能开通页
- **AND** product 接口成功返回在售 VIP 商品
- **THEN** 页面 MUST 展示底部 VIP sticky，且未 VIP 时在 `kVipPurchaseEnabled` 为 true 时可导航至 `/vip/purchase`

#### Scenario: product 加载中不闪现

- **WHEN** 用户打开功能开通页且 product 仍在加载
- **THEN** 页面 MUST NOT 挂载底部 VIP sticky（不得先展示再因失败消失以外的「默认展示」）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: unlock-hub-vip-sticky -->

### Requirement: Unlock hub MUST show sticky monthly VIP bar with countdown title when VIP

The feature unlock hub screen SHALL restore a sticky bottom monthly-VIP bar (`bottomNavigationBar` or equivalent non-scrolling chrome). When the user is not VIP, the bar MUST offer navigation to `/vip/purchase` (subject to `kVipPurchaseEnabled`). When the user is VIP, the primary title MUST use the form `VIP · {remaining}` where `{remaining}` is produced by the existing remaining-days copy helper (e.g. 「剩余 N 天」, 「不足 1 天」, 「已过期」, 「永久」); the bar MUST NOT show a purchase button for active VIP. A secondary line SHOULD show the expiry calendar date when `expireAt > 0`.

功能开通中心必须恢复底部月卡 sticky：未 VIP 可进购买页；已 VIP 主标题必须为「VIP · 剩余文案」，无购买按钮。

#### Scenario: Non-VIP opens purchase

- **WHEN** 用户未开通月卡且 `kVipPurchaseEnabled` 为 true，并点击底栏开通 CTA
- **THEN** 客户端必须导航至 `/vip/purchase`

#### Scenario: VIP sees countdown title

- **WHEN** 用户已是 VIP 且剩余不少于 1 个整日
- **THEN** 底栏主标题必须呈现为「VIP · 剩余 N 天」形态（N 为正整数），且不得展示「去开通月卡」按钮

#### Scenario: VIP permanent

- **WHEN** 用户已是 VIP 且 `expireAt` 表示永久（≤0）
- **THEN** 底栏主标题必须呈现为「VIP · 永久」（或等价永久剩余文案），且不得展示购买按钮

### Requirement: Care alert detail MUST NOT offer VIP purchase CTA

The prediction care-alert detail screen MUST NOT present a VIP purchase entry (including commented-out or latent CTAs). Residual pause-era VIP CTA code and unused related imports MUST be removed.

值得留意详情页不得提供 VIP 开通入口；必须删除暂停期 VIP CTA 残留代码。

#### Scenario: Care alert has no VIP bar

- **WHEN** 用户打开值得留意详情页
- **THEN** UI 不得展示「开通 VIP」或等价购买入口（含底部 sticky / FAB）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: user-scoped-feature-commerce -->

### Requirement: Commercial features SHALL be user-scoped timed entitlements
For `care_alert_smart_remind` and `growth_trajectory_predict`, activation and access checks SHALL use user-scoped entitlements (`wx_id`). Payment unlock MUST grant **30 days**. Invite unlock MUST grant **7 days**. Ad unlock MUST NOT be offered or fulfilled. 商业功能 **必须** 用户维；支付 30 天；邀请 7 天；**不得** 广告开通。

#### Scenario: Pay grants 30 days
- **WHEN** 用户支付成功开通 care 或 growth
- **THEN** 用户权益到期时间 MUST 为开通生效起点起 30 天（按既有续期公式）

#### Scenario: Invite grants 7 days
- **WHEN** 用户邀请码成功开通 care 或 growth
- **THEN** 用户权益 MUST 为 7 天期限

#### Scenario: Ad path removed
- **WHEN** 客户端开通中心渲染未开通功能卡
- **THEN** MUST NOT 展示「看广告」；服务端 MUST NOT 再通过 ad 渠道 ActivateFeature 成功履约（或该渠道不可用）

### Requirement: Catalog SHALL expose inviteAvailable and hide invite CTA when false
The catalog SHALL expose `inviteAvailable` per feature. It MUST be false after the account has successfully redeemed any invite code for that feature once (`InviteOncePerUser`). The client MUST NOT show invite unlock buttons when `inviteAvailable` is false. Independently, the native iOS App MUST NOT show invite unlock buttons even when `inviteAvailable` is true (see `feature-unlock-hub` platform gate). 人×功能邀请成功一次后 `inviteAvailable` **必须** 为 false；客户端在 `inviteAvailable=false` 时 **不得** 展示邀请开通入口；原生 iOS 另受平台闸门约束。

#### Scenario: First invite ok on non-iOS
- **WHEN** 用户从未用邀请开通该功能且 unlock_methods 含 invite_code，且运行于 Android 或 Web
- **THEN** `inviteAvailable` MUST 为 true，客户端可展示邀请入口

#### Scenario: Second invite hidden
- **WHEN** 用户已成功用任意邀请码开通过该功能
- **THEN** `inviteAvailable` MUST 为 false，开通中心与相关弹窗 MUST NOT 展示邀请开通按钮

#### Scenario: Native iOS hides invite despite inviteAvailable
- **WHEN** `inviteAvailable` 为 true 且 unlock_methods 含 invite_code，但运行于原生 iOS App
- **THEN** 客户端 MUST NOT 展示邀请开通按钮

### Requirement: Invite redeem SHALL drop same-baby and per-device once rules
Invite redemption SHALL reject self-codes and repeat person×code×feature use, and SHALL enforce person×feature invite-once. It MUST NOT reject solely because redeemer and owner share the same baby `device_no`, and MUST NOT enforce `InviteOncePerDevice`. 邀请 **必须** 去掉同宝宝与设备一次限制，保留自用禁止与人×功能一次。

#### Scenario: Same baby different accounts allowed
- **WHEN** 兑换人与码主人当前宝宝 device_no 相同但 wx_id 不同，且该兑换人未用过该功能邀请
- **THEN** 兑换 MUST 允许（在其它规则满足时）

#### Scenario: Self code rejected
- **WHEN** 用户兑换自己的邀请码
- **THEN** MUST 拒绝

### Requirement: Care analysis daily quota SHALL match growth user-day refresh
Care smart analysis SHALL allow at most **5** successful generations per user per Shanghai calendar day, and each successful request MUST refresh the stored latest result (no baby-day cache short-circuit that skips regeneration). Growth MUST keep the same user-day limit semantics. 值得留意 **必须** 改为用户日最多 5 次且每次刷新。

#### Scenario: Fifth success allowed sixth blocked
- **WHEN** 同一用户当日已成功生成 care 分析 5 次
- **THEN** 第 6 次 MUST 被拒绝（或返回日限错误）；客户端 MUST Toast 提示

#### Scenario: Enter detail loads cache without consuming quota
- **WHEN** 用户进入 care 或 growth 详情
- **THEN** 客户端/服务端 MUST 加载该用户该宝宝最新缓存（若有）且 MUST NOT 因此消耗日额度

### Requirement: Latest results SHALL be keyed by user and baby
Persisted latest care-alert and growth-trajectory results SHALL be stored and loaded by `(wx_id, device_no)` so users are isolated. 最新结果 **必须** 按用户+宝宝隔离。

#### Scenario: Two parents isolated
- **WHEN** 家长 A 与家长 B 绑定同一 device_no 且各自生成成功
- **THEN** 各自进入详情 MUST 只看到自己的最新结果

### Requirement: Prediction slot commerce SHALL be removed
The system SHALL NOT gate smart-prediction events by `prediction_unlock` allowed counts. Catalog MUST NOT present prediction slot purchase/invite as an active unlock product in the hub. Client slot-lock overlays and slot-full invite dialogs MUST be removed. 预测槽位开通能力 **必须** 删除。

#### Scenario: Prediction events not slot-locked
- **WHEN** 已登录用户打开智能预测页且非演示锁场景
- **THEN** 真实预测事项 MUST NOT 因 allowedCount 槽位不足而显示开通锁或满额邀码闸
---
---
---
---
---
---
---
---
---

<!-- migrated-from: vip-purchase-ux -->

### Requirement: Purchase page SHALL show current and optional original price

The VIP purchase screen MUST display the current price derived from `priceFen`. When `originalPriceFen` is greater than zero, the screen MUST also show a strikethrough original price. When product load fails, the screen MUST show an error or retry affordance and MUST NOT start payment with a fabricated price.

购买页 **必须** 展示现价；原价大于 0 时 **必须** 划线展示；商品失败时 **不得** 用假价支付。

#### Scenario: 有划线价

- **WHEN** 商品 `originalPriceFen` 为 9900 且 `priceFen` 为 1900
- **THEN** UI MUST 展示约 ¥19.00 现价与划线 ¥99.00

#### Scenario: 无划线价

- **WHEN** `originalPriceFen` 为 0
- **THEN** UI MUST NOT 展示划线原价

### Requirement: Payment channel SHALL follow platform

On iOS the purchase flow MUST use Apple IAP (`apple_iap`). On Android the purchase flow MUST use Alipay (`alipay`). After Alipay returns to foreground, the client MUST poll VIP status with a bounded retry (single-flight, finite attempts) until VIP or timeout. Unsupported platforms MUST NOT silently charge.

iOS **必须** Apple IAP；Android **必须** 支付宝；支付宝回前台 **必须** 有界轮询 status。

#### Scenario: Android 支付后回前台开通

- **WHEN** 用户完成支付宝支付并回到 App
- **THEN** 客户端 MUST 在有限次数内轮询 status
- **AND** 当 `isVip` 为 true 时 MUST 展示成功并结束轮询

#### Scenario: iOS 购买完成

- **WHEN** StoreKit 购买成功且服务端验单成功且 status 为 VIP
- **THEN** UI MUST 视为开通成功

### Requirement: Successful activation SHALL refresh VIP state for callers

After a successful activation, the purchase flow MUST invalidate or refresh the shared VIP status so the care-alert detail CTA can hide without requiring App restart.

开通成功后 **必须** 刷新共享 VIP 状态，使详情 CTA 可隐藏。

#### Scenario: 从购买页返回详情

- **WHEN** 用户开通成功并返回留意详情
- **THEN** 详情页 MUST 不再展示「开通 VIP」CTA（以刷新后的 `isVip` 为准）

### Requirement: iOS VIP build MUST NOT embed Alipay SDK

Beyond routing purchase to Apple IAP at runtime, the iOS application binary produced for distribution MUST NOT embed Alipay native SDK artifacts introduced via the Tobias plugin. Payment UX on iOS MUST continue to use `apple_iap` only.

除运行时走 Apple IAP 外，用于分发的 iOS 应用二进制 **不得** 因 Tobias 插件嵌入支付宝原生 SDK；iOS 购买 UX **必须** 仅使用 `apple_iap`。

#### Scenario: iOS archive 无 Alipay 链接依赖

- **WHEN** CI 或本地对 Runner 执行 release/archive（如 `flutter build ipa`）
- **THEN** 链接步骤 MUST NOT 因 `_OBJC_CLASS_$_UTDevice` 或 AlipaySDK 缺失/冲突而失败
- **AND** 购买页文案与流程 MUST 仍导向 Apple 内购而非支付宝

### Requirement: VIP purchase route and CTAs SHALL be reachable when purchase gate is enabled

When `kVipPurchaseEnabled` is true, the client MUST allow navigation to `/vip/purchase` (deep link and in-app pushes) and MUST present the purchase UI. Unlock hub「开通月卡解锁所有功能」and other product CTAs that target VIP purchase MUST NOT be blocked by the former pause redirect-to-home behavior.

当 `kVipPurchaseEnabled` 为 true 时，`/vip/purchase` **必须** 可达并展示购买 UI；开通中心月卡入口 **不得** 再被暂停期 redirect 拦截。

#### Scenario: 深链可打开购买页

- **WHEN** 购买闸门已翻回且用户打开 `/vip/purchase`
- **THEN** 客户端 MUST 展示 VIP 购买页可支付界面

#### Scenario: 开通中心可进 VIP

- **WHEN** 用户从开通中心点击「开通月卡解锁所有功能」
- **THEN** 客户端 MUST 进入 VIP 购买页而非被重定向离开

### Requirement: VIP purchase page SHALL list included more-features

The VIP purchase page MUST display a list of more-features included with the monthly card, sourced from the commercial feature catalog titles (same catalog as the unlock hub; UCG eligibility MUST NOT appear as a catalog row). The list is informational for VIP benefits and MUST NOT require per-feature device grants to be written on purchase (`isVip` remains the unlock-all override for catalog features and prediction locks only — not UCG entry).

VIP 购买页 **必须** 列出月卡包含的更多功能（catalog 标题，不含 UCG）；购买成功 **不得** 要求回写 per-feature 设备权益（`isVip` 仅覆盖功能目录与预测锁，**不**覆盖 UCG 入场）。

#### Scenario: 购买页展示包含功能

- **WHEN** 用户打开 VIP 购买页且 catalog 返回至少一个功能标题
- **THEN** 页面 MUST 展示这些功能作为月卡包含项

#### Scenario: VIP 不宣称绕过 UCG 门槛

- **WHEN** 用户查看 VIP 购买页权益说明
- **THEN** 客户端 MUST NOT 将 UCG 入场资格表述为月卡直接解锁项（入场仍由 eligibility 决定）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: vip-status-settlement -->

### Requirement: Client SHALL expose a shared VIP status settlement API

The client MUST provide a single shared API (e.g. `ensureVipSettled`) that resolves the current account VIP status from `GET /cash/app/api/vip/status` (or an equivalent already-loaded settled cache). Concurrent callers MUST share one in-flight load (single-flight). When a settled successful or fail-closed result already exists and `force` is false, the API MUST return promptly without starting a duplicate request. When the user is logged out, the API MUST treat VIP as not applicable (non-VIP / null) without requiring a network call. Future features that branch side-effect HTTP or skip logic on `isVip` MUST call this API (or an equivalent that awaits the same in-flight) before reading `isVip` for that decision. Widget `build` MUST NOT call this API in a way that synchronously mutates provider state during build.

客户端 **必须** 提供共享 VIP settle API（如 `ensureVipSettled`），以 `vip/status` 或已 settled 缓存解析当前账号 VIP；并发 **必须** single-flight；已有 settled 且非 force 时 **必须** 快速返回；未登录 **必须** 视为非 VIP/不适用且 **不必** 网络请求。后续凡用 `isVip` 分支副作用 HTTP/跳过逻辑的功能 **必须** 先调用该 API（或 awaiting 同一 in-flight 的等价物）。Widget `build` **不得** 以会在 build 期间同步改 provider state 的方式调用。

#### Scenario: 并发 ensure 合并

- **WHEN** 两处副作用几乎同时首次需要 VIP 状态且尚无 settled 结果
- **THEN** 客户端 MUST 只发起至多一次 in-flight `vip/status`（或合并到同一 Future）

#### Scenario: 已 settled 秒回

- **WHEN** VIP 状态已成功或 fail-closed settled 且调用方未要求 force
- **THEN** `ensureVipSettled` MUST 立即返回已有结果且 MUST NOT 再开重复 HTTP

#### Scenario: 后续功能遵循同一规则

- **WHEN** 新增功能在副作用路径用 `isVip` 决定是否请求或跳过
- **THEN** 该路径 MUST 在分支前 await 共享 settle API（或等价）
- **AND** MUST NOT 仅在某一页面 `initState` 复制一套互不共享的 await

#### Scenario: 未登录

- **WHEN** 会话未登录时调用 settle API
- **THEN** 客户端 MUST 返回非 VIP/不适用语义且 MUST NOT 依赖成功的 `vip/status` 响应

### Requirement: Startup splash MUST NOT await VIP status

Cold-start branding overlay / `_runColdStart` MUST NOT `await` VIP status settlement before navigating to the post-login home route. The client MAY kick VIP load after login without blocking splash dismissal. Lengthening the splash solely to wait for `vip/status` is forbidden.

冷启动品牌遮罩 / `_runColdStart` **不得** 在进入主页路由前 `await` VIP settle；登录后 **可以** kick 预热且 **不得** 仅因等待 `vip/status` 而延长遮罩展示。

#### Scenario: 遮罩不堵 VIP

- **WHEN** 已登录用户冷启动完成本地 restore/hydrate
- **THEN** 客户端 MUST 可在 VIP HTTP 完成前关闭启动遮罩并进入主页路由
- **AND** MUST NOT 以 await `vip/status` 作为关闭遮罩的前置条件

### Requirement: Side-effect entitlement gates MUST use settled VIP

When a non-click side-effect path (Riverpod ensure, lifecycle bundle, or equivalent) evaluates `isVip` to decide effective catalog unlock (`unlocked || isVip`), to skip or proceed with gated HTTP, or to apply VIP override behavior, the client MUST await VIP settlement first. The client MUST NOT treat an in-flight / unset Async VIP value as definitive non-VIP for those side-effect decisions. After settlement failure, the client MAY fail-closed as non-VIP. Pure UI rebuild that only displays derived state MAY continue to watch VIP without awaiting, provided it does not fire gated side-effect HTTP from `build`.

非点击副作用路径用 `isVip` 做有效开通、跳过/发起门闸 HTTP、或 VIP 覆盖时，客户端 **必须** 先 await VIP settle；**不得** 把进行中/未设置的 Async VIP 当作副作用上的确定非 VIP。settle 失败后 **可以** fail-closed 为非 VIP。仅展示的 UI watch **可以** 不等待，但 **不得** 从 `build` 触发门闸副作用 HTTP。

#### Scenario: 副作用分支前已 settle

- **WHEN** care-alert 或其它权益 ensure 即将根据 `isVip` 决定是否拉下游 API
- **THEN** 该 ensure MUST 已 await 共享 VIP settle
- **AND** 用于分支的 `isVip` MUST 来自 settle 结果（含 fail-closed）

#### Scenario: build 不发门闸 HTTP

- **WHEN** 预测页或其它页面正在 `build`
- **THEN** 客户端 MUST NOT 在 `build` 同步路径调用会立即 `state=` 的 catalog/VIP ensure 作为门闸副作用
---
---
---
---
---
---
---
---
---
