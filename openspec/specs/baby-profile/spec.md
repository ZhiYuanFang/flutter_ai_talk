# baby-profile

## Purpose

宝宝绑定流程、画像编辑与加载保存、本地头像以及分享码与宝宝身份术语。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: baby-avatar-local -->

### Requirement: Baby avatar SHALL be copied into an app-private local folder

When the user picks a local image for the baby avatar, the client SHALL copy that image into an app-private folder under the application documents tree (e.g. `baby_avatar/`) keyed by baby id, and SHALL persist a reference (relative path or store mapping) for subsequent display. The client MUST NOT rely solely on the transient picker URI.

用户选择宝宝头像后，客户端 **必须** 将图片复制到应用私有目录（如 `documents/baby_avatar/`）并按宝宝 id 管理，且 **必须** 持久化引用；**不得** 仅依赖系统选择器临时 URI。

#### Scenario: 选图后本地可复现

- **WHEN** 用户在编辑页从相册选择一张图片并保存（或选图即落盘的等价流程）
- **THEN** 应用私有 `baby_avatar`（或等价）目录下 MUST 存在该宝宝的本地副本
- **AND** 重启 App 后预测顶栏与编辑页 MUST 仍能展示该头像

### Requirement: Clearing history media cache MUST NOT delete baby avatar

Invoking settings「清除历史媒体缓存」（`EventMediaLocalStore.clearAll` or equivalent) MUST delete local history event media under `history_media/` (or equivalent) and MUST NOT delete baby avatar files under the baby avatar store directory.

清除历史媒体缓存 **必须** 只清理历史事件媒体；**不得** 删除宝宝头像本地文件。

#### Scenario: 清缓存后头像仍在

- **WHEN** 用户已设置本地宝宝头像，并在设置中确认清除历史媒体缓存
- **THEN** 历史事件本地图片/视频 MUST 被清理
- **AND** 宝宝头像本地文件 MUST 仍存在且 UI 仍可展示

### Requirement: Default baby avatar SHALL use sex-colored placeholder

When no local baby avatar file is available, the UI SHALL show a default avatar placeholder: male MUST use a blue tint, female MUST use a pink tint, and unknown sex MUST use a neutral gray. Colors SHOULD align with `BabyProfileClayTheme` accents when present.

无本地头像时 **必须** 展示默认占位：男蓝、女粉、未知中性灰。

#### Scenario: 男宝默认蓝

- **WHEN** 宝宝性别为男且无本地头像文件
- **THEN** 头像占位 MUST 呈现蓝色系（非粉）

#### Scenario: 女宝默认粉

- **WHEN** 宝宝性别为女且无本地头像文件
- **THEN** 头像占位 MUST 呈现粉色系（非蓝）

#### Scenario: 未知性别中性灰

- **WHEN** 宝宝性别为 unknown 且无本地头像文件
- **THEN** 头像占位 MUST 使用中性灰色系
---
---
---
---
---
---
---
---
---

<!-- migrated-from: baby-binding-flow -->

### Requirement: 创建新宝宝前风险提示
The system MUST show a confirmation warning before creating a new baby profile.
当用户在宝宝信息绑定页面选择“创建新宝宝”并提交时，系统必须先提示：若家人已创建宝宝，应优先使用“绑定宝宝”功能，不得直接无提示创建。

#### Scenario: 用户在创建前看到提醒并可取消
- **WHEN** 用户在“创建新宝宝”模式下点击提交创建
- **THEN** 系统显示提醒弹层，包含“若家人已创建宝宝，请使用绑定宝宝功能，不要重复创建”语义，并允许用户取消

#### Scenario: 用户确认后继续创建
- **WHEN** 用户在提醒弹层中选择继续创建
- **THEN** 系统按现有创建流程调用创建接口，不改变既有请求字段与成功跳转行为

### Requirement: 绑定入口文案一致性
The system SHALL use consistent binding copy as "绑定宝宝" in baby binding entry points.
宝宝信息绑定相关入口与操作文案必须统一使用“绑定宝宝”，不得继续展示“绑定宝宝ID”，也不得再引导用户“输入宝宝ID”。

#### Scenario: 绑定模式文案展示一致
- **WHEN** 用户进入宝宝信息绑定页面
- **THEN** 页面中绑定入口按钮、标签或标题展示为“绑定宝宝”
- **AND** MUST NOT 展示「输入宝宝ID」类主文案

### Requirement: Bind mode SHALL join only via QR scan or album decode

On the baby bind screen in「绑定宝宝」mode, the client MUST provide camera scan and album QR-decode entry points as the only ways to supply a baby identity for binding. The client MUST NOT show a baby-ID / deviceNo text field or ask the user to type an ID. After a successful decode of payload `pangbao:baby:<deviceNo>`, the client MUST call `POST /device/app/api/user/bind_preview` with that `deviceNo`, then show a glass confirm dialog whose copy includes the returned baby nickname (empty nickname MUST fall back to display「宝宝」). The client MUST call existing `bindwx` only after the user confirms; cancel MUST NOT bind. Invalid/non-prefixed payloads or preview failures MUST toast and MUST NOT open confirm or call `bindwx`. 「创建新宝宝」mode and its pre-create warning remain unchanged. 绑定模式 MUST 仅扫码/相册识码；MUST 预览昵称确认后再 bindwx；MUST NOT 手输 ID。

