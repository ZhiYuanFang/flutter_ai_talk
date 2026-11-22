# ui-shell

## Purpose

横切 UI 壳层，覆盖主题、玻璃浮层、弹框生命周期、AI 思考窗、相对自然日词与共享视觉原子。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: ai-thinking-pane -->

### Requirement: Scrollable AI thinking body SHALL use shared AiThinkingPane

Whenever the client renders **agent streaming or expandable full thinking text inside a vertically scrollable region**, the client MUST use the shared `AiThinkingPane` widget (or the single public equivalent under `app/lib/ui/widgets/`). Feature modules MUST NOT introduce a parallel scroll-follow implementation for AI thinking bodies. Non-scroll surfaces (e.g. single-line voice subtitles, non-scroll placeholders) are out of scope.

凡以**可纵向滚动区域**展示 agent 流式或展开后的完整思考正文时，客户端 **必须** 使用共享 `AiThinkingPane`（或 `app/lib/ui/widgets/` 下唯一公开等价物）；feature **不得** 再实现平行的思考跟滚。非滚动表面不适用本条。

#### Scenario: 新可滚动思考 UI 必须复用

- **WHEN** 新增或修改某处 UI 以可滚动区域展示 AI 思考正文
- **THEN** 实现 MUST 使用共享 `AiThinkingPane`
- **AND** MUST NOT 在 feature 内新建独立的 ScrollController 跟底逻辑复制品

### Requirement: AiThinkingPane SHALL follow bottom until user scrolls up

While `followLatest` is true, when the thinking `text` grows, the pane MUST scroll so the latest content remains visible (typically `jumpTo(maxScrollExtent)` after layout). When the user scrolls up such that the viewport is farther from the bottom than a small threshold, the pane MUST set `followLatest` to false and MUST show a floating control that scrolls down. Tapping that control MUST set `followLatest` to true and scroll to the bottom. Scrolling back near the bottom by user gesture MUST NOT by itself restore `followLatest`.

`followLatest` 为真时，`text` 增长 **必须** 跟滚使最新内容可见。用户上翻超过离底阈值时 **必须** 暂停跟滚并显示回底控件；点击控件 **必须** 恢复跟滚并滚到底。用户手势自行滑回近底 **不得** 单独恢复 `followLatest`。

#### Scenario: 流式默认跟底

- **WHEN** 思考正文持续追加且用户未上翻
- **THEN** 可视区域 MUST 保持展示最新追加内容

#### Scenario: 上翻暂停并显示回底钮

- **WHEN** 用户将思考区上翻至离底部超过阈值
- **THEN** 后续 `text` 增长 MUST NOT 强制打乱用户当前阅读位置
- **AND** UI MUST 在思考区底部附近展示向下回底控件

#### Scenario: 仅按钮恢复跟滚

- **WHEN** 跟滚已暂停
- **AND** 用户自行滑动使视口接近底部但未点击回底控件
- **THEN** `followLatest` MUST 仍为 false，回底控件 MUST 仍可见
- **WHEN** 用户点击回底控件
- **THEN** 客户端 MUST 滚到底部并恢复自动跟滚，且 MUST 隐藏回底控件

### Requirement: Jump-to-bottom control color SHALL use accent or theme primary

The floating jump-to-bottom control MUST use the caller-supplied feature/accent color when provided; when no accent is supplied, it MUST use `ColorScheme.primary`. The control MUST remain readable (adequate contrast for the icon/label on its fill).

回底控件 **必须** 优先使用调用方传入的功能/强调色；未传入时 **必须** 使用 `ColorScheme.primary`；图标/文案 **必须** 保持可读对比度。

#### Scenario: 传入功能色

- **WHEN** `AiThinkingPane` 收到非空 accent/功能色
- **THEN** 回底控件主色 MUST 为该色（或以其为填充主色）

#### Scenario: 未传功能色

- **WHEN** 未传入 accent/功能色
- **THEN** 回底控件主色 MUST 为当前主题 `ColorScheme.primary`

### Requirement: Feeding analysis and growth trajectory SHALL use AiThinkingPane

The feeding-record analysis workspace and the growth-trajectory workspace MUST render their streaming thinking bodies via `AiThinkingPane` and MUST NOT keep separate private thinking scroll panes that omit follow/pause/jump behavior.

喂养记录分析与成长轨迹工作区的流式思考正文 **必须** 经 `AiThinkingPane` 展示，**不得** 保留缺少跟滚/暂停/回底行为的私有思考滚动条。

#### Scenario: 喂养分析流式跟底

- **WHEN** 用户在喂养记录分析页触发分析且 thinking 流式增长超过限高
- **THEN** 思考区 MUST 跟滚展示最新文案，直至用户上翻暂停

#### Scenario: 成长轨迹流式跟底

- **WHEN** 用户在成长轨迹预测页触发预测且 thinking 流式增长超过限高
- **THEN** 思考区 MUST 与喂养分析同一跟滚/暂停/回底语义
---
---
---
---
---
---
---
---
---

<!-- migrated-from: app-bottom-sheet-layout -->

### Requirement: 底部弹框最大高度为屏幕三分之二

All modal bottom sheets launched from the app bottom MUST constrain their visible content height to at most two-thirds (2/3) of the screen height. **所有**自底部弹出的 `showModalBottomSheet`（或等价）内容区 **必须**满足 `maxHeight ≤ screenHeight × 2/3`。共享 helper（如 `AppAdaptiveBottomSheet`）在计算内容区 max 高度时 MUST 先扣除 bottom safe padding / `bottomExtraPadding`，且 MUST NOT 使「比例上限 + 额外 bottom padding」之和小于子内容固有高度而导致 `RenderFlex` overflow。

#### Scenario: 内容超出最大高度

- **WHEN** Sheet 内容固有高度大于屏幕 2/3
- **THEN** 客户端 MUST 将 Sheet 高度限制在 2/3 屏内，且 MUST 在内部提供可滚动区域承载溢出内容

#### Scenario: 内容少于最大高度

- **WHEN** Sheet 内容固有高度小于屏幕 2/3
- **THEN** Sheet 实际高度 MUST 等于内容高度（加 safe area / 键盘 inset），且 MUST NOT 固定占满 2/3 屏

#### Scenario: 横屏小选项 sheet 不得 overflow

- **WHEN** 设备为横屏且用户打开仅含少量选项（如两个 `ListTile`）的玻璃 bottom sheet（UCG 发布入口、拍摄子 sheet、历史编辑媒体入口）
- **THEN** Sheet MUST 完整展示全部选项
- **AND** MUST NOT 抛出 `RenderFlex overflowed` 或裁切底部行

### Requirement: 共享自适应布局组件

The client SHALL provide a shared layout helper (e.g. `AppAdaptiveBottomSheet`) used by bottom sheets to enforce the max-height and intrinsic-height rules consistently. 新建与迁移的 Sheet **应该**通过该 helper 或等价约束实现，避免各文件重复硬编码 `height: screen * 2/3`。

#### Scenario: 事件目录 picker 迁移

- **WHEN** 用户打开 `showEventCatalogPickerSheet`
- **THEN** Sheet MUST 遵循 max 2/3 与内容自适应规则（不得无条件固定 `SizedBox(height: 2/3)`）

#### Scenario: number 添加 Sheet

- **WHEN** 用户打开 `showHomeNumberEventSheet`
- **THEN** Sheet MUST 在内容较少时自适应高度，且 MUST NOT 超过 2/3 屏

#### Scenario: 历史编辑 Sheet

- **WHEN** 用户打开历史记录编辑 Sheet
- **THEN** Sheet MUST 使用与上述一致的布局约束

#### Scenario: 回复展示 Sheet

- **WHEN** 用户打开 `showHomeReplyBottomSheet`
- **THEN** Sheet MUST 将整体 max 高度设为 2/3 屏（取代或对齐现有 55% 内容区特例），内容少时仍自适应

### Requirement: 键盘与安全区内边距

The shared bottom sheet layout MUST account for `viewInsets` (keyboard) and bottom safe padding so fields remain reachable without breaking the max-height rule.

#### Scenario: 备注输入聚焦

- **WHEN** Sheet 内 TextField 获得焦点且键盘弹出
- **THEN** 布局 MUST 增加 bottom inset padding，且 MUST NOT 使 Sheet 可见区域超过 2/3 屏与键盘占用的合理组合（内容可内滚）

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

<!-- migrated-from: app-glass-overlay -->

### Requirement: Unified glass bottom sheet entry

The client SHALL provide a single shared function (e.g. `showGlassAdaptiveBottomSheet`) as the preferred entry for modal bottom sheets that use glassmorphism chrome. 客户端 MUST 提供统一的玻璃 Bottom Sheet 入口；调用方 MUST 通过该入口获得透明 `showModalBottomSheet` 外层、统一半透明遮罩、最大高度约束，以及默认包裹的 `HistoryEditGlassPanel`（可通过参数关闭包裹）。

#### Scenario: Opening catalog picker

- **WHEN** the user opens the event catalog child picker sheet
- **THEN** the sheet MUST be presented via the glass overlay entry and MUST NOT use a solid theme-blend Material sheet background as the visible panel

#### Scenario: Transparent outer chrome

- **WHEN** any feature calls the glass bottom sheet entry with default options
- **THEN** the modal bottom sheet background MUST be transparent and the visible rounded panel MUST be the inner glass panel

#### Scenario: Max height preserved

- **WHEN** sheet content exceeds the configured max height fraction (default two-thirds of screen height)
- **THEN** the layout MUST cap height and MUST allow internal scrolling without exceeding the cap

### Requirement: Unified glass centered dialog entry

The client SHALL provide a shared centered dialog entry (e.g. `showGlassDialog`) that wraps content in `HistoryEditGlassPanel` with consistent barrier and padding. 居中模态对话框 MUST 通过共享玻璃 Dialog 入口展示；视觉 MUST 与底部玻璃 Sheet 使用同一 `HistoryEditGlassPanel` 规范（磨砂、渐变、描边、固定浅色前景）。

#### Scenario: Settings confirmation

- **WHEN** the user triggers a destructive or settings confirmation that previously used `AlertDialog`
- **THEN** the UI MUST present a centered glass panel via the shared dialog entry instead of a default Material `AlertDialog` surface

#### Scenario: Active timing reminder

- **WHEN** the active timing reminder is shown after adding a record
- **THEN** it MUST use the shared glass dialog entry while preserving centered placement and existing stop/select behavior

### Requirement: Glass overlay readable foreground

The glass overlay entries SHALL render primary text and labels with the same fixed light foreground tokens as history edit sheets. 玻璃弹层内的标题、正文、列表项主文字 MUST 使用 `historyEditGlassTextColor` / `historyEditGlassLabelColor`（或 `HistoryEditGlassPanel` 静态色），MUST NOT 随 shell 浅色主题变为深色而导致对比不足。

#### Scenario: Catalog picker list on glass

- **WHEN** the catalog picker lists folder and leaf rows inside the glass sheet
- **THEN** row titles and breadcrumbs MUST remain readable on the tinted glass background

### Requirement: Optional event accent on glass shell

The glass overlay entries MUST accept an optional event accent color passed to `HistoryEditGlassPanel` for gradient tinting. 调用方 MUST 可将事件品牌色传入玻璃面板以染色底部渐变；未传入时 MUST 使用主题 primary 作为 accent。

#### Scenario: Number event sheet accent

- **WHEN** the number event add sheet is opened for a branded event
- **THEN** the glass panel gradient MUST reflect that event color when accent is supplied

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

<!-- migrated-from: app-status-banner -->

### Requirement: App SHALL fetch status banner from STATUS_BASE_URL on home entry

客户端 MUST 通过 `--dart-define=STATUS_BASE_URL` 配置独立基址（`AppEnv.statusBaseUrl`），与 `API_BASE_URL` 分离。进入 `/home` 后 MUST 在 postFrameCallback 发起 `GET {statusBaseUrl}/app/api/status/banner`（无鉴权），**未登录用户 MUST 同样执行**。拉取 MUST **先于**版本更新弹窗。

#### Scenario: logged out user sees maintenance

- **WHEN** 用户未登录且 status 返回 `active=true`
- **THEN** 主页 MUST 展示维护弹窗

### Requirement: dismissible banner SHALL support never-again with contentKey

当 `dismissible=true` 时，弹窗 MUST 可关闭并 MAY 勾选「不再提示」。勾选关闭时 MUST 将 `contentKey`（`trim(title)+\n+trim(message)`）写入 SharedPreferences。当 `dismissible=false` 时，弹窗 MUST NOT 可点遮罩关闭，MUST 仅提供「刷新」；刷新后若 inactive MUST 关闭弹窗。

#### Scenario: same content re-activated

- **WHEN** 用户已对某 contentKey 勾选不再提示，且服务端再次 `active=true` 且文案未变
- **THEN** 客户端 MUST NOT 再次展示该弹窗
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

<!-- migrated-from: app-theme-customization -->

### Requirement: Settings SHALL offer classic and night sky presets plus arbitrary custom color

The shared theme palette sheet（opened from home-shell palette actions）MUST expose fixed presets for「经典」and「夜空」**when** `theme_schedule_enabled` is `false`. When `theme_schedule_enabled` is `false`, the sheet MUST show a custom color picker（HSV or equivalent）by default and MUST allow picking any ARGB color as a custom background seed; selecting or changing a custom color MUST select the「彩色」baseline. When `theme_schedule_enabled` is `true`, the sheet MUST NOT show「经典」「夜空」「彩色」swatches, MUST NOT show the custom color picker, and MUST NOT show a disabled-custom-color hint caption; only the sheet title, auto-night toggle（UI label「自动入夜」）, and schedule caption remain for theme controls. The app MUST NOT limit custom color selection to a fixed list of six soft swatches. Restoring classic MUST be done by tapping「经典」（only available while schedule is off）. The settings screen MUST NOT host this theme preset UI. 公用主题调色 Sheet 在自动入夜**关闭**时 MUST 提供「经典」「夜空」「彩色」与默认可见色盘；**开启**时 MUST NOT 展示上述色块、色盘或「不可自定义」类提示，仅保留标题、开关与时段文案。不得限死六色 soft swatch。恢复经典须在调度关闭时点「经典」。设置页 MUST NOT 再承载该主题预设 UI。

