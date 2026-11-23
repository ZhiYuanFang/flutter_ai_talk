# companion-clinic

## Purpose

智能陪伴会话、胖宝诊疗流式思考、护理提醒，以及相关 AI 分析与数据同意表面。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: ai-analysis-page -->

### Requirement: AI analysis page SHALL host feeding analysis and growth trajectory modules

The client SHALL provide a dedicated AI analysis **hub** route that contains exactly two primary **entry** cards stacked vertically: (1) feeding-record analysis and (2) growth-trajectory prediction. The hub MUST be reachable from the next-3-hours 「AI分析」 control. The hub MUST act as an entitlement gate and MUST NOT run the full feeding list/refresh workspace or the full growth Q&A/SSE workspace inline. Unlocked users MUST navigate to dedicated child routes to perform those AI capabilities. 客户端 **必须** 提供 AI 分析 Hub 路由，纵向两张能力入口卡；**必须** 可由「接下来3小时」上的「AI分析」进入；Hub **必须** 作为资格门且 **不得** 页内嵌完整喂养工作台或成长问答工作台；已开通用户 **必须** 进入子路由完成业务。

#### Scenario: 从预测页进入 Hub

- **WHEN** 用户在智能预测页点击「接下来3小时」卡片上的「AI分析」
- **THEN** 客户端 MUST 打开 AI 分析 Hub
- **AND** 页面 MUST 同时展示喂养记录分析入口卡与成长轨迹预测入口卡

#### Scenario: 已开通进入子页

- **WHEN** 用户对某能力已有效开通（含 VIP 合成）
- **AND** 用户点击该入口卡
- **THEN** 客户端 MUST 导航至对应子路由工作台
- **AND** MUST NOT 仅在 Hub 卡内完成该能力的列表刷新或 SSE 问答主流程

### Requirement: Feeding analysis module SHALL show explanatory blurb

The feeding-record analysis module SHALL always display a compact explanatory blurb (smaller type on a rounded background) stating that analysis uses roughly the last two days of feeding records together with the baby’s age in months and sex to surface items worth noting today. The blurb MUST remain visible across eligibility, unlock, loading, and result states. 喂养记录分析模块 **必须** 始终展示小字圆角底说明条，说明依据近两日喂养并结合月龄与性别智能分析今日值得留意之处；资格/开通/加载/结果态 **均须** 可见。

#### Scenario: 标题下展示折中说明

- **WHEN** 用户打开 AI 分析页并看到喂养记录分析模块
- **THEN** 标题行下方 MUST 展示解释性文案（含近两日喂养、月龄、性别、值得留意之意）
- **AND** 文案 MUST 为较小字号并带圆角背景

### Requirement: Feeding analysis module SHALL show eligibility and unlock gates

When the user is logged in and bound, the **hub** feeding card SHALL render care-alert feeding-day eligibility progress and unlock CTAs while gated. The hub MUST NOT call `care-alert/daily` solely because eligibility or catalog was ensured. Only after effective unlock MAY the user enter the feeding workspace route. 已登录绑定用户在 Hub 喂养卡上 **必须** 在未放行时展示资格进度与开通引导；仅 ensure 资格/目录时 **不得** 调用 daily；**仅** 有效开通后 MAY 进入喂养子页。

#### Scenario: 未合格展示进度

- **WHEN** cash care-alert eligibility 未合格且已返回数据
- **THEN** Hub 喂养卡 MUST 展示有效喂养日进度文案或等价进度控件
- **AND** MUST NOT 导航进入喂养工作台完成 daily 分析

#### Scenario: 合格未开通

- **WHEN** eligibility 已合格且功能未开通且非 VIP 覆盖
- **THEN** Hub 喂养卡 MUST 展示开通引导（邀请码等既有路径）
- **AND** MUST NOT 展示可进入工作台的已开通入口语义作为唯一动作

### Requirement: Qualified-but-locked feeding analysis SHALL open invite unlock dialog

When feeding eligibility is qualified and care-alert is not effectively unlocked (and not VIP-covered), tapping the unlock prompt on the AI analysis feeding module SHALL open the shared invite-code glass dialog instead of navigating directly to the unlock hub. The dialog title MUST be「智能分析」. The body MUST congratulate the user and state that entering an invite code redeems smart-analysis quota for the catalog item’s `inviteDurationDays` (using existing duration copy rules; omit or soften the day count when the field is unavailable). The dialog MUST provide「获取邀请码」on the left and「开通」on the right. 合格未开通时点击开通引导 **必须** 先弹出共享邀请码玻璃框（标题「智能分析」、正文含邀请授予天数折中话术、左获取邀请码、右开通），**不得** 直接进入开通中心。

#### Scenario: Open dialog from heartbeat prompt

- **WHEN** 用户在 AI 分析页喂养模块处于合格未开通态并点击开通引导文案
- **THEN** 客户端 MUST 展示邀请码玻璃弹框
- **AND** 标题 MUST 为「智能分析」
- **AND** 确认按钮文案 MUST 为「开通」
- **AND** MUST NOT 在点击当下直接 `push` `/features/unlock`

#### Scenario: Get invite code

- **WHEN** 用户在该弹框点击「获取邀请码」
- **THEN** 客户端 MUST 进入邀请码获取方式页（`/features/invite-howto` 或等价）

#### Scenario: Open without code goes to unlock hub

- **WHEN** 用户点击「开通」且邀请码输入为空（trim 后）
- **THEN** 客户端 MUST 导航至开通中心 `/features/unlock`
- **AND** MUST NOT 调用 invite-codes/redeem

#### Scenario: Redeem with code stays on analysis page

- **WHEN** 用户点击「开通」且输入了非空邀请码
- **THEN** 客户端 MUST 调用 invite-codes/redeem，且 `featureId` 为 `care_alert_smart_remind`
- **AND** 兑换成功后 MUST Toast 成功并刷新 feature catalog
- **AND** MUST 留在 AI 分析页（不得仅为成功而强制进开通中心）

#### Scenario: Body uses invite grant days from catalog

- **WHEN** care-alert catalog 项提供了 `inviteDurationDays`
- **THEN** 弹框正文 MUST 体现该邀请授予时长（折中话术：恭喜获得试用资格，输入邀请码即可兑换 x 天/永久智能分析使用额度）
- **AND** MUST NOT 使用付费 `products[].durationDays` 作为该 x

### Requirement: AI analysis hub unlocked cards SHALL show entitlement remaining time

When a hub capability card is effectively unlocked, the card SHALL display entitlement remaining-time copy using catalog `expiresAt` via `featureRemainingDaysCopy` when the feature grant is time-bounded; when unlock is VIP-synthesized without a feature-specific expiry, the card SHALL use VIP `expireAt` remaining copy; permanent grants MAY show 永久. 当 Hub 能力卡已有效开通时 **必须** 展示权益时效：功能限时用 catalog `expiresAt` 的「剩余 N 天」文案；VIP 合成开通用 VIP 到期剩余；永久开通 **可以** 展示「永久」。

#### Scenario: 限时功能开通

- **WHEN** 用户功能项 `unlocked` 且 `expiresAt > 0`
- **THEN** 对应 Hub 卡 MUST 展示剩余天数类时效文案

#### Scenario: VIP 合成开通

- **WHEN** 用户非功能单独开通但因 VIP 对该能力有效开通
- **AND** VIP 有到期时间
- **THEN** 对应 Hub 卡 MUST 展示基于 VIP 到期的剩余时效文案

### Requirement: Feeding once-per-day expectation copy SHALL appear on hub and workspace

The feeding hub card (when unlocked) SHALL display compact helper copy stating that analysis is supported only once per day (文案：每日仅支持分析一次 or equivalent). On the feeding workspace, when the 「AI智能分析」 AppBar control is visible, the same once-per-day helper copy MUST appear as small text directly under that control (same structural slot as growth-trajectory usage copy under its AppBar CTA), and MUST NOT be presented as an in-card subtitle under a glass capability card title. This copy is informational and MUST NOT by itself hide the 「AI智能分析」 control. 喂养 Hub 已开通卡 **必须** 展示「每日仅支持分析一次」（或等价）；喂养工作台在 AppBar「AI智能分析」可见时 **必须** 将该说明挂在该 CTA 正下方小字，**不得** 再作为玻璃卡内标题下副文案；该文案 **不得** 单独作为隐藏「AI智能分析」的条件。

#### Scenario: Hub unlocked shows once-per-day copy

- **WHEN** the feeding hub card is effectively unlocked
- **THEN** 卡上 MUST 可见每日一次说明

#### Scenario: Workspace shows once-per-day under AppBar CTA

- **WHEN** the feeding workspace shows the AppBar 「AI智能分析」 control
- **THEN** 工作台 MUST 在该 CTA 正下方可见每日一次说明
- **AND** MUST NOT rely on a glass in-card title subtitle for that copy

### Requirement: Feeding and growth workspaces SHALL live on child routes

The client SHALL provide a feeding analysis workspace route and a growth-trajectory workspace route reachable from the hub after unlock. The feeding workspace SHALL host list + manual 「AI智能分析」 and item navigation to the existing care-alert detail route. The growth workspace SHALL host unlock-gated prediction session UI conforming to `growth-trajectory-predict`. 客户端 **必须** 提供喂养与成长子路由工作台；喂养工作台 **必须** 承载列表与手动「AI智能分析」及进既有详情；成长工作台 **必须** 承载符合 `growth-trajectory-predict` 的预测会话 UI。

#### Scenario: 喂养子页职责

- **WHEN** 用户从 Hub 进入喂养工作台且已开通
- **THEN** 页面 MUST 可展示「AI智能分析」与列表（或空态）
- **AND** 点击列表项 MUST 打开既有 `/prediction/alert`（或等价）详情

#### Scenario: 成长子页职责

- **WHEN** 用户从 Hub 进入成长工作台且已开通
- **THEN** 页面 MUST 可进行轨迹预测 / 问答 / 结果展示
- **AND** Hub MUST NOT 为展示历史而在仅停留 Hub 时强制 `ensureLatest`

### Requirement: Growth trajectory module on AI analysis hub SHALL gate then defer to workspace

Behavior of unlock on the hub growth card SHALL remain consistent with `growth-trajectory-predict` unlock rules. SSE Q&A, thinking, daily-limit toasts, and result rendering SHALL run on the growth workspace route, not inline on the hub. Hub 成长卡开通规则 **必须** 符合 `growth-trajectory-predict`；SSE 问答、思考、日限 Toast 与结果渲染 **必须** 在成长子页进行，**不得** 在 Hub 内联主流程。

#### Scenario: 规格交叉引用

- **WHEN** 实现或验收 AI 分析成长路径
- **THEN** 验收 MUST 同时满足本页 Hub/子页 Requirement 与 `growth-trajectory-predict` 各 Requirement

### Requirement: Hub capability cards SHALL show branded mock preview samples

On the AI analysis Hub, each of the feeding-analysis and growth-trajectory cards MUST show a mock preview sample (not the former plain product blurb) inside a rounded panel filled with a light tint of that card’s feature accent. Each sample body MUST be at most 50 characters (including punctuation and emoji), MUST include emoji, and MUST render at least one emphasized keyword in bold via rich text (`Text.rich` / equivalent). The sample body text color MUST use a deepened feature accent (full accent or slightly darkened), not a washed-out high-alpha tint alone. Immediately above the sample panel and still inside the glass card (below the title row), near the sample’s top-leading corner, the client MUST show a mock-content badge stating that the content is simulated and that the user can obtain such effects; the badge MUST NOT sit outside the glass card. The badge text color MUST use the same deepened feature accent. The same mock preview and badge MUST appear for locked, unlocked, and (for feeding) not-yet-qualified states. AI 分析 Hub 两卡 **必须** 展示浅功能色底的模拟样张（≤50 字、含 emoji、关键字加粗、字色加深）；模拟角标 **必须** 在样张面板外侧左上（玻璃卡内），**不得** 在整卡外侧；各开通态均展示。

#### Scenario: Feeding mock preview

- **WHEN** the Hub feeding card is shown
- **THEN** its sample panel MUST use a light care-alert feature accent background
- **AND** the sample MUST emphasize at least one bold keyword and include emoji with deepened accent text color
- **AND** a badge above the sample panel (inside the glass card) MUST indicate simulated content / obtainable effect
- **AND** that badge MUST NOT be placed outside the glass card

#### Scenario: Growth mock preview

- **WHEN** the Hub growth card is shown
- **THEN** its sample panel MUST use a light growth feature accent background
- **AND** the sample MUST emphasize at least one bold keyword and include emoji with deepened accent text color
- **AND** a badge above the sample panel (inside the glass card) MUST indicate simulated content / obtainable effect
- **AND** that badge MUST NOT be placed outside the glass card

### Requirement: Hub card entitlement remaining copy SHALL sit beside the title; in-card copy SHALL use feature accent

On Hub capability cards, remaining entitlement copy from `featureHubEntitlementRemainingCopy` (when non-empty) MUST be shown as small text on the trailing side of the title row (before any chevron), and MUST NOT be the primary presentation via the former entitlement `metaLines` slot. Title text, mock sample text, entitlement small text, and Hub body prompts (including unlock heartbeat and enter hints) MUST use the card’s feature accent (not neutral onGlass / theme primary alone). Feeding eligibility progress shown on the Hub feeding card MUST also emphasize using that card’s feature accent. Hub 卡剩余时效 **必须** 在标题右侧小字；卡内文案与喂养资格进度 **必须** 跟功能色。

#### Scenario: Remaining days by title

- **WHEN** an unlocked Hub card has non-empty entitlement remaining copy
- **THEN** that copy MUST appear as small text beside the title
- **AND** MUST NOT rely on the old below-blurb entitlement meta line as the sole placement

#### Scenario: In-card copy tinted

- **WHEN** a Hub capability card is rendered with a resolved feature accent
- **THEN** title, mock sample, entitlement small text, and body prompts MUST use that accent
- **AND** feeding eligibility progress on the feeding card MUST use that accent for its emphasis colors

### Requirement: Feeding and growth workspace in-card copy SHALL use feature accent

On the feeding-analysis workspace and the growth-trajectory workspace, primary in-content copy that describes the capability or guides the user (card/module title on the feeding glass card, product blurb / intro panel text, muted loading or empty prompts, unlock prompts, and growth session prompt / thinking / muted states) MUST use the corresponding catalog feature accent from `resolveFeatureColor` (care-alert for feeding, growth for growth). Text on light tinted panels MUST use a deepened accent (full accent or slightly darkened), not a washed-out high-alpha tint alone. Secondary lines MAY use reduced alpha of the same accent. Glass shell recipe, page background gradient structure, navigation, and business flows MUST remain unchanged by this requirement. 喂养 / 成长工作台页内引导与状态文案 **必须** 跟对应功能色；浅底正文 **必须** 加深可读；**不得** 借此改壳配方或业务流。

#### Scenario: Feeding workspace title and muted use care-alert accent

- **WHEN** the feeding analysis workspace is shown with a resolved care-alert feature accent
- **THEN** the in-card title and muted / unlock prompt copy MUST use that accent (deepened where on a light panel)
- **AND** MUST NOT rely solely on neutral `onGlass` / theme primary for those lines

#### Scenario: Feeding blurb uses accent tint text

- **WHEN** the feeding workspace intro blurb panel is shown
- **THEN** its body text color MUST use the care-alert feature accent (deepened as needed for contrast)

#### Scenario: Growth workspace copy uses growth accent

- **WHEN** the growth trajectory workspace is shown with a resolved growth feature accent
- **THEN** intro blurb text and muted / thinking / question prompt copy MUST use that accent (deepened where on a light panel)
- **AND** page gradient / AppBar layout structure MUST remain as before this requirement

### Requirement: Feeding workspace chrome SHALL match growth flat shell

The feeding analysis workspace MUST NOT wrap its primary content in a glass capability card (`panelGlassGradient` / equivalent blurred bordered card). The workspace MUST use a page background that gradients from `pageBg` (or equivalent shell page color) toward a tint of the care-alert feature accent, with a transparent AppBar over that gradient (`extendBodyBehindAppBar` or equivalent). Body content MUST be a flat vertical stack: intro blurb then eligibility / unlock / thinking / list body—without a duplicate in-body title row that repeats the AppBar title. Result list rows MAY use dividers but MUST NOT reintroduce a surrounding glass card. 喂养工作台 **必须** 无玻璃能力卡外壳，**必须** 采用页底功能色渐变 + 透明 AppBar，**必须** 平铺 blurb + body；列表 **不得** 再包回玻璃卡。

#### Scenario: No glass card on feeding workspace

- **WHEN** the feeding analysis workspace is shown
- **THEN** primary content MUST NOT be enclosed in a glass capability card shell
- **AND** the page MUST show a feature-accent-tinted vertical gradient background

#### Scenario: Flat blurb then body

- **WHEN** the feeding workspace renders its main scroll content
- **THEN** the intro blurb MUST appear above the body region without an in-body duplicate module title row

### Requirement: Unqualified feeding hub card SHALL confirm before navigating to feeding
When feeding eligibility is not qualified, tapping the AI Hub「喂养记录分析」card SHALL show a confirm dialog explaining the need to record feeding; only after the user confirms SHALL the client navigate to the home feeding page. It MUST NOT jump immediately on tap. 未达标点击喂养分析卡 **必须** 先弹窗确认，**不得** 直接跳喂养。

#### Scenario: Tap shows dialog
- **WHEN** 喂养未达标用户点击 Hub 喂养记录分析卡
- **THEN** MUST 弹出提示；在用户确认前 MUST NOT `go` 喂养页

#### Scenario: Confirm navigates
- **WHEN** 用户在该弹窗确认前往喂养
- **THEN** 客户端 MUST 进入首页喂养页

