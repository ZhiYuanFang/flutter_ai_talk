# history-sync

## Purpose

喂养历史 WebSocket 同步、详情编辑、格式聚合、outbox flush 与统一历史池行为。

## Requirements

<!-- migrated-from: history-detail-screen -->

### Requirement: 历史详情删除当前事件

The client SHALL 在历史详情页提供删除当前条目的操作，并在用户确认后调用网关删除接口；删除成功 MUST 关闭详情页并返回结果以便列表刷新。删除失败 MUST 向用户展示可读错误信息且保留当前页。

#### Scenario: 用户确认并删除成功

- **WHEN** 用户点击删除并确认，且网关返回成功  
- **THEN** 客户端 MUST 关闭详情页并返回「已变更」类结果供首页等刷新列表

#### Scenario: 用户取消删除

- **WHEN** 用户在确认对话框选择取消  
- **THEN** 客户端 MUST 不发起删除请求并保持当前详情状态不变

### Requirement: 事件名与动作只读、备注可编辑

The client SHALL 在详情页将事件名与动作类主信息设为只读展示；用户 MUST 能够通过独立输入编辑**备注**（`remark`）。客户端 MUST NOT 将事件名或可编辑「动作」字段与更新请求中的只读语义混用（更新请求中事件名 MUST 与原始记录一致或仅由服务端只读校验）。

#### Scenario: 保存备注修改

- **WHEN** 用户仅修改备注并保存  
- **THEN** 更新请求 MUST 携带新的 `remark`，且事件名 MUST 与进入详情时的记录一致

### Requirement: eventNumber 为 0 时可编辑开始与结束时间

The client SHALL 当 `eventNumber == 0` 时提供开始时间与结束时间的编辑能力（结束时间未设置时允许为空或与网关「0」语义一致）；保存时 MUST 在请求体中提交 `startTime` / `endTime`，且二者 MUST 为 **Unix 秒级整型时间戳**（非毫秒、非日期时间字符串）；未设置结束时 `endTime` MUST 为 `0`。

#### Scenario: 计时类记录修改起止时间

- **WHEN** 当前记录 `eventNumber == 0` 且用户修改了开始或结束时间并保存  
- **THEN** 客户端 MUST 提交对应时间字段，且不得要求用户修改事件名或动作只读区

### Requirement: eventNumber 为 1 时仅可编辑结束时间

The client SHALL 当 `eventNumber == 1` 时仅展示结束时间的编辑控件，不得展示可编辑的开始时间控件。服务端 MUST 在用户修改结束时间后将开始时间自动调整为与结束时间一致；客户端提交时 `startTime` 与 `endTime` MUST 均为 **Unix 秒级整型时间戳**（通常同为所选结束时刻的秒值）。

#### Scenario: 单次事件仅改结束时间

- **WHEN** `eventNumber == 1` 且用户修改结束时间并保存  
- **THEN** 客户端 MUST 仅提交结束时间相关字段（开始时间是否由客户端重复发送由网关约定；若网关允许省略开始时间，客户端 SHOULD 不发送误导性开始时间）

### Requirement: eventNumber 大于 1 时可编辑结束时间与用量

The client SHALL 当 `eventNumber > 1` 时提供结束时间编辑（与上条相同的后台开始时间同步语义）以及**用量**编辑（至少包含次数类数值，对应 payload 中 `eventNumber` 或与网关约定的用量字段）。保存时 MUST 提交用量相关字段与结束时间；`startTime` 与 `endTime` MUST 为 **Unix 秒级整型时间戳**。

#### Scenario: 多次计数类记录修改用量与结束时间

- **WHEN** `eventNumber > 1` 且用户修改用量或结束时间并保存  
- **THEN** 更新请求 MUST 携带新的用量数值与结束时间，且事件名与只读动作区未被用户修改

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-detail-view-mode -->

### Requirement: 详情页默认只读预览

The system SHALL open the history detail screen in a read-only preview mode and MUST NOT present editable form controls until the user explicitly enters edit mode. 系统打开历史详情页时**必须**处于**只读预览**模式；在用户明确进入编辑模式之前，**不得**展示可编辑表单控件（备注输入框、时间修改按钮、保存按钮等）。

#### Scenario: 从主页进入详情

- **WHEN** 用户从主页历史列表点击某条记录进入详情页且记录加载成功
- **THEN** 页面必须展示该条记录的只读详细信息，且不得默认聚焦或展示编辑表单

#### Scenario: 用户进入编辑

- **WHEN** 用户在预览模式点击 AppBar 上的编辑操作
- **THEN** 页面必须切换为编辑模式并展示与 `eventNumber` 类型一致的现有可编辑字段

### Requirement: 预览模式结构化展示

The system SHALL display structured read-only fields in preview mode aligned with eventNumber semantics (times, usage, duration, remark). 预览模式必须按 `eventNumber` 语义结构化展示只读字段（起止/结束时间、用量、用时、备注等），时间格式必须完整可读（如 `yyyy-MM-dd HH:mm:ss` 级别）。

#### Scenario: 计时类记录预览

- **WHEN** 记录 `eventNumber == 0`
- **THEN** 预览必须包含开始时间、结束状态或结束时间、已结束时的用时文案、备注（若有）

### Requirement: 编辑取消与未保存返回

The system SHALL allow canceling edit mode back to preview and MUST confirm when discarding unsaved edits on back navigation. 系统必须允许从编辑模式**取消**回到预览；编辑中存在未保存修改时，用户通过返回离开必须经确认后方可放弃修改。

#### Scenario: 取消编辑

- **WHEN** 用户在编辑模式点击取消且未保存
- **THEN** 必须回到预览模式并恢复为进入编辑前的字段值

#### Scenario: 编辑中返回

- **WHEN** 用户在编辑模式修改了字段并触发系统返回
- **THEN** 必须提示确认；用户确认放弃后才可离开编辑或关闭页面

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-event-add -->

### Requirement: 新增历史记录 add 接口

The client SHALL expose `addHistoryEvent` (or equivalent) calling **`POST /device/history/api/event/add`** with lowerCamelCase JSON and MUST NOT include deprecated field **`eventUnit`**. 客户端必须封装 **`POST /device/history/api/event/add`**；请求体使用 lowerCamelCase，**不得**包含 **`eventUnit`**。

#### Scenario: 请求体字段

- **WHEN** 发起 add
- **THEN** body 必须至少包含 `deviceNo`、`eventId`、`eventName`、`eventNumber`、`startTime`、`endTime`、`remark`（均为约定类型；时间为 Unix 秒）

#### Scenario: 业务失败

- **WHEN** 响应 envelope `code != 0`
- **THEN** 必须 Toast `message` 并返回失败，不得将记录视为已创建

### Requirement: eventType 到 add 载荷映射

The client MUST map catalog `eventType` to add payload as follows. 必须按目录 **`eventType`** 构造 add 体：

| eventType | eventNumber | startTime | endTime | remark |
|-----------|-------------|-----------|---------|--------|
| time | 0 | 当前时刻 | 0 | "" |
| one | 1 | 当前时刻 | 当前时刻 | "" |
| number | 用户选择 | 用户选择时刻 | 与 start 相同 | 二级页可选 |

#### Scenario: time 开始计时

- **WHEN** `eventType` 为 `time` 且通过重复校验
- **THEN** `eventNumber` 必须为 0，`endTime` 必须为 0（未结束语义）

#### Scenario: one 一次性

- **WHEN** `eventType` 为 `one`
- **THEN** `eventNumber` 必须为 1，且 `startTime` 与 `endTime` 必须为同一时刻（秒级）

#### Scenario: number 计数

- **WHEN** `eventType` 为 `number` 且用户确认二级页
- **THEN** `eventNumber` 必须为滚轮所选值（5–500），`startTime`/`endTime` 必须为所选时刻

### Requirement: add 成功后依赖 WebSocket

The system SHALL rely on the existing history WebSocket push to update the home list after add; the client MUST NOT require using the add response record id for UI insertion. add 成功后**必须**依赖既有历史 **WebSocket** 更新列表；**不得**要求用响应中的新记录 `id` 手动插入 UI。

#### Scenario: WS create 推送

- **WHEN** add 成功且 WS 推送 `create`/`update`
- **THEN** 主页历史列表必须按既有合并规则展示新记录

### Requirement: 历史 update 不再发送 eventUnit

The client MUST remove `eventUnit` from `POST /device/history/api/event/update` request bodies built by `buildEventUpdateBody`. 客户端构造 **`event/update`** 请求体时**不得**再包含 **`eventUnit`** 字段。

#### Scenario: 停止计时或详情保存

- **WHEN** 调用 `updateHistoryRecord`
- **THEN** JSON body 不得含 `eventUnit` 键

---
---
---
---
---
---
---
---
---
---
---
---
---
---

### Requirement: Feeding grid add for time and one SHALL go through the record sheet

When the feeding home event grid (or shared `handleEventGridTap` path) performs `EventRecordIntent.add` for catalog leaves with `eventType` `time` or `one`, the client MUST collect start/end/remark (and timing semantics) via the unified event-record sheet before calling the history add API. The client MUST NOT construct a silent now payload for those types solely from the grid tap. 喂养格（及共享加事件路径）对 `time`/`one` 的普通新增 MUST 经统一记录 sheet 再调 add；MUST NOT 仅因点格静默构造 now 载荷。

#### Scenario: Grid tap time not silent start

- **WHEN** 喂养页事件格点 `time` 且未在计时中
- **THEN** 客户端 MUST 先展示统一记录 sheet；用户取消时 MUST NOT 调用 add

#### Scenario: Grid tap one not silent now

- **WHEN** 喂养页事件格点 `one`
- **THEN** 客户端 MUST 先展示统一记录 sheet；用户确认后 MUST 再按 one 映射提交
---
---
---
---
---

<!-- migrated-from: history-event-square-sync -->

### Requirement: 「同步广场」开关 MUST 默认关闭、需有媒体才可开启且本地持久化

When `kHistorySquareSyncEnabled` is true, the history edit sheet SHALL show a compact "同步广场" toggle vertically centered to the left of the save button, with a small label below the switch, only when at least one image or video is selected. Default MUST be OFF when no stored preference exists. The toggle MUST be hidden entirely when no image or video is selected; the user MUST NOT be able to turn sync ON without media. When the user removes all media, sync MUST auto-turn OFF and the toggle MUST be hidden. Preference MUST persist locally per history record id. On save, if sync is ON but media is empty, the client MUST treat sync as OFF. When opening a record with no media, stored ON preference MUST be forced OFF until media is added. Save with sync ON MUST run UCG create/update post side effects per existing square-sync rules; local media cache MUST still apply when media is present.

当 `kHistorySquareSyncEnabled` 为 true 时，有媒体才展示「同步广场」开关、默认关、本地持久化；同步开启保存时 **必须** 按既有规则触发 UCG 发帖/更新副作用。

#### Scenario: 闸门翻回后有媒体可展示开关

- **WHEN** `kHistorySquareSyncEnabled` 为 true 且用户已选至少一张图片或视频
- **THEN** 「同步广场」开关 MUST 展示且无已存偏好时默认为关闭