#### Scenario: 选择经典

- **WHEN** `theme_schedule_enabled=false` 且用户在公用主题 Sheet 点击「经典」预设
- **THEN** App SHALL 清除自定义 seed 并应用 `classicLightBundle`（按宝宝性别主色）
- **AND** App SHALL 持久化基线

#### Scenario: 选择夜空为基线

- **WHEN** `theme_schedule_enabled=false` 且用户在公用主题 Sheet 点击「夜空」预设
- **THEN** App SHALL 持久化 `ThemePreset.nightSky` 作为基线
- **AND** 若当前不在 19:00–05:00 窗口或自动入夜已关闭 App SHALL 立即展示夜空

#### Scenario: 色盘选择任意色

- **WHEN** `theme_schedule_enabled=false` 且用户在 Sheet 默认可见的色盘中选择或变更颜色
- **THEN** App SHALL 持久化 `preset=null` 与所选 seed
- **AND** App SHALL 根据 seed 亮度推导浅色或深色 shell bundle
- **AND** 「彩色」选中态 SHALL 自动生效

#### Scenario: 自动入夜开启时隐藏全部色选

- **WHEN** `theme_schedule_enabled=true` 且用户打开主题 Sheet
- **THEN** UI MUST NOT 展示「经典」「夜空」「彩色」色块
- **AND** UI MUST NOT 展示自定义色盘
- **AND** UI MUST NOT 展示「自动夜空/自动入夜开启时不可自定义颜色」类提示文案
- **AND** 「自动入夜」开关与 `19:00–05:00` 时段文案 MUST 仍可见可操作

#### Scenario: 设置页无主题预设区

- **WHEN** 用户打开设置页
- **THEN** UI SHALL NOT 展示原设置页主题预设 swatch / 设置页内主题色盘区块

### Requirement: Legacy soft presets SHALL migrate to custom seed on load

When loading persisted preferences where `preset` is one of `softBlue`, `softPink`, `softGreen`, `softYellow`, `softGrey`, or `softPurple`, the app MUST migrate to `preset=null` with `seed` equal to the former swatch color and rewrite storage.

加载旧版 soft preset 时须迁移为自定义 seed 并回写持久化。

#### Scenario: 升级用户 softPink
- **WHEN** 磁盘上存 preset=softPink
- **THEN** 冷启动加载后基线 SHALL 等价于 preset=null 且 seed 为原 softPink 色值
- **AND** App SHALL 回写迁移后的偏好

### Requirement: Female classic primary color SHALL be rose red

When `BabySex.female` and classic light theme applies, `sexPrimary` MUST resolve to green `#2CB771` (`0xFF2CB771`). 女性宝宝经典浅色主题的主色 MUST 为 `#2CB771`（不再使用玫瑰红 `#E91E63`）。

#### Scenario: 女宝经典主题

- **WHEN** 用户基线为经典且宝宝性别为女且未使用覆盖性别默认的自定义 seed
- **THEN** 主题 primary 与经典 shell tint SHALL 基于 `#2CB771` seed 推导

### Requirement: Settings SHALL expose auto night sky toggle on theme section header

The「自动夜空」toggle MUST appear in the shared theme palette sheet and MUST NOT appear as a settings-page theme section header row. The toggle MUST bind to persisted `theme_schedule_enabled` and MUST immediately update in-memory providers and persist the preference. 「自动夜空」开关 MUST 出现在公用主题调色 Sheet 内，MUST NOT 再作为设置页主题标题行控件。开关 MUST 绑定持久化偏好，切换 MUST 即时生效并写盘。

#### Scenario: Sheet 内展示开关

- **WHEN** 用户打开公用主题 Sheet
- **THEN** Sheet 内 SHALL 显示「自动夜空」与 Switch

#### Scenario: 切换开关持久化

- **WHEN** 用户切换「自动夜空」Switch
- **THEN** App SHALL 写入 `theme_schedule_enabled` 并刷新生效主题

### Requirement: Custom color picker SHALL be collapsible behind a colorful swatch

When `theme_schedule_enabled` is `false`, the shared theme palette sheet MUST show「彩色」alongside「经典」and「夜空」, and MUST show the HSV（or equivalent）color picker by default without requiring a prior tap on「彩色」to expand. Selecting or changing a color in the picker MUST select the custom（彩色）baseline. Selecting classic or night sky MUST update the selected preset chip accordingly. When `theme_schedule_enabled` is `true`,「彩色」and the color picker MUST NOT be mounted. 自动入夜关闭时，公用 Sheet MUST 展示「彩色」与经典/夜空，且色盘 MUST 默认可见；开启时 MUST NOT 挂载彩色与色盘。

#### Scenario: 默认展示色盘

- **WHEN** `theme_schedule_enabled=false` 且用户打开主题 Sheet
- **THEN** 自定义色盘 SHALL 默认可见

#### Scenario: 改色选中彩色

- **WHEN** 用户在默认可见色盘中变更颜色
- **THEN** 「彩色」SHALL 为选中态且基线 SHALL 为自定义 seed

#### Scenario: 开启调度不展示彩色入口

- **WHEN** `theme_schedule_enabled=true` 且用户打开主题 Sheet
- **THEN** UI MUST NOT 展示「彩色」色块与色盘

### Requirement: Auto night sky toggle MUST show schedule window caption

In the shared theme palette sheet, directly beneath the「自动夜空」label and adjacent to its Switch, the UI MUST always show a secondary caption whose text is exactly `19:00–05:00`. The caption MUST remain visible whether `theme_schedule_enabled` is `true` or `false`. The caption MUST NOT imply that the window is user-editable. 公用主题调色 Sheet 中，「自动夜空」标签正下方、与 Switch 同一控件组内，MUST 始终展示次级文案，文本精确为 `19:00–05:00`；无论自动夜空开或关均可见；不得暗示时段可编辑。

#### Scenario: 打开 Sheet 可见时段

- **WHEN** 用户打开公用主题调色 Sheet
- **THEN** 「自动夜空」标签下方 SHALL 显示文案 `19:00–05:00`

#### Scenario: 关闭自动夜空仍显示时段

- **WHEN** `theme_schedule_enabled=false` 且用户打开公用主题调色 Sheet
- **THEN** 时段文案 `19:00–05:00` SHALL 仍可见

#### Scenario: 开启自动夜空仍显示时段

- **WHEN** `theme_schedule_enabled=true` 且用户打开公用主题调色 Sheet
- **THEN** 时段文案 `19:00–05:00` SHALL 仍可见
---
---
---
---
---
---
---
---

### Requirement: Classic preset swatch SHALL preview sex primary color

When the classic preset swatch is visible in the shared theme palette sheet, its fill color MUST be `sexPrimary` for the current `babySexProvider` value（male `#0D47A1`, female `#2CB771`, unknown `#455A64`）. The swatch MUST NOT use a fixed near-white placeholder such as `#F5F5F5`. 经典色块可见时填充色 MUST 为当前宝宝性别的 `sexPrimary`，MUST NOT 使用固定近白占位色。

#### Scenario: 男宝经典色块

- **WHEN** `theme_schedule_enabled=false` 且 `babySexProvider` 为 male 且用户打开主题 Sheet
- **THEN** 「经典」色块填充色 MUST 为 `#0D47A1`

#### Scenario: 女宝经典色块

- **WHEN** `theme_schedule_enabled=false` 且 `babySexProvider` 为 female 且用户打开主题 Sheet
- **THEN** 「经典」色块填充色 MUST 为 `#2CB771`

#### Scenario: 未填性别经典色块

- **WHEN** `theme_schedule_enabled=false` 且 `babySexProvider` 为 unknown 且用户打开主题 Sheet
- **THEN** 「经典」色块填充色 MUST 为 `#455A64`
---

<!-- migrated-from: app-theme-schedule -->

### Requirement: App SHALL apply night sky theme during evening hours

Using the device local timezone, the app MUST apply `ThemePreset.nightSky` visual bundle when local time is in `[19:00, 24:00)` or `[00:00, 05:00)`. Outside that window, the app MUST apply the user's saved theme baseline from settings (`ThemePreferences`).

应用须按设备本地时间：19:00 至次日 05:00 展示夜空主题；其余时段展示用户在设置中保存的主题基线。

#### Scenario: 晚间自动夜空
- **WHEN** 本地时间为 19:00 或之后且早于 24:00
- **THEN** App 全局主题 SHALL 使用夜空 preset（`nightSkyBundle`）

#### Scenario: 凌晨仍夜空
- **WHEN** 本地时间为 00:00 至 04:59
- **THEN** App 全局主题 SHALL 仍为夜空 preset

#### Scenario: 清晨恢复用户设置
- **WHEN** 本地时间为 05:00 或之后且早于 19:00
- **THEN** App SHALL 应用 `ThemePreferences` 中持久化的 preset/自定义 seed
- **AND** App MUST NOT 强制夜空

### Requirement: User theme settings SHALL persist as baseline unaffected by schedule

Changes in the settings theme picker MUST write to persistent `ThemePreferences` as the user's baseline. Scheduled night overlay MUST NOT overwrite persisted baseline storage. The settings UI selection state MUST reflect the baseline for classic and night sky swatches. When `theme_schedule_enabled` is `true`, the settings UI MUST NOT expose custom color picking controls; existing custom seed on disk MUST remain until the user selects classic or night sky baseline while schedule is off, or selects classic while schedule is on.

设置页改色须写入持久化基线；定时夜空不得覆盖基线存储。自动夜空开启时设置页不得提供自定义选色控件；磁盘上已有自定义 seed 须保留直至用户主动改选经典或夜空（关自动夜空时可选自定义）。

#### Scenario: 设置页改色更新基线
- **WHEN** 用户在设置页选择经典或夜空 preset
- **THEN** App SHALL 持久化该选择作为基线

#### Scenario: 自动夜空开启时不可改自定义色
- **WHEN** `theme_schedule_enabled=true` 且用户打开设置页主题区
- **THEN** UI SHALL NOT 展示彩色 swatch 与 HSV 色盘
- **AND** 用户 SHALL 仍可选择经典或夜空作为基线

#### Scenario: 自动夜空关闭后可选自定义色
- **WHEN** `theme_schedule_enabled=false` 且用户打开设置页主题区
- **THEN** UI SHALL 展示经典、夜空与彩色 swatch
- **AND** 用户 SHALL 可通过色盘选择并持久化自定义 seed

#### Scenario: 开启自动夜空不删除已有自定义基线
- **WHEN** 用户基线已为自定义 seed 且用户保持或开启「自动夜空」
- **THEN** App MUST NOT 仅因开启自动夜空而清除持久化自定义 seed
- **AND** 05:00–19:00 生效主题 SHALL 仍可使用该自定义 seed

### Requirement: Theme schedule SHALL re-evaluate on resume and periodic tick

The app MUST re-evaluate effective vs baseline theme when the app resumes to foreground and at least once per minute while running.

App 恢复前台与运行中周期检查须重新计算生效主题。

#### Scenario: 后台跨过 19 点
- **WHEN** App 在 18:50 进入后台并于 19:10 恢复前台
- **THEN** App SHALL 在恢复后展示夜空生效主题

#### Scenario: 后台跨过 5 点
- **WHEN** App 在夜空生效主题下于 04:50 进入后台并于 05:10 恢复前台
- **THEN** App SHALL 在恢复后展示用户基线主题

### Requirement: App SHALL apply night sky theme during evening hours with unified formula

When `theme_schedule_enabled` is `true`, using the device local timezone, the app MUST apply `ThemePreset.nightSky` visual bundle when local time is in `[19:00, 24:00)` or `[00:00, 05:00)`. Outside that window, the app MUST apply the user's saved theme baseline from settings (`ThemePreferences`). When `theme_schedule_enabled` is `false`, the app MUST NOT apply time-based night sky override. The schedule MUST NOT skip or branch when the user's baseline is already night sky; the same formula applies in all cases (when baseline is night sky, evening application is visually unchanged).

当自动夜空开启时，应用须按设备本地时间统一公式切换：19:00 至次日 05:00 生效夜空；其余时段生效用户基线。自动夜空关闭时不得再按时间强制夜空；用户基线已为夜空时仍走同一调度路径。

#### Scenario: 晚间自动夜空
- **WHEN** `theme_schedule_enabled=true` 且本地时间为 19:00 或之后且早于 24:00
- **THEN** App 全局生效主题 SHALL 使用夜空 preset（`nightSkyBundle`）

#### Scenario: 凌晨仍夜空
- **WHEN** `theme_schedule_enabled=true` 且本地时间为 00:00 至 04:59
- **THEN** App 全局生效主题 SHALL 仍为夜空 preset

#### Scenario: 清晨恢复用户基线
- **WHEN** `theme_schedule_enabled=true` 且本地时间为 05:00 或之后且早于 19:00
- **THEN** App SHALL 应用 `ThemePreferences` 中持久化的 preset/自定义 seed 作为生效主题

#### Scenario: 用户基线已为夜空时晚间无视觉变化
- **WHEN** `theme_schedule_enabled=true` 且用户持久化基线为 `ThemePreset.nightSky` 且本地时间为 20:00
- **THEN** 生效主题 SHALL 仍为夜空 preset
- **AND** App MUST 使用与基线夜空相同的统一调度路径（不得跳过定时分支）

