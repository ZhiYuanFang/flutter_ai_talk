# trends-growth

## Purpose

趋势中心图表、日期范围与事件筛选，以及生长轨迹展示相关的客户端行为。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: trends-and-app-version -->

### Requirement: 趋势数据强依赖 deviceNo

All remote trend chart data requests SHALL include the canonical **`deviceNo`** (string) as required by the server; the client MUST NOT call trend APIs without a valid `deviceNo` when the user is expected to be bound. 具体 path 与 Query 名由实现与服务端对齐；本能力强调 **业务强依赖**。

#### Scenario: 已绑定拉取趋势

- **WHEN** 用户已绑定且进入趋势中心
- **THEN** 每个图表数据请求必须携带同一 `deviceNo`

### Requirement: 未登录趋势遮罩与登录跳转

When the user is **not logged in**, each trend chart area SHALL be covered by a mask with copy **「请登录」** (or product-approved equivalent); a **「请登录」** button on the mask SHALL navigate to the login route when tapped. 未登录 **仅** 遮罩图表区域，不要求整页替换为登录页。

#### Scenario: 点击请登录

- **WHEN** 未登录用户在趋势图遮罩上点击「请登录」按钮
- **THEN** 应用必须导航至登录页

### Requirement: 远程版本检查接口契约

The client and server SHALL support an independent version check using the same **`code` / `message` / `data`** envelope and **HTTP 200** rule. The proposed endpoint is **GET** `/device/app/api/version/check` with query **`currentVersion`** (string, aligned with app build/version naming). The `data` object SHOULD contain: **`needUpdate`** (bool), **`latestVersion`** (string), **`minSupportedVersion`** (string, optional), **`releaseNotes`** (string, optional), **`downloadUrl`** (string, optional), **`forceUpdate`** (bool, optional default false). 服务端若调整 path，必须同步更新客户端配置与本文档。

#### Scenario: 无需更新

- **WHEN** `code` 为 0 且 `data.needUpdate` 为 false
- **THEN** 客户端不得向用户展示强制更新阻塞流程

#### Scenario: 建议更新

- **WHEN** `data.needUpdate` 为 true 且 `forceUpdate` 为 false
- **THEN** 客户端可展示非阻塞更新提示并允许使用 `downloadUrl`（若存在）

#### Scenario: 版本检查失败

- **WHEN** `code` 非 0 或网络异常
- **THEN** 客户端必须 Toast `message`（或网络错误文案）且不得崩溃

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

<!-- migrated-from: trends-center -->

### Requirement: 趋势事件目录由服务端驱动

The system SHALL fetch the trend-capable event catalog from the server (mock in M1) before rendering charts and SHALL NOT hardcode a canonical feeding-event taxonomy for production. 系统在绘制图表前必须从服务端（M1 可为 Mock）获取可趋势化的事件列表（含标识符与展示用标签）。生产行为中客户端不得内置固定喂养事件类型全表；M1 的 Mock JSON 可模拟任意服务端返回的 key。

#### Scenario: 动态列表渲染

- **WHEN** 趋势中心页面加载
- **THEN** 系统必须从仓库请求事件目录，并为每个返回的事件渲染一块图表区域

### Requirement: 按时间范围的趋势可视化

The system SHALL render a time-ranged trend visualization per catalog event using server-provided series (mock acceptable in M1). 对目录中每个事件，系统必须展示趋势图，其序列与坐标轴数据由服务端在给定或默认时间范围内提供的历史点驱动（M1 允许 Mock 数据）。

#### Scenario: 查看某一事件的曲线

- **WHEN** 目录中某事件在当前所选时间范围内有关联序列数据
- **THEN** 系统必须在趋势中心为该事件绘制对应数据

#### Scenario: 当前范围无数据

- **WHEN** 某事件在所选时间范围内无数据点
- **THEN** 系统必须展示明确的空状态且不得崩溃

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

<!-- migrated-from: trends-center-chart-header-actions -->

### Requirement: 图表头部提供事件切换入口

The trends chart header MUST provide an event selection entry through the chart title row with the event logo to the left of the event name.

趋势中心必须在图表头部选择行提供事件切换入口；选择行 MUST 展示「事件 logo + 事件名」，名称右侧必须显示向下箭头；整行（或名称区域）可点击并触发事件选择。向下箭头颜色 MUST 跟随当前事件 accent。

#### Scenario: 点击标题切换事件

- **WHEN** 用户点击趋势图选择行中的事件名区域
- **THEN** 系统 MUST 打开事件选择交互并允许切换当前事件

#### Scenario: 可选择状态可见

- **WHEN** 用户进入趋势中心且图表头部可见
- **THEN** 事件名右侧 MUST 显示向下箭头，且箭头颜色 MUST 为当前事件 accent

#### Scenario: 选择行含 logo

- **WHEN** 当前存在有效选中事件
- **THEN** 事件名左侧 MUST 展示该事件 logo

### Requirement: 图表头部提供日期范围入口

The trends chart header MUST display a clickable preset range label on the title row (same position as today’s range control) that opens a bottom sheet of range presets.

趋势中心必须在选择行**右侧**（位置与现网日期入口一致）展示可点击的时间范围文案；文案 MUST 为「近7日」「近15日」「近1个月」之一；点击后 MUST 打开底部预设选择 Sheet。MUST NOT 再以 `MM-dd — MM-dd` 作为该入口主文案。

#### Scenario: 点击日期范围打开选择

- **WHEN** 用户点击选择行右侧时间范围文案
- **THEN** 系统 MUST 打开底部范围预设 Sheet

#### Scenario: 日期范围确认后刷新

- **WHEN** 用户在范围 Sheet 中选择某一预设并确认
- **THEN** 系统 MUST 更新右侧文案并刷新近 N 日与某日详图数据
---
---
---
---
---
---
---
---
---

<!-- migrated-from: trends-center-date-range-ui -->