#### Scenario: 同步开启可发帖

- **WHEN** 开关为 ON、记录含媒体且用户保存成功
- **THEN** 客户端 MUST 允许走 UCG create/update 同步路径（并仍可写本地媒体缓存）

### Requirement: 同步开启保存 MUST 发布或更新 UCG 帖子

When sync is ON and JWT `sub` is non-zero, save MUST compress media to UCG limits, upload via presign pipeline, invoke the UCG location consent flow, and call `createPost` (no `postId`) or `updatePost` (existing `postId`) with a formatted post caption: line 1 `{babyName}的{eventName}`, line 2 the remark when non-empty (joined by `\n`). Baby name MUST come from settings baby profile nickname; event name MUST prefer event catalog lookup by `eventId`, else `HistoryRecord.eventName`, with empty resolving to `未知事件`. When baby nickname is missing or placeholder (`未绑定宝宝ID` / `待设置`), line 1 MUST use `宝宝` as `{babyName}`. Returned coordinates when granted MUST be passed as lat/lng on create/update; denial MUST NOT block sync publish.

当「同步广场」开启且 JWT `sub≠0` 时，保存 MUST 压缩上传媒体、走 UCG 定位同意流程，并调用 `createPost`/`updatePost`；caption 格式不变；有坐标则传入 lat/lng；拒绝定位 MUST NOT 阻断同步发帖/更新。

#### Scenario: 首次同步发帖

- **WHEN** 用户保存且同步开启、`postId` 为空、已选媒体且 `sub≠0`
- **THEN** 客户端 MUST 上传媒体、执行定位同意、调用 `createPost`，成功后 MUST 将返回的 `postId` 合并进本地历史记录

#### Scenario: 再次编辑已同步记录

- **WHEN** 用户保存且同步开启、记录含非空 `postId`、已调整媒体或备注
- **THEN** 客户端 MUST 执行定位同意并调用 `updatePost` 更新对应帖子

#### Scenario: 同步 caption 含宝宝与事件名

- **WHEN** 用户保存且同步开启、宝宝 nickname 为「小明」、事件名为「喂奶」、备注为「120ml」
- **THEN** `createPost` / `updatePost` 的 `text` MUST 为 `小明的喂奶\n120ml`（第一行 `{宝宝名}的{事件名}`，第二行备注）

#### Scenario: 无备注时 caption 仅一行

- **WHEN** 用户保存且同步开启、备注为空
- **THEN** 帖子 `text` MUST 仅为 `{宝宝名}的{事件名}` 一行，且 MUST NOT 追加空第二行

#### Scenario: sub 为零不得调用 UCG API

- **WHEN** 用户保存且同步开启但 JWT `sub=0`
- **THEN** 客户端 MUST 展示绑定微信提示，且 MUST NOT 调用 `createPost` / `updatePost` / `deletePost`

#### Scenario: 不得以 unionid 拦截

- **WHEN** 用户 `sub≠0` 但未绑定 WeChat unionid
- **THEN** 客户端 MUST 允许 UCG 同步流程，且 MUST NOT 因 unionid / `isWxBound` 单独拦截

#### Scenario: 拒绝定位仍完成同步

- **WHEN** 用户开启同步保存且在定位同意流程中拒绝
- **THEN** 客户端 MUST 仍调用 `createPost` 或 `updatePost`（无 lat/lng）
- **AND** 历史保存与 `postId` 回写 MUST 照常完成

### Requirement: 曾同步后关闭同步 MUST 删除 UCG 帖子

When the user turns sync OFF and saves a record that previously had a `postId`, the client MUST call `deletePost` and clear the association.

当用户将「同步广场」关闭并保存一条**曾有关联 `postId`** 的记录时，客户端 MUST 调用 `deletePost` 删除 UCG 帖子，并 MUST 清除本地 `postId` 关联。

#### Scenario: 关闭同步删帖

- **WHEN** 用户将同步开关从开改为关并保存成功，且记录原有 `postId`
- **THEN** 客户端 MUST 调用 `deletePost(postId)`，且本地记录 `postId` MUST 置空

#### Scenario: 关闭同步后仅本地缓存

- **WHEN** 用户关闭同步并保存且含新媒体
- **THEN** 客户端 MUST 将媒体写入本地 documents 映射（见 `event-media-local-cache`），且 MUST NOT 创建新 UCG 帖子
---

### Requirement: History square sync local video upload SHALL use ucgUploadLocalVideo

When `AppEnv.ucgVideoUploadEnabled` is `true`, saving a history record with「同步广场」enabled and a new local video in media, the client MUST upload that video via `ucgUploadLocalVideo` (v1) before `createPost`/`updatePost`. When `ucgVideoUploadEnabled` is `false`, the history edit sheet MUST NOT allow picking new local video; if sync is ON with only images, behavior MUST unchanged; if user somehow has local video pending, save MUST skip video upload and MUST surface a user-visible message rather than calling ffmpeg or raw upload.

当上传开关为 true 且同步广场开启含新本地视频时，MUST 经 `ucgUploadLocalVideo` v1 上传后再发帖。为 false 时 MUST NOT 允许选本地视频；含图同步 MUST 仍可用；不得调用已移除的客户端转码。

#### Scenario: Sync square upload uses v1 gate

- **WHEN** 用户在历史编辑保存且同步开启、含本地视频且 `ucgVideoUploadEnabled` 为 true
- **THEN** `_uploadHistoryMedia` MUST 调用 `ucgUploadLocalVideo`
- **AND** MUST 使用 `transform_version` `v1`

#### Scenario: Upload disabled blocks history local video pick

- **WHEN** 用户打开历史编辑媒体选择且上传开关为 false
- **THEN** MUST NOT 提供录像或相册选视频
- **AND** 用户 MUST 仍可添加图片

#### Scenario: Upload disabled skips local video on save

- **WHEN** 同步开启但媒体含本地视频且上传开关为 false
- **THEN** Client MUST NOT 调用 `ucgUploadLocalVideo`
- **AND** MUST 提示视频上传暂未开放或等价文案
- **AND** MAY 仍同步图片部分（若存在）
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-event-unit -->

### Requirement: 事件主档与历史行 MUST 持久化单位字段

The system SHALL store optional measurement units on `event.unit` and denormalized `history.event_unit` at write time. List and WebSocket history payloads MUST expose `eventUnit` (camelCase). 系统必须在事件主档与历史行持久化可选单位；列表与 WS 推送 MUST 返回 `eventUnit`。

#### Scenario: 客户端 add 不传 eventUnit 时服务端反规范化

- **WHEN** Flutter 调用 `POST /device/history/api/event/add` 且 body 不含 `eventUnit`，且对应 `eventId` 主档 `unit=ml`
- **THEN** 新 history 行 `event_unit` SHALL 为 `ml`，且 list/WS 响应 `eventUnit` SHALL 为 `ml`

#### Scenario: 事件 options 含 unit

- **WHEN** 客户端请求 `GET /device/history/api/event/options`
- **THEN** 每条事件 JSON MUST 含 `unit` 字段（无单位时为空串或省略）
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-expect-fields -->

### Requirement: Client SHALL stamp optional expect fields only on history add

On constructing a history **add** body for `POST /device/history/api/event/add` (via `buildEventAddBody` or equivalent), the client MUST NOT set `expectStartTime` / `expectEndTime` / `expectAmount` from the live cached next prediction (`smartPredictions` / `HistoryExpectStamp.fromPrediction` of the current tip). The add body MUST omit those keys unless a future explicit product path requires otherwise; the authoritative stamp for a record’s expect* MUST come from the post-mutation anchor-chain + `expect-batch` pipeline. The client MUST NOT include `expectStartTime`, `expectEndTime`, or `expectAmount` on timing **stop** or other history **update** bodies used for actual field edits. After a successful history add/update/stop (or equivalent mutation that changes occurrence order), the client MUST schedule the silent post-mutation pipeline which MAY persist expect* via the dedicated expect-batch API (Go twin). User edits to actual times/amount MUST NOT embed expect* in the CRUD update body.

构造历史 **add** body 时，客户端 MUST NOT 用当前缓存的下次预报（live tip / `fromPrediction`）写入三 expect 键；add 默认 MUST 省略。记录 expect* 的权威写入 MUST 来自突变后锚点链 + `expect-batch`。停表及其它改实际字段的 **update** body MUST NOT 含三 expect。add/update/stop 成功后 MUST 调度静默管线，MAY 经 expect-batch 持久化 expect*。用户改实际时间/用量 MUST NOT 在 CRUD update body 内嵌 expect*。

#### Scenario: Add does not stamp live nextAt

- **WHEN** 用户 add 且当时 live 预报 `nextAt` 可用
- **THEN** add body MUST NOT 因该 live 预报而包含 `expectStartTime` 等于该 `nextAt`

#### Scenario: Timing stop does not send expect fields

- **WHEN** 用户停止计时并 update `endTime`
- **THEN** update body MUST NOT 包含 `expectStartTime` / `expectEndTime` / `expectAmount`

#### Scenario: Add without pipeline yet omits expect fields

- **WHEN** add 刚成功且静默管线尚未完成 expect-batch
- **THEN** 该行 MAY 暂无 expect*，且 add 请求本身 MUST NOT 要求含 expect* 键

### Requirement: Local history cache SHALL preserve expect fields

The client MUST retain `expectStartTime` / `expectEndTime` / `expectAmount` inside `HistoryRecord.rawPayload` when ingesting server maps and MUST NOT strip them on WebSocket upsert/merge. Local persistence equality checks MUST treat changes to these keys as content changes. Values MUST round-trip types consistently with the server (times as int seconds; amount as num/double).

客户端解析服务端 map 时 MUST 保留 rawPayload 中的三 expect 键；WS upsert MUST NOT 剥除。磁盘相等性 MUST 将上述键变化视为内容变化。时间按整秒、用量按浮点与服务器一致往返。

#### Scenario: WS upsert keeps expectStartTime

- **WHEN** 记录含 `expectStartTime` 且 WS upsert 同 id 仍带该字段
- **THEN** 内存/磁盘 MUST 仍可读到 `expectStartTime`

#### Scenario: List round-trips expectAmount float

- **WHEN** list/WS 回传 `expectAmount` 为小数（如 `120.5`）
- **THEN** 本地 rawPayload MUST 可读出等价浮点（MUST NOT 仅保留截断整数）

### Requirement: Accuracy consumers SHALL use only rows with expect fields and MUST NOT replay

Downstream prediction-accuracy features MUST score only rows with usable **stored** `expect*` (at minimum usable `expectStartTime` unless narrowed later). The client MUST NOT invent expect* solely in memory for scoring on rows that lack stored fields. The client MAY compute expect* via the interval predictor for the purpose of **persisting** them through expect-batch after a history mutation; after persistence, those stored fields MAY be scored.

下游准确度 MUST 仅计有可用**已存** expect* 的行；MUST NOT 对缺字段行仅内存重放伪造后计分。突变后 MAY 用间隔预测计算并经 expect-batch **持久化**；持久化后 MAY 计分。