#### Scenario: 关闭自动夜空后晚间不强制
- **WHEN** `theme_schedule_enabled=false` 且本地时间为 21:00
- **THEN** App SHALL 应用用户基线而非强制夜空

### Requirement: User SHALL be able to disable scheduled night sky theme

The app MUST persist a boolean `theme_schedule_enabled` preference. When the preference key is **absent** (never written), the app MUST treat `theme_schedule_enabled` as **`false`**. When `theme_schedule_enabled` is `false`, the app MUST always apply the user's saved theme baseline and MUST NOT force night sky based on local time. When `true`, the existing 19:00–05:00 night sky schedule MUST apply.

应用须持久化「是否启用自动夜空」。**键不存在时默认为关**。关闭后须始终应用用户基线、不得再按本地时间强制夜空；开启时仍按 19:00–05:00 调度。

#### Scenario: 新用户默认关闭自动夜空
- **WHEN** 用户从未写入 `theme_schedule_enabled`
- **THEN** App SHALL 视为自动夜空已关闭
- **AND** 任意本地时间生效主题 SHALL 等于用户主题基线

#### Scenario: 关闭自动夜空后全天基线
- **WHEN** 用户在设置页关闭「自动夜空」
- **THEN** App SHALL 持久化 `theme_schedule_enabled=false`
- **AND** 任意本地时间生效主题 SHALL 等于用户基线（含自定义 seed）

#### Scenario: 重新开启自动夜空
- **WHEN** 用户将「自动夜空」从关切为开
- **THEN** App SHALL 持久化 `theme_schedule_enabled=true`
- **AND** 若当前处于 19:00–05:00 App SHALL 立即应用夜空生效主题

#### Scenario: 已开启用户不受影响
- **WHEN** 磁盘已持久化 `theme_schedule_enabled=true`
- **THEN** App SHALL 继续按 19:00–05:00 调度夜空
- **AND** App MUST NOT 因本变更将已有用户改为关闭

#### Scenario: 开启自动夜空且基线为自定义色
- **WHEN** `theme_schedule_enabled=true` 且持久化基线为自定义 seed（`preset=null`）
- **AND** 本地时间为 10:00（白天窗口）
- **THEN** 生效主题 SHALL 仍为该自定义 seed bundle
- **AND** 本地时间为 21:00 时生效主题 SHALL 为夜空 preset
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

<!-- migrated-from: app-transient-top-hint -->

### Requirement: 顶部居中轻提示位置

The client MUST show transient user messages as a floating hint centered horizontally below the top safe area. 所有「Toast 类」短时文案反馈**必须**以悬浮轻提示形式展示在屏幕**水平正中**、**顶部安全区下方**（约 12 logical px 间距），**不得**使用默认底部 SnackBar 位置。

#### Scenario: 展示位置

- **WHEN** 调用方触发任意 Toast 类提示
- **THEN** 提示容器必须在顶部安全区之下、水平居中，且不得遮挡底部输入主操作区为首选布局

### Requirement: 圆角雾面视觉

The hint MUST use a rounded frosted-glass style background with very low opacity. 轻提示**必须**使用**圆角**（约 12 logical px）容器；背景**必须**为「几乎看不见」的雾面（主题前景或 shell 色 **约 8–12% 不透明度** 或等效 alphaBlend），**不得**使用实心 Material 默认 SnackBar 色块。

#### Scenario: 雾面背景

- **WHEN** 轻提示显示
- **THEN** 用户应能透过背景隐约看到后方内容，且正文在深色/浅色 shell 上均清晰可读

#### Scenario: 文字样式

- **WHEN** 轻提示显示
- **THEN** 正文**必须**使用主题 `onShell`（或等价前景语义色），**不得**硬编码与当前主题无关的固定色

### Requirement: 停留时长分档

The system MUST dismiss success or informational hints after 1 second and error hints after 2 seconds. **成功/信息类**提示**必须**在 **1 秒**内自动消失；**错误类**提示**必须**在 **2 秒**内自动消失。

#### Scenario: 信息类 1 秒

- **WHEN** 提示为成功或中性信息（如「已记录」「已保存」）
- **THEN** 可见时长**必须**为 1s（1000ms）量级

#### Scenario: 错误类 2 秒

- **WHEN** 提示为错误（API 业务失败、网络异常、表单校验失败等）
- **THEN** 可见时长**必须**为 2s（2000ms）量级

### Requirement: 统一入口与顶替

The client MUST route all transient toast messages through a single API and MUST replace any currently visible hint. 所有 Toast 类反馈**必须**经统一 API（如 `showAppToast`）展示；新提示出现时**必须**关闭当前未消失的提示，**不得**多条堆叠。

#### Scenario: apiToast 通路

- **WHEN** `apiToastProvider`（或等价总线）收到非空文案
- **THEN** 必须通过统一顶部轻提示展示，而非默认 `SnackBar(content: Text)` 底部样式

#### Scenario: 连点顶替

- **WHEN** 用户短时间内连续触发多条提示
- **THEN** 仅显示最新一条（旧条被顶替或清除）

### Requirement: 迁移范围

All previous short SnackBar usages for user feedback MUST be migrated except modal dialogs. 原先各页面直接 `ScaffoldMessenger.showSnackBar` 的**短时文案****必须**迁移至本轻提示；**Dialog**、版本更新弹窗等**不在**本需求范围内。

#### Scenario: 主页与仓储

- **WHEN** Repository 或主页通过 toast 总线提示错误/成功
- **THEN** 必须使用本顶部轻提示及对应 tone 时长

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

<!-- migrated-from: app-visual-tokens -->

### Requirement: AppVisualTokens ThemeExtension

The app SHALL expose an `AppVisualTokens` `ThemeExtension` on `ThemeData.extensions` with semantic colors and elevation for shell, surface, pill, panel, content-card, and modal layers. 应用必须在 `ThemeData.extensions` 上提供 **`AppVisualTokens`**，包含 shell、surface、pill、panel、content 卡、modal 浮层及阴影/描边等语义字段；主页、设置、Dialog/软引导与 Feed 相关 UI 必须优先读取该扩展或经其封装的原子 API，不得在新代码中硬编码 `#1A1C24` 作为唯一深色背景，也不得用单一 glass 叠色同时充当浅内容卡与暗 Dialog 底。

#### Scenario: 读取令牌

- **WHEN** 任意 widget 调用 `Theme.of(context).extension<AppVisualTokens>()`
- **THEN** 必须得到非 null 的令牌实例，且 `shellColor`、`surfaceColor`、`isDarkShell` 与当前主题 bundle 一致

#### Scenario: ThemeExtension 完整性

- **WHEN** Flutter 框架对主题做 `lerp` 或 `copyWith`
- **THEN** `AppVisualTokens` 必须实现 `copyWith` 与 `lerp`，不得抛出未实现错误

#### Scenario: 业务优先原子入口

- **WHEN** 业务代码需要页面底或通用正文色
- **THEN** SHOULD 经语义原子 API 读取，其结果 MUST 与 tokens 中对应字段一致

### Requirement: 经典浅色默认 bundle

The system SHALL use a **classic light** visual bundle as the default when no custom background or preset is persisted. 当本地无自定义背景且无主题预设时，系统必须使用**经典浅色** bundle：`isDarkShell == false`，`shellColor` 与现有「性别 primary @ 8% blend 白底」行为一致，且不得默认启用深色 shell。

#### Scenario: 首次安装

- **WHEN** 用户从未保存自定义背景或预设
- **THEN** `AppVisualTokens.isDarkShell` 必须为 false，主页观感与升级前默认浅色一致

#### Scenario: 清除自定义

- **WHEN** 用户在设置中执行「清除自定义背景/恢复默认」
- **THEN** 必须回到 classic light bundle，并清除 preset 标记

### Requirement: 深色 shell HSL 推导

When the user seed color has sufficiently low luminance or maps to the night preset, the system MUST derive `shellColor` and `surfaceColor` from the seed via HSL adjustment rather than using a single fixed hex for all users. For non-night-sky dark bundles, the VisualBundle `seedColor` used for chrome tinting（panelGlass / ColorScheme accent role）MUST be a brighter accent derived from the input dark color, structurally matching night sky（page dark, dye brighter）; the night-sky preset MUST keep its fixed shell/surface/accent constants. 当用户种子色亮度低于产品阈值（或选用深色预设）时，系统必须基于种子色 **HSL** 推导 `shellColor` 与 `surfaceColor`（surface 相对 shell 略提亮），**不得**对所有用户写死同一 shell 色值；「夜空」预设除外（见 `theme-settings-presets`）。非夜空暗壳 bundle 用于 chrome 染色的 `seedColor` MUST 为自输入暗色派生的偏亮 accent（页底暗、染料亮，结构对齐夜空）；夜空 MUST 保持固定三色常量。

#### Scenario: 用户选择深紫种子色

- **WHEN** 用户从颜色选择器选取 luminance 低于阈值的自定义色并保存
- **THEN** `isDarkShell` 必须为 true，且 `shellColor` 的色相/饱和度须继承该种子色（亮度钳制在 shell 区间）
- **AND** bundle 的 chrome `seedColor` MUST 为相对 shell 偏亮的 accent（不得与未抬亮的暗壳色相同以致 panelGlass 暗叠暗）

#### Scenario: 用户选择浅黄种子色

- **WHEN** 用户选取 luminance 高于阈值的浅色并保存（设置「彩色」自定义浅色）
- **THEN** `isDarkShell` 必须为 false
- **AND** `shellColor` / `surfaceColor` MUST 与经典同构为近白淡染（MUST NOT 将选中色满色设为 shell）
- **AND** `seedColor` MUST 为该选中色（染料）

#### Scenario: 夜空预设

- **WHEN** 用户选择夜空预设
- **THEN** shell/surface/accent MUST 使用夜空既定常量，MUST NOT 走自定义暗色 derive 覆盖

### Requirement: buildAppTheme 挂载令牌与 ColorScheme 分支

`buildAppTheme` MUST attach `AppVisualTokens` and SHALL build `ColorScheme` with `Brightness.dark` when `isDarkShell` is true, otherwise light with sex-based primary. **`buildAppTheme`** 必须根据 bundle 挂载 `AppVisualTokens`；`isDarkShell == true` 时 `ColorScheme` 必须为 **dark** 分支（seed 为用户种子或预设 seed），否则为 **light** 且 primary 仍由宝宝性别决定。

#### Scenario: 深色 shell 下 ColorScheme

- **WHEN** `AppVisualTokens.isDarkShell` 为 true
- **THEN** `ThemeData.colorScheme.brightness` 必须为 `Brightness.dark`，且 `scaffoldBackgroundColor` 必须等于 `tokens.shellColor`

#### Scenario: 浅色模式下性别 accent

- **WHEN** `AppVisualTokens.isDarkShell` 为 false
- **THEN** `ColorScheme.primary` 必须仍由 `BabySex` 映射（男/女/未知），与现有逻辑一致

### Requirement: 文本对比度兜底

The system SHALL ensure primary labels on shell, surface, content-card, and modal layers meet readable contrast by adjusting the paired `on*` / `textOn*` colors when derived colors are too close in luminance. 系统必须对 shell、surface、content 卡、modal 上的主文本提供配对前景；当推导色对比不足时，必须回退为高可读性的浅/深前景色，不得出现不可读的同色文字（包括暗壳下浅 modal 底配白字的错误配对——此时应修正底色角色或前景角色，而非仅降低 alpha）。

#### Scenario: 深 shell 上的标题

- **WHEN** `isDarkShell` 为 true 且渲染主页 AppBar 或日标题
- **THEN** 前景色必须与 `shellColor` 或 `surfaceColor` 形成可读对比（实现可采用 luminance 阈值）

#### Scenario: 暗壳 modal 上的标题

- **WHEN** `isDarkShell` 为 true 且渲染 modal 浮层标题
- **THEN** 前景 MUST 与 `modalFill` 形成可读对比
- **AND** MUST NOT 使用仅适用于深 shell 的白字压在浅 contentCard 底上

### Requirement: AppVisualTokens SHALL expose modal and content-card paired roles

`AppVisualTokens` SHALL include paired semantic fields (or strictly equivalent documented aliases) for content cards and modal overlays—at minimum fill and on-fill for content cards, and fill, border, and on-fill for modal overlays—derived in `VisualBundle.toTokens()` (or the single theme derivation entry) so consumers need not re-blend seed colors.

`AppVisualTokens` **必须** 提供 content 卡与 modal 浮层的成对语义字段（或文档等价别名）：至少 content 的 fill/on，modal 的 fill/border/on；由唯一主题派生入口计算，消费方 **不必** 自行再叠种子色。

#### Scenario: 暗壳 modal 与 content 亮度策略不同

- **WHEN** `isDarkShell == true` 且读取 tokens
- **THEN** `modalFill`（或等价）相对 shell/surface MUST 保持暗浮层可读策略
- **AND** `contentCard` / `recordsCardColor` MAY 保持偏亮内容卡策略
- **AND** 各自 `on*` 前景 MUST 与对应底配对（经 luminance 兜底）

#### Scenario: ThemeExtension 仍可 copyWith/lerp

- **WHEN** 框架对含新字段的 `AppVisualTokens` 做 `copyWith` 或 `lerp`
- **THEN** MUST NOT 抛出未实现错误，新字段 MUST 参与复制/插值（或与文档约定的别名字段一致）

### Requirement: AppVisualTokens SHALL expose panelGlass paired roles

`AppVisualTokens` (or strictly equivalent fields read only via `AppColor`) SHALL expose paired panel-glass roles—at minimum top fill, bottom fill, and on-fill—derived in the single theme derivation entry (`VisualBundle.toTokens` or equivalent). On dark shells, top fill MUST NOT equal near-white content-card luminance strategy.