### Requirement: Trends center uses custom start and end dates

The system SHALL derive local start and end dates from a preset day count selected via the chart header range entry bottom sheet.

趋势中心 MUST 以预设天数推导查询起止日（结束日为本地今日，开始日为今日往前 n−1 个自然日），MUST 通过选择行右侧入口打开**底部预设 Sheet**；可选文案 MUST 仅为「近7日」「近15日」「近1个月」；UI MUST NOT 出现「近3个月」。入口位置 MUST 保持在选择行右侧（与现网一致），MUST NOT 恢复页面顶部双胶囊。

#### Scenario: Open date range picker

- **WHEN** 用户点击选择行右侧时间范围文案
- **THEN** 系统 MUST 展示含近7日/近15日/近1个月的底部 Sheet，且 MUST NOT 展示近3个月选项

#### Scenario: Reload chart after range change

- **WHEN** 用户确认新的预设范围
- **THEN** 系统 MUST 按新区间重新请求 piece 并刷新双图

### Requirement: Date span is limited to 30 calendar days

The system SHALL only offer presets whose inclusive calendar-day span is at most 30 days (7 / 15 / 30).

预设对应的含首尾日历日数 MUST 为 7、15 或 30；MUST NOT 提供超过 30 日的预设。非法或越界查询 MUST NOT 发起。

#### Scenario: Span within limit

- **WHEN** 用户选择近1个月（30 日含今日）
- **THEN** 系统 MUST 允许查询并展示近 N 日柱图

#### Scenario: No three-month option

- **WHEN** 用户打开范围预设 Sheet
- **THEN** 列表 MUST NOT 包含近3个月

### Requirement: Trends layout matches reference structure with app theme

The system SHALL present chart-header controls (event row with logo + preset range) above a dual-chart glass body using the event accent.

趋势中心 MUST 采用选择行（左：logo+事件名；右：范围预设文案）+ 双图玻璃主体；视觉 MUST 使用事件 accent 与深色玻璃面板。

#### Scenario: Header layout rendered

- **WHEN** 用户进入趋势中心并成功渲染
- **THEN** 选择行 MUST 展示左侧事件 logo+名称与右侧范围文案，且下方 MUST 为双图区域

#### Scenario: Themed glass bar columns

- **WHEN** 近 N 日柱图有数据
- **THEN** 柱体 MUST 使用当前事件 accent 的单色渐变（非多色随机），并 MUST 为圆角柱形

### Requirement: Bucket mode follows date span

The system SHALL bucket the N-day overview by local calendar day for all presets. The selected-day detail for `time`/`number` SHALL plot sparse sample bars on that local calendar day without requiring a fixed 24 hourly-bucket axis; `one` events SHALL keep the 0–24 hour occurrence timeline.

近 N 日总量图横轴 MUST 按**自然日**分桶（各预设均为跨多日）。某日详图：计量/计时 MUST 为该自然日上的**稀疏样本柱**（有数据才出柱，柱标到分，X MUST NOT 强制 24 整点桶）；计次 MUST 仍为 **0–24 时**时间轴发生点。近 N 日图与计时/计量某日图的 Y 轴刻度 MUST 固定为 **3**。

#### Scenario: N-day daily buckets

- **WHEN** 用户选择近7日/近15日/近1个月任一预设
- **THEN** 近 N 日图横轴 MUST 为按日分桶

#### Scenario: Selected day detail domain

- **WHEN** 用户选中区间内某一自然日且事件为计量或计时
- **THEN** 某日详图 MUST 按该自然日的有效样本展示稀疏柱图（无数据小时不出柱），MUST NOT 再强制以 24 整点折线/整点桶为主表达

#### Scenario: Selected day count timeline

- **WHEN** 用户选中区间内某一自然日且事件为计次
- **THEN** 某日详图 MUST 仍按该日 0–24 时域时间轴展示
---
---
---
---
---
---

<!-- migrated-from: trends-center-event-charts -->

### Requirement: 事件目录加载与用户单选

The client SHALL 在趋势中心进入且具备拉取条件时（已登录且已绑定 `deviceNo` 等，与现有仓库前置一致），调用服务端事件目录接口加载可选事件列表，并以交互控件呈现**单选**状态。用户变更所选事件时，客户端 MUST 仅加载并展示该事件对应的数据，不得在无选择或无效选择时静默请求全部事件的 `piece` 全量列表作为默认主视图。

#### Scenario: 目录加载成功后可选中第一项

- **WHEN** 事件目录接口返回非空列表  
- **THEN** 客户端 MUST 提供可见的单选控件，且 MUST 能选中至少一个事件以触发后续序列加载

#### Scenario: 目录为空

- **WHEN** 事件目录接口返回空列表或失败  
- **THEN** 客户端 MUST 展示空态或错误提示，且不得展示误导性的伪造趋势图

### Requirement: 趋势折线与量柱展示

The client SHALL 对当前选中事件在所选时间范围（今日/周/月/季等既有粒度）内展示**趋势折线**与**量柱**两类视觉编码，二者 MUST 基于同一批 `piece` 记录派生，横轴 MUST 能区分时间先后（实现可用索引或格式化时间标签）。

#### Scenario: 切换时间范围

- **WHEN** 用户更改时间范围分段控件  
- **THEN** 客户端 MUST 以新范围重新请求当前选中事件的序列并刷新折线与量柱

### Requirement: 计时类事件以时段为量

The client SHALL 对 `event_number == 0` 的样本将**量值**定义为该条记录**结束时刻与开始时刻之差**（持续时长）；时间字段解析语义 MUST 与历史详情/首页所用「开始、结束、未设置」规则一致。若结束时间未设置或无效，该条目的量值 MUST 为 `0` 或按设计文档固定策略不参与柱高（须在实现中与规格一致并单一选择）。

#### Scenario: 计时条有效起止