#### Scenario: Legacy row without expect is not a score sample

- **WHEN** 记录三 expect 字段皆空
- **THEN** 准确度 MUST NOT 将其作对照样本
- **AND** MUST NOT 仅内存重放填假 expect* 后计分

#### Scenario: Persisted anchor-chain expect may be scored

- **WHEN** 静默管线已通过 expect-batch 为某行写入 `expectStartTime`
- **THEN** 准确度 MAY 将该行作对照样本

### Requirement: Client SHALL persist expect chains via expect-batch after mutation

After a successful history mutation, when the silent pipeline has computed expect stamps for one or more history ids in a prediction bucket (previous tip → predict next for this row, then cascade to later rows; first row in bucket with no previous tip MUST omit expect), the client MUST submit those stamps to `POST /device/history/api/event/expect-batch` rather than N ordinary update calls. When the patch list is empty, the client MUST NOT call expect-batch. When the patch list is non-empty, each HTTP request MUST contain between 1 and 200 items inclusive; if more than 200 patches exist, the client MUST send sequential chunked requests of at most 200 items each. The client MUST treat a well-formed batch as successful only when the response body has `{ "ok": true }` (aligned with the Go twin’s per-item partial-success semantics: HTTP 200 may accompany `{ "ok": false }` when no item was updated; there are no per-item results). The client MUST NOT use live tip cache as the stamp source for those items.

突变后静默管线按桶锚点链算出若干 id 的 expect 后，客户端 MUST 提交至 `POST /device/history/api/event/expect-batch`（非 N 次普通 update）。补丁为空时 MUST NOT 调用该接口。非空时每次请求 items 条数 MUST 在 1…200；超过 200 MUST 串行切批。成功 MUST 仅当响应 `{ "ok": true }`（对齐 Go 逐条部分成功：合法 batch 可为 HTTP 200 且 `{ "ok": false }` 表示全未写上；无 per-item results）。无前驱的桶首行 MUST 省略 expect。MUST NOT 用 live tip 缓存作为戳源。

#### Scenario: Cascade batch after supplement in the middle

- **WHEN** 用户在同桶时间轴中间补记一条且锚点链为该条与后续算出 expect
- **THEN** 客户端 MUST 经 expect-batch 提交这些 id 的 expect 字段（单次或按 ≤200 切批）
- **AND** MUST NOT 依赖 live `smartPredictions` nextAt 作为这些戳

#### Scenario: Bucket-first row omits expect

- **WHEN** 某预测桶按时间序的第一条记录参与锚点链
- **THEN** 管线 MUST NOT 为该条产出 expectStartTime 补丁（省略）

#### Scenario: Empty patches skip expect-batch HTTP

- **WHEN** 锚点链本趟未产出任何 expect 补丁
- **THEN** 客户端 MUST NOT 调用 expect-batch（避免空 items→400）
- **AND** 本步 MUST 可视为成功空跑（resume 游标按调度器成功规则清理）

#### Scenario: More than 200 patches are chunked

- **WHEN** 本趟补丁条数大于 200
- **THEN** 客户端 MUST 串行发送每批至多 200 条的 expect-batch
- **AND** 任一批非 `{ "ok": true }` MUST 使本趟 expect 步骤失败

#### Scenario: HTTP 200 with ok false is not success

- **WHEN** expect-batch 合法请求返回 HTTP 200 且 body 为 `{ "ok": false }`
- **THEN** 客户端 MUST 将该响应视为 expect 步骤失败
- **AND** MUST NOT 仅因 HTTP 200 清空 resume 游标

### Requirement: Client SHALL handle expect-batch failure without clearing resume or looping forever

When expect-batch fails (transport error, non-success HTTP including empty/over-limit 400, response `{ "ok": false }` on HTTP 200, or a chunk that is not `{ "ok": true }`), the client MUST NOT clear the persisted resume cursor, MUST log the failure observably, and MUST apply side-effect HTTP failure circuit-breaking so consecutive failures do not tight-loop retry without a reset condition (new substantive history mutation, session reset, or an allowed feeding-page resume re-entry after breaker reset rules). The client MUST NOT treat the failed batch as authoritative stored expect* for accuracy. Later pipeline steps (latest / local predict / pending / ETA) MAY still run; their success MUST NOT clear the resume cursor. When the server returns `{ "ok": true }` after per-item partial success, the client MAY clear the resume cursor for that successful run; skipped rows without expect* MAY be repaired on a later mutation when the anchor chain re-emits unequal patches.

expect-batch 失败时（含传输错、400、HTTP 200 且 `{ok:false}`、切批非 ok），客户端 MUST NOT 清空 resume，MUST 可观测记日志，MUST 做失败熔断以避免无界紧循环重试。MUST NOT 把失败批次当作已存 expect*。后续 latest/预测/pending/ETA MAY 仍执行；其成功 MUST NOT 清 resume。服务端 `{ok:true}`（可能含逐条部分成功）时本趟 MAY 清 resume；被跳过仍缺 expect* 的行 MAY 在后续突变重算补洞。

#### Scenario: Expect-batch HTTP failure keeps resume cursor

- **WHEN** 静默管线已写入 resume 游标且 expect-batch 返回失败（含 `{ok:false}`）
- **THEN** resume 游标 MUST 仍保留
- **AND** 客户端 MUST NOT 因该失败向用户阻塞已完成的 CRUD UX

#### Scenario: Circuit breaker stops tight retry after repeated failures

- **WHEN** 同一会话内 expect-batch 连续失败达到熔断阈值且无 reset
- **THEN** 调度器 MUST NOT 继续对 expect-batch 做无界自动紧接重试
---
---
---
---
---

<!-- migrated-from: history-fly-visible-landing -->

### Requirement: 可见页共享落库飞入编排

The client MUST use a single fly-animation implementation (center pop then shrink toward a landing point) for history landing feedback on both the feeding page and the smart prediction page. Each visible page MUST supply only a landing-target resolver (prepare + measure); the pages MUST NOT duplicate the animation motion logic. 客户端 MUST 用**同一套**飞入实现（屏中心放大后缩小落向落点）服务喂养页与智能预测页；各可见页 MUST 仅提供落点解析（prepare + measure），MUST NOT 复制动画轨迹逻辑。

#### Scenario: 喂养与预测共用 Overlay 实现

- **WHEN** 喂养页与预测页均需展示落库飞入
- **THEN** 系统 MUST 复用同一飞入 Overlay（或等价共享组件）
- **AND** MUST 仅通过不同 LandingTarget 区分落点

### Requirement: 仅当前可见页飞入

When History WebSocket/SSE delivers a history mutation, the client MUST attempt the fly animation only if the home PageView current page is feeding or smart prediction. Other pages (including UCG) MUST NOT play the fly animation for that signal. 当 History WS/SSE 推送历史变动时，客户端 MUST 仅在主页 PageView 当前页为喂养或智能预测时尝试飞入；其它页（含 UCG）MUST NOT 播放该次飞入。

#### Scenario: 用户在预测页

- **WHEN** 当前页为智能预测且收到历史变动
- **THEN** 系统 MUST 在预测页尝试飞入（落点为预测卡 logo）

#### Scenario: 用户在喂养页

- **WHEN** 当前页为喂养且收到历史变动
- **THEN** 系统 MUST 在喂养页尝试飞入（落点为历史行 logo）

#### Scenario: 用户在 UCG 页

- **WHEN** 当前页为 UCG 且收到历史变动
- **THEN** 系统 MUST NOT 播放落库飞入动画

### Requirement: 预测落点为对应卡片当前 logo

For a history record mutation while the prediction page is visible, the landing point MUST be the global center of the prediction card logo slot for the record's root prediction row, using whatever EventLogo is currently displayed in that slot (root or leaf timing chrome). If the card is off-screen, the client MUST scroll it into view before measuring. 预测页可见时，落点 MUST 为该 record 对应 root 预测行卡片上**当前展示** logo 槽的全局中心（根图或计时叶子图）；若卡不在屏内，客户端 MUST 先滚入可视再测锚。

#### Scenario: 网格计时中叶子图

- **WHEN** 对应预测卡处于计时中 chrome 且标题旁展示叶子 EventLogo
- **THEN** 飞入落点 MUST 为该当前展示 logo 的中心

#### Scenario: 卡在瀑布流下方

- **WHEN** 对应预测卡初始不在可视区域
- **THEN** 系统 MUST 先自动滚动使该卡 logo 锚点可见
- **AND** 再启动飞入动画

### Requirement: 无可用锚点则不飞入

If prepare/measure cannot obtain a usable on-screen landing anchor for the current page, the client MUST NOT start the fly animation (MUST NOT fake a center-only landing as success feedback). 若当前页无法测得可用屏内落点锚点，客户端 MUST NOT 启动飞入（MUST NOT 以仅中心展示冒充落库反馈）。

#### Scenario: 删除后无历史 logo

- **WHEN** WS 推送删除且喂养页历史行 logo 已不存在
- **THEN** 系统 MUST NOT 播放飞入动画

#### Scenario: 无对应预测卡

- **WHEN** 预测页可见但找不到该 record 对应的预测卡锚点
- **THEN** 系统 MUST NOT 播放飞入动画

### Requirement: 预测页 MUST 由壳层唯一 Overlay 承接飞入请求

When the smart prediction page is the home PageView current page and `historyEventFlyRequestProvider` emits a request with `targetPage` equal to prediction, the home shell KeepAlive wrapper for prediction MUST mount the shared history fly Overlay (same implementation as feeding) with a `PredictionCardFlyLanding` resolved from the request `rootEventId` logo anchor. The smart prediction screen content MUST NOT mount a second fly Overlay for the same request. If animations are disabled or no usable logo anchor exists after prepare/measure, the client MUST NOT play a fake center-only animation and MUST clear or complete the fly session. 当智能预测为当前主页且飞入请求的 `targetPage` 为预测时，主页壳层预测 KeepAlive MUST 挂载与喂养共用的历史飞入 Overlay，落点为请求 `rootEventId` 对应预测卡 logo；预测页内容 MUST NOT 再挂第二层飞入 Overlay。若系统关闭动画或 prepare/measure 后无可用锚点，MUST NOT 以仅中心动画冒充，并 MUST 结束该次飞入 session。

#### Scenario: 预测页收到飞入请求仅播一次

- **WHEN** 当前页为智能预测且发出 `targetPage=prediction` 的飞入请求
- **AND** 对应 root 预测卡 logo 锚点可测得
- **THEN** 系统 MUST 播放共享飞入动画恰好一次并落向该 logo

#### Scenario: 无锚点不飞

- **WHEN** 预测页收到飞入请求但找不到可用 logo 锚点
- **THEN** 系统 MUST NOT 播放飞入动画

### Requirement: 预测页飞入 MUST 在行重排布局后再测锚开播