#### Scenario: Camera scan then confirm binds

- **WHEN** 未绑定已登录用户在绑定模式扫到合法 `pangbao:baby:` 码且 `bind_preview` 成功返回昵称
- **THEN** 客户端 MUST 展示含该昵称的确认框
- **AND** 用户确认后 MUST 调用既有 `bindwx` 并走既有成功后会话对齐与回首页逻辑

#### Scenario: Album decode then confirm binds

- **WHEN** 用户从相册选中含合法宝宝共享码的图片且预览成功
- **THEN** 客户端 MUST 与相机扫码相同：确认昵称后再 `bindwx`

#### Scenario: Reject non-product QR

- **WHEN** 扫码或识图结果不是 `pangbao:baby:` 前缀载荷
- **THEN** 客户端 MUST Toast 提示无效共享码
- **AND** MUST NOT 调用 `bind_preview` 或 `bindwx`

#### Scenario: Preview failure does not bind

- **WHEN** `bind_preview` 返回业务或网络错误
- **THEN** 客户端 MUST Toast 失败
- **AND** MUST NOT 展示绑定确认框
- **AND** MUST NOT 调用 `bindwx`

#### Scenario: Cancel confirm does not bind

- **WHEN** 预览成功后用户在确认框取消
- **THEN** 客户端 MUST NOT 调用 `bindwx`

### Requirement: Baby bind screen SHALL default to bind mode

When the user opens the baby bind screen (`/settings/bind-baby` or equivalent), the client MUST initially select「绑定宝宝」mode (scan/album path), not「创建新宝宝」. The user MUST still be able to switch to create mode. 进入宝宝绑定页时 MUST 默认选中「绑定宝宝」；MUST 仍可切换到「创建新宝宝」。

#### Scenario: Open bind screen defaults to bind tab

- **WHEN** 已登录未绑定用户进入宝宝信息绑定页
- **THEN** 模式切换 MUST 默认落在「绑定宝宝」
- **AND** MUST 展示扫一扫 / 相册选码（Web 除外按既有规则）
---

<!-- migrated-from: baby-display-atoms -->

### Requirement: 身份展示 MUST 经宝宝展示原子解析空态

For in-app baby identity display (nickname, age-in-months text, and avatar `babyId`/`sex` inputs derived from an optional `BabyProfile`), the client MUST resolve empty or missing profile fields through dedicated pure display helpers (e.g. `displayBabyNickname`, `displayBabyAgeText`, `displayBabyId`, `displayBabySex`, and optionally `displayBabyIdentityLine`), and MUST NOT re-implement the identity empty-state literals inline at each call site. Empty or whitespace-only nickname MUST resolve to「宝宝」. When profile is null, age text MUST resolve to the same fallback as unusable birth date under `formatBabyAgeText`（「不满1个月啦」）. Null profile MUST yield empty `babyId` and `BabySex.unknown` for avatar inputs. Application identity lines MAY compose「{nickname} · {ageText}」without the home-widget six-character nickname truncation.

应用内宝宝身份展示（昵称、月龄文案、以及由可选 `BabyProfile` 派生的头像 `babyId`/`sex` 入参）**必须** 经专用纯函数展示原子解析空态，**不得** 在各调用点内联复制身份空态字面量。空或仅空白昵称 **必须** 解析为「宝宝」。`profile == null` 时月龄 **必须** 与 `formatBabyAgeText` 在生日不可用时的回退一致（「不满1个月啦」）；头像入参 **必须** 为为空 `babyId` 与 `BabySex.unknown`。应用内合成行 MAY 使用「{昵称} · {月龄}」且 **不得** 强制套用小组件六字截断。

#### Scenario: 无资料时的统一回退

- **WHEN** 调用方传入 `null` 宝宝资料并请求昵称、月龄与头像入参
- **THEN** 昵称 MUST 为「宝宝」
- **AND** 月龄文案 MUST 为「不满1个月啦」
- **AND** `babyId` MUST 为空串且 `sex` MUST 为 `unknown`

#### Scenario: 空白昵称回退

- **WHEN** 宝宝资料存在但 `nickname` 为空或仅空白
- **THEN** 展示昵称 MUST 为「宝宝」

#### Scenario: 有可用生日时月龄委托既有格式化

- **WHEN** 宝宝资料非 null 且生日可用于月龄计算
- **THEN** 月龄文案 MUST 与对应该生日调用 `formatBabyAgeText` 的结果一致

### Requirement: 喂养与预测身份展示 MUST 使用展示原子

The feeding immersive header identity wiring and the smart prediction page baby identity header MUST obtain nickname, age text, and avatar id/sex from the baby display snapshot provider (e.g. `babyDisplayProvider`), whose fields MUST themselves be resolved via the L1 baby display atoms. Those call sites MUST NOT repeat `watch(settingsBabyProvider).asData?.value` plus scattered L1 calls. The feeding empty-history copy that interpolates the baby name MUST use the snapshot nickname (or L1 via that snapshot) rather than a raw `?? '宝宝'`.

