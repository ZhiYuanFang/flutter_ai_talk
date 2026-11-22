# home-feeding

## Purpose

首页喂养壳、事件录入与输入模式、时间线展示动效，以及首页相关提示与录入体验。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: active-event-timer -->

### Requirement: 进行中计时判定

The system SHALL treat a history record as an active timing session when `eventNumber == 0` and end time is unset per `historyInstantUnset`. 系统必须把 `eventNumber == 0` 且结束时间按 `historyInstantUnset` 判定为未设置的历史记录视为**进行中计时**；开始时刻为 `startTime`（缺失时用 `createdAt`），与列表/详情既有解析一致。

#### Scenario: 未结束的计时记录

- **WHEN** 记录的 `eventNumber` 为 0 且 `endTime` 未设置
- **THEN** 系统必须将该记录标记为进行中，并启用实时时长与停止能力

#### Scenario: 已结束的计时记录

- **WHEN** 记录的 `eventNumber` 为 0 且 `endTime` 已有效
- **THEN** 系统不得将其视为进行中，不得展示实时 tick 或停止按钮

### Requirement: 进行中已计时长格式

The system SHALL format elapsed active timing as `MM:SS` when under one hour and as `HH:MM:SS` when one hour or more. 系统必须把进行中已计时长格式化为：不足 1 小时为 **`MM:SS`**（分、秒均两位、零填充，如 `05:23`）；满 1 小时及以上为 **`HH:MM:SS`**（时、分、秒均两位、零填充，如 `01:12:05`）。计算基准为当前时刻与开始时刻之差，每秒更新。

#### Scenario: 不足一小时

- **WHEN** 进行中记录已过去 5 分 23 秒
- **THEN** 展示必须为 `05:23`

#### Scenario: 满一小时及以上

- **WHEN** 进行中记录已过去 1 小时 12 分 5 秒
- **THEN** 展示必须为 `01:12:05`

### Requirement: 直接停止进行中计时

The system SHALL end an active timing session by updating the record with `endTime` set to the current time via the existing history update API, without a confirmation dialog. 系统必须通过既有历史更新接口（`updateHistoryRecord` / `POST /device/history/api/event/update`）将 `endTime` 设为当前时间以结束进行中计时；**不得**弹出二次确认。必须保留原 `remark` 与 `startTime`（除非网关另有约定）。

#### Scenario: 用户点击停止

- **WHEN** 用户在主页历史行或详情预览点击「停止」且请求成功
- **THEN** 该记录必须变为已结束状态，UI 停止每秒刷新，并展示与既有规则一致的已结束文案

#### Scenario: 停止请求失败

- **WHEN** 停止请求被网关拒绝或网络失败
- **THEN** 系统必须保持进行中状态与实时展示，并向用户提示错误（与现有仓库 Toast 一致）

### Requirement: 存在进行中时每秒刷新

The system MUST refresh active timing displays at least once per second while any active timing record is visible on the current screen. 当当前屏幕存在至少一条进行中计时记录时，系统必须至少每秒刷新一次相关 UI（主页历史列表或详情预览）；无进行中记录时不得维持周期性刷新定时器。

#### Scenario: 主页存在进行中

- **WHEN** 主页历史列表包含一条或多条进行中记录且页面处于前台
- **THEN** 各行已计时长必须每秒更新

#### Scenario: 详情预览进行中

- **WHEN** 用户在详情预览模式打开一条进行中记录
- **THEN** 已计时长必须每秒更新直至结束或离开页面

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: appointment-add-prefills-next-remark -->

### Requirement: After normal appointment add, next sheet SHALL prefill prior appointment remark

After a successful **normal add** (`EventRecordIntent.add`) for an appointment root, the client MUST still clear the root `nextAt` via the existing clear path before presenting the dedicated next-appointment sheet, and MUST NOT change that clear-success/fail gate. Before invoking clear, the client MUST read the current root `appointment_next.remark` (via `ensureAppointmentNext` or equivalent cache). When clear succeeds and the sheet is presented, the remark input MUST be initialized to that read value (empty string if none). The client MUST NOT hard-code an empty `initialRemark` that discards a non-empty prior remark. On save, the client MUST PUT the remark as edited in the sheet (prefilled value is included unless the user changes or clears it). 正常新增后仍 MUST 先按既有逻辑清空 nextAt 再弹 sheet；清空前 MUST 读取约定备注；弹 sheet 时备注框 MUST 预填该值；保存 MUST 带上框内当前备注。

#### Scenario: Prefill non-empty remark after clear

- **WHEN** 用户正常新增预约根成功，且清空前该根 `appointment_next.remark` 为非空字符串，且清空 nextAt 成功
- **THEN** 专用下次预约 sheet 的备注输入框 MUST 初始显示该非空备注（MUST NOT 强制空白）

#### Scenario: Empty remark stays empty

- **WHEN** 用户正常新增预约根成功，且清空前约定备注为空或不存在，且清空成功
- **THEN** 备注输入框 MUST 初始为空串

#### Scenario: Clear failure unchanged

- **WHEN** 用户正常新增预约根成功，但清空 nextAt 失败
- **THEN** 客户端 MUST 提示错误且 MUST NOT 弹专用 sheet（与既有行为一致）；预填逻辑 MUST NOT 绕过该门闸

#### Scenario: Save carries prefilled remark

- **WHEN** 预填非空备注后用户未改备注并确认保存正 nextAt
- **THEN** 客户端 MUST PUT 含该预填 `remark`（与 sheet 内当前值一致）
---
---
---
---
---

<!-- migrated-from: appointment-event-client -->

### Requirement: Client MUST recognize appointment events from catalog

The client MUST parse `isAppointment` from event options (or equivalent catalog payload). When the field is missing or zero/false, the event MUST be treated as non-appointment. The client MUST NOT infer appointment solely from `eventType=one`. Appointment read/write, prediction nodes, and pending sync MUST use the catalog **root** `eventId`. 客户端 **必须** 从事件 options 解析 `isAppointment`；缺失或假值 **必须** 视为非预约；**不得** 仅因 `eventType=one` 判定为预约；预约相关读写与同步 **必须** 使用根 eventId。

#### Scenario: Options marks vaccine as appointment

- **WHEN** options 某事件 `isAppointment` 为真（如 `1`）
- **THEN** 客户端 MUST 将该事件按预约事件处理（预测与编辑分流）

#### Scenario: Missing field defaults non-appointment

- **WHEN** options 项无 `isAppointment` 字段
- **THEN** 客户端 MUST 按非预约事件处理

#### Scenario: Child flag resolves to root id

- **WHEN** 子事件带 `isAppointment` 且存在 catalog 根
- **THEN** 客户端 MUST 以根 eventId 调用预约 API 并纳入预测/pending

### Requirement: Appointment prediction card MUST use next trigger time not interval

For appointment events on the smart prediction surface, the client MUST NOT present the per-card 「补充大概多久一次」 flow. The client MUST present 「补充下次」 (or equivalent) that opens the dedicated next-appointment sheet. Cards with no stored nextAt MUST still be shown when other prediction-card rules allow, without emitting a pushable pending node. 预约事件预测卡 **不得** 走间隔补充；**必须** 以「补充下次」打开专用 sheet；无约定卡在可展示时仍展示且 **不得** 产生可推送节点。

#### Scenario: Appointment card opens next-time sheet

- **WHEN** 用户在预约预测卡上发起「补充下次」
- **THEN** 客户端 MUST 打开专用下一次预约 sheet，MUST NOT 打开间隔 picker 作为默认补充 UI

#### Scenario: No nextAt card visible without pending

- **WHEN** 预约事件 `nextAt=0` 且该根事件预测卡按目录规则可见
- **THEN** 卡 MUST 可展示并提供「补充下次」，且 MUST NOT 将该事件以正 nextAt 写入 pending

### Requirement: Appointment events MUST NOT use interval-sample prediction

When `isAppointment` is true, the client MUST NOT compute next occurrence via the interval-sample predictor. If a stored `nextAt>0` exists for the root `(deviceNo, eventId)`, that instant MUST be the prediction result even when it is in the past (UI MUST mark overdue; pending MUST still include it). If `nextAt==0` or absent, the client MUST NOT emit a pushable prediction node for that event. 预约事件 **不得** 用间隔样本推演；有约定（含过期）则以为预测结果并仍可推送；无约定则 **不得** 产生可推送节点。

#### Scenario: User-set nextAt becomes prediction

- **WHEN** 预约事件已持久化 `nextAt=T`（T>0）
- **THEN** 该事件预测结果 MUST 为时间 T

#### Scenario: Overdue nextAt still pushable

- **WHEN** 预约事件 `nextAt=T>0` 且 T 早于当前时间
- **THEN** UI MUST 标过期，且 pending MUST 仍包含该 eventId 与 T

#### Scenario: No nextAt means no pending node

- **WHEN** 预约事件 `nextAt=0`
- **THEN** 客户端 MUST NOT 将该事件以正 `nextAt` 写入 predict-imminent pending 列表

### Requirement: Client MUST sync appointment nextAt via dedicated API

The client MUST read and write next trigger time through `GET`/`PUT /device/app/api/appointment/next` with `deviceNo` and root `eventId`, independent of history CRUD. `nextAt=0` MUST mean no appointment. Editing any history row of the same root MUST show the same nextAt. 客户端 **必须** 经独立预约 API 读写下次约定；与 history 解耦；`0` 表示无约定；同根任意历史行回填相同。

#### Scenario: Edit sheet loads server nextAt

- **WHEN** 用户打开某预约事件的编辑 sheet（无论点哪条 history）
- **THEN** 客户端 MUST GET 该根 `(deviceNo, eventId)` 的 nextAt 并显示

#### Scenario: Edit sheet tap to modify

- **WHEN** 用户在编辑页点击下次预约时间
- **THEN** 客户端 MUST 打开专用下一次预约 sheet 供修改

### Requirement: Clear appointment MUST be edit-sheet only

The client MUST provide clear-appointment (`PUT nextAt=0` then pending omit) **only** on the history edit surface. The dedicated next-appointment sheet used after add/supplement or from the prediction card MUST NOT offer clear. 清空预约 **必须** 仅在编辑 history 页提供；打点后/预测卡专用 sheet **不得** 提供清空。

#### Scenario: Clear from edit sheet

- **WHEN** 用户在编辑页清空下次约定
- **THEN** 客户端 MUST PUT `nextAt=0`，且 MUST 在随后的 pending 同步中移除该根 eventId

#### Scenario: Dedicated sheet has no clear

- **WHEN** 用户打开专用下一次预约 sheet（新增/补充引导或预测卡）
- **THEN** UI MUST NOT 提供清空预约操作；用户仅可确认时间或按现有关闭逻辑退出

### Requirement: Post-write prompt MUST use dedicated next-appointment sheet when empty or overdue

After a successful **「补充上一次」** for an appointment root, the client MUST NOT alter the existing add UI. When the root nextAt is missing/`0` or overdue, the client MUST present the dedicated next-appointment sheet; when nextAt is in the future, the client MUST NOT present that sheet. After a successful **normal add** (`EventRecordIntent.add`) for an appointment root, the client MUST first clear the root nextAt via `PUT nextAt=0` (and pending omit semantics). If that clear fails, the client MUST show an error affordance and MUST NOT present the dedicated sheet. If clear succeeds, the client MUST present the dedicated next-appointment sheet so the user sets the next appointment. The client MUST NOT clear nextAt on supplement, prediction-card edit, or countdown-edit paths. 预约事件「补充上一次」成功后仍仅空/过期弹专用 sheet、已是未来则不弹、不清空。正常新增成功后 **必须** 先 PUT `nextAt=0`；清空失败 **必须** 提示且 **不得** 弹 sheet；清空成功 **必须** 弹专用 sheet。补充/预测卡改约/倒计时改约路径 **不得** 先清空。

#### Scenario: Add succeeds then clear then prompt

- **WHEN** 用户按现网流程新增预约事件记录成功
- **THEN** 客户端 MUST 先对该根 PUT `nextAt=0`
- **AND** 清空成功后 MUST 弹出专用下一次预约 sheet
- **AND** MUST NOT 为嵌入 nextAt 而修改原新增页

#### Scenario: Add clear fails does not prompt

- **WHEN** 用户新增预约记录成功但清空 nextAt 的 PUT 失败
- **THEN** 客户端 MUST 提示失败
- **AND** MUST NOT 弹出专用下一次预约 sheet

#### Scenario: Add clears even when future nextAt existed

- **WHEN** 用户新增成功且该根原先已有未来 `nextAt`
- **THEN** 客户端 MUST 仍先清空再弹专用 sheet（不得因未来约定而跳过）

#### Scenario: Supplement succeeds when overdue

- **WHEN** 「补充上一次」成功且该根 `nextAt` 已过期
- **THEN** 客户端 MUST 弹出专用下一次预约 sheet
- **AND** MUST NOT 因补充而先 PUT `nextAt=0`

#### Scenario: Supplement with future nextAt does not prompt

- **WHEN** 「补充上一次」成功且该根已有未来 `nextAt`
- **THEN** 客户端 MUST NOT 弹出专用下一次预约 sheet
- **AND** MUST NOT 清空该 nextAt

### Requirement: Dedicated next-appointment sheet MUST use logo title and datetime wheels

The dedicated sheet MUST use a top-bottom layout: top copy `{event logo}下一次{event name}预约时间`; directly below the title, a **tappable year row** showing the selected year; then **four scroll columns** for month, day, hour, and minute (not a `dateAndTime` combined picker that omits a discoverable year control, and not five columns in one row). Activating the year row MUST open a year picker (e.g. glass single-wheel) covering the allowed year range. Day column MUST clamp to the valid days of the selected year/month. Confirm MUST PUT a positive nextAt and trigger pending sync. 专用 sheet **必须** 上语文案含 logo 与事件名；标题下 **必须** 有可点年份行；主区为**月/日/时/分四列**滚轮（不得用无年控件的合列 dateAndTime，也不得五列挤一行）；点年份 **必须** 可另选年；日列 **必须** 随年月合法收束；确认 **必须** PUT 正 nextAt 并触发 pending 同步。

#### Scenario: Confirm writes nextAt

- **WHEN** 用户在专用 sheet 确认所选日期时间
- **THEN** 客户端 MUST 对根 eventId PUT 对应正 nextAt，并 MUST 触发 pending 整表同步使该事件以该时间出现在 events 中

#### Scenario: Year row opens year picker

- **WHEN** 用户打开专用下一次预约 sheet 并点按标题下方的年份行
- **THEN** 客户端 MUST 打开年份选择器，使用户可选择不同年份
- **AND** 主区 MUST 为月/日/时/分四列（不得与年份挤在同一行五列）

### Requirement: Appointment card countdown MUST open next-appointment sheet

When a hot (non-demo) appointment prediction card shows a countdown (or overdue countdown copy) for a stored nextAt, activating the countdown block (caption and time digits) MUST open the dedicated next-appointment sheet with the current nextAt as initial value, and MUST NOT trigger the card's add-feeding path. The same behavior MUST apply in portrait and landscape layouts. 热态预约卡展示 countdown（含逾期）时，点按倒计时块 **必须** 打开专用改约 sheet（以当前 nextAt 为初值），**不得** 走加喂养；竖屏与横屏 **必须** 一致。

#### Scenario: Portrait countdown edits nextAt

- **WHEN** 竖屏热态预约卡展示 countdown，用户点按倒计时块
- **THEN** 客户端 MUST 打开专用下一次预约 sheet
- **AND** MUST NOT 因此调用加喂养 `handleEventGridTap`

#### Scenario: Landscape countdown edits nextAt

- **WHEN** 横屏热态预约卡对预约根展示 countdown，用户点按倒计时块
- **THEN** 客户端 MUST 打开专用下一次预约 sheet
- **AND** MUST NOT 因此调用加喂养

#### Scenario: Card body outside countdown still adds

- **WHEN** 热态预约卡有 countdown，用户点按倒计时块以外的卡片主体（非开关/上一次/CTA）
- **THEN** 客户端 MAY/MUST 仍按既有卡点规则走加喂养（本需求不取消整卡新增）
---
---

### Requirement: Client MUST present supplement-next only on non-list appointment surfaces

For appointment events on the smart prediction surface, the client MUST NOT present the per-card 「补充大概多久一次」 flow. The client MUST present 「补充下次」 (or equivalent) that opens the dedicated next-appointment sheet on **waterfall/compact** (and landscape compact) appointment cards. The vertical list MUST NOT show appointment root cards at all (including when nextAt is 0), so list MUST NOT be the host for「补充下次」. Cards with no stored nextAt MUST still be shown on waterfall/compact when other prediction-card rules allow, without emitting a pushable pending node. 预约「补充下次」MUST 在瀑布/compact；竖列表 MUST NOT 展示预约根；无约定卡在瀑布仍可展示且 MUST NOT 产生可推送节点。

#### Scenario: Supplement next on waterfall

- **WHEN** 用户在瀑布预约卡上发起「补充下次」
- **THEN** 客户端 MUST 打开专用下一次预约 sheet，MUST NOT 打开间隔 picker

#### Scenario: No appointment card on vertical list

- **WHEN** 预约根 nextAt=0 且布局为竖列表
- **THEN** 该根 MUST NOT 出现在竖列表

### Requirement: Client MUST sync appointment nextAt and remark via dedicated API

The client MUST read and write next trigger time **and remark** through `GET`/`PUT /device/app/api/appointment/next` with `deviceNo`, root `eventId`, `nextAt`, and `remark`, independent of history CRUD. `nextAt=0` MUST mean no appointment (and MUST clear remark per twin). Editing any history row of the same root MUST show the same nextAt/remark. 客户端 MUST 经预约 API 读写 nextAt 与 remark；与 history 解耦；`nextAt=0` MUST 无约定（备注按 twin 清空）。

#### Scenario: GET returns remark

- **WHEN** 客户端 GET 某根预约 next 且服务端存有备注
- **THEN** 响应 MUST 含非空 `remark` 供 sheet/卡展示

#### Scenario: PUT writes remark with nextAt

- **WHEN** 用户在专用 sheet 确认正 nextAt 与备注
- **THEN** 客户端 MUST PUT 含该 `nextAt` 与 `remark` 并触发 pending 同步

### Requirement: Appointment card copy and logo SHALL use appointment semantics

On waterfall/compact appointment cards, user-visible captions that would otherwise say 预测/预计 for non-appointment cards MUST use 预约 wording instead (e.g. toggle / clock-mode / countdown family). When forecast is enabled and a countdown is shown, the event logo MUST remain inline to the left of the event name and MUST NOT use the large centered hero logo above the countdown. 预约卡文案 MUST 用「预约」语义；推演开时 logo MUST 在标题左侧，MUST NOT 居中放大。

#### Scenario: Copy uses 预约

- **WHEN** 瀑布展示预约热态卡
- **THEN** 倒计时/开关相关可见文案 MUST 使用预约用语，MUST NOT 使用「预测」「预计」作为该卡主文案

#### Scenario: Logo stays leading

- **WHEN** 预约卡推演开启且展示 countdown
- **THEN** logo MUST 在事件名左侧，MUST NOT 在倒计时上方居中大图

### Requirement: Appointment last-occurrence row SHALL include latest history remark

When an appointment card shows the last-occurrence row, the client MUST show the time of the latest real history record under that root and, when that record’s `remark` is non-empty, append ` · {remark}`. The remark MUST come from history (latest record), not from appointment-next remark. 预约卡上次发生 MUST 为最新 history 时间，非空 remark MUST 以 ` · {备注}` 追加。

#### Scenario: Last row with remark

- **WHEN** 预约根最新 history 含非空 remark
- **THEN** 上次发生行 MUST 展示时间与 ` · ` 加该 remark

### Requirement: Next-appointment sheet SHALL edit remark and default previous appointment remark

The dedicated next-appointment sheet MUST allow editing the appointment `remark` together with the datetime wheels. Confirm MUST PUT both `nextAt` and `remark`. When opening the sheet for create/edit, the remark field MUST default to the previously stored appointment-next `remark` from GET (empty if none). Card chrome that shows the next appointment instant MUST append ` · {remark}` when remark is non-empty. 专用 sheet MUST 可编辑备注并与 nextAt 一并 PUT；打开时 MUST 默认回填上次预约备注；卡上时刻后可跟下次备注。

#### Scenario: Default previous remark

- **WHEN** 用户打开改约 sheet 且 GET 返回 remark=R
- **THEN** 备注输入 MUST 默认填入 R

#### Scenario: Card shows next remark

- **WHEN** 热态预约卡有未来 nextAt 且 remark 非空
- **THEN** 预约时刻文案后 MUST 追加 ` · ` 与该 remark

### Requirement: Appointment last-occurrence SHALL use unbounded history filter

For appointment roots on the smart prediction waterfall/compact card, when showing the last-occurrence row, the client MUST resolve display time and remark from the **appointment-last local cache** (memory hydrated from disk when available). The client MUST NOT use the shared history pool as the primary display source for appointment last-occurrence. The client MUST still obtain or refresh the latest real history record via `GET /device/history/api/filter` with root-and-descendant `eventIds`, `limit=1`, and `ignoreTimeRange` true (or equivalent) as a **silent** path that updates the appointment-last cache (memory and disk); this refresh MUST NOT be skipped solely because memory already holds a last. The client MUST display that cached record’s occurrence time and, when `remark` is non-empty, append ` · {remark}`. The client MUST NOT invent remark text, MUST NOT use `GET /device/history/api/event/latest` (device-global latest), and MUST NOT read `appointment_next` as last occurrence. Cold start / enter prediction / resume / pull MUST hydrate or keep cache visible before requiring network success.

预约卡「上一次」MUST 只认预约 last 本地缓存先展示；MUST 以不限窗 filter 静默刷新并写回；MUST NOT 以统一历史池为展示主源；MUST NOT 用 nextAt 当 last；MUST NOT 使用整机 event/latest。

#### Scenario: Cache shows without waiting network

- **WHEN** 预约 last 磁盘或内存已有该根快照（含时间与可选 remark）
- **THEN** 瀑布预约卡上次发生行 MUST 可展示该缓存时间（及非空 remark）
- **AND** 客户端 MAY 并行静默不限窗 filter 写回

#### Scenario: Silent filter updates cache

- **WHEN** 静默 ignoreTimeRange filter 成功返回该根最近一条
- **THEN** 客户端 MUST 更新预约 last 内存与磁盘缓存
- **AND** 卡面 MUST 反映写回后的时间/备注

#### Scenario: Filter wires ignoreTimeRange

- **WHEN** 客户端为预约上次发生发起 filter
- **THEN** 请求 MUST 带上使时间窗被忽略的参数（如 `ignoreTimeRange=true`）与该根（及子）`eventIds`、`limit=1`

#### Scenario: Pool is not appointment last primary

- **WHEN** 统一历史池对该预约根有近窗记录，但预约 last 缓存尚未 hydrate
- **THEN** 客户端 MUST NOT 仅因池内有记录而把池时刻当作预约「上一次」主源（须等缓存或静默写回）

### Requirement: Appointment next sheet SHALL lift remark and collapse wheels on keyboard

When the dedicated next-appointment sheet’s remark field is focused or the soft keyboard is visible, the client MUST collapse/hide the datetime wheel columns so the remark field remains visible, and MUST apply the same family of keyboard avoidance used by the unified event-record create sheet (`respectKeyboardInset` and remark `keyboardLift` / equivalent). When the remark field loses focus and the keyboard is dismissed, the client MUST restore the datetime wheels. 预约下次 sheet 在备注获焦或键盘可见时 MUST 收起时间滚轮并避让键盘；失焦且键盘收起后 MUST 恢复滚轮。

#### Scenario: Focus remark collapses wheels

- **WHEN** 用户聚焦预约 sheet 备注输入框导致键盘弹出
- **THEN** 四列时间滚轮 MUST 收起或不可见，且备注输入框 MUST 不被键盘遮挡

#### Scenario: Dismiss keyboard restores wheels

- **WHEN** 用户收起键盘且备注失焦
- **THEN** 时间滚轮 MUST 恢复可滚动选择

### Requirement: Appointment card last-occurrence label MUST omit event-name prefix

On the smart prediction waterfall/compact card for an appointment root, when the last-occurrence row is shown, the client MUST render `{relative local time}[ · {history remark}]` and MUST NOT include the prefix `上一次{事件名}` (or equivalent that repeats the event name). Relative time formatting MUST match the existing prediction last-at helpers. Non-empty history remark MUST still be appended with ` · `. Non-appointment cards are out of scope for this requirement. 预约瀑布/compact 卡上次行 MUST 仅为相对时间与可选 ` · 备注`；MUST NOT 含「上一次{事件名}」前缀；非预约不在本需求范围。

#### Scenario: Appointment shows time without name prefix

- **WHEN** 热态预约卡展示上次发生且时间为「昨天 09:30」、remark 为空
- **THEN** 该行文案 MUST 为「昨天 09:30」
- **AND** MUST NOT 包含「上一次」或事件名

#### Scenario: Remark still appended

- **WHEN** 热态预约卡上次 history remark 为「带本子」
- **THEN** 文案 MUST 以 ` · 带本子` 追加在相对时间之后

### Requirement: Appointment last-occurrence tap MUST refetch then open edit sheet

When the user taps the last-occurrence row on a hot appointment prediction card that is showing last-occurrence data, the client MUST treat the tap as edit intent: it MUST fetch the latest real history record for that root via `GET /device/history/api/filter` with root-and-descendant `eventIds`, `limit=1`, and `ignoreTimeRange` true (same family as unbounded last display), and on success MUST open `showHomeHistoryEditSheet` with that record. The client MUST NOT require that the record already exist in the near-window `home∪range` sources. If the fetch returns empty or fails, the client MUST show an error affordance and MUST NOT open an empty edit sheet. Concurrent taps MUST be single-flight. 用户点按预约卡已展示的上次行时，客户端 MUST 再经不限窗 filter 取最近一条真记录并打开编辑 sheet；MUST NOT 要求近窗已有 record；失败 MUST 提示且 MUST NOT 开空 sheet；并发 MUST single-flight。

#### Scenario: Tap refetches outside near window

- **WHEN** 预约卡展示的上次来自不限窗 filter，且 home∪range 无该条
- **AND** 用户点按该上次行且 filter 成功返回一条 HistoryRecord
- **THEN** 客户端 MUST 打开 `showHomeHistoryEditSheet` 编辑该记录

#### Scenario: Tap fetch empty does not open sheet

- **WHEN** 用户点按预约卡上次行且 filter 返回空列表或失败
- **THEN** 客户端 MUST 提示失败或无可编辑记录
- **AND** MUST NOT 打开编辑 sheet

### Requirement: Appointment last-occurrence edit MUST work for records outside home window

After a successful unbounded filter fetch for appointment last-occurrence tap, the client MUST open the home history edit sheet such that a record absent from `homeHistoryProvider` still becomes editable via the seed-record path in `home-history-edit-sheet`. The client MUST NOT fail the flow with「记录不存在」solely because the record is outside the home near window. 预约上次点按 filter 成功后，近窗外记录 MUST 仍能经种子路径进入可编辑 sheet；MUST NOT 仅因不在 home 近窗而以「记录不存在」失败。

#### Scenario: Out-of-window appointment last opens edit

- **WHEN** 用户点按预约卡上次行，filter 返回 HistoryRecord X，且 home 近窗无 X
- **THEN** 客户端 MUST 打开可编辑的历史编辑 Sheet（以 X 为种子）
- **AND** MUST NOT 弹出「记录不存在」并立即关闭

### Requirement: Appointment next sheet MUST scroll as a whole under short height

The dedicated next-appointment sheet MUST present its body inside a vertically scrollable viewport when content exceeds the sheet’s max height (after keyboard inset and safe padding). The datetime wheel columns, when shown, MUST use a finite fixed height inside that scrollable content and MUST NOT rely solely on an `Expanded` fill that assumes a non-scrolling bounded parent. When the remark field is focused or the soft keyboard is visible, the client MUST still collapse/hide the wheel columns per existing keyboard rules, and MUST keep keyboard avoidance (`respectKeyboardInset` / remark `keyboardLift`). Under landscape or other short viewports, the user MUST be able to scroll to the remark field and confirm action without a vertical RenderFlex overflow of the sheet body. 专用下次预约 sheet 内容超出最大高度（含键盘 inset）时 MUST 整窗纵向可滚；展示中的时间滚轮 MUST 为滚动内容内的有限固定高度，MUST NOT 仅依赖非滚动有界父级上的 Expanded。备注获焦或键盘可见时 MUST 仍按既有规则收起滚轮并保留键盘避让。横屏等矮视口下用户 MUST 能滚到备注与确认，且 MUST NOT 出现 sheet body 纵向 RenderFlex overflow。

#### Scenario: Landscape with keyboard can scroll to confirm

- **WHEN** 横屏打开专用下次预约 sheet 且软键盘升起导致可用内容高度明显小于标题+备注+确认的固有高度
- **THEN** 用户 MUST 能纵向滚动看到备注输入与确认按钮
- **AND** sheet body MUST NOT 因纵向 RenderFlex overflow 而无法布局

#### Scenario: Wheels use fixed height inside scroll content

- **WHEN** 滚轮未收起且 sheet 处于整窗可滚模式
- **THEN** 四列时间滚轮 MUST 以有限固定高度置于可滚内容中
- **AND** MUST NOT 仅依赖父级非滚动有界高度上的 Expanded 填满

#### Scenario: Collapse wheels still works with scroll

- **WHEN** 用户聚焦备注或键盘可见
- **THEN** 四列时间滚轮 MUST 收起或不可见
- **AND** 剩余内容（含备注与确认）MUST 仍处于可滚视口内（若超出最大高度）
---
---
---
---
---

<!-- migrated-from: appointment-local-cache-silent-refresh -->

### Requirement: Appointment next and last SHALL persist per deviceNo

The client MUST persist appointment **next** (nextAt + remark) and appointment **last** (occurrence at + remark) snapshots to SharedPreferences (or the project’s existing prefs-backed store) keyed by `deviceNo` (e.g. `appointment_next_v1_{deviceNo}` / `appointment_last_v1_{deviceNo}` or a single file with sections). On cold start or process restart, the client MUST hydrate next/last from disk into memory before requiring a successful network ensure, so UI can show the last known values while a silent refresh may still be in flight. Successful network ensure/refresh MUST write back memory and disk. Account wipe / logout / clearLocal for that deviceNo MUST remove these prefs. 预约 next/last MUST 按 deviceNo 落盘；冷启 MUST 先 hydrate；成功网络 MUST 写回；wipe/切号 MUST 清盘。

#### Scenario: Restart shows cached next before network

- **WHEN** 用户上次会话已成功拿到预约 next（及可选 last）并已落盘
- **AND** 进程重启后再次进入预约相关表面
- **THEN** 客户端 MUST 先展示磁盘 hydrate 的 next/last
- **AND** MUST NOT 因内存尚空而表现为「完全无预约」直到网络返回

#### Scenario: Successful network updates disk

- **WHEN** 预约 next 或 last 的网络 ensure/refresh 成功且载荷有效
- **THEN** 客户端 MUST 更新内存状态
- **AND** MUST 将对应快照写入磁盘，供下次冷启 hydrate

#### Scenario: Account wipe clears appointment cache

- **WHEN** 用户触发账号本地擦除或登出清理路径
- **THEN** 客户端 MUST 清除该 deviceNo 下预约 next/last 磁盘缓存（与既有 wipe 约定一致）

### Requirement: Appointment ensure SHALL silently refresh even when memory already has next or last

When appointment next/last ensure runs for a surface that needs freshness (including prediction pull-to-refresh, enter-prediction / cold hydrate follow-up, and **logged-in app resume**), the client MUST still attempt a network refresh rather than permanently skipping HTTP solely because memory already holds a non-null next or last. Cached values MUST remain visible during the refresh. Concurrent ensures MUST be single-flight. Failure MUST keep the last good cache (memory and disk) rather than wiping to empty unless the server explicitly indicates cleared state (`nextAt=0` or empty last). Prefetch / silent-refresh entry points MUST wait until a non-empty `deviceNo` is available (or re-run when it becomes available) and MUST NOT treat an empty-deviceNo early return as a completed network refresh. 内存已有 next/last 时 ensure MUST 仍可静默刷新；失败 MUST 保留上次成功缓存；并发 MUST single-flight；deviceNo 空 MUST NOT 算网刷完成。

#### Scenario: Known next still refreshes on pull

- **WHEN** 内存中已有预约 next
- **AND** 用户触发预测页下拉刷新（或同路径的预约刷新入口）
- **THEN** 客户端 MUST 仍发起预约 next（及约定的 last）网络刷新
- **AND** 刷新完成前 MUST 继续展示已有缓存

#### Scenario: Resume refreshes when prediction not mounted

- **WHEN** 用户已登录、停留喂养页（预测页未必 mount），App resume
- **THEN** 客户端 MUST 仍静默刷新预约 next 与 last

#### Scenario: Empty deviceNo does not complete prefetch

- **WHEN** 预测页预取触发时 deviceNo 仍为空
- **THEN** 客户端 MUST NOT 将本次视为已完成的网络静默刷新
- **AND** 当 deviceNo 随后变为非空时 MUST 再跑静默刷新（或等价重入）

#### Scenario: Refresh failure keeps last good cache

- **WHEN** 静默刷新预约 next/last 网络失败
- **AND** 磁盘或内存已有上次成功快照
- **THEN** 客户端 MUST 保留该快照供 UI 继续展示
- **AND** MUST NOT 因本次失败清空为「无预约」
---

<!-- migrated-from: event-branded-ui -->

### Requirement: 缺省 logo 与色调

The UI SHALL show a bundled placeholder image when an event has no usable local logo file; on non-Web platforms it MUST NOT use `Image.network` while a logo URL exists but the local file is not yet ready. 当事件无可用本地 logo 文件时，界面必须使用应用内**占位图**资源；当事件无有效 `color` 时，界面必须使用当前上下文的**主色调**（`Theme.colorScheme.primary`）；**非 Web** 平台在 `logoUrl` 非空但 `localLogoPath` 缺失或文件不存在时 **MUST** 显示占位图，**不得**使用网络 URL 作为过渡展示。

#### Scenario: 无 logo

- **WHEN** 某事件无 `localLogoPath` 且 `logo` URL 为空或不可用
- **THEN** 所有展示位必须显示同一占位图，且尺寸符合各场景约束

#### Scenario: 有 URL 但本地未就绪

- **WHEN** 非 Web 平台某事件 `logoUrl` 非空但本地文件尚未下载完成或 `localLogoPath` 不可用
- **THEN** 所有 `EventLogo` 展示位 MUST 显示占位图，且 MUST NOT 发起 `Image.network` 加载；当后台下载完成且 state 更新后 MUST 自动切换为本地文件图

#### Scenario: 无色调

- **WHEN** 某事件的 `color` 缺失或解析失败
- **THEN** 该事件相关强调色（圆点、文字、图表、chip 边框等）必须使用 `colorScheme.primary`

#### Scenario: 有品牌色

- **WHEN** 某事件的 `color` 解析成功
- **THEN** 必须使用解析后的 `Color` 作为该事件在该场景下的强调色

#### Scenario: Web 平台

- **WHEN** 运行在 Web 且不支持本地 logo 文件
- **THEN** 系统 MAY 继续使用 `Image.network(logoUrl)` 与占位 fallback，不受「禁止 network 过渡」约束

### Requirement: 主页历史时间轴展示