When the smart prediction page is visible and a history mutation triggers the shared fly animation, the client MUST allow the prediction row list to update and lay out from the new history (including `nextAt` reordering) before locking the fly landing end point and starting the motion toward that point. The client MUST NOT freeze prediction row order for the duration of the fly as the primary strategy for this requirement (feeding-page history freeze MAY remain unchanged). 当智能预测页可见且历史变动触发共享飞入时，客户端 MUST 先让预测行列表按新历史完成更新与布局（含按 `nextAt` 重排），再锁定飞入落点并开播；MUST NOT 以「飞入全程冻结预测行序」作为本需求的主策略（喂养页历史冻结 MAY 保持不变）。

#### Scenario: 加事件导致卡片换位后落点跟新位

- **WHEN** 用户在预测页导致历史 upsert，且对应根事件预测卡因 `nextAt` 变化而换位
- **THEN** 飞入动画的落点 MUST 为重排布局后该卡当前 logo 的全局中心（不得明显落在换位前的旧槽）

#### Scenario: 延迟仅影响开播不推迟落库

- **WHEN** History WS 推送 upsert
- **THEN** 本地历史 MUST 仍立即应用变更
- **AND** 仅预测向飞入的测锚/开播 MUST 发生在随后的布局稳定窗口之后
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-format-and-detail -->

### Requirement: 历史主行展示格式

The system SHALL render each history row’s primary label as the string **`{事件名}:{动作}`**, using repository-provided `eventName` and `action` (or mapped equivalents). The system SHALL use an explicit placeholder when either part is missing (e.g. `未知事件:未命名动作`).

#### Scenario: 完整字段展示

- **WHEN** 一条历史记录包含事件名「喂奶」与动作「新增 120ml」
- **THEN** 列表主文案必须展示为 `喂奶:新增 120ml`（全角/半角冒号以实现为准，须全应用一致）

#### Scenario: 缺失字段占位

- **WHEN** 事件名为空而动作非空
- **THEN** 主文案仍必须可读且不得留空，须使用约定占位事件名

### Requirement: 点击进入详情二级页

The system SHALL navigate to a dedicated secondary screen when the user activates a history row, carrying enough identity to load that record.

#### Scenario: 从主页进入详情

- **WHEN** 用户在主页历史列表点击一条记录
- **THEN** 应用必须打开历史详情路由并展示该记录详情

### Requirement: 详情页手动编辑与保存

The system SHALL allow editing record fields on the detail screen (至少包含动作描述或与后端对齐的可编辑字段) and SHALL persist updates through the feed/history repository contract.

#### Scenario: 保存后列表同步

- **WHEN** 用户在详情页修改内容并成功保存
- **THEN** 返回主页后列表中对应行必须反映更新后的 `{事件名}:{动作}` 文本

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-hourly-dual-day-aggregation -->

### Requirement: 先本地聚合后 API 刷新

The system MUST render hourly series from local history first, then refresh from the piece API when available. 系统 MUST **先**使用 `homeHistoryProvider`（或等价）已加载的 `HistoryRecord` 列表聚合今/昨 24 桶并立即绘图，**再**异步请求 `GET /device/history/api/piece`（昨日 0:00 至今日 23:59:59 本地）刷新两条序列。

#### Scenario: 打开 Sheet 即时本地曲线

- **WHEN** 用户打开趋势 Sheet 且本地已有部分历史
- **THEN** 系统 MUST 在不等待网络的情况下先展示基于本地的折线

#### Scenario: API 成功后更新

- **WHEN** piece 请求成功返回
- **THEN** 系统 MUST 用 API 映射结果替换或更新今/昨序列并重绘图表

#### Scenario: API 失败保留本地

- **WHEN** piece 请求失败
- **THEN** 系统 MUST 保留本地曲线并 MUST NOT 清空已为本地数据绘制的图表

### Requirement: 未结束计时不计入小时桶

The system MUST exclude active timing records from hourly aggregation using the same rule as today totals. 进行中计时（`eventNumber==0` 且 `endTime` 按 `historyInstantUnset` 未设置）MUST NOT 计入小时分桶，规则 MUST 与 `countsTowardTodayTotal` 一致。

#### Scenario: 进行中计时被排除

- **WHEN** 某事件存在未结束计时记录
- **THEN** 该记录 MUST NOT 增加任何小时桶的数值

### Requirement: 24 整点桶与趋势中心度量一致

The system SHALL produce 24 hourly buckets per local calendar day using the same metric semantics as the trends center. 每个本地自然日 MUST 输出 **24** 个整点桶（0–23 时）。桶内数值 MUST 使用 `historyRecordMetric`（计时→小时，计数→次数）；分桶键 MUST 为记录 `startTime` 所在整点，同小时多条 MUST **相加**（与 `fillTrendBucketsHourlyToday` 语义一致）。

#### Scenario: 固定 24 桶含未来小时

- **WHEN** 聚合「今日」且当前时间为 15:30
- **THEN** 系统 MUST 仍输出 0–23 时共 24 桶，16–23 时无记录则为 0

#### Scenario: 昨日完整 24 桶

- **WHEN** 聚合「昨日」
- **THEN** 系统 MUST 输出昨日 0:00–23:00 共 24 桶

### Requirement: piece 映射与事件过滤

The system SHALL map piece API records to trend points and filter by event id before bucketing. 从 piece 返回的每条记录 MUST 经 `trendPointFromPieceJson`（或等价）映射；MUST 仅保留与所选 `eventId` 匹配的记录后再分日、分桶。

#### Scenario: 单次请求覆盖两日

- **WHEN** 客户端请求 piece 且 `startTime`/`endTime` 覆盖昨日 0:00 至今日 23:59:59
- **THEN** 客户端 MUST 能在一次响应中拆分出今、昨两日序列而无需强制两次请求（实现允许两次请求，但规格推荐单次）

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-line-display -->

### Requirement: 历史单行文案分支（eventNumber 与 endTime）

The client SHALL 按 `eventNumber` 与「结束时间是否为零」选择展示模板，且所有时间片段 MUST 先经「相对时间展示」规则格式化后再拼入文案。字段缺失、`null`、空字符串或解析为 Unix 秒 `0` 的结束时间 MUST 视为「`endTime` 为 0」。

#### Scenario: eventNumber 为 1 且带备注

- **WHEN** `eventNumber == 1` 且 `remark` 去空白后非空  
- **THEN** 主文案 MUST 为 `{格式化(endTime)}:{eventName}({remark})`（括号与备注字面输出）

#### Scenario: eventNumber 为 1 且无备注

- **WHEN** `eventNumber == 1` 且 `remark` 为空  
- **THEN** 主文案 MUST 为 `{格式化(endTime)}:{eventName}`（不得输出空括号）

#### Scenario: eventNumber 大于 1

- **WHEN** `eventNumber > 1`  
- **THEN** 主文案 MUST 为 `{格式化(endTime)}:{eventName}->{eventNumber}`（`->` 为字面）

#### Scenario: eventNumber 为 0 且未结束（开始计时）

- **WHEN** `eventNumber == 0` 且 `endTime` 按上条视为 0  
- **THEN** 主文案 MUST 为 `{格式化(startTime)}:{eventName} -> 开始计时`（`->` 为字面）

#### Scenario: eventNumber 为 0 且已结束（展示用时）

- **WHEN** `eventNumber == 0` 且 `endTime` 大于 0（已设置结束时间）  
- **THEN** 主文案 MUST 包含 `{格式化(endTime)}`、`{eventName}`、「`-> 用时`」字面及用时文案；用时为 `endTime` 与 `startTime` 的时间差。若用时 **满 1 小时**，MUST 以「小时 + 分钟」形式展示（例如「1小时3分钟」）；若 **不满 1 小时且至少 1 整分钟**，MUST **仅展示分钟**（例如「5分钟」）；若 **不足 1 分钟（含 0 分钟）**，用时文案 MUST 为「不足 1 分钟」。字面顺序 MUST 为「`{格式化(endTime)}:{eventName}-> 用时{用时文案}`」。

### Requirement: 相对时间展示（今日 / 昨天 / 今年 / 其它）

The client SHALL 以设备本地时区与本地自然日为锚，将某一绝对时间格式化为列表用短串：今日仅 **时:分**；昨日为 **昨天时:分**；今年内既非今日也非昨日为 **月日 时:分**；其它年为 **年月日 时:分**（月日年具体分隔符在实现中固定并与设计一致）。

#### Scenario: 今日记录

- **WHEN** 该时间落在与「当前时间」同一本地日历日  
- **THEN** 格式化结果 MUST 仅含当日 **时:分**（前导零策略在实现中固定）

#### Scenario: 昨日记录

- **WHEN** 该时间为本地日历的「昨天」  
- **THEN** 格式化结果 MUST 以 **昨天** 前缀加 **时:分**

#### Scenario: 今年非今昨

- **WHEN** 该时间与当前时间处于同一公历年且非今日、非昨日  
- **THEN** 格式化结果 MUST 含 **月与日** 及 **时:分**

#### Scenario: 其它年份

- **WHEN** 该时间与当前时间不在同一公历年  
- **THEN** 格式化结果 MUST 含 **年、月、日** 及 **时:分**

### Requirement: 事件名与备注的排版层级

The client SHALL 在历史列表（及复用同一组件的同类入口）中，对 `eventName` 使用相对正文 **更大字号且字重加粗**；对 `remark` 使用相对 **更小字号**；同一条内其它字面（时间、箭头、次数、用时等）使用默认正文样式，除非规格另有说明。

#### Scenario: 含备注的单次事件行

- **WHEN** 渲染 `eventNumber == 1` 且 `remark` 非空的行  
- **THEN** `eventName` MUST 比同条内默认文本更粗更大；`remark` MUST 比 `eventName` 更小且不加粗于 `eventName` 之上

#### Scenario: 无备注行

- **WHEN** 任意分支不产生 `remark` 片段  
- **THEN** 不得渲染空白备注占位；`eventName` 仍 MUST 满足加粗加大规则

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-outbox-flush -->

### Requirement: 历史 Outbox MUST 在 WS 就绪时静默 flush

The client MUST defer `POST /device/history/api/event/add` for button-path optimistic rows while `isHistoryWebSocketReady` is false, MUST flush queued operations on each rising edge of `isHistoryWebSocketReady` (including after manual reconnect from gave-up), and MUST NOT show success toasts for background flush completion. 当历史 WebSocket 未就绪时，客户端 MUST 将按钮路径的 ADD/UPDATE 保留在本地 outbox；每次 `isHistoryWebSocketReady` 由 false 变为 true 时 MUST single-flight 按序 flush；flush 成功 MUST 静默（不得 Toast「已同步」类提示）。

#### Scenario: WS 未就绪时按钮 add

- **WHEN** 用户点击底部喂养按钮且已登录、已绑定宝宝，但 `isHistoryWebSocketReady == false`
- **THEN** 系统 MUST 立即插入 `pending:<uuid>` 乐观行并播放飞行动画
- **AND** MUST NOT 调用 `_ensureHistoryWsForSend` 拦截
- **AND** MUST NOT 因 add 未发出而移除 pending 行

#### Scenario: WS ready 触发 flush ADD