#### Scenario: Cancel stays
- **WHEN** 用户取消弹窗
- **THEN** MUST 留在 AI 分析 Hub

### Requirement: Locked capability dialog SHALL introduce feature and pay without invite field
When care is feeding-qualified but locked, or growth is locked, the unlock dialog SHALL show a normal feature introduction **without** an invite-code text field. The primary button MUST display the payment amount and start payment on tap. A secondary action「其它方式开通」MUST navigate to `/features/unlock`. 未开通弹窗 **必须** 为功能介绍+标价支付，**不得** 含邀请输入框；其它方式进开通中心。

#### Scenario: Care locked dialog
- **WHEN** 喂养已达标且 care 未开通，用户点击 Hub 喂养卡或等价开通入口
- **THEN** 弹窗 MUST 无邀请输入框；主按钮 MUST 含支付金额并可拉起支付；「其它方式开通」MUST 进入 `/features/unlock`

#### Scenario: Growth locked dialog
- **WHEN** growth 未开通，用户点击 Hub 成长卡或详情内开通 CTA
- **THEN** 行为 MUST 与上条同构（功能介绍、标价支付、其它方式进开通中心）

### Requirement: Feeding analysis CTA SHALL sit below body content centered
On the feeding analysis detail screen, the「AI智能分析」control and its explanatory caption SHALL be placed below the main body content and horizontally centered, not in the AppBar trailing actions. 喂养分析详情的分析按钮与说明 **必须** 在正文下方横向居中。

#### Scenario: Layout
- **WHEN** 用户打开喂养记录分析详情且具备可分析条件（已开通或 soft trial 等）
- **THEN**「AI智能分析」与说明文案 MUST 出现在正文下方居中区域，MUST NOT 作为 AppBar 右上角主入口

### Requirement: Feeding and growth workspaces SHALL place primary CTA below body with shared usage copy

On both the feeding-analysis workspace and the growth-trajectory workspace, the primary analyze/predict control（「AI智能分析」/「轨迹预测」/「重新预测」）SHALL be rendered below the main body content and horizontally centered, and MUST NOT live in the AppBar trailing actions. Directly under that control, when the user can use the capability, the client MUST show usage copy in the form `今日已用 {used}/{limit} 次` (or equivalent with the same numbers). 喂养与成长工作台主 CTA **必须** 在正文下方居中，**不得** 放在 AppBar；可使用时 CTA 下 **必须** 展示「今日已用 x/y 次」。

#### Scenario: 成长 CTA 在正文下

- **WHEN** 用户打开已开通的成长轨迹工作台且未在 streaming/asking
- **THEN** AppBar MUST NOT 展示轨迹预测/重新预测按钮
- **AND** 正文下方 MUST 展示该按钮及「今日已用 x/y 次」

#### Scenario: 喂养用量为服务端已用/上限

- **WHEN** 喂养工作台已拿到 care-alert daily（或等价）返回的 `usedToday` 与 `dailyLimit`
- **THEN** CTA 下方 MUST 展示「今日已用 {usedToday}/{dailyLimit} 次」
- **AND** MUST NOT 仅展示不含已用次数的「每日最多 N 次」固定句作为唯一用量提示

#### Scenario: 思考/提问中隐藏主 CTA

- **WHEN** 成长回合 streaming 或 asking，或喂养分析思考流进行中
- **THEN** 正文下主 CTA MUST 隐藏或不可再点并发第二轮（与防重入一致）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ai-chat-data-consent -->

### Requirement: 未同意不得发起 AI 对话

The client MUST NOT invoke `sendCommand` (or equivalent chat submit to `/device/history/api/chat`) until the user has accepted AI chat data processing disclosure. 在用户未完成 AI 对话数据知情同意前，客户端**不得**调用 `sendCommand` 或等价的聊天提交接口。

#### Scenario: 未同意时文字提交被拦截

- **WHEN** 本地尚未记录 AI 对话数据同意，且用户在首页文字输入模式提交非空文本
- **THEN** 系统必须展示知情同意弹窗，且**不得**发起 `sendCommand`

#### Scenario: 未同意时语音松手不发送

- **WHEN** 本地尚未记录 AI 对话数据同意，且用户完成一次按住说话流程
- **THEN** 系统必须在按住阶段拦截，**不得**进入录音/`startSession`，因而**不得**在松手后调用 `sendCommand`

### Requirement: 未同意时重复展示告知弹窗

The system MUST show the AI chat data disclosure dialog on every voice-orb press-and-hold attempt and on every text submit attempt until consent is stored. 在未持久化同意前，系统必须在**每次**按住语音球时、以及**每次**文字提交时展示同一告知弹窗。

#### Scenario: 每次按住语音球均弹窗

- **WHEN** 用户尚未同意，且反复按住主页语音球（含点取消后再次按住）
- **THEN** 每次按住都必须再次展示告知弹窗

#### Scenario: 每次文字提交均弹窗

- **WHEN** 用户尚未同意，且反复提交文字（含点取消后再次提交）
- **THEN** 每次提交都必须再次展示告知弹窗

### Requirement: 同意并继续持久化

The system MUST treat tapping「同意并继续」as informed consent and MUST persist acceptance locally so subsequent voice holds and text submits do not show the dialog again. 用户点击「同意并继续」后，系统必须将同意状态持久化到本地；此后语音按住与文字提交**不得**再展示该弹窗。

#### Scenario: 同意后语音不再弹窗

- **WHEN** 用户曾在告知弹窗中点击「同意并继续」，并再次按住语音球
- **THEN** 系统必须直接进入现有语音门控（登录、WS、麦克风等），**不得**再次展示 AI 对话告知弹窗

#### Scenario: 同意后文字不再弹窗

- **WHEN** 用户曾在告知弹窗中点击「同意并继续」，并再次提交文字
- **THEN** 系统必须直接调用 `sendCommand`，**不得**再次展示 AI 对话告知弹窗

### Requirement: 告知弹窗内容与交互

The disclosure dialog MUST state that user input and recent feeding data will be sent to third-party AI services for analysis and reply; it MUST NOT include a privacy-policy link or a separate checkbox row. 告知弹窗必须说明：用户输入内容及近期喂养记录将发送至第三方 AI 服务用于分析与回复；**不得**包含「查看隐私政策」类入口；**不得**包含独立勾选框行；点击「同意并继续」即视为知悉并同意。

#### Scenario: 弹窗文案与按钮

- **WHEN** 系统展示 AI 对话数据告知弹窗
- **THEN** 弹窗必须包含标题「使用 AI 对话前请知悉」、正文说明输入与近期喂养数据将发送至第三方 AI、以及「取消」与「同意并继续」两个操作；**不得**出现勾选框或隐私政策按钮

#### Scenario: 取消中止当前操作

- **WHEN** 用户在告知弹窗中点击「取消」
- **THEN** 系统必须中止当前语音按住或文字提交流程，且**不得**写入同意状态，**不得**调用 `sendCommand`

### Requirement: 不区分语音识别引擎

The disclosure MUST NOT vary copy or consent flow based on cloud ASR versus system STT. 告知文案与同意流程**不得**因云端 ASR 与 iOS 系统识别等引擎差异而分支。

#### Scenario: 切换语音识别引擎后同意门不变

- **WHEN** 用户在设置中心切换语音识别方式后尚未同意 AI 对话数据 processing
- **THEN** 按住语音球时展示的告知弹窗必须与默认引擎下完全一致

### Requirement: 不提供设置中心撤回

The system MUST NOT expose a settings entry to revoke AI chat data consent. 系统**不得**在设置中心提供撤回 AI 对话数据同意的入口。

#### Scenario: 设置中心无撤回项

- **WHEN** 用户打开设置中心
- **THEN** 界面中**不得**出现用于撤回 AI 对话数据同意的开关或菜单项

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

<!-- migrated-from: ai-generated-content-mark -->

### Requirement: Client SHALL append a fixed red （AI 生成） mark into displayed AI prose

The client MUST label final AI-generated prose by appending the exact literal `（AI 生成）` to the **display** text or Markdown string passed to the renderer (MUST NOT persist that suffix as the sole write-back to server-stored content for this requirement). The visible mark MUST use a fixed red color and smaller type than the surrounding body, and MUST appear in the same text/Markdown flow rather than as a detached overlay or trailing-only chrome widget outside that flow. 客户端 MUST 在传给渲染器的展示文案/Markdown 末尾追加字面量「（AI 生成）」；MUST NOT 仅为此将后缀写回服务端存储；MUST 为固定红色小字且处于同一文案流；MUST NOT 仅用脱离文案流的悬浮/外挂控件作为唯一标识。

#### Scenario: Literal and style

- **WHEN** the compliance mark is shown
- **THEN** its visible text MUST be exactly `（AI 生成）`
- **AND** it MUST render in a fixed red color at a smaller font size than body prose

#### Scenario: In-flow not overlay-only

- **WHEN** feeding summaries, care-alert detail prose, or growth final Markdown is shown
- **THEN** the mark MUST be part of the displayed text/Markdown flow
- **AND** MUST NOT rely solely on a detached top-trailing chip or a separate label widget outside that flow

#### Scenario: Idempotent append

- **WHEN** the display string already ends with `（AI 生成）`
- **THEN** the client MUST NOT append a second copy of the mark

### Requirement: Feeding-analysis result summaries SHALL end with （AI 生成）

On the feeding-analysis workspace, each non-empty result summary row MUST show `（AI 生成）` at the end of that summary’s displayed copy in fixed red small type (e.g. via rich text). Empty prompts, unlock copy, and streaming thinking MUST NOT receive the mark. 喂养分析每条非空摘要展示末尾 MUST 为红色小字「（AI 生成）」；空态/开通/思考 MUST NOT 加标。

#### Scenario: Each summary row marked

- **WHEN** the feeding-analysis workspace shows one or more result summary rows
- **THEN** each summary’s displayed copy MUST end with `（AI 生成）` in fixed red small type

### Requirement: Care-alert detail SHALL mark summary and Markdown detail flow

On care-alert detail from feeding analysis, the event summary MUST end with displayed `（AI 生成）` in fixed red small type. When reason Markdown detail lines are shown, the client MUST append `（AI 生成）` to the Markdown display source for the detail flow such that the mark appears once at the end of that Markdown content (MUST NOT require embedding the mark into every individual detail line source unnecessarily). 详情摘要 MUST 以红色小字「（AI 生成）」结尾；有原因 Markdown 时 MUST 在该 Markdown 展示流末尾出现一次该标。

#### Scenario: Detail summary marked

- **WHEN** care-alert detail shows a summary line
- **THEN** the summary display MUST end with `（AI 生成）` in fixed red small type

#### Scenario: Detail Markdown ends with mark once

- **WHEN** care-alert detail shows reason Markdown content
- **THEN** the Markdown display data MUST include a single trailing `（AI 生成）` for that detail flow
- **AND** the rendered mark MUST use fixed red small type

### Requirement: Growth-trajectory final Markdown SHALL append （AI 生成） to display source

On the growth-trajectory workspace, when final `resultMarkdown` is shown, the client MUST append `（AI 生成）` to the Markdown string passed to the renderer (not as a separate chrome-only label below the body). The rendered mark MUST use fixed red small type. Streaming thinking and empty prompts MUST NOT receive the mark. 成长轨迹终态展示 MUST 在传入渲染器的 Markdown 末尾含「（AI 生成）」并以固定红小字渲染；MUST NOT 仅靠正文外独立标签；思考/空态 MUST NOT 加标。

#### Scenario: Growth Markdown display ends with mark

- **WHEN** the growth-trajectory workspace shows a final Markdown result
- **THEN** the Markdown data given to the renderer MUST end with `（AI 生成）`
- **AND** that mark MUST render in fixed red small type

### Requirement: Hub mock samples MUST NOT use the compliance mark as their badge

The Hub mock preview badge（「模拟内容 · …」）MUST remain distinct from `（AI 生成）`. This change MUST NOT replace the mock badge with the compliance mark. Hub 模拟样张 MUST 与合规「（AI 生成）」区分；MUST NOT 用合规标替换模拟角标。

#### Scenario: Hub mock unchanged

- **WHEN** the AI analysis Hub shows a mock sample panel
- **THEN** the client MUST keep the existing simulated-content badge semantics
- **AND** MUST NOT require `（AI 生成）` on that mock panel for this capability
---
---

<!-- migrated-from: care-alert-detail-chrome -->

### Requirement: Care-alert detail SHALL use feeding-analysis feature accent

The care-alert（值得留意）detail screen SHALL use the care-alert / feeding-analysis feature accent from `resolveFeatureColor` (or equivalent catalog accent) for primary chrome and emphasis text, and MUST NOT rely solely on the app theme `ColorScheme.primary` / shell tokens for those accents. 值得留意详情 **必须** 跟随喂养分析功能色，**不得** 仅用 App 主题主色充当强调。

#### Scenario: 详情强调色跟功能色

- **WHEN** 用户从喂养列表打开值得留意详情
- **THEN** 标题区/摘要/玻璃描边等强调色 MUST 与喂养分析功能色一致（可加深以保证浅底可读）

### Requirement: Care-alert detail SHALL hide ignore and follow-up actions

The care-alert detail screen MUST NOT present「忽略」or「追问」controls while smart follow-up UX is not product-ready. Related local/API helpers MAY remain in code but MUST NOT be reachable from this screen’s primary UI. 详情 **不得** 展示忽略/追问入口。

#### Scenario: 无底栏双按钮

- **WHEN** 用户打开值得留意详情
- **THEN** 界面 MUST NOT 显示「忽略」与「追问」按钮
- **AND** MUST 仍可展示原因与说明正文
---
---
---
---
---
---
---
---
---

<!-- migrated-from: care-alert-thinking-stream -->

### Requirement: Care-alert generate path SHALL expose SSE thinking then final items

The system SHALL provide a streamed care-alert generate path (device API via Go proxying Python) that emits thinking deltas compatible with the shared `\r` stage-clear rules and a terminal payload containing the daily `items` plus `usedToday`/`dailyLimit` (or equivalent). The client MUST use this path for manual「AI智能分析」when implementing streaming UX. Day-limit, single-flight, and cache write semantics MUST remain consistent with the existing blocking daily generate. 系统 **必须** 提供 care-alert 生成 SSE：思考增量 + 终态 items/用量；手动分析走此路径；日限/单飞/缓存语义与现网一致。

#### Scenario: 思考后出列表

- **WHEN** 已开通用户触发强制日分析且未触日限
- **THEN** 流 MUST 先推送至少一条 thinking（编排或 LLM）
- **AND** 结束前 MUST 推送含 items 的终态事件（可空列表）
- **AND** Go MUST 按既有规则写入/更新日缓存

#### Scenario: 日限仍业务错误

- **WHEN** 用户已达 care-alert 日限仍请求强制生成
- **THEN** 系统 MUST 以既有业务错误（或 SSE error 事件）拒绝
- **AND** MUST NOT 伪造 items

#### Scenario: 拉取缓存可不走思考流

- **WHEN** 客户端仅拉取当日已缓存结果且不 force 生成
- **THEN** MAY 继续使用非流式 daily GET
- **AND** MUST NOT 无故消耗日额度
---
---
---
---
---
---
---
---
---

<!-- migrated-from: chat-streaming -->

### Requirement: sendCommand uses SSE streaming
Flutter 端 `sendCommand()` SHALL 建立 SSE 连接到 `POST /device/history/api/chat/stream`，并以 `Stream<String>` 形式按事件顺序产出 thinking / answer 增量文本。

#### Scenario: sendCommand returns streaming text
- **WHEN** Flutter 调用 `sendCommand(text)`
- **THEN** 方法 SHALL 立即返回 `Stream<String>`
- **AND** 订阅后 SHALL 向 `/device/history/api/chat/stream` 发起 POST 请求（body 含 `deviceNo`、`transcript`）
- **AND** 请求头 SHALL 包含 `Accept: text/event-stream`、`Content-Type: application/json`、`Authorization: Bearer <token>`

#### Scenario: SSE thinking events yield text
- **WHEN** SSE 流收到 `event: thinking` 帧
- **THEN** SHALL 将该帧的 `data:` 内容作为字符串 yield 到 Stream

#### Scenario: SSE answer events yield text
- **WHEN** SSE 流收到 `event: answer` 帧
- **THEN** SHALL 将该帧的 `data:` 内容作为字符串 yield 到 Stream

#### Scenario: SSE [DONE] terminates stream
- **WHEN** SSE 流收到 `data: [DONE]`
- **THEN** SHALL 正常关闭 Stream（done）
- **AND** SHALL 关闭 `http.Client` 连接

#### Scenario: HTTP non-200 throws
- **WHEN** SSE 请求返回 HTTP 状态码非 200
- **THEN** SHALL 关闭 `http.Client`
- **AND** SHALL 以异常结束 Stream

### Requirement: sendCommand preserves preconditions
`sendCommand()` SHALL 保留同步版本的全部前置条件检查（deviceNo 非空、WS ready、文本非空）。

#### Scenario: deviceNo missing returns empty stream
- **WHEN** `deviceNo` 为 null 或空字符串
- **THEN** SHALL 返回空 Stream（立即 done）
- **AND** SHALL Toast 提示「请先绑定宝宝信息」

#### Scenario: WS not ready returns empty stream
- **WHEN** `isHistoryWebSocketReady` 为 false
- **THEN** SHALL 返回空 Stream（立即 done）

#### Scenario: empty text returns empty stream
- **WHEN** 输入文本 trim 后为空
- **THEN** SHALL 返回空 Stream（立即 done）

### Requirement: UI shows thinking before answer
HomeScreen SHALL 新增 `_chatThinking` 状态，`_voiceStripText` getter 优先展示 thinking（answer 首帧到达后切换展示 answer）。