The home history timeline row MUST display the event logo and brand color for each record. 主页历史时间轴每一行必须在事件名附近展示该事件的 **logo**（约 16–20 逻辑像素），并将时间轴圆点或事件名强调色设为该事件品牌色（无色调时用主色）；行高仍须保持紧凑（约 34px 量级），不得因 logo 撑开多行。

#### Scenario: 有品牌资源的历史条

- **WHEN** 用户查看主页历史列表且该条 `eventId` 在目录中
- **THEN** 行内必须可见 logo 与品牌色强调

#### Scenario: 点击进详情

- **WHEN** 用户点击时间轴行
- **THEN** 导航至历史详情时行为与变更前一致，详情页须继续展示同一事件品牌资源

### Requirement: 历史详情展示

The history detail screen MUST show the event logo and brand color in both view and edit modes. 历史详情页在**预览**与**编辑**模式下，必须在事件名区域展示该记录的 **logo** 与品牌色（无资源时用占位与主色）。

#### Scenario: 打开详情

- **WHEN** 用户从主页进入某条历史详情
- **THEN** 标题/事件名区域必须显示 logo 与品牌色，且与主页列表所用目录一致

### Requirement: 趋势中心展示

The trends screen MUST use the global event catalog and display selected-event branding in the chart header.

趋势中心 MUST 使用全局事件目录作为选择来源；当前选中事件的 logo 必须展示在趋势图标题上方，图表强调色必须使用该事件品牌色（无色调时用主色）。事件选择入口可由图表标题触发，但目录数据不得脱离全局目录单独维护。

#### Scenario: 选择事件后看图

- **WHEN** 用户在趋势页通过图表标题切换某一事件并加载 `piece` 数据
- **THEN** 图表头部 logo 与图表主色 MUST 与该事件品牌资源一致（或主色缺省）

#### Scenario: 目录为空

- **WHEN** 全局目录为空且接口未返回列表
- **THEN** 必须保留现有空态提示，不得崩溃

---

### Requirement: Web 事件 logo CDN 跨域展示

On Web, `EventLogo` SHALL load remote `logoUrl` with `WebHtmlElementStrategy.prefer` (or equivalent HTML `<img>` strategy) so CDN images display without `Access-Control-Allow-Origin`.

#### Scenario: Web 展示 CDN logo

- **WHEN** 运行在 Web 且事件 `logoUrl` 为 `https://resorce.cuplay.top/...`
- **THEN** `EventLogo` MUST 展示远程图片，MUST NOT 仅因 fetch/CORS 失败而长期显示占位图

### Requirement: 游客事件目录加载与空态

After home is shown, the client SHALL fetch event catalog for guest and logged-in users with retry; while refresh is in-flight or not yet attempted, the home button grid MUST NOT show「暂无可用事件按钮」.

#### Scenario: 游客首次进 Home

- **WHEN** 未登录用户首次进入 `/home` 且内存 catalog 为空
- **THEN** 系统 MUST 在后台请求 `event/options`（可重试）；加载中 MUST 显示 loading；成功后 MUST 展示事件按钮网格

#### Scenario: 远端尝试结束仍无数据

- **WHEN** catalog refresh 已结束且列表仍为空
- **THEN** 系统 MAY 显示「暂无可用事件按钮」
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: event-catalog-event-type -->

### Requirement: 事件目录 eventType 与 extraNames 解析

The client SHALL parse `eventType` and `extraNames` from each `GET /device/history/api/event/options` `data.list[]` item in addition to existing `id`, `name`, `logo`, and `color`. 客户端必须从事件目录列表项解析 **`eventType`**（取值 **`number`**、**`time`**、**`one`**）与 **`extraNames`**（逗号分隔别名，可选）；`eventType` 缺失或未知时该事件不得用于按钮创建流程。

#### Scenario: 完整目录项

- **WHEN** 列表项包含 `id`、`name`、`eventType: "number"`、`extraNames: "喝奶,母乳"`、`color`、`logo`
- **THEN** 内存中的事件定义必须保留上述字段，且 `id` 字符串化后仍作为查找主键

#### Scenario: 未知 eventType

- **WHEN** 某列表项的 `eventType` 不在 `number|time|one` 集合内
- **THEN** 按钮模式网格不得对该项发起 `add`（可隐藏或置灰）

### Requirement: 目录缓存快照包含 eventType

The system SHALL include `eventType` and `extraNames` in local catalog JSON persistence and in remote-vs-local snapshot comparison for `event/options` refresh. 本地 `catalog` 缓存与远端对比逻辑必须将 **`eventType`**、**`extraNames`** 纳入 tracked 字段；变更时必须更新磁盘 JSON。

#### Scenario: 仅 eventType 变化

- **WHEN** 远端与本地 `id`、`name`、`logo`、`color` 相同但 `eventType` 不同
- **THEN** 系统必须持久化新目录并触发 UI 可读状态更新

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: event-catalog-parent-id -->

### Requirement: parentId 解析与根节点判定

The client SHALL parse optional `parentId` from each `GET /device/history/api/event/options` list item and treat missing, null, or blank values as a root-level catalog entry. 客户端必须从目录项解析可选字段 **`parentId`**；字段缺失、`null` 或空串（含仅空白）必须视为**一级目录**（根节点）；非空值 trim 后字符串化，与事件 **`id`** 采用相同比较规则。

#### Scenario: 一级目录项

- **WHEN** 列表项含 `id`、`name` 且无 `parentId` 或 `parentId` 为空串
- **THEN** 内存中该事件的 `parentId` 必须为 `null`，且必须被识别为根节点

#### Scenario: 子目录项

- **WHEN** 列表项 `parentId` 指向另一有效事件的 `id`
- **THEN** 该事件不得被识别为根节点，且必须出现在 `childrenOf(parentId)` 结果中

### Requirement: parentId 本地持久化与快照对比

The system SHALL persist `parentId` in local catalog JSON and include it in remote-vs-local snapshot comparison. 本地 catalog 缓存的 JSON 与远端刷新对比逻辑必须包含 **`parentId`**；仅 `parentId` 变化时也必须更新磁盘并通知 UI。

#### Scenario: 仅 parentId 变化

- **WHEN** 远端与本地某 `id` 的 `name`、`eventType` 等相同但 `parentId` 不同
- **THEN** 系统必须持久化新目录并触发可读状态更新

### Requirement: 事件目录树索引

The system SHALL provide pure functions to query root events, children of a parent id, whether an event has children, and leaf events while preserving API list order. 系统必须提供纯函数：在保持 **API 返回顺序** 的前提下查询根节点列表、指定父 id 的子节点、某 id 是否有子节点、以及叶子节点集合。

#### Scenario: 叶子节点定义

- **WHEN** catalog 中不存在任何项的 `parentId` 等于事件 E 的 `id`
- **THEN** E 必须被判定为叶子节点

#### Scenario: 有子节点判定

- **WHEN** catalog 中存在至少一项的 `parentId` 等于事件 F 的 `id`
- **THEN** F 必须被判定为「有子节点」

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: event-record-remark-sheet-ux -->

### Requirement: Create sheet confirm button SHALL be full width

On the unified event record **create** sheet, the primary confirm control（「确认记录」/「确认补充」）MUST span the full content width (horizontal stretch). The client MUST NOT keep a right-aligned compact stadium-only placement for that primary action. 统一记录 create sheet 主确认钮 MUST 横向全宽。

#### Scenario: Confirm stretches

- **WHEN** 用户打开 create sheet（add 或 supplement）
- **THEN** 主确认按钮 MUST 横向占满内容区可用宽度

### Requirement: Remark area SHALL collapse until edit is requested

On the unified create sheet and the history **edit** sheet, the remark area MUST default to a collapsed row: when remark text is non-empty, show `{备注信息}` plus an underlined「编辑备注」label and an edit icon; when remark text is empty, show **only**「编辑备注」with the edit affordance（MUST NOT show placeholder copy such as「暂无备注」）, and that empty-state edit affordance MUST be **horizontally centered** within the collapsed row. When remark text is non-empty, the row MUST keep remark body on the start side and the edit affordance on the end side（MUST NOT center the whole non-empty row）. Activating「编辑备注」MUST expand the existing remark `TextField` (or equivalent). Candidate remark chips MUST remain visible regardless of collapsed/expanded state. create 与编辑 sheet 备注区 MUST 默认折叠；空备注 MUST 仅显示「编辑备注」且 MUST 横向居中；有备注 MUST NOT 整行居中。

#### Scenario: Empty collapsed row centered

- **WHEN** create 或编辑 sheet 打开且备注为空且未展开输入
- **THEN** 备注折叠行 MUST 仅展示「编辑备注」与编辑入口，MUST NOT 展示「暂无备注」类占位
- **AND** 「编辑备注」与编辑入口 MUST 在该行内横向居中

#### Scenario: Non-empty collapsed row

- **WHEN** 备注非空且未展开输入
- **THEN** 折叠行 MUST 同时展示备注正文与「编辑备注」编辑入口
- **AND** 正文 MUST 靠起始侧、编辑入口 MUST 靠末侧（MUST NOT 整行居中）

#### Scenario: Expand to field

- **WHEN** 用户点按「编辑备注」
- **THEN** 客户端 MUST 展开备注输入框供编辑

### Requirement: Remark candidates SHALL support selected highlight and sync collapsed text

Candidate remark chips MUST stay visible when present. Tapping a candidate MUST mark it as selected (highlighted) and set the current remark to that text. When the remark field is collapsed, the collapsed `{备注信息}` MUST update to the selected text. When the sheet opens, if the current remark (trim) equals a candidate, that candidate MUST appear selected. 候选 MUST 可高亮选中；折叠时 MUST 同步文案；打开时匹配则选中。

#### Scenario: Tap candidate while collapsed

- **WHEN** 备注输入未展开且用户点按某候选
- **THEN** 该候选 MUST 高亮选中，折叠行备注正文 MUST 变为该候选文案

#### Scenario: Open with matching remark

- **WHEN** 编辑 sheet 打开且预填备注与某候选 trim 相等
- **THEN** 该候选 MUST 以选中高亮展示
---
---
---
---
---

<!-- migrated-from: event-record-sheet -->

### Requirement: Unified event record sheet SHALL cover supplement, number-add, and edit

The client MUST present a single primary glass event-record bottom sheet entry (e.g. `showEventRecordSheet`) for intents `supplement`, `add` (number type only), and `edit`. The sheet MUST show the event logo and a title that is the event display name only (MUST NOT prefix with `补充·` / `新增·` / `编辑·`). Non-quantity `add` (`time` / `one`) MUST NOT open this sheet. Date and time-of-day pickers MAY remain separate lightweight sheets invoked from the time line. Primary action labels MAY still distinguish supplement vs add vs save.

客户端 **必须** 以单一主业务玻璃底部 Sheet 入口承载 `supplement`、仅 number 的 `add`、以及 `edit`；标题 **必须** 仅为事件名，**不得** 加「补充·/新增·/编辑·」前缀。普通新增非量 **不得** 打开该 Sheet。日期/时分 **可以** 仍为点击时间行后弹出的轻量子 Sheet。主按钮文案 **可以** 仍区分确认补充 / 确认记录 / 保存。

#### Scenario: 补充配方奶标题

- **WHEN** 用户以 supplement intent 打开某事件记录 Sheet
- **THEN** 标题 MUST 仅为该事件名，MUST NOT 含「补充·」前缀

#### Scenario: 新增 number 标题

- **WHEN** 用户从喂养格打开 number 类型新增
- **THEN** 客户端 MUST 打开统一 Sheet 且标题 MUST 仅为事件名

#### Scenario: 编辑标题

- **WHEN** 用户打开既有历史编辑
- **THEN** 标题 MUST 仅为事件显示名，MUST NOT 含「编辑·」前缀

#### Scenario: 喂养格计时不弹主 Sheet

- **WHEN** 用户在喂养格点击 time 类型叶子且 intent 为 add
- **THEN** 客户端 MUST NOT 打开统一记录 Sheet，MUST 按现网直接提交开始=now、结束=0

### Requirement: Supplement intent MUST require cross-day time selection for all event types

When intent is `supplement`, the client MUST open the unified sheet for `one`, `time`, and `number`, MUST allow selecting a calendar day from baby birth date through today inclusive, and MUST default the initial instant to today at the current local time-of-day. For `time`, start MUST be required and end MUST be optional (unset means in-progress / `endTime` epoch 0). For `one` and `number`, the single occurrence instant MUST be used for both start and end as today. The client MUST NOT show a「清除结束」control in this change; correcting a mistaken end MUST be by deleting the record or editing the end instant.

补充 intent 下，`one`/`time`/`number` **必须** 打开统一 Sheet，日期范围 **必须** 为生日→今日，初值 **必须** 为今日·当下。计时开始必填、结束可选（空=进行中）。本期 **不得** 提供清除结束；记错 **必须** 靠删除或改结束时刻。

#### Scenario: 补充非量选过去日

- **WHEN** 用户补充 one 类型并将发生日改为昨天后确认
- **THEN** 提交的 start/end MUST 落在昨天所选时分

#### Scenario: 补充计时仅开始

- **WHEN** 用户补充 time 类型只设开始、结束仍为「进行中」并确认
- **THEN** 提交 MUST 含开始时刻且 endTime MUST 为未结束语义（epoch 0）

#### Scenario: 点进行中设结束

- **WHEN** 用户点击「进行中」并确认一时分（默认今日·当下可改）
- **THEN** 界面 MUST 将结束侧从「进行中」变为所选「日·时」，且 MUST NOT 提供清除回进行中的专用控件

### Requirement: Centered segmented time line SHALL replace labeled date-time rows on the record sheet

On the unified event record sheet, the client MUST NOT show separate「开始时间」/「结束时间」（or equivalent）field labels for the time block. The client MUST render a horizontally centered time line: for a single instant, `{日文案}·{HH:mm}` with the day segment in a smaller type size than the time segment; for timing with end set, `{日起}·{时起} ~ {日止}·{时止}`; for timing in progress, `{日起}·{时起} ~ 进行中`. Tapping the day segment MUST open the date wheel sheet; tapping the time segment MUST open the hour/minute wheel sheet; tapping「进行中」MUST begin setting the end instant (picker defaults today + now). Day labels MUST follow `formatHistoryDaySectionLabel` (or the same rules as home history day headers).

统一记录 Sheet 时间区 **不得** 再展示「开始/结束」类标签；**必须** 横向居中分段文案（日小字、时大字）；分别点击日/时打开既有滚轮；「进行中」可点以设结束。日文案规则 **必须** 与历史日标题一致。

#### Scenario: 单点时刻展示

- **WHEN** Sheet 展示 one 或 number 的发生时刻为今天 16:24
- **THEN** 居中行 MUST 同时含日文案与 `16:24`，且时刻字号 MUST 大于日文案

#### Scenario: 计时进行中展示

- **WHEN** 计时记录结束未设
- **THEN** 居中行 MUST 匹配「起 ~ 进行中」形态且「进行中」可点

#### Scenario: 分别改日与时

- **WHEN** 用户点击日段并选新自然日，再点击时段并选新时分
- **THEN** 展示与提交 MUST 反映组合后的完整瞬间

### Requirement: Prediction confirm-add dialog SHALL remain for non-quantity add only

When the prediction page (or any surface) invokes add with intent `add` and type is `time` or `one`, the client MUST open the unified create record sheet and MUST NOT show the「确认添加」glass confirm dialog and MUST NOT immediately submit a now occurrence. When intent is `supplement`, the client MUST continue to open the unified sheet and MUST NOT show that confirm dialog. 任意入口普通新增 `time`/`one` MUST 开统一 sheet；MUST NOT「确认添加」后即时 now；补充路径仍直接 sheet 且 MUST NOT 先弹确认框。

#### Scenario: Prediction time or one opens sheet

- **WHEN** 预测卡触发 add 且事件为 time/one 叶子
- **THEN** 客户端 MUST 打开统一记录 sheet，MUST NOT 先展示「确认添加」再提交 now

#### Scenario: Supplement still sheet without confirm

- **WHEN** 用户对 `time`/`one` 走补充意图
- **THEN** 客户端 MUST 直接打开统一 Sheet 且 MUST NOT 先弹「确认添加」

### Requirement: Ordinary add for time one and number SHALL open the unified record sheet

When intent is `EventRecordIntent.add` and the target leaf `eventType` is `time`, `one`, or `number`, the client MUST open the unified event-record create sheet and MUST NOT submit an occurrence until the user confirms in that sheet (cancel MUST NOT write). This MUST apply to feeding-home grid taps, catalog multi-level picker selections, and smart-prediction card taps (direct leaf or after picker). For `time`, if that event is already actively timing, the client MUST show the existing in-progress toast and MUST NOT open a duplicate timing sheet. 普通新增 `time`/`one`/`number` MUST 先开统一记录 sheet；覆盖喂养格、多级选叶、预测直点与深入；`time` 已在计时 MUST toast 且 MUST NOT 再开 sheet。

#### Scenario: Home one opens sheet

- **WHEN** 用户在喂养页点击 `eventType=one` 叶子发起 add
- **THEN** 客户端 MUST 打开统一记录 sheet，MUST NOT 立即以 now 落库

#### Scenario: Home time opens sheet

- **WHEN** 用户在喂养页点击 `eventType=time` 叶子发起 add 且未在计时中
- **THEN** 客户端 MUST 打开统一记录 sheet，MUST NOT 立即以 endTime=0 开计时落库

#### Scenario: Picker then one opens sheet

- **WHEN** 用户经目录多级选择选中 `one` 叶子后继续 add
- **THEN** 客户端 MUST 打开统一记录 sheet，MUST NOT 立即落库

#### Scenario: Prediction time opens sheet without confirm dialog

- **WHEN** 用户在预测页对 `time` 叶子发起普通 add（直点或深入后）
- **THEN** 客户端 MUST 直接打开统一记录 sheet，MUST NOT 展示「确认添加」玻璃确认框
---
---
---
---
---

<!-- migrated-from: event-remark-quick-tags -->

### Requirement: Event remark quick tags SHALL cache recent remarks per eventId locally

The client SHALL persist up to three most recently used non-empty remark strings per catalog **eventId** in local storage (SharedPreferences). Duplicate remarks MUST move to the front (LRU). Empty or whitespace-only remarks MUST NOT be stored. Storage keys MUST be scoped by eventId only; different eventIds MUST NOT share the same cache. Device/baby isolation is NOT required.

客户端 MUST 按 **eventId** 在本地缓存最近 **3** 条非空备注（LRU、去重）；不同 eventId 的缓存 MUST 互不影响。

#### Scenario: 确认 number 事件后写入缓存
- **WHEN** 用户在 number 二级页确认记录且 remark 去空白后非空
- **THEN** 客户端 MUST 将该 remark 写入该 eventId 的本地缓存（去重后保留最多 3 条）

#### Scenario: 编辑保存后写入缓存
- **WHEN** 用户在历史编辑 Sheet 保存成功且 remark 去空白后非空
- **THEN** 客户端 MUST 将该 remark 写入该记录 eventId 的本地缓存

#### Scenario: 空备注不写入
- **WHEN** 用户确认或保存时 remark 为空或仅空白
- **THEN** 客户端 MUST NOT 更新该 eventId 的备注缓存

### Requirement: Remark input sheets SHALL show quick-select tags below the remark field

When local cache for the current eventId contains one or more remarks, the client SHALL render quick-select tags directly below the remark TextField on the number event glass sheet and the history edit sheet. Tags MUST use `Wrap` with 3px horizontal and vertical spacing, auto line wrap, **white** border and text, and theme primary fill at 0.3 opacity. Tag text MUST NOT be truncated. Tapping a tag MUST replace the entire remark field content with the tag text.

当某 eventId 存在本地备注缓存时，number 二级页与历史编辑页 MUST 在备注输入框下方展示快捷标签；点击标签 MUST 替换输入框全文。

#### Scenario: 展示快捷标签
- **WHEN** 用户打开 number 二级页或历史编辑页且该 eventId 缓存含 1–3 条备注
- **THEN** 备注输入框下方 MUST 以 Wrap 展示对应标签，间距 3px，**白色**边框与文字、主题色 0.3 透明浅底填充

#### Scenario: 点击标签替换全文
- **WHEN** 用户点击某快捷标签
- **THEN** 备注输入框内容 MUST 被替换为该标签全文（不得追加）

#### Scenario: 无缓存不占位
- **WHEN** 该 eventId 本地无备注缓存
- **THEN** 客户端 MUST NOT 展示标签区域占位
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: feed-history-sync -->

### Requirement: 聊天发送成功后不得立即拉取历史 list

The client MUST NOT invoke the history list HTTP API (`GET /device/history/api/list` or equivalent `loadHistory`) solely as a consequence of a successful `sendCommand` / chat submit for the purpose of refreshing the home history list. 客户端在用户成功提交聊天（`sendCommand` 正常返回）后，不得再自动调用 `loadHistory()` 以刷新首页历史列表；列表增量须依赖已建立的历史 WebSocket 推送（`create`/`update`/`delete` 等）更新本地缓存与 UI。

#### Scenario: 语音或 Web 文本发送成功后不触发 list

- **WHEN** 首页完成一次 `sendCommand` 且未抛出业务错误  
- **THEN** 客户端不得在本次交互流程内紧接着调用 `loadHistory()`（或等价的 history list GET）用于更新首页列表

#### Scenario: 首次进入首页仍可种子加载

- **WHEN** 用户打开首页且需要展示历史列表的初始化流程（例如 `initState` 中的首次加载）  
- **THEN** 客户端仍允许调用 `loadHistory()` 以获取初始快照（与本需求「发消息后不刷」不冲突）

### Requirement: WebSocket 增量为写后读的主路径

The system SHALL treat history WebSocket events as the primary mechanism to reflect new or updated history records on the home list after a chat write and after reconnect, without HTTP list refresh on reconnect success. 在 `watchLatest()` 已订阅且 WebSocket 已就绪的前提下，服务端持久化后的推送事件必须能反映到首页列表；**重连成功后的增量同样仅依赖 WS**，**不得**在重连成功时以 HTTP list 刷新作为补偿。

#### Scenario: 服务端推送 create 后首页出现新条

- **WHEN** 服务端经历史 WebSocket 下发一条可被解析为新建记录的 payload（例如 `action` 为 `create` 或等价结构）
- **THEN** 客户端必须将该记录合并进本地历史展示
- **AND** 不得依赖「刚完成的 sendCommand」后的 HTTP list 刷新作为唯一手段

#### Scenario: 重连后就绪仍走 WS 增量

- **WHEN** 历史 WebSocket 在断线后重连并就绪
- **AND** 服务端随后推送 `update` 或 `create`
- **THEN** 客户端必须通过 `_mergeInbound`（或等价）更新展示
- **AND** **不得**在重连成功瞬间调用 list HTTP 替代 WS 增量

### Requirement: 重连成功不得拉取历史 list

The client MUST NOT invoke the history list HTTP API solely because history WebSocket reconnect succeeded. 历史 WebSocket **重连成功**时，客户端**不得**因此调用 `loadHistory()`、`tryLoadHistory()` 或等价的 **`GET /device/history/api/list`** 以刷新首页列表。

#### Scenario: 自动重连就绪后不 list

- **WHEN** 历史 WebSocket 经自动重连完成 handshake 并就绪（`isHistoryWebSocketReady == true`）
- **THEN** 客户端**不得**在该重连成功路径内紧接着调用 history list HTTP
- **AND** 列表增量必须继续依赖 WebSocket `create`/`update`/`delete` 推送

#### Scenario: 手动横幅重连成功不 list

- **WHEN** 用户点击重连横幅且 handshake 成功
- **THEN** 客户端**不得**因该次手动重连成功而调用 history list HTTP
- **AND** 必须仅通过后续 WS 事件更新 `_cache`

### Requirement: 断线期间可能漏收推送事件

The system SHALL document that history WebSocket disconnect may cause the client to miss inbound create/update/delete events until the next explicit list load or new pushes after reconnect. 历史 WebSocket **断线期间**，客户端**可能漏收**服务端下发的 `create`/`update`/`delete` 事件；重连成功后**不得**以 HTTP list 自动补偿，除非用户触发其它已存在的显式 list 路径（如首屏初始化）。

#### Scenario: 断线漏 create 不重连 list 补偿

- **WHEN** 客户端在断线期间服务端已推送一条 `create` 事件而客户端未收到
- **AND** 随后 WebSocket 重连成功
- **THEN** 客户端**不得**仅因重连成功而自动 list 拉取以填补该条
- **AND** 本地列表可能与服务端存在缺口，直至用户触发允许的 list 路径或收到新的 WS 事件

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: feeding-buttons-only -->

### Requirement: Feeding page MUST hide input mode dock and use buttons only

The feeding `HomeScreen` MUST NOT render the home input mode dock (`HomeInputModeDock` or equivalent) for switching voice/text/buttons. The feeding input channel MUST be locked to event-buttons mode. The client MUST ignore any previously persisted voice/text channel when presenting the feeding page. Companion chat input modes MUST remain available and unchanged by this requirement.

喂养页 **不得** 展示输入模式切换 dock；输入 **必须** 锁定为事件按钮模式，并 **必须** 忽略历史语音/文字 channel 恢复。陪伴页输入模式 **不受** 本需求影响。

#### Scenario: 喂养页无模式切换器

- **WHEN** 用户打开喂养页
- **THEN** UI MUST NOT 展示 `HomeInputModeDock`（或等价语音/按钮切换浮控）
- **AND** MUST 展示事件按钮记录能力

#### Scenario: 历史语音偏好不恢复

- **WHEN** 本地曾持久化为语音输入 channel，用户进入喂养页
- **THEN** 喂养页 MUST 仍以事件按钮模式呈现
- **AND** MUST NOT 自动展示喂养语音球作为主输入

#### Scenario: 陪伴语音仍可用

- **WHEN** 用户从预测 tip 等入口 push 进入陪伴页且非 Web
- **THEN** 陪伴页 MUST 仍可切换/使用既有语音输入能力（不受喂养 dock 隐藏影响）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: feeding-eligibility-progress-copy -->

### Requirement: Unqualified eligibility progress MUST show completed and remaining days
When rendering feeding-eligibility progress for UCG entry lock or care-alert（值得留意）unqualified state, the client MUST compose copy from `effectiveDays`, `requiredDays`, and `remainingDays` (client-side). The progress UI MUST show a first line that communicates completed effective days versus required days (e.g.「已累计 X / N 天有效喂养」), and a second line that communicates remaining days toward the feature goal. The client MUST emphasize the numeric fields visually. The client MUST NOT use server `message` as the authoritative source for those numbers, and MUST NOT be required to tell the user that「今日不计入」. 未合格进度 MUST 两行展示已累计 X/N 与还需 Y 天；数字强调；不以 message 为权威。

#### Scenario: Care-alert shows completed over required
- **WHEN** care-alert eligibility returns `qualified=false`、`effectiveDays=1`、`requiredDays=2`、`remainingDays=1`
- **THEN** the care-alert progress UI MUST show completed effective days as 1 against required 2, and remaining 1 day toward activating care-alert

#### Scenario: UCG lock shows completed over required
- **WHEN** UCG eligibility returns `qualified=false`、`effectiveDays=3`、`requiredDays=7`、`remainingDays=4`
- **THEN** the UCG lock progress UI MUST show completed effective days as 3 against required 7, and remaining days toward unlocking the square

#### Scenario: No today-exclusion copy required
- **WHEN** unqualified progress copy is shown
- **THEN** the copy MUST NOT be required to include「今日不计入」or equivalent rule-book wording
---

### Requirement: Unlock hub care unqualified hint MAY reuse progress fields
When the feature unlock hub shows the care-alert card in a feeding-unqualified state and eligibility data is available, the bottom hint SHOULD prefer client-composed progress from `effectiveDays`, `requiredDays`, and `remainingDays` consistent with other care-alert unqualified surfaces. The client MUST NOT treat server `message` as the authoritative source for those numbers. When eligibility data is missing (loading/failed), the hub MAY show a short fixed unmet-threshold or loading/retry copy instead. 开通中心 care 未达标底部提示在有数据时 **宜** 复用 X/N 进度字段；**不得** 以 `message` 为数字权威；无数据时可用短文案。

#### Scenario: Progress hint when data present
- **WHEN** 开通中心 care 卡未达标且 eligibility 返回 `effectiveDays`/`requiredDays`/`remainingDays`
- **THEN** 底部提示 MUST 能体现已累计与要求天数（或等价进度语义）
- **AND** MUST NOT 仅依赖 `message` 拼出这些数字

#### Scenario: Short copy when data absent
- **WHEN** 开通中心 care 卡未达标且尚无 eligibility data
- **THEN** 底部 MAY 展示简短未达标或校验中文案
---
---
---
---
---
---
---
---

<!-- migrated-from: home-active-timing-after-add-reminder -->

### Requirement: 新增成功后检测其它进行中计时

The system SHALL, after a feeding-page button-path history record is successfully added via HTTP, scan persisted history for active timing records other than the newly added record and prompt the user when at least one exists. 系统必须在**喂养页事件按钮路径**通过 HTTP（`addHistoryEvent` / `POST /device/history/api/event/add`）**新增成功之后**，扫描当前历史列表中除**刚新增记录**外的其它记录；若存在至少一条进行中计时（`isActiveTimingRecord`），则 MUST 向用户展示提醒对话框。刚新增记录的 id 必须排除在候选之外。`isPendingHistoryId` 的记录不得作为可停止候选。智能预测页加事件 MUST NOT 展示本提醒。History WebSocket/SSE 推送导致的列表变更 MUST NOT 调度或展示本提醒（含他端同步、本机 echo、以及仅靠 WS 落库的语音/文字回写）。

#### Scenario: 喂养按钮 HTTP 新增后存在其它计时

- **WHEN** 用户在喂养页通过事件按钮成功新增一条记录，且列表中另有至少一条其它进行中计时
- **THEN** 系统必须在适当时机（fly 动画结束后或若无动画则新增成功后的下一帧）展示提醒对话框

#### Scenario: 预测页 HTTP 新增不弹提醒

- **WHEN** 用户在智能预测页通过网格卡成功新增一条记录，且列表中另有其它进行中计时
- **THEN** 系统 MUST NOT 展示本提醒对话框

#### Scenario: History WS 推送不弹提醒

- **WHEN** History WebSocket/SSE 推送一条新历史记录（含他端同步或本机操作回声），且列表中另有其它进行中计时
- **THEN** 系统 MUST NOT 因该推送展示本提醒对话框
- **AND** 列表 upsert / 飞入等其它既有副作用 MAY 仍按对应能力执行

#### Scenario: 无其它进行中计时

- **WHEN** 喂养页按钮 HTTP 新增成功后，除刚新增记录外不存在其它进行中计时
- **THEN** 系统不得展示本提醒对话框

#### Scenario: 新增未成功

- **WHEN** 喂养页按钮新增 API 失败
- **THEN** 系统不得展示本提醒对话框

### Requirement: 不得阻断新增流程

The system MUST NOT block or cancel a successful add operation when showing the active timing reminder. 系统 MUST NOT 因本提醒而阻止、撤销或延迟已成功完成的新增操作；提醒为事后非阻断 nudge。

#### Scenario: 用户选择暂不

- **WHEN** 用户在提醒对话框点击「暂不」、关闭或点击 barrier  dismiss
- **THEN** 刚新增的记录必须保持可见，其它未选中的进行中计时必须继续计时

### Requirement: 居中玻璃风提醒对话框

The system SHALL present the reminder as a centered modal dialog whose visual style aligns with the history edit glass panel (`HistoryEditGlassPanel` and related tokens). 系统必须以**屏幕居中**模态对话框展示提醒；视觉风格 MUST 对齐历史编辑 Sheet 的玻璃拟态（磨砂、渐变、描边、圆角、`AppVisualTokens` / `onShell` 文字色），与底部 Sheet **风格一致**但**位置为居中**而非 bottom sheet。

#### Scenario: 对话框结构

- **WHEN** 提醒对话框展示
- **THEN** 必须包含标题、简短说明、未结束事件列表区域，以及底栏「暂不」与主操作按钮；主操作按钮 MUST 为实心 pill 样式，与编辑 Sheet 保存按钮风格一致

#### Scenario: 主题适配

- **WHEN** 用户在浅色或深色 shell 主题下打开提醒对话框
- **THEN** 玻璃面板与文字对比度 MUST 与历史编辑 Sheet 同等可读

### Requirement: 展示具体未结束事件

The system SHALL list each other active timing record with identifiable event name and live elapsed duration. 对话框内 MUST **逐条列出**每条其它进行中计时，使用户能看清具体是哪些事件未结束。每行至少包含：事件名称、实时已计时长（不足 1 小时 `MM:SS`，满 1 小时及以上 `HH:MM:SS`，与 `active-event-timer` 一致）。若事件目录可解析，SHOULD 展示事件 accent 色或图标以辅助识别。

#### Scenario: 单条其它计时

- **WHEN** 仅有一条其它进行中计时
- **THEN** 对话框必须展示该事件名称与实时已计时长，且该条视为待结束目标

#### Scenario: 对话框内时长刷新

- **WHEN** 提醒对话框处于打开状态且仍有进行中候选
- **THEN** 各行已计时长 MUST 至少每秒更新一次

### Requirement: 多条时可选部分结束

The system SHALL allow the user to select a subset of other active timing records to stop when more than one candidate exists. 当存在**多条**其它进行中计时时，系统 MUST 提供多选能力（如 Checkbox），使用户可**选择部分**结束；主操作「结束所选」仅 MUST 对当前选中记录调用停止逻辑。默认 MUST 全选所有候选。未选中任何一条时，主操作 MUST 为 disabled。

#### Scenario: 部分结束

- **WHEN** 存在 3 条其它进行中计时，用户仅勾选其中 2 条并确认结束
- **THEN** 系统必须仅停止勾选的 2 条，未勾选的 1 条必须保持进行中

#### Scenario: 全部不选

- **WHEN** 存在多条候选且用户取消全部勾选
- **THEN** 「结束所选」必须不可点击，直至至少勾选一条

### Requirement: 结束所选沿用既有停止 API

The system SHALL stop selected active timing records via the existing history update API without an additional confirmation per record. 用户确认结束所选后，系统 MUST 对每条选中记录调用与列表/详情「停止」相同的更新逻辑（`updateHistoryRecord` 设置 `endTime` 为当前时刻），**不得**对每条记录再弹二次确认。单条失败 MUST 提示错误并保持该条进行中；已成功停止的记录 MUST 立即反映在 UI。

#### Scenario: 全部停止成功

- **WHEN** 用户对所选记录确认结束且全部请求成功
- **THEN** 对话框必须关闭，对应记录变为已结束状态

#### Scenario: 部分停止失败

- **WHEN** 批量停止中部分请求失败
- **THEN** 系统必须 Toast 提示失败，已成功项必须已结束，失败项仍可留在对话框或关闭后保持进行中（实现二选一，但不得误报已成功）

### Requirement: 与同 eventId 新增前 Toast 并存

The system MUST preserve the existing rule that blocks starting a second active timer for the same eventId via the time button before add. 本变更 MUST NOT 移除或替换「同 eventId 的 time 按钮已在计时中则 Toast 拒绝再次开始」的既有行为；该路径不会触发「新增成功」，故不触发本提醒。

#### Scenario: 同 eventId 重复开始

- **WHEN** 用户点击某 time 事件按钮且该 eventId 已在计时中
- **THEN** 系统必须仍 Toast 提示且不得新增，且不得展示本事后提醒对话框

---
---
---
---
---
---
---
---
---
---

### Requirement: 提醒触发源仅限喂养 HTTP onAdded