喂养沉浸头身份接线与智能预测页宝宝身份顶栏 **必须** 从宝宝展示快照 Provider（如 `babyDisplayProvider`）取得昵称、月龄与头像 id/sex，且该快照字段 **必须** 经 L1 展示原子解析。上述调用点 **不得** 重复 `watch(settingsBabyProvider).asData?.value` 并散落调用 L1。喂养空历史插值宝宝名 **必须** 使用快照昵称（或经该快照的 L1），**不得** 使用裸 `?? '宝宝'`。

#### Scenario: 喂养顶栏经快照与原子

- **WHEN** 喂养页渲染沉浸头身份条
- **THEN** 昵称与月龄（或合成行）及头像入参 MUST 来自展示快照 Provider
- **AND** 快照内对应字段 MUST 与 L1 空态规则一致

#### Scenario: 预测顶栏经快照与原子

- **WHEN** 智能预测页渲染宝宝身份顶栏
- **THEN** 昵称、月龄文案与头像入参 MUST 来自展示快照 Provider

#### Scenario: 空历史昵称经快照

- **WHEN** 喂养页在无历史时展示「还没有为 {name} 记录」类文案且资料昵称为空白
- **THEN** `{name}` MUST 为「宝宝」

### Requirement: 小组件截断 API 与设置占位 MUST NOT 被本能力强行合并

Home-widget nickname truncation helpers (`truncateWidgetNickname` / `formatWidgetHeaderLine`) MUST remain valid for widget payloads. Settings form/readonly empty nickname copy such as「待设置」MUST NOT be required to use the identity display nickname atom.

小组件昵称截断辅助 **必须** 仍可用于小组件载荷。设置表单/只读空昵称文案（如「待设置」）**不得** 被要求改用身份展示昵称原子。

#### Scenario: 小组件仍可用截断行

- **WHEN** 客户端同步桌面小组件头部行
- **THEN** 系统 MAY 继续使用 `formatWidgetHeaderLine`（含最多六字截断）

#### Scenario: 设置待设置不受强制

- **WHEN** 已登录用户在设置中心查看宝宝只读卡且昵称为空
- **THEN** UI MAY 继续展示「待设置」而不强制改为「宝宝」

### Requirement: 身份展示原子 MUST 将仓库占位昵称视为无效

For in-app L1 baby identity nickname resolution, the repository unbound placeholder nickname「未绑定宝宝ID」（and equivalent whitespace-only / empty cases）MUST NOT be shown as the display nickname; it MUST resolve to the same empty-nickname fallback「宝宝」. This rule MUST NOT be the source of guest/unbound chrome copy（「未登录」/「未绑定宝宝」），which SHALL be applied by the auth-aware display snapshot layer.

应用内 L1 身份昵称解析时，仓库未绑定占位昵称「未绑定宝宝ID」（以及空/仅空白）**不得** 作为展示昵称原样输出，**必须** 回退为「宝宝」。游客/未绑定顶栏文案（「未登录」/「未绑定宝宝」）**不得** 依赖本规则产生，而 SHALL 由会话感知的展示快照层施加。

#### Scenario: 占位昵称回退宝宝

- **WHEN** 传入 profile 的 `nickname` 为「未绑定宝宝ID」
- **AND** 调用 L1 `displayBabyNickname`（或等价）
- **THEN** 返回值 MUST 为「宝宝」

### Requirement: 身份合成行在无月龄时 MUST NOT 强拼分隔符

When composing an in-app identity line from nickname and age text, if age text is empty (age hidden), the client MUST return only the nickname and MUST NOT insert「 · 」or trailing/leading separators.

当由昵称与月龄合成应用内身份行且月龄为空（隐藏月龄）时，客户端 **必须** 仅返回昵称，**不得** 插入「 · 」或首尾多余分隔符。

#### Scenario: 空月龄仅昵称

- **WHEN** 昵称为「未登录」且月龄文案为空
- **THEN** 合成身份行 MUST 为「未登录」
- **AND** MUST NOT 包含「 · 」
---
---
---
---
---
---
---
---
---

<!-- migrated-from: baby-display-provider -->

### Requirement: 客户端 SHALL 提供宝宝身份展示快照 Provider

The client MUST expose a Riverpod provider (e.g. `babyDisplayProvider`) that watches the settings baby load path and yields an immutable display snapshot whose nickname, age text, identity line, and avatar `babyId`/`sex` are resolved exclusively through the L1 baby display atoms (or equivalent). While the async baby profile is loading or has no data, the snapshot MUST use the same empty-state fallbacks as L1 with a null profile. The client MAY also expose `currentBabyProvider` (or equivalent) returning `BabyProfile?` from `AsyncValue.asData`.

客户端 **必须** 提供 Riverpod 展示快照 Provider（如 `babyDisplayProvider`）：watch 设置宝宝加载路径，产出不可变快照，其昵称、月龄、身份行与头像 `babyId`/`sex` **必须** 仅经 L1 宝宝展示原子（或等价）解析。异步资料 loading 或无 data 时，快照 **必须** 与 L1 在 `null` profile 下的空态一致。客户端 MAY 另提供 `currentBabyProvider`（或等价）返回 `AsyncValue.asData` 的 `BabyProfile?`。