- **WHEN** `isHistoryWebSocketReady` 从 false 变为 true 且存在至少一条 `pending:*` 行
- **THEN** 客户端 MUST 按列表顺序对每条 pending 从当前 `rawPayload` 构造 add body 并调用 `POST /device/history/api/event/add`
- **AND** 成功时 MUST `replaceRecordId(pending, serverId)` 且不得第二次飞行动画

#### Scenario: gaveUp 下不 flush

- **WHEN** 历史 WS phase 为 `gaveUp` 且用户本地 add 产生 pending 行
- **THEN** 客户端 MUST NOT flush
- **AND** 用户点击横幅重连且 WS ready 后 MUST flush 积压 outbox

#### Scenario: flush 成功静默

- **WHEN** 后台 flush 完成且用户未主动触发该次 POST
- **THEN** 系统 MUST NOT 展示成功 Toast

### Requirement: UPDATE outbox MUST 覆盖 time 型 stop/update

The client MUST enqueue `POST /device/history/api/event/update` operations for time-type stop (and equivalent update) on records with non-pending server ids when `isHistoryWebSocketReady` is false, apply optimistic local `endTime` immediately, and flush updates after pending ADDs in the same flush pass. 对已有服务端 id 的进行中计时，WS 未就绪时用户停止 MUST 本地写入 `endTime` 并将 update body 写入 UPDATE outbox；flush 时 MUST 在所有 pending ADD 之后按 FIFO 发送 update。

#### Scenario: server id 停止且 WS 未就绪

- **WHEN** 用户对非 pending 的进行中计时点击停止且 `isHistoryWebSocketReady == false`
- **THEN** UI MUST 立即展示已结束（本地 `endTime`）
- **AND** 系统 MUST 将 update 写入 `HistoryOutboxStore` 而非立即 POST

#### Scenario: pending 停止合并为 ADD

- **WHEN** 用户对 `pending:*` 进行中计时点击停止且 add 尚未 flush
- **THEN** 系统 MUST 仅更新 pending 行 `rawPayload.endTime`
- **AND** MUST NOT 写入 UPDATE outbox
- **AND** flush 时 MUST 以含 `endTime` 的 body 发送单次 ADD

#### Scenario: UPDATE flush 顺序在 ADD 之后

- **WHEN** 同一 flush 周期内既有 pending ADD 又有 UPDATE 队列项
- **THEN** 客户端 MUST 先完成全部 pending ADD，再 FIFO flush UPDATE

### Requirement: flush 失败 MUST 按类型分流

Transport or network failures during flush MUST retain the outbox entry and MUST NOT toast; business failures (`ApiBusinessException`, including quota/login codes) MUST toast and MUST apply type-specific rollback. flush 传输/网络失败 MUST 保留队列并静默；业务失败 MUST Toast 用户可读 `message`，且 ADD 失败 MUST 移除 pending 行，UPDATE 失败 MUST 回滚本地 optimistic 结束态并保持进行中。

#### Scenario: ADD 网络失败

- **WHEN** flush 时 `POST .../event/add` 因网络/超时/非业务异常失败
- **THEN** pending 行 MUST 保留
- **AND** 系统 MUST NOT Toast
- **AND** 下一次 WS ready 上升沿 MUST 重试

#### Scenario: ADD 业务失败

- **WHEN** flush add 返回 `ApiBusinessException`
- **THEN** 系统 MUST Toast `message`
- **AND** MUST 移除对应 pending 行并取消未完成飞行动画

#### Scenario: UPDATE 网络失败

- **WHEN** flush update 网络失败
- **THEN** UPDATE 队列项 MUST 保留
- **AND** 本地 optimistic `endTime` MUST 保留
- **AND** MUST NOT Toast

#### Scenario: UPDATE 业务失败

- **WHEN** flush update 返回 `ApiBusinessException`
- **THEN** 系统 MUST Toast `message`
- **AND** MUST 回滚该记录为进行中计时（清除本地结束 `endTime`）
- **AND** MUST 从 UPDATE outbox 移除该项

### Requirement: Outbox MUST 在登出与换宝宝时隔离

The client MUST clear in-memory pending rows and the on-disk UPDATE outbox for the current session on sign-out, and MUST only flush operations for the active `deviceNo`. 登出时 MUST 清除当前用户 pending 与 UPDATE outbox 文件；flush MUST 仅处理 `_deviceNoGetter()` 当前非空 deviceNo，不得将旧 device 队列发到新 device。

#### Scenario: 登出清队列

- **WHEN** 用户登出且 session `isLoggedIn` 变为 false
- **THEN** 客户端 MUST 丢弃未 flush 的 UPDATE outbox
- **AND** MUST 清除 home history state 中的 `pending:*` 行（与现网登出清历史一致）

#### Scenario: 切换宝宝

- **WHEN** 本地 `deviceNo` 从 A 变为 B
- **THEN** flush MUST 仅发送 B 的 pending/outbox
- **AND** A 的 outbox 文件 MUST 保留在磁盘但 MUST NOT 自动上传至 B

### Requirement: WS ready 时按钮路径 MAY 立即 add

When `isHistoryWebSocketReady` is already true at tap time, the client MAY POST add immediately without waiting for the flusher, while still using optimistic insert and id replacement semantics. 若用户点击按钮时 WS 已就绪，客户端 MAY 在乐观插入后立即 POST add（与 flusher 并行不冲突），成功规则与 id 替换不变。

#### Scenario: WS 已就绪即时 add

- **WHEN** 用户点击按钮且 `isHistoryWebSocketReady == true`
- **THEN** 系统 MUST 乐观插入后立即发起 add HTTP
- **AND** 成功时 MUST replace pending id，不得依赖 flush 作为唯一 upload 路径

### Requirement: refreshFromRemote MUST 保留未 flush 的 pending 行

The client MUST NOT remove local `pending:*` rows when `refreshFromRemote` replaces the home history list from HTTP page 1; merged snapshots persisted to disk MUST retain pending rows until flush succeeds or business failure removes them. `refreshFromRemote` 用 HTTP 第一页刷新首页历史时，**不得**移除尚未 flush 的 `pending:*` 行；落盘 snapshot MUST 含这些 pending，直至 flush 成功或业务失败移除。

#### Scenario: bootstrap refresh 期间已 add pending

- **WHEN** 用户于 `refreshFromRemote` in-flight 或完成窗口内插入 `pending:*`，且远端 list 尚未含对应记录
- **THEN** 客户端 MUST 将 pending 行合并进 refresh 后的 `items` 并持久化
- **AND** MUST NOT 静默删除 pending
- **AND** MUST NOT Toast

#### Scenario: refresh 完成后 WS 已就绪

- **WHEN** `refreshFromRemote` 完成且合并后仍存在 `pending:*`，且 `isHistoryWebSocketReady == true`
- **THEN** 客户端 MUST 触发 `flushPendingHistoryOutbox`（single-flight）
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-ws-reconnect -->

### Requirement: 历史 WebSocket JSON 心跳

The client MUST send periodic JSON heartbeat frames `{"type":"ping"}` on the history WebSocket and MUST treat `{"type":"pong"}` as the only valid heartbeat response; plain-text ping/pong MUST NOT be used. 客户端必须在历史 WebSocket 上周期性发送 JSON **`{"type":"ping"}`**，且仅接受 JSON **`{"type":"pong"}`** 作为心跳响应；**不得**使用语音 ASR 等通道的纯文本 ping/pong。

#### Scenario: 就绪后周期性 ping

- **WHEN** 历史 WebSocket 已完成鉴权且心跳子系统已启动
- **THEN** 客户端必须每 **25 秒**发送一帧 `{"type":"ping"}`
- **AND** 必须在 **5 秒**内收到对应 `{"type":"pong"}`，否则该次 ping 记为 miss

#### Scenario: 连续两次 miss 触发 tearDown

- **WHEN** 连续 **2** 次 ping 在超时内未收到 pong
- **THEN** 客户端必须 tearDown 当前 WebSocket（停止 ping、关闭 channel）
- **AND** 必须进入自动重连流程（若未处于 gave-up）

### Requirement: 就绪判定依赖 auth_ok 与首次 pong

The client MUST set `isHistoryWebSocketReady` to true only after receiving `auth_ok` and completing the first successful ping/pong exchange; receiving `auth_ok` alone MUST NOT mark ready. 客户端必须仅在收到 **`auth_ok`** 且完成**首次** ping/pong 成功后，才将 **`isHistoryWebSocketReady`** 置为 `true`；**不得**在仅收到 `auth_ok` 时标记就绪。

#### Scenario: auth_ok 后未收到 pong

- **WHEN** 客户端收到 `auth_ok` 但首次 ping 在 5 秒内未收到 pong
- **THEN** `isHistoryWebSocketReady` 必须保持 `false`
- **AND** 该次完整 handshake 必须计为 **1 次失败 attempt**（见 3-strike 需求）

#### Scenario: 首次 pong 后就绪

- **WHEN** 客户端在 `auth_ok` 之后发送首次 ping 并在 5 秒内收到 `{"type":"pong"}`
- **THEN** `isHistoryWebSocketReady` 必须变为 `true`
- **AND** 连续失败 strike 计数必须 reset 为 **0**

### Requirement: 断开时指数退避自动重连

The client MUST automatically reconnect on any history WebSocket disconnect (onError, onDone, or heartbeat tearDown) using exponential backoff from 1s to 30s with 0–500ms jitter, unless in gave-up state. 任意历史 WebSocket 断开（`onError`、`onDone`、心跳 tearDown）时，客户端必须自动重连，采用指数退避 **1s→30s** 并加 **0–500ms** 随机 jitter；**gave-up** 态除外。

#### Scenario: onDone 触发退避重连

- **WHEN** 历史 WebSocket `onDone` 且当前未处于 gave-up
- **THEN** 客户端必须在退避 delay 结束后发起新的 connect
- **AND** 退避等待期间**不得**计为一次 attempt

#### Scenario: gave-up 时不自动重连

- **WHEN** 客户端处于 gave-up 态
- **THEN** 客户端**不得**因 onError/onDone/heartbeat 再次自动 schedule 重连
- **AND** 必须停止 ping 定时器

### Requirement: 三次连续失败放弃（3-strike）

The client MUST count one failed attempt as a full handshake cycle (connect → auth → auth_ok → first ping → first pong); after 3 consecutive failed attempts it MUST enter gave-up and stop auto-reconnect and heartbeat. 一次失败 attempt 定义为完整握手周期：**connect → auth → auth_ok → first ping → first pong** 中任一步失败；连续 **3** 次失败后必须进入 **gave-up**，停止自动重连与 ping。

#### Scenario: 握手任一步失败累加 strike

- **WHEN** 某次 attempt 在 connect、auth 发送、auth_ok、首次 ping 或首次 pong 任一步失败
- **THEN** 连续失败计数必须 **+1**
- **AND** 若计数 < 3，必须在退避后发起下一次 attempt

#### Scenario: 第三次失败进入 gave-up