The client MUST schedule the active-timing reminder only from the feeding page event-grid HTTP success callback (`onAdded` / equivalent), and MUST NOT schedule it from History WS payload handlers. 客户端 MUST 仅从喂养页事件格 HTTP 成功回调调度本提醒；MUST NOT 在 History WS payload 处理函数中调度本提醒。

#### Scenario: WS 处理函数无提醒调度

- **WHEN** `HomeScreen`（或等价）处理 History WS upsert/create 载荷
- **THEN** 该处理路径 MUST NOT 调用 `_scheduleActiveTimingReminderAfterAdd`（或等价提醒调度入口）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-ai-quota-hint -->

### Requirement: Feeding voice mode MUST NOT show AI quota remaining UI

On the feeding home screen, when `HomeInputChannel.voice` is active, the client MUST NOT display monthly AI dialogue remaining quota (`voiceAi`) or degraded-quota copy near the voice orb. 喂养语音模式下客户端 **不得** 在语音球附近展示 AI 对话额度剩余或降速文案。

#### Scenario: 语音模式无额度胶囊

- **WHEN** 用户处于喂养主页语音输入模式
- **THEN** UI MUST NOT 展示「本月 AI 对话剩余 N 次」或「额度已用完，已降速」类提示

### Requirement: Feeding AI paths MUST NOT present 40302 as quota UX

For feeding home AI dialogue (`sendCommand` / voice paths), the client MUST NOT present business code 40302 as a monthly quota-exhausted glass dialog. Login code 40301 MAY remain. 喂养 AI 对话路径对 40302 **不得** 展示额度用尽 Glass 弹框；40301 MAY 保留。

#### Scenario: 40302 不弹额度框

- **WHEN** 喂养 AI 接口返回业务码 40302
- **THEN** 客户端 MUST NOT 弹出「本月额度已用完」类弹框
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-button-event-tree-nav -->

### Requirement: 按钮模式仅展示根节点

The home button input grid SHALL display only root catalog entries that are either navigable folders or directly recordable leaves. 首页按钮模式网格必须仅展示**根节点**（`parentId` 为空）；其中必须包含「有子节点」的文件夹，以及「无子节点且具备合法 `eventType`」的可记录叶子；无子且无合法 `eventType` 的根节点不得出现在网格中。

#### Scenario: 扁平 legacy 目录

- **WHEN** 全部事件均无 `parentId`、均无子节点、且 defines 合法 `eventType`
- **THEN** 网格展示集合与变更前「`hasValidEventType` 过滤后的全量列表」必须一致

#### Scenario: 多级目录

- **WHEN** 存在 `parentId` 非空的子事件
- **THEN** 网格不得展示该子事件，仅展示根节点

### Requirement: 有子节点一律进入目录 Sheet

When the user taps a root or folder event that has children, the client MUST open the catalog picker sheet and MUST NOT call `addHistoryEvent` until a leaf is selected. 用户点击**有子节点**的事件时，客户端必须打开目录选择 Sheet 并**不得**调用 `add`；即使该事件配置了 `eventType` 也不得直接记录。

#### Scenario: 文件夹根节点

- **WHEN** 用户点击有子节点的根事件 R
- **THEN** 必须打开方案 B 单 Sheet 展示 R 的子项，且不得发起 add

#### Scenario: 可记录叶子根节点

- **WHEN** 用户点击无子节点且 `eventType` 合法的根事件 L
- **THEN** 必须直接进入既有 `time` / `one` / `number` 记录流程，不得打开 Sheet

### Requirement: 方案 B 单 Sheet 内部导航

The catalog picker sheet SHALL use a single bottom sheet with an internal navigation stack, breadcrumb title, and unbounded depth. 子目录选择必须采用**单个** Bottom Sheet：内部维护路径栈、标题展示面包屑（如 `A › B`）、支持**无限层级**；有子项行必须显示 `chevron_right`；选中叶子必须 `pop` 返回该 `EventDefinition` 并关闭 Sheet。

#### Scenario: 进入子级

- **WHEN** 用户在 Sheet 内点击仍有子节点的一项
- **THEN** 必须在**同一 Sheet 内**更新列表为该项的子节点，且标题必须反映当前路径

#### Scenario: 返回上一级

- **WHEN** 当前路径深度大于 1 且用户点击返回
- **THEN** 必须回到上一级子列表，不得关闭 Sheet

#### Scenario: 选中叶子

- **WHEN** 用户在 Sheet 内点击无子节点的一项
- **THEN** Sheet 必须关闭并返回该事件；外层必须调用既有 `_onEventButtonTap` 完成记录

#### Scenario: 叶子选定后 number 二级页

- **WHEN** Sheet 返回的叶子 `eventType` 为 `number`
- **THEN** Sheet 关闭后必须再打开既有 number 二级 BottomSheet，行为与变更前一致

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-button-input-mode -->

### Requirement: 主页第三输入模式「按钮」

The client SHALL provide **button** input as the **default** home input mode on **all platforms** (Android, iOS, and Web). On Android/iOS, button mode MUST toggle with **voice** only (not text) via the input mode dock. On Web, button mode MUST toggle with **text** only (not voice) via the input mode dock. 在 **所有平台**上，系统 MUST 以**事件按钮**为默认主输入模式。Android/iOS 通过 dock 与**语音**轮转；Web 通过 dock 与**文字**轮转；**不得**在移动端提供键盘文字主输入；**不得**在 Web 提供语音主输入。

#### Scenario: 冷启动默认按钮模式

- **WHEN** 用户在 Android/iOS 或 Web 上冷启动进入主页且本地无有效输入模式持久化（或持久化为已废弃/无效值）
- **THEN** 底部 MUST 展示事件网格面板，且 MUST NOT 默认展示语音按住区域或文字输入框

#### Scenario: 切换到语音模式

- **WHEN** 用户在 **Android/iOS** 上通过 dock 从按钮模式轮转到语音
- **THEN** 底部 MUST 展示语音按住区域，且 MUST NOT 以文字输入框为主输入

#### Scenario: 从语音切回按钮

- **WHEN** 用户在 **Android/iOS** 上通过 dock 从语音模式轮转到按钮
- **THEN** 底部 MUST 恢复事件网格面板

#### Scenario: Web 切换到文字模式

- **WHEN** 用户在 **Web** 上已登录且已绑宝宝，通过 dock 从按钮模式轮转到文字
- **THEN** 底部 MUST 展示文字输入框与显式提交路径，且 MUST NOT 以语音按住区域为主输入

#### Scenario: Web 从文字切回按钮

- **WHEN** 用户在 **Web** 上通过 dock 从文字模式轮转到按钮
- **THEN** 底部 MUST 恢复事件网格面板

#### Scenario: 持久化恢复 voice 或 buttons（移动端）

- **WHEN** 在 Android/iOS 上本地持久化为 `voice` 或 `buttons` 且平台支持
- **THEN** 系统 MUST 恢复对应模式，不得强制覆盖为按钮（除非值为 `text` 或不可用）

#### Scenario: 持久化恢复 buttons 或 text（Web）

- **WHEN** 在 Web 上本地持久化为 `buttons` 或 `text`
- **THEN** 系统 MUST 恢复对应模式

#### Scenario: Web 忽略 voice 持久化

- **WHEN** 在 Web 上本地持久化为 `voice`
- **THEN** 系统 MUST 视为无效并回退为 `buttons`

#### Scenario: 游客或未绑宝宝仅按钮

- **WHEN** 用户在 Web 上处于游客态或未绑宝宝（`blockHomeInputChrome` 为真）
- **THEN** 底部 MUST 仅展示事件网格面板，MUST NOT 展示文字输入框，且 MUST NOT 展示输入模式 dock

### Requirement: 两行横向事件网格

The system SHALL render the event catalog as **two horizontal scrollable rows** of cells in button mode, each cell showing **logo above name** using event branding (`EventLogo`, `color`). 按钮模式下必须使用**两行**可横向滚动的列表展示目录事件；每个 cell **上图下文**（logo + 名称），颜色来自事件 `color`。

#### Scenario: 目录非空

- **WHEN** `eventCatalogProvider` 含 N 个有效事件
- **THEN** 第一行展示前 ⌈N/2⌉ 项，第二行展示其余项（顺序与目录列表一致）

#### Scenario: 目录为空

- **WHEN** 目录尚未加载或为空
- **THEN** 必须展示空态提示，不得崩溃

### Requirement: 按 eventType 分支点击（非 eventNumber）

The client MUST determine button tap behavior solely from catalog **`eventType`**, not from any `eventNumber` on existing history records. 按钮点击后的流程**必须**仅依据目录项 **`eventType`** 分支，**不得**用历史记录中的 `eventNumber` 推断事件类型。

#### Scenario: number 类型

- **WHEN** 用户点击 `eventType` 为 `number` 的事件
- **THEN** 必须打开二级页（时间、数量、remark），确认后才调用 `add`

#### Scenario: time 类型

- **WHEN** 用户点击 `eventType` 为 `time` 的事件且本地无同 `eventId` 进行中计时
- **THEN** 必须直接调用 `add` 开始计时，不得打开二级页

#### Scenario: one 类型

- **WHEN** 用户点击 `eventType` 为 `one` 的事件
- **THEN** 必须直接调用 `add` 记录一次性事件，不得打开二级页

### Requirement: time 类型重复开始拒绝

The system SHALL reject starting a second active timing session for the same `eventId` in button mode and MUST show a toast including the event name. 当本地已存在同 **`eventId`** 的进行中计时记录（`eventNumber==0` 且结束未设置）时，再次点击该 **time** 事件**不得**调用 `add`，必须 Toast **「{eventName}已在计时中」**。

#### Scenario: 已有进行中计时

- **WHEN** 历史列表中存在 `eventId` 匹配且 `isActiveTimingRecord` 为真的记录
- **THEN** 点击同 catalog `eventId` 的 time 事件必须仅 Toast 提示，不发起网络请求

### Requirement: number 二级页数量与 remark

The client SHALL provide a secondary sheet for `number` events with datetime selection, quantity picker from **5 to 500 inclusive in steps of 5** without free-text numeric entry, and optional remark editing. **`time`** 与 **`one`** 创建时 `remark` 必须为 **空字符串**，且不得提供 remark 编辑 UI。

#### Scenario: 数量选择

- **WHEN** 用户在二级页选择数量
- **THEN** 仅允许滚轮选取 5,10,15,…,500，不得使用手输数字框作为唯一输入

#### Scenario: remark 仅 number

- **WHEN** 用户确认 number 二级页
- **THEN** `add` 请求的 `remark` 必须为二级页内容（可为空）；time/one 的 `add` 必须 `remark: ""`

### Requirement: 创建成功 Toast 文案

The system SHALL show a success toast **「已记录{eventName}」** after a successful `add` in button mode. 按钮模式 `add` 成功（`code==0`）后必须 Toast **「已记录{eventName}」**，其中 `{eventName}` 为目录名称。

#### Scenario: 成功创建

- **WHEN** `POST /device/history/api/event/add` 返回 `code` 为 0
- **THEN** 必须显示「已记录{eventName}」类成功提示，且不得依赖响应 `id` 手动插入列表行

---
---
---
---
---
---
---
---
---

### Requirement: Event grid MUST disable while add HTTP in flight

While a button-path history add request is in flight, the home button-mode event grid (and number-event confirm actions that call the same add path) MUST be non-interactive for starting another add. 按钮路径历史添加 HTTP 进行中时，主页按钮模式事件网格（及调用同一添加路径的 number 确认）**必须**不可再发起另一次添加。

#### Scenario: 添加进行中网格不可点

- **WHEN** 用户已触发一次按钮添加且 HTTP 尚未返回
- **THEN** 事件网格（或等价入口）MUST 处于禁用或忽略点击状态，直至该次请求结束
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-caption-expand-reply -->

### Requirement: 仅服务端回复可展开

The system MUST allow expanding full text via bottom sheet only when the caption shows the server command reply (`_chatReply`), not partial transcription or listening placeholder. 系统必须仅在字幕框展示**服务端回复**（`sendCommand` 返回的 `_chatReply`）时提供展开能力；展示转写预览（`_partial`）或「聆听中…」时**不得**提供展开入口。

#### Scenario: 服务端长回复可点击展开

- **WHEN** 字幕框当前文案为服务端回复且该文案在 3 行预览内被截断
- **THEN** 用户点击字幕区域必须打开底部抽屉并显示完整回复全文

#### Scenario: 转写预览不可展开

- **WHEN** 字幕框当前文案为语音转写 partial 且文本被截断
- **THEN** 系统不得提供点击展开或底部抽屉

### Requirement: 底部抽屉展示全文

The system SHALL display the full server reply in a modal bottom sheet with scrollable content. 展开时必须使用**底部抽屉**（`BottomSheet` / `showModalBottomSheet`）展示**完整**服务端回复；内容区域必须可垂直滚动以阅读超长文本。

#### Scenario: 抽屉内为完整回复

- **WHEN** 用户通过字幕触发展开
- **THEN** 抽屉内显示的文本必须与 `_chatReply` 完整内容一致（无截断）

#### Scenario: 可关闭抽屉

- **WHEN** 用户向下拖动关闭手柄或点击遮罩关闭
- **THEN** 抽屉必须关闭并返回主页，字幕框仍保持 3 行预览

### Requirement: 未截断无需展开

The system MUST NOT show expand affordance when the reply fits within the caption preview. 当服务端回复未超出字幕框 3 行预览高度时，系统**不得**显示「可展开」点击态或强制打开抽屉。

#### Scenario: 短回复无点击展开

- **WHEN** 服务端回复较短且未触发 ellipsis 截断
- **THEN** 字幕区域不得响应展开点击（或根本不注册点击）

### Requirement: 不干扰按住说话

The caption expand interaction MUST NOT block voice hold, slide-to-cancel, or text input. 字幕展开交互不得破坏底部按住说话、滑出取消及文字输入；字幕可点击层须在手势上与语音圆按住区分（字幕置于可点击层，全屏按住 Listener 不得吞掉字幕点击）。

#### Scenario: 点击字幕不开始录音

- **WHEN** 用户在服务端回复字幕上点击以展开（非语音圆区域）
- **THEN** 系统不得因此开始一次新的按住录音会话

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-empty-state-visuals -->

### Requirement: Unbound Baby Invitation View
The system SHALL display a prominent invitation view containing a 3D-style animation and a primary action button when the current user has not bound any baby information.
系统必须在用户未绑定宝宝信息时，展示一个包含 3D 风格动画和主要操作按钮的邀请视图。

#### Scenario: User arrives at home with no baby bound
- **WHEN** user is logged in but `deviceNo` is null or empty
- **THEN** the home screen body displays a welcoming 3D animation (e.g., "ani_baby_welcome.json") and a button labeled "立即绑定宝宝信息"
- **THEN** clicking the button navigates to the baby binding screen

### Requirement: No History Encouragement View
The system SHALL display an encouragement view with a 3D-style animation theme when a baby is bound but there are no history records for the current day.
系统必须在已绑定宝宝但当日无记录时，展示一个以 3D 动画为主题的鼓励记录视图。

#### Scenario: User has bound baby but no records today
- **WHEN** consumer watches `homeHistoryProvider` and `items` is empty, AND `deviceNo` is valid, AND initial load is complete
- **THEN** the home screen body displays a baby-themed 3D animation (e.g., "ani_baby_life.json")
- **THEN** the view displays text like "给 [宝宝昵称] 记录下第一笔吧" (The name SHALL be fetched from `settingsBabyProvider`)

### Requirement: Layout Auto-Suppression
The system SHALL hide auxiliary status and summary components when the 3D empty state visuals are active to maintain visual focus.
当展示 3D 空状态视觉效果时，系统必须隐藏辅助状态和汇总组件，以保持视觉焦点。

#### Scenario: Clean layout in empty state
- **WHEN** the Unbound Baby Invitation or No History Encouragement view is visible
- **THEN** the `HomeTodaySummaryPanel` MUST be hidden
- **THEN** the top binding banner (from `showBindBanner` logic) MUST be hidden
- **THEN** the background SHALL remain consistent with the app's shell theme

### Requirement: Cross-Platform Empty State Layout Parity
The home empty-state gallery SHALL render title, subtitle, and primary action (when provided) within the visible viewport on both iOS and Android, regardless of Lottie load outcome.
主页空状态画廊必须在 iOS 与 Android 上均将标题、副标题及主操作按钮（若提供）渲染于可视视口内，且不得因 Lottie 加载结果而裁切或隐藏上述文案与按钮。

#### Scenario: Unbound user on iOS sees invitation copy and bind button
- **WHEN** user is logged in, `deviceNo` is null or empty, history `items` is empty, and `initialLoadDone` is true on **iOS**
- **THEN** the body MUST display the title「嗨，我是胖宝！」（或等价未绑定邀请标题）
- **THEN** the body MUST display the subtitle encouraging binding
- **THEN** the body MUST display a tappable button labeled「立即绑定宝宝」（或基线等价文案）
- **THEN** tapping the button MUST navigate to the baby binding flow

#### Scenario: Bound user with no records on iOS sees encouragement copy
- **WHEN** user is logged in, `deviceNo` is valid, history `items` is empty, and `initialLoadDone` is true on **iOS**
- **THEN** the body MUST display encouragement text including the baby nickname (e.g.「还没有为 [昵称] 记录哦」)
- **THEN** the subtitle MUST remain visible below the animation slot

#### Scenario: Animation slot bounded size on iOS
- **WHEN** the empty-state gallery is visible on **iOS**
- **THEN** the Lottie or fallback illustration slot MUST NOT expand to consume the entire history `Expanded` region such that text siblings are clipped or off-screen

### Requirement: Empty State Animation Fallback
When the Lottie asset fails to load or renders as an invalid/empty composition, the system SHALL still show the empty-state copy and actions, and SHALL display a static fallback in the animation slot.
当 Lottie 资源加载失败或渲染为无效/空 composition 时，系统仍必须展示空状态文案与操作，并在动画槽位展示静态兜底内容。

#### Scenario: Invalid Lottie JSON on iOS
- **WHEN** the configured Lottie JSON is missing required animation data (e.g. stub `{}`) on **iOS**
- **THEN** title, subtitle, and bind button (unbound case) MUST remain visible and interactive
- **THEN** the animation slot MUST show a static fallback (icon or bundled image) within bounded dimensions, not an unbounded gray block covering the content area

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-event-button-usage-sort -->

### Requirement: Persist usage count on successful button-mode add

The system SHALL increment a local usage counter for the recorded event id when a button-mode history add succeeds. 系统 MUST 在按钮模式 **成功添加** 历史记录后，对 **实际落库的 eventId** 本地计数 +1 并持久化；`addHistoryEvent` 失败、用户取消 number Sheet、同 event 已在计时中等 **未成功落库** 路径 MUST NOT 计数。

#### Scenario: Successful add increments count

- **WHEN** 用户通过底部按钮（含目录 Picker 选中的叶子）完成添加且网关返回有效 `serverId`
- **THEN** 该 eventId 的本地 usage count MUST 增加 1 并写入 SharedPreferences

#### Scenario: Failed add does not increment

- **WHEN** 添加失败或用户在 number Sheet 取消
- **THEN** usage count MUST NOT 变化

#### Scenario: Global device storage without baby isolation

- **WHEN** 用户切换宝宝或 deviceNo 变化
- **THEN** usage counts MUST 仍使用本机全局同一份存储（MUST NOT 按 deviceNo 分桶）

### Requirement: Sort bottom button row by subtree usage score

The home button-mode horizontal grid SHALL order root entries by descending subtree usage score with stable tie-breaking. 底部横条根按钮 MUST 按 **子树用量总分**（自身 count + 所有后代 count 之和）**降序**排列；总分相同 MUST 保持目录 API 原序（稳定排序）；count 为 0 的项 MUST 排在有 usage 的项之后。

#### Scenario: Folder ranked by child usage

- **WHEN** 文件夹「喂养」下子叶「母乳」usage 高于另一根按钮「换尿布」
- **THEN** 横条上「喂养」 MUST 排在「换尿布」之前

#### Scenario: Flat catalog uses own count

- **WHEN** 目录为扁平 legacy（无层级）
- **THEN** 各按钮 MUST 按各自 eventId 的 usage count 降序排列

### Requirement: Sort picker children by usage at each level

The event catalog picker sheet SHALL sort sibling items at every navigation level using the same subtree usage scoring rules. 打开父级文件夹后，Picker 内 **同级子项** MUST 使用与底部横条相同的子树评分规则降序排列；进入更深层级时 MUST 对该层 `childrenOf` 结果独立排序。

#### Scenario: Picker lists sorted children

- **WHEN** 用户点击横条上的文件夹并打开 Picker
- **THEN** 当前层子项列表 MUST 按 usage 降序展示，而非仅 API 序

### Requirement: Re-sort only on HomeScreen initState

The client MUST apply usage-based ordering when HomeScreen initializes and MUST NOT re-sort the button row during the same HomeScreen lifecycle after new increments. 排序 MUST **仅在** `HomeScreen.initState` 加载 counts 并计算顺序；同一会话内后续成功添加 MUST 只更新 prefs、**不得** 即时重排底部横条；从其它路由 pop 回主页且 Home 未重建时 MUST NOT 触发额外重排。

#### Scenario: No in-session resort after add

- **WHEN** 用户停留在主页并成功添加多次
- **THEN** 底部按钮顺序 MUST 与进入主页时一致，直至 HomeScreen 被销毁并再次 initState

#### Scenario: Resort on next home init

- **WHEN** 用户杀进程重启或路由重建导致 HomeScreen 再次 initState
- **THEN** 系统 MUST 从 prefs 加载最新 counts 并应用新的按钮顺序

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-event-hourly-trend -->

### Requirement: Today and yesterday hourly series SHALL render as straight line charts

`HomeEventHourlyTrendChart` MUST render both today and yesterday hourly series as polylines with straight segments between hourly buckets. The chart MUST NOT use smooth curved interpolation (`isCurved: true`) for either series.

今/昨 24 整点双序列 MUST 以折线（点间直线段）绘制，不得使用平滑曲线插值。

#### Scenario: 折线而非平滑曲线
- **WHEN** 用户打开今日 chip 触发的今/昨小时趋势 sheet 且存在非零数据
- **THEN** 图表中今日与昨日序列 SHALL 为折线连接各整点桶
- **AND** fl_chart 配置 MUST 设 `isCurved: false`（或等价）于两条序列

#### Scenario: 无数据仍为零线折线
- **WHEN** 今/昨均无符合条件记录
- **THEN** 图表 SHALL 仍绘制 24 个零值点的折线
- **AND** App MUST NOT 因改为折线而隐藏图表区域
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-event-optimistic-add -->

### Requirement: WebSocket 同 id 合并无重复

When WebSocket or SSE delivers create/update for a record id already present locally (including after button-path success insert), the client MUST merge fields via upsert and MUST NOT insert a duplicate row. Fly animation for that id MUST follow `home-event-record-fly` (at most one WS-owned fly when awaiting or truly new). 当 WS/SSE 推送的 `record.id` 在本地已存在（含按钮路径成功插入的服务端 id）时，**必须** upsert 合并字段，**不得**重复插行；飞入 **必须** 遵循 `home-event-record-fly`（awaiting 或真正新增时至多一次 WS 飞入）。

#### Scenario: WS 在本机成功插入之后到达

- **WHEN** 按钮路径已成功插入 serverId 并登记 awaiting，随后 WS 推送同 id 的 create/update
- **THEN** 系统必须更新该行字段，列表行数不变
- **AND** MUST 播放至多一次飞入（见 `home-event-record-fly`）
- **AND** 后续同 id 的普通 update MUST NOT 再飞

### Requirement: 语音与文字不得乐观插入

The voice and text input paths MUST NOT perform optimistic history insertion; they SHALL continue to rely on WebSocket-only list updates. **语音**与**文字**输入路径（`sendCommand` 等）**不得**做乐观插行，**必须**仍仅依赖 WebSocket 更新列表。

#### Scenario: 语音落库

- **WHEN** 用户通过语音发送指令且服务端落库
- **THEN** 列表仅在 WS 推送新 id 时插入，且飞行动画按 WS 新增规则触发

### Requirement: add 请求体与既有映射一致

Add HTTP bodies MUST be built via the same mapping as `home-button-input-mode` (`buildEventAddBody`, no `eventUnit`). add 请求体 **必须** 共用既有 `buildEventAddBody` 映射，且 **不得** 包含 `eventUnit`。

#### Scenario: time 重复校验仍生效

- **WHEN** 同 `eventId` 已有进行中计时（服务端 id 行）
- **THEN** 系统必须拒绝再次开始并 Toast「{eventName}已在计时中」

### Requirement: Button-path add MUST wait for HTTP success before list insert

On bottom-button event add (`time` / `one` / `number` and catalog leaf), the client MUST call `POST /device/history/api/event/add` before inserting a history row, and MUST insert at most one row using the server `data.id` only after success. The client MUST NOT insert a `pending:*` row for this path. When the success path **appends** a new server id that was not already present locally, the client MUST register that id as awaiting WS fly per `home-event-record-fly`. When the success path only merges into an already-present id, the client MUST NOT register awaiting for that id. 底部按钮添加路径 **必须** 先发起 add HTTP，**仅在成功**后以服务端 `data.id` 插入至多一行；**不得**再为该路径插入 `pending:*` 行。成功路径**追加**本地此前不存在的 serverId 时，MUST 按 `home-event-record-fly` 登记 awaiting；若仅合并已存在 id，MUST NOT 登记 awaiting。

#### Scenario: add 成功后入列

- **WHEN** 用户完成合法按钮添加且 add 返回 `code == 0` 且 `data.id` 有效
- **AND** 本地此前不存在该 serverId
- **THEN** 列表 MUST 出现以该服务端 id 标识的新行
- **AND** MUST NOT 曾出现对应的 `pending:*` 行
- **AND** 客户端 MUST 登记该 id 等待 WS 飞入
- **AND** MUST NOT 在 HTTP 成功路径启动飞入

#### Scenario: add 成功但 id 已在本地

- **WHEN** add HTTP 成功返回的 serverId 在本地列表已存在（例如 WS 先到）
- **THEN** 客户端 MUST 合并该行且 MUST NOT 重复插行
- **AND** MUST NOT 因本次 HTTP 成功而登记 awaiting

#### Scenario: add 失败不入列

- **WHEN** add 业务失败或传输失败
- **THEN** 列表 MUST NOT 新增该次添加对应行
- **AND** 客户端 MUST Toast 错误（与现网失败提示一致或等价）
- **AND** MUST NOT 登记 awaiting

### Requirement: Button-path add in-flight MUST disable further adds

While a button-path add HTTP request is in flight, the client MUST disable home UI controls that would start another `_submitEventAdd` (or equivalent) for event grid / number confirm paths. 按钮路径 add 请求进行中时，客户端 **必须** 禁用会再次发起添加的入口控件。

#### Scenario: 请求中连点

- **WHEN** 一次 add HTTP 尚未完成
- **AND** 用户再次点击事件按钮
- **THEN** 客户端 MUST NOT 发起第二次并发 add（入口禁用或忽略）

### Requirement: No history outbox for add or update

The client MUST NOT enqueue history ADD or UPDATE operations into a local outbox file or flusher for deferred sync; failed HTTP mutations MUST surface to the user without silent offline queueing. 客户端 **不得** 再将历史 ADD/UPDATE 写入本地 outbox 或经 flusher 延迟同步；HTTP 失败 **必须** 对用户可见，**不得**静默入队。

#### Scenario: 删除 outbox 后添加失败

- **WHEN** add HTTP 因网络失败
- **THEN** 客户端 MUST Toast 失败
- **AND** MUST NOT 写入 ADD outbox 或 pending 行等待 flush
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-event-record-fly -->

### Requirement: WebSocket 新增 record 触发飞行动画

The home feeding and smart-prediction surfaces MUST start the shared event-icon fly animation when History WebSocket/SSE delivers a create (or equivalent new-record upsert) that the client treats as fly-worthy: (1) the record id was not present locally before upsert (`isNew`, including pending-id → server-id replacement), or (2) the id was pre-inserted by a successful button-path HTTP add and is registered as awaiting WS fly. Button-path HTTP success MUST insert/update the list and MUST NOT itself start the fly animation (WS remains the fly trigger). Ordinary WS updates for an already-local id that is not awaiting WS fly MUST NOT fly. WS `removedRecordId` MUST NOT start the fly animation. When an awaiting id is handled by a WS upsert, the client MUST clear that id from the awaiting set whether or not a fly request is emitted (one-shot). Consecutive fly-worthy mutations MAY interrupt prior flights; the latest session MUST win. If no usable anchor exists after prepare, the client MUST NOT fly. Visible-page gating (feeding or prediction only) remains required.

喂养与智能预测在作为当前可见主页时，History WS/SSE **仅**在可飞入条件满足时启动共享飞入：upsert 前本地不存在该 id（含 pending→server），或本机按钮 HTTP 已入列并登记 awaiting。按钮路径 HTTP 成功 MUST 入列且 MUST NOT 自行启动飞入（仍由 WS 触发）。对已在本地且非 awaiting 的同 id 普通 update MUST NOT 飞入。`removedRecordId` MUST NOT 飞入。处理 awaiting id 的 WS upsert 时，无论是否发出飞入请求，MUST 一次性清除 awaiting。连续可飞入变动可打断上一段飞行，以最新 session 为准。prepare 后无可用锚点则 MUST NOT 飞入。可见页门闸（仅喂养/预测）仍 MUST 生效。

#### Scenario: 按钮 HTTP 成功不飞入

- **WHEN** 用户通过底部按钮 add HTTP 成功并以服务端 id 插入或合并列表
- **THEN** 系统 MUST NOT 在该 HTTP 成功路径启动飞行动画

#### Scenario: WS 对本机 HTTP 已插入 id 飞入

- **WHEN** 本机 HTTP 已插入 serverId 并登记 awaiting
- **AND** WS 推送同 id 的 create/update
- **AND** 当前可见页为喂养或预测且可测得落点锚点
- **THEN** 系统必须启动一次飞行动画并清除 awaiting
- **AND** MUST NOT 因「upsert 前 id 已在本地」而跳过飞入

#### Scenario: WS 他端真正新增飞入

- **WHEN** WS 推送 create/upsert 且 upsert 前本地不存在该 id（非本机 HTTP 预插）
- **AND** 当前可见页为喂养或预测且可测得落点锚点
- **THEN** 系统必须启动一次飞行动画

#### Scenario: WS 普通 update 不飞入

- **WHEN** WS 推送 update 且 id 已在本地且不在 awaiting 集合
- **THEN** 系统 MUST NOT 播放飞行动画

#### Scenario: 停止计时 update 不飞入

- **WHEN** WS 推送更新已有计时 record（同 `id`，非 awaiting）
- **THEN** 系统 MUST NOT 播放飞行动画

#### Scenario: expect 回写 update 不飞入

- **WHEN** expect-batch 引起的 WS update 到达且 id 已在本地且不在 awaiting
- **THEN** 系统 MUST NOT 播放飞行动画
- **AND** 客户端 MUST 仍 upsert 该载荷（expect* 可见性不受影响）

#### Scenario: 删除 record 不飞入

- **WHEN** WS 推送 `removedRecordId`
- **THEN** 系统 MUST NOT 播放飞行动画

#### Scenario: 不可见页不飞入

- **WHEN** WS 推送可飞入的新增/awaiting upsert 但当前主页不是喂养也不是预测
- **THEN** 系统 MUST NOT 播放飞行动画
- **AND** 若该 id 在 awaiting 中，MUST 仍清除 awaiting（一次性消费）

#### Scenario: 连续两次可飞入 WS

- **WHEN** 连续两次可飞入的历史变动均到达且均满足可见页与锚点条件
- **THEN** 飞行动画以最后一次为准

### Requirement: 并发与数据流隔离

Fly animation MUST NOT alter add API semantics beyond scheduling overlay UI; HTTP sync-success insert is owned by `home-event-optimistic-add`, while fly ownership remains on the WS path. 飞行动画**不得**改变 add/WS/upsert 业务语义；HTTP 成功入列由 `home-event-optimistic-add` 负责，飞入由 WS 路径负责。快速连续添加时**必须**取消尚未完成的飞行，以最新触发的 record id 为准。

#### Scenario: 连续两次 WS 飞入

- **WHEN** 用户连续两次按钮添加且两次 WS create 均到达
- **THEN** 飞行动画以最后一次为准，两条服务端记录均保留在列表中
---

### Requirement: 飞入与落点解析解耦

The fly overlay MUST accept a page-provided landing target (prepare + global center measure) and MUST NOT hard-require `HomeHistoryScroll` as the only landing source. Feeding MUST land on the history-row EventLogo for the record id when present; prediction landing behavior is defined by `history-fly-visible-landing`. 飞入 Overlay MUST 接受页面提供的落点（prepare + 全局中心测量），MUST NOT 将 `HomeHistoryScroll` 硬编码为唯一落点源。喂养在记录 logo 存在时 MUST 落向该 record 历史行 EventLogo；预测落点行为由 `history-fly-visible-landing` 定义。

#### Scenario: 喂养落点仍为历史 logo

- **WHEN** 喂养页可见且目标 `recordId` 的历史行 logo 锚点可见
- **THEN** 飞入终点 MUST 为该 logo 全局中心

### Requirement: 预测页落库飞入 MUST NOT 依赖喂养页曾挂载

When the home shell history WebSocket session is active and the visible pager page is prediction, a History WebSocket create/upsert that the product treats as fly-worthy (`isNew` or awaiting) MUST be able to request the shared fly overlay without the feeding `HomeScreen` ever having been mounted in this process. 当主壳历史 WS 会话已激活且可见页为预测时，对产品认定为可飞入的 History WS create/upsert（`isNew` 或 awaiting），MUST 能请求共享飞入 Overlay，且 MUST NOT 要求本次进程内喂养页 `HomeScreen` 曾挂载。

#### Scenario: 冷启动仅预测页加事件可飞

- **WHEN** 已登录用户冷启动后仅停留在预测页（未进喂养）
- **AND** 主壳已完成历史 WS 订阅与建连
- **AND** 用户在预测页完成一次导致 History WS 推送的、可飞入的新增事件
- **THEN** 客户端 MUST 发出预测向 `HistoryEventFlyRequest`（动画开关未禁用时）
- **AND** MUST NOT 因喂养页未 mount 而跳过请求
---
---
---
---
---

<!-- migrated-from: home-feed-upcoming-widget -->

### Requirement: Home screen widget SHALL show upcoming feed events on Android and iOS

The client SHALL provide standard system home screen widgets on **Android and iOS** in three sizes corresponding to `systemSmall` / `systemMedium` / `systemLarge` (2×2, 4×2, 4×4). The user MUST select widget size when adding from the OS picker. Widget content MUST be driven by a JSON payload written from Flutter via `home_widget`; native widget code MUST NOT initiate HTTP or WebSocket.

客户端 MUST 在 Android 与 iOS 提供标准三尺寸桌面小组件；数据来自 Flutter 写入的 JSON；native MUST NOT 自行请求网络。

#### Scenario: 用户添加 medium 小组件

- **WHEN** 用户在系统小组件库选择胖宝 medium 尺寸并添加
- **THEN** 桌面 MUST 展示 medium 布局（头部 + 最多 3 内容行）
- **AND** payload MUST 包含 `widgetKind: medium`

#### Scenario: Web 平台无小组件

- **WHEN** 应用在 Web 运行
- **THEN** 客户端 MUST NOT 注册或展示桌面小组件

### Requirement: Widget header SHALL display baby nickname and month age