#### Scenario: loading 时快照为空态

- **WHEN** `settingsBabyProvider`（或等价）尚无 `asData`
- **AND** 调用方 watch 展示快照 Provider
- **THEN** 快照昵称 MUST 为「宝宝」
- **AND** 月龄 MUST 为「不满1个月啦」
- **AND** `babyId` MUST 为空且 `sex` MUST 为 `unknown`

#### Scenario: 有资料时快照与 L1 一致

- **WHEN** 宝宝资料已加载且昵称非空、生日可用
- **THEN** 快照昵称/月龄/头像入参 MUST 分别与对应该资料调用 L1 原子的结果一致

### Requirement: 喂养与预测身份展示 MUST 经展示快照 Provider

The feeding immersive header identity wiring, the smart prediction baby identity header, and the feeding empty-history name interpolation MUST obtain identity display fields by watching the baby display snapshot provider (or reading equivalent snapshot fields), and MUST NOT repeat `watch(settingsBabyProvider).asData?.value` plus scattered L1 calls at those call sites. Screens that need explicit loading/error UI via `AsyncValue.when` (e.g. settings baby card) MUST NOT be required to migrate.

喂养沉浸头身份接线、智能预测宝宝身份顶栏、以及喂养空历史姓名插值 **必须** 通过 watch 宝宝展示快照 Provider（或读取等价快照字段）取得身份展示字段，**不得** 在这些调用点重复 `watch(settingsBabyProvider).asData?.value` 并散落调用 L1。需要 `AsyncValue.when` 显式加载/错误 UI 的页面（如设置宝宝卡）**不得** 被要求迁移。

#### Scenario: 喂养顶栏经快照 Provider

- **WHEN** 喂养页渲染沉浸头身份条
- **THEN** 昵称、月龄与头像入参 MUST 来自展示快照 Provider
- **AND** 该调用点 MUST NOT 再手写 `settingsBabyProvider` 的 `asData?.value` 仅用于该身份条

#### Scenario: 预测顶栏经快照 Provider

- **WHEN** 智能预测页渲染宝宝身份顶栏
- **THEN** 昵称、月龄与头像入参 MUST 来自展示快照 Provider

#### Scenario: 空历史经快照昵称

- **WHEN** 喂养空历史展示「还没有为 {name} 记录」类文案
- **THEN** `{name}` MUST 取自展示快照的昵称字段（或等价 Provider 派生）

### Requirement: 身份快照 MUST NOT 订阅预测秒级时钟

The default baby display snapshot provider used for identity chrome MUST NOT watch `predictionClockProvider` solely to recompute age text. Age text MAY use wall-clock time at resolve. Prediction countdown UI MAY continue to watch `predictionClockProvider` independently.

用于身份铬层的默认展示快照 Provider **不得** 仅为重算月龄而 watch `predictionClockProvider`。月龄 MAY 在 resolve 时使用墙钟。预测倒计时 UI MAY 继续独立 watch `predictionClockProvider`。

#### Scenario: 喂养头不因预测 clock 每秒重建身份月龄

- **WHEN** `predictionClockProvider` 发出新的秒级时刻
- **THEN** 仅因该 clock 更新 **不得** 强制默认身份快照 Provider 仅为此重算月龄文案

### Requirement: 身份展示快照 MUST 按登录与绑定态覆盖顶栏文案

When producing the in-app baby identity display snapshot used by feeding and prediction headers, the client MUST watch session and usable deviceNo (bound = logged in and non-empty deviceNo). While the user is not logged in, the snapshot nickname MUST be「未登录」, age text MUST be empty, and the composed identity line MUST be only that nickname (MUST NOT append「 · 」or age). While the user is logged in but unbound, the snapshot nickname MUST be「未绑定宝宝」, age text MUST be empty, and the identity line MUST be only that nickname. When logged in and bound, nickname/age/identity line MUST continue to resolve through L1 baby display atoms from the loaded profile (or L1 null-profile fallbacks while loading). The snapshot MUST expose a clear signal for whether age should be shown (e.g. `showAge` or empty `ageText` convention) so headers can hide the age row/segment.

用于喂养/预测顶栏的宝宝身份展示快照 **必须** watch 会话与可用 deviceNo（已绑定 = 已登录且 deviceNo 非空）。未登录时昵称 **必须** 为「未登录」、月龄 **必须** 为空、合成行 **必须** 仅为该昵称（**不得** 拼接「 · 」或月龄）。已登录未绑定时昵称 **必须** 为「未绑定宝宝」、月龄为空、合成行仅为该昵称。已登录已绑定时昵称/月龄/合成行 **必须** 继续经 L1 由已加载 profile 解析（loading 时可用 L1 空态）。快照 **必须** 提供是否展示月龄的明确信号（如 `showAge` 或空 `ageText` 约定），供顶栏隐藏月龄段/行。

#### Scenario: 未登录快照