- **WHEN** 连续失败计数达到 **3**
- **THEN** 客户端必须进入 gave-up phase
- **AND** 必须停止自动重连与 ping

#### Scenario: 成功就绪 reset strike

- **WHEN** 某次 attempt 完成首次 pong 并就绪
- **THEN** 连续失败计数必须 reset 为 **0**
- **AND** gave-up 态必须清除（若曾进入）

#### Scenario: 冷启动首次 connect 计入 strike

- **WHEN** 应用冷启动后 `watchLatest()` 触发历史 WebSocket 的**首次** connect，且该次完整 handshake 失败
- **THEN** 该失败必须计入连续失败计数（与断线后重连失败同等对待）
- **AND** **不得**因「首次连接」而豁免 strike

#### Scenario: 退避等待不计 attempt

- **WHEN** 客户端处于指数退避等待窗口
- **THEN** 该等待**不得**计为一次 attempt
- **AND** 仅在新 handshake 开始时计为新 attempt

### Requirement: 会话变更与手动重连 reset strike

The client MUST reset consecutive failure count to 0 and exit gave-up on login, deviceNo change, or manual banner reconnect tap. Login MUST reset strike and permit future reconnect but MUST NOT by itself immediately open a WebSocket connect before gateway HTTP bootstrap and home-shell `watchLatest()` subscription as defined in the stagger / shell-session requirements. The home-shell history activation path (after bootstrap) MUST also reset strike before ensure so a prior in-process gaveUp cannot no-op ensure. 在 **login**、**deviceNo 变更**或用户**手动点击**重连横幅时，客户端必须将连续失败计数 reset 为 **0** 并退出 gave-up。**login** 本身 MUST reset strike 并允许后续 reconnect，但 MUST NOT 在 gateway HTTP bootstrap 与主壳 `watchLatest()` 订阅完成之前因 login 监听 alone 而立即发起 WebSocket connect。主壳历史激活路径（bootstrap 之后）MUST 在 ensure 前 resetStrike，避免同进程残留 gaveUp 导致 ensure 空转。

#### Scenario: login 后 bypass gave-up

- **WHEN** 用户重新 login 成功
- **THEN** strike 必须 reset 为 0
- **AND** 必须允许在 bootstrap 与主壳 `watchLatest()` 就绪后再次自动重连（不受此前 gave-up 限制）

#### Scenario: 主壳激活路径 resetStrike

- **WHEN** 主壳在 bootstrap 完成后执行历史 WS 激活（`watchLatest` + ensure）
- **THEN** 客户端 MUST 在 ensure 前将 strike reset 为 0 并退出 gave-up（若曾进入）

#### Scenario: deviceNo 变更 reset

- **WHEN** 本地 deviceNo 发生变更（绑定/切换宝宝，或空变为非空）
- **THEN** strike 必须 reset 为 0
- **AND** 必须 tearDown 旧连接并按新 deviceNo 重新 handshake（可由显式 reconnect、deviceNo 监听或主壳自愈路径触发）

#### Scenario: 横幅手动 tap reset

- **WHEN** 用户在 gave-up 或断开态点击重连横幅
- **THEN** strike 必须 reset 为 0
- **AND** 必须立即发起 reconnect（不受 gave-up 阻止）

### Requirement: App resume 不得在 gave-up 自动重试

The client MUST NOT automatically retry history WebSocket reconnect on app resume when in gave-up state **unless** the authenticated home shell session is active and the silent-heal budget defined by `history-ws-silent-heal` has not been exhausted; in that case resume MUST be allowed to resetStrike and reconnect once per heal attempt. When the budget is exhausted, resume MUST NOT auto-retry and the client MUST remain in gave-up until manual banner tap, login, or deviceNo change. 当处于 **gave-up** 态时，App resume **默认不得**自动重连；**例外**：已登录主壳会话活跃且 `history-ws-silent-heal` 静默自愈预算未耗尽时，resume MUST 允许 resetStrike 并 reconnect（计入一次自愈）。预算耗尽后 resume MUST NOT 再自动重试，须停留 gave-up 直至手动横幅、login 或 deviceNo 变更。

#### Scenario: resume 时 gave-up 且预算已耗尽

- **WHEN** App resume 且历史 WS phase 为 gave-up
- **AND** 本会话静默自愈预算已耗尽
- **THEN** 客户端**不得**因 lifecycle resume 自动调用 reconnect
- **AND** 必须继续可被手动横幅 / login / deviceNo 变更恢复

#### Scenario: resume 时 gave-up 且预算未耗尽

- **WHEN** App resume 且历史 WS phase 为 gave-up
- **AND** 主壳会话活跃且静默自愈预算未耗尽
- **THEN** 客户端 MUST resetStrike 并尝试 reconnect
- **AND** MUST 将该次计入静默自愈预算

### Requirement: 历史 WS phase 流

The client MUST expose a stream of history WebSocket phases including at least `ready`, `autoReconnecting`, and `gaveUp` for UI binding. 客户端必须暴露历史 WebSocket **phase** 流，至少包含 **`ready`**、**`autoReconnecting`**、**`gaveUp`**，供 UI 绑定。

#### Scenario: 自动重连中 phase

- **WHEN** 客户端在退避后正在执行 reconnect handshake
- **THEN** phase 必须为 **`autoReconnecting`**
- **AND** `isHistoryWebSocketReady` 必须为 `false`

#### Scenario: 就绪 phase

- **WHEN** 首次 pong 完成且心跳运行中
- **THEN** phase 必须为 **`ready`**
- **AND** `isHistoryWebSocketReady` 必须为 `true`

### Requirement: 重连前刷新 access token

The client MUST call `ensureFreshSession()` (or equivalent silent refresh when access is expired or within the refresh buffer) immediately before each history WebSocket connect attempt and before sending the auth frame; on refresh failure it MUST sign out and MUST NOT count the attempt toward 3-strike. 每次历史 WebSocket **connect attempt** 在发送 auth 帧之前，若 access token 已过期或即将过期，客户端**必须**先尝试静默 refresh；refresh **成功**后再用新 token 发 auth；refresh **失败**则**必须**登出并提示用户，且**不得**将该次计入 3-strike。

#### Scenario: 即将过期时 refresh 后 auth

- **WHEN** 客户端发起 handshake 且 access token 距过期不足 refresh buffer
- **THEN** 客户端必须先 refresh 成功
- **AND** 必须使用 refresh 后的 accessToken 发送 auth 帧

#### Scenario: refresh 失败登出

- **WHEN** handshake 前 refresh 失败
- **THEN** 客户端必须 signOut（或等价登出）
- **AND** 必须向用户提示登录已过期
- **AND** 不得 schedule 自动重连或累加 strike

---
---
---
---
---

### Requirement: History WebSocket SHALL reconnect on access token rotation

The client MUST subscribe to access token rotation while logged in and MUST invoke history WebSocket reconnect when the access token changes from one non-empty value to a different non-empty value (e.g. after successful silent refresh via `persistTokens`). Reconnect triggered solely by token rotation MUST NOT treat the event as a user-visible network failure and MUST NOT increment the 3-strike counter; if phase is `gaveUp`, reconnect on token rotation MUST reset strike before connecting.

客户端 MUST 在登录态监听 access token 轮换；当 access token 从非空变为另一非空值时 MUST 触发历史 WebSocket reconnect；该 reconnect MUST NOT 累加 3-strike；若处于 gaveUp，MUST reset strike 后再连。

#### Scenario: Token refresh succeeds while home is visible

- **WHEN** 用户在主页且 silent refresh 成功写入新 access token
- **THEN** `RemoteFeedRepository` MUST 调用 reconnect（或等价）使历史 WS 使用新 token auth
- **AND** 不得等待用户点击横幅

#### Scenario: Token rotation reconnect while gave up

- **WHEN** 历史 WS phase 为 `gaveUp` 且 access token 轮换发生
- **THEN** 客户端 MUST reset strike 并尝试 reconnect
- **AND** 成功后 MUST 恢复 `isHistoryWebSocketReady`
---
---

### Requirement: 登录后历史 WebSocket 建连 MUST 晚于 gateway HTTP bootstrap

The client MUST NOT invoke history WebSocket connect (`setConnectionDesired(true)` or equivalent reconnect) from `feedRepositoryProvider` session or deviceNo listeners at login time. History WebSocket connection MUST be initiated only after the home **shell** owner (`UcgHomeShell` or equivalent, not the feeding `HomeScreen` page alone) has subscribed via `watchLatest()` **and** logged-in gateway HTTP bootstrap (`ColdStartBackgroundSync` or equivalent) has completed. On sign-out the client MUST set connection desired to false and tear down the socket without opening a new connection to the API host.

客户端 MUST NOT 在登录瞬间由 `feedRepositoryProvider` 的 session/deviceNo 监听抢先 reconnect 历史 WebSocket。历史 WS 建连 MUST 在**主壳**（`UcgHomeShell` 或等价 home owner，而非仅喂养页 `HomeScreen`）通过 `watchLatest()` 订阅**且**已登录 gateway HTTP bootstrap（如 `ColdStartBackgroundSync`）**完成之后**才 `setConnectionDesired(true)`。登出时 MUST `setConnectionDesired(false)` 并 tearDown，不得对 API host 发起新 connect。

#### Scenario: 登录成功进主页

- **WHEN** 用户登录成功并导航至 `/home`
- **THEN** `GatewayBootstrapGate`（或等价）MUST 先完成已登录 catalog/history HTTP sync 与 `loadBaby`
- **AND** 历史 WebSocket connect handshake MUST 在上述 sync 完成、post-login bootstrap（如 version/check）完成、主壳 `watchLatest()` 已订阅且（iOS 上）冷却延迟之后才开始
- **AND** MUST NOT 要求用户先进入喂养页
- **AND** `feedRepositoryProvider` MUST NOT 因 `isLoggedIn` 变为 true 而抢先调用 `reconnectHistoryWebSocket`

#### Scenario: KeepAlive 下游客转登录

- **WHEN** 用户以游客身份已在 `/home`（主壳 KeepAlive）并完成登录
- **THEN** 客户端 MUST await `GatewayBootstrapGate.ensureLoggedInComplete` 后再 `ensureHistoryWebSocketConnected`
- **AND** MUST NOT 在 `isLoggedIn` listen 中并行发起 catalog/history HTTP refresh 与 WS 建连

#### Scenario: 登出 tearDown

- **WHEN** 用户登出且 session `isLoggedIn` 变为 false
- **THEN** 客户端 MUST 关闭历史 WebSocket 且 MUST NOT 自动 reconnect
- **AND** 对 `AppEnv.apiBaseUrl` 的无鉴权 HTTP（如游客打开隐私政策）MUST 仍可正常发起

#### Scenario: Token 轮换 reconnect 仍保留

- **WHEN** 用户已登录且 access token 从非空轮换为另一非空值
- **THEN** 客户端 MUST 仍按 `history-ws-reconnect` 既有规则触发 reconnect
- **AND** 该 reconnect MUST NOT 因本 Requirement 而被永久禁用

#### Scenario: 绑定宝宝后显式 reconnect