When logged in with usable baby profile data, the widget MUST show a header line formatted as `{nickname} · {ageText}` (e.g. 「宥宥 · 6个月啦」) without literal bracket characters. Nickname MUST truncate with ellipsis beyond 6 characters; empty nickname MUST fall back to 「宝宝」. Age text MUST use 「不满1个月啦」 for 0 complete months, 「{n}个月啦」 for 1–11 months, and 「{y}岁啦」 or 「{y}岁{m}个月啦」 for 12+ months. Native rendering SHOULD recompute age from `birthDate` at display time.

已登录且存在宝宝资料时，小组件顶部 MUST 展示昵称与月龄文案；native SHOULD 按 birthDate 动态重算月龄。

#### Scenario: 有效昵称与 6 月龄

- **WHEN** payload header 含 nickname「宥宥」且 birthDate 对应当前 6 个完整月
- **THEN** 头部 MUST 展示「宥宥 · 6个月啦」

#### Scenario: 未登录无头部

- **WHEN** payload `state` 为 `empty` 且用户未登录
- **THEN** 小组件 MUST NOT 展示宝宝头部
- **AND** MUST 展示「打开胖宝记录」

### Requirement: Widget rows SHALL prioritize active timing then global nextAt

Content row budget MUST be: small=1, medium=3, large hero plus up to 6 recent candidates (two rows × 3) for the v3 large recent section. Active timing / hero prioritization rules already defined for the widget remain in force for hero selection. Predict/recent rows for large MUST be chosen consistently with existing prediction ordering, excluding the current hero event id from the recent list. 行预算：small=1，medium=3，large 为 hero + 最多 6 条 recent（两行×3）；hero 选取规则保持；large recent **必须** 排除当前 hero eventId。

#### Scenario: large recent 最多六条

- **WHEN** 可预测事件（排除 hero）不少于 6 个
- **THEN** large payload recent MUST 至多 6 条
- **AND** native large MUST 按两行布局展示

### Requirement: Widget visual style SHALL use fake-glass cute macaron tokens

Widget UI MUST follow fake-glass macaron cute style aligned with `UcgFeedFakeGlassPanel` / brand shell `#B8DFF2`: semi-transparent white gradient fill, white border (~82% alpha), soft shadow, corner radius ~18, event row left color bar ~3dp. Widget MUST NOT require `BackdropFilter` blur.

小组件 MUST 采用假玻璃马卡龙可爱风；MUST NOT 依赖 BackdropFilter。

#### Scenario: 事件行色条

- **WHEN** predict 行含 event color `#E88BB0`
- **THEN** 行左侧 MUST 展示约 3dp 宽色条

### Requirement: Widget states loading and empty SHALL show prescribed copy

When history depth prefetch is in progress and prediction is not yet ready, payload `state` MUST be `loading` and body MUST show 「正在准备数据…」; header MAY show when baby profile exists. When user is not logged in OR logged in with no active and no predictable rows after prefetch, `state` MUST be `empty` and body MUST show 「打开胖宝记录」. Tapping the widget MUST open the app (login if logged out, home if logged in).

loading 与 empty MUST 使用规定文案；点击 MUST 打开 App。

#### Scenario: 首次预拉 loading

- **WHEN** 小组件已添加且 `ensureWidgetHistoryDepth` 进行中
- **THEN** payload MUST 为 `loading`
- **AND** 主体 MUST 展示「正在准备数据…」

#### Scenario: 登出 empty

- **WHEN** 用户登出
- **THEN** Flutter MUST 写入 `empty` payload
- **AND** 小组件 MUST NOT 继续展示上一用户事件行

#### Scenario: 点击打开 App

- **WHEN** 用户点击小组件 empty 态
- **THEN** App MUST 打开；未登录 MUST 进入登录流程

### Requirement: Widget payload refresh SHALL trigger on history and profile changes

Flutter MUST recompute prediction and call `HomeWidget.updateWidget` after: history create/update/delete (including WS merge), successful widget history depth prefetch, baby profile save, login success, and logout (empty). Widget refresh MUST NOT run automatically from provider construction alone.

历史/资料/登录态变更 MUST 触发 updateWidget；provider 构造 MUST NOT 自动刷新。

#### Scenario: 新增喂养记录后刷新

- **WHEN** 用户成功新增一条历史记录
- **THEN** 客户端 MUST 在合理延迟内 updateWidget 且 predict 行 MUST 反映新 lastAt

#### Scenario: 登出清除

- **WHEN** session 变为未登录
- **THEN** MUST updateWidget 为 empty
- **AND** MUST NOT 保留旧用户 nickname 于 header
---

### Requirement: Widget history depth prefetch SHALL load older pages in background

When the home-screen widget needs history for prediction and the isolated seven-day range store is not ready, the client SHALL ensure that store via the range history API (`GET /device/history/api/filter` and, if truncated, `GET /device/history/api/v2/list` for the same local window spanning from the start of `(today - 6 days)` through `now`). The client MUST NOT prefetch widget prediction history by paging feeding-home `loadMoreHistory` until 30 local calendar days. On successful range readiness the client MUST set (or treat as) `widgetHistoryDepthReady` / equivalent ready flag and refresh the widget payload. Prefetch MUST NOT merge into feeding-home pagination state.

小组件预测所需历史 **必须** 经近 7 日 range store/接口拉取；**不得** 再经喂养 `loadMoreHistory` 预拉至 30 日；成功后 **必须** 标记 ready 并刷新小组件 payload。

#### Scenario: 预拉至 7 日 range

- **WHEN** 小组件需要预测且 range store 未就绪
- **THEN** 客户端 MUST 发起近 7 日 range 拉取（single-flight）
- **AND** MUST NOT 以「跨满 30 自然日」为停止条件去请求喂养更旧分页

#### Scenario: 与喂养 UI loadMore 隔离

- **WHEN** 用户触顶 loadMore 与小组件 range ensure 同时触发
- **THEN** 客户端 MUST NOT 将二者合并为同一喂养分页请求序列
- **AND** range 拉取 MUST 使用独立 in-flight（可与预测页共享 range Future）

#### Scenario: 预拉超时或熔断 fallback

- **WHEN** range 拉取超时或熔断仍未完整成功
- **THEN** 客户端 MUST 使用已有 range/喂养缓存尽力计算预测
- **AND** MUST 退出小组件 loading 态

### Requirement: Home widget predictions SHALL honor forecast-disabled event ids

When building the desktop home widget prediction rows (hero and follow-up prediction rows), the client MUST exclude events whose forecast toggle is OFF according to the same local disabled set used by the smart prediction page. Changing a forecast toggle MUST schedule a home widget sync so the native widget reflects the new set without requiring an app restart.

桌面小组件预测行 **必须** 排除推演关闭的事件（与预测页同一本地集合）；开关变更后 **必须** 调度小组件同步。

#### Scenario: 关闭后小组件不再展示该事件

- **WHEN** 用户关闭事件 A 的推演且小组件同步完成
- **THEN** 小组件 hero/后续预测行 MUST NOT 再以 A 作为预测展示项

#### Scenario: 开关变更触发同步

- **WHEN** 用户切换任一事件的推演开关
- **THEN** 客户端 MUST 调度既有 home widget sync 路径更新桌面展示

### Requirement: Home widget predictions SHALL use the same history and catalog inputs as smart prediction page

When computing desktop widget predictions (`predictAllUpcoming` or equivalent), the client MUST use the same merged seven-day range history plus recall-seed pseudo-records consumed by the smart prediction page (`predictionHistoryWithRecallSeedsProvider` or equivalent), and MUST read the in-memory event catalog from the same provider as the prediction page (`eventCatalogProvider`). The client MUST NOT default widget prediction input to feeding-home pagination items (`homeHistoryProvider.items`). The client MUST exclude events whose forecast toggle is OFF using the same local disabled set as the smart prediction page (`forecastDisabledIdsProvider`).

桌面小组件计算预测时 **必须** 与智能预测页共用 7 日 range ∪ 回忆种子历史及内存 catalog；**不得** 默认使用喂养分页 items；**必须** 应用同一推演关闭集合。

#### Scenario: range 就绪后 hero 与预测页 nextAt 一致

- **WHEN** 用户已登录且 `predictionRangeHistoryProvider` 已 ready，智能预测页与小组件均已完成 sync
- **THEN** 对任一未被 skip 且推演开启的 `eventId`，小组件 hero 的 `nextAt` MUST 与预测页对应行的 `nextAt` 一致（允许 ±1s 时钟差）

#### Scenario: 不得使用喂养第 1 页深度

- **WHEN** 喂养 `homeHistoryProvider` 仅加载第 1 页而 7 日 range 含更旧记录
- **THEN** 小组件 `predictAllUpcoming` 输入 MUST 来自 range merge 历史
- **AND** MUST NOT 仅因 home 第 1 页较浅而省略影响预测的更旧样本

#### Scenario: 推演关闭事件不出现在小组件预测

- **WHEN** 用户关闭事件 A 的推演且小组件 sync 完成
- **THEN** 小组件 hero 与后续预测行 MUST NOT 以 A 作为预测展示项

#### Scenario: catalog 与预测页同源

- **WHEN** 小组件 rebuild payload 且 `eventCatalogProvider` 已 hydrate
- **THEN** 客户端 MUST 使用该 provider 的 items 解析事件名与色值
- **AND** MUST NOT 作为唯一来源仅读磁盘 catalog 而跳过内存 provider

### Requirement: Widget payload refresh SHALL trigger when seven-day range history becomes ready or changes

Flutter MUST schedule the existing single-flight home widget sync when the isolated seven-day range store transitions to ready with items, when its items change after a successful refetch, or when range invalidation completes after history mutations. Widget refresh MUST NOT be skipped solely because feeding-home `refreshFromRemote` determined `firstPageOnlyCached` with unchanged page-1 items. Scheduling MUST use explicit listen or post-success callbacks and MUST NOT start unbounded sync loops from Riverpod provider construction alone.

7 日 range 就绪或 items 变更 **必须** 触发小组件 sync；喂养 refresh 的 `firstPageOnlyCached` 早退 **不得** 单独阻止 sync；**不得** 在 provider 构造无门控自动 push。

#### Scenario: range 首次拉取完成

- **WHEN** 小组件冷启经 `ensureWidgetHistoryDepth` / range ensure 成功写入 ready items
- **THEN** 客户端 MUST 在合理延迟内调用 `scheduleHomeWidgetSync`（或等价）且 predict 行 MUST 反映 range 数据

#### Scenario: 历史变更后 range 重拉

- **WHEN** 本地历史 create/update/delete（含 WS）触发 range `scheduleInvalidation` 且重拉成功
- **THEN** 客户端 MUST 再次 schedule widget sync
- **AND** MUST NOT 仅推送喂养 home 分页快照替代 range 结果

#### Scenario: firstPageOnlyCached 仍触发 sync

- **WHEN** `homeHistoryNotifier.refreshFromRemote` 命中 `firstPageOnlyCached` 早退
- **THEN** 客户端 MUST 仍 schedule range 失效（若尚未 ready）与 widget sync
- **AND** MUST NOT 因首页第 1 页未变而跳过桌面更新 when range 可能落后

### Requirement: Widget prediction inputs SHALL include recall interval fallback

When the Flutter client builds home-widget predictions (native payload sync, in-app large preview, or settings widget preview), it MUST use the same real feeding history union and `recallIntervalsByRoot` map as the smart prediction page (`resolveWidgetPredictionInputs` or equivalent). Calls to `predictAllUpcoming` for these surfaces MUST pass `recallIntervalsByRoot` so sparse roots with a valid recall seed interval produce the same `nextAt = lastAt + interval` results as on-page cards. The client MUST NOT omit the recall interval map on in-app previews while native sync includes it.

构建桌面小组件预测（native sync、应用内大尺寸预览、设置页预览）时，客户端 MUST 使用与智能预测页相同的真喂养并集与 `recallIntervalsByRoot`；对这些表面的 `predictAllUpcoming` MUST 传入该 map，使稀疏根在有效回忆间隔下与页内卡一致。MUST NOT 在页内预览漏传间隔而仅在 native sync 携带。

#### Scenario: 大尺寸预览带间隔旁路

- **WHEN** 某根真样本不足但存在有效回忆种子间隔与真 `lastAt`，且用户打开桌面小组件展示页大尺寸预览
- **THEN** 预览 MUST 展示与预测页一致的可预测 hero/行（同源公式）
- **AND** MUST NOT 仅因漏传 `recallIntervalsByRoot` 显示无预测

#### Scenario: 设置页预览同源

- **WHEN** 用户在设置页查看小组件预览且存在回忆间隔旁路可预测事件
- **THEN** 预览预测 MUST 与 `resolveWidgetPredictionInputs` 语义一致
- **AND** MUST NOT 仅用无种子的 home 分页历史推演

### Requirement: Recall seed writes SHALL schedule home widget sync

After a successful `PredictionRecallSeed` upsert or clear of seed root ids, the client MUST schedule a home-widget sync (`scheduleHomeWidgetSync` or equivalent) so the native widget payload reflects the updated recall interval fallback without requiring an unrelated history edit. Manual「刷新小组件数据」MUST remain able to rebuild the same aligned payload.

成功 upsert 或清除回忆种子后，客户端 MUST 调度桌面小组件 sync，使 native payload 反映更新后的间隔旁路，不得仅依赖无关历史改动才更新。手动「刷新小组件数据」MUST 仍能重建同一对齐 payload。

#### Scenario: 确认间隔后桌面可更新

- **WHEN** 用户在预测卡确认「大概多久一次」并成功 upsert 种子
- **THEN** 客户端 MUST 调度 home-widget sync
- **AND** 随后 native 小组件（或紧接的手动刷新）MUST 能展示该根基于 `lastAt + seed.interval` 的预测（在推演开启等既有门闸下）

### Requirement: Home widget MUST NOT display tip copy

Home-widget sync and native rendering MUST NOT present feeding tip / care-alert-derived tip text on medium or large widgets. Flutter MUST NOT populate a user-visible tip section in the widget payload for display, and MUST NOT call care-alert daily fetch for the purpose of deriving widget tip. Native tip sections MUST remain hidden when absent or empty. 桌面小组件 sync 与 native **不得** 展示 tip 文案；Flutter **不得** 为展示填充 tip，且 **不得** 为派生 tip 调用 care-alert daily；无 tip 时 native tip 区 **必须** 隐藏。

#### Scenario: sync 不推 tip

- **WHEN** 客户端执行桌面小组件同步且预测数据就绪
- **THEN** 推送的 payload MUST NOT 含有用于展示的非空 tip 文案
- **AND** MUST NOT 因此请求 care-alert daily

#### Scenario: native 隐藏 tip 区

- **WHEN** medium 或 large 小组件收到无 tip 或空 tip 的 payload
- **THEN** native MUST 隐藏 tip 区块（visibility gone 或等价）

### Requirement: Large widget recent candidates SHALL allow up to six in two rows

For the large home widget, the client SHALL include up to six recent-candidate rows in the payload (hero event still excluded from recent as today), and native large layout MUST render them as two horizontal rows of up to three slots each. Medium widgets MUST remain capped at three recent slots and MUST NOT gain a second row from this change. 大尺寸小组件 payload **必须** 最多含 6 条 recent（仍排除 hero）；native large **必须** 两行×最多三槽渲染；medium **必须** 仍最多 3 且不加第二行。

#### Scenario: large 两行六槽

- **WHEN** large 小组件 payload 含 6 条 recent（已排除 hero）
- **THEN** native MUST 展示两行，每行最多 3 个候选槽
- **AND** 六个候选 MUST 均可绑定展示（在数据充足时）

#### Scenario: large 不足六条

- **WHEN** recent 仅有 4 条
- **THEN** native MUST 展示已有条目并隐藏空余槽位
- **AND** MUST NOT 伪造占位事件

#### Scenario: medium 仍为三

- **WHEN** medium 小组件刷新
- **THEN** recent 展示上限 MUST 仍为 3
- **AND** MUST NOT 出现第二行 recent 槽

### Requirement: Foreground widget sync SHALL persist a prediction result snapshot for background skip

When the client successfully pushes a ready home-widget payload from the foreground sync path (after computing predictions with the same inputs as the smart prediction page), the client MUST also persist a prediction-result snapshot that is readable from the home_widget background interactivity isolate. The snapshot MUST contain an ordered list of prediction rows sufficient to rebuild hero and `recentLast` for the large layout budget (at least six subsequent-attention slots plus a hero candidate). On logout or when pushing an empty widget payload for the signed-out user, the client MUST clear or replace the snapshot so a previous user’s predictions are not reused.

当前台成功推送 ready 小组件 payload 时，客户端 **必须** 额外持久化一份后台交互 isolate 可读的预测结果快照；快照 **必须** 含足以重建 large 预算（hero + 至少 6 条后续留意）的有序预测行。登出或推送未登录 empty payload 时 **必须** 清除或覆盖快照。

#### Scenario: sync ready 后写出快照

- **WHEN** 已登录用户完成一次前台 `scheduleHomeWidgetSync`（或等价）且 payload `state` 为 `ready` 并成功 `pushHomeWidgetPayload`
- **THEN** 客户端 MUST 写入非空预测结果快照（含有序 `eventId` 与重建所需时间字段）
- **AND** 该快照 MUST 可被随后的后台 skip 回调读取（无需 Riverpod）

#### Scenario: 登出清除快照

- **WHEN** 用户登出并写入 empty 小组件 payload
- **THEN** 预测结果快照 MUST 被清除或替换为空，不得继续提供上一用户的预测行
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-history-compact-timeline -->

### Requirement: 紧凑时间轴行布局

The client SHALL render each history row as a compact timeline tile with a left dot column, event logo, time label, event name, and optional trailing text, within a fixed row height suitable for dense lists. 主页历史 **必须** 以固定行高的紧凑时间轴行展示：左侧圆点列、事件 logo、时间、事件名与可选尾注；行高与现有 `HomeHistoryTimelineTile` 一致。

#### Scenario: 行高与圆点列

- **WHEN** 渲染历史行
- **THEN** 圆点列宽度与中心位置 MUST 与同日块内渐变连线绘制共用同一组布局常量，以保证对齐

#### Scenario: 日块内多条记录

- **WHEN** 同一日历日卡片内有多条记录
- **THEN** 除各行圆点外，MUST 满足 `home-history-day-timeline-links` 中相邻圆点渐变连线的要求

---
---
---
---
---
---
---
---
---
---
---
---
---

### Requirement: 记录行时间列仅显示时分

The system MUST show only `HH:mm` in the home history timeline row time column; day-relative text MUST NOT appear in that column. The clock instant for that column SHALL be the record’s **start** instant (same missing-start fallback as the home day key, e.g. `createdAt`), and MUST NOT use a finished timing record’s `endTime` solely for this column. 主页历史**记录行**左侧时间列必须仅显示 **24 小时制 `HH:mm`**（如 `20:00`）；**不得**在该列出现 `昨天`、`3月5日` 等与日期合并的文案；该列时刻 MUST 取开始时刻（与日键同源），已结束计时 MUST NOT 因结束时刻而改写左列钟点。

#### Scenario: 昨天记录

- **WHEN** 某条记录按开始时刻属于昨天且开始时分为 20:00
- **THEN** 日期分块行必须显示「昨天」（或等价日标签），且该记录行时间列必须显示 `20:00` 而非 `昨天20:00`

#### Scenario: 已结束计时左列用开始时刻

- **WHEN** 一条 `eventNumber == 0` 且已设置 `endTime` 的记录，`startTime` 本地为 `22:10`、`endTime` 本地为次日 `07:05`
- **THEN** 该行左列 MUST 显示 `22:10`，MUST NOT 显示 `07:05`

### Requirement: 左列钟点与 display instant 解耦

The home timeline left-column clock instant SHALL be resolved independently from `historyHomeDisplayInstant`. Changing the left-column clock MUST NOT by itself change relative-ago anchoring or within-day sort keys that continue to use `historyHomeDisplayInstant`. 左列时钟 MUST 与 `historyHomeDisplayInstant` 解耦；仅改左列 MUST NOT 连带改变仍依赖 display instant 的相对 ago 与日内排序语义。

#### Scenario: 实现拆分

- **WHEN** 客户端渲染主页历史时间轴行
- **THEN** `timeLabel` MUST 来自开始时刻 helper（或与日键等价），且 `historyHomeDisplayInstant` MUST 仍可供 ago / 排序使用且对已结束计时保持 end 语义
---
---
---
---
---
---

<!-- migrated-from: home-history-date-sections -->

### Requirement: 按本地自然日分块展示

The home history list SHALL group records by local calendar day keyed by each record’s **`startTime`** (falling back with the same missing-start rules already used for start display, e.g. `createdAt`), and SHALL render a dedicated day section label row before each day's records (in scroll order appropriate for newest-at-bottom). 主页历史列表必须按**本地自然日**分组；**日分块键 MUST 为记录 `startTime` 所在本地自然日**（`startTime` 缺失时用既有开始时刻回退，不得用已结束计时的 `endTime` 作为分组日键）。每个自然日必须先展示**日期分块行**（如 `今天`、`昨天`、`3月5日`），再展示该日下的记录行；整体仍须满足**时间上最新记录在面板底部**的排序语义。本 Requirement **仅**约束喂养主页历史分组；MUST NOT 改变预测算法或其它 surface 对 `historyHomeDisplayInstant` / end 分桶的既有语义。

#### Scenario: 跨天记录

- **WHEN** 列表同时包含今天与昨天的记录（按 start 日键）
- **THEN** 用户必须能看到独立的「今天」「昨天」日期行，且各自下方仅显示属于该日的记录

#### Scenario: 最新仍在底部

- **WHEN** 主页完成加载且存在多条记录
- **THEN** 全局时间最新的一条记录必须仍锚定在历史区靠近主输入区的一侧（底部）

#### Scenario: 跨午夜已结束计时归开始日

- **WHEN** 一条 `eventNumber == 0` 且已设置 `endTime` 的记录，`startTime` 落在本地昨天、`endTime` 落在本地今天
- **THEN** 该记录 MUST 出现在「昨天」日块下，MUST NOT 仅因 end 在今天而分到「今天」

### Requirement: 记录行时间列仅显示时分 (variant 2)

The system MUST show only `HH:mm` in the home history timeline row time column; day-relative text MUST NOT appear in that column. 主页历史**记录行**左侧时间列必须仅显示 **24 小时制 `HH:mm`**（如 `20:00`）；**不得**在该列出现 `昨天`、`3月5日` 等与日期合并的文案。

#### Scenario: 昨天记录

- **WHEN** 某条记录属于昨天且展示时刻为 20:00
- **THEN** 日期分块行必须显示「昨天」（或等价日标签），且该记录行时间列必须显示 `20:00` 而非 `昨天20:00`

### Requirement: 日期行吸顶

The system SHALL pin the current day section header (day label and, when present, that day’s per-day summary chips) at the top edge of the history scroll viewport while the user scrolls within that day’s records, and the pinned header height SHALL follow the content height of that header. 用户在历史区内滚动时，当前可见日期区块的**日期分块头**（日期文案；若该日有按日汇总 chip 则含 chip）必须**吸顶**固定在历史列表可视区域上沿，直至滚入下一日期区块并由下一日头接替；吸顶高度 MUST 随该日头内容高度变化（见 `home-per-day-summary-sticky`），MUST NOT 在有多行 chip 时用旧固定单行日期高度裁切。

#### Scenario: 向上滚动查看昨天

- **WHEN** 用户从底部向上滚动，使昨天区块的记录进入可视区
- **THEN** 「昨天」（或对应日标签）必须吸顶显示，且其下记录行时间列仍为 `HH:mm`

#### Scenario: 昨天有汇总 chip 时吸顶含 chip

- **WHEN** 昨天分块吸顶且该日有有效汇总 chip
- **THEN** 吸顶区域 MUST 同时可见昨天日期文案与该日 chip（高度足以容纳）

### Requirement: 日期标签文案规则

Day section labels SHALL follow the same calendar-day semantics as the existing home history instant formatter for the date portion. 日期分块行文案必须遵循与现有主页时间展示一致的本地自然日规则：`今天`、`昨天`、同年 `M月D日`、跨年 `Y年M月D日`；不得包含时分。

#### Scenario: 今日区块

- **WHEN** 记录属于当前本地自然日
- **THEN** 日期分块行必须显示「今天」

---
---
---
---
---
---
---
---
---
---
---
---
---

### Requirement: 跨夜记录左列 MUST 与 start 日键一致

When a finished timing record’s `startTime` and `endTime` fall on different local calendar days, the day section that contains the row SHALL remain keyed by `startTime`, and the row’s left-column `HH:mm` SHALL display the start time-of-day on that same start day. 跨夜已结束计时 MUST 仍按 `startTime` 归日；该行左列 `HH:mm` MUST 为开始时分，与该日块一致，MUST NOT 因 `endTime` 落在次日而把左列改成结束时分。

#### Scenario: 昨夜入睡今早醒来

- **WHEN** `eventNumber == 0` 且已结束，`startTime` 本地昨天 22:10，`endTime` 本地今天 07:05
- **THEN** 该记录 MUST 出现在「昨天」（或对应）日块下，且左列 MUST 为 `22:10`
---
---
---
---
---
---

<!-- migrated-from: home-history-day-card-padding -->

### Requirement: 日历日记录卡片内边距

The client SHALL apply uniform inner padding between each calendar-day history card background and its timeline record rows. 每个按本地自然日分组的**记录卡片背景**（圆角色块）内部 MUST 在记录行与卡片边缘之间保留**统一内边距**（水平与竖直均须留白），不得让时间轴行紧贴卡片圆角内缘。

#### Scenario: 卡片内容与边缘留白

- **WHEN** 用户查看包含至少一条记录的某日历史卡片
- **THEN** 该卡片内所有记录行（含圆点列）MUST 整体相对卡片背景内缘缩进，且四向（或至少水平 + 上下）可见一致 padding

#### Scenario: 连线与行对齐

- **WHEN** 同一日卡片内存在两条及以上记录且绘制圆点连线
- **THEN** 内边距 MUST 同时作用于记录行与连线绘制层，MUST NOT 出现仅 pad 文字行而导致连线与圆点错位

#### Scenario: 不影响卡片间外边距

- **WHEN** 列表中存在相邻两个日历日卡片
- **THEN** 卡片之间的既有列表/外边距语义 MUST 保持不变；本需求仅增加**卡片内部** padding

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-history-day-timeline-links -->

### Requirement: 同一日期内相邻记录圆点连线

The client SHALL draw vertical connector segments between the timeline dots of consecutive history records within the same calendar-day card. 同一 `HomeHistoryDayGroup` 卡片内，**相邻**两条记录左侧圆点之间 **必须** 绘制竖向连线。

#### Scenario: 同一日多条记录

- **WHEN** 某日卡片内存在至少 2 条历史记录
- **THEN** 客户端 MUST 在每一对相邻记录圆点之间绘制一条竖向连线

#### Scenario: 同一日仅一条记录

- **WHEN** 某日卡片内仅有 1 条历史记录
- **THEN** 客户端 MUST NOT 绘制任何连线

#### Scenario: 跨日期不连线

- **WHEN** 两条记录分属不同日历日卡片
- **THEN** 客户端 MUST NOT 在它们之间绘制连线

### Requirement: 连线颜色为事件色渐变

The client SHALL render each connector with a vertical linear gradient from the upper (earlier-in-day) record's event color to the lower (later-in-day) record's event color. 每条连线 **必须** 自**上一条**（时间较早）事件品牌色渐变至**下一条**（时间较晚）事件品牌色；颜色来源与行内圆点一致（`resolveEventColor` / 事件 catalog）。

#### Scenario: 相邻异色事件

- **WHEN** 上一条与下一条事件品牌色不同
- **THEN** 连线 MUST 呈现自上一事件色至下一事件色的竖向渐变，而非单色

#### Scenario: 未知事件色

- **WHEN** 某条记录无法解析事件定义色
- **THEN** 连线 MUST 使用该记录圆点相同的 fallback 色参与渐变

### Requirement: 连线不干扰行交互与内容

The client MUST place connector painting behind row content and MUST NOT reduce the tappable area of history rows. 连线 **必须** 位于行内容后方绘制，**不得** 遮挡 logo、文字或削弱整行点击（含尾注「用时」区域）。

#### Scenario: 点击含连线的行

- **WHEN** 用户点击某日卡片内任意一行（含圆点列或右侧尾注）
- **THEN** 行为 MUST 与变更前一致（打开编辑 Sheet 等）

### Requirement: 连线与圆点对齐

The client SHALL align connector endpoints to the vertical centers of timeline dots using shared layout metrics with `HomeHistoryTimelineTile`. 连线端点 **必须** 与圆点中心竖向对齐，且 **不得** 穿过圆点实心区域（可在圆点边缘起止）。

#### Scenario: 多条记录视觉检查

- **WHEN** 用户查看同一日 3 条及以上记录
- **THEN** 连线 MUST 在相邻圆点之间连续、无明显水平或竖向错位

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-history-edit-sheet -->

### Requirement: 主页点击历史行弹出编辑 Sheet

The client SHALL open a modal bottom sheet on the home screen when the user taps a history record row, and MUST NOT navigate to a full-screen history detail route. Sheet **必须**在主页上下文中直接展示编辑控件（无独立预览模式）。

#### Scenario: 点击已落库记录

- **WHEN** 用户点击一条非 `pending:*` 的历史记录
- **THEN** 客户端 MUST 在主页底部弹出编辑 Sheet，且 MUST NOT 调用 `push('/history/:id')`

#### Scenario: 远程门禁未通过

- **WHEN** 用户点击历史行但 `_ensureRemoteGate` 等前置检查失败
- **THEN** 客户端 MUST 不打开 Sheet（与现网 `_openHistory` 门禁行为一致）

### Requirement: 按 eventNumber 展示可编辑字段

The client SHALL present editable fields according to `eventNumber` consistent with prior history detail rules: `0` → start/end (end clearable); `1` → end only; `>1` → end + usage wheel + remark. Event name MUST be read-only; remark MUST be editable (non-pending). For all non-pending records, the sheet MUST show the multimedia strip per `history-event-media`. The「同步广场」toggle MUST follow `history-event-square-sync` (including the temporary pause gate: when the gate is active, the toggle MUST NOT appear even with media).

事件名 MUST 只读；备注 MUST 可编辑（非 pending）。对全部非 pending 记录，Sheet MUST 展示多媒体横向条带；「同步广场」开关 MUST 遵循 `history-event-square-sync`（含暂停闸门：开启时有媒体也不得展示）。

#### Scenario: 多次计数类用量滚轮

- **WHEN** `eventNumber > 1` 且记录非 pending
- **THEN** Sheet MUST 展示与 `home_number_event_sheet` 相同的用量滚轮档位（5–500，步进 5），且 MUST NOT 使用自由文本整数输入作为主交互

#### Scenario: 暂停闸门下有媒体无同步开关

- **WHEN** 同步广场暂停闸门开启、记录非 pending 且已选媒体
- **THEN** Sheet MUST 仍展示媒体条带
- **AND** MUST NOT 展示「同步广场」开关

### Requirement: 计时中可在 Sheet 内停止

The client SHALL provide a stop action inside the edit sheet when `eventNumber == 0`, the record is actively timing (no valid end), and the record is not pending. 停止 MUST 调用与列表行停止等价的 update（写入 `endTime=now`），成功 MUST 更新本地列表并关闭 Sheet。

#### Scenario: Sheet 内停止计时

- **WHEN** 用户在计时中记录的 Sheet 内点击停止且网关成功
- **THEN** 客户端 MUST 更新该行的结束时间、MUST 关闭 Sheet，且 MUST NOT 要求用户先保存其他字段

#### Scenario: pending 计时记录无停止

- **WHEN** 记录 id 为 `pending:*` 且为计时类
- **THEN** Sheet MUST NOT 提供停止按钮（只读态）

### Requirement: pending 乐观记录只读

The client MUST treat records with `pending:*` ids as read-only in the history edit sheet. 滚轮、备注输入、保存、删除、停止 MUST 均不可用；MAY 展示「同步中」类提示。

#### Scenario: 打开 pending 行

- **WHEN** 用户点击 `pending:*` 记录
- **THEN** Sheet MAY 打开以展示当前字段，但 MUST NOT 允许提交 update/delete/stop

### Requirement: Sheet 内删除当前事件

The client SHALL provide delete for non-pending records in the sheet with confirmation, calling the gateway delete API; on success MUST remove the record from local history state and close the sheet.

#### Scenario: 确认删除成功

- **WHEN** 用户确认删除且网关成功
- **THEN** 客户端 MUST 从 `homeHistoryProvider` 移除该 id 并关闭 Sheet

#### Scenario: 取消删除

- **WHEN** 用户在确认对话框选择取消
- **THEN** 客户端 MUST NOT 发起删除请求

### Requirement: 保存校验与本地状态同步

The client SHALL validate edits before save (e.g. end before start, usage required, image count ≤9, image/video mutual exclusion) consistent with prior history detail behavior; on successful update MUST upsert local list state without requiring a full history reload. Save MUST also execute square-sync or local-media side effects per `history-event-square-sync` and `event-media-local-cache`.

保存前 MUST 校验结束早于开始、用量必填、图片≤9、图视互斥等；update 成功后 MUST `replaceRecord` 并关闭 Sheet。保存 MUST  additionally 执行同步广场或本地媒体副作用（见 `history-event-square-sync`、`event-media-local-cache`）。

#### Scenario: 结束早于开始

- **WHEN** `eventNumber == 0` 且结束时间早于开始时间并点击保存
- **THEN** 客户端 MUST 展示错误 Toast 且 MUST NOT 调用 update

#### Scenario: 保存成功

- **WHEN** 校验通过且 update 成功
- **THEN** 客户端 MUST `replaceRecord` 更新本地列表并关闭 Sheet

#### Scenario: 保存含同步发帖

- **WHEN** 校验通过、同步开启、`sub≠0`、含媒体且 update 成功
- **THEN** 客户端 MUST 在关闭 Sheet 前或之后完成 UCG create/update，并将 `postId` 合并进本地记录

### Requirement: 移除全屏历史详情页

The client MUST remove `HistoryDetailScreen` and the `/history/:recordId` route; no code path SHALL depend on the full-screen history detail for edit/preview/delete.

#### Scenario: 路由不可用

- **WHEN** 用户尝试访问 `/history/:recordId` 深链
- **THEN** 应用 MUST NOT 渲染历史详情全屏页（路由已删除或重定向至 home）

---

### Requirement: 事件名与备注可编辑

The client SHALL allow editing **remark** (`remark`) on the history edit sheet. When local quick-tag cache exists for the record's eventId, the client SHALL show remark quick-select tags below the remark field per capability **event-remark-quick-tags**. On successful save with a non-empty remark, the client SHALL update the per-eventId remark cache.

历史编辑 Sheet MUST 允许编辑备注；当该 eventId 有本地缓存时 MUST 在备注框下方展示快捷标签；保存成功且 remark 非空时 MUST 更新缓存。

#### Scenario: 编辑页展示快捷标签

- **WHEN** 用户打开历史编辑 Sheet 且该记录 eventId 有本地备注缓存
- **THEN** 备注输入框下方 MUST 展示快捷标签，点击 MUST 替换输入框全文

#### Scenario: 编辑保存更新缓存

- **WHEN** 用户保存编辑且 remark 去空白后非空
- **THEN** 客户端 MUST 更新该 eventId 的备注缓存

### Requirement: 保存栏布局 MUST 容纳同步开关