#### Scenario: thinking displayed first
- **WHEN** 流式对话进行中且仅收到 thinking 事件
- **THEN** `_voiceStripText` SHALL 返回 thinking 累积文本
- **AND** 消息条 SHALL 实时展示 thinking 增量

#### Scenario: answer replaces thinking
- **WHEN** 收到首个 answer 增量
- **THEN** `_chatThinking` SHALL 被清空
- **AND** `_voiceStripText` SHALL 返回 answer 累积文本（优先于 thinking）
- **AND** 消息条 SHALL 切换展示 answer 内容

#### Scenario: answer accumulates incrementally
- **WHEN** 持续收到 answer 增量
- **THEN** `_chatReply` SHALL 累积追加所有 answer 增量
- **AND** 消息条 SHALL 实时展示 answer 全文

#### Scenario: stream error preserves partial content
- **WHEN** 流式过程中发生错误
- **THEN** SHALL 保留已收到的 answer（优先）或 thinking 文本
- **AND** 消息条 SHALL 展示已收到的部分内容（不清空）

### Requirement: stream subscription lifecycle managed
HomeScreen SHALL 正确管理 `sendCommand()` 返回的 Stream 订阅，避免并发发送与内存泄漏。

#### Scenario: new request cancels previous subscription
- **WHEN** 用户发起新的发送请求（语音松手或文字回车）
- **THEN** SHALL `cancel()` 上一个 `StreamSubscription`
- **AND** SHALL 清空 `_chatThinking` 与 `_chatReply`

#### Scenario: dispose cancels subscription
- **WHEN** HomeScreen `dispose()` 被调用
- **THEN** SHALL `cancel()` 当前活跃的 `StreamSubscription`（若存在）

### Requirement: sync chat API unchanged
同步接口 `POST /device/history/api/chat` 与 `fetchWidgetFeedingTip()` SHALL 保持完全不变。

#### Scenario: fetchWidgetFeedingTip still uses sync API
- **WHEN** `fetchWidgetFeedingTip()` 被调用
- **THEN** SHALL 继续调用同步接口 `POST /device/history/api/chat`
- **AND** 行为 SHALL 与变更前完全一致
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

<!-- migrated-from: companion-answer-chrome -->

### Requirement: Companion answers MUST NOT show thumbs feedback controls

After a successful companion assistant answer, the client MUST NOT render thumbs-up or thumbs-down feedback controls, and MUST NOT call the clinic feedback API from the companion UI. 陪伴成功回答后 **不得** 展示赞/踩，**不得** 从陪伴 UI 调用 clinic feedback 接口。

#### Scenario: 答后无赞踩

- **WHEN** 助手轮次 `answer_done` 且 answer 非空
- **THEN** 该助手行 MUST NOT 渲染赞或踩按钮

### Requirement: Home tip panel MUST NOT show thumbs feedback controls

The home tip panel MUST NOT render thumbs-up or thumbs-down controls and MUST NOT submit tip feedback from that panel. 首页小贴士面板 **不得** 展示赞/踩，**不得** 从该面板提交 tip feedback。

#### Scenario: 小贴士无赞踩

- **WHEN** tip 处于 `done` 且有可展示内容
- **THEN** 面板 MUST NOT 渲染赞或踩按钮
- **AND** 关闭按钮与整卡进陪伴行为 MAY 保持不变

### Requirement: Companion MUST hide thinking when answer is present

When an assistant chat item has a non-empty `answer`, the client MUST NOT render the thinking block for that item, including items restored from local cache or `session_sync`. While streaming with non-empty thinking and still-empty answer, the client MAY render thinking. 助手项存在非空 `answer` 时 **不得** 渲染 thinking（含历史）；仅 thinking 流式且尚无 answer 时 MAY 展示 thinking。

#### Scenario: 答后不画 thinking

- **WHEN** 助手项 `answer` 非空且 `thinking` 非空
- **THEN** UI MUST NOT 构建 thinking 组件

#### Scenario: 历史 hydrate 亦不画

- **WHEN** 从本地 store 恢复的轮次同时含 thinking 与 answer
- **THEN** UI MUST 仅展示 answer（及弱提示等），MUST NOT 展示 thinking

#### Scenario: 流式仅 thinking 仍可见

- **WHEN** 进行中轮次已有 thinking 且 answer 仍为空
- **THEN** UI MAY 展示 thinking 流式内容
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

<!-- migrated-from: companion-assistant-copy-overlay -->

### Requirement: Companion conversation bubbles remain visible

The companion chat UI SHALL render user and assistant message bubbles normally. The client MUST NOT disable clipping on glass panels that use `BackdropFilter` in a way that breaks list layout or painting (e.g. `Clip.none` around `BackdropFilter`).

树洞消息列表必须正常展示用户与助手气泡；不得对带 `BackdropFilter` 的玻璃使用会导致列表布局/绘制异常的裁剪关闭（如 `Clip.none`）。

#### Scenario: Bubbles visible after open companion

- **WHEN** 用户打开树洞且会话中有用户与助手消息
- **THEN** 两类气泡均可见且可滚动浏览

### Requirement: Companion assistant long-press shows copy action above content

The companion chat UI SHALL, on a long-press of a completed assistant answer bubble (including tip-injected assistant content), present a **「复制」** control above the pressed/selected region. Activating **「复制」** MUST write copyable text to the system clipboard. When a reliable selected fragment is unavailable, the client MUST fall back to copying the full assistant answer body.

用户长按已完成助手答复（含 tip 注入）时，必须在内容上方展示「复制」；点击后必须写入剪贴板。若无法可靠取得选中片段，则必须回退为复制该条助手完整正文。

#### Scenario: Long-press shows copy button

- **WHEN** 用户长按一条已完成的助手答复气泡
- **THEN** 在内容上方出现「复制」控件

#### Scenario: Copy writes clipboard

- **WHEN** 用户点击该「复制」控件
- **THEN** 系统剪贴板含选中片段或该条完整助手正文，并关闭该控件（或等价不再遮挡）

#### Scenario: Home tip stays non-selectable

- **WHEN** 用户在首页 tip 面板上操作
- **THEN** tip 正文保持不可选，行为不因本变更改变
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

<!-- migrated-from: companion-assistant-selection-copy -->

### Requirement: Companion assistant selection persists after long-press

The companion chat UI SHALL allow a completed assistant answer bubble (including tip-injected assistant content) to establish a stable text selection after a long-press gesture ends, such that selection handles or an equivalent platform selection affordance can appear. Streaming answers MAY remain non-selectable until streaming completes.

树洞已完成助手答复（含 tip 注入）在长按结束后必须能形成可保持的文本选区（出现手柄或等价平台选区表现）；流式进行中可不要求可选。

#### Scenario: Selection remains after finger up

- **WHEN** 用户在已完成的助手答复上长按并松手
- **THEN** 选区高亮不因松手立即消失，且出现选区手柄或等价选区控件

#### Scenario: Tip-injected assistant uses same path

- **WHEN** 树洞展示 tip 注入的已完成助手气泡
- **THEN** 该气泡的选区行为与普通助手答复一致

### Requirement: Companion assistant selection toolbar copy

When a text selection is active on a companion assistant answer bubble, the client SHALL present a selection toolbar above the selection that includes a **「复制」** action. Activating **「复制」** MUST copy the currently selected text fragment to the system clipboard.

助手答复存在有效文本选区时，必须在选区上方展示含「复制」的工具条；点击「复制」必须把**当前选中片段**写入系统剪贴板。

#### Scenario: Copy selected fragment via toolbar

- **WHEN** 用户在助手答复上已形成文本选区，并点击选区上方工具条的「复制」
- **THEN** 剪贴板内容等于该选中片段（非强制整段气泡）

#### Scenario: Home tip stays non-selectable

- **WHEN** 用户在首页 tip 面板上操作
- **THEN** tip 正文保持不可选，行为不因本变更改变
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

<!-- migrated-from: companion-history-local-only -->

### Requirement: Companion history UI MUST NOT apply session_sync turns

When the clinic WebSocket delivers a `session_sync` frame, the companion chat UI MUST NOT rebuild, clear, or reorder in-memory message items from the frame's `turns` array. The client MAY log the frame for diagnostics. 当 Clinic WS 下发 `session_sync` 时，陪伴聊天 UI **不得** 根据帧内 `turns` 重建、清空或重排内存消息列表；客户端 MAY 记录诊断日志。

#### Scenario: 非空 session_sync 不改列表

- **WHEN** 陪伴页已有本地/内存消息
- **AND** 收到非空 `session_sync.turns`
- **THEN** `_items`（或等价消息列表）MUST 保持不变（相对该帧处理前）
- **AND** MUST NOT 插入因该 sync 产生的截断 divider

#### Scenario: 空 session_sync 不改列表

- **WHEN** 收到 `session_sync` 且 `turns` 为空
- **THEN** 客户端 MUST NOT 因该帧清空或改写消息列表

### Requirement: Companion history display MUST be local-frontend only

The companion history list MUST be populated only from local session store hydration, in-session user sends, live clinic stream frames (deltas/done/error/cancel), tip injection, and explicit clear-history actions. 陪伴历史列表 **必须** 仅由本地会话 hydrate、本会话用户发送、实时 clinic 流式帧、tip 注入与显式清理填充。

#### Scenario: 冷启动只 hydrate 本地

- **WHEN** 用户打开陪伴且内存列表为空
- **AND** 本地 store 有 completed/tip 条目
- **THEN** 客户端 MUST 从本地 store 恢复展示
- **AND** MUST NOT 等待或依赖 `session_sync` 才展示这些条目

#### Scenario: 实时问答仍可用

- **WHEN** 用户发送问题且 WS 返回 `answer_delta` / `answer_done`
- **THEN** 列表 MUST 仍按既有流式规则更新该轮助手气泡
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

<!-- migrated-from: companion-hold-to-talk -->

### Requirement: Companion composer SHALL toggle text and hold-to-talk modes

On non-Web platforms, the smart companion input bar MUST provide a left-side control to switch between text input and hold-to-talk mode. The client MUST persist the last selected mode in a companion-specific store and restore it on next open when the mode remains available. 非 Web 上陪伴输入条左侧 **必须** 可切换文字 / 按住说话，并 **必须** 用陪伴专用存储记忆上次模式。

#### Scenario: 切换到按住说话并记忆

- **WHEN** 用户在 Android/iOS 陪伴页将模式切到按住说话后杀进程再进陪伴页
- **THEN** 输入区 MUST 恢复为按住说话模式（在仍具备语音可用性时）

#### Scenario: 切换回文字

- **WHEN** 用户在按住说话模式下点击左侧键盘/文字入口
- **THEN** 输入区 MUST 显示文字输入框与发送控件

### Requirement: Web companion MUST NOT offer hold-to-talk

On Web, the companion page MUST render text input only and MUST NOT show a control to enter hold-to-talk mode. Web 陪伴页 **必须** 仅文字输入，**不得** 提供按住说话入口。

#### Scenario: Web 无语音切换

- **WHEN** 用户在 Web 打开智能陪伴页
- **THEN** UI MUST NOT 展示切换至按住说话的控件
- **AND** MUST NOT 启动麦克风采集

### Requirement: Hold-to-talk SHALL show floating live transcript above the bar

While the user is holding to speak in companion hold-to-talk mode, the client MUST show a floating transcript surface above the input bar that updates with partial recognition text (or a listening placeholder when partial is empty). 按住说话期间 **必须** 在输入条上方浮动展示实时转写（无 partial 时可为「聆听中」类占位）。

#### Scenario: 按住出现浮动转写

- **WHEN** 用户按住陪伴「按住 说话」且 ASR 产出 partial
- **THEN** 浮动层 MUST 展示该 partial 并随增量更新

### Requirement: Release inside send zone SHALL send transcript as companion question

When the user releases the pointer while not in cancel state and the final transcript is non-empty, the client MUST send that text as a Clinic companion question (same path as typed send) and MUST hide the floating transcript after the user message is shown in the conversation list. 非取消态松手且转写非空时 **必须** 作为陪伴 question 发送，并在列表展示用户句后 **必须** 隐藏浮动转写。

#### Scenario: 松手发送并隐藏浮动条

- **WHEN** 用户按住说话、未进入取消态、松手且转写非空
- **THEN** 客户端 MUST 发送 Clinic question
- **AND** 对话列表 MUST 出现对应用户句
- **AND** 浮动转写 MUST 隐藏

#### Scenario: 空转写不发送

- **WHEN** 用户松手且转写为空且非取消态
- **THEN** 客户端 MUST NOT 发送 question
- **AND** 浮动转写 MUST 隐藏

### Requirement: Slide-up cancel SHALL align with feeding cancel semantics

During an active companion hold, when the pointer moves upward past the cancel threshold, the client MUST enter cancel state with distinct UI copy (e.g.「松开取消」). Release in cancel state MUST end recognition without sending a companion question and MUST hide the floating transcript. Moving back below the threshold before release MUST restore send-on-release state. 按住期间上滑超过取消阈值 **必须** 进入取消态；取消态松手 **必须** 不发送；移回阈值内 **必须** 恢复可发送。

#### Scenario: 上滑后松手取消

- **WHEN** 用户已按住说话并将手指上滑超过取消阈值后松手
- **THEN** 客户端 MUST NOT 发送 Clinic question
- **AND** 浮动转写 MUST 隐藏

#### Scenario: 上滑后下移恢复发送

- **WHEN** 用户进入取消态后仍按住并下移回发送区再松手，且转写非空
- **THEN** 客户端 MUST 按发送路径提交转写

#### Scenario: 取消态可见反馈

- **WHEN** 用户处于按住流程且指针在取消区
- **THEN** 按住条文案 MUST 表明松手将取消（不得仍仅显示「松开发送」）

### Requirement: Companion hold-to-talk MUST NOT use the feeding voice orb as primary control

The companion hold-to-talk UI MUST use the composer bar hold target and MUST NOT present the feeding-home large voice orb as the primary hold control. 陪伴按住说话 **必须** 使用输入条热区，**不得** 以喂养页大语音球作为主控。

#### Scenario: 无语音球主控

- **WHEN** 用户处于陪伴按住说话模式
- **THEN** UI MUST NOT 渲染喂养页同款大圆形语音球作为主输入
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

<!-- migrated-from: companion-message-time -->

### Requirement: Companion messages MUST show a local timestamp above the bubble when known

When a companion chat item is a user message, assistant message, or tip-sourced assistant message and has a known local timestamp, the client MUST render that time as small secondary text above the message bubble. Divider items MUST NOT show a timestamp. 陪伴列表中用户消息、助手消息或 tip 源助手消息在已知本地时间戳时，客户端 **必须** 在气泡上方以次要小字展示该时间；截断 divider **不得** 展示时间。

#### Scenario: 新发送用户消息显示时间

- **WHEN** 用户成功发出一条陪伴消息
- **THEN** 该用户气泡上方 MUST 显示本地格式化时间小字

#### Scenario: tip 注入显示时间

- **WHEN** 未消费 tip 被注入为助手气泡
- **THEN** 该 tip 气泡上方 MUST 显示注入时刻的本地格式化时间

#### Scenario: divider 无时间

- **WHEN** 列表项为截断 divider
- **THEN** MUST NOT 在该项上方展示时间小字

### Requirement: Companion timestamp format MUST distinguish same-day and other-day

For a message with a known timestamp, the client MUST format same-calendar-day times as `HH:mm` and other-day times with a date component (e.g. `M月d日 HH:mm`) in the device local timezone. 已知时间戳时，客户端 **必须** 对同一日历日格式化为 `HH:mm`，对非当日带日期成分（如 `M月d日 HH:mm`），时区为设备本地。

#### Scenario: 当日仅时分

- **WHEN** 消息 `at` 为今天本地 15:08
- **THEN** 展示 MUST 为 `15:08`（或等价补零时分），MUST NOT 强制带日期

### Requirement: Companion timestamps MUST persist in local session store

Completed turns and tip entries persisted in the local clinic session store MUST retain timestamps when known so that cold start hydration can restore them on chat items. 本地 clinic 会话中已完成轮次与 tip 条目在已知时间时 **必须** 持久化时间戳，冷启动 hydrate **必须** 能还原到聊天气泡。

#### Scenario: 杀进程后仍见时间

- **WHEN** 用户发送消息或注入 tip 后进程被杀再进入陪伴
- **AND** 本地 store 含对应 `at`
- **THEN** 还原的气泡上方 MUST 仍显示该时间

#### Scenario: 旧数据无 at

- **WHEN** 本地条目无时间字段（升级前数据）
- **THEN** 客户端 MUST NOT 伪造时间；MAY 省略时间小字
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

<!-- migrated-from: companion-soft-neumorphism -->

### Requirement: Companion soft neumorphism surfaces

The companion (树洞) chat UI SHALL present message bubbles and the compose bar using **柔和拟态 (soft neumorphism)**: near-solid fills derived from the active theme seed and soft dual shadows, without glass morphism (`BackdropFilter` / frosted glass panels) on those surfaces. Assistant message rows MUST NOT show an avatar; only bubble styling changes.

树洞消息气泡与输入栏必须使用柔和拟态（由当前主题 seed 衍生的近实心填色 + 柔和双阴影），不得在这些表面使用玻璃拟态。助手消息不得展示头像，仅调整气泡样式。

#### Scenario: Bubbles use soft neumorphism not glass

- **WHEN** 用户打开树洞并查看助手与用户气泡
- **THEN** 气泡为柔和拟态外观，且看不到玻璃磨砂模糊效果

#### Scenario: Compose bar matches soft neumorphism

- **WHEN** 用户查看树洞底部输入区
- **THEN** 输入容器为柔和拟态风格，且不使用玻璃拟态面板

#### Scenario: Theme seed changes soft-chat colors