- **WHEN** 单条 `piece` 数据中 `eventNumber == 0` 且 `startTime` 与 `endTime` 均可解析为有效时刻且结束不早于开始  
- **THEN** 用于量柱的标量 MUST 等于 `endTime - startTime` 的时长换算为 **小时**（`double`，与纵轴单位一致）

#### Scenario: 计时条无结束

- **WHEN** `eventNumber == 0` 且 `endTime` 按未设置规则判定为无效  
- **THEN** 该条用于量柱的标量 MUST 为 `0`（或规格选择的「不绘制柱」策略），且不得抛未捕获异常

### Requirement: 非计时类事件的量

The client SHALL 对 `event_number != 0` 的样本将量柱标量定义为网关提供的计数语义（与现有 `piece` 解析中的数值字段一致，通常为 `eventNumber` 的数值表示），不得错误套用时段差公式。

#### Scenario: 多次计数事件

- **WHEN** `eventNumber > 0`  
- **THEN** 量柱标量 MUST 反映该计数值（与折线若共用同一序列则取值一致）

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

### Requirement: Selected-day detail chart by event type

The selected-day detail region SHALL show a sparse bar chart for `time`/`number` events (one bar per positive sample): each bar’s local `HH:mm` SHALL appear on the **X axis**, and each bar’s metric value SHALL appear as a **bar-top** label (using the same metric formatting as other trend charts). The client MUST NOT use bar-top labels primarily for the clock time. Count (`one`) events SHALL keep the count-day timeline (`trends-count-day-timeline`).

某日详图：`time`/`number` MUST 展示**稀疏柱图**（仅有有效样本处出柱；每柱本地时刻 **`HH:mm` MUST 在 X 轴**；每柱**量值 MUST 在柱顶**；X 轴 MUST NOT 强制 24 整点桶；柱顶 MUST NOT 再作为主时刻展示）；`one` MUST 展示计次时间轴。

#### Scenario: Timing or quantity day bars

- **WHEN** 选中计时或计数（量）事件且选中日有至少一条有效样本
- **THEN** 某日详图 MUST 为柱图，柱数 MUST 等于有效样本数，每柱在 **X 轴** MUST 可见精确到分的时间，且柱顶 MUST 可见该样本量值文案

#### Scenario: Count-once day timeline

- **WHEN** 选中计次事件且选中日有数据
- **THEN** 某日详图 MUST 为时间轴图（非折线、非量/时柱图）

### Requirement: Bar chart metric semantics unchanged

The system SHALL preserve metric semantics: duration hours when `eventNumber == 0`, otherwise the numeric event value.

量值语义 MUST 保持：`eventNumber == 0` 为持续小时；否则为数值量。界面 MUST NOT 额外展示“纵轴含义说明”文案。

#### Scenario: Timer event volume

- **WHEN** 选中事件为计时类（`eventNumber == 0`）
- **THEN** 近 N 日柱高与计时某日柱高 MUST 仍基于时段小时

### Requirement: 非时间轴图表使用事件色坐标轴线

N-day bar charts and day quantity/timing bar charts SHALL draw visible X and Y axis lines using the event accent color.

近 N 日柱图与计时/计量某日柱图 MUST 展示 X 轴与 Y 轴线，其颜色 MUST 为当前事件 accent；本要求不适用于计次时间轴图。

#### Scenario: 柱图轴线

- **WHEN** 近 N 日柱图可见
- **THEN** 用户 MUST 能看到事件色的横纵轴线

#### Scenario: 某日量/时柱图轴线

- **WHEN** 计时或计量某日稀疏柱图可见（含空坐标态）
- **THEN** 用户 MUST 能看到事件色的横纵轴线

### Requirement: 折线空态为空白坐标域

When a timing/quantity day chart has no records, the system SHALL show an empty chart frame without bars (Y domain MAY default around 0–10), and MUST NOT draw a ghost polyline or twenty-four zero-height hour bars.

计时/计量某日无数据时，MUST 渲染空坐标系且 MUST NOT 绘制柱、幽灵折线或 24 根零高整点柱。

#### Scenario: 今日无数据空坐标

- **WHEN** 选中计时或计量事件且选中日无记录
- **THEN** 下图 MUST 为无柱的坐标框（Y 上界可表现为 10 量级）
---
---
---
---
---
---

<!-- migrated-from: trends-center-glass-bars -->

### Requirement: Trends center chart area uses glassmorphism

The system SHALL render the trends center chart area as an immersive near-fullscreen glass panel without a page app bar, hosting the dual-chart layout.

趋势中心主图表区 MUST 使用沉浸式近全屏玻璃布局，页面 MUST 移除顶部 AppBar；玻璃容器仍须保持磨砂、事件色渐变、浅色前景字，与 `HistoryEditGlassPanel` 视觉一致；其内 MUST 承载双图布局（见 `trends-dual-chart-layout`）。

#### Scenario: View trends with selected event

- **WHEN** 用户已选事件且序列加载完成
- **THEN** 系统 MUST 在沉浸式玻璃主视图中展示双图，且 MUST NOT 使用独立顶部标题栏分割图表区

#### Scenario: Loading

- **WHEN** 序列加载中
- **THEN** 系统 MUST 在图表占位区显示加载指示，且玻璃容器结构仍可见

### Requirement: Bar chart axes and metric semantics unchanged

The system SHALL preserve axis calculation and metric semantics. Trends center charts with a numeric Y axis MUST show the fixed short Y-top unit label defined by「Trends charts with numeric Y show fixed unit label at Y top」, and MUST NOT show longer y-axis meaning helper copy such as「纵轴：小时 (h)」.

量柱/折线 MUST 继续保持既有横轴标签策略与纵轴数值语义（计时为持续小时，否则为数值量）。有数值 Y 的趋势图 MUST 展示固定短单位文案（时长 / unit|量 / 次）；MUST NOT 额外展示「纵轴：…」类长说明。

#### Scenario: Switch time range