The save action row SHALL place the square-sync toggle immediately left of the save button, vertically centered, with label below the switch, **when** the square-sync pause gate is inactive and media is present (per `history-event-square-sync`). When the pause gate is active, the row MUST NOT include the square-sync toggle and MUST still provide the save button.

暂停闸门关闭且有媒体时，保存操作行 MUST 在保存按钮左侧、垂直居中放置「同步广场」开关；暂停闸门开启时 MUST NOT 包含该开关，仍 MUST 提供保存按钮。

#### Scenario: 暂停期仅保存按钮

- **WHEN** 同步广场暂停闸门开启且用户打开可保存的编辑 Sheet
- **THEN** 底部操作区 MUST NOT 出现「同步广场」开关
- **AND** MUST 仍提供保存按钮

#### Scenario: 闸门关闭且有媒体时保存栏含开关

- **WHEN** 暂停闸门关闭、记录非 pending 且已选媒体
- **THEN** 底部操作区 MUST 从左到右呈现「同步广场」开关（含下方标签）与保存按钮

### Requirement: 滚轮日期与时分可编辑

The client SHALL use Cupertino-style wheel pickers for editable date and time fields in the history edit flow (unified event record sheet, edit intent). Calendar day and time-of-day MUST be editable separately for each displayed instant (start and/or end per `eventNumber`). Date and time MUST be presented via the centered segmented time line (`{日}·{时}` / range with `~` / `进行中`) without「开始时间」/「结束时间」labels beside the controls; tapping day opens the date wheel sheet and tapping time (or「进行中」) opens the hour/minute wheel sheet. The selectable date range MUST be from the baby's birth date through today inclusive. For `eventNumber == 0`, when the user changes the start calendar day and an end time is set, if the new start day is after the end day, the client MUST set the end day to the start day while preserving the end's time-of-day; when the user changes the start time-of-day and the new start instant is after the end instant, the client MUST set the end to the new start instant. The edit sheet title MUST be the event display name only (MUST NOT use an `编辑·` prefix). The client MUST NOT provide a「清除结束时间」control; an unset end remains only until the user sets an end or deletes the record. Saved `startTime` / `endTime` MUST remain Unix second timestamps. Non-quantity create flows (`time`/`one` instant add) MUST remain without this sheet; number create MUST use the unified sheet with cross-day time (see `event-record-sheet` / `home-number-event-glass-sheet`).

历史编辑（统一 Sheet · edit）必须用居中分段时间行分别编辑自然日与时分；不得再并排「标签+两格」作为唯一样式；标题必须仅为事件名（不得「编辑·」前缀）；不得提供清除结束。日期范围仍为生日→今日；`eventNumber==0` 的开始/结束对齐规则保持。非量新建仍可不经此 Sheet；number 新建走统一 Sheet 跨日时间。

#### Scenario: eventNumber 为 0 修改开始日期

- **WHEN** 用户打开非 pending 的 `eventNumber == 0` 记录，点击开始侧日段并选择新自然日后保存
- **THEN** 提交的 `startTime` MUST 为「新自然日 + 当前编辑时分」的 Unix 秒，且界面 MUST 以居中分段时间行展示

#### Scenario: eventNumber 为 0 跨天开始与结束

- **WHEN** 用户将开始日期设为昨天、结束日期设为今天且结束时刻晚于开始时刻，并保存
- **THEN** 客户端 MUST 接受并分别提交对应的 `startTime` 与 `endTime` Unix 秒

#### Scenario: eventNumber 为 0 开始日晚于结束日仅对齐日期

- **WHEN** 用户在 `eventNumber == 0` 编辑中修改开始**日期**，且已设置结束时间，且新开始自然日晚于当前结束自然日
- **THEN** 客户端 MUST 将结束的日历日同步为开始日，且 MUST 保留结束的时/分不变

#### Scenario: eventNumber 为 0 开始时刻晚于结束时刻对齐时间

- **WHEN** 用户在 `eventNumber == 0` 编辑中修改开始**时分**，且已设置结束时间，且新开始时刻整体晚于当前结束时刻
- **THEN** 客户端 MUST 将结束时刻同步为新开始时刻

#### Scenario: eventNumber 为 1 修改结束日期

- **WHEN** 用户仅修改结束侧日期或时分并保存
- **THEN** 客户端 MUST 按现网规则将 `startTime` 与 `endTime` 同步为同一时刻的 Unix 秒，且 MUST NOT 展示可编辑的独立「仅开始」行（单点时间行即可）

#### Scenario: eventNumber 大于 1 修改结束日期

- **WHEN** 用户修改结束侧日期并保存
- **THEN** 提交的结束时刻 Unix 秒 MUST 反映新自然日与原编辑时分，且用量滚轮与备注行为 MUST 不变

#### Scenario: 日期超出可选范围

- **WHEN** 用户在日期滚轮 Sheet 中操作
- **THEN** 客户端 MUST NOT 允许选择早于宝宝生日或晚于今天的自然日

#### Scenario: pending 记录只读

- **WHEN** 用户打开 `pending:*` 记录
- **THEN** 日期与时间控件 MUST 不可编辑（与现网只读一致）

#### Scenario: 无清除结束

- **WHEN** 用户打开 `eventNumber == 0` 且结束已设置的编辑 Sheet
- **THEN** MUST NOT 展示「清除结束时间」或等价一键清回进行中的控件

### Requirement: History edit sheet SHALL restore square-sync toggle when sync gate is enabled

When `kHistorySquareSyncEnabled` is true, the home history edit sheet MUST follow `history-event-square-sync` visibility and save rules for「同步广场」(show toggle only with media; persist preference; allow UCG side effects when ON). When the gate was previously paused, the sheet MUST NOT keep forcing the pause-era hidden toggle / sync-OFF behavior.

当 `kHistorySquareSyncEnabled` 为 true 时，历史编辑 Sheet **必须** 恢复「同步广场」开关与同步开启时的 UCG 副作用，**不得** 继续沿用暂停期强制隐藏/强制关闭。

#### Scenario: 翻回后有媒体显示开关

- **WHEN** 同步闸门已翻回且编辑记录已选媒体
- **THEN** Sheet MUST 展示「同步广场」开关
---
---
---
---

### Requirement: Edit sheet MUST accept seed record when absent from home list

When opening `showHomeHistoryEditSheet` with a `HistoryRecord`, the client MUST resolve the editable row as follows: if `homeHistoryProvider` contains that id, use the list row; otherwise, if the caller-supplied seed record’s id matches, use the seed to populate the sheet. The client MUST NOT toast「记录不存在」and dismiss solely because the id is missing from the near-window home list when a matching seed is provided. If the id is missing from home and no matching seed is available, the client MUST show an error affordance and MUST NOT leave an empty editable sheet open. 打开编辑 sheet 时：近窗有 id MUST 用列表行；无 id 但有匹配种子 MUST 用种子起表；不得仅因近窗缺失且已有种子而「记录不存在」并关闭；无列表且无种子 MUST 错误提示且不得空开可编辑 sheet。

#### Scenario: Seed opens outside home window

- **WHEN** 调用方传入 id=X 的种子 HistoryRecord，且 `homeHistoryProvider` 无 X
- **THEN** 编辑 Sheet MUST 以该种子字段展示并可编辑
- **AND** MUST NOT 仅因此弹出「记录不存在」并关闭

#### Scenario: Home list wins over seed

- **WHEN** `homeHistoryProvider` 含 id=X，且调用方同时传入种子 X
- **THEN** Sheet MUST 以列表中的记录为准起表

#### Scenario: No home and no seed still fails

- **WHEN** 打开编辑时 home 无该 id 且无匹配种子
- **THEN** 客户端 MUST 错误提示并 MUST NOT 保持空可编辑 Sheet

### Requirement: Seed-path save or delete MUST rely on API without forcing home insert

When the user saves or deletes a record that was opened via seed and is not present in `homeHistoryProvider`, the client MUST still call the existing update/delete APIs. On success the client MUST close the sheet. The client MUST NOT require inserting that record into the near-window home list for the operation to succeed; local replace/remove MAY be a no-op when the id is absent. 经种子打开且近窗无该 id 时，保存/删除 MUST 仍走既有 API；成功 MUST 关 sheet；MUST NOT 为成功而强制 insert 近窗；本地 replace/remove 在无 id 时 MAY noop。

#### Scenario: Save outside home succeeds via API

- **WHEN** 用户保存种子路径且近窗无该 id 的记录，且 update API 成功
- **THEN** 客户端 MUST 关闭 Sheet
- **AND** MUST NOT 因近窗无 id 而视为保存失败
- **AND** MUST NOT 仅为同步而强制将该条 insert 进 home 近窗

#### Scenario: Delete outside home succeeds via API

- **WHEN** 用户确认删除种子路径且近窗无该 id 的记录，且 delete API 成功
- **THEN** 客户端 MUST 关闭 Sheet
- **AND** MUST NOT 因近窗无 id 而视为删除失败
---
---
---
---
---

<!-- migrated-from: home-history-edit-sheet-glass-visual -->

### Requirement: 玻璃拟态编辑卡片容器

The client SHALL present the home history edit sheet content inside a glassmorphism-style panel with background blur, semi-transparent fill, rounded corners, and a subtle luminous border, with fill/border/default label colors taken from theme semantic modal/sheet atoms (not hard-coded single hex boards). 编辑 Sheet 主体 MUST 使用**磨砂玻璃**效果（背景模糊 + 半透明填充 + 圆角 + 微光描边），与参考稿一致的卡片式弹层，而非默认 Material 纯色 bottom sheet 面板；面板底、描边与默认文案色 MUST 来自主题语义 `modal*`/`sheet*` 原子（或等价 token），**不得**写死单一深色/浅色 hex 作为唯一底板或唯一正文色；事件 accent MAY 仅参与渐变强调。

#### Scenario: 打开编辑 Sheet

- **WHEN** 用户点击一条可编辑历史记录
- **THEN** 客户端 MUST 在半透明遮罩上展示玻璃质感圆角卡片容器，且卡片内承载全部编辑控件

#### Scenario: 明暗主题

- **WHEN** 用户切换 shell 明暗主题后打开编辑 Sheet
- **THEN** 玻璃容器与文字 MUST 仍保持可读对比度，且继续使用主题语义色（非写死单一 hex）

#### Scenario: 夜空下编辑玻璃跟 modal 原子

- **WHEN** 夜空或其它暗壳主题下打开历史编辑玻璃 Sheet
- **THEN** 面板填充与默认前景 MUST 来自 `sheet*`/`modal*` 语义原子
- **AND** MUST NOT 依赖与当前主题无关的固定 `#1A2428` / `#F3F5F7` 等硬编码作为唯一方案

### Requirement: 居中 Logo 与标题头部

The client SHALL display a top-centered event logo and event name title below it, with a close control in the top-right corner. 头部 MUST：**居中**展示事件 Logo 与大号事件名；**右上角** MUST 提供关闭（×）控件，点击 MUST 触发与返回等价的关闭流程（含未保存确认）。

#### Scenario: 关闭按钮

- **WHEN** 用户点击右上角关闭
- **THEN** 客户端 MUST 执行与系统返回一致的 dismiss 逻辑（含脏表单确认）

### Requirement: 玻璃质感时间输入条

The client SHALL render editable time fields as labeled glass-style rows showing large `HH:mm` text and a trailing pencil/edit icon. 「开始时间」「结束时间」等标签 MUST 位于输入条**上方**；输入条 MUST 为玻璃边框样式，左侧（或中部）展示大号 **`HH:mm`**，右侧 MUST 展示**铅笔/编辑**图标；点击整条 MUST 仍打开现有 Cupertino 时分滚轮子 Sheet。

#### Scenario: 点击时间条

- **WHEN** 用户点击开始或结束时间玻璃条且字段可编辑
- **THEN** 客户端 MUST 打开时分滚轮选择器，且 MUST NOT 提供日历日修改

### Requirement: 底栏取消与保存布局

The client SHALL place **Cancel** as plain text on the bottom-left and **Save** as a solid primary pill button on the bottom-right of the edit sheet. 底栏 MUST 为**取消**（左，文本按钮）与**保存**（右，实心圆角 pill）；保存 MUST 触发既有校验与 update 流程。

#### Scenario: 点击取消

- **WHEN** 用户点击取消且无未保存变更
- **THEN** Sheet MUST 关闭

#### Scenario: 点击保存

- **WHEN** 用户点击保存且校验通过
- **THEN** 客户端 MUST 按现有规则提交 update 并关闭 Sheet

### Requirement: 次要操作不抢占主 CTA

The client MUST style destructive or secondary actions (delete, stop timing) so they do not replace the cancel/save bottom bar layout. **删除**、**停止计时**等次要操作 MUST 使用次级样式（如文本按钮或描边按钮），且 MUST NOT 占据底栏「保存」pill 的位置。

#### Scenario: 可删除记录

- **WHEN** 非 pending 记录打开编辑 Sheet
- **THEN** 用户 MUST 仍能找到删除入口，且底栏 MUST 保留取消/保存左右布局

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-history-pagination -->

### Requirement: 主页历史分页大小

The client SHALL use **`pageSize=20`** for all home history list HTTP requests unless explicitly overridden by a future spec. 主页历史列表请求 MUST 使用 **`pageSize=20`**（含首次加载、刷新、加载更多）；MUST NOT 再默认使用 50。

#### Scenario: 首次进入主页

- **WHEN** 已登录用户进入主页并触发历史列表 HTTP 拉取
- **THEN** Query MUST 包含 `page=1` 与 `pageSize=20`

#### Scenario: 加载更多

- **WHEN** 客户端请求历史第 2 页及之后
- **THEN** Query MUST 包含对应 `page` 与 `pageSize=20`

### Requirement: 较旧方向加载更多

The client SHALL load additional history pages when the user refreshes or scrolls toward the **older** end of the home history list (top of scroll content when newest is anchored at bottom), and SHALL merge older records into the displayed ascending list. After a successful load-more merge, the viewport SHALL remain toward the older end so the newly prepended records stay visible; the client MUST NOT apply a post-merge scroll compensation that snaps the viewport back to the pre-load-more anchor (e.g. `jumpTo(savedPixels + ΔmaxScrollExtent)`). 当用户在历史区向**更旧**方向交互（列表顶部/下拉刷新触顶）且服务端仍有更早数据时，客户端 MUST 请求 **`page+1`**，并将返回记录按升序 **prepend** 到当前列表（按 `id` 去重）；MUST NOT 丢弃已展示条目。加载更多成功后，视口 MUST 留在更旧端以继续展示刚合并的记录；MUST NOT 在合并后再把滚动位置补偿拽回加载前的锚点（禁止「先露出新页、再跳回原位」的双跳）。

#### Scenario: 仍有更多时加载下一页并留在新页

- **WHEN** 已加载条数少于服务端 `total` 且用户在下拉刷新时列表已处于顶部（或等价触顶条件），且下一页合并成功
- **THEN** 客户端 MUST 请求下一页并合并更旧记录，且视口 MUST 留在更旧端使新合并记录可见，MUST NOT 再执行将视口弹回加载前位置的滚动补偿

#### Scenario: 无更多数据

- **WHEN** `page * pageSize >= total` 或等价 `hasMore == false`
- **THEN** 客户端 MUST NOT 再发起加载更多请求；下拉 MAY 回退为刷新第 1 页

#### Scenario: 加载失败

- **WHEN** 加载更多 HTTP 失败
- **THEN** 已展示列表 MUST 保持不变；MAY 展示轻量错误提示

### Requirement: 刷新最新一页

The client SHALL refresh page 1 on explicit pull-to-refresh when not loading more, **or** when the user completes a bottom upward-pull refresh per the bottom-pull requirement, replacing the in-memory snapshot with the newest page while preserving WebSocket merge rules for subsequent updates and preserving unflushed `pending:*` rows per existing merge rules. This **replace-with-page-1** behavior applies to those **explicit user gestures** (and any documented equivalent user-initiated newest-page refresh). It MUST NOT be the sole behavior used when App resume / `bootstrap` refreshes feeding history after older pages were already loaded; that path MUST follow the preserve-depth merge requirement below.

非「加载更多」的**顶部下拉**刷新，或符合「底部上拉刷新」条件的交互，MUST 重新拉取 **第 1 页**（20 条）并更新「最新一页」快照（保留 pending 合并与 WS 后续规则）。该**整表替换为最新一页**语义适用于上述**显式用户手势**；App resume / bootstrap 在已加载更深页后的刷新 MUST NOT 仅用本条整表替换，而 MUST 走下方「保留深度合并」要求。

#### Scenario: 下拉刷新非触顶加载更多

- **WHEN** 用户在列表**顶部**下拉刷新且不满足「触顶加载更多」条件，或已无更多页
- **THEN** 客户端 MUST 请求 `page=1&pageSize=20` 并刷新最新数据
- **AND** MAY 将内存快照替换为该最新一页（加 pending 合并规则）

#### Scenario: 底部上拉刷新最新

- **WHEN** 用户按「底部上拉 SHALL 刷新最新一页」完成有效上拉刷新
- **THEN** 客户端 MUST 请求 `page=1&pageSize=20` 并刷新最新数据
- **AND** 行为 MUST 与顶部非 loadMore 的 refresh 使用同一显式刷新实现（可整表替换最新一页）

### Requirement: 分页元数据

The client MUST parse `total`, `page`, and `pageSize` from the list API response to compute whether more pages exist. 客户端 MUST 解析响应中的 **`total`**（及 `page`/`pageSize`）以计算 **`hasMore`**；不得仅凭当前内存条数猜测是否还有下一页。

#### Scenario: 解析 total

- **WHEN** 列表 API 返回 `code=0` 且 `data.total` 为 120
- **THEN** 在 `pageSize=20` 下客户端 MUST 判定至少存在 6 页数据

---
---
---
---
---

### Requirement: 底部上拉 SHALL 刷新最新一页

When the user is near the **bottom** of the home history scroll view (newest records) and performs an upward pull gesture that exceeds a minimum threshold before release, the client MUST invoke the same refresh path as explicit pull-to-refresh for page 1 (`refreshFromRemote` / `GET /device/history/api/list?page=1&pageSize=20`). The bottom pull gesture MUST NOT trigger `loadMoreHistory`. The client MUST NOT refresh on bottom pull when the user is not near the bottom or when the accumulated pull distance is below the threshold. When the scroll position is **already pinned at the bottom** (`pixels >= maxScrollExtent`, including short lists where `maxScrollExtent == 0`), the client MUST still accumulate upward-pull distance and MUST allow the refresh to trigger on release; the client MUST NOT rely solely on scroll position deltas or platform overscroll bounce for this pinned-at-bottom case.

当用户处于主页历史列表**底部附近**（最新记录在底部）并上拉超过最小阈值后松手，客户端**必须**调用与「刷新最新一页」相同的路径（`refreshFromRemote`，请求 page=1）；**不得**触发 `loadMoreHistory`。未近底或上拉距离未达阈值时**不得**刷新。当滚动位置**已贴住列表底端**（`pixels >= maxScrollExtent`，含短列表 `maxScrollExtent == 0`）时，客户端**必须**仍能累积上拉距离并在松手时触发刷新；**不得**仅依赖滚动位移增量或平台 overscroll 弹性作为贴底时的唯一检测手段。

#### Scenario: 底部上拉超过阈值并松手

- **WHEN** 列表已滚动至底部附近且用户上拉累积距离达到实现定义的最小阈值（建议约 72 logical px）后松手
- **THEN** 客户端 MUST 请求 `page=1&pageSize=20` 并更新最新喂养记录
- **AND** 刷新完成后视口 SHOULD 锚定在最新记录（底端）

#### Scenario: 已贴底后继续上拉并松手

- **WHEN** 列表滚动位置已贴住底端（`pixels >= maxScrollExtent`）且用户继续上拉累积距离达到最小阈值后松手
- **THEN** 客户端 MUST 请求 `page=1&pageSize=20` 并更新最新喂养记录
- **AND** 上拉过程中 MUST 展示与近底上拉一致的 footer 提示（如「上拉刷新 / 松开刷新」）
- **AND** 行为 MUST 在 iOS 与 Android 上一致

#### Scenario: 上拉未达阈值

- **WHEN** 用户在底部附近上拉但未达到阈值即松手
- **THEN** 客户端 MUST NOT 发起 refresh HTTP 请求

#### Scenario: 非底部区域上拉

- **WHEN** 用户不在列表底部附近（未满足近底判定）时拖动
- **THEN** 客户端 MUST NOT 因该手势触发 refreshFromRemote

#### Scenario: 底部上拉不得加载更旧页

- **WHEN** 用户在底部附近完成上拉刷新
- **THEN** 客户端 MUST NOT 调用 `loadMoreHistory` 或请求 `page>1` 作为该手势的响应

#### Scenario: 刷新进行中忽略重复手势

- **WHEN** 底部 refresh 已在 in-flight 且用户再次上拉
- **THEN** 客户端 MUST NOT 并发发起第二次 page=1 请求（与现有 `_refreshFuture` 合并语义一致）

### Requirement: 下拉 refresh MUST NOT 重复列表内 loading

When the home history list refresh or load-more action is triggered by the user pull-down gesture via `RefreshIndicator` (including top pull that loads the next older page when `hasMore` is true), the client MUST NOT display an additional inline loading indicator inside the scroll content (such as a top sliver spinner) while the `RefreshIndicator` is already showing pull feedback. Initial load spinners outside the pull gesture and bottom upward-pull refresh footer are out of scope for this prohibition.

当用户通过 `RefreshIndicator` 下拉触发主页历史 refresh 或触顶 loadMore 时，客户端 **MUST NOT** 在滚动内容内再展示额外的 inline loading（如列表顶部 sliver 转圈）；首屏加载与底部上拉 refresh footer 不在此限。

#### Scenario: 触顶下拉 loadMore 无内层 spinner

- **WHEN** 用户于列表顶部下拉且 `hasMore == true` 触发 loadMore
- **THEN** 客户端 MUST 仅通过 `RefreshIndicator` 展示加载反馈
- **AND** MUST NOT 在列表 sliver 顶部渲染第二个 `CircularProgressIndicator`

#### Scenario: 顶部下拉 refresh 最新一页无内层 spinner

- **WHEN** 用户于列表顶部下拉且触发 `refreshFromRemote`（非 loadMore）
- **THEN** 客户端 MUST NOT 在列表内展示与下拉并行的顶部 loading sliver

#### Scenario: 底部上拉 refresh footer 不受影响

- **WHEN** 用户在列表底部完成上拉 refresh
- **THEN** 客户端 MAY 继续展示底部 pull footer（「上拉刷新 / 正在更新…」）
- **AND** 该 footer MUST NOT 被视为本 Requirement 所禁止的「下拉 refresh 重复 loading」
---
---
---

### Requirement: Widget history depth prefetch SHALL load older pages in background (variant 2)

When home-screen widget is first enabled and local history depth is insufficient for prediction, the client SHALL prefetch older history pages in the background using the same `loadMoreHistory` merge and persist path as UI pagination. Prefetch MUST stop when any of: cached history spans at least 30 local calendar days from oldest record to now, 15 pages loaded, or `hasMore == false`. On completion the client MUST set a persistent `widgetHistoryDepthReady` flag and refresh the widget payload.

小组件首次启用时 MUST 后台预拉历史直至满足 30 天 / 15 页 / 无更多之一，并 MUST 持久化 depth-ready 标记。

#### Scenario: 预拉至 30 天

- **WHEN** 本地最早记录距今已达 30 个自然日且预拉 in-flight
- **THEN** 客户端 MUST 停止继续请求更旧页
- **AND** MUST 标记 depth ready 并刷新小组件

#### Scenario: 与 UI loadMore 共用合并

- **WHEN** 用户触顶 loadMore 与 widget 预拉同时触发
- **THEN** 客户端 MUST single-flight 合并为一次分页请求序列
- **AND** MUST NOT 并行重复请求同一 page

#### Scenario: 预拉超时 fallback

- **WHEN** 预拉持续超过 30 秒仍未完成
- **THEN** 客户端 MUST 使用已有缓存尽力计算预测
- **AND** MUST 退出 loading 态
---
---
---

### Requirement: Resume or bootstrap home refresh SHALL merge page 1 without dropping loaded older pages

When home history remote refresh is triggered by App resume bundle or by `bootstrap` (including deviceNo-change bootstrap) and the in-memory (or just-hydrated) list already contains records beyond the newest page, the client MUST fetch page 1 and merge remote records by `id` into the existing ascending list, MUST retain local records whose ids are absent from that page-1 response (already-loaded older pages), MUST keep `highestPageLoaded` at least as large as before the merge when it was greater than 1, and MUST NOT set the in-memory list to page-1-only solely due to that refresh. Unflushed `pending:*` rows MUST remain subject to existing pending-merge rules. Explicit gesture newest-page refresh remains governed by「刷新最新一页」and MAY replace with page 1.

由 resume / bootstrap 触发的 home 远端刷新，在已有更深页时 MUST 合并 page 1 并保留不在 page 1 中的本地更旧记录，MUST NOT 仅因此收成 page1-only；`highestPageLoaded>1` 时 MUST 保持深度。显式手势刷新仍可整表替换。

#### Scenario: bootstrap 保留 loadMore 深度

- **WHEN** 内存已 `highestPageLoaded >= 2` 且含第 1 页以外记录
- **AND** `bootstrap`（或 resume 调用的等价刷新）成功拉取 page 1
- **THEN** 合并后列表 MUST 仍包含那些不在 page 1 响应中的更旧 id
- **AND** `highestPageLoaded` MUST NOT 被降为 1

#### Scenario: 仅有第 1 页时与今日等价

- **WHEN** 刷新前 `highestPageLoaded <= 1` 且无更深页记录
- **AND** resume/bootstrap 成功拉取 page 1
- **THEN** 结果 MUST 等价于以 page 1（加 pending 规则）更新最新快照
---
---
---
---
---
---
---

<!-- migrated-from: home-history-relative-ago-badge -->

### Requirement: 各事件最新记录下方相对时间标签

The client SHALL display a relative-time badge immediately below each history row that is the **newest occurrence of its event** within the **currently loaded home history list**, showing how long ago that row's display instant occurred, in the form **「{h}时{m}分前」**. 对列表中**每一种不同事件**（按事件键区分，见 `home-history-compact-timeline` 与实现中的 `historyRecordEventId` / 事件名回退），**展示时刻最新**且**非进行中计时**的一条记录 MUST 在其行下方显示该标签；同一事件的其他记录 MUST NOT 显示。**进行中计时**记录（`isActiveTimingRecord`：`eventNumber == 0` 且 `endTime` 未设置）MUST NOT 显示该标签，即使其为该事件在列表内的最新一条。同屏 MAY 同时显示**多条**标签（每种至少有一条符合展示条件的记录各一条）。

#### Scenario: 某事件在列表内最新一条展示标签

- **WHEN** 主页历史列表包含某事件键的至少一条记录，且其中记录 A 的 `historyHomeDisplayInstant` 不早于同键任何其他记录，且 A **非**进行中计时（`!isActiveTimingRecord(A)`）
- **THEN** 记录 A 所在行下方 MUST 显示相对时间标签，文案格式为「数字时+数字分+前」（例如 `2时15分前`）

#### Scenario: 同事件较早记录无标签

- **WHEN** 某事件键在列表中存在多条记录，且记录 B 的展示时刻早于该键在列表内的最新记录
- **THEN** 记录 B 所在行下方 MUST NOT 显示相对时间标签

#### Scenario: 多种事件各有一条标签

- **WHEN** 列表同时包含事件键 X 与事件键 Y 的记录，且各自在列表内均有唯一最新展示时刻记录
- **THEN** X 的最新行与 Y 的最新行下方 MUST 各显示一条相对时间标签（共两条），且 MUST NOT 仅因全局 `fromBottom == 0` 而只显示其中一条

#### Scenario: 展示时刻相同时保留列表中更靠底部的一条

- **WHEN** 同一事件键两条记录的 `historyHomeDisplayInstant` 相等
- **THEN** MUST 仅在与列表底部更近（更新）的那条行下方显示标签

#### Scenario: 进行中计时不展示标签

- **WHEN** 某条记录满足 `isActiveTimingRecord`（`eventNumber == 0` 且 `endTime` 未设置），且该条为该事件键在列表内展示时刻最新的一条
- **THEN** 该行下方 MUST NOT 显示相对时间标签

#### Scenario: 进行中计时不回退到较早记录

- **WHEN** 某事件键在列表内最新一条为进行中计时，且存在同键更早的已结束记录
- **THEN** 该事件键 MUST NOT 在任何行下方显示相对时间标签（MUST NOT 将 badge 展示于较早记录）

### Requirement: 相对时间标签主题样式

The client MUST style the relative-time badge with **theme primary** background and **same-row event accent** text. 背景色 MUST 为 `ColorScheme.primary`，不透明度 **0.3**；文字色 MUST 为该行 `resolveEventColor`（无品牌色时回退 primary）向红色方向偏移后的衍生色；字号 MUST 小于同行事件名字号。标签 MUST NOT 再使用 `AppVisualTokens.onShell` 作为背景或文字的主色源。

#### Scenario: 背景随主题 primary

- **WHEN** 某行下方展示相对时间标签
- **THEN** 标签背景 MUST 为 `ColorScheme.primary` alpha **0.3**，且 MUST NOT 使用 event accent 作为背景色

#### Scenario: 文字随事件 accent

- **WHEN** 某行下方展示相对时间标签，且该行关联事件具有有效品牌色
- **THEN** 标签文字 MUST 为该品牌色偏红衍生色，且 MUST NOT 使用 shell 前景中性色作为主色

#### Scenario: 无品牌色时文字回退 primary

- **WHEN** 展示标签的行关联事件无有效 `parsedColor`
- **THEN** 文字衍生 MUST 基于 `ColorScheme.primary` 偏红；背景仍 MUST 为主题 primary alpha 0.3

#### Scenario: 切换主题后背景随主题

- **WHEN** 用户切换 shell 主题
- **THEN** 标签背景 MUST 随新主题的 `ColorScheme.primary` 更新

#### Scenario: 字号与布局不变

- **WHEN** 仅更新标签配色
- **THEN** 标签字号 MUST 仍小于同行事件名，圆角、内边距与行下槽位高度 MUST 与变更前一致

### Requirement: 相对时间定期刷新

The client SHALL refresh every visible relative-time badge at least once per minute while those rows are shown, so the「分前」文案 stays approximately correct. 所有带标签的行 MUST 至少每分钟随当前时间更新文案（可与进行中计时 tick 共用调度）。

#### Scenario: 超过一分钟

- **WHEN** 用户停留在主页且某条带标签记录的展示时刻不变
- **THEN** 至少在一分钟后该标签文案 MUST 更新以反映新的时间差

---
---
---
---
---
---
---
---
---
---
---
---
---

### Requirement: 相对时间标签锚 MUST 保持 historyHomeDisplayInstant

The relative-time badge (「{h}时{m}分前」) and the per-event「newest row」selection SHALL continue to use `historyHomeDisplayInstant` (finished `eventNumber == 0` timing remains the **end** instant). The client MUST NOT re-anchor that badge or selection to the left-column start clock alone. 相对时间标签与「各事件最新行」选取 MUST 继续使用 `historyHomeDisplayInstant`（已结束计时仍为结束时刻）；MUST NOT 仅因左列改为开始时刻而把 ago 改锚到 start。

#### Scenario: 长睡醒后 ago 相对结束

- **WHEN** 一条已结束计时 `startTime` 约 9 小时前、`endTime` 约 3 分钟前，且该行按 `historyHomeDisplayInstant` 为该事件键在列表内最新且非进行中
- **THEN** 该行下方相对时间标签 MUST 反映相对 **结束时刻** 的间隔（量级为分钟级「刚刚 / n分前」），MUST NOT 按开始时刻显示约「9小时前」

#### Scenario: 左列改 start 不影响最新判定函数

- **WHEN** 同事件键存在多条已结束计时，结束时刻不同、开始时刻排序与结束时刻排序不一致
- **THEN** 哪一行展示相对时间标签 MUST 仍由各行 `historyHomeDisplayInstant` 比较决定，MUST NOT 改用左列开始时刻比较
---
---
---
---
---
---

<!-- migrated-from: home-history-scroll-to-bottom -->

### Requirement: 非底部时显示回到底部入口

The home history area MUST show a tappable control at the bottom center when the user has scrolled away from the latest records. 当用户**未**跟到底部（不在最新记录附近）且历史非空时，历史区**正下方**必须显示可点击控件，用于滚到最底部。

#### Scenario: 向上翻看后出现按钮

- **WHEN** 用户向上滚动历史列表且距底部超过跟底阈值
- **THEN** 历史区底部正中必须显示回到底部图标（或等价按钮）

#### Scenario: 已在底部隐藏

- **WHEN** 用户 scroll 位置已跟底
- **THEN** 回到底部控件必须隐藏

#### Scenario: 无历史隐藏

- **WHEN** 历史列表为空
- **THEN** 不得显示回到底部控件

### Requirement: 点击滚至最底部

The scroll-to-bottom control SHALL animate the history list to the maximum scroll extent. 点击回到底部控件时，历史列表 **必须** 滚动至最底部（最新 record）；**应该** 使用平滑滚动（如 `animateTo`）。

#### Scenario: 点击后到达底部

- **WHEN** 用户在非底部点击该控件
- **THEN** 列表必须滚至最底，且控件随后隐藏

#### Scenario: 与跟底状态一致

- **WHEN** 用户通过该控件滚到底
- **THEN** 内部跟底状态（如 `_followLatest`）必须更新为 true，以便后续新 record 自动滚底

### Requirement: 回到底部按钮视觉样式

The scroll-to-bottom control MUST be a circular floating button at the bottom center of the history area, with a downward-pointing triangle icon inside, themed from `ColorScheme.primary`. 回到底部控件 **必须** 为历史区正下方居中的 **悬浮正圆按钮**（非胶囊）；圆内 **必须** 居中显示 **向下三角形** 图标；颜色 **必须** 随当前主题主色变化，**不得** 硬编码固定色值。

#### Scenario: 圆形悬浮于历史区底缘正中

- **WHEN** 控件处于显示状态
- **THEN** 控件 **必须** 以正圆形容器呈现，悬浮于历史列表内容之上、历史区底部水平正中，距底约 8–12 logical px

#### Scenario: 主色 0.3 透明填充

- **WHEN** 用户切换主题预设、性别主色或自定义背景
- **THEN** 圆形 **填充色** **必须** 使用 `ColorScheme.primary` 且 alpha **必须为 0.3**（`primary.withValues(alpha: 0.3)` 或与 shell alphaBlend 后视觉等效）

#### Scenario: 更深主色描边

- **WHEN** 控件渲染描边
- **THEN** 圆环描边 **必须** 使用比 `primary` **更深** 的同色相色调（如对 primary 做 HSL 明度下调，或 `Color.alphaBlend(primary.withValues(alpha: ≥0.5), AppVisualTokens.pillBorder)`）；描边 **必须** 可见且与 0.3 填充形成对比

#### Scenario: 向下三角形图标

- **WHEN** 控件可见
- **THEN** 圆内 **必须** 显示向下指向的三角形/chevron 图标（如 `Icons.keyboard_arrow_down`），居中于圆形容器

#### Scenario: 主题 token 读取

- **WHEN** 实现读取颜色
- **THEN** 主色 **必须** 来自 `Theme.of(context).colorScheme.primary`；shell/边框辅助色 **应该** 通过 `AppVisualTokens`（`visualTokensOf(context)`）读取，与 `app/lib/theme/` 现有命名约定一致

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-history-timeline-row -->

### Requirement: 主页历史时间轴行