`AppVisualTokens`（或仅经 `AppColor` 暴露的等价字段）**必须** 提供 panelGlass 成对角色（至少 top、bottom、on）；由唯一派生入口计算。暗壳 top **不得** 采用近白 contentCard 亮度策略。

#### Scenario: 暗壳 panelGlass 与 contentCard 分离

- **WHEN** `isDarkShell == true` 且同时读取 contentCard 与 panelGlassTop
- **THEN** panelGlassTop 相对 shell/surface MUST 为主题色提亮暗浮层策略
- **AND** contentCard MAY 仍保持偏亮内容卡策略
- **AND** 二者 on* 前景 MUST 各自与底配对

### Requirement: 浅色自定义与经典共用近白壳配方

Light custom seeds and classic light MUST resolve through the same near-white shell + seed dye recipe（shell ≈ white blended with seed at ~0.08 alpha; surface similarly lighter）. Legacy soft-swatch presets, when resolved, MUST use the same recipe. 浅色自定义 seed 与经典 MUST 共用近白壳 + seed 染料配方；遗留 soft swatch 解析时 MUST 用同一配方。

#### Scenario: 自定义浅蓝 shell 非满色

- **WHEN** 自定义浅色 seed 已保存且 `isDarkShell == false`
- **THEN** `shellColor` 的 luminance MUST 明显高于将该 seed 直接作 shell 时的满色页底
- **AND** MUST 与经典壳同属近白淡染结构
---
---
---
---
---
---
---
---
---

<!-- migrated-from: dialog-text-controller-lifecycle -->

### Requirement: Dialog-owned text editing controller lifecycle

凡经 `showDialog`、`showGlassDialog`、`showModalBottomSheet` 或等价路由展示、且内含由调用方意图拥有的 `TextField` / `TextFormField` 的弹层，客户端 MUST 将对应的 `TextEditingController`（以及由该弹层创建的 `FocusNode`，若有）交由弹层子树的 `State`（或在该路由完全卸载之后）创建与释放。客户端 MUST NOT 在 `await` 上述展示 API 返回后、弹层退场动画仍可能重建输入控件时立即 `dispose` 该 controller。

#### Scenario: Invite redeem dismiss without disposed-controller assert

- **WHEN** 用户在开通中心打开「输入邀请码」弹窗并点击「兑换」或「取消」（或可关闭时点遮罩），且系统执行关闭动画
- **THEN** 客户端 MUST NOT 抛出 `TextEditingController was used after being disposed`，且兑换确认路径在用户提交有效码时仍 MUST 发起既有兑换请求（或取消时 MUST NOT 误兑）

#### Scenario: New dialog with text field follows ownership rule

- **WHEN** 新增带文本输入的 dialog / glass overlay / modal bottom sheet
- **THEN** 实现 MUST 将 `TextEditingController` 生命周期绑定到弹层 `State.dispose`（或路由卸载后释放），且 `openspec/project.md` MUST 记载该约定供后续变更对照
---
---
---
---
---
---
---
---
---

<!-- migrated-from: disable-default-input-autofocus -->

### Requirement: 页面进入与返回不得默认聚焦输入框
The system MUST NOT auto-focus managed text input fields when entering a page or returning to the current page.
系统在进入页面或从子页面返回当前页面时，必须不得默认聚焦受管控输入框，且不得因此自动弹出键盘。

#### Scenario: 首次进入页面不自动弹键盘
- **WHEN** 用户首次进入包含输入框的受管控页面
- **THEN** 输入框默认不获取焦点，键盘不自动弹出

#### Scenario: 返回当前页面不自动弹键盘
- **WHEN** 用户从下级页面返回到包含输入框的当前页面
- **THEN** 输入框不被动恢复焦点，键盘不自动弹出

### Requirement: 键盘弹出必须由用户显式输入动作触发
The system SHALL show the keyboard only after explicit user interaction with a target input field.
系统必须仅在用户显式点击或触发目标输入框时才允许聚焦并弹出键盘，不得由页面生命周期被动触发。

#### Scenario: 用户点击输入框后允许弹键盘
- **WHEN** 用户主动点击输入框
- **THEN** 输入框获取焦点并正常弹出键盘

### Requirement: 输入业务能力保持不变
The system SHALL preserve existing validation and submit behavior while changing only default focus timing.
系统在调整默认焦点时机后，必须保持原有输入功能不变，包括校验规则、提交流程、错误提示与按钮行为。

#### Scenario: 焦点策略调整后仍可正常提交
- **WHEN** 用户主动聚焦输入并执行提交
- **THEN** 系统按原逻辑完成校验与提交，结果与改动前一致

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

<!-- migrated-from: edge-dock-occupancy -->

### Requirement: Edge dock occupancy MUST register balls and reject overlapping placements

The system MUST maintain a shared occupancy registry for edge-dock balls; a proposed placement for a registered ball MUST be resolved so that its circle does not overlap any other registered ball by less than diameter plus a minimum gap. 系统 **必须** 维护共享贴边球占位注册表；对已注册球提出的 placement **必须** 解析为与其它已注册球圆心距不小于 diameter+最小间隙。

#### Scenario: 同边吸附避开 sticky

- **WHEN** sticky 球已在右边 along≈0.75
- **AND** 非 sticky 球松手欲吸附右边且与 sticky 重叠
- **THEN** 协调器 MUST 返回不重叠的 placement（调整 along 或换边/浮空）
- **AND** sticky 球 placement MUST NOT 被改写

#### Scenario: 浮空圆心互斥

- **WHEN** 两球均为 floating
- **AND** 拖动球松手圆心落入另一球直径+间隙内
- **THEN** 协调器 MUST 将拖动球外推至不重叠位置

### Requirement: Occupancy MUST support sticky priority

Registered balls MAY be marked sticky; when resolving conflicts, the resolver MUST treat sticky balls as immovable obstacles and MUST adjust only the non-sticky (or currently resolving) ball. 已注册球 **可** 标记 sticky；解冲突时 sticky **必须** 视为不可移动障碍，**必须** 只调整非 sticky（或当前解析中的）球。

#### Scenario: 模式球 sticky

- **WHEN** 模式球以 sticky 注册
- **AND** tip 球拖向模式球位置松手
- **THEN** tip 最终位置 MUST 不与模式球重叠
- **AND** 模式球位置 MUST 不变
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

<!-- migrated-from: edge-dock-shell -->

### Requirement: Edge dock shell MUST support peek, engaged, and floating placements

The shared edge-dock shell MUST model at least edge peek (semicircle on an edge), edge engaged (full circle near edge), and floating (draggable full circle inside bounds), with configurable diameter and along-edge position. 共享贴边壳 **必须** 支持至少贴边半圆 peek、贴边全圆 engaged、屏内浮空 floating，并支持可配置直径与沿边位置。

#### Scenario: 半圆贴边展示

- **WHEN** 壳处于 edge peek 且指定 edge/along
- **THEN** 视觉 MUST 为该边半嵌圆（Clip 半圆或等价）
- **AND** 命中热区 MUST 向屏内扩大（不得仅等于半圆可见像素）

### Requirement: Edge dock shell MUST lock page scroll on pointer down

While a pointer is down on the shell hittable target, the shell MUST invoke an occupation callback so the host can disable PageView horizontal scrolling until pointer up/cancel. 指针在壳热区按下期间，壳 **必须** 回调占用通知供宿主禁用 PageView 横滑，直至抬起或取消。

#### Scenario: 按下即占用

- **WHEN** 用户在壳热区内 pointerDown
- **THEN** 壳 MUST 发出 occupied=true（或等价）
- **WHEN** pointerUp 或 cancel
- **THEN** 壳 MUST 发出 occupied=false

### Requirement: Edge dock shell MUST allow pull-in or tap to leave peek

From edge peek, a tap MUST transition only to edge engaged (full circle near the edge) and MUST NOT invoke host business callbacks. Accumulated inward drag past a threshold MUST engage and MAY then invoke an optional host pull-business callback; the shell MUST NOT rely on a single-frame delta alone for pull-in. Host business for mode-cycle or tip expand MUST NOT be wired to peek tap. 从 peek 态，点按 **必须** 仅进入 engaged（贴边全圆），**不得** 调用宿主业务回调。累计向内拖过阈值 **必须** engage，并 **可** 再调用可选的拉满业务回调；**不得** 仅依赖单帧 delta。模式切换、tip 展开等宿主业务 **不得** 挂在 peek 点按上。

#### Scenario: 慢速向内拉离开 peek

- **WHEN** 壳为 edge peek
- **AND** 用户向屏内缓慢拖动且累计向内位移超过阈值
- **THEN** 壳 MUST 进入 edge engaged（全圆露出）
- **AND** 若宿主提供了拉满业务回调则 MUST 调用该回调；未提供则 MUST NOT 臆造业务

#### Scenario: 点按仅 engage

- **WHEN** 壳为 edge peek 且用户点按热区（未拖过 slop）
- **THEN** 壳 MUST 进入 edge engaged
- **AND** 壳 MUST NOT 调用 `onInteractiveTap` 或拉满业务回调

#### Scenario: 全圆点按才业务

- **WHEN** 壳为 edge engaged 或 floating
- **AND** 用户点按热区（未拖过 slop）
- **THEN** 壳 MUST 调用宿主 `onInteractiveTap`（若已提供）

### Requirement: Host features MUST supply only content and business callbacks

Mode-cycle, tip content, and persistence MUST remain outside the shell; the shell MUST accept a child widget and placement/tap/occupation callbacks only. 模式切换、tip 内容与持久化 **必须** 留在宿主；壳 **只** 接受 child 与位置/点击/占用回调。

#### Scenario: 壳无模式文案

- **WHEN** 仅挂载壳而不提供模式业务
- **THEN** 壳 MUST NOT 自身依赖 `HomeInputChannel` 或 tip SSE

### Requirement: Edge dock shell MUST NOT expose peek-tap business bypass

The shell MUST NOT provide a configuration that maps peek tap directly to host expand/cycle (or equivalent business). Features MUST obtain peek-tap→full-circle behavior solely from the shell baseline. 壳 **不得** 提供「peek 点按直接宿主业务」的配置旁路；各 feature 获得半圆点出全圆的行为 **必须** 仅来自壳基线，**不得** 自写半圆点击展开逻辑。

#### Scenario: 无 peek 直达业务旁路

- **WHEN** 宿主仅挂载壳并提供 `onInteractiveTap` / 可选拉满业务回调
- **THEN** 在 edge peek 上点按 MUST NOT 触发上述业务回调
- **AND** 宿主 MUST NOT 需要为「点缩进半圆」编写独立手势分支

### Requirement: Edge dock shell MUST apply occupancy-resolved placement on release

When an occupancy id is configured, after a drag ends (edge snap or floating settle) the shell MUST apply a placement that has been resolved against the shared occupancy registry so it does not overlap other registered balls. 配置了占位 id 时，拖动结束（贴边吸附或浮空落点）后，壳 **必须** 应用经共享占位表解冲突后的 placement，**不得** 与其它已注册球重叠。

#### Scenario: 松手不重叠

- **WHEN** 壳 A、B 均已注册占位
- **AND** 用户拖 A 松手到与 B 重叠的目标点
- **THEN** A 的最终视觉 placement MUST 不与 B 重叠

#### Scenario: 未配置占位 id

- **WHEN** 壳未配置 occupancy id
- **THEN** 壳 MAY 保持既有单球行为（兼容）；首页 tip/模式球 MUST 配置 id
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

<!-- migrated-from: keyboard-top-input-confirm-bar -->

### Requirement: 统一键盘顶部输入确认条展示

The system SHALL present a keyboard-top overlay for managed inputs according to `KeyboardOverlayConfig`, not a fixed confirm bar for all scenes. When any config flag is true, the overlay MUST render only the enabled sections. When all flags are false, the overlay MUST NOT render. For emoji panel mode with an active binding, the overlay MUST remain visible even when `MediaQuery.viewInsets.bottom` is zero.

系统必须按可组合配置展示键盘顶部浮层，而非所有 scene 统一完整确认条；emoji 模式下 binding 有效时浮层必须保持可见。

#### Scenario: 仅 emoji 浮层
- **WHEN** 用户在 `ucg.compose.body` 聚焦且 config 仅 `showEmoji` 为 true
- **THEN** 全局浮层 SHALL 展示 emoji accessory 与面板
- **AND** SHALL NOT 展示浮层输入框或「确定」按钮

#### Scenario: 登录注册页面内直接输入
- **WHEN** 用户在 `login.*`、`register.*`、`change-password.*`、`baby-bind.*` 或 `baby-profile.nickname` 聚焦
- **THEN** 全局浮层 SHALL NOT 渲染
- **AND** 页面 TextField SHALL 直接接收 IME 输入（非 readOnly）

#### Scenario: UCG 表情模式下浮层仍展示
- **WHEN** binding 处于 emoji 面板模式且 config 含 `showEmoji`
- **THEN** 浮层 SHALL 可见，即使系统键盘已隐藏

### Requirement: 聚焦输入不得顶起主界面
The system MUST keep the managed screen layout stable and MUST NOT push up the primary content area due to keyboard appearance.
在纳入该能力的输入场景中，系统必须保持主界面布局稳定，不得因键盘弹出而将主要内容区域整体顶起；输入行为应由键盘顶部确认条承接。

#### Scenario: 键盘弹出时布局稳定
- **WHEN** 用户在受管控输入场景中聚焦输入框并唤起键盘
- **THEN** 主体内容区域位置保持稳定，不发生整体上移跳动

### Requirement: 确认动作必须回填并触发场景提交
The system SHALL write confirmed text back to the target input controller and SHALL invoke the mapped submit callback for that input context.
当用户点击“确定”时，系统必须将确认条中的文本回填到目标输入框，并触发该场景映射的提交流程（如原 `onSubmitted`、确认按钮处理函数或等效业务提交回调）。