- **WHEN** 用户切换日期范围后触发数据刷新
- **THEN** 系统 MUST 重新请求并更新图数据，且 Y 顶单位文案 MUST 仍按当前事件类型与 unit 解析

#### Scenario: Timer event volume

- **WHEN** 选中事件为计时类
- **THEN** 柱图/折图纵轴量值 MUST 仍基于记录时段（小时），且 Y 顶 MUST 为「时长」

### Requirement: Trends center N-day overview is a bar chart with Y axis

The N-day overview SHALL display a bar chart with a visible Y axis limited to three ticks; bar top value labels MUST appear only on the selected bar.

近 N 日总量图 MUST 以量柱表达各自然日总量，MUST 展示 Y 轴且 Y 刻度数量 MUST 为 **3**。柱顶量标（含事件单位：计时为时分、计数为 `unit`、计次为「次」）MUST **仅在选中柱**上显示。计时/计数事件 MUST NOT 在柱内绘制散点。

#### Scenario: Series with data

- **WHEN** 近 N 日序列含至少一个非零桶
- **THEN** 用户 MUST 看到柱图与 3 档 Y 轴刻度

#### Scenario: Top label only on selected bar

- **WHEN** 用户选中某一日柱且该日有量
- **THEN** 仅该柱顶部 MUST 显示量+单位文案，其它柱 MUST NOT 显示柱顶量标

### Requirement: Count events embed occurrence dots inside N-day bars

For `eventType == one`, each N-day bar SHALL optionally embed darker circular markers whose vertical position maps the occurrence’s time-of-day onto the bar’s physical height as a 24-hour scale.

当事件为计次（`one`）时，近 N 日图 MUST 在柱内展示发生散点：将柱的物理高度视为 24 小时，按发生时刻比例落点；散点 MUST 为颜色较深的圆。非计次事件 MUST NOT 绘制此类柱内散点。

#### Scenario: Count bar with occurrences

- **WHEN** 计次事件某日有至少一次发生且该日柱可见
- **THEN** 该柱内 MUST 出现对应散点，其相对柱底高度反映发生时刻在一日中的比例

### Requirement: Selected-day detail chart by event type (variant 2)

The selected-day detail region SHALL show a line chart with value labels for `time`/`number` events, and SHALL show the count-day timeline for `one` events (see `trends-count-day-timeline`).

某日详图：`time`/`number` MUST 展示折线图，并在折点上/下（避免遮挡折线）显示量带单位；`one` MUST 展示计次时间轴（`trends-count-day-timeline`）。该区域允许折线/时间轴，不再适用「全页仅柱图」禁令。

#### Scenario: Timing or count day line

- **WHEN** 选中计时或计数事件且选中日有数据
- **THEN** 某日详图 MUST 为折线且折点附近 MUST 有量+单位标注

#### Scenario: Count-once day timeline

- **WHEN** 选中计次事件且选中日有数据
- **THEN** 某日详图 MUST 为时间轴图（非折线）

### Requirement: Bar chart metric semantics unchanged (variant 2)

The system SHALL preserve metric semantics: duration hours when `eventNumber == 0`, otherwise the numeric event value.

量值语义 MUST 保持：`eventNumber == 0` 为持续小时；否则为数值量。界面 MUST NOT 额外展示“纵轴含义说明”文案。

#### Scenario: Timer event volume

- **WHEN** 选中事件为计时类（`eventNumber == 0`）
- **THEN** 近 N 日柱高与计时某日折线量值 MUST 仍基于时段小时

### Requirement: 非时间轴图表使用事件色坐标轴线 (variant 2)

N-day bar charts and day line charts SHALL draw visible X and Y axis lines using the event accent color.

近 N 日柱图与计时/计数某日折线图 MUST 展示 X 轴与 Y 轴线，其颜色 MUST 为当前事件 accent；本要求不适用于计次时间轴图。

#### Scenario: 柱图轴线

- **WHEN** 近 N 日柱图可见
- **THEN** 用户 MUST 能看到事件色的横纵轴线

#### Scenario: 折图轴线

- **WHEN** 计时或计数某日折线图可见（含空坐标态）
- **THEN** 用户 MUST 能看到事件色的横纵轴线

### Requirement: 折线空态为空白坐标域 (variant 2)

When a timing/count day chart has no records, the system SHALL show an empty line chart frame with x domain 0–24 hours and y domain 0–10, and MUST NOT draw a default or ghost polyline.

计时/计数某日无数据时，MUST 渲染空折线坐标系：横轴覆盖 0–24 时，纵轴默认 0–10；MUST NOT 绘制幽灵/默认折线或示意折线。

#### Scenario: 今日无数据空坐标

- **WHEN** 选中计时或计数事件且选中日无记录
- **THEN** 下图 MUST 为无折线的坐标框，且 Y 上界表现为 10 量级

### Requirement: 折线仅连接真实非零点

Day line charts SHALL only place spots for hours with positive metric values and MUST NOT hard-connect across zero-filled gaps as if they were real samples.

某日折线 MUST 只对量值大于 0 的小时（或真实样本）落点连线；MUST NOT 因补零桶把无发生时段硬连成折线。连续非零可连成一段；中间空洞 MUST 断开。

#### Scenario: 间断发生

- **WHEN** 某日仅在 8 时与 18 时有非零量、中间小时为 0
- **THEN** 折线 MUST NOT 经 y=0 把 8 时与 18 时连成一条穿过地面的折线（应断开或仅两点各自成段/按实现拆段）

### Requirement: 某日折线以单线连接全部非零点

The day line chart SHALL place all positive hourly samples on a single polyline in time order and MUST NOT split them into one-point segments that leave dots unconnected.

计时/计数某日折线 MUST 将所有量值大于 0 的小时点按时间顺序放入**同一条**折线；MUST NOT 因中间小时为 0 而拆成仅含单点的多段导致无法连线。折线可跨越无样本的时间空隙，且 MUST NOT 经过 y=0 的补零假点。