- **WHEN** 用户未登录且调用方 watch 展示快照 Provider
- **THEN** 昵称 MUST 为「未登录」
- **AND** 月龄文案 MUST 为空
- **AND** 合成身份行 MUST 为「未登录」（无「 · 」）

#### Scenario: 已登录未绑定快照

- **WHEN** 用户已登录且无可用 deviceNo
- **AND** 调用方 watch 展示快照 Provider
- **THEN** 昵称 MUST 为「未绑定宝宝」
- **AND** 月龄文案 MUST 为空
- **AND** 合成身份行 MUST 为「未绑定宝宝」

#### Scenario: 已绑定仍走 L1

- **WHEN** 用户已登录且存在可用 deviceNo，宝宝资料已加载且昵称非空、生日可用
- **THEN** 快照昵称/月龄 MUST 分别与对应该资料调用 L1 原子的结果一致

### Requirement: 已绑定但画像占位时 MUST NOT 展示虚假月龄合成行

When `babyDisplayProvider` (or equivalent identity snapshot) observes a logged-in user with non-empty usable `deviceNo`, but the loaded baby profile is still the unbound placeholder (`id` empty and/or nickname「未绑定宝宝ID」) or otherwise not yet a usable bound profile, the client MUST NOT present the normal bound L1 composition that shows default nickname「宝宝」together with age text「不满1个月啦」as if the baby were bound with a real birth date. The snapshot MUST hide age (`showAge` false or empty age text) until a usable bound profile arrives. Settings MUST NOT show the primary「尚未绑定宝宝ID / 去绑定」CTA solely because profile id is empty while usable `deviceNo` is already present; it MUST treat that as loading/syncing (or error/retry) instead of unbound. 当身份快照观察到已登录且可用 `deviceNo` 非空，但画像仍为未绑定占位（空 id 与/或昵称「未绑定宝宝ID」）或尚非可用绑定画像时，客户端 **不得** 以已绑定 L1 合成行同时展示默认「宝宝」与「不满1个月啦」；在可用绑定画像到达前 **必须** 隐藏月龄。设置中心 **不得** 在可用 `deviceNo` 已存在时仅因画像 id 为空就展示主路径「尚未绑定 / 去绑定」，**必须** 视为同步中或错误重试。

#### Scenario: deviceNo 已有、画像仍占位时顶栏无虚假月龄

- **WHEN** 用户已登录且 `deviceNo` 非空
- **AND** 当前 `settingsBaby` 画像仍为空 id 或昵称为「未绑定宝宝ID」
- **THEN** 身份快照 MUST NOT 展示「不满1个月啦」（或其它基于占位生日的月龄）
- **AND** `showAge` MUST 为 false 或月龄文案为空

#### Scenario: deviceNo 已有时设置不误导去绑定

- **WHEN** 用户已登录且 `deviceNo` 非空
- **AND** 画像仍在加载或仍为占位空 id
- **THEN** 设置中心 MUST NOT 展示与「无 deviceNo」相同的「尚未绑定宝宝ID，点击前往绑定」主 CTA
- **AND** MUST 展示加载/同步中或失败重试态之一

#### Scenario: 有效画像到达后恢复 L1

- **WHEN** 用户已登录、`deviceNo` 非空且画像已加载为有效非空 id
- **THEN** 身份快照 MUST 按既有已绑定路径经 L1 解析昵称与月龄
- **AND** 设置中心 MUST 展示只读/可编辑宝宝资料卡（非绑定 CTA）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: baby-profile-clay-editor-ui -->

### Requirement: Clay-style baby profile edit layout

The baby profile edit screen SHALL present nickname, sex, and birth date on a single large rounded card with soft elevation and a warm gradient page background, visually aligned with the product claymorphism reference (inset fields, pill sex choices, decorative section labels).

编辑宝宝信息页 MUST 使用黏土拟态主卡片承载表单：大圆角、柔和外阴影、页面暖色渐变底；昵称/性别/生日分区标签清晰；不得再使用默认 Material `Card` + `OutlineInputBorder` 作为主视觉。

#### Scenario: Open edit screen

- **WHEN** 用户从设置进入「编辑宝宝信息」且宝宝资料加载成功
- **THEN** 页面 MUST 展示黏土风格主卡片，包含昵称、性别、生日三个区块及保存/取消操作

#### Scenario: Nickname inset field

- **WHEN** 用户查看昵称区
- **THEN** MUST 展示内凹圆角输入条与「请输入昵称」类占位；保存时仍 MUST 校验非空

### Requirement: Sex selection with pill chips

The system SHALL let users choose baby sex using two primary pill controls for male and female, and SHALL still support selecting unknown without using a Material `SegmentedButton` as the primary control.

性别 MUST 以双色胶囊（男/女）为主交互；MUST 仍可保存 `BabySex.unknown`（例如「暂不选择」）；不得再以 Material 分段按钮作为唯一性别控件。

#### Scenario: Select male or female

- **WHEN** 用户点选「男」或「女」胶囊
- **THEN** 保存前内部状态 MUST 更新为对应 `BabySex`，选中态 MUST 有视觉区分（如蓝/粉底）