#### Scenario: 点击确定完成回填与提交
- **WHEN** 用户在确认条中点击“确定”
- **THEN** 系统先更新目标输入框内容，再执行该场景原有提交逻辑

### Requirement: 保持现有输入能力与敏感输入安全语义
The system MUST preserve existing input behaviors and MUST mask sensitive content in the keyboard-top display for password contexts.
系统必须保留现有输入能力，包括校验规则、只读态、禁用态、密码态、已有业务按钮与提交流程；在密码输入场景中，键盘顶部文本显示必须采用脱敏展示，不得明文暴露。

#### Scenario: 密码输入场景脱敏展示
- **WHEN** 用户在密码输入框中输入并触发键盘顶部确认条
- **THEN** 确认条显示内容为脱敏文本，且确认后仍能将真实值回填并完成提交

---

### Requirement: UCG module text inputs SHALL adopt keyboard-top confirm bar

All managed text input fields in the UCG module (`app/lib/ucg/`) that open the system keyboard MUST attach to `keyboardInputBridgeController` using `ManagedKeyboardTextField` or the equivalent documented attach/detach/`updateDraft` pattern. This includes at minimum: chat message input, compose body, post detail comment sheet, and profile nickname/bio editors.

UCG 模块内所有会唤起系统键盘的受管控输入框必须接入键盘顶部确认条，至少覆盖：聊天、发布正文、详情评论、资料昵称/简介。

#### Scenario: UCG 聊天接入确认条
- **WHEN** 用户在 UCG 聊天页聚焦消息输入
- **THEN** 系统 SHALL 展示键盘顶部确认条，且 UCG 页面 SHALL 保持 `resizeToAvoidBottomInset: false` 行为

#### Scenario: UCG 评论 Sheet 不顶起改用桥接
- **WHEN** 用户在帖子详情打开评论输入并聚焦
- **THEN** Sheet SHALL NOT 依赖 `respectKeyboardInset: true` 整体上移；输入 MUST 通过键盘确认条镜像与提交

### Requirement: New UCG features SHALL default to managed keyboard input

New UCG screens or widgets that add editable `TextField`s MUST use `ManagedKeyboardTextField` (or equivalent) by default unless explicitly documented as exempt in spec.

UCG 后续新增功能若包含可编辑输入框，默认必须使用受管控输入封装，除非规格明确豁免。

#### Scenario: 新 UCG 输入默认受管控
- **WHEN** 开发者在 UCG 模块新增会弹键盘的 `TextField`
- **THEN** 实现 MUST 使用 `ManagedKeyboardTextField` 或等效 attach 模式，且父 Scaffold MUST 设置 `resizeToAvoidBottomInset: false`

### Requirement: Detach without confirm SHALL follow scene-specific blur policy

When a managed input binding is detached without the user pressing「确定」, the keyboard input bridge MUST apply the blur policy configured for that scene: profile nickname/bio scenes MUST discard draft and restore the attach-time snapshot without invoking `onConfirm`; chat, post comment, and compose body scenes MUST soft-sync `draftText` to the target controller without invoking `onConfirm` and without compose local draft file persistence on blur alone.

受管控输入在未点击「确定」而失焦 detach 时，桥接层必须按 scene 执行 blur 策略：资料昵称/简介必须丢弃草稿并恢复 attach 快照且不调用 `onConfirm`；聊天、评论、发布正文必须将 draft 软同步回 controller 且不调用 `onConfirm`，且发布正文失焦 alone 不得写入本地草稿文件。

#### Scenario: 资料昵称失焦丢弃
- **WHEN** 用户在 `ucg.profile.nickname` 编辑中修改文本但未点「确定」即失焦
- **THEN** 系统 SHALL 恢复编辑开始时的昵称快照
- **AND** SHALL NOT 调用昵称保存 `onConfirm`

#### Scenario: 聊天失焦软同步
- **WHEN** 用户在 `ucg.chat` 场景输入但未点「确定」即失焦
- **THEN** 系统 SHALL 将当前 `draftText` 写回消息输入 controller
- **AND** SHALL NOT 触发发送消息 `onConfirm`

#### Scenario: 发布正文失焦不写本地草稿
- **WHEN** 用户在 `ucg.compose.body` 场景输入但未点「确定」即失焦
- **THEN** 系统 SHALL 将 `draftText` 软同步至正文 controller
- **AND** SHALL NOT 持久化至本地草稿文件
- **AND** SHALL NOT 调用发布页 `onConfirm`

### Requirement: Keyboard overlay SHALL be composable via KeyboardOverlayConfig

The keyboard input bridge MUST accept a `KeyboardOverlayConfig` with `showEmoji`, `showMultimedia`, `showInputField`, and `showConfirmButton`. When all four flags are false, the global `KeyboardInputConfirmBarOverlay` MUST NOT render. When `showInputField` is true, the page-bound input MUST be read-only display and the overlay TextField MUST be the primary editor.

键盘桥接必须接受可组合配置；四 bool 均为 false 时不渲染全局浮层；`showInputField` 为 true 时页面输入只读、浮层输入为主编辑器。

#### Scenario: 全 false 不展示全局浮层
- **WHEN** binding 的 config 四项均为 false（如 `ucg.chat`）
- **THEN** 全局 `KeyboardInputConfirmBarOverlay` SHALL NOT 可见
- **AND** 页面输入 SHALL 保持可编辑

#### Scenario: 浮层输入时页面只读
- **WHEN** binding 的 `showInputField` 为 true 且用户聚焦该输入
- **THEN** 页面命中输入 SHALL 以只读展示
- **AND** 浮层 TextField SHALL 接收 IME 输入

### Requirement: Accessory row SHALL place confirm label at far right

When `showConfirmButton` is true, the overlay accessory row MUST lay out controls as: optional emoji and multimedia on the left, optional input field expanded in the center, and the confirm action button with scene-specific `confirmLabel` aligned at the far right.

当展示确定/发送按钮时，accessory 行必须左 accessory、中输入、最右场景化文案按钮。

#### Scenario: 评论浮层右侧发送
- **WHEN** 用户在 `ucg.post.comment` 聚焦且浮层可见
- **THEN** accessory 行最右侧按钮文案 SHALL 为「发送」
- **AND** 点击该按钮 SHALL 执行评论发送 `onConfirm`

#### Scenario: home.text 浮层右侧发送
- **WHEN** 用户在 Web 端 `home.text` 聚焦且浮层可见
- **THEN** accessory 行最右侧按钮文案 SHALL 为「发送」
- **AND** 点击该按钮 SHALL 执行 `_onTextSubmit` 等价逻辑

### Requirement: Keyboard overlay metrics SHALL use unified compact sizing

The overlay MUST use shared `KeyboardOverlayMetrics`: accessory bar height 44 logical px, overlay editor clamped between 36 and 72 logical px with at most 2 lines, emoji panel height derived from `lastKeyboardInset`, consistent on Android and iOS.

浮层必须使用统一紧凑尺寸常量；Android 与 iOS 一致。

#### Scenario: 空态 accessory 高度
- **WHEN** 用户聚焦任一带全局浮层的 scene 且 draft 为空
- **THEN** accessory 行视觉高度 SHALL NOT 超过 44 logical px（不含 emoji 面板）

#### Scenario: emoji 面板高度跟随键盘
- **WHEN** 用户切换到 emoji 面板模式且 `lastKeyboardInset` 已记录
- **THEN** emoji 面板高度 SHALL 不小于 200 logical px
- **AND** SHOULD 近似 `lastKeyboardInset` 减去 accessory 行高度

### Requirement: Component lift SHALL anchor focused input widget

When a managed input attaches with a registered anchor, the client MUST scroll or inset so the anchor widget's bottom edge aligns above the keyboard plus overlay chrome. The anchor MUST be the focused input widget the user tapped, not an unrelated parent container (e.g. whole chat dock).

顶组件必须以用户点击/聚焦的输入控件为锚点底边对齐键盘与浮层，不得错误顶起父级容器。

#### Scenario: 评论 Sheet 顶组件
- **WHEN** 用户在评论 Sheet 内聚焦输入且键盘弹出
- **THEN** 评论输入锚点 SHALL 不被键盘或浮层 accessory 遮挡

### Requirement: Emoji panel mode MUST NOT detach binding on TextInput hide

When `InputMode.emoji` is active, losing system keyboard visibility MUST NOT detach the binding solely due to `TextInput.hide` side effects.

emoji 模式下 hide 系统键盘不得 alone 导致 detach。

#### Scenario: 切换 emoji 后会话保持
- **WHEN** 用户在带 emoji 的 binding 中点击 emoji 切换且系统键盘收起
- **THEN** binding SHALL 保持有效
- **AND** 用户 SHALL 可继续点选 emoji 插入文本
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

<!-- migrated-from: managed-keyboard-textfield -->

### Requirement: Managed keyboard text field SHALL encapsulate bridge attach lifecycle

The client SHALL provide a reusable `ManagedKeyboardTextField` (or equivalent named widget) that wraps a standard `TextField` and automatically manages `keyboardInputBridgeController` attach, detach, and `updateDraft` synchronization when the field gains or loses focus. Detach MUST apply the scene-configured blur-without-confirm policy before clearing the binding.

客户端必须提供可复用的受管控文本输入组件，在聚焦时自动 attach、失焦时 detach 并同步 `updateDraft`；detach 时必须先执行 scene 配置的 blur-without-confirm 策略再清除 binding。

#### Scenario: 聚焦自动 attach
- **WHEN** 用户使用 `ManagedKeyboardTextField` 并点击输入框触发聚焦
- **THEN** 组件 SHALL 调用 `keyboardInputBridgeController.attach` 并传入 `controller`、`focusNode`、`hint`、`scene` 与 `onConfirm`

#### Scenario: 失焦自动 detach
- **WHEN** 该输入框失去焦点或父路由切换导致焦点清理
- **THEN** 组件 SHALL 按 scene blur 策略处理 draft 后调用 `keyboardInputBridgeController.detach`
- **AND** SHALL NOT 泄漏 binding

#### Scenario: 输入同步到确认条
- **WHEN** 用户在受管控输入框中输入文字且键盘或表情面板编辑态有效
- **THEN** 键盘顶部确认条 SHALL 通过 `updateDraft` 展示当前输入镜像（密码场景脱敏规则不变）

### Requirement: Managed keyboard text field SHALL expose scene submit mapping

The reusable component MUST accept an `onConfirm` callback that maps to the input context submit action (send message, post comment, save profile field, unfocus-only, etc.).

组件必须暴露 `onConfirm` 参数，映射到该输入场景的业务提交（发送、评论、保存、仅收起键盘等）。

#### Scenario: 确定触发场景提交
- **WHEN** 用户在键盘顶部确认条点击「确定」且绑定来自 `ManagedKeyboardTextField`
- **THEN** 系统 SHALL 将确认条文本回填至目标 `controller` 并执行该字段配置的 `onConfirm`

### Requirement: Managed keyboard text field SHALL support hidden editing mode

The reusable `ManagedKeyboardTextField` MUST support a hidden visibility mode where the widget participates in the focus tree but is not visibly rendered as an inline editor on the hosting page. Hidden mode MUST still attach to `keyboardInputBridgeController` on focus and synchronize draft text normally.

`ManagedKeyboardTextField` 必须支持隐藏编辑模式：组件参与 focus 树但不在页面上以 inline 编辑器可见形式渲染；聚焦时仍须正常 attach 桥接并同步草稿。

#### Scenario: 隐藏模式聚焦 attach
- **WHEN** 宿主页面以 hidden 模式放置 `ManagedKeyboardTextField` 并调用 `requestFocus()`
- **THEN** 组件 SHALL 调用 `keyboardInputBridgeController.attach` 且键盘顶部确认条 SHALL 出现
- **AND** 页面上 SHALL NOT 将资料头部 swap 为可见 TextField

#### Scenario: 隐藏模式仍接收键盘输入
- **WHEN** hidden 模式字段聚焦且系统键盘可见
- **THEN** 用户键盘输入 SHALL 更新 controller 与确认条 draft，与 visible 模式一致

### Requirement: Managed keyboard text field SHALL expose blur-without-confirm callback

The component MUST accept an optional `onBlurWithoutConfirm` callback invoked when focus is lost without the user pressing the confirm bar「确定」, after the bridge applies the scene blur policy (discard or soft-sync).

组件必须提供可选 `onBlurWithoutConfirm` 回调；在用户未点「确定」而失焦、且桥接层完成 scene blur 策略后调用。

#### Scenario: 资料编辑失焦回调
- **WHEN** hidden 模式昵称字段失焦且 blur 策略为 discard restore
- **THEN** 桥接层 SHALL 恢复快照后调用 `onBlurWithoutConfirm`
- **AND** 宿主页面 SHALL 据此退出 editing UI 态并恢复静态只读展示

### Requirement: Managed keyboard text field SHALL declare blur policy per scene

When attaching via `ManagedKeyboardTextField`, the component MUST pass the appropriate blur-without-confirm policy to the bridge based on `scene`: `ucg.profile.nickname` and `ucg.profile.bio` MUST use discard-restore; `ucg.chat`, `ucg.post.comment`, and `ucg.compose.body` MUST use soft-sync; other scenes MUST use the legacy default detach behavior.

组件 attach 时必须按 `scene` 向桥接层声明 blur 策略：资料昵称/简介为 discard-restore；聊天/评论/发布正文为 soft-sync；其他场景保持 legacy 默认 detach。

#### Scenario: 发布正文声明 soft-sync
- **WHEN** `ManagedKeyboardTextField` 以 `scene: ucg.compose.body` attach
- **THEN** 失焦未确定时桥接层 SHALL 执行 soft-sync 而非 discard
- **AND** SHALL NOT 在 detach 路径触发本地草稿文件写入

### Requirement: ManagedKeyboardTextField SHALL pass KeyboardOverlayConfig to bridge