- **WHEN** 用户切换应用主题 seed / 预设后进入树洞
- **THEN** 页底与气泡填色随主题变化（非写死单一粉色）

#### Scenario: Assistant has no avatar

- **WHEN** 展示助手气泡
- **THEN** 助手侧不显示圆形头像，仅展示气泡内容

### Requirement: Companion copy control centered above bubble

When the user long-presses a completed assistant answer bubble to show the **「复制」** action, the client SHALL position that control horizontally centered above that bubble card, and MUST NOT place it at the finger press coordinates.

用户长按已完成助手答复唤出「复制」时，该控件必须水平居中固定在该气泡卡片上方，不得跟随手指按压坐标定位。

#### Scenario: Copy button above card center

- **WHEN** 用户长按一条助手答复气泡
- **THEN** 「复制」出现在该气泡顶部上方，并相对气泡水平居中

#### Scenario: Copy still writes clipboard

- **WHEN** 用户点击该「复制」
- **THEN** 剪贴板写入可复制文本（整段助手正文或既有约定内容），并关闭该控件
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

<!-- migrated-from: companion-stop-restore-input -->

### Requirement: User stop MUST cancel the clinic turn and restore the question for editing

When the user taps Stop during companion clinic thinking or answer streaming (including the empty waiting shell), the client MUST send the existing Clinic WebSocket `cancel` for the active `turnId`. After a matching `turn_cancelled` with `reason=cancelled` for a user-initiated stop, the client MUST remove that turn’s user bubble and assistant thinking/streaming bubble, MUST put the original question text back into the text input, and MUST switch to keyboard/text input mode (and SHOULD focus the input). 用户在陪伴 clinic 空等待壳、思考或流式回答中点停止时，客户端 **必须** 对当前 `turnId` 发送既有 WS `cancel`；在匹配的用户发起停止对应的 `turn_cancelled` 且 `reason=cancelled` 后，**必须**删除该轮用户气泡与助手思考/流式气泡，**必须**将原问题写回文字输入框，**必须**切换为键盘/文字输入模式（并应聚焦输入框）。

#### Scenario: 停止后气泡消失且问题回填

- **WHEN** 用户已发送陪伴 clinic 问题且处于空等待、思考或流式回答
- **AND** 用户点击 Stop，客户端已 `sendCancel`
- **AND** 收到 `turn_cancelled` 且 `reason=cancelled`、`turnId` 匹配该次停止
- **THEN** 列表中该轮用户气泡与助手气泡 MUST 均不可见
- **AND** 输入框文本 MUST 等于停止前该轮问题原文（trim 语义与发送前一致）
- **AND** 输入模式 MUST 为文字/键盘（非按住说话）

#### Scenario: 停止仍发送既有 cancel

- **WHEN** 用户点击 Stop 且存在非空 active `turnId`
- **THEN** 客户端 MUST 调用与现网等价的 `ClinicWsClient.sendCancel(turnId)`（JSON `type: cancel`）
- **AND** MUST NOT 依赖 Go 侧新增字段回传问题文本

### Requirement: Stop control MUST live on the in-progress assistant shell

While a companion clinic turn is in progress, the client MUST show a Stop control at the bottom-right of the in-progress assistant shell (in layout flow below the body text, right-aligned), and MUST NOT replace the compose-bar Send button with Stop. The Stop control MUST NOT overlay or obscure the shell body text, and MUST NOT reserve a fixed empty bottom padding solely for stacking. The in-progress shell MUST appear for empty waiting (before the first thinking content), during thinking streaming, and during answer streaming, and MUST expose Stop in each of those phases. 陪伴 clinic 轮次进行中时，客户端 **必须** 在进行中助手壳右下角展示 Stop（正文下方布局流右对齐），**不得**再用 Stop 替换输入栏 Send；Stop **不得**叠挡正文，**不得**仅为叠放而预留固定空底距。进行中壳 **必须** 覆盖空等待、思考流式与回答流式，且上述阶段 **必须** 均可点 Stop。

#### Scenario: 输入栏不出现 Stop

- **WHEN** 陪伴页存在进行中 clinic turn
- **THEN** 输入栏 MUST 显示 Send（可为禁用态）而非 Stop 图标按钮
- **AND** Stop MUST 出现在进行中助手壳右下角（正文下方）

#### Scenario: Stop 不挡正文

- **WHEN** 进行中助手壳展示 Stop
- **THEN** 壳内正文 MUST 完整可见（Stop 不得覆盖末行文字）
- **AND** 壳高度 MAY 因 Stop 行自然增高（非固定 40px 底洞）

#### Scenario: 空等待壳即可停止

- **WHEN** 用户已发送问题且助手项已入列，但尚未收到非空 `thinking` / `answer`
- **THEN** 客户端 MUST 绘制进行中助手壳（空等待）
- **AND** 该壳右下角 MUST 提供 Stop（若尚无 `turnId`，行为遵循既有 `_stopStreaming`：无 id 则不发送 cancel）

#### Scenario: 回答流式仍可停止

- **WHEN** 进行中助手已开始展示非空 `answer` 流式内容
- **THEN** 进行中助手壳右下角 MUST 仍提供 Stop
- **AND** 点击后 MUST 走与思考阶段相同的 `sendCancel` / stop-restore 路径

### Requirement: Stop confirmation MUST use the unified app toast

When the client shows a user-visible「已停止」confirmation after a cancelled clinic turn, it MUST use `showAppToast` and MUST NOT use a bare Material `SnackBar` via `ScaffoldMessenger.showSnackBar` for that message. 客户端展示「已停止」确认时 **必须** 使用 `showAppToast`，**不得**对该文案使用裸 `ScaffoldMessenger.showSnackBar`。

#### Scenario: 停止后用统一 toast

- **WHEN** 收到匹配的用户 Stop 对应 `turn_cancelled` 且 `reason=cancelled`（含已回填或仅清助手）
- **AND** 客户端决定提示「已停止」
- **THEN** 客户端 MUST 调用 `showAppToast('已停止')`（或等价统一 toast 入口）
- **AND** MUST NOT 弹出默认底栏 SnackBar 样式作为该提示

### Requirement: In-progress compose MUST allow editing but block new sends

While a companion clinic turn is in progress, the text field MUST remain editable, the Send control (including keyboard submit) MUST be disabled, and voice / hold-to-talk paths MUST NOT send a new clinic question. 陪伴 clinic 轮次进行中时，文字输入框 **必须** 仍可编辑；Send（含键盘提交）**必须** 禁用；语音/按住说话路径 **不得** 发送新的 clinic 问题。

#### Scenario: 进行中 Send 灰色不可点

- **WHEN** 存在进行中 clinic turn 且输入模式为文字
- **THEN** Send 按钮 MUST 为禁用（不可触发 `_send`）
- **AND** 键盘发送动作 MUST NOT 触发新 question

#### Scenario: 进行中语音不可发

- **WHEN** 存在进行中 clinic turn 且输入模式为按住说话（非 Web）
- **THEN** 松手/结束采集 MUST NOT 调用会发送 clinic question 的路径
- **AND** MAY 提示用户或保持按住 UI 不可完成发送（实现择一，但 MUST NOT 发出新问）

#### Scenario: 进行中仍可改输入草稿

- **WHEN** 存在进行中 clinic turn
- **THEN** 文字输入框 MUST 仍允许用户编辑文本
- **AND** 若随后 Stop 且 `reason=cancelled` 回填成功，输入框文本 MUST 被 stash 原文覆盖（草稿不保留）

### Requirement: Superseded turns MUST NOT restore the old question into the input

When a clinic turn is cancelled because a newer question superseded it (`turn_cancelled` with `reason=superseded`), the client MUST NOT restore that superseded turn’s question text into the input field as part of stop-restore behavior. 当轮次因新问题被顶替而取消（`reason=superseded`）时，客户端 **不得** 按停止-恢复逻辑把被顶替轮的问题写回输入框。

#### Scenario: 新问题顶替旧轮不回填旧问

- **WHEN** 用户在旧轮仍流式时发送新问题（含防御路径；进行中 UI 默认禁发）
- **AND** 随后收到旧 `turnId` 的 `turn_cancelled` 且 `reason=superseded`
- **THEN** 输入框 MUST NOT 被填入旧轮问题文本（应保持新发送路径后的输入态，通常为空）
- **AND** MUST NOT 因本能力删除已入列的新用户气泡

#### Scenario: 仅 cancelled 走恢复

- **WHEN** 收到 `turn_cancelled` 且 `reason` 不是 `cancelled`（含 `superseded` 或空/未知）
- **THEN** 客户端 MUST NOT 执行「删用户气泡 + 写回输入 + 切键盘」的停止恢复路径
- **AND** MAY 仍按既有逻辑清理不匹配的助手流式气泡

### Requirement: Stop-restore MUST use local question text only

The client MUST obtain the question text for restore from the local user bubble and/or a client-side stash created at send/stop time. The client MUST NOT require new WebSocket payload fields from the server for this restore. 客户端 **必须** 仅从本地用户气泡和/或发送/停止时的客户端 stash 取得回填文本；**不得**要求服务端为恢复新增 WS 字段。

#### Scenario: 无本地文本则不伪造

- **WHEN** `reason=cancelled` 且用户发起停止，但无法解析到非空本地问题文本
- **THEN** 客户端 MUST NOT 向输入框写入虚构文案
- **AND** MAY 仍移除助手流式气泡并提示已停止

### Requirement: Non-Stop cancels MUST NOT trigger input restore

Lifecycle or disconnect cancels that were not initiated by the companion Stop control MUST NOT restore question text into the input or force keyboard mode via this capability. 非陪伴 Stop 控件触发的生命周期/断连 cancel **不得** 经本能力回填输入或强制切键盘。

#### Scenario: 离页 cancel 不回填

- **WHEN** 用户离开陪伴页导致 `cancelActiveAndDisconnect`（或等价）且未点击 Stop
- **AND** 随后出现 `turn_cancelled`
- **THEN** 客户端 MUST NOT 因本能力把问题写回输入框或仅为此切换输入模式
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

<!-- migrated-from: companion-text-selection -->

### Requirement: Companion completed assistant answer is selectable

The companion (树洞) chat UI SHALL allow the user to select and copy text from a completed assistant answer bubble, including tip-injected assistant content, via the platform text selection affordance.

树洞中已完成的助手答复（含 tip 注入气泡）必须支持系统长按选区与复制；流式进行中可不要求可选，流式结束后必须可选。首页 tip 面板不得因本需求改为可选。

#### Scenario: Long-press copy on completed answer

- **WHEN** 用户在树洞中查看一条已完成的助手答复（非流式）并长按正文
- **THEN** 松手后选区仍保持，并可通过系统菜单复制到剪贴板

#### Scenario: Tip-injected answer is selectable

- **WHEN** 树洞中展示 tip 注入的助手气泡且内容已完成展示
- **THEN** 该气泡正文与普通助手答复一样可选可复制

#### Scenario: Streaming answer becomes selectable after done

- **WHEN** 助手答复仍在流式输出
- **THEN** 客户端可不提供选区
- **WHEN** 该答复流式结束并完成渲染
- **THEN** 用户可以选中并复制该答复正文

#### Scenario: Home tip panel stays non-selectable

- **WHEN** 用户在首页 tip 面板上操作
- **THEN** tip 正文保持不可选（避免与 tip 手势冲突），行为不因本变更改变

### Requirement: Companion user bubble text is selectable

The companion chat UI SHALL allow the user to select and copy text from a user message bubble. When companion consent is granted, the UI MUST provide a non-text-gesture control (e.g. icon button) that fills the compose input with that question text.

用户气泡正文必须可选可复制；在已同意陪伴的前提下，必须提供不依赖点击正文的控件（如「填入输入框」图标）将该问题填回输入框，以免与选区手势冲突。

#### Scenario: Long-press copy on user bubble

- **WHEN** 用户长按树洞中的用户气泡正文
- **THEN** 用户可以选中片段，松手后选区仍保持，并可通过系统菜单复制

#### Scenario: Icon fills input when consented

- **WHEN** 用户已同意陪伴，并点击用户气泡旁的「填入输入框」控件
- **THEN** 输入框被填入该气泡的完整问题文本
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

<!-- migrated-from: growth-ask-composer-ui -->

### Requirement: Growth ask composer MUST auto-grow with max height 120 and bottom follow

While growth-trajectory asking text input is visible, the answer field MUST grow with content up to a maximum height of 120 logical pixels. When content exceeds that height, the field MUST become scrollable; programmatic or voice-driven text growth that keeps the caret/content at the end MUST scroll to the bottom. After voice input ends, the user MUST be able to scroll within the field to review and edit. 成长轨迹追问文本框 **必须** 随内容增高且最大高度 120；超高可滚且跟底写入时滚到底；语音结束后 **必须** 可滚动查看编辑。

#### Scenario: Short text stays compact

- **WHEN** 追问输入文案较少、未达 120 高度
- **THEN** 输入区高度 MUST 随内容增高且 MUST NOT 无故占满 120

#### Scenario: Long text caps and scrolls

- **WHEN** 文案使内容高度超过 120
- **THEN** 输入区高度 MUST 封顶为 120 且 MUST 可纵向滚动

#### Scenario: Voice append follows bottom

- **WHEN** 按住说话写入转写使内容超过 120 且用户未主动上翻离开底部
- **THEN** 客户端 MUST 将滚动位置跟到接近底部以便看到最新字

### Requirement: Growth ask composer MUST use feature-accent light glass chrome

The visible ask text field shell and the hold-to-talk control MUST use light glass styling tinted by the growth feature accent from `resolveFeatureColor` (or equivalent catalog accent). Default undecorated Material outline-only chrome MUST NOT be the sole final look for these controls. 追问输入壳与按住条 **必须** 使用成长功能色浅玻璃；**不得** 仅以默认灰描边 Outline 作为最终主视觉。

#### Scenario: Accent glass on free-text ask

- **WHEN** 用户处于 free_text 追问且文本输入可见
- **THEN** 输入框与按住说话控件 MUST 呈现功能色浅玻璃样式

### Requirement: Hold-to-talk MUST show shared VoiceLevelBars on both sides while listening

While the user is pressing the growth ask hold-to-talk control, the client MUST show the shared `VoiceLevelBars` (or renamed equivalent atom) on both the left and right of the control, driven by smoothed speech level from the active recognizer `onLevel`. When not listening, flanking bars MAY be hidden or idle at zero. 按住说话时 **必须** 在控件左右展示共享能量柱并由 onLevel 平滑驱动；未按住时可隐藏或归零。

#### Scenario: Listening shows side bars

- **WHEN** 用户在成长追问按住说话且采集已开始
- **THEN** 按住控件左右 MUST 各显示 VoiceLevelBars，且 level 随语音能量变化

#### Scenario: Release hides or idles bars

- **WHEN** 用户松手结束采集
- **THEN** 左右能量柱 MUST 隐藏或回到空闲（level 0），且 MUST NOT 自动提交答案
---
---
---
---
---
---
---

<!-- migrated-from: llm-care-alert-daily -->

### Requirement: Client SHALL fetch care-alert list via baby-day server cache

The client SHALL obtain「值得留意」items only from the authenticated daily care-alert API keyed by baby `deviceNo` and calendar day in `Asia/Shanghai`. Same-day successful GETs MUST present the server-cached list without requiring a client-side re-generation. The first fetch for a baby-day MUST wait for server generation (client single-flight). The client MUST NOT evaluate a local rule engine as a source or fallback for this list.

客户端 **必须** 仅从按宝宝 `deviceNo` + 上海自然日的日缓存 API 获取留意列表；同日成功 GET **必须** 使用服务端缓存结果；首次拉取 **必须** 等待服务端生成（客户端 single-flight）；**不得** 以本地规则引擎作为来源或回退。

#### Scenario: 同日二次进入不本地重算

- **WHEN** 同一 `deviceNo` 在同一上海自然日已成功拉取过列表
- **THEN** 客户端再次 ensure 时 MUST 走同一日 API（或会话内成功缓存）且 MUST NOT 运行本地规则引擎

#### Scenario: 首次拉取 single-flight

- **WHEN** 预测页并发触发两次日拉取且当日尚无成功结果
- **THEN** 客户端 MUST 合并为单次 in-flight GET
- **AND** 在完成前 MUST 展示加载态文案（非跑马灯条目）

### Requirement: Care-alert card MUST stay visible with loading, empty, and error states

The client MUST always render the「值得留意」card on the smart prediction page while that page is shown. While the daily fetch is in progress (or not yet ready), the card body MUST show「加载中…」and MUST NOT open detail. When the fetch has failed, the card body MUST show「接口异常」and MUST provide a refresh control that retries the daily fetch with force; the client MUST NOT fall back to a local rule engine. When the fetch succeeds and the client-filtered list is empty (including after all items ignored), the card MUST NOT show the「值得留意」title, the body MUST show「宝宝成长得真棒！」, and activating the card MUST open companion（树洞）and MUST NOT open care-alert detail. When the filtered list is non-empty, the card MUST show the「值得留意」title and the marquee of items.

智能预测页展示期间客户端 **必须** 始终渲染该卡片区；加载中正文 **必须** 为「加载中…」且 **不得** 进详情；失败正文 **必须** 为「接口异常」并提供强制重试刷新，**不得** 回退本地规则；成功且过滤后为空时 **必须不** 显示「值得留意」标题，正文 **必须** 为「宝宝成长得真棒！」，点击 **必须** 进入陪伴/树洞且 **不得** 打开留意详情；非空时 **必须** 显示标题与跑马灯。

#### Scenario: 加载中

- **WHEN** 日拉取尚未完成
- **THEN** 页面 MUST 显示值得留意卡片
- **AND** 正文 MUST 为「加载中…」

#### Scenario: 失败可刷新且无本地回退