#### Scenario: Theme updates after sex save

- **WHEN** 用户修改性别并保存成功且未覆盖自定义主题逻辑
- **THEN** 行为 MUST 与既有规则一致：按新性别更新默认主题色

### Requirement: Birthday wheel picker

The system SHALL use a Cupertino-style date wheel for birth date selection on the edit screen and MUST NOT use Material `showDatePicker` as the primary birthday UI.

生日 MUST 通过 **Cupertino 日期滚轮**选择（内嵌于编辑卡片或等价浅色 Sheet）；MUST NOT 以 Material 日历对话框作为唯一入口。可选范围 MUST 仍为 2000-01-01 至今天（本地自然日）。

#### Scenario: Adjust birth date with wheel

- **WHEN** 用户在生日滚轮上调整年/月/日
- **THEN** 表单内展示的日期 MUST 实时更新，且 MUST 落在合法范围内

#### Scenario: Save with wheel-selected date

- **WHEN** 用户滚轮选定生日后点击保存
- **THEN** `BabyProfile.birthDate` MUST 以所选本地自然日写入仓库，与改前保存契约一致

#### Scenario: No material date picker on edit screen

- **WHEN** 用户在编辑宝宝信息页操作生日
- **THEN** 系统 MUST NOT 弹出 Material `showDatePicker` 作为默认交互

### Requirement: Preserve save and cancel semantics

The system SHALL keep existing save, cancel, validation, and toast behavior for baby profile editing aside from visual and birthday control changes.

除 UI 与生日控件外，保存/取消/校验/Toast MUST 与变更前一致：`saveBaby`、失败提示、取消恢复上次加载数据。

#### Scenario: Cancel restores loaded data

- **WHEN** 用户修改表单后点击取消
- **THEN** MUST 恢复为进入页面时加载的昵称、性别、生日，且不调用保存接口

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

### Requirement: Baby profile form SHALL show centered avatar above nickname

The baby profile editor form SHALL display the baby avatar horizontally centered above the nickname field. Tapping that avatar MUST open a local image picker (gallery and/or camera consistent with history event image picking). After a successful pick, the form MUST show the new local image (pending or after save per design) using the baby-avatar-local store.

宝宝信息表单 **必须** 在昵称上方横向居中展示头像；点击头像 **必须** 可选择本地图片（流程对齐事件图片选图）；选中后 **必须** 经宝宝头像本地存储展示。

#### Scenario: 昵称上方居中头像

- **WHEN** 用户打开编辑宝宝信息页且资料加载成功
- **THEN** 主卡片内 MUST 在「宝宝昵称」区块上方居中展示头像（自定义或默认占位）

#### Scenario: 点击头像选图

- **WHEN** 用户点击表单中的宝宝头像并成功选择一张本地图片
- **THEN** 头像展示 MUST 更新为该本地化副本（或等价即时预览后落盘）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: baby-profile-editing -->

### Requirement: 设置中可编辑宝宝资料

The system SHALL allow the user to edit linked baby profile fields (nickname, sex, birth date, and other fields returned by the repository) from the settings experience and SHALL persist changes through the settings repository (mock or API).

#### Scenario: 用户修改昵称并保存

- **WHEN** 用户在设置中心修改宝宝昵称并确认保存
- **THEN** 系统必须将新昵称写回仓库并在返回列表或主页时展示更新后的摘要

#### Scenario: 修改性别影响默认主题

- **WHEN** 用户修改宝宝性别并保存且用户未设置自定义背景覆盖逻辑
- **THEN** 系统必须按新性别应用默认主题色规则（与既有性别主题需求一致）

### Requirement: 表单校验与取消

The system SHALL perform basic validation (非空昵称、合法日期等) before save and SHALL allow canceling edits without persisting.

#### Scenario: 非法日期被拒绝

- **WHEN** 用户输入无法解析为日期的生日字段并尝试保存
- **THEN** 系统必须阻止保存并提示错误原因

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

### Requirement: Baby avatar SHALL be editable from baby profile experience

The system SHALL allow the user to change the local baby avatar from the baby profile edit experience and SHALL persist the local avatar reference so that the prediction header and editor show the updated image after save or successful pick (per store design). Changing avatar MUST NOT require a server round-trip for the image file itself.

用户 **必须** 能在宝宝资料编辑体验中更换本地头像，并 **必须** 持久化本地引用供预测顶栏与编辑页展示；头像文件本身 **不得** 强制走服务端上传。

#### Scenario: 更换头像后各处一致

- **WHEN** 用户在编辑页更换宝宝头像并完成保存/落盘流程后返回预测页
- **THEN** 预测顶栏头像 MUST 展示新本地头像
- **AND** 再次进入编辑页 MUST 仍展示同一头像
---
---
---
---
---
---
---
---
---

<!-- migrated-from: baby-profile-load -->

### Requirement: 宝宝画像 Provider MUST 随 deviceNo 变化重新加载