- **WHEN** 用户在绑定页成功绑定或创建宝宝并调用显式 `reconnectHistoryWebSocket(resetStrike: true)`
- **THEN** 客户端 MUST 允许立即 reconnect（不受「须等 Home bootstrap」限制）
- **AND** MUST reset strike 并按新 deviceNo handshake

#### Scenario: 默认预测页无需先访问喂养

- **WHEN** 已登录用户进入 `/home` 且 `homePagerIndex` 为预测页，喂养页尚未构建
- **THEN** 主壳 MUST 仍完成 `watchLatest` 与 ensure 建连（在 bootstrap 之后）
- **AND** History WS 推送 MUST 能更新 `homeHistory`
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-ws-shell-session -->

### Requirement: 主壳激活历史 WebSocket 会话

After the user reaches the authenticated home shell (`UcgHomeShell` or equivalent) and logged-in gateway HTTP bootstrap has completed, the client MUST subscribe to history via `watchLatest()` and MUST call `ensureHistoryWebSocketConnected` (including any platform connect delay such as iOS cooldown) without requiring the feeding `HomeScreen` page to have been mounted. Provider `create`/`build` MUST NOT open the history WebSocket.

用户进入已登录主壳且 gateway HTTP bootstrap 完成后，客户端 MUST 通过 `watchLatest()` 订阅历史并 MUST 调用 `ensureHistoryWebSocketConnected`（含 iOS 等平台冷却）；MUST NOT 要求喂养页 `HomeScreen` 曾挂载。Provider `create`/`build` MUST NOT 建连历史 WebSocket。

#### Scenario: 冷启动默认停在预测页

- **WHEN** 已登录用户冷启动进入 `/home` 且当前页为智能预测，且从未滑入喂养页
- **AND** `GatewayBootstrapGate`（或等价）已完成
- **THEN** 客户端 MUST 完成 `watchLatest` 订阅与历史 WebSocket ensure 建连
- **AND** MUST NOT 等待 `HomeScreen` mount

#### Scenario: 游客不建连

- **WHEN** 用户未登录且位于主壳
- **THEN** 客户端 MUST NOT 将历史 WebSocket `connectionDesired` 设为 true

#### Scenario: 游客转登录

- **WHEN** 用户在主壳 KeepAlive 下完成登录
- **THEN** 客户端 MUST await gateway bootstrap 完成后再 `watchLatest`（若尚未订阅）与 `ensureHistoryWebSocketConnected`
- **AND** MUST NOT 在 `isLoggedIn` 边沿抢先于 bootstrap 建连

### Requirement: 主壳单一消费 History 推送

While the home shell session is active, exactly one application-level subscriber MUST apply History WebSocket payloads to `homeHistory` (upsert/remove) and MUST invoke the shared fly request helper subject to existing visible-page gates. The feeding page MUST NOT run a second payload listener that duplicates upsert or fly requests.

主壳会话激活期间，MUST 仅有一路应用级订阅将 History WS 载荷写入 `homeHistory` 并按既有可见页门闸请求飞入；喂养页 MUST NOT 再挂第二条导致重复 upsert/飞入的 payload 监听。

#### Scenario: 预测页加事件收到推送

- **WHEN** 主壳历史会话已激活且用户仍在预测页
- **AND** History WS 推送一条 create/update 载荷
- **THEN** 客户端 MUST 将记录 upsert 进 `homeHistory`
- **AND** MUST 按 `home-event-record-fly` / 可见页门闸请求飞入（若适用）

#### Scenario: 随后进入喂养页无双飞

- **WHEN** 主壳已持有历史 WS 订阅
- **AND** 用户首次滑入喂养页使 `HomeScreen` mount
- **THEN** 客户端 MUST NOT 因喂养页 mount 再注册第二条 payload→飞入管道
- **AND** 单次 WS create MUST 至多触发一次飞入请求

### Requirement: 传输 gate 与主壳对齐

Token-rotation and authenticated-session reconnect for history WebSocket MUST treat the home **shell** session (not feeding-page widget mount alone) as the mount gate equivalent to today’s `PangbaoHomeTransportGate.isHomeMounted`. Sign-out MUST still release transports and disconnect history WebSocket.

历史 WS 的 token 轮换 / 鉴权会话 reconnect MUST 以主壳会话（而非仅喂养页 widget mount）作为与现 `PangbaoHomeTransportGate.isHomeMounted` 等价的门闸。登出 MUST 仍释放传输并断开历史 WebSocket。

#### Scenario: 仅预测页时 token 轮换仍可重连

- **WHEN** 主壳已激活且喂养页从未 mount
- **AND** access token 非空轮换为另一非空值
- **THEN** 客户端 MUST 仍允许按 `history-ws-reconnect` 触发历史 WS reconnect
- **AND** MUST NOT 因「喂养页未 mount」而跳过 reconnect

#### Scenario: 登出断开

- **WHEN** session `isLoggedIn` 变为 false
- **THEN** 客户端 MUST 断开历史 WebSocket 且 MUST NOT 自动 reconnect
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-ws-silent-heal -->

### Requirement: 主壳会话下历史 WS 未就绪须静默自愈

While the authenticated home shell session is active, history WebSocket `watchLatest` is subscribed, `connectionDesired` is true, gateway bootstrap is complete, and a usable `deviceNo` is present, if the history WebSocket is not `ready`, the client MUST silently attempt recovery by resetting the 3-strike / precondition-pause state when needed and invoking reconnect (or equivalent), without requiring the feeding page to mount or the user to tap a banner. 主壳已登录会话活跃、已 `watchLatest`、`connectionDesired==true`、gateway bootstrap 完成且本地 `deviceNo` 非空时，若历史 WS 未 `ready`，客户端 MUST 静默恢复（必要时 resetStrike / 清 precondition pause 并 reconnect），MUST NOT 依赖喂养页 mount 或用户点击横幅。

#### Scenario: 冷启动三振后壳内自愈

- **WHEN** 冷启动主壳已完成 activate（订阅+ensure）且握手连续失败进入 `gaveUp`
- **AND** 静默自愈预算尚未耗尽
- **THEN** 客户端 MUST 在无需用户操作的情况下 resetStrike 并再次发起 reconnect
- **AND** MUST NOT 要求用户先进入喂养页

#### Scenario: precondition paused 后自愈

- **WHEN** 历史 WS 因 `shouldConnect`/`prepareToken` 失败进入 precondition paused 且长期未 `ready`
- **AND** 此后前置条件已可满足（如 deviceNo/token 已齐）且预算未耗尽
- **THEN** 客户端 MUST 清 pause 状态并再次尝试建连
- **AND** 进喂养页 MUST NOT 作为恢复的必要条件

#### Scenario: 自愈预算耗尽

- **WHEN** 主壳会话内针对 gaveUp/paused 的静默自愈次数已达预算上限且仍未 `ready`
- **THEN** 客户端 MUST 停止该会话内的自动静默自愈
- **AND** 既有手动横幅重连（语音模式）与 login/deviceNo 变更路径 MUST 仍可恢复

#### Scenario: ready 后清预算

- **WHEN** 静默自愈或普通握手使历史 WS 进入 `ready`
- **THEN** 客户端 MUST 将本会话静默自愈计数重置为 0

#### Scenario: 登出清预算

- **WHEN** 用户登出或主壳释放传输（`releasePangbaoHomeTransports`）
- **THEN** 客户端 MUST 停止静默自愈并清除预算计数
- **AND** MUST NOT 在登出后继续 reconnect

### Requirement: 壳激活与登录边沿 MUST resetStrike 再 ensure

When the home shell activates the history WebSocket session after login or guest-to-login, the client MUST reset the consecutive failure strike (and exit `gaveUp` if set) before `ensureHistoryWebSocketConnected` (or equivalent reconnect). 主壳在登录后或游客转登录激活历史 WS 会话时，MUST 在 `ensureHistoryWebSocketConnected`（或等价 reconnect）之前 resetStrike 并退出 `gaveUp`。

#### Scenario: 同进程曾 gaveUp 后再次激活

- **WHEN** 同进程内历史 WS 曾进入 `gaveUp`，用户仍保持或重新进入已登录主壳并再次走激活路径
- **THEN** 激活路径 MUST resetStrike
- **AND** 随后的 ensure/reconnect MUST 不被残留 `gaveUp` 空转跳过

#### Scenario: 登录本身不抢连

- **WHEN** 用户 login 成功但 gateway bootstrap 与主壳 `watchLatest` 尚未完成
- **THEN** 客户端 MUST NOT 仅因 login 监听立即建连
- **AND** MUST 仍在 bootstrap + 订阅完成后再 ensure（resetStrike 可在激活路径执行）

### Requirement: App resume 对历史 WS 的编排 MUST 由主壳负责

App lifecycle `resumed` handling that attempts history WebSocket reconnect MUST run from the home shell session owner (or a single delegate it owns), and MUST NOT depend on the feeding `HomeScreen` having been constructed. App lifecycle `resumed` 触发的历史 WS 重连编排 MUST 由主壳会话 owner（或其唯一委托）执行，MUST NOT 依赖喂养 `HomeScreen` 曾被构建。

#### Scenario: 仅预测页回前台

- **WHEN** 用户冷启动后仅停留在预测页（喂养页从未 mount），App 进入后台再 resume
- **AND** 历史 WS `connectionDesired` 且未 `ready`，且（若为 gaveUp）自愈预算未耗尽
- **THEN** 客户端 MUST 尝试恢复历史 WS（含必要时 resetStrike+reconnect）
- **AND** MUST NOT 因喂养页未 mount 而跳过

#### Scenario: 避免双 resume 重连

- **WHEN** 主壳与喂养页均可能观察到 resume
- **THEN** 历史 WS 的 resume 重连 MUST 单一入口 single-flight
- **AND** MUST NOT 并行发起两次独立的 reconnect 风暴

### Requirement: 本地 deviceNo 变为可用时 MUST 唤醒历史 WS

When local `deviceNo` changes from empty to non-empty (or otherwise changes while the shell session allows reconnect), the client MUST resetStrike and reconnect the history WebSocket if the shell mount gate and bootstrap gate allow, without waiting for the bind screen’s explicit call alone. 当本地 `deviceNo` 从空变为非空（或主壳允许 reconnect 时发生变更）时，客户端 MUST 在壳门闸与 bootstrap 门闸允许下 resetStrike 并 reconnect 历史 WS，MUST NOT 仅依赖绑定页显式调用。

#### Scenario: deviceNo 晚到

- **WHEN** 主壳已 ensure 但当时 `shouldConnect` 因无 deviceNo 失败并 eventual pause
- **AND** 随后本地写入非空 deviceNo
- **THEN** 客户端 MUST resetStrike（或清 pause）并 reconnect
- **AND** MUST NOT 要求用户打开喂养页

#### Scenario: 绑定页显式 reconnect 仍合法

- **WHEN** 绑定页成功后调用 `reconnectHistoryWebSocket(resetStrike: true)`
- **THEN** 行为 MUST 仍被允许且与 deviceNo 监听路径幂等（single-flight）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-ws-token-sync-after-bind -->