- **WHEN** 日拉取 HTTP/业务失败
- **THEN** 正文 MUST 为「接口异常」
- **AND** MUST 提供刷新控件以 force 重试
- **AND** MUST NOT 回退本地规则引擎结果

#### Scenario: 成功空列表

- **WHEN** 日拉取成功且过滤后列表为空
- **THEN** 卡片 MUST NOT 显示标题「值得留意」
- **AND** 正文 MUST 为「宝宝成长得真棒！」
- **AND** 点击卡片 MUST 打开陪伴/树洞
- **AND** MUST NOT 打开留意详情

### Requirement: Each item MUST carry day-scoped suggestionId

Every displayed care-alert item MUST include a server-generated `suggestionId` (UUID) that is scoped to that baby-day cache. Client ignore/follow-up actions MUST address items by this `suggestionId`.

每条展示项 **必须** 含服务端生成的当日作用域 `suggestionId`；忽略/追问 **必须** 用该 id 定位。

#### Scenario: 详情动作带 suggestionId

- **WHEN** 用户打开某条留意详情
- **THEN** 该项 MUST 具备非空 `suggestionId`
- **AND** 忽略/追问请求 MUST 携带该 `suggestionId`

### Requirement: Ignore MUST remove only that day’s cache item

When the user ignores one suggestion, the client MUST (1) remove it locally from the current list, (2) leave the detail route, (3) call Go to delete that `suggestionId` from the baby-day cache, and (4) post flywheel feedback with fixed intent `ignore`. Ignore MUST NOT permanently suppress the event across future days. After the last item is ignored, the list MUST be empty and the card MUST show the empty-state copy「宝宝成长得真棒！」(MUST NOT hide the card).

忽略一条时客户端 **必须** 本地移除、退出详情、请求 Go 删当日缓存项，并以固定意图 `ignore` 上报飞轮；**不得** 跨日永久压制；全部忽略后列表 **必须** 为空且卡片 **必须** 展示「宝宝成长得真棒！」（**不得** 隐藏卡片）。

#### Scenario: 忽略单条

- **WHEN** 用户在详情点击忽略且当前列表有多项
- **THEN** 客户端 MUST 立刻不再展示该 `suggestionId`
- **AND** MUST 调用删除当日缓存项 API
- **AND** MUST 以 intent=`ignore` 上报飞轮
- **AND** 其余项 MUST 仍可展示

#### Scenario: 全部忽略后空态

- **WHEN** 用户忽略最后一条
- **THEN** 卡片区 MUST 仍显示且 MUST NOT 显示标题「值得留意」
- **AND** 正文 MUST 为「宝宝成长得真棒！」
- **AND** 点击 MUST 打开陪伴/树洞

### Requirement: Follow-up MUST open companion with API followUpPrompt

When the user chooses follow-up（追问）, the client MUST post flywheel feedback with fixed intent `follow_up` and MUST open companion（树洞）passing the item’s `followUpPrompt` as-is for input/send prefill. The client MUST NOT rewrite or NLP-interpret the prompt text.

追问时客户端 **必须** 以 intent=`follow_up` 上报飞轮，并打开树洞、将 API 的 `followUpPrompt` 原样用于预填/发送；**不得** 改写或对文案做 NLP。

#### Scenario: 追问预填

- **WHEN** 用户在详情点击追问且 `followUpPrompt` 非空
- **THEN** 客户端 MUST 导航至陪伴/树洞
- **AND** MUST 将该 `followUpPrompt` 原样作为预填或自动发送文案
- **AND** MUST 以 intent=`follow_up` 上报飞轮

### Requirement: Flywheel feedback MUST use fixed intents only

Care-alert feedback HTTP MUST send only enumerated intents (`ignore` / `follow_up`) plus identifiers (`deviceNo`, `suggestionId`). The client MUST NOT send free-form feedback text for NLP classification on this path.

飞轮反馈 **必须** 仅使用固定意图枚举与标识字段；**不得** 在此路径发送供 NLP 分类的自由文本。

#### Scenario: 无 NLP 文本

- **WHEN** 用户忽略或追问
- **THEN** feedback 请求 body MUST 含 `intent` 为 `ignore` 或 `follow_up`
- **AND** MUST NOT 依赖对用户自由输入的 NLP 分类

### Requirement: Forecast-off filtering SHALL remain client-side

After a successful server list is available, the client MUST exclude items whose `eventId` is in the local forecast-disabled set before presenting the marquee. VIP/model selection MUST NOT be performed by the Flutter client for generation; Go selects DeepSeek vs Zhipu.

服务端列表成功后，客户端 **必须** 再按本地推演关闭集合过滤；生成用模型 **不得** 由 Flutter 选择（Go 选 DeepSeek/Zhipu）。

#### Scenario: 推演关闭过滤

- **WHEN** 服务端返回事件 A 与 B，且用户关闭了 A 的推演
- **THEN** 跑马灯 MUST NOT 展示 A
- **AND** 若仅剩被关闭项则整块 MUST 隐藏

### Requirement: Care-alert ensure SHALL run when fetch gate becomes allowed

While the smart prediction page is the visible home hub page, when `predictionCareAlertFetchAllowed` (or equivalent: logged in, deviceNo present, seven-day range ready with non-empty items) transitions from not-allowed to allowed, the client MUST invoke care-alert `ensureLoaded` (single-flight). The client MUST NOT rely solely on a one-shot post-frame callback that may run before the range is ready. Automatic ensure MUST still be skipped when the fetch gate is not allowed (no true history).

预测页作为可见主页时，拉取门闸从不可用变为可用，客户端 **必须** 调用 care-alert `ensureLoaded`（single-flight）；**不得** 仅依赖可能早于 range 就绪的一次性 postFrame；门闸未放行时自动 ensure **仍必须** 跳过。

#### Scenario: range 就绪后补拉

- **WHEN** 用户已登录且 deviceNo 可用
- **AND** 七日 range 从「未就绪或空」变为 ready 且 items 非空
- **AND** 当前停在智能预测页
- **THEN** 客户端 MUST 发起 `GET /device/api/care-alert/daily`（或等价 ensure）
- **AND** Debug 下 MUST 出现 `[CareAlert]` 成功或失败日志

#### Scenario: 无真历史不自动拉

- **WHEN** range ready 但 items 为空
- **THEN** 客户端 MUST NOT 因预测页可见而自动请求 care-alert daily

### Requirement: Care-alert gate skips SHALL be logged in debug

When an automatic or explicit ensure path skips because the session is logged out, deviceNo is missing, or the fetch gate is not allowed, the client MUST emit an `AppDebugLog.careAlert` (or `[CareAlert]`) diagnostic in debug builds that summarizes the skip reason without requiring a network call. Silent no-op returns without such a log are forbidden for those skip paths.

因未登录、无 deviceNo 或门闸未放行而跳过 ensure 时，Debug 下 **必须** 打出 `[CareAlert]` 跳过摘要；上述路径 **禁止** 无日志静默 return。

#### Scenario: 门闸未放行可观测

- **WHEN** 预测页触发 ensure 但 range 尚未 ready
- **THEN** Debug log MUST 含 CareAlert 跳过信息（可含 range.ready / itemCount 等因子）
- **AND** MUST NOT 发起 care-alert daily HTTP

### Requirement: Idle not-ready care-alert card MUST NOT show perpetual loading copy

When care-alert state is not loading and not ready (including never-fetched after gate skip), the prediction-page care-alert card MUST NOT present the body solely as「加载中…」. The client MUST show the empty-family presentation with a refresh control (VIP/non-VIP copy per current care-alert empty-family rules). True in-flight fetch (`loading == true`) MAY continue to show「加载中…」.

当留意状态非 loading 且未 ready（含门闸跳过导致从未拉取）时，卡片正文 **不得** 仅显示「加载中…」；**必须** 展示带刷新的空态族；仅 `loading==true` 时 **可** 显示「加载中…」。

#### Scenario: 从未拉取显示可刷新空态

- **WHEN** `loading == false` 且 `ready == false` 且 `failed == false`
- **THEN** 卡片 MUST NOT 仅显示「加载中…」
- **AND** MUST 提供可触发 force ensure 的刷新控件

#### Scenario: 真加载仍显示加载中

- **WHEN** `loading == true`
- **THEN** 卡片正文 MAY 为「加载中…」

### Requirement: Care-alert daily fetch MUST NOT run until Shanghai yesterday history exists

The client MUST NOT call the care-alert daily GET API unless the user is logged in, `deviceNo` is present, the prediction 7-day range is ready and not loading, and at least one real history record in that range has an occurrence instant whose calendar day in `Asia/Shanghai` equals yesterday (relative to the current Shanghai calendar day). When the gate is false, `ensureLoaded` MUST skip HTTP and reset or leave care-alert state empty without marking a failed fetch. The same yesterday gate MUST be used for widget tip derivation eligibility.

客户端 **不得** 调用留意日 GET，除非已登录、有 `deviceNo`、7 日 range 已就绪且非 loading，且 range 内至少一条真历史的 `occurrenceInstant` 在 `Asia/Shanghai` 日历日等于当前上海日的昨日。门闸为 false 时 `ensureLoaded` **必须** 跳过 HTTP 且 **不得** 标记失败拉取。小组件 tip 派生 **必须** 共用同一昨日门闸。

#### Scenario: 仅今日有记录不拉取

- **WHEN** 7 日 range 仅含今日（上海日）发生记录且无昨日记录
- **THEN** 客户端 MUST NOT 发起 care-alert daily GET
- **AND** 小组件 tip 派生 MUST NOT 假装有留意数据

#### Scenario: 有昨日记录可拉取

- **WHEN** range 就绪且至少一条记录落在上海昨日
- **AND** 用户进入智能预测页且其他条件满足
- **THEN** 客户端 MUST 允许 ensureLoaded 发起 daily GET（受 single-flight 与同日幂等约束）

#### Scenario: 昨日记录出现后补拉

- **WHEN** 用户本已在预测页且 gate 从 false 变为 true（例如跨日后或历史同步补全昨日）
- **THEN** 客户端 MUST 触发 `_ensureCareAlertOnPredictionVisible` 等价补拉
- **AND** MUST NOT 要求用户离开再进入预测页

### Requirement: Care-alert daily ensure SHALL await VIP settlement before unlock gate

Before the care-alert daily ensure evaluates whether「值得留意」is effectively unlocked via catalog item and/or `isVip` and before it skips or issues `GET /device/api/care-alert/daily`, the client MUST await the shared VIP settlement API (or equivalent). The client MUST NOT skip the daily fetch solely because VIP Async state was still loading/unset at ensure start when a subsequent settled `isVip=true` would have unlocked the feature. After VIP settlement reports non-VIP and the catalog item is not unlocked, the client MAY skip daily as today. Eligibility (`care-alert/eligibility`) ordering relative to VIP settle MUST keep cash feeding qualification semantics; VIP settlement MUST run before the unlock gate that gates daily.

在 care-alert 日列表 ensure 按 catalog/`isVip` 判定有效开通、并决定跳过或请求 `GET /device/api/care-alert/daily` 之前，客户端 **必须** await 共享 VIP settle。**不得** 仅因 ensure 开始时 VIP 仍 loading/未设置且随后 settled 为 VIP 本应开通，而永久跳过 daily。settle 为非 VIP 且 catalog 未开通时 **可以** 按现逻辑跳过。喂养资格 eligibility 语义保持；VIP settle **必须** 发生在闸住 daily 的开通门闸之前。

#### Scenario: VIP 覆盖值得留意时拉 daily

- **WHEN** 用户已登录且 feeding eligibility 合格，catalog 该项未 `unlocked`，但 VIP settle 为 `isVip=true`
- **THEN** care-alert ensure MUST 在开通门闸通过后发起（或复用）daily 拉取
- **AND** MUST NOT 因 VIP 曾短暂未 settled 而停留在「未开通跳过」且无后续自动补拉

#### Scenario: 非 VIP 且未开通仍跳过

- **WHEN** VIP settle 为非 VIP 且值得留意 catalog 未开通
- **THEN** 客户端 MUST NOT 因本变更而强制请求 daily
---
---
---
---
---
---
---
---
---

<!-- migrated-from: pangbao-clinic-answer-markdown -->

### Requirement: Clinic answer SHALL render Markdown after streaming completes

The Pangbao clinic screen (`PangbaoAiScreen`) MUST render assistant `answer` text as formatted Markdown when the answer is complete. During in-flight `answer_delta` streaming for the active assistant turn, the client MUST display the accumulated answer as plain `Text` (raw Markdown characters MAY remain visible). After `answer_done`, and for all answers restored via `session_sync`, the client MUST render the same string using the clinic Markdown answer widget.

胖宝诊疗页必须在助手答案完成后将 `answer` 渲染为 Markdown 格式化视图。当前轮次 `answer_delta` 流式进行中 MUST 以纯文本 `Text` 展示累积内容（允许用户看到原始 Markdown 字符）。`answer_done` 之后以及 `session_sync` 恢复的历史答案 MUST 使用诊疗 Markdown 答案组件渲染同一字符串。

#### Scenario: 流式阶段展示纯文本

- **WHEN** 用户已发送问题且客户端正在接收 `answer_delta`、`_busy` 为 true
- **THEN** 答案气泡 MUST 以纯文本展示当前累积的 `answer` 字符串
- **AND** MUST NOT 在流式完成前将答案解析为 Markdown 结构化视图

#### Scenario: 流式完成后切换 Markdown

- **WHEN** 客户端收到 `answer_done` 且 `answer` 非空
- **THEN** 该轮答案气泡 MUST 以 Markdown 格式化视图展示完整 `answer`
- **AND** MUST NOT 继续以流式纯文本模式展示该轮答案

#### Scenario: 历史同步与完成态一致

- **WHEN** 客户端通过 `session_sync` 恢复已完成轮次的 `answer`
- **THEN** 每条历史答案 MUST 与 `answer_done` 后答案使用相同的 Markdown 渲染规则

### Requirement: Clinic answer Markdown SHALL support DeepSeek-common subset

The clinic Markdown renderer MUST correctly display DeepSeek-typical constructs: headings (`#` through `###`), bold (`**text**`), horizontal rules (a line containing only `---`), paragraph breaks, unordered lists (`-`, `*`, or `+`), and ordered lists (`1.` style). The renderer SHOULD support italic, inline code, and block quotes when the underlying Markdown package allows. Constructs outside this subset (tables, images, fenced code blocks) MUST degrade to readable text without layout failure.

诊疗 Markdown 渲染器 MUST 正确展示 DeepSeek 常见结构：标题（`#` 至 `###`）、粗体（`**文本**`）、独占一行的水平分隔线 `---`、段落换行、无序列表（`-`/`*`/`+`）与有序列表（`1.` 样式）。在底层 Markdown 包能力允许时 SHOULD 支持斜体、行内代码与引用块。超出子集的语法（表格、图片、围栏代码块）MUST 降级为可读文本且不得引发布局异常。

#### Scenario: 三级标题与粗体

- **WHEN** 已完成答案包含行 `### 建议` 与行内 `**及时就医**`
- **THEN** 用户 MUST 看到「建议」以强调标题样式展示（不显示 `###` 前缀）
- **AND** 「及时就医」MUST 以粗体展示（不显示 `**` 标记）

#### Scenario: 无序列表

- **WHEN** 已完成答案包含 Markdown 无序列表项 `- 观察体温`
- **THEN** 用户 MUST 看到带项目符号或等价列表缩进的列表项「观察体温」

#### Scenario: 水平分隔线

- **WHEN** 已完成答案包含独占一行的 `---`
- **THEN** 用户 MUST 看到水平分隔线而非三字面值 `---`

#### Scenario: 非支持语法降级

- **WHEN** 已完成答案包含 Markdown 表格或图片语法
- **THEN** 页面 MUST 保持可滚动且答案气泡 MUST NOT 抛出布局异常
- **AND** 用户 MUST 仍能阅读降级后的文本内容

### Requirement: Clinic thinking and disclaimer SHALL remain plain text

The client MUST NOT apply Markdown rendering to assistant `thinking` content, user question bubbles, or the fixed medical disclaimer line below each completed answer.

客户端 MUST NOT 对助手 `thinking` 内容、用户提问气泡以及每条已完成答案下方的固定医疗免责声明行应用 Markdown 渲染。

#### Scenario: 思考块保持纯文本

- **WHEN** 助手 `thinking` 字符串包含 `###` 或 `**` 等 Markdown 标记
- **THEN** 思考块 MUST 按纯文本原样或等效纯文本展示
- **AND** MUST NOT 解析为标题或粗体

#### Scenario: 免责声明不受 Markdown 影响

- **WHEN** 答案已完成并显示免责声明「本回答仅供参考，不能替代医生诊断」
- **THEN** 免责声明 MUST 以固定小号灰色纯文本展示
- **AND** MUST NOT 经 Markdown 解析器处理

### Requirement: Clinic answer links SHALL NOT be tappable in v1

When answer Markdown contains link syntax `[label](url)`, the client MUST display the visible link label text only and MUST NOT open external URLs or invoke `url_launcher` for clinic answers.

当答案 Markdown 含 `[文字](url)` 链接语法时，客户端 MUST 仅展示可见链接文字，且 MUST NOT 为诊疗答案打开外链或调用 `url_launcher`。

#### Scenario: 链接仅展示文字

- **WHEN** 已完成答案包含 `[参考说明](https://example.com)`
- **THEN** 用户 MUST 看到文字「参考说明」
- **AND** 点击该文字 MUST NOT 打开浏览器或应用外页面

### Requirement: Clinic answer Markdown styles SHALL follow app theme

Markdown heading, body, bold, list, and divider styles MUST be derived from the active `Theme` / `ColorScheme` so that light and dark shells remain readable inside the existing answer bubble container.