When the client exposes baby profile for settings and identity display via `settingsBabyProvider` (or equivalent), it MUST depend on the current usable `deviceNo` from `deviceNoNotifierProvider` (or equivalent). When the normalized deviceNo changes (empty↔non-empty or A→B), the provider MUST reload the baby profile and MUST NOT keep serving a previously cached unbound placeholder (`id` empty / nickname「未绑定宝宝ID」) as the terminal state for a now-bound session. After logged-in gateway bootstrap successfully loads a baby profile, the client MUST refresh the same display provider so it matches the bootstrap result (e.g. invalidate), and MUST NOT update only theme/sex side channels while leaving the profile provider stale. 宝宝画像展示 Provider **必须**依赖当前可用 `deviceNo`；规范化 deviceNo 变化时 **必须**重载画像，**不得**在已绑定会话中继续把先前缓存的未绑定占位当作终态；已登录 bootstrap 成功 `loadBaby` 后 **必须**刷新同一展示 Provider，与 bootstrap 结果一致，**不得**只写性别/主题旁路而留下陈旧画像。

#### Scenario: deviceNo 从空变为非空后重载

- **WHEN** 用户已登录，本地 `deviceNo` 从空变为非空
- **THEN** `settingsBabyProvider`（或等价）MUST 重新执行画像加载
- **AND** 成功后返回的 `BabyProfile.id` MUST 为该 deviceNo（或服务端回写的等价 id），MUST NOT 保持空 id 占位

#### Scenario: bootstrap loadBaby 后展示 Provider 一致

- **WHEN** `GatewayBootstrapGate`（或等价）已登录单飞路径成功完成 `loadBaby`
- **THEN** 展示用 `settingsBabyProvider`（或等价）MUST 在此后可读到与本次加载一致的有效画像（经 invalidate/覆写）
- **AND** MUST NOT 仅更新 `babySexProvider` 而让设置中心仍读到空 id 占位

#### Scenario: 真未绑定仍可进绑定

- **WHEN** 用户已登录且规范化 `deviceNo` 仍为空
- **THEN** 设置中心 MUST 仍可展示绑定宝宝入口（与现有未绑定路径一致）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: baby-profile-save -->

### Requirement: 设备号登录渠道持久化

The client SHALL persist the sign-in channel after successful authentication so that subsequent baby-profile saves can select the correct gateway endpoint. 客户端必须在登录成功时写入渠道标识（设备号登录记为 `device`，微信登录记为 `wechat`），并在登出时清除；冷启动恢复会话后仍可读取该标识。

#### Scenario: 胖宝号登录后写入 device 渠道

- **WHEN** 用户通过 `signInWithDeviceNo` 登录成功并完成 token 持久化  
- **THEN** 客户端必须将登录渠道持久化为表示设备号登录的值（例如 `device`）

#### Scenario: 登出后清除渠道

- **WHEN** 用户执行登出  
- **THEN** 客户端必须清除已持久化的登录渠道（或置为与「未登录」一致的状态）

### Requirement: 设备号会话下保存宝宝资料须调用 user/save

The system SHALL call **POST** `/device/app/api/user/save` when saving baby profile from the app while the persisted sign-in channel indicates device-number login. 请求必须使用已授权的 `ApiClient`（Bearer），JSON 字段采用 lowerCamelCase（与现有网关约定一致），并包含后端契约所要求的画像字段（至少包括与当前 `auto_save` 一致的 `birthday` 与 `sex`；若契约有昵称字段则必须包含用户编辑后的昵称）。保存成功后客户端必须按现有逻辑更新本地宝宝资料缓存；若响应 `data` 中含 `deviceNo`/`device_no`，必须继续用于回写本地 `deviceNo` 与 prefs 键。

#### Scenario: 设备号渠道下保存走 user/save

- **WHEN** 当前持久化登录渠道为设备号登录且用户在设置页触发保存宝宝资料  
- **THEN** 客户端必须调用 `POST /device/app/api/user/save` 且不得仅依赖 `auto_save` 完成该次持久化

#### Scenario: 非设备号渠道保持 auto_save

- **WHEN** 当前持久化登录渠道为微信或未知（例如旧版本未写入渠道）  
- **THEN** 客户端保存宝宝资料时必须仍调用现有的 `POST /device/app/api/user/auto_save` 行为（与变更前一致），除非后续规格明确迁移

#### Scenario: 保存失败时提示

- **WHEN** `user/save` 返回业务错误（`code != 0`）  
- **THEN** 客户端必须按现有方式向用户展示错误信息并不得将失败结果当作已成功持久化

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

<!-- migrated-from: baby-share-qr -->

### Requirement: Settings bound baby card SHALL offer QR share without exposing baby ID

When the signed-in user has a usable bound baby profile on the settings center card, the client MUST present a family-share entry (e.g.「出示二维码」/「邀请家人」) that navigates to the baby-share QR screen. The settings baby summary MUST NOT display the raw baby ID / `deviceNo` string, and MUST NOT offer a copy-ID control. Profile fields (avatar, nickname, sex, birth) MAY remain tappable into the existing baby edit route. 已绑定设置宝宝卡 MUST 提供二维码共享入口；MUST NOT 展示或复制宝宝 ID。

#### Scenario: Bound card shows share entry without ID