The component MUST accept `KeyboardOverlayConfig` (or derive it via `scene`) and pass it to `keyboardInputBridgeController.attach`. When `showInputField` is true in config, the page TextField MUST be read-only display while editing; when false, the page TextField MUST remain editable.

受管控输入组件必须透传可组合浮层配置；浮层主编辑时页面只读，否则页面可编辑。

#### Scenario: compose 页面可编辑
- **WHEN** `ManagedKeyboardTextField` 以 `ucg.compose.body` attach 且 config 无浮层输入
- **THEN** 页面 TextField SHALL 可编辑
- **AND** SHALL NOT 设为 readOnly

#### Scenario: 评论页面只读
- **WHEN** `ManagedKeyboardTextField` 以 `ucg.post.comment` attach 且 config 含浮层输入
- **THEN** 页面可见输入 SHALL 只读展示
- **AND** 浮层 TextField SHALL 为主编辑面

### Requirement: Managed field SHALL register anchor for component lift

When attaching, the component MUST register an anchor (`GlobalKey` or equivalent) with the bridge for component lift scrolling.

attach 时必须向 bridge 注册锚点以供顶组件滚动。

#### Scenario: 资料编辑注册锚点
- **WHEN** 用户开始编辑 `ucg.profile.nickname`
- **THEN** bridge SHALL 持有昵称展示/输入区锚点
- **AND** 键盘弹出后该锚点 SHALL 不被浮层遮挡

### Requirement: Scene resolver SHALL provide default KeyboardOverlayConfig

The client MUST implement `resolveOverlayConfig(String scene)` returning defaults per design scene table unless explicitly overridden at attach time.

必须提供 scene 默认 config 解析，除非 attach 显式 override。

#### Scenario: auth 与宝宝资料 scene 无浮层
- **WHEN** attach scene 为 `login.account`、`change-password.old` 或 `baby-profile.nickname`
- **THEN** 默认 config SHALL 四项均为 false（不渲染全局浮层）
- **AND** 页面输入 SHALL 直接可编辑

#### Scenario: home.text 发送文案
- **WHEN** attach scene 为 `home.text`
- **THEN** 默认 `confirmLabel` SHALL 为「发送」
- **AND** `showEmoji` SHALL 为 true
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

<!-- migrated-from: relative-calendar-day-label -->

### Requirement: Client SHALL expose one relative calendar-day label API

The Flutter client MUST provide a single authoritative API that, given a local calendar day and a local `now`, returns the relative day label using exactly this vocabulary and fallback: `前天` / `昨天` / `今天` / `明天` / `后天` when the day offset from today is −2…+2 inclusive; otherwise same calendar year `M月d日` (no zero-padding); otherwise `y年M月d日`. The client MUST NOT maintain parallel day-label algorithms for product UI. 客户端 MUST 提供唯一相对自然日日词 API；词表与回退如上；MUST NOT 为产品 UI 保留平行日词算法。

#### Scenario: Tomorrow and day before yesterday

- **WHEN** 目标日为本地今天的次日
- **THEN** 日词 MUST 为「明天」
- **AND WHEN** 目标日为本地今天往前两天
- **THEN** 日词 MUST 为「前天」

#### Scenario: Far day same year

- **WHEN** 目标日与今天同年且 offset 超出 −2…+2
- **THEN** 日词 MUST 为 `M月d日` 形式（无前导零）

### Requirement: Day-plus-time composition SHALL use a fixed spacer rule

When composing a day label with a clock time for display, the client MUST use `{dayLabel} {HH:mm}` with a single ASCII space when a non-empty day label is shown. When the call site opts to omit the day literal for today, the client MUST show only `HH:mm` for that instant. 日+时 MUST 为「日词 + 空格 + HH:mm」；今日省略日词时 MUST 仅 HH:mm。

#### Scenario: Yesterday with time

- **WHEN** 展示昨天 16:24 且需要日词
- **THEN** 结果 MUST 为「昨天 16:24」（含空格）

#### Scenario: Today omit day

- **WHEN** 展示今天 16:24 且调用方选择今日省略日词
- **THEN** 结果 MUST 为「16:24」且 MUST NOT 含「今天」

### Requirement: Surfaces that intentionally omit the day MUST keep omitting it

The client MUST NOT add a relative day label to surfaces whose existing product/spec design shows time-only or duration-only copy, including at least: home history timeline left column (`HH:mm` only), today-only list short time without「今天」, prediction short countdown / elapsed timers, and pure relative duration strings such as「x 分钟后」. 既有不出日表面 MUST NOT 被本能力强行加日词。

#### Scenario: History row left column yesterday

- **WHEN** 主页历史某行开始时刻在昨天 20:00
- **THEN** 该行左列 MUST 仍为「20:00」；日词若需要 MUST 仅出现在日分块等已设计出日处

### Requirement: Any UI that shows which calendar day MUST use the authoritative API

Whenever product UI (including date pickers’ day affordances, chart day-axis labels, UCG post/message times that include a date, trend day titles, prediction last-occurrence/estimated-clock day prefixes, feedback/list timestamps that show a date, and home-widget last-at day text) communicates which local calendar day an instant falls on, the day portion MUST come from the authoritative relative calendar-day API (or a thin wrapper that only forwards to it). The client MUST NOT use ad-hoc `DateFormat('MM-dd')`, hardcoded「昨天」branches, or native-only divergent rules as the day label for those surfaces. Birthday/profile editors MAY show absolute `yyyy-MM-dd` for identity editing when commented as absolute calendar identity. 凡展示「哪一天」MUST 走权威 API；MUST NOT 旁路；生日编辑 MAY 绝对公历（须注释）。

#### Scenario: UCG feed timestamp not today

- **WHEN** UCG 帖子展示时刻落在本地昨天 15:08 且该 UI 含日期维度
- **THEN** 日部分 MUST 为「昨天」（再按组合规则接时分），MUST NOT 仅为「MM-dd」数字日历作为日标签

#### Scenario: Date wheel toggle on today

- **WHEN** 历史/记录日期滚轮左上角切换到日模式且当前选中为今天
- **THEN** 展示 MUST 为「今天」，MUST NOT 仅为「M月d日」

### Requirement: Engineering docs MUST mandate the relative day API for future work

The repository engineering conventions in `openspec/project.md` MUST state that new or changed Flutter/UCG/widget UI MUST use the authoritative relative calendar-day API whenever a date dimension is shown, MUST preserve intentional no-day surfaces, and MUST NOT introduce parallel day-label formatters. 工程文档（`openspec/project.md`）MUST 强制后续功能走权威相对日 API，MUST 保留不出日设计，MUST NOT 新增平行日词实现。

#### Scenario: New feature adds a day chip

- **WHEN** 后续变更在任意 feature 新增「发生日」展示
- **THEN** 实现 MUST 调用权威相对日 API（或薄封装），且 PR/实现对照 MUST 能指回本 capability
---
---
---
---
---

<!-- migrated-from: theme-color-governance -->

### Requirement: Business UI colors SHALL use ColorScheme and AppVisualTokens

Business UI in `app/lib/ui/**` and `app/lib/ucg/**` SHALL resolve colors primarily from `Theme.of(context).colorScheme` and/or `Theme.extension<AppVisualTokens>()`, including shared theme helpers derived from those sources. Hard-coded brand or body text colors such as `Colors.black54`, fixed grey hex body colors, or `Colors.white` used as body text on light-tinted panels MUST NOT be introduced for ordinary chrome. Documented exceptions (event brand hex, media scrims, third-party SDK) MAY remain when commented.

业务 UI **必须** 优先使用 `colorScheme` 与 `AppVisualTokens`（及由其派生的 helper）；**不得** 用 `Colors.black54`、固定灰阶正文色或不当白字作为常规 chrome；事件品牌色/媒体遮罩/SDK 等例外须注释。

#### Scenario: 次要按钮前景随主题

- **WHEN** 宝宝绑定页在任意主题下展示「取消」
- **THEN** 取消按钮前景色 MUST 来自主题（如 `onShell`/`onSurface` 降透明度），MUST NOT 使用硬编码 `Colors.black54`

#### Scenario: 实心主按钮字色用 onPrimary

- **WHEN** 宝宝绑定页展示主确认 `FilledButton`
- **THEN** 按钮文字前景 MUST 使用 `colorScheme.onPrimary`（或等价主题强调前景），MUST NOT 写死与主题无关的 `Colors.white`（除非与 `onPrimary` 一致且经 theme 解析）

### Requirement: Dark shell glass fills MUST NOT be high-alpha white

When `AppVisualTokens.isDarkShell` is true, card/panel glass fills and borders used for feed cards, bind glass chrome, and prediction gate cards MUST NOT use large-area high-alpha white overlays that read as a bright white slab on the dark shell. Fills MUST instead blend `surface` / `recordsCardColor` / low-alpha `primary` (or equivalent helpers). Light shells MAY continue to use restrained white highlights.

暗壳下 Feed 卡/绑定玻璃/预测引导卡等玻璃底与边 **不得** 大面积高 alpha 白叠呈白板；**必须** 改用 surface/recordsCard/低 alpha primary 等主题叠色；浅壳 MAY 保留克制白高光。

#### Scenario: 夜空主题下动态卡片不呈白板

- **WHEN** 用户使用夜空或其它暗壳主题并打开 UCG 广场 Feed
- **THEN** 动态卡片背景 MUST NOT 呈现大面积突兀白底
- **AND** 卡片边框 MUST NOT 使用与浅色玻璃相同的高 alpha 纯白描边作为唯一方案

#### Scenario: 浅色主题下卡片仍可读

- **WHEN** 用户使用经典或自定义浅色主题打开 UCG Feed
- **THEN** 动态卡片 MUST 保持可读对比（允许适度白高光玻璃）

### Requirement: UCG primary list text SHALL follow shell foreground tokens

Primary and secondary text on the UCG square / feed main list SHALL use theme foreground tokens (`onShell`, `onRecordsCard`, or helpers such as `ucgFeedFakeGlassTextColor`) so that dark shells remain readable and do not rely on hard-coded light-theme greys.

UCG 广场/Feed 主列表主次文字 **必须** 使用 `onShell` / `onRecordsCard` 或等价 helper；暗壳下 **必须** 可读，**不得** 依赖浅色硬编码灰。

#### Scenario: 暗壳下 Feed 正文可读

- **WHEN** 暗壳主题下展示一条 Feed 动态正文
- **THEN** 正文颜色 MUST 来自主题前景 token
- **AND** MUST 与卡片/壳背景形成可读对比

### Requirement: Baby profile clay and prediction gate chrome SHALL track shell theme in P1

Baby profile clay surfaces and the smart-prediction login/bind gate card chrome in scope of this change SHALL derive panel/text/border colors from shell tokens or shared glass helpers so light and dark shells both remain coherent.

宝宝资料黏土面与预测登录/绑定引导卡 chrome **必须** 从 shell tokens 或共享玻璃 helper 取色，浅/暗壳均协调。

#### Scenario: 暗壳下引导卡不突兀白边白底

- **WHEN** 暗壳主题下展示预测页登录或绑定引导卡
- **THEN** 卡片边框与填充 MUST NOT 使用高 alpha 白底/白边导致突兀白板

#### Scenario: 暗壳下宝宝资料编辑面跟 shell

- **WHEN** 暗壳主题下打开宝宝资料编辑相关黏土面
- **THEN** 面板与主文字色 MUST 随 `shell`/`onShell`/`surface`（或等价推导）变化，MUST NOT 固定为浅色板常量而不考虑暗壳
---
---
---
---
---
---
---
---
---

<!-- migrated-from: theme-on-primary -->

### Requirement: Theme SHALL keep onPrimary paired with overridden primary

When the app builds `ColorScheme` and overrides `primary` (including dark-shell seed primary), it MUST also set `onPrimary` to a foreground that contrasts with that primary via Material `ColorScheme.fromSeed` pairing (same shell brightness). Business solid filled actions whose `backgroundColor` is `colorScheme.primary` (or an explicit primary fill) MUST set label `foregroundColor` via `AppColor.onFill(context, fill)` where `fill` is that background, and MUST NOT hard-code `Colors.white` or `Colors.black` at the call site. 覆盖 primary 时 MUST 同步成对 `onPrimary`；业务实心主钮字色 MUST 经 `AppColor.onFill(context, fill)`，调用点 MUST NOT 写死黑/白。

#### Scenario: Dark shell save label readable

- **WHEN** 深色壳主题下打开历史编辑 sheet 点「保存」且钮底为 primary 或 accent fill
- **THEN** 按钮文字色 MUST 为 `AppColor.onFill(context, fill)` 相对该底的结果，且可读

#### Scenario: Record sheet uses onFill

- **WHEN** 统一记录（喂养）sheet 展示主确认钮且底为事件 accent
- **THEN** 前景 MUST 使用 `AppColor.onFill(context, accent)`，MUST NOT 写死 `Colors.white`

### Requirement: Theme SHALL derive onPrimary from Material pairing of primary

When the app builds `ColorScheme` and overrides `primary`, it MUST set `onPrimary` to the `onPrimary` produced by `ColorScheme.fromSeed` with `seedColor` equal to that primary and the same shell brightness (light vs dark shell). The client MUST NOT assign `onPrimary` solely by mapping `estimateBrightnessForColor(primary)` to hardcoded `Colors.white` or `Colors.black`. 覆盖 primary 时 MUST 用 Material fromSeed 成对的 onPrimary；MUST NOT 仅用亮暗估计映射为纯白/纯黑。

#### Scenario: Light shell soft primary not pure black label

- **WHEN** 浅色壳主题下 `primary` 为柔和品牌色且构建 Theme
- **THEN** `colorScheme.onPrimary` MUST 来自对该 primary 的 fromSeed 配对，MUST NOT 为强制的 `Colors.black`