The system SHALL render each home history list item as a compact timeline row with a left time column, a center event title, and a right trailing metric or status. 系统必须把主页每条历史记录展示为**紧凑时间轴行**：**左侧**为时间、**中间**为事件名称（备注可截断）、**右侧**为数量、计时状态或用时等尾注。

#### Scenario: 计数类事件

- **WHEN** 记录的 `eventNumber` 大于 1
- **THEN** 右侧尾注必须显示指向该数量的文案（如 `→3`），且不得在单行内重复堆叠完整旧版 `时间:事件->n` 长串

#### Scenario: 计时类事件

- **WHEN** 记录的 `eventNumber` 为 0 且尚未结束
- **THEN** 右侧尾注必须显示「开始计时」或等价短文案；已结束时必须显示用时短文案

### Requirement: 紧凑行高

The system MUST keep each home history row visually compact (approximately 32–36 logical pixels tall) with at most one line for the combined center and trailing text. 系统必须将主页历史单行高度控制在约 **32–36** 逻辑像素量级；中间与右侧主文案不得超过 **1 行**，溢出必须以省略号截断。

#### Scenario: 长备注

- **WHEN** 事件备注文本超过单行宽度
- **THEN** 必须在行内截断显示，且行高不得撑开列表

### Requirement: 列表顶部渐变弱化

The system SHALL apply a top-edge visual fade on the history list so older items appear weaker while the list still uses Expanded layout. 系统必须在历史列表**顶部**施加渐变弱化效果，使较旧记录视觉上变淡；历史区仍使用 `Expanded` 占据主输入区上方剩余空间。

#### Scenario: 向上滚动查看旧记录

- **WHEN** 用户向上滚动历史列表
- **THEN** 顶部渐变必须使最上方可见项相对底部最新项更弱，且不得依赖对每条记录设置极低透明度导致全文难以辨认

---

### Requirement: 主页历史时间轴行 MUST 分层展示事件名、备注与尾注数字

The home history timeline row SHALL render the event name at 1.5× base size, remark at base size, and trailing numeric digits at 2× bold with event accent color while unit suffixes remain base size. Count events MUST show quantity plus `eventUnit` without a leading arrow. 主页历史行 MUST 将事件名放大 1.5×、备注原字号、尾注数字 2× 加粗并使用事件强调色；计数尾注 MUST 展示「数量+单位」且不得使用 `→` 前缀。

#### Scenario: 计数事件展示 120ml

- **WHEN** 历史行 `eventNumber=120` 且 payload `eventUnit=ml`
- **THEN** 尾注 MUST 强调显示 `120` 与正常字号 `ml`，且 MUST NOT 显示 `→120`

#### Scenario: 计时 duration 数字强调

- **WHEN** 已结束计时行尾注为「用时5分钟」
- **THEN** 数字 `5` MUST 使用与计数尾注相同的 2× 加粗强调色样式，「用时」「分钟」为正常字号

#### Scenario: 行高略增仍单行

- **WHEN** 渲染任意标准历史行
- **THEN** 行高 MUST 约为 40 逻辑像素且中间与尾注主文案 MUST NOT 超过 1 行

### Requirement: 历史行字号 MUST 随 fromBottom 强化衰减以突出时间层次

Timeline row body text SHALL decrease font size more strongly as `fromBottom` increases, with a lower minimum floor (approximately 9–10 logical pixels) while keeping row height at about 40px and single-line layout. 主页历史时间轴行正文 MUST 随 `fromBottom` 增大而更明显减小字号；最旧行字号下限 MUST 约为 9–10 逻辑像素；行高 MUST 保持约 40px 且主文案 MUST NOT 超过 1 行。

#### Scenario: 最新行与最旧行字号对比

- **WHEN** 历史列表同时展示 `fromBottom == 0` 与较大 `fromBottom` 的行
- **THEN** 最旧行正文 `fontSize` MUST 低于最新行且不低于约 9 逻辑像素
- **AND** 最旧行 MUST visibly 小于当前 11px 下限实现下的字号

#### Scenario: 行高保持约 40px

- **WHEN** 应用加强字号衰减后渲染任意标准历史行
- **THEN** `HomeHistoryTimelineTile.rowHeight` MUST 仍为约 40 逻辑像素
- **AND** 事件名、备注与尾注主文案 MUST NOT 换行溢出

#### Scenario: 尾注数字强调仍基于行内字号

- **WHEN** 较旧行展示计数尾注（如 `120ml`）或计时尾注
- **THEN** 数字 2× 加粗强调 MUST 仍相对于该行 `fontSize` 计算
- **AND** 强调样式 MUST 与 `home-history-timeline-typography` 计数/计时规则一致
---
---
---
---
---
---
---
---
---

### Requirement: 历史行 EventLogo 尺寸 MUST 随 fromBottom 与 base 字号同坡衰减

The home history timeline row EventLogo size MUST scale continuously with the same base font-size decay used for row body text as `fromBottom` increases: larger near the bottom (newest) and smaller toward older rows, without tracking the 1.5× event-name visual multiplier. 主页历史时间轴行 `EventLogo` 尺寸 MUST 与该行正文 **base** `fontSize`（现网 `(13 - fromBottom * 0.35).clamp(9, 13)` 或等价）同比例缩放，例如 `logoSize ≈ 24 * fontSize / 13` 并 clamp 到约 **10–24**；`fromBottom == 0` 时 logo MUST 约为 **24**（相对原 16 锚的 1.5×）。MUST NOT 按事件名 1.5× 字号放大 logo；MUST NOT 仅用「最新 / 非最新」两档替代连续衰减。行高约 40、单行布局、点击进详情、停止计时与飞入锚点语义 MUST 保持。

#### Scenario: 最新行 logo 最大

- **WHEN** 渲染 `fromBottom == 0` 的历史行
- **THEN** 该行 `EventLogo` 逻辑边长 MUST 约为 24

#### Scenario: 旧行 logo 小于最新行

- **WHEN** 列表同时展示 `fromBottom == 0` 与较大 `fromBottom` 的行
- **THEN** 较大 `fromBottom` 行的 logo 边长 MUST 小于最新行，且 MUST NOT 低于约 10 逻辑像素

#### Scenario: 不跟事件名 1.5×

- **WHEN** 任意历史行同时渲染事件名（1.5× base）与 EventLogo
- **THEN** logo 尺寸 MUST 由 base `fontSize` / `fromBottom` 与锚 24 推导，MUST NOT 再乘事件名 1.5 系数
---
---
---
---
---
---

<!-- migrated-from: home-history-ws-role-by-input-mode -->

### Requirement: Button-mode feed mutations MUST NOT require History WS ready

While the home input channel is buttons (event grid), the client MUST NOT block event add, stop-timer, or other button-path history HTTP mutations solely because History WebSocket is not ready. The client SHOULD still attempt to keep History WS connected for multi-device sync. 首页输入为**按钮模式**时，客户端 **不得** 仅因 History WS 未就绪而拦截按钮路径的添加、停表等历史 HTTP 变更；客户端 **应** 仍尽力维持 History WS 以同步他端操作。

#### Scenario: 按钮添加不查 WS 门闩

- **WHEN** 用户处于按钮输入模式且 History WS 未就绪
- **AND** 用户触发合法的事件添加
- **THEN** 客户端 MUST 仍发起 add HTTP（受登录/绑宝与网络约束）
- **AND** MUST NOT 仅因 WS 未就绪而 Toast「历史实时连接未就绪…」并中止添加

### Requirement: Voice-mode send MUST keep History WS ready gate

While the home input channel is voice, starting a hold-to-talk session that will send a command, or submitting voice-derived chat text, MUST continue to invoke the existing History WS ready check (`_ensureHistoryWsForSend` or equivalent) and MUST abort the send path with the existing user-visible error when not ready. Switching into voice channel MUST NOT by itself block or toast solely for History WS unreadiness. 语音输入模式下，按住说话开录/发送及语音衍生聊天提交 **必须** 继续使用既有 History WS 就绪门闩；未就绪时 **必须** 按现网文案中止发送。**切换到**语音通道本身 **不得** 仅因 WS 未就绪而拦截切换或单独 Toast。

#### Scenario: 切换语音不拦

- **WHEN** 用户从按钮模式切换到语音模式且 History WS 未就绪
- **THEN** 客户端 MUST 允许进入语音 UI
- **AND** MUST NOT 仅因切换而强制展示「历史实时连接未就绪」Toast

#### Scenario: 语音按住/发送仍门闩

- **WHEN** 用户处于语音模式且 History WS 未就绪
- **AND** 用户按住开录或松手发送聊天
- **THEN** 客户端 MUST 中止该发送路径并展示既有未就绪错误提示
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-history-ws-status-banner -->

### Requirement: Inline banner when history WebSocket is not ready

The home screen SHALL display a full-width inline banner between the history list region and the bottom input panel **only when** the history WebSocket phase is `gaveUp`, session token refresh is not in flight, **and the home input channel is voice**. 主页**仅当**历史 WebSocket phase 为 **`gaveUp`**、**`isRefreshInFlight == false`**、且当前输入模式为**语音**时，**必须**在历史列表与底部输入区之间展示全宽内联错误横幅；按钮模式（及 Web 文字模式）下即使 `gaveUp` **不得**展示该历史 WS 连接状态横幅。其余未就绪态（含初次进入、`disconnected`、`autoReconnecting`、`isRefreshInFlight == true`）**不得**展示任何历史 WS 连接状态横幅。

| 条件 | 横幅 |
|------|------|
| `gaveUp` 且已登录、已绑定、`isRefreshInFlight == false`、**语音模式** | **「连接失败，请检查网络后点击重连」**（错误/警示态；可点击重连） |
| 按钮模式 / Web 文字模式（任意 WS phase） | （隐藏） |
| `ready` / `disconnected` / `autoReconnecting` / refresh in flight / 未登录 / 未绑定 | （隐藏） |

**`autoReconnecting` 期间 MUST NOT 展示任何历史 WS 连接状态横幅**。未登录或未绑定宝宝时**不得**展示 WS 横幅。

#### Scenario: Banner hidden in button mode even when gaveUp

- **WHEN** 用户已登录且已绑定宝宝，且 `historyWsPhase == gaveUp`，且 `isRefreshInFlight == false`
- **AND** 当前输入模式为按钮
- **THEN** **不得**展示历史 WS 连接状态横幅

#### Scenario: Banner visible on gave up in voice mode

- **WHEN** 用户已登录且已绑定宝宝，且 phase 为 `gaveUp`，且 `isRefreshInFlight == false`
- **AND** 当前输入模式为语音
- **THEN** 横幅文案**必须**为 **「连接失败，请检查网络后点击重连」**
- **AND** 用户点击**必须**可触发重连（reset strike）

#### Scenario: Banner hidden during auto reconnect

- **WHEN** 用户已登录且已绑定宝宝，且 `historyWsPhase == autoReconnecting`
- **THEN** 历史列表与输入区之间**不得**显示历史 WS 连接状态横幅

#### Scenario: Banner hidden when connected

- **WHEN** 历史 WebSocket 变为已就绪（phase `ready` 且 `isHistoryWebSocketReady == true`）
- **THEN** 内联横幅**必须**隐藏

#### Scenario: Banner hidden when not applicable

- **WHEN** 用户未登录或未绑定宝宝
- **THEN** **不得**展示历史 WS 断开/恢复横幅

### Requirement: Tap banner reconnects history WebSocket

Tapping the inline banner SHALL invoke reconnect, reset the 3-strike counter to 0, and exit gave-up before reconnecting. 用户点击横幅**必须**触发历史 WebSocket 重连；点击时**必须**先将 3-strike 计数 reset 为 **0** 并退出 gave-up，再调用 `reconnectHistoryWebSocket`（或等价）。点击后的 in-flight 重连**不得**因 `autoReconnecting` 而展开「正在重连…」全宽横幅（与「自动重连隐藏横幅」一致）。

#### Scenario: User taps banner to reconnect

- **WHEN** 横幅可见且用户点击横幅任意可点击区域
- **THEN** 客户端**必须** reset strike 并发起历史 WebSocket 重连
- **AND** 重连 attempt 进行中（phase 为 `autoReconnecting`）**不得**展示连接状态横幅
- **AND** 连接并就绪成功后横幅**必须**隐藏

#### Scenario: Reconnect does not block history scroll

- **WHEN** 横幅展示中
- **THEN** 历史列表区域**必须**仍可独立滚动
- **AND** 横幅**不得**覆盖在历史列表之上（必须为布局兄弟节点，位于列表下方）

### Requirement: Banner visual affordance

The banner SHALL use error or warning styling consistent with the existing disconnected cloud icon semantics so users recognize actionable recovery. 横幅**必须**采用与现有断开云图标一致的错误/警示视觉（如图标 + 对比色底），使用户识别为可点击的恢复操作。

#### Scenario: Readable on shell background

- **WHEN** 横幅展示于主页 shell 背景之上
- **THEN** 文案与图标**必须**满足可读对比度（浅色/深色主题下均可见）

### Requirement: 放弃重连横幅与一次性 Snackbar

The home screen SHALL display banner **「连接失败，请检查网络后点击重连」** and a one-time snackbar when history WebSocket phase is `gaveUp` **and** `isRefreshInFlight == false` (and not superseded by autoReconnecting hide rule). 当历史 WebSocket phase 为 **`gaveUp`** 且 **`isRefreshInFlight == false`** 时，主页**必须**展示 **「连接失败，请检查网络后点击重连」** 横幅，并**必须**弹出**一次性** Snackbar（同主题文案）。`isRefreshInFlight == true` 期间**不得**触发 gaveUp 横幅或 Snackbar。进入 `autoReconnecting` 后**必须**隐藏横幅，直至再次进入 `gaveUp`。

#### Scenario: 第三次 strike 后 UI

- **WHEN** 历史 WebSocket 进入 gave-up（连续 3 次 handshake 失败）且当前不在 `autoReconnecting` 且 `isRefreshInFlight == false`
- **THEN** 横幅文案**必须**为「连接失败，请检查网络后点击重连」
- **AND** 必须展示**一次性** Snackbar（同一 gave-up 周期内不得重复 spam）

#### Scenario: gave-up suppressed during refresh

- **WHEN** 历史 WebSocket phase 为 `gaveUp` 但 `isRefreshInFlight == true`
- **THEN** **不得**展示 gaveUp 错误横幅或 Snackbar
- **AND** **不得**展示任何替代 WS 连接状态横幅

#### Scenario: gave-up 横幅仍可点击

- **WHEN** gave-up 横幅可见且用户点击
- **THEN** 客户端**必须** reset strike 并发起重连
- **AND** 重连进行中**不得**展示连接状态横幅
- **AND** 重连成功后就绪时横幅**必须**隐藏
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-immersive-header -->

### Requirement: 主页使用沉浸式无 AppBar 头部

The home screen MUST render an immersive in-body header instead of `Scaffold.appBar`. 主页必须移除标准 `Scaffold.appBar`，并在 `body` 内渲染沉浸式头部行（标题与操作入口），使头部与内容背景一体化。

#### Scenario: 主页主结构渲染

- **WHEN** 用户进入主页
- **THEN** 页面必须不再创建 `Scaffold.appBar`
- **AND** 页面顶部必须在 `SafeArea` 内显示沉浸式头部行

### Requirement: 沉浸式头部保留趋势与设置入口

The immersive header SHALL preserve a top-right navigation action for Trends with target route `/trends`. Tapping that Trends control MUST first pass the feeding remote gate (`_ensureRemoteGate` or equivalent) before navigating; see capability `trends-entry-login-gate`. The top-right Settings gear MUST NOT be shown; Settings entry SHALL be provided by tapping the baby avatar (see「仅头像可点进入设置」). 沉浸式头部必须在右侧保留趋势入口且目标路由仍为 `/trends`；点击趋势 MUST 先通过喂养远端门禁再导航（见 `trends-entry-login-gate`）；**不得** 再展示右上设置齿轮；设置入口 **必须** 由点击宝宝头像提供。

#### Scenario: 点击趋势入口（已过门禁）

- **WHEN** 用户点击沉浸式头部中的趋势入口且远端门禁通过
- **THEN** 应用必须导航至 `/trends`

#### Scenario: 点击趋势入口（门禁未通过）

- **WHEN** 用户点击沉浸式头部中的趋势入口且远端门禁未通过
- **THEN** 应用 MUST NOT 因该次点击导航至 `/trends`

#### Scenario: 右上无设置齿轮

- **WHEN** 用户查看喂养页沉浸式头部
- **THEN** UI MUST NOT 展示右上设置（齿轮）图标按钮
- **AND** 右侧 MUST 仍可进入趋势（经门禁后）

### Requirement: 头部与首块内容保持无缝衔接

The system MUST keep a seamless visual transition between immersive header and first content block without a distinct top color band. 系统必须保证沉浸式头部与首块内容之间的视觉连续性，不得出现独立顶栏分色块。

#### Scenario: 浅色 shell 下衔接

- **WHEN** 当前主题为浅色 shell 且主页显示今日摘要或绑定横幅
- **THEN** 头部区域与内容区必须共享同一背景语义
- **AND** 不得出现明显横向分割色带

#### Scenario: 深色 shell 下衔接

- **WHEN** 当前主题为深色 shell
- **THEN** 头部与内容衔接必须保持层次可读
- **AND** 标题与图标前景色必须可读

---
---
---
---
---
---
---
---
---
---

### Requirement: 喂养沉浸头 SHALL 展示宝宝身份横条

The feeding immersive header MUST NOT use the static title「喂养记录」as the primary heading. It SHALL show a horizontal identity strip: baby avatar, then a single text line of nickname and age separated by「 · 」, left-aligned and vertically centered within the header row. The combined text MUST use single-line trailing ellipsis (`TextOverflow.ellipsis` or equivalent) when space is insufficient. Empty nickname MUST fall back to「宝宝」; age text MUST use `formatBabyAgeText` (or equivalent). When baby profile is unavailable, the same fallbacks MUST apply.

喂养沉浸式头部 **不得** 以「喂养记录」作为主标题；**必须** 横向展示宝宝头像与合成文案「昵称 · 月龄」，左对齐且在头部行内纵向居中；空间不足时合成文案 **必须** 单行尾部省略。空昵称回退「宝宝」；月龄 **必须** 使用 `formatBabyAgeText`（或等价）；资料不可用时使用相同回退。

#### Scenario: 有宝宝资料时展示身份条

- **WHEN** 用户进入喂养页且 `settingsBabyProvider`（或等价）已提供可用宝宝资料
- **THEN** 沉浸头 MUST 显示该宝宝头像
- **AND** 文案 MUST 为「{昵称} · {月龄文案}」单行形式
- **AND** MUST NOT 再显示主标题「喂养记录」

#### Scenario: 超长昵称尾部省略

- **WHEN** 昵称与月龄合成文案宽度超出身份区可用宽度
- **THEN** 该文案 MUST 单行展示并以尾部省略号截断

#### Scenario: 资料缺失时的回退

- **WHEN** 宝宝资料尚未加载完成或昵称/生日不可用
- **THEN** 昵称侧 MUST 回退为「宝宝」（若昵称为空）
- **AND** 月龄侧 MUST 展示与 `formatBabyAgeText` 一致的回退文案（含「不满1个月啦」情形）

### Requirement: 仅头像可点进入设置

Only the baby avatar hit target on the feeding immersive header SHALL navigate to `/settings`. Tapping the nickname or age text MUST NOT open settings solely for that tap. Unauthenticated users MUST reach the settings shell the same way as the former top-right settings icon (direct navigation to `/settings` without an extra login gate on the avatar tap).

喂养沉浸头 **仅** 宝宝头像命中区 SHALL 导航至 `/settings`；点击昵称或月龄文案 **不得** 仅因此打开设置。未登录用户 MUST 与原右上设置齿轮一致，直达 `/settings` 壳，**不得** 因头像点击额外增加登录门闸。

#### Scenario: 点击头像进入设置

- **WHEN** 用户点击喂养沉浸头中的宝宝头像
- **THEN** 应用 MUST 导航至 `/settings`

#### Scenario: 点击文案不进入设置

- **WHEN** 用户点击身份条中的昵称或月龄文案区域（非头像）
- **THEN** 应用 MUST NOT 仅因此导航至 `/settings`

### Requirement: 喂养沉浸头身份条 MUST 反映登录与绑定态且可隐藏月龄

When the feeding immersive header renders the identity strip from the baby display snapshot, unauthenticated users MUST see nickname「未登录」with no age segment. Logged-in unbound users MUST see「未绑定宝宝」with no age segment. When age text is empty / `showAge` is false, the header MUST render only the nickname (MUST NOT show「 · {age}」). When logged in and bound with usable age text, the header MUST keep the「{nickname} · {ageText}」single-line form with trailing ellipsis.

喂养沉浸头身份条经展示快照渲染时：未登录 **必须** 显示「未登录」且无月龄段；已登录未绑定 **必须** 显示「未绑定宝宝」且无月龄段；月龄为空 / 不展示时 **必须** 仅显示昵称（**不得** 出现「 · {月龄}」）；已登录已绑定且有月龄时 **必须** 保持「{昵称} · {月龄}」单行省略形式。

#### Scenario: 未登录顶栏

- **WHEN** 用户未登录进入喂养页
- **THEN** 沉浸头身份文案 MUST 为「未登录」
- **AND** MUST NOT 展示月龄或「 · 」分隔段

#### Scenario: 已登录未绑定顶栏

- **WHEN** 用户已登录、无可用 deviceNo，进入喂养页
- **THEN** 沉浸头身份文案 MUST 为「未绑定宝宝」
- **AND** MUST NOT 展示月龄或「 · 」分隔段

#### Scenario: 已绑定仍为昵称点月龄

- **WHEN** 用户已登录已绑定且快照含非空月龄
- **THEN** 沉浸头身份文案 MUST 为「{昵称} · {月龄文案}」单行形式
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-input-history-sse -->

### Requirement: 主输入方式按平台区分

The system SHALL provide a dominant primary input on home: press-and-hold voice with STT on Android/iOS (text-only payload). On Web, the system MUST render either the text-field primary input with explicit submit, or the same press-and-hold voice primary input pattern as mobile, according to the single globally configured Web home input mode; when that mode is text, the system MUST NOT use voice capture for that primary control; when that mode is speech and STT is available, the system SHALL use voice capture and send only transcribed text as the command payload. 系统必须在主页提供视觉显著的主输入区。在 Android 与 iOS 上，用户必须通过**按住开始、松手结束**完成一次采集；系统必须使用原生或系统支持的语音识别将语音转为文字，且仅将转写后的文本发往指令接口（或 Mock 等价物）。在 Web 上，主输入方式由全局配置决定：文本模式下用户必须以文本输入自然语言并**显式提交**；语音模式下用户必须使用与移动端一致的按住说话交互，并在技术不可用时降级为文本模式（实现细节见对应变更 design）。

#### Scenario: 移动端语音采集结束

- **WHEN** 用户在 Android 或 iOS 上说完话并松开语音控件
- **THEN** 系统必须获得转写文本并以该文本为载荷调用对外的指令动作

#### Scenario: Web 文本提交

- **WHEN** 用户在 Web 上处于文本模式并输入文字并提交
- **THEN** 系统必须使用与移动端相同的指令载荷形状，以所输入文字调用该指令动作

#### Scenario: Web 语音模式提交

- **WHEN** 用户在 Web 上处于语音模式并完成一次按住说话且识别成功
- **THEN** 系统必须使用与移动端相同的指令载荷形状，以识别得到的文字调用该指令动作

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-input-mode-dock -->

### Requirement: Fixed bottom toggle is removed

The home screen SHALL NOT show the legacy fixed three-icon toggle in the bottom input panel; text input SHALL NOT reserve extra right padding solely for that toggle.

#### Scenario: No fixed toggle in input panel

- **WHEN** the user views any input mode on a platform where the dock is shown
- **THEN** the bottom-right fixed icon row is absent and input layout uses symmetric horizontal padding where applicable

### Requirement: 松开时轮转下一输入模式

The dock SHALL cycle to the next available input mode on a tap release (not on pointer down), without an expanded mode picker menu. 贴边 dock MUST 在用户**松开**且判定为点击（非拖动）时，立即切换到**下一个**可用输入模式；**不得**再展示展开式多选菜单。

#### Scenario: 移动端 buttons 与 voice 轮转

- **WHEN** 用户在 Android/iOS 上松开 dock 且当前为按钮模式
- **THEN** 系统 MUST 切换到语音模式，并通过既有 `onChannelSelected` / `_selectInputChannel` 逻辑更新 UI 与持久化

#### Scenario: 再次松开轮转回按钮

- **WHEN** 用户在 Android/iOS 上当前为语音模式且用户再次点击松开 dock
- **THEN** 系统 MUST 切换回按钮模式

#### Scenario: Web buttons 与 text 轮转

- **WHEN** 用户在 Web 上松开 dock 且当前为按钮模式
- **THEN** 系统 MUST 切换到文字模式，并通过既有 `onChannelSelected` / `_selectInputChannel` 逻辑更新 UI 与持久化

#### Scenario: Web 再次松开轮转回按钮

- **WHEN** 用户在 Web 上当前为文字模式且用户再次点击松开 dock
- **THEN** 系统 MUST 切换回按钮模式

#### Scenario: 拖动不触发轮转

- **WHEN** 用户拖动 dock 超过 tap 位移阈值后松开
- **THEN** 系统 MUST 仅执行贴边吸附，MUST NOT 变更输入模式

### Requirement: 按下全圆与 pop 轮转动画

The dock SHALL reveal a **full circle** when engaged and SHALL play a pop scale animation on the new mode icon while staying full circle until the animation completes, then return to edge-flush semicircle. 用户**按下** dock 时 MUST 将控件内移展示**完整圆形**；**松开轮转**时 MUST 对新模式图标播放 pop 缩放动画（略放大再缩回，曲线参考 `HomeEventRecordFlyOverlay` pop 段）；动画期间 MUST 保持全圆位置；动画结束后 MUST 回到贴边半圆静止态。

#### Scenario: 按下展示全圆

- **WHEN** 用户按下贴边半圆 dock 且未进入拖动
- **THEN** dock MUST 动画内移至全圆可见位置（圆心沿屏内法向内移一个半径）

#### Scenario: pop 动画期间保持全圆

- **WHEN** 用户松开触发模式轮转
- **THEN** 图标 MUST 立即更新为新模式，并播放 pop 缩放；在整个 pop 动画完成前 MUST 保持全圆位置

#### Scenario: 动画结束回半圆

- **WHEN** pop 动画完成
- **THEN** dock MUST 动画回到贴边半圆静止位置，图标为当前模式

---

### Requirement: Dock drag reposition MUST NOT trigger outer PageView page switch

While the user is dragging the home input mode dock to reposition it (pointer movement exceeds tap slop until release), the client MUST NOT allow the parent `UcgHomeShell` PageView horizontal swipe to change pages. 当用户拖动 dock 进行 reposition（超过点击阈值至松开为止），系统 MUST NOT 触发外层喂养/广场 PageView 的横滑切页。

#### Scenario: 横向拖动 dock 不切换广场页

- **WHEN** 用户在喂养页按住 dock 并横向拖动以 reposition
- **THEN** PageView MUST remain on page 0（喂养 HomeScreen），且 MUST NOT 因该拖动切换到 page 1（广场）

#### Scenario: 拖动结束后恢复横滑

- **WHEN** 用户结束 dock 拖动（pointer up 或 cancel）且曾判定为拖动
- **THEN** PageView MUST 恢复支持横滑切换（`PageScrollPhysics` 或等价行为）

#### Scenario: 点击轮转不受影响

- **WHEN** 用户在 dock 上按下并松开，移动距离未超过 tap slop（判定为点击）
- **THEN** dock MUST 照常轮转输入模式，且 PageView 横滑能力 MUST NOT 被永久禁用
---
---
---
---
---
---

### Requirement: Home input mode dock MUST remain absent on feeding; store serves prediction voice dock

The feeding `HomeScreen` MUST NOT render `HomeInputModeDock` for voice/text/buttons switching. The client MUST treat `HomeInputDockStore` (or renamed equivalent) as the persistence backend for the **portrait prediction voice edge dock**, not as a feeding input-mode switcher position store.

喂养页 **不得** 渲染 `HomeInputModeDock` 做语音/文字/按钮切换。客户端 **必须** 将 `HomeInputDockStore`（或更名等价物）作为**竖屏预测语音贴边球**的位置持久化后端，**不得** 再将其语义当作喂养输入模式切换球。

#### Scenario: 喂养页仍无模式球

- **WHEN** 用户打开喂养页
- **THEN** UI MUST NOT 展示输入模式切换 EdgeDock 球

#### Scenario: Store 服务预测球

- **WHEN** 用户在竖屏预测拖动语音球并松手
- **THEN** 客户端 MUST 经原 HomeInputDockStore 语义 API 写入该球位置（供下次竖屏预测恢复）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-input-mode-history-scroll-adjust -->

### Requirement: 输入模式切换后跟底用户须重锚至最新记录

The system SHALL re-anchor the home history list to the latest records after the bottom input panel height changes due to an input mode switch, when the user was following the latest. 当用户切换首页输入模式（移动端 **语音 / 按钮**；Web 仍可为语音 / 文字）导致底部输入区高度变化时，若切换前用户处于**跟底**状态，系统 MUST 在布局稳定后将历史列表滚回底部。

#### Scenario: 从按钮模式切到语音球且跟底

- **WHEN** 用户在按钮模式下历史列表处于跟底，且通过 dock 轮转到语音球模式
- **THEN** 底部面板高度动画完成后，历史列表 MUST 自动滚至底部，最新记录 MUST 可见

#### Scenario: 从语音球切到按钮模式且跟底

- **WHEN** 用户在语音模式下历史列表处于跟底，且通过 dock 轮转到按钮模式
- **THEN** 系统 MUST 同样自动滚至底部并保持最新记录可见

#### Scenario: 用户已上滑浏览历史

- **WHEN** 用户已主动上滑且距列表底部超过跟底阈值（非跟底状态）
- **THEN** 切换输入模式后系统 MUST NOT 强制滚到底部，须保持用户当前浏览位置

#### Scenario: 距底部在阈值内

- **WHEN** 用户距列表底部不超过跟底阈值（与 `HomeHistoryScroll.followBottomThreshold` 一致）
- **THEN** 切换模式后系统 MUST 滚至底部并恢复跟底状态

### Requirement: 重锚须在布局稳定后执行

The system MUST schedule history re-anchoring after the input panel layout has updated following a mode switch. 系统 MUST 在输入模式切换触发布局更新**之后**再执行滚底（至少一次 post-frame；可复用既有 `scrollToBottom` 二次 post-frame），以避免在 `maxScrollExtent` 未稳定时滚错位置。

#### Scenario: 面板高度动画期间

- **WHEN** 底部 `AnimatedContainer` 正在改变高度
- **THEN** 滚底 MUST 在布局帧完成后再执行，并与面板动画协调（默认 220ms easeOutCubic 或 `jumpTo` 当系统禁用动画时）

#### Scenario: 历史列表为空

- **WHEN** 无历史记录或列表尚未挂载 `ScrollController`
- **THEN** 系统 MUST NOT 抛出错误；重锚为 no-op

### Requirement: 覆盖全部输入模式切换入口

The system MUST apply re-anchoring for every code path that changes `HomeInputChannel` on the home screen. 凡变更首页 `_inputChannel` 的路径（含 `HomeInputModeDock` 选择与本地持久化恢复）MUST 在 channel 实际变更后触发同一重锚逻辑；同一 channel 重复选择 MUST NOT 触发。

#### Scenario: Dock 切换

- **WHEN** 用户通过贴边切换器选择不同于当前的输入模式
- **THEN** 系统 MUST 执行跟底重锚（若满足跟底条件）

#### Scenario: 重复选择当前模式

- **WHEN** 用户选择已处于激活状态的输入模式
- **THEN** 系统 MUST NOT 触发滚底重锚

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-input-shared-caption -->

### Requirement: 主输入区统一字幕框

The system SHALL provide a single fixed-height caption area above the primary voice orb or text submit control on the home screen, and MUST NOT render separate stacked caption blocks for transcript preview and server reply below the control. 系统必须在主页主输入控件（语音球或文字提交区）**上方**提供**唯一**、**固定高度**的字幕展示区域；实时转写预览与服务端对话回复**不得**在主控件下方再各占一行叠放。

#### Scenario: 语音模式仅一个字幕框

- **WHEN** 用户处于语音输入且正在按住说话或已展示转写/回复
- **THEN** 转写与服务端回复必须出现在同一字幕框内，且该区域高度不得随回复变长而撑开底部输入区

#### Scenario: 文字模式复用同一字幕框

- **WHEN** 用户处于文字输入并提交指令后收到服务端回复
- **THEN** 回复必须显示在与语音模式相同的字幕框组件中，且不得再在输入框下方单独增加一行回复文案

### Requirement: 转写与回复的覆盖顺序

The system SHALL display at most one primary caption string using priority: server reply over transcript preview. 系统在同一时刻必须只显示一条主字幕；**服务端回复**优先于**转写预览**；当回复非空时必须覆盖转写内容。

#### Scenario: 回复覆盖转写

- **WHEN** 用户松开语音控件后字幕框仍显示转写，且 `sendCommand` 返回非空回复
- **THEN** 字幕框必须改为显示该回复，且不得同时在框外保留原转写行

#### Scenario: 按住期间显示转写

- **WHEN** 识别引擎向 UI 推送非空 partial 文本且尚无服务端回复
- **THEN** 字幕框必须显示该转写并随 partial 更新

### Requirement: 松手后保留转写直至覆盖

The system MUST keep the last non-empty transcript visible in the caption area after the user releases the voice control until a server reply overwrites it or a new utterance starts. 用户**松手**后系统**不得**立即清空字幕框中的转写；必须保留至服务端回复写入字幕框，或用户开始新一轮按住说话为止。

#### Scenario: 松手不清空转写

- **WHEN** 用户松开语音控件且已获得非空 final 或 partial 文本，但服务端回复尚未返回
- **THEN** 字幕框必须继续显示该转写（或最终转写），直至回复到达或新一轮采集开始

#### Scenario: 新一轮按住清空

- **WHEN** 用户再次按下语音控件开始新一轮采集
- **THEN** 系统必须清空上一轮服务端回复与转写缓存，字幕框随新 partial 更新

#### Scenario: 取消采集

- **WHEN** 用户取消当前语音采集（pointer cancel 或等价取消）
- **THEN** 系统必须清空进行中的转写展示（字幕框可不显示转写或恢复仅显示既有回复，若产品无回复则为空）

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-next-predict-glass-card -->

### Requirement: Feeding home SHALL show a glass next-predict card between history and event buttons

On the feeding home screen, when a nearest displayable prediction exists (same selection rules as `pickNearestPrediction` over per-root winning predictions, including appointment roots, excluding forecast-disabled and hero-skipped ids), the client MUST render a fixed glass-morphism card (**panelGlass** role) between the history list region and the bottom event-button panel. The card MUST show the bucket event logo, accent color, and event name from that winning prediction (merge-predict root → root; non-merge → winning child). When no such prediction exists, the client MUST NOT render the card (MUST NOT show an empty /「暂无预测」placeholder). The card body MUST NOT start the add flow; only the trailing CTA MAY start add.