Markdown 标题、正文、粗体、列表与分隔线样式 MUST 派生自当前 `Theme` / `ColorScheme`，以确保在现有答案气泡容器内深浅色主题均可读。

#### Scenario: 深色主题下答案可读

- **WHEN** 用户处于深色主题且答案含标题与正文
- **THEN** 格式化文本颜色 MUST 与 `ColorScheme.onSurface` 或其派生色一致且对比度可读
- **AND** MUST NOT 硬编码仅适用于浅色主题的前景色导致不可读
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

<!-- migrated-from: pangbao-clinic-session-cache -->

### Requirement: Completed clinic turns persisted per device

The client MUST persist completed Pangbao clinic Q&A turns (including optional `thinking` text) to local storage scoped by current `deviceNo`, and MUST reload them when the clinic screen has no in-memory turns for that device. 客户端**必须**按当前 `deviceNo` 将**已完成**胖宝诊疗轮次（含可选 `thinking`）写入本地存储；当该 device 下内存对话为空时**必须**尝试从本地恢复。

#### Scenario: Persist after answer completes

- **WHEN** 胖宝诊疗 WS 收到 `answer_done` 且当前轮次 assistant 已有非空 `answer`
- **THEN** 客户端**必须**将该 device 下所有已完成轮次序列化写入本地存储
- **AND** 写入内容**必须**包含 `question`、`answer` 及非空时的 `thinking`

#### Scenario: Hydrate on screen open before session_sync

- **WHEN** 用户进入胖宝诊疗页且已绑定 `deviceNo`，且内存 `_items` 为空
- **THEN** 客户端**必须**异步从本地存储加载该 device 的已完成轮次并展示
- **AND** 后续 `session_sync` 到达时**必须**按 merge 规则 refinement（不得无条件再次清空）

#### Scenario: Device scope isolation

- **WHEN** 用户切换至不同 `deviceNo`
- **THEN** 客户端**必须**仅加载/写入新 `deviceNo` 对应缓存
- **AND** **不得**展示其它 device 的诊疗记录

### Requirement: session_sync must not wipe conversation on empty turns

When `session_sync` delivers an empty `turns` array, the Pangbao clinic screen MUST NOT clear existing in-memory (or locally hydrated) completed turns. 当 `session_sync` 的 `turns` 为空数组时，胖宝诊疗页**不得**清空已有内存（或已从本地 hydrate）的已完成对话。

#### Scenario: Empty sync during token refresh window

- **WHEN** WebSocket 重连后收到 `session_sync` 且 `turns == []`，且当前无进行中的流式轮次（`_activeAssistant == null`），且 `_items` 非空
- **THEN** `_items` **必须**保持不变
- **AND** UI **不得**展示「开始提问」全空态

#### Scenario: Empty sync with empty memory falls back to cache

- **WHEN** `session_sync` 的 `turns == []` 且 `_items` 为空
- **THEN** 客户端**必须**尝试从本地存储 hydrate
- **AND** 若本地亦无数据，**方可**展示空态

### Requirement: session_sync merge preserves local thinking

When `session_sync` delivers non-empty `turns`, the client MUST treat server data as authoritative for matching `question`/`answer` pairs, MUST preserve locally known `thinking` for matching turns when server data omits thinking, and MUST retain local completed turns whose questions are absent from the server payload above a plain horizontal divider (no caption text) placed before the server-authoritative block. 当 `session_sync` 含非空 `turns` 时，匹配轮次以服务端 Q/A 为权威并保留本地 thinking；服务端未包含的本地 completed 轮次 **必须** 保留在上方，并以**纯线无字**横线与下方服务端块分隔。

#### Scenario: Merge thinking from memory

- **WHEN** `session_sync` 返回的某轮 `question` 与 merge 前内存中某轮 question 一致（trim 后相等），且内存中该轮 assistant 有非空 `thinking`
- **THEN** merge 后该轮 assistant **必须**保留该 `thinking`
- **AND** `answer` **必须**采用服务端 `turn.answer`

#### Scenario: Merge thinking from local cache

- **WHEN** 内存无 thinking 但本地缓存中同 question 轮次含 `thinking`
- **THEN** merge 后**必须**从缓存恢复 `thinking`

#### Scenario: Local-only turns kept above plain divider

- **WHEN** 本地 completed 含 question 不在本次 `session_sync.turns` 中
- **THEN** merge 后这些轮次 MUST 仍展示于列表上方
- **AND** MUST 在其与服务端权威块之间插入无文字长横线

#### Scenario: Ignore session_sync during active streaming

- **WHEN** 存在进行中的流式轮次（`_activeAssistant != null`）
- **THEN** 客户端**必须**忽略 `session_sync` 帧（与现网一致，不得中断当前回答）

### Requirement: Streaming turn excluded from premature persistence

The client MUST NOT persist incomplete assistant turns (empty `answer` during streaming, not yet error or answer_done) as completed cache entries. 客户端**不得**将未完成 assistant 轮次（流式中、`answer` 仍为空且未 error/`answer_done`）作为 completed 写入缓存；error 态**必须**走 failed 持久化路径而非 completed。

#### Scenario: No completed cache write on partial stream

- **WHEN** 用户正在接收 `thinking_delta` / `answer_delta` 且尚未 `answer_done` 或 error
- **THEN** completed 存储**不得**新增该轮次

#### Scenario: Failed turn uses failed path not completed

- **WHEN** 流式进行中收到 WS error 并展示 inline error
- **THEN** **必须**写入 failed 存储
- **AND** **不得**写入 completed 存储

### Requirement: Persist failed clinic turns locally per device

The client MUST persist failed Pangbao clinic turns (question + user-visible errorMessage, optional partial thinking) to local storage scoped by `deviceNo`, and MUST NOT treat failed turns as completed Q&A for server sync purposes. 客户端**必须**按 `deviceNo` 将**失败**诊疗轮次（`question` + 用户可见 `errorMessage`，可选 partial `thinking`）写入本地；failed 轮次**不得**当作已完成 Q&A 参与服务端 sync。

#### Scenario: Persist after inline error on active turn

- **WHEN** 进行中轮次收到 WS error 且 assistant 已设为 error 态
- **THEN** 客户端**必须**将该 failed 轮次写入本地 store（与 completed 区分存储）
- **AND** **不得**将其写入 completed 列表（无成功 `answer`）

#### Scenario: Hydrate failed turns on screen open

- **WHEN** 用户进入胖宝诊疗页且内存为空，且本地 store 含 failed 轮次
- **THEN** 客户端**必须**恢复 user + assistant error 态展示
- **AND** error 文案**必须**与持久化时一致

### Requirement: session_sync merge preserves local failed turns

When merging `session_sync` server turns with local state, the client MUST preserve local failed turns whose questions are not present as completed turns in the server payload. 当 merge `session_sync` 时，客户端**必须**保留服务端 turns 中**未出现**的本地 failed 轮次（按 question 匹配）。

#### Scenario: Reconnect sync drops server-side failed turn

- **WHEN** WS 重连后 `session_sync` 仅含已成功 Q&A，且本地有 failed 轮次 Q2
- **THEN** merge 结果**必须**仍含 Q2 的 inline error 助手行
- **AND** 服务端已成功轮次**必须**以服务端 answer 为权威

#### Scenario: Successful retry replaces failed cache entry

- **WHEN** 用户对同一 question 再次提问并成功 `answer_done`
- **THEN** 本地 store **必须**用 completed 轮次替换同 question 的 failed 条目
- **AND** UI **不得**同时展示 duplicate question 的 failed 与 success 行（首版按 question dedupe）
---
---
---
---

### Requirement: Local companion session MUST NOT auto-expire after 12 hours

The client MUST NOT delete or hide companion/clinic local session cache solely because 12 hours have elapsed. 客户端 **不得** 仅因超过 12 小时自动删除或隐藏本地陪伴/clinic 会话缓存。

#### Scenario: Over-12h local history still hydrates

- **WHEN** 本地 store 中记录写入已超过 12 小时且用户再次进入陪伴页
- **THEN** 客户端 MUST 仍可 hydrate 并展示这些记录（除非用户已确认清理）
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

<!-- migrated-from: pangbao-clinic-thinking-fold -->

### Requirement: Folded thinking block SHALL show tail window of latest content

When the thinking block is shown (assistant `answer` is empty) and collapsed (`thinkingExpanded == false`), the client MUST render the thinking text inside a fixed-height window that displays the **tail** (most recently appended portion) of the content. The client MUST NOT rely on inner `ScrollController.jumpTo` to follow `thinking_delta` streaming updates in folded mode. When `answer` becomes non-empty, the thinking block MUST NOT be shown (see ADDED requirement above).

当思考块处于展示条件（answer 为空）且折叠态时，客户端 MUST 在固定高度窗口内渲染 thinking 文本的**尾部**。一旦 answer 非空，MUST NOT 再展示 thinking 块。

#### Scenario: 流式 thinking 折叠态可见最新尾部

- **WHEN** 助手 thinking 通过 `thinking_delta` 持续增长、answer 仍为空、且思考块处于折叠态
- **THEN** 折叠窗口 MUST 展示 thinking 字符串末尾可见区域（含流式光标 `▍` 若启用）
- **AND** 用户 MUST NOT 需要手动内层滚动才能看到最新追加内容

#### Scenario: 单段长文无换行仍跟随尾部

- **WHEN** thinking 为少换行长段落、answer 仍为空、且视觉高度超过折叠窗口
- **THEN** 折叠窗口 MUST 仍展示段落尾部而非开头

### Requirement: Expanded thinking block SHALL show full thinking scrollable text

When the user expands the thinking block (`thinkingExpanded == true`), the client MUST display the full thinking string and MUST allow vertical scrolling when content exceeds the available area.

当用户展开思考块（`thinkingExpanded == true`）时，客户端 MUST 展示完整 thinking 字符串；内容超出可用区域时 MUST 允许纵向滚动查看。

#### Scenario: 点击展开查看全文

- **WHEN** 用户点击折叠态思考块的「点击展开」或等效区域
- **THEN** `thinkingExpanded` MUST 变为 true
- **AND** 用户 MUST 可看到完整 thinking 文本而不仅是尾部窗口

#### Scenario: 再次点击可折叠回尾部窗口

- **WHEN** 用户在展开态再次点击思考块切换折叠
- **THEN** 思考块 MUST 恢复折叠尾部窗口展示

### Requirement: Folded overflow hint SHALL use visual overflow not newline count

The client MUST show the folded overflow affordance（例如「点击展开」与可选顶部渐变）when the laid-out thinking text height exceeds the folded window height. The client MUST NOT use newline (`\n`) count alone as the sole overflow condition.

客户端 MUST 在 thinking 文本排版高度超过折叠窗口高度时显示折叠溢出提示（如「点击展开」与可选顶部渐变）。MUST NOT 仅以换行符（`\n`）数量作为唯一溢出判定条件。

#### Scenario: 长段落触发点击展开提示

- **WHEN** thinking 无多余 `\n` 但排版高度超过折叠窗口
- **THEN** 用户 MUST 看到「点击展开」或等效溢出提示

#### Scenario: 短 thinking 不显示溢出提示

- **WHEN** thinking 排版高度不超过折叠窗口
- **THEN** 客户端 MUST NOT 显示「点击展开」溢出提示

### Requirement: Folded thinking MUST NOT expose follow-latest pin UI

In folded mode, the client MUST NOT display the「跟随最新」control and MUST NOT maintain `thinkingInnerPinned` pin state for inner scroll following. Tail-window rendering replaces inner auto-scroll follow in folded mode.

折叠态下，客户端 MUST NOT 展示「跟随最新」控件，且 MUST NOT 为内层滚动跟随维护 `thinkingInnerPinned` pin 状态；尾部窗口取代折叠态内层自动滚动跟随。

#### Scenario: 折叠流式过程无跟随最新 chip

- **WHEN** thinking 流式更新且思考块处于折叠态
- **THEN** 思考块标题行 MUST NOT 显示「跟随最新」按钮或 chip
---
---
---
---
---

### Requirement: Thinking UI MUST NOT render when assistant answer is non-empty

When a companion/clinic assistant item has a non-empty `answer`, the client MUST NOT render any thinking fold/expand UI for that item (including history restored from local cache or `session_sync`). The folded-tail and expand requirements in this capability apply only while the item has no non-empty answer (e.g. in-flight thinking-only streaming).

当助手项已有非空 `answer` 时，客户端 **必须** 不渲染任何 thinking 折叠/展开 UI（含历史）。本能力中的折叠尾部与展开条款 **仅** 适用于尚无非空 answer 的展示（如仅 thinking 流式中）。

#### Scenario: 有 answer 不展示折叠思考块

- **WHEN** 助手项 answer 非空
- **THEN** UI MUST NOT 展示折叠或展开态 thinking 块

#### Scenario: 无 answer 时流式 thinking 仍可折叠展示

- **WHEN** 进行中轮次 thinking 非空且 answer 仍为空
- **THEN** 客户端 MAY 按折叠尾部规则展示 thinking
---

### Requirement: Streaming and expanded clinic thinking body SHALL use AiThinkingPane

While the clinic assistant thinking block is shown with empty `answer`, the **streaming** thinking body and the **expanded** (`thinkingExpanded == true`) full thinking body MUST be rendered with the shared `AiThinkingPane` (same follow-bottom / pause-on-scroll-up / jump-button semantics as other AI analysis surfaces). The **folded** thinking tail window MUST remain governed by the existing folded-tail requirements and MUST NOT use `ScrollController.jumpTo` to follow `thinking_delta` in folded mode.

诊疗助手在 `answer` 为空且展示 thinking 时：流式正文与展开态全文 **必须** 使用共享 `AiThinkingPane`；折叠尾部窗口仍遵守既有折叠尾部需求，折叠态 **不得** 用 `jumpTo` 跟 `thinking_delta`。

#### Scenario: 流式思考用共享 pane 跟底

- **WHEN** 诊疗对话 thinking 经 `thinking_delta` 增长、answer 仍为空、且思考块处于流式展示（非折叠尾部窗口）
- **THEN** 思考正文 MUST 由 `AiThinkingPane` 渲染并默认跟滚最新内容

#### Scenario: 展开态用共享 pane

- **WHEN** 用户展开思考块且 answer 仍为空
- **THEN** 完整 thinking 正文 MUST 由 `AiThinkingPane` 提供可滚动查看与跟滚/暂停/回底语义

#### Scenario: 折叠尾部不改用 jumpTo 跟流

- **WHEN** 思考块处于折叠态且 thinking 仍在增长
- **THEN** 客户端 MUST 继续以固定高度尾部窗口展示最新尾部
- **AND** MUST NOT 依赖内层 `ScrollController.jumpTo` 作为折叠态跟流手段
---
---
---
---
---
---
---
---
---

<!-- migrated-from: pangbao-clinic-ui -->

### Requirement: Clinic empty conversation gallery

When the smart companion chat has no messages, the client MUST show an empty-state gallery (animation or icon, title, subtitle) using companion wording (not clinic/medical primary branding). If the user is not logged in, the gallery MUST include a login action. If logged in without device binding, MUST include bind-baby action. Subtitle MUST NOT claim Q&A is retained only for 12 hours.

智能陪伴空态 **必须** 使用陪伴语境文案；未登录/未绑宝行为延续；**不得** 声称仅保留 12 小时。

#### Scenario: Guest opens companion

- **WHEN** the user opens 智能陪伴 without a session
- **THEN** the client MUST show empty-state copy and a「去登录」button
- **AND** MUST disable question input until logged in and device-bound

#### Scenario: Empty state without 12-hour retention claim

- **WHEN** 已登录已绑宝且会话为空
- **THEN** 空态副文案 MUST NOT 包含「12个小时」或等价时限清理表述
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

<!-- migrated-from: pangbao-clinic-ws-error-display -->

### Requirement: Parse nested clinic WebSocket error messages for user display

The client MUST parse Pangbao clinic WebSocket frames with `type: error` and extract a user-readable message, including nested LLM provider errors embedded in the top-level `message` string. 客户端**必须**解析胖宝诊疗 WS 的 `type: error` 帧，从顶层 `message`（含嵌套 JSON，如 `LLM HTTP 429` + 内层 `1305`）提取**用户可读**文案；**不得**向用户展示未清洗的原始 `LLM HTTP 429: {...}` 整串。

#### Scenario: LLM rate limit 1305 nested message

- **WHEN** WS 收到 `{"type":"error","code":500,"message":"LLM HTTP 429: {\"error\":{\"code\":\"1305\",\"message\":\"该模型当前访问量过大，请您稍后再试\"}}"}`
- **THEN** 解析结果**必须**为「该模型当前访问量过大，请您稍后再试」（或等价内层 `error.message`）
- **AND** **不得**将 `500` 当作 40301/40302 额度码处理

#### Scenario: Unparseable message fallback

- **WHEN** `type:error` 且无法从 `message` 提取内层 JSON 或 `error.message`
- **THEN** 客户端**必须**使用清洗后的顶层 `message` 或通用 fallback「服务暂时不可用，请稍后再试」
- **AND** **不得**静默吞掉 error（无 UI 反馈）

### Requirement: Inline assistant error bubble on WebSocket error

When a companion/clinic question turn fails with a WebSocket error during streaming, the smart companion screen MUST retain the assistant message row and display an inline error state with the parsed user message instead of removing the assistant bubble. 当进行中的陪伴轮次收到 WS error 时，页面**必须**保留助手消息行并以 **inline error** 展示解析后的文案；**不得**调用 `removeAssistant` 静默删除助手气泡。

#### Scenario: Error during active streaming turn

- **WHEN** 用户已发送 question且 `_activeAssistant != null`，且收到 `type:error`
- **THEN** 对应 assistant **必须**标记为 error 态并展示 `errorMessage`
- **AND** 用户 question 行**必须**仍可见
- **AND** **不得**展示「本回答仅供参考，不能替代医生诊断」