#### Scenario: Dark shell save remains readable

- **WHEN** 深色壳主题下打开历史编辑 sheet 点「保存」（底为 primary）
- **THEN** 按钮文字色 MUST 为成对的 onPrimary 且可读

### Requirement: Accent-filled solid buttons SHALL pair label to accent fill

When a solid confirm button uses an event (or other) `accent` as `backgroundColor` rather than only relying on Material defaults, its label foreground MUST be `AppColor.onFill(context, accent)` (or the same atom with that fill). The client MUST NOT use theme `AppColor.onPrimary` / `colorScheme.onPrimary` alone as the label color when the painted fill is not that primary. 以 accent 为底的实心确认钮字色 MUST 为 `AppColor.onFill(context, accent)`；当实际底不是 theme primary 时 MUST NOT 单独用 `onPrimary`。

#### Scenario: Record sheet confirm on accent

- **WHEN** 统一记录 sheet 主确认钮底色为事件 accent
- **THEN** 前景 MUST 为 `AppColor.onFill(context, accent)`
- **AND** MUST NOT 直接使用主题 `AppColor.onPrimary` 而不传入该 accent

### Requirement: Solid filled action labels SHALL use AppColor.onFill with the painted fill

Across business UI, solid `FilledButton` (and equivalent solid primary/accent actions) whose label sits on a theme-colored or accent fill SHALL obtain the label color only via `AppColor.onFill(context, fill)`, where `fill` is the button’s actual background color (including `colorScheme.primary`, feature accent, or a deliberate alpha-blended primary used as the painted fill). Call sites MUST NOT mix `onPrimary` and `onFill` for the same class of solid actions. 实心主题/强调底上的钮文案 **必须** 仅经 `AppColor.onFill(context, fill)`；同类钮 **不得** 混用 `onPrimary` 与 `onFill`。

#### Scenario: 小智添加音箱对齐喂养范式

- **WHEN** 小智音箱页展示「添加音箱」实心钮且底为 primary（或半透明 primary 作为绘制底）
- **THEN** 文案前景 MUST 为 `AppColor.onFill(context, fill)`（`fill` 为该绘制底）
- **AND** MUST NOT 仅写 `AppColor.onPrimary(context)` 而忽略实际 fill

#### Scenario: 改备注保存对齐喂养范式

- **WHEN** 小智改备注弹层展示「保存」实心钮且底为 primary
- **THEN** 文案前景 MUST 为 `AppColor.onFill(context, primary)`（或传入的同一 fill）
---

<!-- migrated-from: theme-palette-appbar-sheet -->

### Requirement: 主壳三页顶栏最右调色盘入口

The feeding, smart-prediction, and UCG home-shell pages MUST show a theme-palette control as the rightmost action in their title/header bars. On the feeding page, the existing trends control MUST remain immediately to the left of the palette control. 喂养、智能预测与 UCG 主壳页 MUST 在标题/顶栏最右侧展示主题调色盘入口；喂养页既有趋势控件 MUST 紧邻其左侧保留。

#### Scenario: 喂养顶栏顺序

- **WHEN** 用户查看喂养页顶栏
- **THEN** 最右侧 MUST 为调色盘入口
- **AND** 趋势入口 MUST 在调色盘左侧

#### Scenario: 预测与 UCG 最右

- **WHEN** 用户查看预测页或 UCG 主壳可见顶栏
- **THEN** 调色盘入口 MUST 为该顶栏 actions 最右侧控件

### Requirement: 公用主题调色 Sheet

Tapping the palette control MUST open a single shared theme palette bottom sheet implementation（one module / one show helper reused by all three pages）. When `theme_schedule_enabled` is `false`, the sheet MUST support choosing classic, night sky, and custom（彩色）baselines and MUST show the custom color picker by default. When `theme_schedule_enabled` is `true`, the sheet MUST NOT show classic / night / colorful swatches, MUST NOT show the color picker, and MUST NOT show a disabled-custom hint line; it MUST still include the auto-night toggle（UI「自动入夜」）and schedule caption, and MUST persist via existing theme preference APIs. Pages MUST NOT duplicate separate sheet implementations. 点击调色盘 MUST 打开唯一共用 Sheet；调度关闭时 MUST 支持经典/夜空/彩色与默认色盘；开启时 MUST NOT 展示色块/色盘/禁用提示，仅保留自动入夜开关与时段；各页 MUST NOT 复制 Sheet 实现。

#### Scenario: 三页打开同一套 Sheet

- **WHEN** 用户分别在喂养、预测、UCG 点击调色盘
- **THEN** 系统 MUST 展示同一公用 Sheet 实现（同一入口函数或等价共享组件）

#### Scenario: 改自定义色自动选中彩色

- **WHEN** 自动入夜关闭且用户在 Sheet 色盘中选择或变更自定义色
- **THEN** 「彩色」选中态 MUST 自动生效
- **AND** MUST 持久化该自定义 seed 为基线（preset 非夜空/非经典标记）

#### Scenario: 色盘默认展示

- **WHEN** 用户打开 Sheet 且当前允许自定义选色（自动入夜关闭）
- **THEN** 自定义色盘区域 MUST 默认可见（无需先点「彩色」才展开）

#### Scenario: 自动入夜开启时隐藏全部色选

- **WHEN** 「自动入夜」为开启
- **THEN** Sheet MUST NOT 展示「经典」「夜空」「彩色」色块
- **AND** Sheet MUST NOT 展示自定义色盘
- **AND** Sheet MUST NOT 展示「开启时不可自定义颜色」类提示
- **AND** 自动入夜开关 MUST 仍可操作

### Requirement: 设置页不再承载主题区块

The settings screen MUST NOT display the theme preset swatches section or the settings-page「自动夜空」header row once the shared sheet is the entry point. Theme persistence and schedule behavior MUST remain available via the shared sheet. 设置页 MUST NOT 再展示主题预设 swatch 区与设置页内「自动夜空」标题行；主题持久化与调度 MUST 仍可通过公用 Sheet 使用。

#### Scenario: 设置无主题块

- **WHEN** 用户打开设置页
- **THEN** 界面 MUST NOT 再出现原「主题」预设选择与设置页内自动夜空行
---
---
---
---
---
---
---
---
---

<!-- migrated-from: theme-panel-glass -->

### Requirement: In-page chrome SHALL use panelGlass atoms

In-page glass chrome panels (prediction tip bar, care-alert shell, prediction event card chrome, **UCG square feed fake-glass / debate card shells**, and equivalent surfaces) SHALL resolve fill/gradient colors via `panelGlass*` semantic atoms / `AppColor.panelGlassGradient`, and MUST NOT assemble fills by blending high-luminance `contentCard` with hard-coded scheme accent alphas in business widgets.

页内玻璃 chrome（预测 tip、留意壳、预测事件卡外壳、**UCG 广场假玻璃与辩论卡外壳**等）**必须** 经 `panelGlass*` / `panelGlassGradient` 取色；业务 **不得** 再手拼近白 `contentCard` + 硬编码 accent alpha。

#### Scenario: 留意壳使用 panelGlass 渐变

- **WHEN** 智能预测页渲染「值得留意」玻璃壳
- **THEN** 背景渐变 MUST 来自 `AppColor.panelGlassGradient`（或等价 top/bottom 原子）
- **AND** MUST NOT 直接 `alphaBlend(scheme.tertiary, AppColor.contentCard)`

#### Scenario: tip 条同源角色

- **WHEN** 预测页渲染底部 tip 玻璃条
- **THEN** 填充/渐变角色 MUST 为 `panelGlass`（与留意壳同族）

#### Scenario: UCG 广场假玻璃同源角色

- **WHEN** UCG 广场渲染 Feed 假玻璃 panel 或辩论动态卡外壳
- **THEN** 填充/渐变角色 MUST 为 `panelGlass`（与预测 chrome 同族）
- **AND** MUST NOT 以 `contentCard` 作为暗壳卡底起笔

### Requirement: Dark-shell panelGlass MUST NOT start from near-white contentCard

When `isDarkShell` is true, `panelGlassTop` MUST be derived from `surface` (or shell) plus a restrained theme seed/primary lift, and MUST NOT use near-white `contentCard` / records (approx. L≥0.9) as the gradient base. Paired text MUST use `textOnPanelGlass` / `onPanelGlass` for readable contrast.

暗壳下 `panelGlassTop` **必须** 以 surface/shell + 克制主题色提亮派生，**不得** 以近白 contentCard 起笔；正文 **必须** 用 `textOnPanelGlass` 保证对比。

#### Scenario: 夜空下留意壳不发白

- **WHEN** 用户使用夜空主题查看预测页留意壳或 tip
- **THEN** 面板渐变起点 MUST 呈现略浅的主题色调而非大面积近白
- **AND** 标题/正文 MUST 与面板底形成可读对比

### Requirement: panelGlassGradient MAY accept event accent

`AppColor.panelGlassGradient` (or equivalent) SHALL accept an optional `accent` color. When null, theme primary/seed MUST drive the tint. When provided (e.g. event brand color), that accent MAY tint the gradient while alpha and base roles remain inside the atom implementation.

`panelGlassGradient` **必须** 支持可选 `accent`；为 null 时用主题强调色；非 null 时 MAY 用事件色着色，α 与底色角色仍由原子实现。

#### Scenario: 事件卡带事件色强调

- **WHEN** 预测事件卡传入事件品牌色作为 accent
- **THEN** 渐变 MUST 仍走 panelGlass 原子 API
- **AND** 强调叠色 MAY 使用该 accent（非业务侧再写一套 alphaBlend）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: theme-semantic-atoms -->

### Requirement: Theme colors SHALL be consumed via semantic atoms only

Business UI in `app/lib/ui/**` and `app/lib/ucg/**` SHALL resolve theme-dependent colors through the semantic atom API (e.g. `AppColor.*`) and/or paired fields on `AppVisualTokens`, and MUST NOT assemble fills/foregrounds by reading `isDarkShell` or hard-coding greys / high-alpha white for ordinary chrome. Documented exceptions (event brand hex, media scrims, third-party SDK) MAY remain when commented.

业务 UI **必须** 经语义原子 API / `AppVisualTokens` 成对字段取随主题色；**不得** 为拼色读取 `isDarkShell` 或硬编码灰/高 alpha 白作常规 chrome；事件色/媒体遮罩/SDK 例外须注释。

#### Scenario: 组件不判断暗壳拼色

- **WHEN** 业务 widget 需要页面底、正文或 Dialog 底色
- **THEN** 实现 MUST 调用原子 API（或读取对应 token 字段）
- **AND** MUST NOT 在该 widget 内用 `isDarkShell` 分支拼出上述颜色

#### Scenario: 事件强调色仍可注入

- **WHEN** 历史编辑玻璃面板或事件相关控件需要事件品牌色
- **THEN** MAY 使用 `eventAccent` / `colorHex` 作为强调叠色
- **AND** 正文/默认面板角色色仍 MUST 来自语义原子

### Requirement: Modal and content-card roles SHALL stay separate

The system SHALL derive distinct `modal*` and `contentCard*` (records) roles. On dark shells, modal fills MUST use surface-based dark frosted colors with `textOnModal` / shell-readable foreground, and MUST NOT pair light `contentCard` / high-luminance records fills with `onShell` white body text. Feed/history content cards MAY remain lighter with `textOnContentCard`.

系统 **必须** 区分 `modal*` 与 `contentCard*`。暗壳下 modal **必须** 为 surface 系暗浮层 + 可读浅字；**不得** 用浅 contentCard/records 底配 `onShell` 白字。Feed/历史 content 卡 MAY 保持偏亮 + 深字。

#### Scenario: 夜空下预测登录引导卡可读

- **WHEN** 用户处于夜空（或其它暗壳）且预测页展示登录或绑定引导卡
- **THEN** 卡片填充 MUST 来自 `modalFill`（或等价暗浮层原子）
- **AND** 标题与说明文字 MUST 来自 `textOnModal` / 配对前景，与底形成可读对比
- **AND** MUST NOT 呈现「近白浅蓝底 + 白字」不可读组合

#### Scenario: 夜空下 Feed 卡可仍为内容卡角色

- **WHEN** 暗壳主题下展示 UCG Feed 动态卡
- **THEN** 卡片底 MUST 使用 `contentCard`（或既有 records 语义），正文 MUST 使用 `textOnContentCard`
- **AND** MUST NOT 因此被迫与 modal 使用同一浅/暗策略

### Requirement: Shared dialog chrome SHALL use modal atoms

Centered glass dialogs entered via `showGlassDialog` / confirm helpers, and soft-gate overlays that present login/bind/onboarding prompts on the prediction hub, SHALL paint panel fill, border, and default label colors from `modal*` atoms (or a shared panel widget bound to those atoms).

经 `showGlassDialog`/确认 helper 的居中玻璃 Dialog，以及预测页登录/绑定/引导软浮层，面板底、边与默认文案色 **必须** 来自 `modal*` 原子（或绑定该原子的共享 panel）。

#### Scenario: 确认 Dialog 与引导卡同源底色角色

- **WHEN** 同一暗壳主题下分别打开玻璃确认 Dialog 与预测绑定引导卡
- **THEN** 两者面板填充角色 MUST 同为 `modalFill`（允许布局不同）
- **AND** 默认标题/正文前景角色 MUST 同为 `textOnModal`（或等价配对）

### Requirement: Atom catalog SHALL cover page, text, field, primary, barrier

`VisualBundle.toTokens()` (or equivalent single derivation point) SHALL populate at least: page background, primary/secondary/muted text on shell, surface pair, content-card pair, modal pair (fill/border/on), field fill/border, primary/onPrimary, divider, and barrier. Alpha used for muted/glass MUST be defined inside derivation, not required as per-call theme algorithm knobs from business widgets.