喂养首页在存在可展示的最近预测时（与每根胜出预测上的 `pickNearestPrediction` 同规则，含预约根，排除推演关与 hero skip），客户端 MUST 在历史列表区与底部事件按钮面板之间渲染固定玻璃拟态卡（**panelGlass**）。卡 MUST 展示该胜出预测桶的 logo、强调色与事件名（合并预测根 → 根；非合并 → 胜出子）。无此类预测时 MUST NOT 渲染该卡（MUST NOT 占位「暂无预测」）。卡身 MUST NOT 发起新增；仅右侧 CTA MAY 发起新增。

#### Scenario: Nearest prediction shows glass card above event buttons

- **WHEN** `pickNearestPrediction` returns a prediction for the feeding home
- **THEN** a glass card appears between the history area and the event button panel
- **AND** the logo, color, and name follow that prediction’s bucket event

#### Scenario: No prediction hides the card

- **WHEN** there is no nearest displayable prediction
- **THEN** the glass card is not rendered

#### Scenario: Refresh reload keeps the card

- **WHEN** the nearest-prediction provider reloads (e.g. after history pull-refresh) and a previous displayable prediction still exists
- **THEN** the glass card MUST remain visible using the previous value
- **AND** MUST NOT collapse to empty solely because the provider is in a loading/reload state

#### Scenario: Appointment roots are eligible

- **WHEN** the nearest winning prediction belongs to an appointment root
- **THEN** the glass card still appears for that prediction

#### Scenario: Card body does not add

- **WHEN** the user taps the card outside the trailing CTA
- **THEN** the client MUST NOT open the event-add sheet or direct-timing add

### Requirement: Next-predict glass card SHALL use a dedicated 30-minute UI window for three prompt states

The client MUST classify the card against prediction `nextAt` using a dedicated UI constant of **30 minutes** that MUST NOT be the accuracy hit-window constant `kPredictAccuracyHitWindowSec`. Let `W` be that 30-minute duration. State A MUST apply when `now < nextAt − W`. State C MUST apply when `now > nextAt + W`. State B MUST apply when neither A nor C applies (i.e. within `[nextAt − W, nextAt + W]` inclusive). The primary middle copy MUST match the state without embedding the clock time: A informs the next event; B asks whether to do the event; C asks whether the user forgot to backfill. Below the primary copy, the client MUST show a smaller secondary line for the predicted instant using `formatRelativeCalendarDayAndTime(nextAt, now, omitDayWhenToday: true)` (or a thin wrapper), typically prefixed with `预计`. Primary and secondary copy colors MUST follow the bucket event accent color. The trailing CTA label MUST be: A → `去记录`; B → `开始` when the bucket event type is `time`, otherwise `记录`; C → `补记`. The CTA MUST be vertically centered on the trailing side of the card.

客户端 MUST 用独立 **30 分钟** UI 常量（MUST NOT 使用准确率命中窗 `kPredictAccuracyHitWindowSec`）相对 `nextAt` 划分三态。`W` 为该时长。A：`now < nextAt − W`；C：`now > nextAt + W`；B：非 A 且非 C（落在闭区间 `[nextAt − W, nextAt + W]`）。中区**主文案** MUST 跟态且**不内嵌**钟点：A 告知下一次事件；B 询问是否要做；C 询问是否忘了补记。主文案**下方** MUST 另起较小字号展示预测时刻，走 `formatRelativeCalendarDayAndTime(..., omitDayWhenToday: true)`（或薄封装），通常带「预计」前缀。主文案与时刻小字颜色 MUST 跟随桶事件 accent。右侧 CTA 文案 MUST 为：A=`去记录`；B 在桶事件类型为 `time` 时=`开始`，否则=`记录`；C=`补记`。CTA MUST 在卡右侧纵向居中。

#### Scenario: Far upcoming uses state A and 去记录

- **WHEN** `now` is more than 30 minutes before `nextAt`
- **THEN** the card shows inform-style primary copy about the next predicted event
- **AND** a smaller line below shows the predicted time
- **AND** the CTA label is `去记录`

#### Scenario: Within window uses state B and 开始 or 记录

- **WHEN** `now` is within 30 minutes before or after `nextAt` (inclusive bounds)
- **THEN** the card shows ask-whether-to-do primary copy
- **AND** a smaller line below shows the predicted time
- **AND** if the bucket event is `time`, the CTA label is `开始`
- **AND** otherwise the CTA label is `记录`

#### Scenario: Overdue beyond window uses state C and 补记

- **WHEN** `now` is more than 30 minutes after `nextAt`
- **THEN** the card shows ask-whether-forgot-to-backfill primary copy
- **AND** a smaller line below shows the predicted time
- **AND** the CTA label is `补记`

#### Scenario: Copy colors follow event accent

- **WHEN** the glass card is visible for a bucket event with a resolvable accent color
- **THEN** both the primary copy and the predicted-time secondary line use that event accent (secondary MAY use reduced alpha)

#### Scenario: UI window is not the accuracy constant

- **WHEN** the implementation defines the prompt window
- **THEN** it MUST use a dedicated UI 30-minute constant, not `kPredictAccuracyHitWindowSec`

### Requirement: Glass card CTA SHALL start event add like the matching event button with C-only forced sheet

Activating the trailing CTA MUST start the same feeding-home add pipeline as tapping the corresponding bucket event button (`handleEventGridTap` semantics: leaf picker when tapping a root with children, remote gates, active-timing toast). For states A and B, the start instant MUST be approximately now, and `time` + `EventRecordIntent.add` on feeding home MAY use direct timing add (skip sheet). For state C only, the client MUST open the unified create record sheet with the start control initialized to the card's prediction `nextAt` (MUST prefill `nextAt`, including when that instant falls on a prior local calendar day within the sheet's allowed birth-date→today range), and MUST NOT use feeding-home direct timing add even when the event type is `time`. States A and B MUST NOT prefill `nextAt` as the sheet start when a sheet is shown.

激活右侧 CTA MUST 走与点对应桶事件按钮相同的喂养页新增链路（根带孩子时可出叶子选择器、远程闸门、已在计时 toast）。A/B 的开始时刻 MUST 约为当前时刻，且喂养页上 `time`+`add` MAY 直开计时（跳过 sheet）。**仅 C** MUST 打开统一创建记录 sheet，并将开始时间控件初始化为该卡预测的 `nextAt`（MUST 预填 `nextAt`；若该时刻落在更早自然日且仍在生日→今日可选范围内则 MUST 预填该日时），即使事件类型为 `time` 也 MUST NOT 走喂养页直开计时。A/B 在需要打开 sheet 时 MUST NOT 把开始时间预填为 `nextAt`。

#### Scenario: A or B time CTA may direct-start with now

- **WHEN** the card is in state A or B and the bucket event type is `time` and no active timing blocks add
- **THEN** activating the CTA MAY start timing immediately with start ≈ now without the create sheet

#### Scenario: C always sheets with start prefilled to prediction nextAt

- **WHEN** the card is in state C and the user activates `补记`
- **THEN** the unified create sheet opens
- **AND** the start time control is initialized to the card's prediction `nextAt` (not approximately now)
- **AND** direct timing add on home MUST NOT run for that activation

#### Scenario: C overdue across calendar days still prefills nextAt

- **WHEN** the card is in state C and prediction `nextAt` falls on a prior local calendar day that is still within the create sheet's birth-date→today range
- **AND** the user activates `补记`
- **THEN** the start time control MUST be initialized to that `nextAt` day and clock (not clamped to today·now)

#### Scenario: Non-time A/B sheet uses now

- **WHEN** the card is in state A or B and add opens the create sheet (non-`time` or non-direct path)
- **THEN** the start time control is initialized to approximately now, not `nextAt`

#### Scenario: Merge root with children still opens leaf picker

- **WHEN** the CTA targets a merge-predict root that has children
- **THEN** the client MAY show the catalog leaf picker before add, same as tapping that root event button
- **AND** when the eventual leaf add opens the create sheet from state C, the start time MUST still be initialized to the card's prediction `nextAt`
---

### Requirement: Next-predict glass card SHALL use post-chase live nextAt only

The feeding-home next-predict glass card MUST select its nearest prediction from live per-root predictions **after** missed-cycle chase（when applicable）. When chase yields no `nextAt` for a root, that root MUST NOT contribute a displayable next prediction. Prompt states A/B/C MUST use the final displayed `nextAt` only.

喂养下一次玻璃卡 MUST 使用漏记追赶后的 live nextAt；追赶后无 nextAt 的根 MUST NOT 入选；A/B/C MUST 仅相对终显 nextAt。

#### Scenario: 追赶失败不展示卡

- **WHEN** 某根经漏记追赶后无 nextAt，且无其它可展示最近预测
- **THEN** 喂养页 MUST NOT 渲染下一次预测玻璃卡

### Requirement: Next-predict glass card MUST NOT show missed-cycle tip chrome

The feeding-home next-predict glass card MUST NOT render the `可能漏记：…` missed-tip row even when the selected live prediction carries a non-empty tip list. Missed-tip chrome is limited to portrait smart prediction cards per `smart-prediction-page`.

喂养下一次玻璃卡即使 live 预测带 tip 列表，MUST NOT 渲染「可能漏记」行；漏记 tip 展示仅限竖屏智能预测卡。

#### Scenario: 玻璃卡无漏记行

- **WHEN** 喂养页展示下一次预测玻璃卡，且该预测 tip 列表非空
- **THEN** 玻璃卡 MUST NOT 出现「可能漏记」文案

### Requirement: Feeding next-predict glass CTA taps MUST report usage by prompt state

When the user activates the CTA on the feeding-page next-predict glass card, the client MUST asynchronously report a client-usage event whose `featureId` depends on `HomeNextPredictPromptState`: `farUpcoming` → `feeding_next_predict_cta_far`; `withinWindow` → `feeding_next_predict_cta_within`; `overdueBackfill` → `feeding_next_predict_cta_overdue` (or documented equivalents). The three states MUST NOT share one featureId. The report MUST be fire-and-forget, MUST NOT block CTA handling, and MUST follow `client-usage-report` silent-failure and auth rules. 喂养底最近预测卡 CTA 点击 **必须** 按提示三态分 featureId 上报。

#### Scenario: Far upcoming CTA

- **WHEN** 用户在 `farUpcoming` 态点击 CTA
- **THEN** 客户端 MUST 上报 `feeding_next_predict_cta_far`（或等价）

#### Scenario: Within window CTA

- **WHEN** 用户在 `withinWindow` 态点击 CTA
- **THEN** 客户端 MUST 上报 `feeding_next_predict_cta_within`（或等价）

#### Scenario: Overdue CTA

- **WHEN** 用户在 `overdueBackfill` 态点击 CTA
- **THEN** 客户端 MUST 上报 `feeding_next_predict_cta_overdue`（或等价）
---

<!-- migrated-from: home-number-event-glass-sheet -->

### Requirement: Number event add sheet uses glassmorphism shell

The system SHALL present the number-type event add bottom sheet via the unified event-record glass sheet consistent with history edit and trend sheets.

当用户从主页触发 **number / 用量类** 事件新增时，弹层 MUST 使用统一记录 Sheet 的透明 modal 背景与内层玻璃面板（磨砂、圆角、事件色渐变 tint、右上关闭）。面板 MUST NOT 使用默认 Material 纯色 `surface` 作为唯一容器。标题 MUST 仅为事件名（不得加「新增·」前缀）。

#### Scenario: Open add sheet from home

- **WHEN** 用户在主页点击某 number 类型事件（如奶量）
- **THEN** 系统 MUST 展示统一玻璃记录 Sheet，且 MUST 显示事件 Logo 与事件名（无操作类型前缀）

#### Scenario: Dismiss without save

- **WHEN** 用户点击玻璃面板右上角关闭
- **THEN** 系统 MUST 关闭 Sheet 且 MUST NOT 提交历史记录

### Requirement: Glass sheet preserves number event form capabilities

The system SHALL keep number event form capabilities inside the unified glass shell, with cross-day occurrence time.

玻璃样式与统一入口 MUST NOT 去掉以下能力：跨日发生时刻（生日→今日，初值今日·当下）、5–500 步进 5 的用量滚轮、可选备注、确认后提交与既有 `HomeNumberEventResult` 等价字段（`startTime`、`eventNumber`、`remark`）。时间区 MUST 使用居中分段「日·时」行，MUST NOT 再限制为仅当天时分。

#### Scenario: Confirm add with usage memory

- **WHEN** 用户调整滚轮并点击确认类主按钮
- **THEN** 系统 MUST 关闭 Sheet 并提交含所选跨日 `startTime`、用量与备注的记录，且 MUST 在无 `initialUsage` 时持久化上次用量记忆

#### Scenario: Initial picker position

- **WHEN** 用户打开新增 Sheet 且存在该事件的上次记忆用量
- **THEN** 滚轮 MUST 定位到该记忆档位（或最近合法档位）

#### Scenario: 跨日新增

- **WHEN** 用户将发生日改为昨天并确认
- **THEN** 提交的 start/end MUST 落在昨天所选时分

### Requirement: Glass form controls use light foreground on tinted panel

The system SHALL render labels, time controls, remark field, and picker text with readable light foreground on the glass panel.

日期/时间控件、备注输入、用量滚轮选中项 MUST 在玻璃底上使用固定浅色前景（与 `HistoryEditGlassPanel` 一致），不得因浅色 shell 主题导致文字不可读。

#### Scenario: Remark field visible

- **WHEN** 玻璃 Sheet 展示备注输入框
- **THEN** 输入框 MUST 使用玻璃风格边框与标签色，且用户 MUST 能输入备注

#### Scenario: Primary confirm action

- **WHEN** 玻璃 Sheet 展示主操作
- **THEN** 系统 MUST 提供醒目的「确认记录」主按钮（实心、圆角），且点击后 MUST 触发与变更前相同的确认逻辑

---

### Requirement: number 二级页数量与 remark (variant 2)

The client SHALL provide a secondary sheet for `number` events with datetime selection, quantity picker from **5 to 500 inclusive in steps of 5** without free-text numeric entry, and optional remark editing. Below the remark field, when local quick-tag cache exists for the eventId, the client SHALL show remark quick-select tags per capability **event-remark-quick-tags**. On confirm with a non-empty remark, the client SHALL update the per-eventId remark cache. **`time`** 与 **`one`** 创建时 `remark` 必须为 **空字符串**，且不得提供 remark 编辑 UI。

#### Scenario: number 二级页含快捷标签

- **WHEN** 用户打开 `eventType` 为 `number` 的事件二级页且该 eventId 有本地备注缓存
- **THEN** 备注输入框下方 MUST 展示快捷标签；确认非空 remark 后 MUST 更新缓存
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-pager-last-landing -->

### Requirement: Home shell SHALL persist last feeding or prediction page

When the user changes the home pager visible page to **feeding** or **prediction**, the client MUST persist that page as the last landing preference (SharedPreferences or equivalent). When the visible page is **UCG**, the client MUST NOT overwrite the stored preference with UCG. 用户切到喂养或预测时 MUST 持久化该页；切到 UCG 时 MUST NOT 用 UCG 覆盖已存记忆。

#### Scenario: Switch to feeding persists

- **WHEN** 用户将主壳 PageView 切到喂养页
- **THEN** 客户端 MUST 将 lastPage 记为喂养

#### Scenario: Switch to prediction persists

- **WHEN** 用户将主壳 PageView 切到预测页
- **THEN** 客户端 MUST 将 lastPage 记为预测

#### Scenario: UCG does not persist as lastPage

- **WHEN** 用户从喂养或预测滑入 UCG 页
- **THEN** 客户端 MUST NOT 将 lastPage 改为 UCG
- **AND** MUST 保留进入 UCG 前已存储的喂养或预测记忆（若有）

### Requirement: Cold start home shell SHALL land on persisted last page

When the home shell (`UcgHomeShell` or equivalent) creates its PageView on cold start (or process restart into `/home`) and there is no higher-priority explicit pager request yet, the client MUST set `initialPage` to the persisted feeding-or-prediction last page when valid. When no preference exists or the stored value is invalid (including any UCG sentinel), the client MUST land on prediction. The client MUST NOT flash prediction and then jump to feeding solely because prefs loaded asynchronously after first paint when a synchronous prefs read is available. 冷启无更高优切页请求时 MUST 以合法 lastPage 为 initialPage；无记忆或非法 MUST 落预测；有同步可读 prefs 时 MUST NOT 先闪预测再跳喂养。

#### Scenario: Cold start restores feeding

- **WHEN** lastPage 已存为喂养
- **AND** 用户冷启进入 `/home` 且无显式 pager 请求覆盖
- **THEN** 主壳 PageView MUST 初始停在喂养页

#### Scenario: Cold start restores prediction

- **WHEN** lastPage 已存为预测（或用户上次停在预测）
- **AND** 用户冷启进入 `/home`
- **THEN** 主壳 PageView MUST 初始停在预测页

#### Scenario: Missing preference defaults to prediction

- **WHEN** 无 lastPage 记忆（首次安装或键缺失）
- **THEN** 冷启 MUST 落预测页（与历史默认一致）

#### Scenario: Explicit request overrides memory

- **WHEN** 冷启后存在深链或 `requestPage` 等显式切页请求
- **THEN** 客户端 MUST 按该请求切页，MUST NOT 仅因 lastPage 拒绝显式请求
---

<!-- migrated-from: home-per-day-summary-sticky -->

### Requirement: 日期吸顶 MUST 展示该日事件汇总 chip

The feeding home history day sticky header MUST show per-day event summary chips for the calendar day of that section, each chip with the event logo and brand color, aggregated by `eventId`. 喂养主页历史**日期吸顶行**在日期文案之外 MUST 展示**该自然日**按 **`eventId`** 聚合的汇总 chip（文案旁 logo 与品牌色）；MUST NOT 仅按易重名的 `eventName` 合并不同事件。汇总数据 MUST 来自当前主页已加载的本地历史快照中属于该日的记录。

#### Scenario: 某日有多类事件

- **WHEN** 某一日分块下本地记录含多个不同 `eventId` 的有效可聚合记录
- **THEN** 该日吸顶 MUST 分别展示各事件 chip，且视觉可区分（logo / 品牌色）

#### Scenario: 滚动到昨天

- **WHEN** 用户滚动使昨天分块成为当前吸顶日，且昨天本地快照有有效总额
- **THEN** 吸顶 MUST 显示昨天的汇总 chip（MUST NOT 仍只显示「今天」全局汇总）

### Requirement: 无有效总额时吸顶仅日期

When a day section has no qualifying aggregate totals, the sticky header MUST show only the day label and MUST NOT reserve visible height for chips. 当某日聚合结果为空时，吸顶 MUST **仅**展示日期文案，chip 区域 MUST NOT 占用可见高度（shrink 或等价）。

#### Scenario: 有记录但无总额

- **WHEN** 某日分块存在，但按日聚合 totals 为空
- **THEN** 吸顶高度 MUST 回落到日期行，MUST NOT 留出空白 chip 带

### Requirement: 吸顶高度 MUST 随 chip 折行可变

The day sticky header extent MUST equal the measured laid-out height of that day’s date label plus the currently visible summary chips (collapsed one-row or fully expanded), and MUST NOT leave a large empty band from overestimated row count. 日期吸顶的 `minExtent`/`maxExtent`（或等价）MUST 等于该日日期行 + **当前展示态** chip 区的**实测**高度；收起时为日期 + 一行 chip，展开时为日期 + 全部折行。MUST NOT 因偏大的折行估高在吸顶底部长期留出大块空白；MUST NOT 在有多行且已展开时用旧固定 ~30px 裁切。

#### Scenario: 收起态无底部空白

- **WHEN** 某日汇总 chip 实际仅需一行高度，吸顶处于默认收起态
- **THEN** 吸顶占用高度 MUST 贴近日期 + 一行 chip，MUST NOT 按多行估高留出明显空白

#### Scenario: 展开后完整可见

- **WHEN** 用户展开该日汇总且 chip 折多行
- **THEN** 吸顶 MUST 完整展示日期与全部 chip 行，高度 MUST 随实测更新

### Requirement: 点击按日 chip MUST 打开单日 TrendDayDetailChart Sheet

Tapping a per-day summary chip MUST open a glass sheet that embeds `TrendDayDetailChart` for that local calendar day and selected `eventId`, using locally held records only. 用户点击某日吸顶上某一事件 chip 时，客户端 MUST 打开玻璃态 Sheet，内嵌 **`TrendDayDetailChart`**，范围为该 chip 对应**本地自然日**与 **`eventId`**；计次 MUST 走计次时间线；计量/计时 MUST 走稀疏柱图（有数据才出柱，**X 轴** `HH:mm`、**柱顶**量值，与 `trends-center-event-charts` 一致）。Sheet 数据 MUST 由本地历史快照派生，MUST NOT 为本打开路径新增专用日详图 HTTP。客户端 MUST NOT 因此打开 `showHomeEventHourlyTrendSheet`（或等价今昨双日小时趋势 Sheet）。

#### Scenario: 点击计时事件 chip

- **WHEN** 用户点击某日某计时类事件的汇总 chip，且本地该日有该事件记录
- **THEN** Sheet MUST 出现且内含时长**柱图**（每有效样本一柱、**X 轴**时间到分、**柱顶**量值），MUST NOT 出现今昨双折线，MUST NOT 再以时长折线作为主表达

#### Scenario: 点击计量事件 chip

- **WHEN** 用户点击某日某计量（`number`）事件的汇总 chip，且本地该日有该事件记录
- **THEN** Sheet MUST 使用稀疏柱图（有数据才出柱，**X 轴**时刻到分、**柱顶**量值）

#### Scenario: 点击计次事件 chip

- **WHEN** 用户点击某日某计次（once）事件的汇总 chip
- **THEN** Sheet MUST 使用计次时间线形态的 `TrendDayDetailChart`

#### Scenario: 本地无点可画

- **WHEN** 该日该事件在本地快照中无可用绘点
- **THEN** Sheet MUST 仍打开，并遵循 `TrendDayDetailChart` 既有空态，MUST NOT 仅因此失败崩溃

### Requirement: 打开当日汇总图 MUST 异步上报 client-usage

When the user opens the per-day summary chart sheet from a day sticky chip tap, the client MUST asynchronously report a client-usage event via the existing reporter and MUST NOT block sheet presentation on the report. 用户点击按日汇总 chip 并打开当日 `TrendDayDetailChart` Sheet 时，客户端 MUST 经既有 `clientUsageReporter`（`POST /device/app/api/client-usage/report`）上报一条稳定 `featureId`（如 `feeding_day_summary_chart_open`）与运维可读中文 `description`（可含事件显示名；MUST NOT 含 `|`）的统计日志；上报 MUST 为 fire-and-forget（如 `unawaited`），MUST NOT 等待上报完成后再展示 Sheet；上报失败 MUST 静默、MUST NOT Toast。未登录会话 MUST NOT 调用上报 API（对齐 `client-usage-report`）。仅打开 Sheet 的点击 MUST 上报；未打开 Sheet 的其它点击 MUST NOT 冒充本事件。

#### Scenario: 已登录点击 chip 打开图

- **WHEN** 用户已登录且点击某日某事件汇总 chip 成功打开单日汇总图 Sheet
- **THEN** 客户端 MUST 发起一次 client-usage 上报，且 Sheet 展示 MUST NOT 因等待该上报而延迟

#### Scenario: 上报失败不影响 Sheet

- **WHEN** 上述上报因网络或业务失败
- **THEN** Sheet MUST 仍保持已打开（或正常打开），且 MUST NOT 向用户展示上报错误提示

### Requirement: 按日汇总 MUST NOT 依赖独立今日汇总挂载位

The feeding home MUST NOT mount a standalone today-summary panel between the immersive identity header and the history list for this capability. 喂养页 MUST NOT 再在沉浸身份头与历史列表之间挂载独立「今日汇总」面板作为本能力的展示入口；按日总额 MUST 仅通过日期吸顶（及本 spec 的 Sheet）呈现。

#### Scenario: 进入喂养页

- **WHEN** 用户打开喂养页且今日有有效总额
- **THEN** 身份头正下方 MUST NOT 再出现独立今日汇总条；今日总额 MUST 出现在「今天」日期吸顶中

### Requirement: 按日汇总 chip MUST 默认一行并可展开收起

When a day’s summary chips would wrap beyond one row, the sticky header MUST default to showing a single clipped row and MUST offer expand/collapse; expand/collapse MUST NOT share the chip tap that opens the day chart. 当某日汇总 chip 折行将超过一行时，吸顶 MUST **默认**只展示**一行**（超出裁切），并 MUST 在日期行右侧提供「展开」/「收起」（或等价文案）；展开后 MUST 展示全部折行，再次收起 MUST 回到一行。仅一行即可容纳时 MUST NOT 强制展示展开控件。展开态 MUST **按日独立**（滚动到另一日 MUST NOT 要求继承展开）。点击汇总 chip 打开单日详图的行为 MUST 保持不变，MUST NOT 因点展开/收起而打开 Sheet。

#### Scenario: 多行默认收起

- **WHEN** 某日 chip 全高超过一行
- **THEN** 首屏该日吸顶 MUST 仅显示一行 chip，且 MUST 可见展开入口

#### Scenario: 展开与收起

- **WHEN** 用户点击该日日期行右侧「展开」
- **THEN** 该日 MUST 显示全部 chip 行，入口变为「收起」
- **AND WHEN** 用户再点「收起」
- **THEN** MUST 回到一行裁切

#### Scenario: chip 与展开手势分离

- **WHEN** 用户点击某一汇总 chip（非展开/收起控件）
- **THEN** 客户端 MUST 仍打开单日 `TrendDayDetailChart` Sheet，MUST NOT 仅切换展开态

### Requirement: 按日 Sheet 标题 MUST 为事件名与日文案同行

The feeding per-day summary chart sheet title SHALL render as one centered line: event display name, a middle-dot separator ` · `, then the day label from `formatHistoryDaySectionLabel` (or equivalent), with the day segment in a smaller type size and vertically centered with the name. The client MUST NOT use a separate full-width day-only subtitle row beneath the event name for this chrome.

喂养按日汇总图 Sheet 标题 MUST 为**居中一行**：`{事件显示名} · {日文案}`；日文案 MUST 更小且与事件名垂直居中；日文案 MUST 使用与历史日分块相同的本地日标签规则。MUST NOT 再单独用一整行仅显示日文案作为事件名下方副标题。

#### Scenario: 今日 chip 打开

- **WHEN** 用户打开某事件「今天」的按日汇总 Sheet
- **THEN** 标题区 MUST 呈现类似 `事件名 · 今天` 的单行（日文案更小），MUST NOT 在事件名正下方再独占一行「今天」
---
---
---
---
---
---

<!-- migrated-from: home-prediction-tip-bar -->

### Requirement: Feeding home SHALL show a fixed top prediction tip bar

While the feeding `HomeScreen` is shown, the client MUST render a long-lived fixed top prediction tip bar (not the legacy tip edge-dock ball / expandable tip card). The bar MUST display at most one tip: the nearest next prediction among events that are forecast-enabled and not hero-skipped, using local `event_next_predictor` output.

喂养主页 **必须** 长期展示顶部固定预测贴士条（非 tip 球/卡）；最多 1 条「最近下一步」，来自本地预测且已过滤推演关闭与 hero skip。

#### Scenario: 展示最近下一步

- **WHEN** 存在多个可预测且推演开启、未 skip 的事件
- **THEN** 顶栏 MUST 仅展示 `nextAt` 最早的那一条（含倒计时或已超时文案）

### Requirement: History data changes MUST recompute the prediction tip

Whenever local feeding history data used for prediction changes (create/update/delete or equivalent history provider updates, including remote WS-driven changes reflected in local state), the client MUST recompute the tip from local prediction. The client MUST NOT call `/device/tip/generate` for this tip bar.

历史数据变化时 **必须** 本地重算贴士；**不得** 为此调用 tip generate SSE。

#### Scenario: CRUD 后更新贴士

- **WHEN** 用户新增、编辑或删除一条喂养历史且本地 history 状态已更新
- **THEN** 顶栏预测贴士 MUST 基于最新 history 重算

#### Scenario: 不请求 tip SSE

- **WHEN** 本机按钮路径 add 成功
- **THEN** 客户端 MUST NOT 因该成功调用 `/device/tip/generate`（或 `tipProvider.startStreaming`）

### Requirement: Empty prediction tip SHALL show 暂无预测

When no eligible next prediction exists (insufficient samples, all forecast toggles off, or all candidates skipped), the fixed tip bar MUST remain visible and MUST show the copy「暂无预测」.

无合格下一步时顶栏 **必须** 仍占位并展示「暂无预测」。

#### Scenario: 样本不足空态

- **WHEN** 本地无法对任何开启推演的事件计算出预测
- **THEN** 顶栏 MUST 显示「暂无预测」
- **AND** MUST NOT 隐藏整条占位条

### Requirement: Non-skip tip tap SHALL open smart prediction page

A tap on the tip bar outside the skip control MUST navigate the home PageView to the smart prediction page (index 0). The tap MUST NOT open Clinic/companion chat.

点击贴士非跳过区域 **必须** 进入智能预测页，**不得** 打开陪伴聊天。

#### Scenario: 点贴士进预测页

- **WHEN** 顶栏展示某预测贴士（或「暂无预测」）
- **AND** 用户点击非「跳过」热区
- **THEN** PageView MUST 切换到智能预测页（index 0）

### Requirement: Prediction tip bar SHALL show event logo and event-colored countdown

When the tip bar displays an eligible next prediction, the client MUST show that event’s logo via the shared `EventLogo` (or equivalent catalog branding) adjacent to the title, and MUST render the countdown / overdue subtitle using the event’s brand color (`colorHex` from prediction or catalog). When showing「暂无预测」or loading with no tip, the client MUST NOT require an event logo.

有合格预测时顶栏 **必须** 展示事件 logo，且倒计时/已超时文案 **必须** 使用事件品牌色；「暂无预测」等空态 **不得** 强制展示事件图。

#### Scenario: 有预测时 logo 与事件色

- **WHEN** 顶栏展示事件 A 的最近下一步
- **THEN** UI MUST 在标题旁展示 A 的 `EventLogo`（或缺省占位）
- **AND** 倒计时或已超时文案颜色 MUST 为 A 的事件色（解析失败时 MAY 回退主题 primary）

#### Scenario: 空态无强制 logo

- **WHEN** 顶栏展示「暂无预测」
- **THEN** UI MUST NOT 要求展示某一事件的 logo

### Requirement: Home prediction tip SHALL use seven-day range history store

The feeding-home fixed prediction tip（最近下一步）SHALL compute `predictAllUpcoming` / nearest tip from the isolated seven-day range history store shared with the smart prediction page and desktop widget, not from feeding-home pagination depth alone. When the range store is loading and no prior range cache exists, the tip MAY show a neutral empty/loading affordance；it MUST recompute when the range store updates after fetch or invalidation.

喂养顶栏预测贴士 **必须** 基于与预测页/小组件共享的 7 日 range store 计算，**不得** 仅依赖喂养分页已加载深度作为预测历史唯一来源。

#### Scenario: 与预测页同源历史

- **WHEN** range store 已加载完成
- **THEN** 顶栏选用的「最近下一步」MUST 基于该 store 的 history（再叠加推演开关与 skip）

#### Scenario: range 更新后重算

- **WHEN** range store 因拉取完成或历史变更失效重拉而更新
- **THEN** 顶栏 MUST 重新计算展示的预测贴士

### Requirement: Home prediction tip bar MUST NOT offer skip

The feeding-home fixed prediction tip bar MUST NOT show a「跳过」control and MUST NOT write hero-skip state from the home tip bar. Tapping the tip bar MUST still open the smart prediction page. Tip selection MAY continue to exclude events already skipped via the widget hero-skip store and forecast-disabled events.

喂养页顶部预测贴士 **不得** 展示「跳过」、**不得** 从该贴士写入 hero-skip；点击贴士 **必须** 仍进入智能预测页。选条 **可以** 继续排除小组件已 skip 与推演关闭的事件。

#### Scenario: 无跳过按钮

- **WHEN** 顶栏展示一条可预测贴士
- **THEN** UI MUST NOT 显示「跳过」按钮
- **AND** MUST NOT 因顶栏操作调用 `WidgetHeroSkipStore` / `applyWidgetHeroSkipAndRefresh`（或等价主页写 skip）

#### Scenario: 点击贴士进预测

- **WHEN** 用户点击顶栏预测贴士（任意非冲突控件区域）
- **THEN** 客户端 MUST 导航至智能预测页
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-satisfaction-survey -->

### Requirement: Survey check runs after home shell startup dialogs

The client MUST run the satisfaction survey check only after the home shell startup dialog sequence has finished notify and then version. The check MUST be owned by `UcgHomeShell` (or the bootstrap it already single-flights), MUST NOT depend on the feeding `HomeScreen` being mounted, and MUST NOT run again because of app resume or a login that happens while the shell is already mounted. 问卷检查 MUST 排在主壳启动编排的 notify 与 version 之后，由 `UcgHomeShell` 负责，不得依赖喂养页挂载，也不得因 resume 或主壳已挂载期间的登录成功而再跑一遍。

#### Scenario: 预测页着陆也会检查

- **WHEN** 已登录用户进入 `/home` 且当前页不是喂养页，notify 与 version 步骤已结束
- **THEN** 客户端 MUST 仍执行问卷门闩判断

#### Scenario: resume 不重复弹问卷

- **WHEN** 主壳仍挂载且应用 resume
- **THEN** 客户端 MUST NOT 仅因 resume 再次请求或弹出问卷

### Requirement: Feeding history cache gates the survey request

The client MUST call `GET /device/app/api/survey/current` only when the user is logged in, the current deviceNo is non-empty, and that device already has cached feeding history (in-memory home history items or `HomeHistoryStore` snapshot items). Otherwise the client MUST NOT call the API. Web MUST treat a non-empty in-memory list as sufficient when no disk snapshot exists. 已登录且当前设备已有喂养历史缓存时才允许请求问卷；否则不得发请求。

#### Scenario: 无缓存不请求

- **WHEN** 已登录但当前 deviceNo 的内存列表与磁盘快照都没有喂养记录
- **THEN** 客户端 MUST NOT 调用 survey current

#### Scenario: 有磁盘缓存则请求

- **WHEN** 内存列表尚空，但该 deviceNo 的历史磁盘快照 items 非空，且启动弹窗已结束
- **THEN** 客户端 MUST 请求 survey current

### Requirement: Sheet shows options and free-text feedback