#### Scenario: 稀疏非零点连通

- **WHEN** 某日仅在 8、10、14 时有非零量
- **THEN** 三个点 MUST 出现在同一折线上并两两相连（允许斜跨中间小时）

### Requirement: 折线选中竖线与具体时间

The day line chart SHALL support selecting a sample, show a vertical guide at the selected x, and display the concrete time for that selection.

某日折线 MUST 支持用户选中某一数据点；选中态 MUST 绘制经过该点 x 的竖线，并 MUST 展示该点对应的具体时间（小时桶可用 `HH:00`）。有数据进入图时 MUST 默认选中最后一个非零点。

#### Scenario: 默认选中末点

- **WHEN** 某日折线存在至少一个非零点且首次展示
- **THEN** 系统 MUST 默认选中时间最晚的非零点并显示其竖线与时间

#### Scenario: 用户改选

- **WHEN** 用户点选另一非零点
- **THEN** 竖线与时间展示 MUST 更新为该点

### Requirement: Trends charts with numeric Y show fixed unit label at Y top

Charts that expose a numeric Y axis in the trends center SHALL show a fixed unit label at the top of the Y axis. The label MUST resolve as: `time` → `时长`; `number` → trimmed `EventDefinition.unit` or `量` when empty; `one` → `次`. Count-event day timelines MUST NOT show this numeric Y unit label.

趋势中心凡展示数值 Y 轴的图（近 N 日柱图、计时/计数某日折线图）MUST 在绘图区上方、Y 轴正上方展示固定单位文案：计时为「时长」；计数为 `EventDefinition.unit`（trim 后空则「量」）；计次为「次」。文案 MUST 对齐左侧 Y 刻度列，MUST NOT 与居中图标题或顶档 Y 刻度数字重合。计次某日时间轴 MUST NOT 展示该数值 Y 单位文案。

#### Scenario: 计时柱图与折图

- **WHEN** 选中计时事件且近 N 日柱图或某日折线图可见
- **THEN** 绘图区上方、Y 轴正上方 MUST 显示「时长」，且 MUST NOT 叠在居中标题上

#### Scenario: 计数有自定义单位

- **WHEN** 选中计数事件且 `EventDefinition.unit` trim 后为「ml」
- **THEN** 近 N 日柱图与某日折线图 Y 顶 MUST 显示「ml」

#### Scenario: 计数空单位回退

- **WHEN** 选中计数事件且 `unit` 为空或仅空白
- **THEN** 上述有数值 Y 的图 Y 顶 MUST 显示「量」

#### Scenario: 计次柱图有单位、时间轴无

- **WHEN** 选中计次事件
- **THEN** 近 N 日柱图 Y 顶 MUST 显示「次」，且某日时间轴 MUST NOT 显示数值 Y 单位文案
---
---
---
---
---
---
---
---
---

<!-- migrated-from: trends-count-day-timeline -->

### Requirement: 计次某日采用时间轴图

For `eventType == one` (count-once) events, the selected-day detail chart SHALL be a 0–24 hour occurrence timeline without a numeric Y axis.

当当前事件 `eventType` 为 `one` 时，某日详图 MUST 渲染 **0–24 小时时间轴图**，MUST NOT 使用数值 Y 轴，MUST NOT 使用折线图或无标注的纯散点图作为主表达。

#### Scenario: 计次打开某日详图

- **WHEN** 用户选中计次事件且某日详图可见
- **THEN** 该区域 MUST 为时间轴表达，且 MUST NOT 显示数值 Y 刻度

### Requirement: 四时段背景与事件色交叉

The count-day timeline SHALL divide the day into four background bands—凌晨、早、午、晚—at 00–06 / 06–12 / 12–18 / 18–24, each tinted by blending a band base color with the event accent.

时间轴背景 MUST 分为四段：**凌晨 00:00–06:00、早 06:00–12:00、午 12:00–18:00、晚 18:00–24:00**；各段底色 MUST 与当前事件 accent **交叉渲染**（混合或叠色），使时段可辨且仍带事件品牌感。

#### Scenario: 四段可见

- **WHEN** 计次某日时间轴渲染完成
- **THEN** 用户 MUST 能区分凌晨/早/午/晚四块背景，且色调与事件 accent 相关

### Requirement: 发生点下伸细线与时刻

Each occurrence on the count-day timeline SHALL render a marker on the time axis, a short thin leader line extending below the marker, and the concrete `HH:mm` time below that line.

每条发生记录 MUST 在对应时刻位置绘制发生点；点下方 MUST 延伸一条短细线；细线下方 MUST 显示该发生的具体时间（`HH:mm`）。

#### Scenario: 单次发生标注

- **WHEN** 选中日存在一条计次发生记录于本地 08:30
- **THEN** 时间轴在约 08:30 处 MUST 有发生点、点下细线，以及文案 `08:30`

#### Scenario: 多次发生

- **WHEN** 选中日存在多条计次发生
- **THEN** 每条 MUST 各自具备点、下伸细线与时刻文案

### Requirement: 发生点位于四段背景带垂直中心

Count-day timeline occurrence markers SHALL sit at the vertical center of the four day-part background bands.

计次时间轴上每个发生点 MUST 画在四时段背景带的垂直中心，MUST NOT 落在背景带底边轴线位置。

#### Scenario: 单点居中

- **WHEN** 选中日有一条计次发生
- **THEN** 该发生点 MUST 处于背景色带垂直中部

### Requirement: 时刻文案留在背景带内且细线长度不变

Occurrence time labels SHALL remain inside the background band area; the thin leader line below each marker SHALL keep approximately the current short length and MUST NOT be lengthened to push labels outside the band.

发生点对应的 `HH:mm` 文案 MUST 位于背景色区域内，MUST NOT 跨出背景色带外。点下细线长度 MUST 保持与现网短细线相当，MUST NOT 为了把文案甩到带外而加长。

#### Scenario: 时刻在带内