- **WHEN** 已登录且宝宝画像已绑定并展示在设置中心
- **THEN** 卡片 MUST 提供进入出示二维码页的入口
- **AND** MUST NOT 展示 `ID：…` 或等价 deviceNo 明文
- **AND** MUST NOT 提供「复制 ID」控件

### Requirement: Baby-share screen SHALL show QR for family bind

The client MUST provide a dedicated baby-share screen reachable from the settings bound-baby card. The screen MUST render a QR code whose payload is `pangbao:baby:<deviceNo>` for the current bound device, MUST show short steps that a family member opens bind-baby and scans (camera or album), and MUST NOT show the raw `deviceNo`/宝宝 ID to the user. The screen MUST NOT provide save-image or system-share-image actions. 出示页 MUST 展示约定载荷二维码与扫码步骤；MUST NOT 露出 ID；MUST NOT 提供保存/分享图片。

#### Scenario: Share screen shows QR without ID or share buttons

- **WHEN** 已绑定用户打开出示二维码页
- **THEN** 页面 MUST 展示可扫描的二维码（载荷为 `pangbao:baby:` + 当前 deviceNo）
- **AND** MUST 说明家人通过扫一扫或相册选码绑定
- **AND** MUST NOT 展示宝宝 ID 明文
- **AND** MUST NOT 提供保存图片或系统分享图片按钮

#### Scenario: Unbound cannot use share screen as primary path

- **WHEN** 用户未绑定（无可用 deviceNo）
- **THEN** 客户端 MUST NOT 将出示二维码作为未绑定主路径（应继续引导绑定/创建）
---

<!-- migrated-from: user-facing-baby-id-terminology -->

### Requirement: 用户可见术语统一为宝宝ID

The system MUST use "宝宝ID" terminology in user-facing copy instead of device terminology, including mapped API and WebSocket error messages. 在 App 用户可见的页面文案、提示文案与错误提示（**含** API envelope `message` 与 WS error 经映射后的 Toast）中，系统必须使用「宝宝ID」或等价宝宝语义，不得向用户展示「设备ID」「设备号未注册」「deviceNo」等设备导向术语。

#### Scenario: 绑定页面展示宝宝ID术语

- **WHEN** 用户进入宝宝信息绑定页面并查看输入提示与操作文案
- **THEN** 页面展示「宝宝ID」相关文案，不出现「设备ID」字样

#### Scenario: 设置与提示文案不暴露设备术语

- **WHEN** 用户在设置页查看绑定状态、切换账号提示或接收相关错误提示
- **THEN** 所有面向用户的文案使用宝宝语义，不出现「设备」或「deviceNo」术语

#### Scenario: API 失败 Toast 使用宝宝语义

- **WHEN** 绑定宝宝 ID 失败且服务端 message 含设备未注册语义
- **THEN** Toast **必须**为「宝宝ID未绑定」

### Requirement: 协议字段保持兼容

The system SHALL keep protocol field names unchanged while updating user-facing copy.
在完成用户可见文案统一的同时，系统必须保持 API 协议字段与内部协议映射不变（例如 `deviceNo` / `device_no`），避免后端兼容性风险。

#### Scenario: 文案调整后协议请求不变

- **WHEN** 用户执行绑定、创建、历史查询等依赖标识编码的操作
- **THEN** 客户端仍按现有协议发送和解析 `deviceNo` / `device_no` 字段

### Requirement: 服务端设备注册错误映射为宝宝ID语义

The client MUST map server messages that refer to unregistered devices into user-facing baby-ID copy. 当 API 或 WebSocket 返回含「设备未注册」「请先注册设备号」等后端字样的 `message` 时，客户端面向用户的 Toast **必须**展示 **「宝宝ID未绑定」**（或等价宝宝语义），**不得**原样展示「设备号未注册」等设备导向文案。

#### Scenario: 绑定不存在的宝宝 ID

- **WHEN** `bindwx` 返回业务失败且 `message` 含「设备未注册」或「请先注册设备号」
- **THEN** Toast **必须**显示「宝宝ID未绑定」
- **AND** **不得**显示「设备未注册，请先注册设备号」

#### Scenario: 其它接口同类错误

- **WHEN** 任意用户可见 API 失败 `message` 匹配设备未注册类模板（实现维护映射表）
- **THEN** Toast **必须**使用宝宝ID语义文案

### Requirement: WS 鉴权失败的用户文案

When displaying history WebSocket `type: error` messages to users after token sync, the client MUST map gateway device wording to baby-binding guidance where applicable. 历史 WebSocket 返回 `type: error` 且需 Toast 时，若 message 为「未绑定设备，无法订阅历史推送」，客户端**必须**映射为宝宝绑定/重新登录类宝宝语义（不得原样展示「未绑定设备」设备术语）；若 token 已 refresh 仍失败，Toast **不得**含「设备号未注册」等设备导向用语。

#### Scenario: WS error 帧 Toast

- **WHEN** 历史 WS 收到 `type: error` 且 `message` 为网关原文
- **THEN** Toast **必须**经 `normalizeUserFacingApiMessage`（或等价）再展示
- **AND** **不得**向用户展示「设备号未注册」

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