When current returns `show=true`, the client MUST present a sheet with the intro, one row per option, and a trailing free-text field for additional comments, including when the options list is empty. The title 「满意度」 MUST remain outside the scrolling region. The intro and the option rows MUST scroll together. The comment field, the inline error, and the submit button MUST stay below that list and MUST NOT scroll away with the option rows. Each option row MUST offer exactly two mutually exclusive choices labeled 不好用 and 好用, placed on the right of the option text, and MUST NOT wrap onto a separate line under the text. A row that has no choice MUST NOT be treated as 未使用. The two choices MUST use distinct unselected frames and distinct selected fills: 不好用 MUST use the error color, and 好用 MUST use the primary color. The selected fill of a choice MUST stay in the same color family as its unselected frame. The client MUST ignore a non-zero `campaignId` when `show` is false and MUST NOT present the sheet. The text controller MUST be owned by the sheet State and disposed with that State. The comment field MUST stop further input at 1000 characters. Before submit the client MUST trim the comment and MUST NOT call submit when that trimmed text exceeds 1000 Unicode code points; it MUST show that reason above the submit button and leave the sheet open, and MUST NOT toast. The client MUST submit only the rows that have a choice, in `options` order, and MUST omit rows with no choice. Submitting with no rated row and a blank comment MUST NOT call submit and MUST show the reason above the submit button, whether or not the options list is empty. Submitting with no rated row and a non-empty comment within that limit MUST be allowed with `optionResults` empty. Submitting with at least one rated row MUST be allowed even if the comment is blank and some rows have no choice. For each rated row the client MUST append the chosen label directly to that option's `text` from the current response, with no separator, and MUST send those strings as `optionResults` in the same order as `options`. The submit body MUST use `campaignId`, `optionResults`, and `comment`, and MUST NOT include `optionIds`. Colors MUST use `AppColor` (or paired visual tokens), not hard-coded gray or white body text. `show=true` 时 MUST 用 sheet 呈现说明、每项三评与更多意见（选项可为空）。标题「满意度」MUST 不随列表滚动；说明与选项行一起滚；意见、错误和提交按钮 MUST 留在列表下方。两个评价 MUST 贴在选项文案右侧且不换到文案下一行。不好用、好用 MUST 分别使用错误色和主题色，选中实底与未选边框同一色系。没选的行 MUST NOT 当成未使用。没选的行 MUST NOT 进入 `optionResults`。一项都没选且意见为空白时 MUST NOT 提交。至少评了一行，或只写了意见，MUST 允许提交。提交体 MUST 为 `campaignId`、`optionResults`、`comment`，MUST NOT 发送 `optionIds`。每条结果 MUST 是选项原文直接连接所选中文。意见超过 1000 个 Unicode 码位、有行未评或双空时 MUST NOT 提交，并在提交按钮上方展示原因，MUST NOT toast。

#### Scenario: 只填意见可以提交

- **WHEN** current 的选项列表为空，用户在更多意见中输入非空文本并提交
- **THEN** 客户端 MUST 调用 submit，且 `optionResults` 为空数组

#### Scenario: 双空不提交

- **WHEN** 选项列表为空，意见为空白，用户点提交
- **THEN** 客户端 MUST NOT 调用 submit
- **AND** MUST 在提交按钮上方展示原因

#### Scenario: 意见超过 1000 字不提交

- **WHEN** 用户提交时，trim 后的意见超过 1000 个 Unicode 码位
- **THEN** 客户端 MUST NOT 调用 submit
- **AND** MUST 在提交按钮上方说明过长，MUST NOT toast，且 sheet MUST 仍然打开

#### Scenario: 只评部分行可以提交

- **WHEN** 选项列表非空，用户只给其中一行选出评价，意见为空白
- **THEN** 客户端 MUST 调用 submit
- **AND** `optionResults` MUST 只包含已选行，且顺序与 `options` 中这些行的顺序一致

#### Scenario: 每行已评且意见为空可以提交

- **WHEN** 每一行都选择了两个评价之一，意见为空白
- **THEN** 客户端 MUST 调用 submit
- **AND** `optionResults` MUST 与选项顺序一致，每一项为该选项原文直接连接所选的「不好用」或「好用」
- **AND** 请求体 MUST NOT 包含 `optionIds`

#### Scenario: 未选行不会变成未使用

- **WHEN** 用户只给其中一行选了「好用」，其他行未选并点提交
- **THEN** 客户端 MUST 调用 submit
- **AND** `optionResults` MUST 只有这一条，且为该选项原文直接连接「好用」
- **AND** MUST NOT 包含未选行

#### Scenario: 标题不随选项滚动

- **WHEN** 选项行超出 sheet 可视高度，用户滚动选项列表
- **THEN** 标题「满意度」MUST 仍留在可视区域
- **AND** 更多意见与提交按钮 MUST 仍留在列表下方

#### Scenario: 评价贴在行右侧

- **WHEN** sheet 展示一条选项
- **THEN** 两个评价 MUST 位于该选项文案的右侧
- **AND** MUST NOT 排到文案下一行

#### Scenario: 两种评价样式不同

- **WHEN** 用户分别选中不好用和好用
- **THEN** 两种选中实底 MUST 分属错误色和主题色
- **AND** 同一种评价的未选边框与选中实底 MUST 属于同一色系

### Requirement: Only a successful submit ends this round

The client MUST NOT store a local “already answered” flag when the user dismisses the sheet or when submit fails. After a successful submit, the client MUST close the sheet, MUST show a toast with the text 感谢您的宝贵意见, and MUST NOT show the sheet again in the same shell mount. When submit fails, the client MUST show the failure above the submit button, MUST NOT toast, and MUST keep the sheet open. Changing a row rating or the comment MUST clear that inline error. The next cold start MUST rely on the server current response. Dismissing the sheet MUST leave the user eligible for another check on a later cold start. 只有提交成功才结束本轮、关闭 sheet，并 toast「感谢您的宝贵意见」。POST 失败 MUST 在提交按钮上方展示错误，MUST NOT toast，且 sheet 保持打开。改某一行评价或改意见 MUST 清掉该行错误。关掉 sheet 或提交失败不得在本地记成已答。

#### Scenario: 关闭 sheet 下次仍可问

- **WHEN** 用户关掉问卷 sheet 且未提交成功
- **THEN** 客户端 MUST NOT 把该活动记为已完成
- **AND** 下次冷启动在缓存门闩通过时 MUST 再次请求 current

#### Scenario: 提交成功后本次不再弹

- **WHEN** submit 返回成功
- **THEN** 客户端 MUST 关闭 sheet
- **AND** MUST toast「感谢您的宝贵意见」
- **AND** 同一次主壳挂载内 MUST NOT 再次弹出该 sheet

#### Scenario: 提交失败不关 sheet

- **WHEN** submit 因网络或业务错误失败
- **THEN** 客户端 MUST 在提交按钮上方展示该失败
- **AND** MUST NOT toast
- **AND** sheet MUST 仍然打开
- **AND** MUST NOT 把该活动记为已完成

#### Scenario: 改评价清掉错误

- **WHEN** 提交失败后按钮上方已有错误，用户改了某一行的评价或改了意见
- **THEN** 客户端 MUST 清掉该行错误

### Requirement: Survey fetch is single-flight and quiet on failure

The survey GET MUST be single-flight for one shell mount, MUST NOT retry in a loop, and MUST NOT be started from a provider create/build. Failure MUST be logged through `AppDebugLog` (not raw `debugPrint` or `print`) and MUST NOT show an error dialog. 问卷 GET MUST 单次挂载只飞一次，失败静默记日志，不得无限重试。

#### Scenario: 接口失败不打断主页

- **WHEN** survey current 请求失败
- **THEN** 客户端 MUST NOT 弹出错误对话框
- **AND** MUST NOT 自动循环重试
---
---
---
---
---
---
---

<!-- migrated-from: home-shell-dialog-bootstrap -->

### Requirement: 主壳挂载 SHALL 串行编排启动级弹窗

When `UcgHomeShell` mounts after navigation to `/home`, the client SHALL run a single home-shell dialog bootstrap that sequentially awaits notify banner handling and then version update handling. The bootstrap MUST use the shell `BuildContext`, MUST NOT depend on the feeding `HomeScreen` being built or visible, and MUST coalesce concurrent invocations in the same mount into one in-flight Future (single-flight). 进入 `/home` 且主壳挂载后，客户端 **必须** 运行一次启动级弹窗编排：先完成 notify 处理（含可能的弹窗关闭），再完成 version 处理；**必须** 使用壳层 context；**不得** 依赖喂养页已构建或可见；同挂载周期并发调度 **必须** single-flight。

#### Scenario: 冷启落在预测页仍跑编排

- **WHEN** 用户冷启动进入 `/home` 且默认停在智能预测页、尚未滑到喂养页
- **THEN** 客户端 MUST 仍执行 notify→version 串行编排

#### Scenario: notify 弹出后关闭再检查 version

- **WHEN** notify 服务返回 `active=true` 且展示了可关闭公告弹窗，用户随后关闭该弹窗
- **THEN** 客户端 MUST 在该弹窗关闭之后再发起版本检查（或展示版本弹窗）

#### Scenario: 无 notify 则立刻 version

- **WHEN** notify 拉取失败、inactive、或 contentKey 已被「不再提示」
- **THEN** 客户端 MUST 不阻塞地进入版本检查步骤

#### Scenario: resume 不跑启动编排

- **WHEN** 应用从后台 resume 且主壳仍挂载
- **THEN** 客户端 MUST NOT 因 resume 再次自动运行 notify→version 启动编排

#### Scenario: 登录中途不跑启动编排

- **WHEN** 主壳已挂载期间用户从游客变为已登录
- **THEN** 客户端 MUST NOT 因此自动运行 notify 或自动 version 弹窗编排（设置中心手动「检查更新」除外）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-shell-visual-style -->

### Requirement: 主页 Scaffold 使用 shell 令牌

The home screen Scaffold background MUST use `AppVisualTokens.shellColor` and SHALL avoid any standalone AppBar color block. 主页 `Scaffold`（及同等最外层容器）背景必须使用 **`AppVisualTokens.shellColor`**，并且在主页顶部不得渲染独立 `AppBar` 分色块；顶部操作区必须与内容区共用 shell 背景语义。

#### Scenario: 切换至夜空后主页背景

- **WHEN** 用户启用夜空或深色 shell bundle 并进入主页
- **THEN** 主页最外层背景必须与 `tokens.shellColor` 一致，且与历史列表区域分层可见

#### Scenario: 主页顶部沉浸式展示

- **WHEN** 用户进入主页并查看状态栏下方头部区域
- **THEN** 头部操作区必须与内容区域连续衔接
- **AND** 不得出现独立顶栏色块或默认 `AppBar` 背景

### Requirement: 今日摘要药丸样式

The today summary panel SHALL render each total as a **pill-shaped chip** using `pillBackground` and `pillBorder` tokens, preserving fold/expand behavior and event branding colors. **今日摘要**每个总额 chip 必须为**药丸形**（Stadium 或等价），背景/描边来自 **`pillBackground` / `pillBorder`**；事件 logo 与 `resolveEventColor` 强调色必须保留；超过两行折叠/展开逻辑不得改变。

#### Scenario: 有今日数据且深色 shell

- **WHEN** 今日 `totals` 非空且 `isDarkShell` 为 true
- **THEN** chip 必须使用 pill 令牌渲染，且事件色用于图标/数值强调，不得退化为纯 `ColorScheme.primary` 扁平 Chip

#### Scenario: 折叠展开

- **WHEN** 摘要超过两行高度
- **THEN** 必须仍支持折叠与点击展开，行为与升级前一致

### Requirement: 历史按日卡片分层

History list day sections MUST be wrapped in a surface container (rounded corners, `surfaceColor`) distinct from the shell background. 历史列表按自然日分块必须置于 **`surfaceColor`** 圆角容器内（或与 design 一致的卡片层），与 shell 背景形成层次；日标题 [`HomeHistoryDateHeader`] 背景须使用 surface 语义而非仅 `themePrimaryBlend` 通栏浅色。

#### Scenario: 深色 shell 下日块

- **WHEN** 历史列表渲染某日记录块且 `isDarkShell` 为 true
- **THEN** 日块容器必须使用 `surfaceColor` 与 shell 对比可见，圆角半径须来自 tokens 或统一常量（12–16 logical px）

### Requirement: 时间轴 tile 尺寸与 logo 槽

Timeline tiles SHALL use token-aware row metrics and an enhanced EventLogo slot (padding/shadow) without changing tap, stop-timing, or WS-driven data. **时间轴行**必须使用与 tokens 一致的行高/字号区间（允许相对现网略增，如 36–38 logical px）；**EventLogo** 槽位必须有增强容器（内边距/轻阴影或描边）；点击进详情、计时停止、WS 更新逻辑**不得**改变。

#### Scenario: 最新一条强调

- **WHEN** 渲染 `fromBottom == 0` 的时间轴行
- **THEN** 时间轴圆点与字号强调规则必须与现网一致或略增强，且事件色仍来自 catalog

#### Scenario: 进行中计时停止按钮

- **WHEN** 行展示进行中计时且用户点击停止
- **THEN** 必须仍触发既有 stop 流程，不得因样式改动丢失按钮或回调

### Requirement: 按钮模式底部 elevated 面板

The button-mode event grid MUST sit on an elevated surface panel using `surfaceColor` and `panelShadow` tokens; cell layout and catalog split logic unchanged. **按钮模式**事件网格外层必须使用 **`surfaceColor` + `panelShadow`（或等价 elevation）** 的底部面板；两行横向滚动、目录对半分行、`EventLogo` + 名称 cell 结构**不得**改变；Phase 1 **不得**要求替换为 3D 图标资源。

#### Scenario: 切换到按钮模式

- **WHEN** 用户选择按钮输入模式且目录非空
- **THEN** 网格必须呈现在 elevated panel 之上，panel 与 shell 背景层次清晰

#### Scenario: 目录为空

- **WHEN** 按钮模式且目录为空
- **THEN** 必须仍展示空态文案，不得崩溃

### Requirement: 输入 dock 视觉与数据流隔离

The input mode dock SHALL align visually with the bottom panel tokens while preserving voice and button mode switching on mobile (and Web text/voice policy unchanged) and WS/history flows. **输入模式 dock** MUST 与底部 panel 视觉统一（surface/shadow）；**不得**改动语音录制、按钮 add 与历史 **WebSocket** 数据流；移动端模式切换为 **voice ↔ buttons** 轮转。

#### Scenario: 移动端两模式切换

- **WHEN** 用户在 Android/iOS 通过 dock 在语音与按钮间切换
- **THEN** 必须仍展示对应主输入 UI（语音球/事件网格），仅容器样式随 tokens 更新

#### Scenario: 历史 WS 推送新行

- **WHEN** 按钮或语音成功落库后 WS 推送新历史
- **THEN** 列表更新行为必须与升级前一致，不得依赖主题变更

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-timing-direct-add -->

### Requirement: Home page timing add SHALL start without record sheet

When the user adds a `time` event from the **home feeding page** event grid with `EventRecordIntent.add`, the client MUST submit an active timing record (`startTime` ≈ now, `endTime` unset/epoch-0, empty remark) without presenting the unified event record create sheet. The client MUST NOT apply this bypass on the prediction page (including forecast-off card taps). 「喂养页」指首页喂养事件格页面，MUST NOT 按事件名称是否为「喂养」判断。

#### Scenario: Home grid timing add direct

- **WHEN** 用户在喂养页事件格对 `eventType=time` 叶子执行新增（add）且该事件未在计时中
- **THEN** 客户端 MUST 直接发起 add 落库开计时，MUST NOT 打开统一记录 create sheet

#### Scenario: Prediction page timing add keeps sheet

- **WHEN** 用户在预测页（含关推演）对 `eventType=time` 事件执行新增（add）且未在计时中
- **THEN** 客户端 MUST 打开统一记录 create sheet，MUST NOT 走喂养页直落库捷径

#### Scenario: Active timing still blocked

- **WHEN** 喂养页点某 time 事件但该 eventId 已在计时中
- **THEN** 客户端 MUST toast 提示已在计时中，MUST NOT 再次落库，MUST NOT 打开 create sheet

#### Scenario: Home one or number still sheet

- **WHEN** 用户在喂养页对 `one` 或 `number` 事件执行 add
- **THEN** 客户端 MUST 仍打开统一记录 create sheet
---
---
---
---
---

<!-- migrated-from: home-today-event-hourly-trend-sheet -->

### Requirement: 双折线仅展示今昨两日

The system SHALL display exactly two line series in the sheet: today and yesterday for the selected event. Sheet 内 MUST 仅包含**今日**与**昨日**两条折线，不得展示周/月/季区间，且 MUST NOT 展示柱图。

#### Scenario: 今日与昨日曲线

- **WHEN** Sheet 已加载数据
- **THEN** 用户 MUST 能区分「今日」「昨日」两条折线（图例或标签），且图中 MUST NOT 包含 BarChart

### Requirement: 横轴固定 0 点至 24 点且标签数随方向变化

The system SHALL use a fixed 24-hour local-day axis from 00:00 through 24:00 with 24 data buckets, and SHALL show evenly distributed time labels per orientation. 横轴 MUST 表示本地自然日 **0:00–24:00**，数据为 **24** 个整点桶。底部时间文案 MUST 均匀分布：**竖屏 5 个**、**横屏 7 个**（文案数量，非仅 5/7 个数据点）。

#### Scenario: 竖屏横轴五档文案

- **WHEN** 设备为竖屏且 Sheet 展示图表
- **THEN** 横轴 MUST 显示 5 个均匀分布的时间文案（如 0:00、6:00、12:00、18:00、24:00 或等效五档）

#### Scenario: 横屏横轴七档文案

- **WHEN** 设备为横屏且 Sheet 展示图表
- **THEN** 横轴 MUST 显示 7 个均匀分布的时间文案

### Requirement: 纵轴按今昨最大值缩放且刻度数随方向变化

The system SHALL scale the vertical axis from zero to slightly above the maximum bucket value across both days. 纵轴 MUST 从 0 起算，上限 MUST 基于今日与昨日 24 桶中的**最大值**（建议 ×1.15 留白）。刻度文案数量：**竖屏 3 个**、**横屏 5 个**。

#### Scenario: 两日峰值决定纵轴

- **WHEN** 今日某小时值为 3、昨日某小时值为 5
- **THEN** 纵轴上限 MUST 能容纳至少 5（含留白），且两日曲线均完整可见

### Requirement: 玻璃态视觉与固定浅色文字

The system SHALL present the sheet using the same glass panel visual language as the history edit sheet with fixed light foreground text. Sheet MUST 使用 `HistoryEditGlassPanel`（或等价玻璃容器），背景为事件色暗色渐变；图表轴、标题、图例文字 MUST 使用固定浅色前景，不得因 shell 浅色主题而变为深色字。

#### Scenario: 与历史编辑 Sheet 风格一致

- **WHEN** 用户打开趋势 Sheet
- **THEN** 面板 MUST 呈现磨砂玻璃、圆角与浅色文字，与历史编辑 Sheet 视觉一致

### Requirement: 无数据时仍绘制零值折线

The system SHALL render flat zero lines when there is no qualifying data rather than hiding the chart. 当今/昨均无符合条件记录时，系统 MUST 仍绘制 **24 个值为 0** 的数据点所形成的平线，MUST NOT 用「暂无数据」替代整个图表区域。

#### Scenario: 两日皆无记录

- **WHEN** 本地与 API 均无计入记录
- **THEN** 今日与昨日折线 MUST 均在 y=0 处显示，图表区域仍可见

---
---
---
---
---
---
---
---
---
---

### Requirement: 喂养今日 chip MUST NOT 打开小时趋势 Sheet

While the feeding home shows per-day summary chips on day sticky headers, tapping those chips MUST NOT open `showHomeEventHourlyTrendSheet` (or equivalent today/yesterday hourly trend sheet) solely from that tap; the tap MUST instead open the single-day `TrendDayDetailChart` sheet defined by `home-per-day-summary-sticky`. Other trend entries (e.g. immersive header Trends → `/trends`) MAY remain.

喂养主页在日期吸顶上展示按日汇总 chip 时，点击这些 chip **不得** 仅因此打开 `showHomeEventHourlyTrendSheet`（或等价今昨小时趋势 Sheet）；该点击 **必须** 打开 `home-per-day-summary-sticky` 所定义的单日 `TrendDayDetailChart` 玻璃 Sheet。其它趋势入口（如沉浸头趋势 → `/trends`）MAY 保留。

#### Scenario: 点击按日 chip 不打开今昨小时 Sheet

- **WHEN** 用户点击喂养页某日吸顶汇总区中某一事件 chip
- **THEN** 客户端 MUST NOT 弹出今昨小时趋势玻璃态 Sheet

#### Scenario: 点击按日 chip 打开单日详图 Sheet

- **WHEN** 用户点击喂养页某日吸顶汇总区中某一事件 chip
- **THEN** 客户端 MUST 弹出内嵌 `TrendDayDetailChart` 的单日玻璃态 Sheet（该日 + 该 `eventId`）
---
---
---
---
---
---

<!-- migrated-from: home-voice-level-meter -->

### Requirement: 聆听中显示多柱响度

The system SHALL show a multi-bar loudness meter at the top-right of the home voice input area only while `_listening` is true. 系统必须在主页语音输入区**右上方**显示**多柱**响度指示器，且**仅当** `_listening == true`（已开始本次采集/聆听）时可见；`_voiceHoldActive` 但尚未进入 `_listening` 时**不得**显示。

#### Scenario: 开录后显示电平柱

- **WHEN** 用户按住说话且 `HomeScreen` 已将 `_listening` 设为 true
- **THEN** 输入区右上方必须出现多柱响度组件

#### Scenario: 非聆听中隐藏

- **WHEN** 用户未处于 `_listening`（含松手后、取消后、仅连接准备中）
- **THEN** 响度柱必须不可见

### Requirement: 真实麦克风电平驱动

The system MUST drive bar heights from real microphone loudness for cloud ASR, Vosk, and system STT engines. 柱高必须由**真实**麦克风电平驱动：云端 ASR 与 Vosk 从 PCM 流计算响度；系统 STT 必须使用 `speech_to_text` 的 `onSoundLevelChange`（或等价真电平 API），**不得**使用随机或固定节奏的假动画。

#### Scenario: 说话时段柱随音量升高

- **WHEN** 用户在 `_listening` 期间对麦克风说话且引擎正常采集
- **THEN** 多柱高度必须随说话音量增大而升高（经平滑后可见变化）

#### Scenario: 静音时柱保持低位

- **WHEN** 用户处于 `_listening` 但环境静音
- **THEN** 柱高必须处于低位（允许最小可见高度，但不得虚假剧烈跳动）

### Requirement: 取消态 error 色联动

The system SHALL use the theme error color scheme for the level bars when slide-to-cancel is active (`_slideToCancel`). 当滑出语音圆取消态（`_slideToCancel == true`）且仍处于 `_listening` 时，响度柱的颜色必须切换为与语音圆取消态一致的 **error** 色系；柱高仍必须随响度变化。取消态解除后必须恢复为正常聆听配色。

#### Scenario: 滑出圆外柱变 error 色

- **WHEN** 用户正在 `_listening` 且指针在语音圆外（`_slideToCancel` 为 true）
- **THEN** 响度柱必须使用 `ColorScheme.error`（或等价 error 色阶）绘制

#### Scenario: 滑回圆内恢复常色

- **WHEN** 用户仍在 `_listening` 但 `_slideToCancel` 恢复为 false
- **THEN** 响度柱必须恢复为正常聆听态配色（非 error）

### Requirement: 结束聆听后重置

The system SHALL hide the meter and reset level state when listening ends. 当 `_listening` 变为 false（正常结束、取消、会话失败清理）时，系统必须隐藏响度柱并将内部电平状态重置，避免影响下一轮按住说话。

#### Scenario: 松手结束后隐藏

- **WHEN** 用户结束本次按住（发送或取消）且 `_listening` 变为 false
- **THEN** 响度柱必须立即隐藏

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-voice-message-strip -->

### Requirement: 语音统一消息条

The system SHALL show voice-mode readable text (partial transcription and server reply) in one strip between history and the bottom panel, with reply over partial. 语音模式下，系统必须在历史列表与底栏 Divider 之间使用**唯一**消息条展示可读文案；优先级必须为：非空 `_chatReply` → 非空 `_partial` → 按住且无 partial 时显示「聆听中…」→ 否则不显示消息条。

#### Scenario: 有 partial 时显示转写

- **WHEN** 用户处于语音模式且 `_partial` 非空且 `_chatReply` 为空
- **THEN** 消息条必须展示 `_partial` 并随识别更新

#### Scenario: 有回复时显示回复

- **WHEN** 用户处于语音模式且 `_chatReply` 非空
- **THEN** 消息条必须展示服务端回复，且不得同时展示 `_partial`

#### Scenario: 按住尚无转写时显示聆听中

- **WHEN** 用户处于语音模式且正在按住（`_listening`）且 `_partial` 与 `_chatReply` 均为空
- **THEN** 消息条必须显示「聆听中…」，且底栏不得显示该文案

#### Scenario: 空闲时不显示条

- **WHEN** 用户处于语音模式且未按住且 `_partial` 与 `_chatReply` 均为空
- **THEN** 系统不得显示消息条

### Requirement: 语音底栏固定语音球

The voice bottom panel MUST NOT include a caption slot; the voice orb vertical position SHALL remain stable. 语音模式底栏约 220px 区域内**不得**插入 `HomeInputCaption` 或等价固定高度字幕槽；语音球必须在按住、partial 出现、回复到达全过程中保持同一垂直布局位置。

#### Scenario: 按住开始无球位移

- **WHEN** 用户从空闲状态按下语音区域开始采集
- **THEN** 底栏不得因新增字幕区域而改变语音球中心相对底栏的位置

#### Scenario: 回复到达无球位移

- **WHEN** 服务端回复写入且消息条切换为展示回复
- **THEN** 底栏语音球位置必须与回复到达前一致

### Requirement: 消息条高度与滚动

The message strip MUST support multi-line content with a maximum height cap and scrolling, consistent with partial push-up behavior. 消息条必须多行展示文案；最大高度不得超过屏高约定比例（如 30%）；超出必须可垂直滚动阅读全文。

#### Scenario: 超长 partial 可滚动

- **WHEN** `_partial` 内容高度超过消息条上限
- **THEN** 用户必须能在消息条内滚动查看完整转写

#### Scenario: 超长回复可滚动

- **WHEN** `_chatReply` 内容高度超过消息条上限
- **THEN** 用户必须能在消息条内滚动查看完整回复

### Requirement: 语音回复可展开全文

The system MUST allow opening the full server reply in a bottom sheet from the voice message strip when content exceeds the strip preview. 语音模式下，当消息条展示服务端回复且预览不足以阅读全文时，用户必须能通过点击消息条打开底部抽屉查看完整 `_chatReply`（复用既有 BottomSheet 实现）。

#### Scenario: 长回复点击展开

- **WHEN** 消息条展示服务端回复且系统判定需展开（如 strip 内存在可滚动溢出）
- **THEN** 用户点击消息条必须打开底部抽屉并显示完整回复

#### Scenario: partial 不可展开

- **WHEN** 消息条仅展示 `_partial`
- **THEN** 系统不得因点击消息条打开回复全文抽屉

### Requirement: 挤压历史区

The message strip SHALL reduce the Expanded history height when visible. 消息条可见时必须占用历史区下方的纵向空间，使历史 `Expanded` 可视高度相应减小。

#### Scenario: 消息条增高挤压历史

- **WHEN** 消息条文案变长导致条高度增加（直至上限）
- **THEN** 历史列表可视区域高度必须减小

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-voice-partial-push-up -->

### Requirement: 转写条挤压历史区

The system SHALL render live partial transcription in a dedicated strip between the history list and the bottom input panel, reducing the history Expanded height. 当语音模式存在非空转写预览（`_partial`）且尚未被服务端回复覆盖时，系统必须在**历史列表与底部固定输入区之间**展示转写条；该转写条高度必须占用纵向空间，使历史 `Expanded` 区域相应变矮（历史内容视觉上被向上推）。

#### Scenario: 按住说话 partial 增长

- **WHEN** 用户处于语音模式且 `_partial` 随识别更新变长
- **THEN** 转写条高度必须随内容增加（直至达到设计上限），且历史列表可视高度必须减小

#### Scenario: 回复到达后移除转写条

- **WHEN** `sendCommand` 返回并写入 `_chatReply`
- **THEN** 转写条必须隐藏，历史区恢复不含转写条的高度分配

### Requirement: 转写全文展示与上限

The system MUST show multi-line partial text without the 3-line caption slot limit, subject to a maximum height cap. 转写条内必须多行展示 `_partial` 全文意图（不得仅用底栏 3 行省略替代）；必须设置最大高度上限（如屏高 30%），超出部分必须可滚动阅读或等价方式访问完整文本。

#### Scenario: 中等长度 partial 完整可见

- **WHEN** `_partial` 长度在上限以内
- **THEN** 用户无需滚动即可在转写条内看到全部当前转写

#### Scenario: 超长 partial 可滚动

- **WHEN** `_partial` 高度超过转写条上限
- **THEN** 转写条必须提供垂直滚动以查看完整内容

### Requirement: 底栏不遮挡语音球

The partial strip MUST NOT be placed over the voice orb or within the fixed bottom input gesture region. 实时转写不得绘制在底部约 220px 输入区内的语音球上方；底栏该区域仅用于按住说话、滑出取消及辅助指示（响度柱等）。

#### Scenario: 转写与语音球分离

- **WHEN** 转写条可见且用户查看底部语音球
- **THEN** 转写条必须位于历史区下方、底栏 Divider 上方，不得与 132px 语音圆重叠

### Requirement: 与底栏服务端回复分工

The system SHALL keep server reply in the bottom caption slot and existing expand-via-bottom-sheet behavior. 服务端回复必须仍在底栏 `HomeInputCaption` 展示；长回复的 BottomSheet 展开行为保持不变；转写条与底栏回复不得同时展示同一 `_partial` 文案。

#### Scenario: 有 partial 时底栏不重复 partial

- **WHEN** 转写条正在展示 `_partial`
- **THEN** 底栏固定字幕槽不得再显示相同 partial 文本

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-voice-recording-diagnostics -->

### Requirement: 设置开关默认关闭

The system MUST NOT expose a user-visible settings toggle for recording diagnostics; the feature SHALL remain disabled for end users unless explicitly enabled in source code. 系统**不得**在设置页向用户展示「显示录音数据」开关；对用户而言诊断能力**必须**默认且恒为关闭，除非开发者在源码中显式启用（如将 `kRecordingDiagnosticsFeatureEnabled` 设为 `true` 并恢复设置 UI）。

#### Scenario: 设置页无诊断开关

- **WHEN** 用户打开设置中心（Android / iOS）
- **THEN** 不得展示「显示录音数据」或等价的诊断开关控件

#### Scenario: 功能关闭时主页不显示

- **WHEN** 诊断功能在源码中处于关闭状态（默认）
- **THEN** 主页不得显示录音诊断面板，即使用户本地 prefs 中 `show_recording_diagnostics` 曾为 `true`

#### Scenario: 源码启用后可读 prefs

- **WHEN** 开发者将功能开关设为启用、恢复设置 UI，且用户在设置中打开「显示录音数据」
- **THEN** 在满足云端聆听条件时必须能够显示诊断面板，且重启应用后仍保持 prefs 中的开启状态

### Requirement: 仅云端 ASR 且聆听中显示

The system MUST show the recording diagnostics panel only when diagnostics are enabled in source code, the speech engine is cloud ASR, and `_listening` is true. 录音诊断面板**仅当**源码中诊断功能已启用、当前语音识别引擎为**云端 ASR**、且 `_listening == true` 时显示；Vosk 或系统 STT 下**即使** prefs 为开启也**不得**显示。

#### Scenario: 云端聆听中显示

- **WHEN** 诊断功能已启用、prefs 为开启、引擎为云端 ASR、用户处于 `_listening`
- **THEN** 语音圆左侧必须显示诊断信息

#### Scenario: Vosk 下不显示

- **WHEN** 诊断功能已启用且 prefs 为开启，但引擎为 Vosk 且 `_listening` 为 true
- **THEN** 不得显示录音诊断面板

#### Scenario: 未聆听不显示

- **WHEN** 诊断功能已启用且 prefs 为开启，但 `_listening` 为 false
- **THEN** 不得显示录音诊断面板

#### Scenario: 功能未启用不显示

- **WHEN** 源码中诊断功能处于关闭状态（默认）
- **THEN** 即使引擎为云端 ASR 且 `_listening` 为 true，也不得显示录音诊断面板

### Requirement: 诊断字段内容

The system SHALL display format, sample rate, chunk and session avgAbs, and elapsed seconds for cloud PCM capture. 面板必须展示：**格式**（PCM16）、**采样率**（16000 Hz）、**块级 avgAbs**、**会话 avgAbs**、**时长**（秒，至少一位小数）；数值必须来自真实 PCM 采集，不得使用假数据。

#### Scenario: 块级与会话 avgAbs 同时展示

- **WHEN** 用户在云端 `_listening` 中说话且 PCM 块持续到达
- **THEN** 面板必须同时显示当前块 avgAbs 与会话累计 avgAbs，且二者可不同

#### Scenario: 时长递增

- **WHEN** 用户持续按住聆听超过 1 秒
- **THEN** 时长读数必须随时间递增

### Requirement: 不干扰语音手势

The diagnostics overlay MUST NOT block voice orb pointer handling. 诊断面板必须使用 `IgnorePointer`（或等价方式），不得阻挡语音圆按住、滑出取消等现有手势。

#### Scenario: 诊断显示时可正常按住说话

- **WHEN** 诊断面板可见且用户于语音圆上按下
- **THEN** 必须仍能正常开始聆听与结束/取消流程

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-voice-slide-cancel -->

### Requirement: 滑出语音圆取消发送

The system SHALL treat pointer release as cancel (no sendCommand) when the user held to speak but the finger was outside the voice orb circle at release, and SHALL treat release inside the circle as the normal end-of-utterance path. 系统必须在用户**按住说话**时，以主页**语音圆**（约 132px 圆形按钮区域）为界：松手时若指针在**圆外**，必须**取消**本次采集（调用 `cancelSession`），**不得**向服务端发送指令文本；松手时若指针在**圆内**，必须保持现有结束并发送（若有识别结果）的行为。

#### Scenario: 滑出圆外后松手取消

- **WHEN** 用户已在语音圆上按下并开始采集，随后将手指移出语音圆外并在圆外松手
- **THEN** 系统必须结束采集且不得调用 `sendCommand`

#### Scenario: 未滑出圆内松手发送

- **WHEN** 用户按住说话并在语音圆内松手且识别结果非空
- **THEN** 系统必须按现有逻辑提交识别文本（`sendCommand`）

### Requirement: 滑回圆内恢复发送态

The system MUST allow the user to move the finger back inside the voice orb while still holding, restoring the send-on-release state before release. 用户在**未松手**的情况下将手指**移回语音圆内**时，系统必须恢复为「松手可正常结束/发送」的状态（不得仍停留在仅可取消的状态）。

#### Scenario: 移出后移回圆内

- **WHEN** 用户先将手指移出语音圆（取消态），再在仍按住时移回圆内
- **THEN** 界面必须恢复为圆内发送态提示（如「松开结束」），且在该状态下松手必须按发送路径处理（有文本时）

### Requirement: 取消态反馈

The system SHALL provide distinct UI feedback while the finger is outside the voice orb during an active hold. 手指在圆外且仍处于按住流程时，系统必须提供与圆内不同的可见反馈（如文案「松开取消」及区别于正常的边框/颜色）。

#### Scenario: 圆外按住中的提示

- **WHEN** 用户正在按住说话且指针位于语音圆外
- **THEN** 主按钮文案必须表明松手将取消（不得仍仅显示「松开结束」）

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: home-ws-status-display -->

### Requirement: Conditional WS Status Banner Visibility

The system SHALL hide the WebSocket disconnect banner on the Home screen when the user has not yet bound a baby to their account.
当用户尚未将其账户与宝宝信息绑定时，系统必须隐藏主页上的 WebSocket 断开连接提示 Banner。

#### Scenario: Suppress banner when baby is unbound

- **WHEN** the user is on the Home screen
- **WHEN** `needsDeviceBind` is true (indicating no baby is bound)
- **WHEN** the WebSocket connection is disconnected
- **THEN** the `HomeHistoryWsStatusBanner` SHALL NOT be visible

#### Scenario: Show banner when baby is bound

- **WHEN** the user is on the Home screen
- **WHEN** `needsDeviceBind` is false (indicating a baby is bound)
- **WHEN** the WebSocket connection is disconnected
- **THEN** the `HomeHistoryWsStatusBanner` SHALL be visible

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