- **WHEN** 时间轴绘制带有时刻标注的发生点
- **THEN** 时刻文字 MUST 仍落在四段背景填充范围内，且细线未明显加长

### Requirement: 轴时刻刻度与背景带分离

Bottom hour tick labels (0/6/12/18/24) SHALL sit below the background bands with clear separation from the band fill.

X 轴 0/6/12/18/24 刻度文案 MUST 位于背景带下方并与带有间距，避免贴死在背景色边缘。

#### Scenario: 刻度下移

- **WHEN** 计次时间轴渲染完成
- **THEN** 小时刻度 MUST 在背景带下方可读，且不与带内时刻标注抢同一垂直位置

### Requirement: 时间轴轴线使用事件色

Count-day timeline axis and tick marks SHALL use the event accent color.

计次时间轴的底轴与小时刻度短线 MUST 使用当前事件 accent（可半透明），MUST NOT 使用与事件无关的固定白灰作为主轴色。

#### Scenario: 轴色随事件

- **WHEN** 用户查看计次某日时间轴
- **THEN** 轴线视觉 MUST 与事件 accent 一致

### Requirement: 四段背景整体变浅

The four day-part background bands SHALL be rendered lighter so markers and time labels remain readable.

四时段背景填充 MUST 整体浅于现网偏深表现（降低不透明度或提高与浅色的混合），在可区分时段的前提下 MUST NOT 压过发生点与时刻文案。

#### Scenario: 背景可读

- **WHEN** 时间轴带有发生点与 `HH:mm`
- **THEN** 背景带 MUST 明显浅于先前深底，且时刻文案仍清晰

### Requirement: 近距时刻上下交替标注

Occurrence time labels SHALL alternate below and above the marker by sorted index (even: below first, odd: above) to reduce overlap when points are close.

发生点按时刻排序后，时刻标注 MUST 按序号奇偶交替：偶数先下、奇数再上，以此类推；细线长度 MUST 保持短段。本规则按序号交替，不要求像素距离检测。

#### Scenario: 相邻两点

- **WHEN** 选中日有两条接近的发生记录
- **THEN** 靠前一条的时刻 MUST 在点下方区域，后一条 MUST 在点上方区域（或按 0/1 序号对应下/上）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: trends-daily-labeled-axes -->

### Requirement: 展示「今日」趋势数据

The system SHALL provide a trend view mode (segment/tab/filter) that restricts plotted points to the **current local calendar day** for the selected event series (mock data MUST include points within today for demo).

#### Scenario: 用户选择今日

- **WHEN** 用户选择「今日」范围查看某一事件趋势
- **THEN** 图表必须仅渲染时间戳落在今日的数据点（若无点则显示空状态）

### Requirement: 横纵坐标与日期横轴

The system SHALL display visible **horizontal and vertical axes** with tick labels on the trend chart. The **horizontal axis MUST represent event dates** derived from each point’s timestamp; the vertical axis MUST represent the metric value scale.

#### Scenario: 横轴显示日期

- **WHEN** 今日范围内存在多个不同日期的点（跨日边界或时区演示数据）
- **THEN** 横轴刻度或标签必须能辨识对应日期（允许以 `MM-dd` 等短格式）

#### Scenario: 纵轴显示数值

- **WHEN** 图表渲染任意非空序列
- **THEN** 纵轴必须展示与数据范围一致的数值刻度或等效标签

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

<!-- migrated-from: trends-dual-chart-layout -->

### Requirement: 趋势中心双图均分布局

The trends center SHALL present two chart regions for the selected event—an N-day totals chart and a selected-day detail chart—and MUST split available space evenly by orientation.

趋势中心 MUST 同时展示**近 N 日总量图**与**选中某日详图**两块区域。纵屏 MUST 上下排列且两图均分可用高度；横屏 MUST 左右排列且两图均分可用宽度。各图标题 MUST 在所属区域内横向居中，并以当前事件 accent 着色。

#### Scenario: 纵屏双图

- **WHEN** 用户在竖屏方向打开趋势中心且序列可渲染
- **THEN** 系统 MUST 以上下两块等分区域分别展示近 N 日图与某日详图

#### Scenario: 横屏双图

- **WHEN** 用户在横屏方向打开趋势中心且序列可渲染
- **THEN** 系统 MUST 以左右两块等分区域分别展示近 N 日图与某日详图，且各自标题 MUST 在该区域内居中

### Requirement: 近 N 日与某日图标题文案

The N-day chart title SHALL include the event logo, event name, and a “近 n 日总量趋势图” phrase; the day chart title SHALL show the selected calendar day with a secondary line containing the event logo, name, and “24小时内趋势图”.

近 N 日图标题 MUST 为「{事件 logo}{事件名}近 n 日总量趋势图」（n 为当前预设天数）。某日图主标题 MUST 为选中自然日的可读日期；副文案（小字）MUST 为「{事件 logo}{事件名}24小时内趋势图」。标题行与图标题内的 logo MUST 均展示（与选择行 logo 并存）。

#### Scenario: 近7日标题

- **WHEN** 当前范围为近7日且已选事件名为「喂奶」
- **THEN** 近 N 日图标题 MUST 含该事件 logo、名称「喂奶」及「近7日总量趋势图」

#### Scenario: 某日副标题

- **WHEN** 选中日为本地自然日 D
- **THEN** 某日图副文案 MUST 含事件 logo、事件名与「24小时内趋势图」

### Requirement: 选中日状态机

The trends center SHALL keep a selected local calendar day that defaults to today, MUST NOT persist it, MUST preserve it across in-page event switches, and MUST reset to today when a range change excludes it.

选中日 MUST 默认为本地「今日」且 MUST NOT 写入持久化。用户在当前页切换事件时 MUST 保持选中日不变。用户更改时间范围预设后：若选中日仍落在新区间内 MUST 保持；否则 MUST 重置为今日。用户点击近 N 日图某一柱 MUST 将选中日切换为该柱对应自然日并刷新某日详图。