#### Scenario: Partial thinking preserved before error

- **WHEN** error 到达前 assistant 已收到非空 `thinking` 且无成功 `answer`
- **THEN** thinking 块** MAY** 仍展示
- **AND** error 块**必须**展示于 thinking 之后或替代空 answer 区

#### Scenario: Error bubble visual distinct from success answer

- **WHEN** assistant 处于 error 态
- **THEN** 文案**必须**以纯文本展示（**不得**经 Markdown 渲染）
- **AND** **必须**使用与成功答案可区分的 error/警示视觉（如 `errorContainer` + error 图标）

### Requirement: Quota and auth errors use dialog plus inline summary

For business code 40301, the client MUST continue to show the existing glass login guidance via `handleAiQuotaBusinessCode` (after silent refresh rules), and MUST also set the assistant inline error summary consistent with the dialog message. For business code 40302, the client MUST NOT show a quota-exhausted glass dialog; the assistant MAY show a generic inline error that MUST NOT be framed as monthly quota UX. 对 40301 **必须** 继续登录引导（遵循 silent refresh）；对 40302 **不得** 弹出额度用尽框，inline MAY 使用通用错误且 **不得** 作为额度产品文案。

#### Scenario: Quota exhausted 40302 without quota dialog

- **WHEN** WS error 帧 `code == 40302`
- **THEN** MUST NOT 弹出「本月额度已用完」类弹框
- **AND** assistant inline MAY 展示通用错误摘要（MUST NOT 唯一依赖「额度用完」产品语义）

#### Scenario: Not logged in 40301

- **WHEN** WS error 帧 `code == 40301` 且 silent refresh 失败
- **THEN** **必须**弹出登录引导弹框
- **AND** assistant inline **必须**展示等价摘要（如「请先登录账号」）

### Requirement: LLM and gateway errors do not clear WebSocket auth state

For non-authentication clinic WebSocket errors (e.g. HTTP 500/429 wrapper with LLM rate-limit code 1305), the client MUST NOT treat the connection as unauthenticated (`_authed` MUST remain true if previously authed). 对非鉴权类 WS error（如 500/429/1305），客户端**不得**将 clinic WS 标记为未 auth；`_authed` 在已成功 auth 后**必须**保持 true。

#### Scenario: 429 error does not force re-auth

- **WHEN** 已 auth 的 clinic WS 收到 LLM 429/1305 类 error
- **THEN** `ClinicWsClient` **不得**因该帧将 `_authed` 置 false
- **AND** 用户稍后再次提问**不应**仅因该 error 强制完整 reconnect-auth（除非连接本身已断）

#### Scenario: Auth error clears auth state

- **WHEN** WS error 帧为鉴权失败（如 `code == 40301`）
- **THEN** 客户端** MAY** 将 `_authed` 置 false 并走现有登录引导

### Requirement: Clinic WebSocket auth errors SHALL attempt silent refresh before login UX

When the Pangbao clinic WebSocket receives an auth-class error frame (business code 40301 / `isClinicWsAuthError`), the client MUST attempt silent session refresh and transport reconnect once before showing login navigation or treating the user as logged out. Inline error copy MAY still show「请先登录账号」only after retry fails. LLM/quota errors MUST NOT clear transport auth state.

胖宝 clinic WS 收到鉴权类 error（40301）时，MUST 先 silent refresh + reconnect，失败后再展示登录引导；LLM/额度错误 MUST NOT 清除传输 auth 态。

#### Scenario: 40301 with refreshable session

- **WHEN** 胖宝 WS 返回 40301 且 refresh token 仍有效
- **THEN** 客户端 MUST 调用 `trySilentRefresh` 并重连 clinic WS
- **AND** MUST NOT 立即弹出 Glass「去登录」dialog

#### Scenario: 40301 after retry still fails

- **WHEN** silent refresh + reconnect 后仍收到 40301 或 refresh 明确无效
- **THEN** 客户端 MAY 展示 inline「请先登录账号」并 MAY 调用 `handleAiQuotaBusinessCode`
- **AND** `isClinicWsAuthError` 时 MAY 清除 WS auth 态

#### Scenario: LLM 429 error does not clear auth

- **WHEN** clinic WS 返回 LLM/gateway 非鉴权 error
- **THEN** MUST NOT 因该帧将传输层 auth 态置 false
- **AND** MUST 继续 inline error 展示（既有行为）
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

<!-- migrated-from: pangbao-clinic-ws-status-banner -->

### Requirement: Inline banner when clinic WebSocket is not ready

The smart companion screen SHALL display a full-width inline banner below the app bar region and above the conversation list **only when** the clinic WebSocket phase is `gaveUp` and session token refresh is not in flight. 智能陪伴页**仅当** Clinic WebSocket phase 为 **`gaveUp`** 且 **`isRefreshInFlight == false`** 时，**必须**在顶栏与对话列表之间展示全宽内联错误横幅；其余未就绪态（含进入页面、`disconnected`、`autoReconnecting`、`isRefreshInFlight == true`）**不得**展示任何 Clinic WS 连接状态横幅。

| 条件 | 横幅 |
|------|------|
| 未同意告知 / 未登录 / 未绑定宝宝 | （隐藏） |
| `gaveUp` 且已登录、已绑定、`isRefreshInFlight == false` | **「连接失败，请检查网络后点击重连」**（错误/警示态；可点击重连） |
| `ready` / `disconnected` / `autoReconnecting` / refresh in flight | （隐藏） |

`autoReconnecting` 期间 **MUST NOT** 展示任何 Clinic WS 连接状态横幅。refresh 明确失败导致未登录时**不得**展示 WS 横幅（由空态与登录 Toast 承担）。

#### Scenario: Banner hidden during auto reconnect

- **WHEN** 用户已同意告知、已登录且已绑定宝宝，且 `clinicWsPhase == autoReconnecting`
- **THEN** 顶栏与对话列表之间**不得**显示 Clinic WS 连接状态横幅
- **AND** 对话列表**必须**仍可独立滚动

#### Scenario: Banner hidden on companion screen entry before WS ready

- **WHEN** 用户已同意告知、已登录且已绑定宝宝，且刚进入智能陪伴页，Clinic WS 尚未就绪
- **AND** `isClinicWebSocketReady == false` 且 phase 为 `disconnected`
- **THEN** **不得**展示 Clinic WS 连接状态横幅

#### Scenario: Banner hidden when disconnected and not gave up

- **WHEN** 用户已同意告知、已登录且已绑定宝宝，且 `isClinicWebSocketReady == false`，且 phase 为 `disconnected`，且 `isRefreshInFlight == false`
- **THEN** **不得**展示任何 Clinic WS 连接状态横幅
- **AND** 底层 **必须**仍可按既有规则自动重连

#### Scenario: Banner hidden during token refresh in flight

- **WHEN** 用户已同意告知、已登录且已绑定宝宝，且 `SessionController.isRefreshInFlight == true`，且 Clinic WS 尚未就绪
- **THEN** **不得**展示任何 Clinic WS 连接状态横幅

#### Scenario: Banner visible on gave up

- **WHEN** 用户已同意告知、已登录且已绑定宝宝，且 phase 为 `gaveUp`，且 `isRefreshInFlight == false`
- **THEN** 横幅文案**必须**为 **「连接失败，请检查网络后点击重连」**
- **AND** 用户点击**必须**可触发重连（reset strike）

#### Scenario: Banner hidden when connected

- **WHEN** Clinic WebSocket 变为已就绪（`isClinicWebSocketReady == true`）
- **THEN** 内联横幅**必须**隐藏

#### Scenario: Banner hidden when not applicable

- **WHEN** 用户未同意告知、未登录或未绑定宝宝
- **THEN** **不得**展示 Clinic WS 断开/恢复横幅

### Requirement: Gave-up banner with one-time snackbar on clinic screen

The Pangbao clinic screen SHALL display the gave-up banner message and a one-time snackbar when clinic WebSocket phase is `gaveUp` and `isRefreshInFlight == false`, unless suppressed by the autoReconnecting hide rule. 当诊疗 WebSocket phase 为 **`gaveUp`** 且 **`isRefreshInFlight == false`** 时，诊疗页**必须**展示 **「连接失败，请检查网络后点击重连」** 横幅，并**必须**弹出**一次性** Snackbar（同主题文案）。`isRefreshInFlight == true` 期间**不得**触发 gaveUp 横幅或 Snackbar。

#### Scenario: Gave-up snackbar after strike exhaustion

- **WHEN** 诊疗 WebSocket 进入 gave-up（连续 handshake 失败达 transport 上限）且当前不在 `autoReconnecting` 且 `isRefreshInFlight == false`
- **THEN** 横幅文案**必须**为「连接失败，请检查网络后点击重连」
- **AND** 必须展示**一次性** Snackbar（同一 gave-up 周期内不得重复 spam）

#### Scenario: Gave-up suppressed during refresh

- **WHEN** 诊疗 WebSocket phase 为 `gaveUp` 但 `isRefreshInFlight == true`
- **THEN** **不得**展示 gaveUp 错误横幅或 Snackbar
- **AND** **不得**展示任何替代 WS 连接状态横幅

#### Scenario: Gave-up banner tap reconnects

- **WHEN** gave-up 横幅可见且用户点击
- **THEN** 客户端**必须** reset strike 并发起 clinic WS 重连
- **AND** 重连进行中**不得**展示连接状态横幅
- **AND** 重连成功后就绪时横幅**必须**隐藏

### Requirement: Clinic WS client exposes phase and ready streams to UI

`ClinicWsClient` MUST expose synchronous and streaming clinic WebSocket readiness and phase state derived from the internal `ResilientWebSocketClient`, mapped to `HistoryWsPhase` for UI consumption. `ClinicWsClient` **必须**向 UI 暴露基于内部 `ResilientWebSocketClient` 的同步/流式就绪态与 phase（映射为 `HistoryWsPhase`），供智能陪伴页驱动横幅。

#### Scenario: Phase stream emits on transport phase change

- **WHEN** 内部 transport phase 从 `disconnected` 变为 `autoReconnecting` 或 `ready`
- **THEN** `clinicWsPhaseStream` **必须**向监听方推送映射后的 `HistoryWsPhase`

### Requirement: Reuse shared WS status banner widget

The clinic screen SHALL reuse the existing `HomeHistoryWsStatusBanner` widget and shared message constants for disconnect, refresh recovery, and gave-up copy. 诊疗页**必须**复用现有 `HomeHistoryWsStatusBanner` 及共享文案常量，**不得**为本变更复制一份视觉等价的独立横幅组件。

#### Scenario: Visual parity with home history banner

- **WHEN** 诊疗页展示 disconnected 或 gaveUp 错误态横幅
- **THEN** 横幅高度、图标语义（cloud_off / refresh）与错误/信息配色**必须**与主页历史 WS 横幅一致

#### Scenario: Refresh banner uses informational variant

- **WHEN** `isRefreshInFlight == true` 且 refresh 信息态横幅可见
- **THEN** **必须**使用 `HomeHistoryWsBannerVariant.info`（非 errorContainer）
- **AND** **不得**展示可点击的 refresh 重连图标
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

<!-- migrated-from: smart-companion-session -->

### Requirement: Companion conversation SHALL persist locally without 12-hour expiry

The client MUST persist companion conversation turns (completed, failed, tip-sourced, and truncation dividers) locally scoped by `deviceNo`, and MUST NOT apply a 12-hour automatic purge of that local store. Empty-state copy MUST NOT claim that Q&A is kept only for 12 hours. 客户端 **必须** 按 `deviceNo` 持久化陪伴会话且 **不得** 对本地陪伴记录做 12 小时自动清理；空态文案 **不得** 声称仅保留 12 小时。

#### Scenario: 重启后仍可见本地历史

- **WHEN** 用户曾产生陪伴对话并杀进程后再次进入陪伴页且已绑定同一 `deviceNo`
- **THEN** 客户端 MUST 从本地 store hydrate 并展示历史
- **AND** MUST NOT 仅因超过 12 小时而丢弃本地记录

#### Scenario: 空态无 12 小时文案

- **WHEN** 陪伴会话为空并展示空态
- **THEN** 文案 MUST NOT 包含「仅保留12个小时」或等价表述

### Requirement: Clinic WebSocket SHALL stay connected after leaving companion page

Once the companion page has been mounted in the home PageView and connection is desired (consent + login + device bound), the client MUST keep Clinic WebSocket `connectionDesired` true while the user remains in the `/home` shell, including when the PageView shows feeding or UCG pages. Entering the companion page MUST check readiness and connect if not ready. 陪伴页挂载且具备建连条件后，用户仍在 `/home` 壳内（含喂养/UCG）时 Clinic WS **必须** 保持 desired；进入陪伴页 **必须** 检查并在未就绪时建连。

#### Scenario: 滑回喂养不断开

- **WHEN** 用户已在陪伴页完成建连后右滑/切回喂养页
- **THEN** Clinic WS MUST NOT 仅因离开陪伴页而将 `connectionDesired` 置 false

#### Scenario: 再进陪伴检查建连

- **WHEN** 用户从喂养进入陪伴页且 Clinic WS 未 ready
- **THEN** 客户端 MUST 发起/恢复建连

#### Scenario: 冷启动未进过陪伴不建连

- **WHEN** 用户冷启动停留喂养页且从未进入过陪伴页
- **THEN** 客户端 MUST NOT 仅因进入 `/home` 而挂载并连接 Clinic WS

### Requirement: Daily first entry MAY auto-send greeting「我来啦」

When the user enters the companion page, if it is the first companion entry of the local calendar day and no tip injection occurs on that entry, the client MUST automatically send a Clinic question with text「我来啦」after consent and connection allow sending. If tip injection occurs on that entry, the client MUST NOT send「我来啦」and MUST mark the day as greeted. 进入陪伴页时：当天首次且无 tip 注入则 **必须** 自动发送「我来啦」；若本轮注入 tip 则 **不得** 发送「我来啦」且 **必须** 标记当日已问候。

#### Scenario: 当天首次无 tip 问候

- **WHEN** 用户在本地日历日首次进入陪伴页，无可注入 tip，且已同意并具备发问条件
- **THEN** 客户端 MUST 发送 question「我来啦」

#### Scenario: 有 tip 注入跳过问候

- **WHEN** 进入陪伴页时注入了一条 tip 会话内容
- **THEN** 客户端 MUST NOT 发送「我来啦」
- **AND** 同日再次进入（无新 tip）MUST NOT 再发送「我来啦」

#### Scenario: 同日第二次不重复问候

- **WHEN** 用户同日再次进入陪伴页且当日已问候或已因 tip 标记问候
- **THEN** 客户端 MUST NOT 再次自动发送「我来啦」

### Requirement: Tip content SHALL inject once as companion conversation context

When entering companion with an unconsumed tip in `done` state and non-empty display text, the client MUST append that tip text as a new companion conversation item (tip-sourced assistant content), mark the tip consumed, and MUST NOT auto-send an additional user question for that injection. 进入陪伴时若存在未消费且 `done` 的 tip，**必须** 将其文本注入为陪伴会话内容并标记已消费，**不得** 因此再自动发送用户 question。

#### Scenario: 注入并消费

- **WHEN** tip 为 done、未消费，用户进入陪伴页（点卡或横滑）
- **THEN** 对话列表 MUST 新增 tip 文本对应的会话内容
- **AND** 该 tip MUST 标记为已消费

#### Scenario: 再次进入不重复注入

- **WHEN** 同一 tip 已消费后用户再次进入陪伴页且无新 tip
- **THEN** 客户端 MUST NOT 再次注入同一 tip 文本

### Requirement: session_sync truncation SHALL keep local-only history above a plain divider

When a non-empty `session_sync` arrives and local completed turns include questions absent from the server `turns`, the client MUST retain those local-only turns above the server-authoritative turns, and MUST insert a plain horizontal divider item (line only, no caption text) between the two blocks. Empty `session_sync` MUST NOT clear existing local/in-memory history. 非空 `session_sync` 若截断本地更早轮次，**必须** 保留仅本地轮次于上方，并以**纯线无字**横线分隔；空 sync **不得** 清空本地历史。

#### Scenario: 截断显示纯横线

- **WHEN** 本地有 completed 轮次 Q_old 不在本次 `session_sync.turns` 中，且 sync 含较新轮次
- **THEN** 列表 MUST 先展示 Q_old 等仅本地轮次
- **AND** MUST 插入无文字的长横线分隔项
- **AND** 其下 MUST 展示服务端权威轮次（thinking 合并规则延续）

#### Scenario: 空 sync 不清空

- **WHEN** `session_sync.turns` 为空且内存已有陪伴历史
- **THEN** 客户端 MUST NOT 清空该历史

### Requirement: Client SHALL NOT enforce companion AI quota limits

For companion/Clinic flows, the client MUST NOT block sending or show quota-exhausted dialogs for business code 40302. Login guidance for 40301 MAY remain. 陪伴/Clinic 路径客户端 **不得** 因 40302 拦截发问或弹出额度用尽框；40301 登录引导 MAY 保留。

#### Scenario: 40302 不弹额度框

- **WHEN** Clinic WS 返回 `code == 40302`
- **THEN** 客户端 MUST NOT 弹出「本月额度已用完」类 Glass 弹框
- **AND** MAY 以通用错误 inline 展示（文案 MUST NOT 引导「额度/下月再试」作为唯一产品语义）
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

<!-- migrated-from: smart-companion-ui -->

### Requirement: Companion screen SHALL use cute real-glass visual language