派生点 **必须** 至少填充：页面底、壳上主/次/弱字、surface 对、contentCard 对、modal 对、field、primary/onPrimary、divider、barrier。弱化/玻璃所用 α **必须** 定义在派生内，**不得** 要求业务每次传入作为主题算法。

#### Scenario: 切换夜空后原子一次性更新

- **WHEN** 用户将主题切换为夜空
- **THEN** `pageBg`、`textPrimary`、`modalFill`、`textOnModal`、`contentCard` 等原子 MUST 随新 bundle 更新
- **AND** 已挂载且正确消费原子的页面 MUST 无需各组件本地分支即可反映新主题
---
---
---
---
---
---
---
---

### Requirement: Panel-glass body text and solid-fill labels SHALL use fixed atom entry points

Business UI SHALL use exactly these atom entry points for the following roles: (1) body and secondary copy painted on `panelGlass` chrome MUST use `AppColor.textOnPanelGlass` / `AppColor.textOnPanelGlassMuted`; (2) labels on solid theme/accent fills MUST use `AppColor.onFill(context, fill)` with the painted fill. Widgets MUST NOT introduce parallel helpers or hard-coded white/grey for those roles. panelGlass 正文/次文 **必须** 仅用 `textOnPanelGlass`/`Muted`；实心底标签 **必须** 仅用 `onFill(fill)`；**不得** 平行 helper 或硬编码白/灰充当上述角色。

#### Scenario: Pro 墙正文原子

- **WHEN** Pro 能力卡在 panelGlass 上渲染 catalog MD 或想法列表正文
- **THEN** 默认正文/次文 MUST 来自 `textOnPanelGlass` / `textOnPanelGlassMuted`
- **AND** MUST NOT 使用与主题无关的固定深灰/黑色作为默认正文

#### Scenario: 业务组件不旁路拼色

- **WHEN** 业务 widget 需要实心主钮字色或 panelGlass 正文色
- **THEN** 实现 MUST 调用上述对应原子
- **AND** MUST NOT 在该 widget 内用 `isDarkShell` 自算白叠作为上述角色色
---

<!-- migrated-from: theme-settings-presets -->

### Requirement: 主题预设选择 UI

The settings screen SHALL offer selectable **theme presets** including **「夜空」** alongside existing light swatches and custom color entry. 设置页「主题」区必须提供可点选的**主题预设**（至少包含 **经典默认**、**夜空** 及原有浅色色块）；必须保留进入完整颜色选择器的入口；选中态必须有可见反馈（描边/勾选等）。

#### Scenario: 选择夜空预设

- **WHEN** 用户点击「夜空」预设
- **THEN** 必须立即应用 shell 参考色 `#1A1C24` 的 bundle，持久化 preset 标识与种子色，且主页无需重启即可反映新主题

#### Scenario: 选择经典默认

- **WHEN** 用户点击「经典默认」或执行清除自定义
- **THEN** 必须移除自定义背景与 preset，恢复 classic light bundle

### Requirement: 夜空 preset bundle 定义

The **「夜空」** preset MUST use shell color `#1A1C24`, set `isDarkShell` to true, and derive surface/pill tokens from that bundle per design. **「夜空」**预设必须：`shellColor == #1A1C24`、`isDarkShell == true`；surface/pill 等子层必须按 design 从该 bundle 派生，不得与经典浅色混用同一 surface 色。

#### Scenario: 夜空持久化后再启动

- **WHEN** 用户曾选择夜空并冷启动应用
- **THEN** 必须从本地存储恢复夜空 bundle，且设置页夜空项为选中态

### Requirement: 纯黑预设合并迁移

The client MUST NOT offer standalone pure black `#000000` as a separate preset; existing persisted `#000000` SHALL migrate to the night sky preset. 颜色预设列表**不得**再单独展示纯黑 `#000000` 色块；若本地已存 `Color(0xFF000000)`，下次启动或打开设置时必须**迁移**为「夜空」等价 bundle（种子 `#1A1C24` + preset id），并写回存储。

#### Scenario: 老用户纯黑背景

- **WHEN** 升级前用户保存的背景为 `#000000`
- **THEN** 升级后必须视为已选「夜空」，且视觉为 `#1A1C24` shell 而非纯黑全屏

#### Scenario: 新用户 picker 列表

- **WHEN** 用户打开颜色选择器
- **THEN** 预设色块列表中不得包含独立 `#000000` 项（仍可经「更多颜色」选任意色，含近黑）

### Requirement: 自定义色与 preset 互斥标记

When the user picks a custom color from the full picker, the system MUST clear any active preset id; applying a preset MUST write both preset id and seed color. 用户通过完整 picker 选取自定义色时必须清除 preset id；应用 preset 时必须同时写入 **preset id** 与 **种子色** 至持久化层（SharedPreferences 或等价）。

#### Scenario: preset 后改自定义

- **WHEN** 用户已选夜空后又从 picker 选其它颜色
- **THEN** preset id 必须清除，主题按自定义色规则（含 HSL 深色推导）生效，设置页夜空不再显示选中

#### Scenario: 自定义后再选 preset

- **WHEN** 用户已自定义颜色后点击某一 preset
- **THEN** 必须覆盖自定义色与 preset id，以 preset bundle 为准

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

<!-- migrated-from: theme-shell-chrome-parity -->

### Requirement: 自定义浅色（设置「彩色」）与经典同构

When the user selects a custom light seed via settings「彩色」（`preset` null and seed luminance above the dark threshold）, the VisualBundle MUST use the same structural recipe as classic light: `seedColor` is the picked color（dye）; `shellColor` MUST be near-white tinted with that seed（e.g. white blended with seed at low alpha such as ~0.08）; `surfaceColor` MUST likewise be a lighter near-white tint—MUST NOT set `shellColor` equal to the full picked color. 当用户经设置「彩色」选择自定义浅色 seed（无 preset 且亮度高于暗色阈值）时，VisualBundle MUST 与经典浅色同构：`seedColor` 为选中色（染料）；`shellColor` MUST 为该 seed 淡染的近白（如白 + seed@~0.08）；`surfaceColor` MUST 同为更淡近白——MUST NOT 将 `shellColor` 设为选中色满色。

#### Scenario: 彩色选浅蓝后留意壳接近经典

- **WHEN** 用户在设置「彩色」中选取 luminance 高于暗色阈值的自定义色并保存
- **THEN** `isDarkShell` MUST 为 false
- **AND** `shellColor` MUST 为近白淡染（不得等于选中色满色铺底）
- **AND** 留意壳 MUST 呈现与经典同类的近白玻璃渐变（BackdropFilter 不得再灌满色页底）

#### Scenario: 经典仍为近白壳

- **WHEN** 用户选择经典
- **THEN** shell/surface/seed 结构 MUST 仍为近白壳 + 性别主色染料

### Requirement: 浅色 panelGlass 近白渐变

For any light shell, `panelGlassTop` / `panelGlassBottom` MUST use a near-white glass base tinted by `seedColor` with a lighter bottom stop so default `panelGlassGradient` shows a perceptible lightness delta, and MUST NOT bind the glass base to a full-saturation page shell. 任意浅壳下，`panelGlassTop`/`Bottom` MUST 用近白玻璃底 + `seedColor` 淡染且 bottom 更浅；MUST NOT 以满色页壳作玻璃底。

#### Scenario: 经典与自定义浅色 panelGlass 同构

- **WHEN** 用户分别使用经典与自定义浅色
- **THEN** 无 accent 的 `panelGlassGradient` MUST 均呈近白玻璃与可辨对角渐变

### Requirement: 暗壳 chrome 染料与夜空同构

For dark shells other than the fixed night-sky preset, the bundle MUST separate page shell/surface（derived from the dark input）from a brighter chrome accent used as `seedColor` for panelGlass blending, structurally matching night sky. Night-sky fixed hexes MUST remain unchanged. 除固定夜空外，其它暗壳 MUST 分离页底与偏亮 `seedColor` accent；夜空固定色值 MUST NOT 改。

#### Scenario: 自定义暗色留意壳接近夜空结构

- **WHEN** 用户保存 luminance 低于阈值的自定义暗色
- **THEN** shell/surface MUST 继承该暗色相
- **AND** chrome `seedColor` MUST 为相对页底偏亮的染料
- **AND** 留意壳 MUST 呈现深底+亮染层次

#### Scenario: 夜空预设不变

- **WHEN** 用户选择夜空预设
- **THEN** shell/surface/accent MUST 仍为既有夜空常量
- **AND** MUST NOT 被 deriveDark 覆盖
---
---
---
---
---
---
---
---
---

<!-- migrated-from: thinking-stage-split -->

### Requirement: 流式思考增量 MUST 以 CR 划分阶段展示

When applying streaming thinking deltas for landscape voice chat or companion (clinic) chat UI, the client MUST treat U+000D CARRIAGE RETURN (`\r`) as a stage boundary: clear the currently displayed thinking buffer, then append subsequent characters of the same and following deltas. A lone U+000A LINE FEED (`\n`) MUST NOT clear the buffer. If `\r` is immediately followed by `\n`, the client MUST clear and MUST skip that following `\n`. 在横屏语音对话或陪伴（诊疗）聊天 UI 应用流式思考增量时，客户端 MUST 将回车符 `\r`（U+000D）视为阶段边界：清空当前展示的思考缓冲，再追加本增量及后续增量中的后续字符。单独的换行符 `\n`（U+000A）MUST NOT 触发清空。若 `\r` 后紧跟 `\n`，客户端 MUST 清空并 MUST 跳过该 `\n`。

#### Scenario: 遇 CR 清空再写

- **WHEN** 当前展示思考为「阶段一」，增量包含 `\r` 及之后的「阶段二」
- **THEN** 展示 MUST 变为仅含「阶段二」（或等价地以「阶段二」为当前缓冲）
- **AND** MUST NOT 继续拼接为「阶段一」+「阶段二」长文

#### Scenario: 单独 LF 不清屏

- **WHEN** 思考增量中出现单独 `\n` 且其前不是未配对的阶段 `\r` 清屏逻辑所跳过的字符
- **THEN** 客户端 MUST NOT 仅因该 `\n` 清空思考缓冲
- **AND** MAY 将 `\n` 作为普通字符保留在当前阶段文案中

#### Scenario: CR LF 跳过 LF

- **WHEN** 增量（或跨增量拼接处理）中出现 `\r\n`
- **THEN** 客户端 MUST 在 `\r` 处清空
- **AND** MUST NOT 把紧跟的 `\n` 写入新阶段缓冲开头

#### Scenario: 横屏与陪伴一致

- **WHEN** 横屏语音收到 `thinking_delta` 或陪伴页收到 `thinking_delta`
- **THEN** 两处 MUST 使用同一套 `\r` 阶段规则更新用户可见的思考文案
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ui-guidelines -->

### Requirement: 统一玻璃拟态视觉风格
App **MUST** 保持整体一致的玻璃拟态（Glassmorphism）视觉风格. All primary overlays, dialogs, and cards SHALL follow existing blur, transparency, and border tokens; account-management and password-change flows are explicitly in scope.

所有主要浮层、对话框、卡片应遵循现有的透明度、模糊度（BackdropFilter）及光影设计；**账号管理 BottomSheet、改密页、改密/绑微信成功确认框均在本规范范围内**。

#### Scenario: 新增对话框或面板
- **WHEN** 开发者新增 UI 对话框或底部弹窗
- **THEN** 必须优先复用 `app_glass_overlay.dart` 中的通用组件，确保模糊边框与阴影一致

#### Scenario: 账号管理改密确认框
- **WHEN** 改密成功或绑定微信成功需向用户确认
- **THEN** 必须使用 `showGlassDialog` 或 `showGlassConfirmDialog`
- **AND** MUST NOT 使用默认 `AlertDialog` 实心 surface

### Requirement: 颜色随系统主色调自适应
UI 元素的辅助色（Accent）和交互颜色 **MUST** 遵循系统当前的主色调（Main/Primary Color）。

#### Scenario: 确认按钮样式
- **WHEN** 渲染确认类按钮。
- **THEN** 必须使用 `Theme.of(context).colorScheme.primary` 作为背景色。

### Requirement: 账号管理与设置弹层禁止暴露联调选项
Production UI MUST NOT expose debug or integration-test account actions to end users.

面向用户的设置与账号管理界面不得展示「业务登录校验」「手动输入 jsCode/deviceNo」等联调或后端内部概念选项。若开发构建需要诊断入口，必须限于 `kDebugMode` 或独立 dev flavor，且不得出现在 Release 用户路径。

#### Scenario: Release 设置页账号管理
- **WHEN** 用户在 Release 构建打开账号管理
- **THEN** MUST NOT 展示「业务登录校验（联调）」「绑定设备号」「微信补齐用户名密码」等项
- **AND** MUST NOT 要求用户手动输入 OAuth code

#### Scenario: 用户可见文案使用宝宝ID语义
- **WHEN** 任何用户可见文案涉及绑定宝宝标识
- **THEN** 必须使用「宝宝ID」等产品用语
- **AND** MUST NOT 使用「设备号」「deviceNo」等后端术语

### Requirement: 账号管理 Sheet 必须复用玻璃 overlay 入口
The account management bottom sheet MUST use the shared glass overlay entry defined in app-glass-overlay.

账号管理 BottomSheet 必须通过 `showGlassAdaptiveBottomSheet`（或项目内等价的 `app_glass_overlay` 入口）实现，不得使用默认 Material 实心 bottom sheet。

#### Scenario: 账号管理视觉一致性
- **WHEN** 用户打开账号管理 Sheet
- **THEN** 可见面板 MUST 为 `HistoryEditGlassPanel`（或等价玻璃容器）
- **AND** 遮罩、圆角、模糊参数 MUST 与同应用其他玻璃 Sheet 一致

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