#### Scenario: 换事件保持选中日

- **WHEN** 用户已选中非今日的某日 D 后在本页切换事件
- **THEN** 选中日 MUST 仍为 D，且某日详图 MUST 按新事件在 D 的数据渲染（或骨架）

#### Scenario: 换范围导致越界

- **WHEN** 选中日为 10 日前且用户将范围改为近7日
- **THEN** 选中日 MUST 重置为今日

#### Scenario: 点击柱切换日

- **WHEN** 用户点击近 N 日图中对应日期 D 的柱
- **THEN** 选中日 MUST 变为 D，且某日详图 MUST 切换为 D 的数据

### Requirement: 某日无数据展示骨架

When the selected day has no records for the current event, the day-detail region SHALL show a chart skeleton and MUST NOT show empty-state copy.

当选中日在当前事件下无可用记录时，某日详图区域 MUST 展示图表骨架（轴/轨道占位），MUST NOT 展示「暂无数据」等空态文案。该规则对今日与非今日选中日均适用。

#### Scenario: 今日无数据

- **WHEN** 选中日为今日且该事件今日无记录
- **THEN** 某日详图 MUST 为骨架且 MUST NOT 出现空态文案

#### Scenario: 历史日无数据

- **WHEN** 选中日为区间内某历史日且无记录
- **THEN** 某日详图 MUST 同样为骨架而非空态文案

### Requirement: Chrome 行返回与选择控件纵向对齐

The trends chrome row SHALL place the back control in the same horizontal row as the event selector and range chip, vertically centered with them.

趋势页返回控件 MUST 与事件选择、日期范围入口处于同一选择行，并 MUST 纵向居中对齐；MUST NOT 仅用与选择行脱节的绝对定位导致视觉错位。

#### Scenario: 纵屏对齐

- **WHEN** 用户打开趋势中心且选择行可见
- **THEN** 返回图标与事件名行、日期 chip MUST 处于同一水平行并纵向居中

### Requirement: 返回图标随壳可读

The back icon color SHALL follow shell semantic text color so it remains visible on light shells.

返回图标颜色 MUST 使用壳层语义主文字色（如 `AppColor.textPrimary`）；浅色壳下 MUST 为深色可读色，MUST NOT 写死为白色以致不可见。

#### Scenario: 浅色壳

- **WHEN** 当前为浅色壳主题
- **THEN** 返回图标 MUST 为深色系且在玻璃背景上可读

### Requirement: 日期范围入口为可点 chip

The range preset entry SHALL render as a rounded chip with a trailing expand_more affordance.

日期范围文案 MUST 置于圆角底布局中，右侧 MUST 显示向下箭头，以表明可点击打开预设 Sheet。

#### Scenario: Chip 可见

- **WHEN** 选择行渲染完成
- **THEN** 右侧范围入口 MUST 呈圆角底并带向下箭头

### Requirement: 点击近 N 日柱更新某日详图

Selecting a bar on the N-day chart SHALL update the selected day and refresh the day-detail chart.

用户点击近 N 日图某一柱后，选中日 MUST 变为该柱对应自然日，且某日详图 MUST 切换为该日数据或骨架。

#### Scenario: 点柱切换日

- **WHEN** 用户点击近 N 日图中日期 D 的柱
- **THEN** 某日详图标题与内容 MUST 对应该日 D
---
---
---
---
---
---
---
---
---

<!-- migrated-from: trends-entry-login-gate -->

### Requirement: 喂养沉浸头趋势入口 MUST 先过远端门禁再导航

When the user taps the Trends control on the feeding immersive header, the client MUST run the same remote gate as other feeding remote actions (`_ensureRemoteGate` or equivalent: require login, then require bound baby / non-empty `deviceNo`). The client MUST navigate to `/trends` only after that gate returns success. If the gate fails (user dismisses, or is sent to login/bind), the client MUST NOT push `/trends` in that tap handling. 用户点击喂养沉浸头趋势控件时，客户端 MUST 执行与喂养页其它远端操作相同的远端门禁（登录，再绑定宝宝/`deviceNo`）；仅门禁成功后 MUST 导航至 `/trends`；门禁失败时 MUST NOT 因该次点击 push `/trends`。

#### Scenario: 未登录点击趋势

- **WHEN** 用户未登录且点击喂养沉浸头趋势入口
- **THEN** 客户端 MUST 展示需要登录的确认（或等价门禁 UI）
- **AND** MUST NOT 在该次点击处理中导航至 `/trends`

#### Scenario: 已登录未绑定点击趋势

- **WHEN** 用户已登录但未绑定宝宝（无有效 `deviceNo`）且点击喂养沉浸头趋势入口
- **THEN** 客户端 MUST 展示绑定宝宝的确认（或等价门禁 UI）
- **AND** MUST NOT 在该次点击处理中导航至 `/trends`

#### Scenario: 已登录且已绑定点击趋势

- **WHEN** 用户已登录且已绑定宝宝，并点击喂养沉浸头趋势入口
- **THEN** 客户端 MUST 导航至 `/trends`
---

<!-- migrated-from: trends-leaf-event-picker -->

### Requirement: 趋势页仅可选叶子事件

The trends event picker SHALL list only leaf catalog entries with a valid `eventType`, and MUST NOT list parent events that have children. 趋势页事件选择器必须仅展示**叶子节点**，且必须具有合法 **`eventType`**；任何在 catalog 中存在子项的父级目录事件不得出现在列表中。

#### Scenario: 父级目录不可选

- **WHEN** 事件 P 在 catalog 中至少有一个子项
- **THEN** 趋势页 picker 不得展示 P

#### Scenario: 叶子可选

- **WHEN** 事件 L 无子项且 `eventType` 为 `number|time|one` 之一
- **THEN** L 必须出现在趋势页 picker 中