The smart companion page SHALL render its chrome (app bar / header region, message surfaces, and composer) with cute glassmorphism that uses real `BackdropFilter` (or equivalent true blur) rather than feed-style fake glass. 智能陪伴页的顶栏区域、消息表面与输入区 **必须** 采用可爱真玻璃视觉（真 blur）；**不得** 使用广场 Feed 假玻璃作为陪伴页主表面。

#### Scenario: 陪伴页可见真玻璃

- **WHEN** 用户进入智能陪伴页且已展示对话壳
- **THEN** 主表面 MUST 使用真玻璃（`BackdropFilter` 或项目统一真玻璃 panel）
- **AND** UI MUST 呈现圆角、柔和 tint 的可爱气质（非医疗冷色器械风）

### Requirement: Companion copy SHALL drop clinic branding and keep soft non-medical notice

The companion page MUST NOT present「诊疗」as the primary product title or input placeholder. After a successful assistant answer, the client MUST show a soft non-medical notice such as「非医疗建议」（or equivalent）， and MUST NOT show the strong medical disclaimer「本回答仅供参考，不能替代医生诊断」. 陪伴页主标题/输入提示 **不得** 使用「诊疗」品牌语；成功回答后 **必须** 展示「非医疗建议」类弱提示，**不得** 再展示强医嘱免责句。

#### Scenario: 标题与输入去诊疗化

- **WHEN** 用户查看智能陪伴页顶栏与输入框
- **THEN** 标题 MUST 为智能陪伴（或等价陪伴文案）
- **AND** 输入 hint MUST NOT 包含「诊疗」

#### Scenario: 成功回答弱提示

- **WHEN** 助手轮次成功完成（`answer_done`）
- **THEN** UI MUST 展示「非医疗建议」弱提示
- **AND** MUST NOT 展示「不能替代医生诊断」

### Requirement: Companion consent dialog SHALL use companion wording

Before establishing companion Clinic WebSocket or sending questions, the client MUST obtain consent via a glass dialog whose title/body use companion wording (not「胖宝诊疗」). 建连或发问前 **必须** 以陪伴语境玻璃告知弹窗取得同意；文案 **不得** 以「胖宝诊疗」为主标题。

#### Scenario: 首次使用告知

- **WHEN** 用户尚未持久化陪伴/原诊疗同意且尝试在陪伴页发问或触发自动「我来啦」
- **THEN** 客户端 MUST 展示陪伴语境告知弹窗
- **AND** 在同意前 MUST NOT 发送 question 帧

### Requirement: Companion page SHALL offer clear-history control with glass confirm

The companion page MUST expose a clear-history action at the top-right. Activating it MUST show a glass confirmation dialog; only after confirm MUST the client clear in-memory companion messages and the per-`deviceNo` local companion session store (including truncation dividers). The action MUST NOT invoke `feedRepository.clearCache()` or change settings/account cache-clear behavior. 陪伴页右上角 **必须** 提供清理入口；**必须** 经玻璃二次确认后清空内存与本地陪伴会话；**不得** 调用全局 `clearCache` 或改变设置/账号清缓存策略。

#### Scenario: 取消不清理

- **WHEN** 用户点击右上角清理后在玻璃弹窗选择取消
- **THEN** 对话列表与本地 store MUST 保持不变

#### Scenario: 确认后清空陪伴记录

- **WHEN** 用户在玻璃弹窗确认清理
- **THEN** 客户端 MUST 清空当前 device 的陪伴内存列表与本地会话快照
- **AND** MUST NOT 调用 `feedRepository.clearCache()`

### Requirement: Companion page MUST NOT show AI quota remaining UI

The companion page MUST NOT display monthly clinic/companion quota remaining or degraded-quota copy. 陪伴页 **不得** 展示本月额度剩余或「额度用完/已降速」类文案。

#### Scenario: 无额度条

- **WHEN** 用户打开智能陪伴页
- **THEN** UI MUST NOT 渲染 clinicAi / 陪伴额度剩余提示

### Requirement: Immersive home header MUST remove clinic entry

The feeding immersive header MUST NOT provide a control that opens the legacy clinic route (`/pangbao`) as the primary companion entry. 喂养沉浸式头部 **不得** 再提供进入原诊疗路由的主入口。

#### Scenario: 顶栏无诊疗入口

- **WHEN** 用户查看喂养页沉浸式头部
- **THEN** UI MUST NOT 展示可 `push('/pangbao')` 的诊疗/陪伴图标入口（进入陪伴改由 PageView 横滑 / 小贴士「对话」等，**不得** 再依赖喂养页贴边拉条）

### Requirement: Companion composer chrome SHALL support mode switch without voice orb

The smart companion page composer MUST support text mode and (on non-Web) hold-to-talk mode via a left-side switch control, using cute glass styling consistent with the companion page. The composer MUST NOT use the feeding-home large voice orb as the primary input. 陪伴输入区 **必须** 支持文字与（非 Web）按住说话切换及真玻璃风格，**不得** 以喂养大语音球为主输入。

#### Scenario: 输入条左侧可切换

- **WHEN** 用户在非 Web 陪伴页查看输入区
- **THEN** 左侧 MUST 存在模式切换入口
- **AND** 语音模式下主控 MUST 为按住条而非大语音球

### Requirement: Companion successful answer chrome excludes thumbs and post-answer thinking

Successful companion answers MUST show the soft「非医疗建议」notice when applicable, MUST NOT show thumbs feedback, and MUST NOT show thinking once answer text is present. 成功回答 **必须** 保持非医疗弱提示（若适用），**不得** 展示赞踩，**不得** 在有 answer 时展示 thinking。

#### Scenario: 答后铬层

- **WHEN** 助手 answer 非空且非 error
- **THEN** UI MUST NOT 含赞踩
- **AND** UI MUST NOT 含 thinking 块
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

<!-- migrated-from: widget-tip-companion-bridge -->

### Requirement: Widget tip inject on companion entry SHALL use local day cache

When the user enters the smart companion and eligibility checks pass (consented, logged in, deviceNo present), if the home tip is not injectable and a same-calendar-day widget tip full text (or trimmed fallback) exists that has not yet been marked injected for that day, the client MUST append one tip-source assistant bubble with that text, persist the local clinic session store, and mark the widget tip injected for the day. After this change, home-widget sync MUST NOT refresh or persist new widget tip copy for display; therefore when no prior same-day tip cache exists, companion entry MUST NOT inject a widget-tip bubble and MUST NOT fetch tip or care-alert daily solely to satisfy this bridge. 用户进入智能陪伴且资格满足时，若首页 tip 不可注入且仍存在当日未注入的小组件 tip 缓存，客户端 **必须** 按原规则注入；本变更后小组件 sync **不得** 再刷新/持久化新的展示用 tip，故无当日 tip 缓存时 **不得** 注入，且 **不得** 仅为桥接去拉 tip 或 care-alert daily。

#### Scenario: 无 tip 缓存则不注入

- **WHEN** 用户进入陪伴且同意/登录/deviceNo 有效
- **AND** 首页 tip 不可注入
- **AND** prefs 中无可用的当日小组件 tip 文案
- **THEN** 客户端 MUST NOT 因小组件 tip 追加助手气泡
- **AND** MUST NOT 仅为注入去请求 tip chat 或 care-alert daily

#### Scenario: 遗留当日缓存仍可注入一次

- **WHEN** 升级前 prefs 仍留有当日未注入的小组件 tip 文案
- **AND** 用户进入陪伴且首页 tip 不可注入
- **THEN** 客户端 MAY 按原桥接规则注入一次并标记已注入

### Requirement: Widget tip inject SHALL occupy daily greeting

When a widget tip is injected on companion entry, the client MUST mark the daily companion greeting as completed for that calendar day and MUST NOT send the automatic「我来啦」message in that same entry action. 小组件 tip 在进入陪伴时注入成功后，客户端 **必须** 标记当日问候已完成，且同一次进入 **不得** 再自动发送「我来啦」。

#### Scenario: 注入后跳过我来啦

- **WHEN** 本次进入因小组件 tip 完成注入
- **THEN** `CompanionGreetingStore`（或等价）MUST 标记今日已问候
- **AND** 客户端 MUST NOT 在本次动作中发送「我来啦」

### Requirement: Widget tip fetch API SHALL remain history chat sync

The desktop widget tip content fetch MUST continue to use the synchronous `POST /device/history/api/chat` path via `fetchWidgetFeedingTip` (or equivalent) **only if** a product path still explicitly requests tip text. This change MUST NOT use tip fetch or care-alert daily as part of routine home-widget sync for on-widget tip display. 若仍有产品路径显式需要 tip 文案，拉取 **必须** 继续走 history chat 同步接口；本变更下例行小组件 sync **不得** 为桌面 tip 展示去拉 tip 或 care-alert daily。

#### Scenario: 例行 sync 不拉 tip

- **WHEN** 客户端执行例行 `syncHomeWidgetFromRef`（或等价）以更新预测/recent
- **THEN** MUST NOT 调用 `fetchWidgetFeedingTip`（或等价）仅为填充桌面 tip
- **AND** MUST NOT 调用 care-alert daily 仅为派生 tip

### Requirement: Widget sync MUST NOT write companion session store for tip inject

Successful home-widget sync or tip cache refresh MUST NOT append widget tip turns directly into `PangbaoClinicSessionStore` as the injection path; injection MUST occur on companion entry as specified above. 小组件同步或 tip 缓存刷新成功时 **不得** 以直接追加会话 store 作为注入路径；注入 **必须** 在进入陪伴时按上文要求发生。

#### Scenario: sync 不写陪伴 store

- **WHEN** `syncHomeWidgetFromRef`（或等价）成功刷新并推送小组件 tip
- **THEN** 客户端 MUST NOT 仅因此向陪伴会话 store 追加 tip 轮次

### Requirement: Clearing companion history MUST NOT reset widget tip injected day

Clearing the local companion chat history MUST NOT clear the widget tip `injected_day` mark for the current calendar day. 清理本机陪伴聊天记录时 **不得** 清除当日小组件 tip 已注入标记。

#### Scenario: 清记录后同日不再自动注入

- **WHEN** 用户清理陪伴记录
- **AND** 当日小组件 tip 此前已注入
- **AND** 用户再次进入陪伴
- **THEN** 客户端 MUST NOT 因小组件 tip 再次自动追加该日文案
---

### Requirement: Widget tip fetch SHALL continue for home-widget and prediction-page cache

Desktop widget tip content MUST continue to be fetched via the existing synchronous history chat path (`fetchWidgetFeedingTip` / `POST /device/history/api/chat` or equivalent), writing the shared day cache used by the home widget and the smart prediction page tip card. The client MUST NOT replace this fetch with `/device/tip/generate` solely due to this change.

小组件 tip **必须** 继续经 history chat 同步接口拉取并写入供桌面与预测页顶卡共用的日缓存；**不得** 仅因此改为 tip generate SSE。

#### Scenario: 拉取接口不变

- **WHEN** 客户端刷新小组件 tip 文案
- **THEN** 请求 MUST 走 history chat 同步接口
- **AND** MUST NOT 调用 `/device/tip/generate`

### Requirement: Opening prediction or feeding alone MUST NOT inject tip

Opening the smart prediction page or remaining on the feeding page MUST NOT, by itself, append widget tip text into the companion session store. Injection MUST occur only as part of entering companion (via the prediction tip-card push path in this change).

仅打开预测页或停留喂养页 **不得** 副作用注入陪伴会话；注入 **必须** 仅在进入陪伴时发生（本变更经 tip 卡 push）。

#### Scenario: 进预测页不注入

- **WHEN** 用户进入智能预测页但未打开陪伴
- **THEN** 客户端 MUST NOT 仅因此向陪伴会话追加 tip 气泡

### Requirement: Companion entry via tip card SHALL inject full widget tip when eligible

When the user opens companion from the prediction-page tip card and eligibility checks pass (e.g. consent, login, deviceNo as in existing companion inject rules), if a same-day widget tip full text (falling back to trimmed text) exists and has not yet been marked injected for that day, the client MUST inject that text as tip-source companion context and mark the day injected. Injection MUST prefer `full` text over trimmed text when full is available.

经 tip 卡进入陪伴且资格满足时，若当日有未注入的 tip，客户端 **必须** 注入并标记已注入；有全文时 **必须** 优先使用 full。

#### Scenario: 注入优先 full

- **WHEN** 用户经预测页 tip 卡进入陪伴且可注入
- **AND** 当日 cache 同时有 full 与 trim
- **AND** 当日尚未标记已注入
- **THEN** 注入文案 MUST 使用 full
- **AND** 当日 MUST 标记为已注入

#### Scenario: 已注入不再注入

- **WHEN** 当日 tip 已标记 injected
- **AND** 用户再次经 tip 卡进入陪伴
- **THEN** 客户端 MUST NOT 因小组件 tip 再次自动追加该日文案
---
---
---
---
---
---
---
---
---

<!-- migrated-from: widget-tip-from-care-alert -->

### Requirement: Widget tip text MUST derive from care-alert daily cache

The desktop home widget tip body MUST be derived from the client’s filtered care-alert daily list (same source as the smart prediction page marquee), not from `POST /device/history/api/chat`. Derivation MUST use each item’s non-empty `summaryLine` only; MUST NOT include `detailLines`. Multiple items MUST be joined with `\n\n` (blank line between items). When the care-alert fetch gate is not satisfied, or the daily state is not ready, the client MUST reuse the last persisted tip snapshot for the widget payload and MUST NOT clear tip prefs. When the gate is satisfied and daily state is ready but the filtered list is empty or all summaries are empty, the tip MUST be null and prefs MUST be cleared.

桌面小组件 tip 正文 **必须** 由客户端过滤后的留意日缓存列表派生（与预测页跑马灯同源），**不得** 来自 history chat。派生 **必须** 仅取非空 `summaryLine`，**不得** 拼接 `detailLines`；多项 **必须** 以 `\n\n` 空行分隔。门闸未满足或日状态未 ready 时 **必须** 复用 prefs 中上次 tip 快照推送 widget，**不得** 清空 tip prefs。门闸满足且日状态 ready 但过滤后为空或摘要皆空时 tip **必须** 为 null 且 **必须** 清除 prefs。

#### Scenario: 有留意条目则展示 tip

- **WHEN** 门闸满足且日拉取 ready 成功且过滤后至少一项且派生正文非空
- **THEN** 小组件 payload MUST 含非空 `tip.text`
- **AND** prefs MUST 写入 trim/full 快照供陪伴 inject

#### Scenario: 留意未 ready 不锁死

- **WHEN** 某次 widget sync 时留意尚未 ready
- **THEN** 本次 MUST 从 prefs 读取上次 tip 快照（若有）推送 widget
- **AND** MUST NOT 清除 prefs 或写入 fail-day 标记
- **WHEN** 留意 ready 且过滤后列表为空或摘要皆空
- **THEN** tip MUST 为 null 且 prefs MUST 清除

#### Scenario: 忽略后 tip 更新

- **WHEN** 用户忽略一条留意且过滤后列表变化
- **THEN** 后续 widget sync MUST 重算 tip 正文
- **AND** 若派生为空 MUST 清除或不再推送 tip 区块

### Requirement: Widget tip resolve MUST NOT use fail-day circuit breaker

The client MUST NOT persist or consult `widget_tip_fail_day_v1` (or equivalent) to skip tip derivation for the rest of a calendar day. Empty derivation MUST allow subsequent `scheduleHomeWidgetSync` or care-alert ensure success to retry without manual day rollover.

客户端 **不得** 持久化或读取 tip fail-day 以跳过当日剩余重试；派生为空时 **必须** 允许后续 sync 或留意 ensure 成功后再次派生，**不得** 要求跨日才重试。

#### Scenario: 先空后成功

- **WHEN** 上午 sync 时留意未 ready 导致 tip 为空
- **AND** 午后留意 ensure 成功且列表非空
- **THEN** 下一次 sync MUST 派生并写入 tip 缓存
- **AND** MUST NOT 因上午失败而跳过

### Requirement: Widget tip derivation MUST read care-alert state without provider watch in repository async paths

Tip derivation during widget sync MUST use `ProviderContainer.read` / `Ref.read` on care-alert state providers, not `Ref.watch` inside `FeedRepository` async methods. When the care-alert fetch gate is satisfied but daily state is not ready, widget sync MUST call the care-alert `ensureLoaded` path once before deriving. Care-alert HTTP MUST NOT be triggered solely by widget sync except via that explicit ensure when gate passes.

widget sync 派生 tip 时 **必须** 通过 read 读取留意 state，**不得** 在 `FeedRepository` 异步方法内 watch provider。门闸满足而日状态未 ready 时 sync **必须** 调用一次 `ensureLoaded` 后再派生。除门闸满足时的显式 ensure 外，widget sync **不得** 单独触发 care-alert HTTP。

#### Scenario: sync 不 watch

- **WHEN** `syncHomeWidgetFromRef` 派生 tip
- **THEN** 实现 MUST read 当前 `predictionCareAlertStateProvider` / 过滤列表
- **AND** MUST NOT 在 repository 回调中使用 watch
---
---
---
---
---
---
---
---
---

### Requirement: Clinic companion WebSocket client MUST be retired

The App client MUST NOT maintain or reconnect a Pangbao clinic / companion WebSocket (`ClinicWsClient` or `/voice/clinic/ws` client path). With clinic UI entry already removed, remaining clinic WS code, providers, and reconnect hooks MUST be deleted or rendered unreachable. 客户端 MUST NOT 再维护诊疗/陪伴 WebSocket；入口已下线时 MUST 删除或使剩余 clinic WS 代码不可达。

#### Scenario: 无 clinic WS 建连

- **WHEN** 应用冷启动或主壳挂载
- **THEN** 客户端 MUST NOT 发起 clinic/companion WebSocket Upgrade
- **AND** MUST NOT 注册仅服务于 clinic WS 的 token 轮换 reconnect