### Requirement: 绑定宝宝后必须刷新 access token

The client MUST force a token refresh after a successful baby bind or create (`bindwx` or `auto_save`) before reconnecting the history WebSocket, so the new access JWT includes the latest `device_no` claim from the server. 客户端在宝宝绑定或创建成功（`bindwx` / `auto_save`）后、重连历史 WebSocket **之前**，**必须**强制调用 `POST /device/app/api/token/refresh`（或等价的 `trySilentRefresh`），使新 access JWT 含服务端最新 `device_no` claim。

#### Scenario: 新账号绑定已有宝宝 ID 后 WS 就绪

- **WHEN** 用户已登录且登录响应未带 `deviceNo`，随后通过绑定页成功调用 `bindwx` 并 `setLocal`
- **THEN** 客户端**必须**在重连历史 WS 前完成 token refresh 且新 JWT **必须**含非空 `device_no`
- **AND** 历史 WebSocket **必须**收到 `auth_ok` 且 `isHistoryWebSocketReady` 为 true
- **AND** **不得**向用户 Toast「未绑定设备，无法订阅历史推送」

#### Scenario: 创建新宝宝后 WS 就绪

- **WHEN** 用户通过 `auto_save` 成功创建宝宝并取得 `deviceNo`
- **THEN** 客户端**必须**同样强制 refresh token 后再重连历史 WS
- **AND** WS 鉴权**必须**成功

#### Scenario: refresh 失败

- **WHEN** 绑定成功但 token refresh 失败
- **THEN** 客户端**必须**向用户 Toast 可理解的失败原因（不得 silent fail）
- **AND** **不得**假装 WS 已就绪

### Requirement: 建连前 JWT device_no 与本地 deviceNo 对齐

Before opening a history WebSocket, the client MUST refresh the access token when local `deviceNo` is non-empty but the current JWT lacks a non-empty `device_no` claim **or** the JWT `device_no` does not equal local `deviceNo`. 历史 WebSocket 建连前，若本地 `deviceNo` 非空，而当前 access JWT 的 `device_no` claim 为空、缺失**或与本地 `deviceNo` 不一致**，客户端**必须**先 refresh，**不得**直接用旧 token 发送 WS auth。

#### Scenario: 本地已绑定但 JWT stale

- **WHEN** `_deviceNoGetter()` 返回非空且 JWT 解析无 `device_no`
- **THEN** `_prepareAccessTokenForConnect`（或等价路径）**必须**调用 refresh
- **AND** refresh 成功后**必须**使用新 access 发送 auth 帧

#### Scenario: JWT 已含 device_no

- **WHEN** JWT 已含与本地一致的 `device_no`
- **THEN** 客户端**不得**为对齐而额外 refresh（除非常规过期 refresh 规则触发）

#### Scenario: 切换宝宝后 JWT 含旧 device_no

- **WHEN** 本地目标 `deviceNo` 为 B，但 JWT `device_no` 仍为 A（A 非空且 A ≠ B）
- **THEN** 客户端**必须**在发送 WS auth 前 refresh access token
- **AND** refresh 后 JWT `device_no`**必须**等于 B
- **AND** auth 帧中 `deviceNo` 与 JWT `device_no`**必须**均为 B
- **AND** **不得**向用户 Toast「device_no 与 token 不一致」

### Requirement: 绑定后重连须 reset strike

After baby bind succeeds, history WebSocket reconnect MUST reset the 3-strike counter and exit `gaveUp` before attempting auth. 宝宝绑定成功后触发历史 WS 重连时，**必须** `resetStrike` 并退出 gave-up，避免因绑定前失败计数导致无法重试。

#### Scenario: 绑定前已 gave-up

- **WHEN** 用户在未绑定阶段 WS 已进入 `gaveUp`，随后完成宝宝绑定
- **THEN** 重连路径**必须** reset strike 后再 attempt
- **AND** 绑定后**必须**能再次自动或手动建连

---

### Requirement: 绑定流程须在 setLocal 之前完成 token 对齐

After a successful `bindwx`, `auto_save`, or username device bind API call, the client MUST align the access JWT with the target baby ID **before** persisting that ID via `setLocal` and before any history WebSocket reconnect triggered by `deviceNoNotifierProvider`. 绑定相关 API 成功后，客户端**必须**在调用 `setLocal` 更新本地宝宝 ID **之前**完成 access JWT 与目标 ID 的对齐；**不得**在 token 仍含旧 `device_no` 时因 `setLocal` 触发 Provider 监听而抢先发起 WS auth。

#### Scenario: bindwx 成功且 JWT 含旧宝宝 ID

- **WHEN** `bindwx` 成功，目标宝宝 ID 为 B，JWT 当前 `device_no` 为 A
- **THEN** 客户端**必须**先 refresh 并校验 JWT `device_no` 等于 B
- **AND** **仅当**校验通过后**方可** `setLocal(B)`
- **AND** 随后触发的历史 WS 重连**必须**收到 `auth_ok`

#### Scenario: token 对齐失败不得写入本地宝宝 ID

- **WHEN** 绑定 API 成功但 refresh 失败或 refresh 后 JWT 仍与目标 ID 不一致
- **THEN** 客户端**必须** Toast 可理解失败原因
- **AND** **不得** `setLocal` 目标 ID
- **AND** **不得**向用户暗示 WS 已就绪
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: unified-history-pool -->

### Requirement: Client SHALL use one shared history pool for feeding and prediction

The client MUST maintain a single in-memory history pool as the source of truth for the feeding history list, smart-prediction inputs (including affinity / progress), and desktop-widget prediction sync that today consume `homeHistory` and/or `predictionRangeHistory`. After this change, the client MUST NOT run a separate remote ensure that re-fetches the same near window solely for prediction while feeding already holds that window. 客户端 MUST 以单一内存历史池作为喂养列表、智能预测与桌面 widget 预测的同源输入；MUST NOT 在喂养已持有近窗时再为预测单独远端重拉同一近窗。

#### Scenario: Prediction reads the shared pool

- **WHEN** the smart prediction page or widget sync builds `predictAllUpcoming` (or equivalent) inputs
- **THEN** the history records MUST come from the shared pool (or a local slice of it)
- **AND** MUST NOT require a second successful near-window HTTP fetch that duplicates the pool’s seven-day seed

#### Scenario: Feeding list reads the same pool

- **WHEN** the feeding page renders history rows
- **THEN** the rows MUST come from the same shared pool instance updated by seed, loadMore, and History WebSocket upserts/removes

### Requirement: Shell seed SHALL be one seven-day filter call

When the user is logged in and `deviceNo` is available after home-shell mount (not during Splash await), the client MUST seed the shared pool with exactly one `GET /device/history/api/filter` for the local seven-day window (`today-6d 00:00` through now, same bounds as today’s prediction range) with `limit` at most 500. The seed path MUST NOT chain `v2/list` (or additional filter pages) to backfill when the response length equals the limit. If the response length equals 500, the client MAY treat the window as truncated and MUST still mark the seed complete for UI purposes. 登录且 `deviceNo` 可用后（非 Splash await），MUST 以**一次**近 7 日 `filter`（limit≤500）种子；触顶 MUST NOT 连环 `v2/list` 补页；500 条时 MAY 视为截断且 MUST 仍结束种子态。

#### Scenario: Cold seed is a single filter

- **WHEN** the home shell triggers remote history seed for a bound device
- **THEN** the client MUST issue one seven-day `filter` request
- **AND** MUST NOT issue follow-up `v2/list` pages as part of that seed

#### Scenario: Splash does not await seed HTTP

- **WHEN** Splash performs local-only bootstrap into `/home`
- **THEN** the client MUST NOT await the seven-day filter seed as a gate to leave Splash

### Requirement: Feeding loadMore SHALL use a time cursor for older records

When the user pulls to load more older feeding history, the client MUST request records strictly older than the oldest `startTime` already in the shared pool by setting `endTime` to that instant minus one second (Unix seconds) and a small positive `limit` (e.g. 20), using `filter` or `v2/list` time-bound APIs. The client MUST merge results by record id (dedupe) into the shared pool. The client MUST NOT re-run the seven-day window filter as the loadMore primary path, and MUST NOT use v1 `list?page=N` as the primary loadMore path after the seven-day seed is the pool’s near-window source. 下拉加载更多 MUST 以「池内最旧 startTime−1」为 `endTime` + 小 limit 续更旧并 id 去重；MUST NOT 以再拉近 7 日或 v1 页码作为主路径。

#### Scenario: LoadMore fetches older than pool

- **WHEN** the pool has at least one record with a known `startTime`
- **AND** the user triggers loadMore
- **THEN** the request MUST use `endTime` equal to the oldest pool `startTime` minus 1 second
- **AND** returned ids already in the pool MUST NOT create duplicates

#### Scenario: Empty older page ends hasMore

- **WHEN** a time-cursor loadMore returns an empty list
- **THEN** the client MUST treat further older pagination as exhausted (`hasMoreOlder` false or equivalent)

### Requirement: History WebSocket and wipe SHALL target the shared pool

While the home shell session is active, History WebSocket create/update/delete MUST upsert/remove into the shared pool (same single application-level consumer rule as today’s `homeHistory`). Account switch / deregistration wipe MUST clear the shared pool and its disk snapshot so the next session cannot see the previous account’s records. 主壳会话内 History WS MUST 写入统一池；切号/注销擦除 MUST 清空该池与磁盘快照。

#### Scenario: WS upsert lands in one pool

- **WHEN** a History WebSocket create/update arrives during an active home shell session
- **THEN** the shared pool MUST reflect the upsert
- **AND** both feeding UI and prediction readers MUST see the update without a second HTTP seed

#### Scenario: Wipe clears pool

- **WHEN** the user confirms switch-account or successful deregistration wipe
- **THEN** the shared pool in memory and on disk MUST NOT retain the previous account’s history rows
---

### Requirement: History watchLatest MUST consume SSE frames into SseHistoryPayload

The feeding history repository `watchLatest` (or equivalent) MUST parse SSE `data` JSON frames whose shape matches the former history WebSocket application messages (`action` create/update/delete with `payload`) and MUST emit `SseHistoryPayload` for home merge / fly / disk persist consumers without requiring those consumers to know the transport is SSE. `watchLatest` MUST 解析与既有 history WS 业务帧同形的 SSE data，并产出 `SseHistoryPayload`；下游合并/飞入/落盘 MUST 不依赖传输为 WS。

#### Scenario: create 帧合并进主页池

- **WHEN** 历史 SSE 下发 `action=create` 且 payload 为有效历史记录
- **THEN** 客户端 MUST 经 `watchLatest` 发出含该记录的 `SseHistoryPayload`
- **AND** 主页历史合并行为 MUST 与变更前 WS 路径等价

#### Scenario: delete 帧移除

- **WHEN** 历史 SSE 下发 `action=delete` 且含记录 id
- **THEN** 客户端 MUST 发出带 `removedRecordId` 的 `SseHistoryPayload`（或等价）