### Requirement: 趋势默认选中与失效 fallback
When the catalog loads or changes, the trends screen MUST keep `_selectedKey` pointing to a valid leaf, prefer restoring last remembered valid selection, or fall back to the first leaf in API order.

目录加载或变更时，趋势页当前选中项必须仍为有效叶子；进入页面时若存在“上次记忆且仍有效”的事件，必须优先恢复该事件；若当前 key 为空、指向父节点、已不在 catalog 中，或记忆无效，必须 fallback 到**第一个叶子**（API 顺序），并重新加载序列数据。

#### Scenario: 首次进入且存在有效记忆

- **WHEN** 用户打开趋势页，catalog 含至少一个合法叶子，且本地记忆事件仍有效
- **THEN** 默认选中项必须为该记忆事件，而非固定第一个叶子

#### Scenario: 首次进入且无有效记忆

- **WHEN** 用户打开趋势页且 catalog 含至少一个合法叶子，但本地记忆缺失或无效
- **THEN** 默认选中项必须为第一个合法叶子，而非任意 `catalog.first`

#### Scenario: 选中项变为父节点

- **WHEN** 目录刷新后原选中 id 对应事件变为有子节点的父级
- **THEN** 必须自动切换到第一个合法叶子并刷新趋势序列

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

<!-- migrated-from: trends-predict-accuracy -->

### Requirement: N-day trend bars SHALL show per-day prediction accuracy above each bar when samples exist

When the trends center presents the N-day volume overview bar chart for the currently selected event, the client MUST compute a prediction accuracy percentage for each local calendar day bucket in that chart. For each day that has at least one eligible history sample under the selected event’s catalog root, the client MUST render an integer percent label (e.g. `85%`) above that day’s volume bar. Days with zero eligible samples MUST omit the accuracy label (MUST NOT show a placeholder such as `—` solely for empty days). The existing selected-bar volume top label behavior MUST remain; accuracy labels MUST NOT replace volume top labels. Eligible samples MUST be history rows that already store a usable `expectStartTime` (positive unix seconds); the client MUST NOT replay interval prediction to invent `expect*` for scoring. A sample MUST count as a hit when the absolute difference between the record’s actual start unix seconds and `expectStartTime` is ≤ 1800 seconds; the day’s accuracy MUST be `round(100 * hits / sampleCount)`. Scope is the selected event root and the same N-day window as the volume bars. v1 MUST NOT require duration/amount dimensions in the score.

趋势中心展示当前选中事件的近 N 日总量柱图时，客户端 MUST 按图内每个本地自然日桶计算预测准确率。该日在选中事件目录根下至少有一条合格历史样本时，MUST 在该日量柱上方展示整数百分比（如 `85%`）。零合格样本的日子 MUST 省略准确率标签（MUST NOT 仅为空日画 `—`）。既有「仅选中柱显示量顶标」MUST 保留；准确率标签 MUST NOT 取代量顶标。合格样本 MUST 为已存可用 `expectStartTime`（正 unix 秒）的历史行；MUST NOT 重放间隔预测伪造 expect* 再计分。样本在 `|实际 start 秒 − expectStartTime| ≤ 1800` 时计命中；日准确率 MUST 为 `round(100 * hits / sampleCount)`。范围 MUST 为选中事件根且与量柱同一 N 日窗。v1 MUST NOT 要求把 duration/amount 维纳入得分。

#### Scenario: Day with hits shows percent above bar

- **WHEN** 近 7 日柱图某自然日有 2 条带 `expectStartTime` 的样本且均命中（误差 ≤30 分钟）
- **THEN** 该日量柱上方 MUST 显示 `100%`（或等价四舍五入结果）

#### Scenario: Empty expect day omits accuracy label

- **WHEN** 某自然日有喂养量柱但当日无任何带可用 `expectStartTime` 的样本
- **THEN** 该日 MUST NOT 显示准确率百分比标签
- **AND** 量柱与其它日准确率展示 MUST 仍可正常

#### Scenario: No replay for legacy rows

- **WHEN** 某日仅有无 expect* 的历史行
- **THEN** 这些行 MUST NOT 进入准确率分母
- **AND** MUST NOT 用当前算法回放填假 `expectStartTime` 后再计分

#### Scenario: Volume top label still selected-only

- **WHEN** 用户选中某一日量柱且该日有准确率标签
- **THEN** 量顶标（总量+单位）MUST 仍仅出现在选中柱
- **AND** 准确率 `%` MUST 不因「未选中」而从有样本的日子消失

#### Scenario: Miss outside thirty-minute window

- **WHEN** 某日 1 条样本 `|actual − expectStartTime| = 1801` 秒
- **THEN** 该样本 MUST 计未命中
- **AND** 若仅此一条，当日准确率 MUST 为 `0%`
---
---
---
---
---
---

<!-- migrated-from: trends-selected-event-memory -->

### Requirement: 趋势中心必须记忆并恢复上次事件选择
The system MUST persist the last selected valid trend leaf event and restore it on next visit.

趋势中心在用户切换事件并确认后，必须持久化该事件 ID。用户下次进入趋势中心时，系统必须优先恢复该记忆事件（前提是该事件在当前目录中仍为合法叶子事件）。

#### Scenario: 切换事件后写入记忆

- **WHEN** 用户在趋势中心选择器中将事件从 A 切换为 B 且 B 为合法叶子
- **THEN** 系统必须将 B 的事件 ID 写入本地持久化存储

#### Scenario: 再次进入优先恢复

- **WHEN** 用户此前已记忆事件 B，且再次进入趋势中心时 B 仍在当前合法叶子集合中
- **THEN** 系统必须默认选中 B，并基于 B 加载趋势序列

#### Scenario: 记忆失效自动回退

- **WHEN** 本地记忆事件缺失、不可解析，或对应事件已不在当前合法叶子集合中
- **THEN** 系统必须回退到目录顺序中的第一个合法叶子事件，并正常加载趋势序列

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
