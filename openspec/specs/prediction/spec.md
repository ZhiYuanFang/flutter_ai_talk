# prediction

## Purpose

预测能力页、档位墙、FAB 与横屏语音、临近提醒以及预测相关 Live Activity 联动。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: event-expect-prediction -->

### Requirement: Client SHALL compute dual-modal expect under each prediction root

The Flutter client SHALL, for each non-appointment catalog root that participates in interval prediction, separately compute a **duration** expect and an **amount** expect from real history under that root (home∪range; MUST NOT use recall-seed synthetics). Duration samples MUST be finished timing records (`eventNumber==0` with valid `endTime>startTime`) whose catalog leaf `eventType` is NOT `one`; the sample value MUST be duration in seconds. For each duration sample, the timestamp used for time-of-day bucket weighting and age-based recency MUST be that record’s **startTime** (MUST NOT use endTime for those weights). Amount samples MUST be metering records with `eventNumber>0` whose catalog leaf `eventType` is `number` (MUST NOT include `one` or `time`); the sample value MUST be that quantity. When a record’s leaf cannot be resolved in the catalog or has a missing/unknown `eventType`, the client MUST NOT treat it as `one` solely for exclusion (MAY still classify by payload modality as today). Each line MUST use a weighted median with the same time-of-day bucket weights and age-based recency half-life as interval prediction (applied to the sample timestamps defined above). A line MUST be considered confident only when it has at least 2 valid weighted samples. Failure of either expect line MUST NOT by itself remove a valid `nextAt` prediction. Appointment roots MUST NOT emit expect fields. Roots or histories that only yield `one` countable occurrences MUST NOT emit expect fields.

客户端 MUST 对非预约根并行计算 duration / amount 两条量线（真历史、禁种子）；duration 样本排除目录 `eventType=one`；duration 的时段桶与半衰期锚点 MUST 为该次计时 **startTime**（不得用 endTime 作加权时刻）；amount 样本仅计 `eventType=number`；各线加权中位与间隔侧桶/半衰期机制一致；≥2 有效样本才算有把握；量线失败不得单独取消 `nextAt`；预约根与仅 one 历史 MUST NOT 产出 expect。

#### Scenario: Duration line from finished timing

- **WHEN** 某非预约根下至少有 2 条已结束计时真记录（叶子非 one）且加权样本达标
- **THEN** 客户端 MUST 产出该根的 duration 期望秒数（加权中位）

#### Scenario: Duration weights use startTime not endTime

- **WHEN** 存在一条已结束计时 start=21:00、end=07:00（次日）
- **THEN** 该 duration 样本用于时段桶与半衰期的时刻 MUST 为 21:00（开始），MUST NOT 为 07:00（结束）

#### Scenario: Evening anchor prefers overnight starts over day naps by end

- **WHEN** 根下同时有夜间长睡（晚间 start、清晨 end）与日间短睡，且当前加权锚点为晚间 start（如进行中 21:00 开睡或等价锚点）
- **THEN** 在严格时段桶模式下，该夜间长睡样本的时段权重 MUST 不低于同根日间短睡样本（不得因清晨 end 被系统性降为远桶）

#### Scenario: Amount line from number records

- **WHEN** 某非预约根下至少有 2 条 `eventType=number` 且 `eventNumber>0` 真记录且加权样本达标
- **THEN** 客户端 MUST 产出该根的 amount 期望值与可用单位

#### Scenario: One leaf records do not feed amount

- **WHEN** 某非预约根下仅有 `eventType=one` 真记录（即使 `eventNumber=1` 且次数≥2）
- **THEN** 客户端 MUST NOT 将该根的 amount 视为有把握，且 MUST NOT 附加任何 expect 字段

#### Scenario: Insufficient samples omit that line

- **WHEN** 某根 duration 有效样本不足 2
- **THEN** 该根 MUST NOT 将 duration 视为有把握（MAY 仍有 amount）

#### Scenario: Appointment root has no expect

- **WHEN** 根为预约事件且存在约定 `nextAt`
- **THEN** 客户端 MUST NOT 为该根附加 expectKind / 用量 / 用时字段

### Requirement: Client SHALL select at most one expect via latest countable modality

When presenting or syncing expect for a root, the client MUST expose at most one winning expect. A real occurrence is **countable** for modality only when it qualifies as a duration or amount sample under the dual-modal rules above (finished non-`one` timing → duration; `eventType=number` with quantity>0 → amount). `eventType=one` occurrences MUST NOT participate in latest-modality selection. When exactly one of duration/amount is confident, that line MUST win. When both are confident, the client MUST select the modality of the latest countable real occurrence under that root. If the latest modality’s line is not confident, the client MUST fall back to the other confident line if any; if neither is confident, the client MUST omit expect entirely.

展示与同步 MUST 至多一条胜出 expect；one 不得参与可计量模态；仅一条有把握则取之；双线有把握则取最近可计量模态；该线无把握则回退另一条；皆无则省略。

#### Scenario: Only duration confident

- **WHEN** duration 有把握且 amount 无把握
- **THEN** 胜出 expectKind MUST 为 `duration`

#### Scenario: Both confident — latest is formula feed

- **WHEN** 双线均有把握，且该根最近可计量真记录为配方奶 number
- **THEN** 胜出 expectKind MUST 为 `amount`

#### Scenario: Both confident — latest is sleep timing

- **WHEN** 双线均有把握，且该根最近可计量真记录为已结束睡眠计时
- **THEN** 胜出 expectKind MUST 为 `duration`

#### Scenario: Latest one occurrence ignored for modality

- **WHEN** 双线均有把握，且时间上最近的真记录为 `eventType=one`，其前一条可计量为 number
- **THEN** 胜出 expectKind MUST 为 `amount`（MUST NOT 因该 one 记录取消或改写胜出）

#### Scenario: Neither confident

- **WHEN** duration 与 amount 均未过门闸
- **THEN** 客户端 MUST NOT 在预测模型或 pending 中附带 expect 字段

### Requirement: Client SHALL format expect copy with unified 约

Card secondary copy and the expect suffix semantics supplied to the server MUST use the unified wording particle「约」(MUST NOT use「需要」). Duration copy MUST follow existing Chinese duration formatting used for today-totals / history (hours and minutes; sub-minute as「不足1分钟」). Amount copy MUST be `{quantity}{unit}` with optional leaf title when the latest amount sample’s event name differs from the root title. Pending MUST send structured fields (`expectKind`, and either `expectDurationSec` or `expectAmount`/`expectUnit`/`expectLeafTitle`) rather than a prebuilt full push alert body.

卡片与供服务端拼接的语义 MUST 统一用「约」不得用「需要」；pending MUST 传结构化字段而非完整推送正文。

#### Scenario: Duration card line

- **WHEN** 胜出为 duration 且中位为 3900 秒
- **THEN** 卡片次级文案 MUST 匹配「预计约1小时5分钟」语义（允许与实现格式函数一致的空格差异）

#### Scenario: Amount with leaf title for pending

- **WHEN** 胜出为 amount=120、unit=毫升、叶子名=配方奶
- **THEN** pending 体 MUST 含 `expectKind=amount`、`expectAmount` 反映 120、`expectUnit=毫升`、`expectLeafTitle=配方奶`
---

### Requirement: Pre-start expect query anchor MUST be prediction nextAt

When the client attaches a winning expect (duration or amount) onto an existing non-appointment root prediction that already has a computed `nextAt`, the time-of-day bucket and recency half-life **query** anchor for that expect computation SHALL be `prediction.nextAt`. The client MUST NOT use `prediction.lastAt` as that query anchor. This MUST NOT change per-sample weighting timestamps: each duration sample’s bucket/recency instant remains that record’s `startTime`; each amount sample remains its occurrence instant. In-progress active-timing ETA MUST continue to query-anchor on the active record’s `startAt` (unchanged).

开事前将胜出 expect 挂到已有 `nextAt` 的非预约根预测上时，duration/amount 加权的**查询锚点** MUST 为该预测的 `nextAt`，MUST NOT 再用 `lastAt`。样本自身加权时刻不变（duration 仍为该次 `startTime`；amount 仍为发生时刻）。进行中 ETA 的查询锚仍为本次 `startAt`。

#### Scenario: Pre-start duration uses nextAt bucket not lastAt

- **WHEN** 某非预约根 `lastAt` 落在日间时段桶、`nextAt` 落在晚间时段桶，且根下日间短睡与夜间长睡的 duration 样本均足以参与加权
- **THEN** 开事前挂载的 duration `expectDurationSec`（若 duration 胜出）MUST 按以 `nextAt` 为查询锚的加权中位计算，MUST NOT 仍以 `lastAt` 为查询锚以致系统性地贴近日间短睡中位

#### Scenario: Day-nap lastAt evening nextAt overnight duration

- **WHEN** 根下至少有 2 条日间短睡（约 1 小时）与 2 条夜间长睡（约 10 小时）已结束计时，且间隔推演给出 `lastAt` 为上午、`nextAt` 约为 19:00，且胜出 expectKind 为 `duration`
- **THEN** 开事前 `expectDurationSec` MUST 明显贴近夜间长睡量级（约 10 小时中位一侧），MUST NOT 明显贴近日间短睡量级（约 1 小时）

#### Scenario: Active ETA still anchors on startAt

- **WHEN** 用户于该根 `nextAt` 附近开始计时且 duration 有把握
- **THEN** 进行中 `expectEndAt` MUST 仍由本次 `startAt` 作查询锚的 duration 中位推得（本 Requirement 不得改为用历史 `lastAt`）

#### Scenario: Amount pre-start also uses nextAt query anchor

- **WHEN** 胜出 expectKind 为 `amount`，且该根已有 `nextAt`
- **THEN** amount 加权查询锚点 MUST 为该 `nextAt`（MUST NOT 为 `lastAt`）
---
---
---
---
---
---

<!-- migrated-from: event-interval-prediction -->

### Requirement: Client SHALL infer next event time from weighted interval history

The Flutter client SHALL compute a predicted next occurrence time (`nextAt`) per catalog root using the single formula `nextAt = lastAt + interval`. The `lastAt` MUST be the latest real feeding occurrence under that root, resolved from home and/or prediction-range history, or—when the window yields no occurrence—from the device-scoped event-last-at cache of previously observed real occurrences for that root (excluding recall-seed synthetics in all cases). The client MUST NOT inject recall-seed synthetic `HistoryRecord`s into the interval-statistics or prediction pipeline, and MUST NOT synthesize pseudo history rows from the last-at cache solely to satisfy the sample gate. For every real record that participates in interval statistics or as `lastAt` (including finished timing with `eventNumber==0`, in-progress timing when included, `one`, and `number`), the occurrence instant MUST be `startTime`, falling back to `createdAt` when `startTime` is missing. The client MUST NOT use `endTime` as the occurrence instant for interval prediction or `lastAt`.

When real samples meet the weighted-interval sample gate, `interval` MUST be the weighted median of real inter-occurrence deltas. Each eligible delta (≥ 15 minutes) MUST receive a weight equal to a **time-of-day affinity** factor times the existing recency weight with age-adjusted half-life. The affinity factor MUST be a decreasing function of the circular local-clock distance (minutes on a 24-hour ring, capped at 12 hours) between the delta’s **start** instant and `lastAt`. Samples whose affinity factor is below a small positive cutoff MUST be excluded. The client MUST NOT use the legacy six wall-clock buckets or the same-bucket → adjacent → all-buckets stepwise set selection as the primary voting path. When at least 2 affinity-eligible weighted samples remain, the client MUST use their weighted median as `interval`. When fewer than 2 remain but a persisted `PredictionRecallSeed` with a valid `interval` (≥ 15 minutes) exists for that root AND a real `lastAt` exists (window or cache), `interval` MUST be `seed.interval`. When real `lastAt` is missing, OR both the sample gate fails and no valid seed interval applies, the event MUST be unpredictable and MUST NOT appear as a predict row / card countdown. The client MUST NOT call backend APIs solely for widget prediction. The client MUST NOT use `PredictionRecallSeed.lastAt` as the prediction anchor when real `lastAt` (window or cache) is missing. Any `nextAt` produced by this requirement remains subject to the historical time-of-day density guard requirement in this capability when that guard is active.

客户端 MUST 用单一公式 `nextAt = lastAt + interval` 推断各目录根下次时刻；`lastAt` MUST 为真喂养最新发生（home 与/或预测 range，窗口未命中时 MUST 可回退 device 维度事件最近发生缓存；排除回忆种子伪记录）；MUST NOT 将回忆种子或 lastAt 缓存合成为伪 `HistoryRecord` 进入间隔统计或凑样本门闸。凡参与间隔统计或作为 `lastAt` 的真记录，发生时刻 MUST 为 `startTime`，缺失时用 `createdAt`；MUST NOT 用 `endTime`。真样本达标时 `interval` MUST 为有效间隔的加权中位：权重 MUST 为**钟点亲和**（间隔起点与 `lastAt` 的本地 24h 环形分钟距离的递减函数）乘既有时间衰减与月龄半衰期；亲和低于截断阈值的样本 MUST 排除。MUST NOT 再以六时段桶及同档→相邻→全桶阶梯集合作为主投票路径。亲和有效样本不少于 2 时 MUST 用其加权中位；不足但有有效种子间隔且有真 `lastAt` 时 MUST 用 `seed.interval`；无真 `lastAt` 或两者皆失败时 MUST 不可预测。不得为小组件预测单独请求后端；无真 `lastAt` 时 MUST NOT 用种子 `lastAt` 作锚点。所得 `nextAt` 在护栏启用时 MUST 再受本能力「历史钟点密度护栏」约束。

#### Scenario: 使用发生时刻构建间隔

- **WHEN** 预测模块处理 `one`、`number` 或已结束的 `time` 类型真记录
- **THEN** 发生时刻 MUST 取 `startTime`，缺失时用 `createdAt`
- **AND** MUST NOT 用 `endTime` 作为间隔或 `lastAt` 的发生锚点

#### Scenario: 过滤过短间隔

- **WHEN** 相邻两次真发生间隔小于 15 分钟
- **THEN** 该间隔 MUST NOT 参与加权统计

#### Scenario: 钟点更近的间隔权重大于更远的间隔

- **WHEN** 某根 `lastAt` 约为本地 19:55，历史中同时存在起点约 19:50 的长间隔与起点约 18:00 的短间隔，且二者均 ≥15 分钟
- **THEN** 客户端 MUST 给起点更接近 `lastAt` 的间隔更高的钟点亲和权重
- **AND** MUST NOT 仅因二者曾同属旧「18 点后」粗桶而赋予相等时段权重

#### Scenario: 低亲和样本不计入中位

- **WHEN** 某间隔起点与 `lastAt` 的环形钟点距离使亲和因子低于实现截断阈值
- **THEN** 该间隔 MUST NOT 进入加权中位集合

#### Scenario: 亲和有效样本不少于 2 时用加权中位

- **WHEN** 截断后仍有不少于 2 条带正权重的真间隔
- **THEN** 客户端 MUST 以这些样本的加权中位数为 `interval` 并计算 `nextAt = lastAt + interval`
- **AND** MUST NOT 使用回忆种子间隔覆盖该中位数

#### Scenario: 日末锚点不被远处白天短间隔主导

- **WHEN** `lastAt` 落在该事件习惯日末附近，且与 `lastAt` 钟点接近的间隔明显长于钟点远离的白天短间隔
- **THEN** 客户端 MUST 以亲和加权后的中位计算 `nextAt`
- **AND** MUST NOT 因远处白天短间隔条数更多而把 `nextAt` 落在 `lastAt` 之后仅一个短间隔处

#### Scenario: 亲和有效样本不足时使用种子间隔

- **WHEN** 某根亲和有效真样本少于 2，且存在有效 `PredictionRecallSeed.interval`，且该根有真 `lastAt`（窗口或事件最近发生缓存）
- **THEN** 客户端 MUST 以 `seed.interval` 为间隔并计算 `nextAt = lastAt + interval`
- **AND** MUST NOT 依赖种子合成伪记录条数来满足样本门闸

#### Scenario: 样本不足且无种子

- **WHEN** 某根亲和有效真样本不足且无有效种子间隔
- **THEN** 该事件 MUST 标记为不可预测且 MUST NOT 出现在 predict 行

#### Scenario: 无真 lastAt 不预测

- **WHEN** 某根在 home∪range 与事件最近发生缓存中均无法解析发生时刻
- **THEN** 客户端 MUST NOT 产出该根预测
- **AND** MUST NOT 使用 `PredictionRecallSeed.lastAt` 作为推演锚点

#### Scenario: 窗口未命中但缓存有 lastAt 且有种子

- **WHEN** 某根 home∪range 无真发生，事件最近发生缓存有时刻 T，且存在有效 `PredictionRecallSeed.interval`
- **THEN** 客户端 MUST 以 `lastAt = T` 与 `seed.interval` 计算 `nextAt`
- **AND** MUST NOT 为凑样本门闸而把 T 写成伪 `HistoryRecord`

#### Scenario: 禁止种子伪历史进入推演

- **WHEN** 存在回忆种子合成记录
- **THEN** 间隔统计与 `lastAt` 解析 MUST NOT 计入这些伪记录

#### Scenario: 禁止六桶阶梯主路径

- **WHEN** 客户端计算非预约根的间隔中位
- **THEN** MUST NOT 再以「同档桶样本 ≥2 则只用同档、否则相邻、否则全桶等权」作为主投票路径

### Requirement: Recency half-life SHALL adapt to baby age in months

The client SHALL derive `halfLifeDays` from `BabyProfile.birthDate` using fixed month-age bands: 0–2 months → 7 days; 2–4 → 10; 4–6 → 14; 6–12 → 21; 12+ → 30. Recency weight MUST use `exp(-ln(2) * ageDays / halfLifeDays)`. When birth date is missing or placeholder-invalid, half-life MUST default to 14 days.

半衰期 MUST 随宝宝月龄分段调整；无效生日 MUST 回退 14 天半衰期。

#### Scenario: 新生儿较短半衰期

- **WHEN** 宝宝月龄小于 2 个月且 birthDate 有效
- **THEN** 半衰期 MUST 为 7 天

#### Scenario: 无效生日回退

- **WHEN** birthDate 缺失或为 placeholder 无效值
- **THEN** 半衰期 MUST 为 14 天
- **AND** 预测 MUST 仍可运行（若样本足够）

### Requirement: Active timing records SHALL take priority over predictions

Records with `eventNumber == 0` and unset end time per `historyInstantUnset` MUST be treated as active timing sessions. They MUST NOT contribute interval samples. They MUST appear as widget rows before prediction rows and MUST suppress a predict row for the same `eventId`.

进行中计时 MUST 优先占行且 MUST NOT 与同窗 eventId 的 predict 行并存。

#### Scenario: 睡眠进行中占行

- **WHEN** 存在未结束的 `time` 类型睡眠记录
- **THEN** 小组件 MUST 展示 active 行（事件名 + 进行中 elapsed）
- **AND** MUST NOT 为同一 eventId 展示 predict 行

### Requirement: Overdue predictions SHALL sort before upcoming by nextAt

When `nextAt` is before current time, the client MUST mark status `overdue`. All predictable events MUST sort globally by `nextAt` ascending (overdue included). Widget native UI MUST render overdue copy as 「已超时 · 约 X 分钟/小时/天」 computed at render time from `nextAt`.

过期事件 MUST 按 nextAt 参与全局排序；overdue 文案 MUST 在 native 渲染时动态计算。

#### Scenario: 已超时喂奶排前

- **WHEN** 喂奶 `nextAt` 已过去 25 分钟且换尿布 `nextAt` 在未来
- **THEN** predict 排序 MUST 使喂奶排在换尿布之前

#### Scenario: overdue 文案单位

- **WHEN** native 渲染 overdue 且超出 60 分钟未达 24 小时
- **THEN** 文案 MUST 使用「约 N 小时」而非仅分钟
---
---

### Requirement: Appointment events MUST be excluded from interval-sample prediction

The client MUST NOT apply interval-sample next-occurrence prediction to events with `isAppointment` true (resolved at catalog root). Non-appointment events SHALL keep existing `event-interval-prediction` behavior. Appointment next time MUST follow `appointment-event-client`. 预约事件（按根）**不得** 用间隔样本推演下次；非预约保持既有间隔预测；预约下次时间见 `appointment-event-client`。

#### Scenario: Routine feeding still uses intervals

- **WHEN** 事件 `isAppointment` 为假且满足既有样本门槛
- **THEN** 客户端 MUST 按既有间隔预测规格计算 nextAt

#### Scenario: Appointment skips interval engine

- **WHEN** 根事件 `isAppointment` 为真
- **THEN** 间隔预测引擎 MUST NOT 为该事件输出基于样本间隔的 nextAt
---
---

### Requirement: Client SHALL guard nextAt with a per-root historical time-of-day histogram

After a candidate `nextAt` is computed for a non-appointment catalog root (from affinity-weighted median or seed interval), when the root has at least a configured minimum number of real historical occurrences (default **7**) usable for density, the client MUST evaluate the local clock time of `nextAt` against a **circular daily histogram** built from that root’s real occurrence clock times (same occurrence instant rules as interval prediction; excluding recall-seed synthetics). The histogram MUST use fixed-width bins covering 24 local hours (default **30-minute** bins). The client MAY smooth each bin with its circular neighbors. The client MUST compute a relative score of the bin containing `nextAt` (after optional smoothing) divided by the maximum bin score on that root. When the relative score is below a configured threshold (default **0.2**), that candidate is a **cold** candidate. The client MUST prefer candidates in this order, accepting the first whose relative score meets the threshold (**hot**): (1) primary median or seed `nextAt`; (2) when primary was from affinity median (not seed-only), weighted median of affinity-eligible samples whose duration is ≥ the primary median, when at least 2 such samples exist; (3) weighted median of affinity-eligible samples that cross a local calendar day boundary, when at least 2 such samples exist. When a hot candidate is accepted, the prediction MUST NOT be marked time-of-day low-confidence. When **no** hot candidate exists, the client MUST still keep a `nextAt`: for affinity paths MUST keep the **primary** median candidate; for seed-only paths MUST keep the seed-derived `nextAt`; and MUST mark the prediction as time-of-day low-confidence. The client MUST NOT return unpredictable solely because all evaluated candidates are cold. When the root has fewer than the minimum occurrences for density, the client MUST NOT apply this guard (MUST NOT mark low-confidence solely for density). The client MUST NOT use a globally hard-coded clock cutoff such as 「after 20:00」to implement this guard.

非预约根在得出候选 `nextAt`（亲和中位或种子间隔）后，当该根可用于密度的真发生次数不少于配置下限（默认 7）时，客户端 MUST 用该根真发生本地钟点构建**环形日直方图**（默认 30 分钟一格，MAY 邻格平滑；发生时刻规则与间隔预测一致，排除回忆种子），并计算 `nextAt` 所在格相对峰值的比值；低于阈值（默认 0.2）视为**冷**候选。客户端 MUST 按序优先采纳**第一个热区**候选：（1）主中位或种子；（2）非纯种子时，亲和有效且时长 ≥ 主中位的样本中位（≥2 条）；（3）亲和有效且跨本地自然日的样本中位（≥2 条）。采纳热区时 MUST NOT 标记钟点把握不足。若无一热区候选，MUST 仍保留 `nextAt`：亲和路径 MUST 保留**主中位**候选；纯种子路径 MUST 保留种子 `nextAt`；并 MUST 标记钟点把握不足。MUST NOT 仅因候选皆冷而不可预测。发生次数不足下限时 MUST NOT 启用本护栏（MUST NOT 仅因此标记把握不足）。MUST NOT 用全局写死钟点（如「20:00 后」）实现本护栏。

#### Scenario: 冷区主候选被跳过且跨日热区胜出

- **WHEN** 主中位 `nextAt` 相对峰值 &lt; 阈值，且亲和有效样本中存在不少于 2 条跨本地自然日的间隔，其加权中位对应的 `nextAt` 相对峰值 ≥ 阈值
- **THEN** 客户端 MUST 采用该跨日热区候选
- **AND** MUST NOT 标记钟点把握不足
- **AND** MUST NOT 因全局写死「20 点后」规则而拒绝（仅因该根直方图）

#### Scenario: 主候选热区直接采用

- **WHEN** 主中位或种子算出的 `nextAt` 相对峰值 ≥ 阈值，且该根真发生数 ≥ 密度下限
- **THEN** 客户端 MUST 采用该候选
- **AND** MUST NOT 标记钟点把握不足

#### Scenario: 皆冷时保留主候选并标记把握不足

- **WHEN** 主候选与设计允许的回退候选均未达到相对峰值阈值（皆冷），且该根真发生数 ≥ 密度下限
- **THEN** 客户端 MUST 保留主中位（或纯种子路径的种子）`nextAt`
- **AND** MUST 标记该预测为钟点把握不足
- **AND** MUST NOT 仅因此将该根标为不可预测

#### Scenario: 样本过少不启用护栏

- **WHEN** 某根真发生次数低于密度下限
- **THEN** 客户端 MUST NOT 仅因直方图相对峰值而拒绝或标记钟点把握不足

### Requirement: Client SHALL auto-reanchor once after all-cold without persisting missAnchor

When interval prediction for a non-appointment root follows the existing affinity-weighted median path (not recall-seed-only) and the ordered candidates primary → gePrimary → crossDay all fail the time-of-day histogram density guard, the client MUST perform **at most one** automatic reanchor step before returning: treat the cold primary candidate `nextAt₀ = trueLastAt + interval₀` as the time-of-day affinity anchor to recollect affinity samples and recompute `interval₁`; then set `nextAt₁ = trueLastAt + interval₁` (additive base MUST remain the true latest occurrence tip, MUST NOT be `nextAt₀`). If affinity samples after reanchor are insufficient to form `interval₁`, the client MUST keep `nextAt₀` with time-of-day low-confidence. If `nextAt₁` passes the density guard, the client MUST return `nextAt₁` without low-confidence. If `nextAt₁` still fails the guard, the client MUST return `nextAt₁` with time-of-day low-confidence and MUST NOT perform a second automatic reanchor. The client MUST NOT persist a local missAnchor (or equivalent) for this step. When the path is recall-seed-only (`usedSeed`), the client MUST NOT perform this automatic reanchor; seed-cold behavior remains soft-retain of the seed candidate.

非预约根在非种子路径上按既有亲和中位，且 primary→gePrimary→crossDay 皆未过钟点密度护栏时，客户端 MUST 在返回前做**至多一次**自动换锚：以冷主候选 `nextAt₀ = 真 lastAt + interval₀` 为钟点亲和锚重采样本得 `interval₁`，再令 `nextAt₁ = 真 lastAt + interval₁`（加法基 MUST 仍为真 tip，MUST NOT 为 `nextAt₀`）。换锚后样本不足无法得 `interval₁` 时 MUST 保留 `nextAt₀` 并标钟点把握不足。`nextAt₁` 过护栏 MUST 返回且不标不足；仍不过 MUST 返回 `nextAt₁` 并标不足，且 MUST NOT 再自动跳第二次。MUST NOT 为本步持久化本机 missAnchor。纯回忆种子路径 MUST NOT 自动换锚；种子冷仍软留种子候选。

#### Scenario: 皆冷后一次换锚且落点从真 tip 加

- **WHEN** 非种子路径 primary→gePrimary→crossDay 皆冷，且以 `nextAt₀` 换锚后可得 `interval₁`
- **THEN** 候选 `nextAt₁` MUST 等于真最新发生 tip + `interval₁`
- **AND** MUST NOT 等于 `nextAt₀ + interval₁`（除非与 tip+`interval₁` 数值巧合）

#### Scenario: 换锚后热则采用

- **WHEN** `nextAt₁` 通过密度护栏
- **THEN** 返回预测 MUST 使用 `nextAt₁`
- **AND** MUST NOT 标记钟点把握不足

#### Scenario: 换锚后仍冷则软留且不再跳

- **WHEN** `nextAt₁` 仍未通过密度护栏
- **THEN** 返回预测 MUST 使用 `nextAt₁`
- **AND** MUST 标记钟点把握不足
- **AND** MUST NOT 再进行第二次自动换锚

#### Scenario: 种子路径不自动跳

- **WHEN** 预测走回忆种子间隔（亲和样本不足）且种子候选落冷
- **THEN** MUST NOT 执行自动换锚
- **AND** MUST 软留种子候选（既有种子软标行为）
---

### Requirement: Prediction row lastAt MUST fall back to cache on window miss

When building hot smart-prediction rows, `SmartPredictionRow.lastAt` MUST be `latestOccurrenceAtForRecords(windowRecords) ?? cache[root]`. A non-null value from either source MUST count as real `lastAt` for「上一次」copy and for forecast-on CTA / card-tap branches that gate on `lastAt == null`. The client MUST NOT treat cache miss + window miss as proof the event never occurred beyond showing「暂无」/supplement affordances already specified. 组行 `lastAt` MUST 为窗口最新 ?? 缓存；任一非空 MUST 视为真 lastAt 供文案与有无 lastAt 分支；两者皆无时保持既有「暂无」/补充流。

For **non-appointment** roots: when card `lastAt` comes only from tip/cache and `home∪range` cannot resolve a real `HistoryRecord`, the last-occurrence label MUST NOT open `showHomeHistoryEditSheet`. For **appointment** roots: last-occurrence tap edit MUST follow `appointment-event-client`（点按再不限窗 filter 后开 sheet），and MUST NOT be blocked solely because the record is absent from the near window. 非预约：仅缓存且近窗无真 record 时 MUST NOT 开编辑 sheet。预约：MUST 按预约能力点按再拉，不得仅因近窗缺失而禁止点按编辑。

#### Scenario: 窗口未命中用缓存展示

- **WHEN** 热态某根在 home∪range 无真记录，但该 `deviceNo` 缓存有该根时刻 T
- **THEN** 该卡 `lastAt` MUST 为 T，「上一次」MUST 展示 T 的本地可读文案（不得为「暂无」）

#### Scenario: 窗口命中优先于更旧缓存

- **WHEN** 窗口最新真发生为 T2，缓存为更早的 T1
- **THEN** 该卡 `lastAt` MUST 为 T2

#### Scenario: 非预约仅缓存时不开放编辑 Sheet

- **WHEN** 非预约卡上 `lastAt` 仅来自缓存且 home∪range 无法解析该根真 `HistoryRecord`
- **THEN** 「上一次」文案 MUST NOT 打开 `showHomeHistoryEditSheet`

#### Scenario: 预约仅近窗缺失仍可点按再拉编辑

- **WHEN** 预约卡展示上次发生且 home∪range 无法解析该根真 `HistoryRecord`
- **THEN** 客户端 MUST 仍允许点按上次行并按 `appointment-event-client` 再 filter 后尝试打开编辑 sheet
- **AND** MUST NOT 仅因近窗缺失而禁用点按
---
---
---
---

### Requirement: Live nextAt MAY be rewritten by missed-cycle chase after true-lastAt formula

After the client produces a candidate `nextAt` for a non-appointment root via the true-`lastAt` + interval path（including TOD density guard / autoSkip）, **live** consumers MUST apply `predict-missed-cycle-reanchor` when enabled for that call path. The additive base for the initial candidate MUST remain the true latest occurrence；missed-cycle steps MAY then use a predicted tip solely as a virtual affinity/additive anchor without writing history. Expect-anchor-chain callers MUST leave missed-cycle chase disabled.

live 路径在真 lastAt 公式候选后 MUST 可经漏记追赶改写/清空 nextAt；初始加法基 MUST 仍为真发生；expect 锚点链 MUST 关闭追赶。

#### Scenario: live 启用追赶

- **WHEN** `predictNextForEventKey` / `predictAllUpcoming` 用于智能预测、3h 或 Widget
- **THEN** 客户端 MUST 在候选 nextAt 上启用漏记追赶（见 `predict-missed-cycle-reanchor`）
---

<!-- migrated-from: growth-trajectory-predict -->

### Requirement: Growth trajectory module SHALL gate by entitlement or VIP without feeding eligibility

The client SHALL treat growth-trajectory as effectively unlocked when the catalog entitlement for `growth_trajectory_predict` is active **or** the user is VIP. The module MUST NOT require a feeding-eligibility scene or progress gate before unlock or prediction. Locked non-VIP users MUST be offered invite-code and/or payment unlock consistent with catalog (`inviteDurationDays` default 7 days; payment SKU ¥19 for 30 days; MUST NOT present a permanent purchase path for this feature). 成长轨迹 **必须** 以功能权益或 VIP 为有效开通；**不得** 要求喂养资格门闸；未开通非 VIP **必须** 提供与 catalog 一致的邀请（默认 7 天）与支付（¥19/30 天）路径，**不得** 提供本功能永久购买。

#### Scenario: VIP 免开通可用

- **WHEN** 用户为 VIP 且成长轨迹权益未单独开通
- **THEN** 客户端 MUST 将成长轨迹视为已开通
- **AND** MUST 允许进入预测流程（仍受服务端日限约束）

#### Scenario: 非 VIP 未开通引导

- **WHEN** 用户非 VIP 且成长轨迹未解锁
- **THEN** 模块 MUST 展示开通引导（邀请码与/或支付，依 catalog）
- **AND** MUST NOT 展示「轨迹预测」主 CTA 直至有效开通

#### Scenario: 支付为 30 天非永久

- **WHEN** 用户通过支付开通成长轨迹
- **THEN** 开通有效期 MUST 为 catalog 产品 `durationDays`（种子 30）
- **AND** 客户端 MUST NOT 将本功能表述为永久开通

### Requirement: Client SHALL load latest trajectory result on entry when unlocked

When growth trajectory is effectively unlocked, entering the AI analysis page SHALL request the Go latest-result API for the current `device_no` and, if a stored Markdown result exists, display it with a「重新预测」control. 已开通时进入 AI 分析页 **必须** 请求 Go 最新结果；有存储结果时 **必须** 展示 Markdown 并提供「重新预测」。

#### Scenario: 有历史结果直出

- **WHEN** 用户已开通且服务端存在该 device 最新轨迹 Markdown
- **THEN** 模块 MUST 展示该结果
- **AND** MUST 显示「重新预测」
- **AND** MUST NOT 默认自动开始新一轮问答

#### Scenario: 无历史结果

- **WHEN** 用户已开通且无最新结果
- **THEN** 模块 MUST 显示「轨迹预测」
- **AND** MUST NOT 伪造结果文案

### Requirement: Trajectory session SHALL use Go SSE with thinking, question, and result phases

The client SHALL call only Go APIs (not Python). Starting or answering a turn MUST consume an SSE (or equivalent streamed) session that can emit thinking deltas, a question payload, a result payload, and errors. While thinking is streaming, the module MUST show an adaptive-height thinking area and MUST apply the shared `\r` stage-clear rules via `applyThinkingStageDelta` (or equivalent). When a question or result event arrives, the client MUST hide the thinking area. When a question presents visible free-text input (`format=free_text`, or choice after manual text entry), voice fill into that field MUST follow `growth-trajectory-voice-input`. 客户端 **必须** 只请求 Go；回合 **必须** 消费含 thinking / question / result / error 的流；思考中 **必须** 自适应高度展示并以 `\r` 规则更新；收到 question 或 result 后 **必须** 隐藏思考区；出现可见文本输入时语音填框见 `growth-trajectory-voice-input`。

#### Scenario: 点击轨迹预测进入流式思考

- **WHEN** 已开通用户点击「轨迹预测」或「重新预测」且日限未拒
- **THEN** 客户端 MUST 隐藏该主按钮并开始 turn 流
- **AND** MUST 实时展示 thinking（支持 `\r` 清阶段）
- **AND** 思考区高度 MUST 随内容自适应（可设上限并内部滚动）

#### Scenario: 收到提问

- **WHEN** 流返回 `question`
- **THEN** 客户端 MUST 隐藏思考区
- **AND** MUST 在当前卡片内展示题干
- **AND** 当 `format` 为 choice 时 MUST 渲染恰好两个选项按钮（文案为服务端 `choices`，不写死「是/否」）
- **AND** 当 `format` 为 free_text 时 MUST 提供输入与提交
- **AND** 当文本输入可见时 MUST 提供按住说话填框（见 `growth-trajectory-voice-input`）

#### Scenario: 收到结果

- **WHEN** 流返回 `result` Markdown
- **THEN** 客户端 MUST 隐藏思考区
- **AND** MUST 以富文本/Markdown 展示结果
- **AND** MUST 显示「重新预测」

#### Scenario: 日限错误 Toast

- **WHEN** Go 返回日限或业务错误 message
- **THEN** 客户端 MUST Toast 该 message（或非空服务端文案）
- **AND** MUST NOT 在本地自行累计或拦截「第 N 次」日限
- **AND** 问答中途 submit 失败以外的成功提问 MUST NOT 被客户端计为一次日限消耗

### Requirement: Question submit SHALL resume the same session without client-side daily counting

Submitting an answer SHALL send `sessionId` and the answer to Go and await the next streamed phase. The client MUST NOT increment any local daily-usage counter on question submit. 提交回答 **必须** 携带 session 并等待下一阶段流；客户端 **不得** 因提问提交而本地计日次。

#### Scenario: 双选项提交

- **WHEN** 用户点击两个 choice 之一
- **THEN** 客户端 MUST 提交该选项文案或约定 value
- **AND** MUST 再次进入思考/下一 phase 流

#### Scenario: 自由文本提交

- **WHEN** 用户提交非空 free_text
- **THEN** 客户端 MUST 提交文本并继续会话
- **AND** 空提交 MUST NOT 结束会话为成功结果（须提示或忽略）

### Requirement: Growth trajectory commercial catalog SHALL expose invite and timed payment only

Catalog for `growth_trajectory_predict` SHALL expose invite_code (and optional other non-permanent methods per server) and a payment product whose grant duration is 30 days at seed price 1900 fen. The feature MUST NOT ship a permanent entitlement SKU for growth trajectory. 目录项 **必须** 支持邀请与 30 天付费种子；**不得** 提供成长轨迹永久 SKU。

#### Scenario: 开通中心可见

- **WHEN** 功能 catalog 包含 `growth_trajectory_predict` 且 status 启用
- **THEN** 开通中心 MUST 展示对应卡片与开通 CTA
- **AND** 邀请文案 MUST 可体现 `inviteDurationDays`（缺字段时弱化，不得用付费天数冒充邀请天数）

### Requirement: Unlocked growth trajectory CTA SHALL show account daily usage copy

When growth trajectory is effectively unlocked and the module shows「轨迹预测」or「重新预测」, the client SHALL display secondary text under that control in the form「今日已用 {usedToday}/{dailyLimit} 次」, using values from Go (`latest` and/or successful `result`). The client MUST NOT disable the button solely because usage reached the limit; exhausting the day MUST still allow tap, and the server rejection MUST surface via Toast. 已开通且展示预测 CTA 时 **必须** 在按钮下方显示「今日已用 used/limit 次」；用尽 **不得** 仅因此灰掉按钮，点后超限 **必须** Toast。

#### Scenario: 展示今日已用

- **WHEN** 用户已开通成长轨迹且 CTA 为「轨迹预测」或「重新预测」
- **AND** 服务端已提供 usedToday 与 dailyLimit（例如 2 与 5）
- **THEN** 客户端 MUST 在该按钮下方展示「今日已用 2/5 次」

#### Scenario: 用尽仍可点并 Toast

- **WHEN** usedToday >= dailyLimit
- **AND** 用户点击「重新预测」或「轨迹预测」
- **THEN** 客户端 MUST 仍发起 turn（或不拦截点击）
- **AND** 若 Go 以日限业务错误拒绝 MUST Toast 其 message

### Requirement: Growth trajectory latest and result SHALL expose usedToday and dailyLimit

Go SHALL include integer fields `usedToday` and `dailyLimit` on `GET .../growth-trajectory/latest` data and on successful SSE `result` payloads, reflecting the **account (wxId)** Shanghai-day usage counter and configured daily cap. 成长轨迹 latest 与成功 result **必须** 回传账号维 `usedToday`、`dailyLimit`。

#### Scenario: latest 带回用量

- **WHEN** 已开通用户请求 latest
- **THEN** 响应 data MUST 含 usedToday 与 dailyLimit（非负整数）

### Requirement: Trajectory result Markdown SHALL NOT be a day-by-day schedule

The growth-trajectory generate output SHALL describe the next 7 days as holistic「可能发生什么 / 需要注意什么」(and optional feeding/summary sections) with ample emoji for readability, and MUST NOT structure the primary advice as「第1天…第N天」daily agenda. Fallback templates MUST follow the same rule. 最终 Markdown **必须** 以整段 7 天注意点为主并多用 emoji，**不得** 以按日日程为主要结构。

#### Scenario: 无按日标题

- **WHEN** 智能体产出成长轨迹结果
- **THEN** 正文 MUST NOT 以「第1天」…「第7天」作为主要分节骨架
- **AND** MUST 包含面向「未来7天」的注意/变化类内容并使用 emoji

### Requirement: Growth trajectory UI SHALL be reachable from AI analysis hub after unlock

The growth-trajectory prediction session UI (latest result, predict/restart, thinking, Q&A, Markdown result, usage copy) SHALL be presented on a dedicated workspace route opened from the AI analysis hub after the capability is effectively unlocked. The hub growth card SHALL offer unlock when locked and SHALL navigate to the workspace when unlocked. The hub MUST NOT call growth-trajectory `ensureLatest` solely because the user opened the hub. 成长轨迹预测会话 UI **必须** 在 Hub 有效开通后进入的独立工作台展示；Hub 成长卡未开通时 **必须** 提供开通，已开通时 **必须** 可进入工作台；**不得** 仅因打开 Hub 调用 `ensureLatest`。

#### Scenario: 未开通停在 Hub

- **WHEN** 用户非 VIP 且成长轨迹未解锁
- **THEN** Hub 成长卡 MUST 提供邀请/支付等开通路径（与既有规则一致）
- **AND** MUST NOT 进入可发起 turn SSE 的工作台主流程

#### Scenario: 已开通进子页再拉历史

- **WHEN** 用户已有效开通成长轨迹
- **AND** 从 Hub 进入成长工作台
- **THEN** 工作台 MAY/MUST 按需 `ensureLatest` 展示历史结果
- **AND** 用户仅停留 Hub 时客户端 MUST NOT 因此强制 `ensureLatest`

### Requirement: Growth workspace session chrome copy SHALL follow growth feature accent

While the growth-trajectory session UI is visible on its workspace route, user-facing session chrome copy (intro blurb, locked/empty muted hints, thinking pane text, question prompt text) MUST use the growth catalog feature accent from `resolveFeatureColor` for `growth_trajectory_predict`. Copy on light panels MUST remain readable via full or slightly deepened accent. This requirement MUST NOT change SSE / Q&A / unlock / daily-limit behavior, and MUST NOT require converting the page into a Hub-style glass card. 成长工作台会话 chrome 文案 **必须** 跟成长功能色；**不得** 改变会话业务或强制改成 Hub 玻璃卡结构。

#### Scenario: Locked growth hint uses accent

- **WHEN** growth is not effectively unlocked and the locked hint is shown
- **THEN** that hint text color MUST use the growth feature accent

#### Scenario: Asking prompt uses accent

- **WHEN** the workspace is in asking phase with a question prompt
- **THEN** the prompt text color MUST use the growth feature accent

### Requirement: Growth latest result SHALL be user-isolated
Growth trajectory latest results SHALL be stored and returned per `(wx_id, device_no)`. Entering the growth detail page SHALL auto-load that user's latest cache for the current baby without consuming the daily quota. 成长轨迹最新结果 **必须** 用户隔离；进详情自动加载缓存且不扣次。

#### Scenario: Load cache on enter
- **WHEN** 用户进入成长轨迹详情且该用户该宝宝已有 latest
- **THEN** 界面 MUST 展示该缓存结果且 MUST NOT 因此增加 usedToday

#### Scenario: Other user cannot see
- **WHEN** 另一账号绑定同一宝宝进入成长详情
- **THEN** MUST NOT 自动展示前一账号的结果

### Requirement: Growth generation SHALL support trial soft access and claim
Growth prediction generation SHALL authorize soft access when `trialAvailable` and SHALL claim 24h user entitlement on first successful persistence per `feature-free-trial`. 成长轨迹生成 **必须** 支持试用 soft access 与首次成功 claim。

#### Scenario: Trial first success
- **WHEN** `trialAvailable` 用户完成一次成功的轨迹预测落库
- **THEN** MUST claim 24h 用户权益并消耗试用资格

### Requirement: Growth trajectory thinking stream SHALL include LLM reasoning deltas

In addition to LangGraph node orchestration captions emitted via `with_node_thinking` (or equivalent), the growth-trajectory Python graph SHALL stream LLM reasoning/thinking content to the existing SSE `thinking` channel when the model exposes it (`llm_client.stream` with thinking enabled, or equivalent). Orchestration-stage clears MUST continue to use `\r` only at stage boundaries; per-token LLM thinking MUST NOT prepend `\r` on every chunk. Go and Flutter MUST continue to pass through `thinking` events unchanged. 成长轨迹 **必须** 在编排 caption 之外透出 LLM 思考增量（模型支持时）；token 级 **不得** 每片 `\r`；Go/Flutter 透传不变。

#### Scenario: 节点间可见 LLM 思考

- **WHEN** 用户开始轨迹预测且模型返回 reasoning/thinking 增量
- **THEN** 客户端思考区 MUST 逐步展示这些增量（可与编排文案衔接）
- **AND** MUST NOT 仅在整段 `invoke` 结束后才突然出现长文

#### Scenario: 无 reasoning 时仍有编排 caption

- **WHEN** 模型不提供 reasoning_content
- **THEN** 客户端 MUST 仍至少展示节点编排阶段文案
- **AND** MUST NOT 因缺少 LLM thinking 而失败整轮

### Requirement: Growth primary CTA SHALL sit below body content

The growth-trajectory workspace SHALL place「轨迹预测」/「重新预测」and `今日已用 x/y 次` below the main body, not in the AppBar. 成长主 CTA 与用量 **必须** 在正文下。

#### Scenario: AppBar 无预测按钮

- **WHEN** 用户查看已开通成长工作台
- **THEN** AppBar actions MUST NOT 包含轨迹预测/重新预测

### Requirement: Growth trajectory SHALL show a long-wait hint only while streaming

While a growth-trajectory turn is in the streaming thinking phase, the workspace SHALL show a static hint that analysis is being prepared for this child, that it takes a while, and that the user may leave and return later to see the result. The hint MUST remain visible for the whole streaming phase and MUST NOT be written into the streaming thinking text. The hint MUST NOT be shown while the workspace is asking the user to answer a question. 成长轨迹仅在流式思考阶段 **必须** 展示静态等待说明，且 **不得** 写入思考流正文；提问作答阶段 **不得** 展示该说明。

#### Scenario: 流式思考中可见等待说明

- **WHEN** 成长轨迹处于流式思考且结果或下一题尚未返回
- **THEN** 页面 MUST 在思考区之外展示等待说明
- **AND** 思考流增量 MUST NOT 清除或替换该说明

#### Scenario: 提问阶段不展示离开提示

- **WHEN** 成长轨迹处于向用户提问并等待作答
- **THEN** 页面 MUST NOT 展示「可以先离开、回来再看结果」的等待说明

#### Scenario: 空闲或已有结果时不展示该说明

- **WHEN** 成长工作台处于未开始、加载历史或已展示结果
- **THEN** 页面 MUST NOT 展示上述等待说明

### Requirement: Asking phase SHALL offer restart of the whole trajectory session

While the growth-trajectory workspace is asking the user a question, the client SHALL show a「重新预测」control. Activating it MUST start a new session via the existing restart turn (`action=restart` with an empty `sessionId`) and MUST NOT resume or edit the in-progress question. The client MUST NOT show this control while a turn stream is in flight. The client MUST NOT increment a local daily-usage counter because of this restart. 提问阶段客户端 **必须** 展示「重新预测」；点击 **必须** 以空 `sessionId` 的既有 restart 整轮重开，**不得** 回到上一题或修改已提交答案。思考流进行中 **不得** 展示该控件。客户端 **不得** 因这次重开而本地计日次。

#### Scenario: 提问中可以整轮重来

- **WHEN** 成长轨迹处于向用户提问并等待作答，且用户已开通
- **THEN** 页面 MUST 展示「重新预测」
- **AND** 该控件 MUST NOT 位于选项按钮组内部

#### Scenario: 点击后进入新一轮思考

- **WHEN** 用户在提问阶段点击「重新预测」且服务端未拒绝
- **THEN** 客户端 MUST 以 restart、空 sessionId 发起新一轮
- **AND** MUST 隐藏当前题目并进入流式思考
- **AND** MUST NOT 把本次点击计为本地日限消耗

#### Scenario: 思考中不提供重开

- **WHEN** 成长轨迹处于流式思考且本轮请求尚未结束
- **THEN** 页面 MUST NOT 展示「重新预测」

#### Scenario: 重开失败保留已有结果

- **WHEN** 提问阶段的重新预测失败，且页面上已有上一次结果
- **THEN** 客户端 MUST Toast 服务端或既有失败文案
- **AND** MUST 回到展示该已有结果，而不是空白页

### Requirement: Growth trajectory preflight envelope SHALL toast the server message

When a growth-trajectory turn is rejected before SSE starts and the response is an HTTP 200 JSON business envelope with `code != 0` (including daily-limit code 40303), or a non-200 response whose body is that envelope, the client MUST toast the envelope `message` when it is non-empty. The client MUST NOT replace that message with a generic local failure string such as「成长轨迹预测失败」or「成长轨迹预测暂时不可用，请稍后再试」. A real `text/event-stream` body MUST still be parsed as thinking, question, and result events. 成长轨迹 turn 在开流前被拒绝且响应为 `code != 0` 的业务 envelope 时，客户端 **必须** Toast 非空 `message`，**不得** 换成本地通用失败文案；真正的 SSE **必须** 仍按 thinking / question / result 解析。

#### Scenario: 日限 envelope 展示服务端文案

- **WHEN** 用户发起轨迹预测且服务端因当日次数用尽返回 HTTP 200 与非空 `message`（例如「今日成长轨迹预测次数已用完，请明日再来」）
- **THEN** 客户端 MUST Toast 该 `message`
- **AND** MUST NOT Toast「成长轨迹预测暂时不可用，请稍后再试」

#### Scenario: 真正的 turn 流不被当成 envelope

- **WHEN** turn 接口返回 `text/event-stream`
- **THEN** 客户端 MUST 继续按 thinking、question、result 更新界面
- **AND** MUST NOT 把正常 SSE 判成预检失败
---
---

### Requirement: Failed answer turn MUST restore prior ask question

When the client submits a growth-trajectory `answer` turn and the turn fails (SSE error event, business exception, transport failure, or the stream ends while still in streaming without a new question or result), the client MUST restore the previous in-memory question and return to the `asking` phase if a non-empty `sessionId` is still available. The client MUST NOT leave the UI permanently without that question solely because the answer attempt failed. Starting or restarting a predict turn MAY clear the question on failure as today. 提交追问失败时，在会话仍有效的前提下 **必须** 恢复原问题并回到 `asking`；**不得** 仅因提交失败就永久丢掉该追问。`start`/`restart` 失败时可清题。

#### Scenario: Answer SSE error restores question

- **WHEN** 用户处于 asking 并提交答案后 turn 下发 error（或等价失败）
- **THEN** 客户端 MUST 将 `phase` 恢复为 asking 且 MUST 再次展示提交前的同一 `question`
- **AND** MUST 保留可用于重试的 `sessionId`

#### Scenario: Leave and re-enter after failed answer

- **WHEN** 上述失败恢复后用户退出成长轨迹页再进入，且进程内 provider 未被 clear
- **THEN** 客户端 MUST 仍处于 asking 并展示该问题（`ensureLatest` MUST NOT 因 latestLoaded 误清掉该 asking 态）

#### Scenario: Start failure does not invent a question

- **WHEN** `start` 或 `restart` turn 失败且提交前无追问
- **THEN** 客户端 MUST NOT 伪造 question，phase MUST 为 idle 或 ready（有历史结果时）

### Requirement: ensureLatest MUST preserve in-memory ask across re-entry

When the growth-trajectory provider is already in `asking` (with a question) or `streaming`, `ensureLatest` (including `force: true` and re-entry from `GrowthTrajectoryScreen`) MUST return without clearing the question or changing phase to `idle`/`ready` solely due to unlock/catalog timing. The access gate for fetching latest MUST align with detail access (including trial), not only `isFeatureEffectivelyUnlocked`. 内存已处于 asking/streaming 时，`ensureLatest` **必须**保题且不得因开通/试用抖动把 phase 打成 idle；拉 latest 的门闸 **必须** 与可进详情（含试用）对齐。

#### Scenario: Leave asking and re-enter

- **WHEN** 用户在 asking 且有 question 时退出成长轨迹页再进入，且 provider 未被 `clear`
- **THEN** `ensureLatest` MUST NOT 清除该 question
- **AND** phase MUST 保持 asking，UI MUST 再次展示同一问题

#### Scenario: Trial user re-enter does not idle-wipe ask

- **WHEN** 用户仅试用可进详情（`canAccessFeatureDetail` 为真且未 effectively unlocked）并处于 asking
- **THEN** 再进页触发的 `ensureLatest` MUST NOT 因 `!isEffectivelyUnlocked` 将 phase 设为 idle
---
---
---
---
---
---
---

<!-- migrated-from: landscape-kws-models -->

### Requirement: 横屏 KWS 模型主源 MUST 为自有 CDN mobile 包

When the landscape wake engine needs on-device KWS model files that are not already complete under the app support directory, the client MUST download the archive from the first-party CDN URL for the Wenetspeech **mobile** package (`https://resorce.cuplay.top/app/models/kws/sherpa-onnx-kws-zipformer-wenetspeech-3.3M-2024-01-01-mobile.tar.bz2` or an equivalent `--dart-define` override of the same object), and MUST NOT use GitHub Releases as the primary download source. 当横屏唤醒引擎需要本地 KWS 模型且应用支持目录尚未齐全时，客户端 MUST 从自有 CDN 下载 Wenetspeech **mobile** 压缩包（上述 URL 或等价 dart-define 覆盖），MUST NOT 以 GitHub Release 作为主下载源。

#### Scenario: 缺失模型时从 CDN 下载

- **WHEN** 预测横屏启动唤醒且本地 KWS 模型不完整
- **THEN** 客户端 MUST 向自有 CDN mobile 包 URL 发起下载
- **AND** MUST NOT 将 GitHub `k2-fsa/sherpa-onnx` Release URL 作为主源

#### Scenario: 本地已齐全则跳过下载

- **WHEN** 应用支持目录下 mobile 模型目录已含可用的 encoder、decoder、joiner 与 `tokens.txt`
- **THEN** 客户端 MUST NOT 再次下载压缩包
- **AND** MUST 仍确保关键词文件可供 KWS 使用

### Requirement: 本地路径 MUST 对齐官方 mobile 包布局

After extraction, the client MUST resolve model files under the top-level directory name matching the mobile archive (`sherpa-onnx-kws-zipformer-wenetspeech-3.3M-2024-01-01-mobile`). For each of encoder, decoder, and joiner, the client MUST prefer the `*.int8.onnx` file when present, otherwise MUST use the corresponding fp32 `*.onnx` file. Completeness MUST allow mixed int8/fp32 across the three components. 解压后客户端 MUST 在与 mobile 包顶层目录名一致的目录下解析模型；encoder/decoder/joiner 各自优先 `*.int8.onnx`，否则用对应 fp32；完整性 MUST 允许三件混合精度。

#### Scenario: mobile 混合精度可判定齐全

- **WHEN** 目录中存在 `encoder-...int8.onnx`、`decoder-....onnx`（无 int8）、`joiner-...int8.onnx` 与 `tokens.txt`
- **THEN** 完整性校验 MUST 通过
- **AND** KeywordSpotter 配置 MUST 使用上述实际存在的三件路径

#### Scenario: 顶层目录名与包内一致

- **WHEN** 压缩包条目路径以 `sherpa-onnx-kws-zipformer-wenetspeech-3.3M-2024-01-01-mobile/` 开头
- **THEN** 解压落盘根目录 MUST 使用该 `-mobile` 目录名（不得仅认无 `-mobile` 的旧名）

### Requirement: KWS 模型准备失败 MUST 可观测

Download, decompress, or completeness failures for landscape KWS models MUST be recorded via `AppDebugLog` with a dedicated debug tag (e.g. `[LandscapeKws]`) including enough detail to diagnose (HTTP status and/or error kind and/or missing file basenames), and MUST surface a short user-readable reason through the existing landscape status caption path. Silent `catch` without logging is forbidden. 横屏 KWS 模型下载、解压或完整性失败 MUST 经带专用 tag 的 `AppDebugLog` 记录可诊断信息（HTTP 状态与/或错误类型与/或缺失文件名），并 MUST 经既有横屏状态文案路径给出简短可读原因；禁止无日志的静默 `catch`。

#### Scenario: HTTP 非成功

- **WHEN** CDN 下载返回非 2xx 或传输抛错
- **THEN** Debug 日志 MUST 记录失败（含 status 或 err）
- **AND** 左下角状态 MUST 提示模型下载/准备失败类短文案（可点按联调策略保持既有产品行为）

#### Scenario: 解压后缺文件

- **WHEN** 下载成功但解压后缺少 encoder/decoder/joiner/`tokens.txt` 之一
- **THEN** Debug 日志 MUST 标明缺失文件基名
- **AND** `ensureLandscapeKwsModels` MUST 返回失败（null/等价）且 UI 状态可读
---
---
---
---
---
---
---
---
---

<!-- migrated-from: landscape-phone-waterfall-logo -->

### Requirement: 手机横屏第二行及以后卡片 MUST 将事件 logo 置于名称左侧

On phone landscape prediction waterfall (`Orientation.landscape` and `MediaQuery.size.shortestSide < 600`), for non-active-timing compact cards whose **index within their waterfall column is greater than 0** (i.e. not on the visual first row), the event logo MUST appear to the left of the event name, and the client MUST NOT render the large centered hero logo above the countdown on those cards. 在手机横屏预测瀑布流（横屏且 `shortestSide < 600`）中，非计时中的 compact 卡片若在其列内的行索引大于 0（不在视觉第一行），事件 logo MUST 出现在标题行事件名称左侧，且 MUST NOT 再渲染倒计时上方的居中大 logo。

#### Scenario: 手机横屏第二行普通卡

- **WHEN** 手机横屏瀑布流渲染某列中行索引 ≥ 1 的普通（非计时中）预测卡
- **THEN** 标题行 MUST 在事件名称左侧展示小尺寸事件 logo
- **AND** MUST NOT 在倒计时上方展示居中大 logo

#### Scenario: 手机横屏第一行维持大 logo

- **WHEN** 手机横屏瀑布流渲染每列行索引为 0 的普通卡（共同构成视觉第一行）
- **THEN** MUST 保持倒计时上方居中大 logo
- **AND** 标题行 MUST NOT 再额外塞一枚侧 logo
- **AND** MUST NOT 仅因列索引 > 0 而改为侧 logo

### Requirement: 平板横屏 MUST NOT 应用后续行侧 logo 规则

On tablet landscape (`shortestSide >= 600`), prediction waterfall cards MUST keep the pre-change compact logo layout for all rows/columns; the phone later-row inline-logo rule MUST NOT apply. 在平板横屏（`shortestSide >= 600`）下，预测瀑布流 MUST 保持变更前的 compact logo 布局；MUST NOT 套用手机后续行侧 logo 规则。

#### Scenario: 平板横屏各卡不变

- **WHEN** 平板横屏展示多列预测卡
- **THEN** 各卡普通态 MUST 仍使用倒计时上方大 logo（与变更前一致）

### Requirement: 后续行可见 logo MUST 承接飞入锚点与 soonest 心跳

When a card uses the title-inline logo layout, the fly-to landing `logoAnchorKey` MUST wrap that inline logo, and if the card is the soonest heartbeat target, the heartbeat wrapper MUST apply to that visible logo. 当卡片使用标题旁 logo 布局时，飞入落点 `logoAnchorKey` MUST 包裹该侧 logo；若为 soonest 心跳目标，心跳 MUST 作用在该可见 logo 上。

#### Scenario: 第二行 soonest 心跳

- **WHEN** soonest 心跳事件落在手机横屏非首行且为普通卡
- **THEN** 心跳动效 MUST 出现在标题旁小 logo 上
---
---
---
---
---
---
---
---
---

<!-- migrated-from: landscape-voice-barge-in-window -->

### Requirement: barge-in MUST 仅在思考窗开放

After `interrupt_commit` and while waiting for reply TTS (thinking window), the landscape/portrait prediction voice session MAY arm barge-in KWS so a wake phrase can interrupt. Once reply TTS playback is about to start, the client MUST pause or otherwise release KWS microphone ownership and MUST treat barge-in as disarmed for the speaking window. While reply TTS is playing, the client MUST NOT start a microphone capture (including `AudioRecord` / `startStream`) for speech-energy or wake barge-in, and MUST NOT stop playback because of detected speech or a wake phrase. A thinking-window barge-in MUST show subtitle 「我在」, MUST play the short local 叮 asynchronously, and MUST begin listening without waiting for that sound to finish. `interrupt_commit` 之后、回复 TTS 开播之前（思考窗），预测语音会话 MAY 武装 barge-in KWS 以便唤醒词打断。一旦即将开始播放回复 TTS，客户端 MUST pause 或以其它方式释放 KWS 麦克风，并 MUST 在播放窗内将 barge-in 视为已解除。回复 TTS 播放期间客户端 MUST NOT 为开口能量或唤醒打断再开麦克风采集，也 MUST NOT 因检测到说话或唤醒词而停播。思考窗打断 MUST 展示字幕「我在」，MUST 异步播放短本地「叮」，并 MUST 不等该声音结束就开始聆听。

#### Scenario: 思考中可打断

- **WHEN** 已 `interrupt_commit` 且尚未开始播放回复 TTS，且 barge-in 已武装
- **AND** 用户说出唤醒词「胖宝」
- **THEN** 客户端 MUST 走既有 barge-in 路径（停后续 TTS 接收、end、字幕「我在」、异步「叮」、开听）
- **AND** MUST NOT 等「叮」或人声「我在」播完才开听

#### Scenario: 开播前释放 KWS

- **WHEN** 客户端处理 `audio_end` 并即将播放累计 TTS PCM
- **THEN** 客户端 MUST 在开播前 pause/disarm barge-in KWS
- **AND** MUST 经 Debug 记录原因（如 `tts_start`）
- **AND** MUST NOT 在随后的播放期间为打断启动录音

#### Scenario: 播放中唤醒词不打断

- **WHEN** 回复 TTS 正在播放
- **AND** 用户说出唤醒词或发出达到有效音能量的声音
- **THEN** 客户端 MUST NOT 触发 barge-in 打断当前播放
- **AND** MUST NOT 为 barge-in 重新 start/resume KWS 或另开录音占麦

#### Scenario: 播完后按 finish_talk 编排

- **WHEN** TTS 收口发出 `VoiceChatTurnEnded`
- **THEN** 客户端 MUST 按既有 `finish_talk` 续听或回唤醒
- **AND** MUST NOT 在 Speaking 窗内保持 KWS 占麦

### Requirement: 播放窗芯片 MUST NOT 以 barge-in 停 TTS

While reply TTS is playing, tapping the landscape listen chip or the portrait voice ball MUST NOT invoke the barge-in stop-TTS path. 回复 TTS 播放期间，点按横屏聆听芯片或竖屏语音球 MUST NOT 走 barge-in 停 TTS 路径。

#### Scenario: 播中点芯片

- **WHEN** TTS 正在播放且用户点按横屏聆听芯片或竖屏语音球
- **THEN** 客户端 MUST NOT 调用 `stopTts` / discard 打断本轮播放
- **AND** Thinking 窗或假死「请说话」等既有芯片行为 MUST 保持可用（非播中）

### Requirement: 思考窗 MUST 保持屏幕常亮

While the prediction voice session (portrait voice ball or landscape listen chip) is in the thinking window — user utterance committed and reply TTS has not started — the client MUST keep the screen awake via `WakelockPlus` (or equivalent). When thinking ends because reply TTS playback starts, the turn fails, or the session deactivates, the client MUST release this thinking wake reason. The landscape immersive cast wake lock MUST remain independent: releasing the thinking reason MUST NOT disable the screen wake while cast immersion still requires it, and ending cast MUST NOT drop the wake lock while thinking still requires it.

预测语音思考窗（竖屏球或横屏芯片，已提交且回复 TTS 未开播）客户端 MUST 保持屏幕常亮。开播、本轮失败或会话停用 MUST 释放该思考原因。横屏沉浸投屏常亮 MUST 独立：释放思考原因 MUST NOT 关掉仍需要的投屏锁，结束投屏 MUST NOT 关掉仍在思考的锁。

#### Scenario: 思考中不熄屏

- **WHEN** 预测语音进入思考窗且系统空闲超时已到
- **THEN** 客户端 MUST 仍保持屏幕点亮

#### Scenario: 开播后释放思考锁

- **WHEN** 回复 TTS 开始播放
- **THEN** 客户端 MUST 释放思考常亮原因
- **AND** 若无沉浸投屏仍要求常亮，屏幕 MAY 随后按系统策略熄灭
---
---
---
---
---
---
---

<!-- migrated-from: landscape-voice-listen-chip -->

### Requirement: 左下监听 chip MUST 展示 chat WS 连接与本轮聆听态

In landscape prediction, the listen affordance MUST show a connection indicator adjacent to the microphone icon: a red dot when `/voice/chat/ws` is not ready; a green dot when the socket is ready (including while waiting for the wake phrase). The microphone icon MUST be highlighted only when the socket is ready AND the client is actively streaming the current user utterance uplink (`VoiceChatWsClient` listening). The microphone MUST NOT be highlighted solely because a wake turn has started (`awakened`) before uplink listening begins. 预测横屏左下监听入口 MUST 在话筒旁展示连接指示：chat WS 未就绪为红点；已就绪（含待唤醒）为绿点。话筒高亮 MUST 仅在「已连接且本轮正在上送用户语音」时成立；MUST NOT 仅因 `awakened`/文案「我在听…」而高亮。

#### Scenario: 待唤醒且已连接

- **WHEN** 预测横屏已激活且 `/voice/chat/ws` 握手就绪、尚未本轮开麦上送
- **THEN** 话筒旁 MUST 显示绿点
- **AND** 话筒图标 MUST NOT 使用「本轮在听」高亮样式

#### Scenario: 本轮正在听

- **WHEN** chat WS 就绪且 `beginListen` 已成功、正在上送 PCM
- **THEN** 话筒旁 MUST 显示绿点
- **AND** 话筒图标 MUST 高亮

#### Scenario: 未连接

- **WHEN** chat WS 未就绪或已断线
- **THEN** 话筒旁 MUST 显示红点
- **AND** 话筒 MUST NOT 以「本轮在听」高亮

### Requirement: 唤醒后开听 MUST 完成或失败恢复（不得永久「我在听…」）

After wake acknowledgement UI is shown, the client MUST progress through releasing the wake mic, playing the local「我在」prompt, ensuring the chat session, and starting uplink recording, with timeouts on operations that may hang (including wake `pause` and chat `startStream`). If any step fails or times out, the client MUST surface a short user-readable reason, clear the in-turn busy latch, resume wake listening when still active, and MUST NOT leave the status caption stuck on「我在听…」indefinitely. 唤醒确认 UI 展示后，客户端 MUST 推进放麦、播「我在」、确保会话、开麦上送，并对可能挂起的步骤（含唤醒 pause 与 chat startStream）施加超时。任一步失败或超时 MUST 给出可读短因、清除本轮忙锁、在仍激活时恢复唤醒监听，且 MUST NOT 使状态文案无限停在「我在听…」。

#### Scenario: 开麦成功进入请说话

- **WHEN** 唤醒后各启动步骤成功完成
- **THEN** 左下角状态 MUST 进入表示可说话的文案（如「请说话…」）
- **AND** 连接指示 MUST 符合「已连接且本轮在听」

#### Scenario: 开麦超时或失败

- **WHEN** `pause` 或 `startStream`（或会话确保）超时/失败
- **THEN** 左下角 MUST 显示失败类短文案（不得仍为无限「我在听…」）
- **AND** 客户端 MUST 清除本轮忙锁并尝试恢复唤醒监听

### Requirement: 横屏语音启动路径 MUST 可经 Debug 日志观测

Wake-to-listen startup and chat ready transitions MUST be logged via `AppDebugLog` with a dedicated tag (e.g. `[LandscapeVoice]`) including step names and failure causes (truncated/err), without logging secrets. 唤醒到开听的启动步骤与 chat ready 变化 MUST 经带专用 tag 的 `AppDebugLog` 记录步骤名与失败原因，MUST NOT 记录密钥。

#### Scenario: 卡在开听时可对照日志

- **WHEN** Debug 构建下用户唤醒后开听失败或超时
- **THEN** logcat 过滤专用 tag MUST 可见对应步骤失败记录

### Requirement: Listen chip MUST NOT show when landscape voice is paused

When `kPredictionLandscapeVoiceEnabled` is `false`, the smart prediction landscape UI MUST NOT render `_LandscapeVoiceListenChip` (or equivalent listen entry). Tap-to-wake / force-reset via the chip MUST NOT be reachable.

当 `kPredictionLandscapeVoiceEnabled` 为 `false` 时，预测横屏 UI MUST NOT 渲染监听 chip（或等价入口）；经 chip 的点按唤醒 / 强制复位 MUST NOT 可达。

#### Scenario: 暂停时无 chip

- **WHEN** 横屏语音编译期开关关闭
- **THEN** 预测横屏 MUST NOT 出现「说你好胖宝」类监听 chip
---
---
---
---
---
---
---
---
---

<!-- migrated-from: landscape-voice-listen-idle -->

### Requirement: 开听后无有效音超时 MUST 退下

While uplink listening is armed, the client MUST keep a 5-second silence timer. The timer MUST start at successful `beginListen` and MUST reset to 5 seconds on each new effective local speech chunk. It MUST NOT be cancelled for the rest of that listen arming solely because effective speech was detected. If 5 seconds pass with no new effective speech energy, the client MUST end the turn with the「我先退下了」UX and return to wake-waiting, whether or not earlier chunks in that arming were effective. The timer MUST NOT use wake-word detection time as the anchor. When the session enters the thinking window (utterance committed and reply playback has not finished), the client MUST cancel this timer and MUST NOT exit for silence until uplink listening is armed again.

上行聆听武装期间，客户端 MUST 保持 5 秒静音计时。计时 MUST 以 `beginListen` 成功为起点，每块新的有效本地语音能量 MUST 把计时重置为 5 秒，MUST NOT 仅因已检测到有效音就在本轮聆听内永久取消退下。若 5 秒内没有新的有效音，无论本轮先前是否有过有效音，客户端 MUST 以「我先退下了」结束本轮并回到待唤醒。计时 MUST NOT 以唤醒词命中为锚点。进入思考窗（已提交且回复播放尚未结束）时 MUST 取消该计时，并 MUST NOT 因静音退下，直到再次武装上行聆听。

#### Scenario: 五秒无声退下

- **WHEN** `beginListen` 成功且连续 5 秒未出现有效本地语音能量
- **THEN** 客户端 MUST 展示并播放「我先退下了」
- **AND** MUST 结束本轮聆听并恢复待唤醒

#### Scenario: 说完再静音五秒也退下

- **WHEN** 开听后已经检测到有效本地语音能量
- **AND** 其后连续 5 秒没有新的有效音，且仍处于上行聆听而非思考窗
- **THEN** 客户端 MUST 展示并播放「我先退下了」
- **AND** MUST 结束本轮聆听并恢复待唤醒

#### Scenario: 有效音只重置计时

- **WHEN** 开听后 5 秒窗口尚未届满且又检测到一块有效音
- **THEN** 客户端 MUST 把静音计时重置为 5 秒
- **AND** MUST NOT 因此永久取消本轮退下

#### Scenario: 计时锚点在开听成功

- **WHEN** 用户说出「胖宝」后 `beginListen` 成功，且短「叮」与开听并行
- **THEN** 无声 5 秒 MUST 从开听成功起算，不得从唤醒词命中或「叮」播放结束起算

#### Scenario: 思考中不因静音退下

- **WHEN** 用户话语已提交并进入思考窗
- **THEN** 客户端 MUST 取消静音退下计时
- **AND** MUST NOT 因思考期间没有上行语音而播放「我先退下了」

### Requirement: 会话中空 asr_no_result MUST 续听而非整轮退下

When the chat WS delivers `asr_no_result` after the user has already produced effective speech energy in the current listen arming (mid-utterance empty fragment), the client MUST keep or re-arm uplink listening and MUST NOT treat that event as the primary whole-turn exit path that plays「我先退下了」. After that re-listen succeeds, the client MUST arm the same 5-second silence timer again. Whole-turn exit via「我先退下了」for silence MUST be driven by that timer (or an explicit server `exit`), not by every `asr_no_result`. 当本轮开听已出现有效语音能量后，若 chat WS 下发表示空片段的 `asr_no_result`，客户端 MUST 保持或重新开听，MUST NOT 将其作为播放「我先退下了」的整轮主退出路径。续听成功后 MUST 再次武装同一只 5 秒静音计时。无声整轮退下 MUST 由该计时（或显式服务端 `exit`）驱动，而非每一个 `asr_no_result`。

#### Scenario: 有声后空片段续听

- **WHEN** 本轮已检出有效音且随后收到 `asr_no_result`
- **THEN** 客户端 MUST 重新进入可说话聆听状态（或等价续听）
- **AND** MUST NOT 因此事件播放「我先退下了」作为主路径
- **AND** MUST 重新武装 5 秒静音计时

#### Scenario: 无声超时与空片段分离

- **WHEN** 开听后始终无有效音直至 5 秒届满
- **THEN** 客户端 MUST 走「我先退下了」终局
- **AND** 该终局 MUST NOT 依赖必须先收到 `asr_no_result`

### Requirement: 弹幕 MUST 在关联音频播完后清空

Landscape voice subtitle toast MUST remain visible while associated prompt/TTS audio is playing, and MUST clear when that playback completes. The client MUST NOT clear answer (or other held) subtitles solely because the subtitle text was unchanged for 3 seconds. If a turn ends without playback, the client MUST clear the subtitle on turn end. 横屏语音字幕弹幕在关联的提示音/TTS 播放期间 MUST 保持可见，并 MUST 在该段播放结束后清空。客户端 MUST NOT 仅因字幕文本静止 3 秒就清空答语（或其它需跟播的）字幕。若本轮无播音即结束，MUST 在结束路径清空字幕。

#### Scenario: 答语播音期间保留

- **WHEN** 已展示应答字幕且服务端 TTS 仍在播放
- **THEN** 字幕 MUST 保持可见
- **AND** MUST NOT 因静止满 3 秒被清空

#### Scenario: 播完清空

- **WHEN** 关联 TTS 或本地提示音播放结束
- **THEN** 客户端 MUST 清空当前弹幕字幕（除非已被更新的新文案取代且仍需跟随后续播音）

#### Scenario: 无播音结束也清

- **WHEN** 本轮以 `TurnEnded` 等结束且无待播音频
- **THEN** 客户端 MUST 清空弹幕字幕
---
---
---
---
---
---
---
---
---

<!-- migrated-from: landscape-voice-multi-turn -->

### Requirement: 横屏 MUST 按 finish_talk 决定续听或回唤醒

After a successful landscape voice answer/TTS turn, the controller MUST branch on server `finish_talk` (and `exit`): when `finish_talk` is false, it MUST keep the chat session and re-arm uplink listening, showing 「请说话…」 as a subtitle rather than as the ball or chip caption, without requiring a new wake phrase; when `finish_talk` is true or `exit` applies (or finish_talk defaults to end-segment), it MUST return to wake-word waiting and show a wake hint that includes 「胖宝」 on the ball or chip. 预测横屏在成功应答/TTS 话轮结束后，控制器 MUST 按服务端 `finish_talk`（及 `exit`）分支：`finish_talk=false` 时 MUST 保持 chat 会话并重新武装上行聆听，且 MUST 以字幕展示「请说话…」，MUST NOT 把该句写在球或芯片文案上，也 MUST NOT 要求再次唤醒词；`finish_talk=true`、适用 `exit`、或 finish_talk 缺省为结束本段时，MUST 回到待唤醒，球或芯片上的提示 MUST 包含「胖宝」。

#### Scenario: 服务端要求续聊

- **WHEN** 话轮结束事件携带 `finish_talk=false` 且非 exit
- **THEN** 控制器 MUST 在 `end`→`start` 后 `beginListen`
- **AND** 字幕 MUST 进入「请说话…」（或等价续听提示）
- **AND** 球旁或芯片旁 MUST NOT 显示该续听提示
- **AND** MUST 重置本轮有效音标志并重新武装既有 5 秒无声 idle
- **AND** MUST NOT 立即 `resume` 唤醒词监听作为唯一下一入口

#### Scenario: 服务端结束本段

- **WHEN** 话轮结束事件携带 `finish_talk=true`，或收到 `exit`，或缺省结束本段
- **THEN** 控制器 MUST 结束本段并恢复唤醒词监听
- **AND** 状态文案 MUST 回到唤醒提示（如「说「胖宝」唤醒我」）
- **AND** 连接仍开时 MUST 先（或经由统一结束路径）发送 `type=end`

### Requirement: idle 退下 MUST end 再回唤醒

When the landscape 5-second no-effective-speech idle timer fires, the controller MUST run the existing leave UX (caption/asset「我先退下了」) and MUST ensure `type=end` is sent on the open chat socket before restoring wake-word listening. 当横屏 5 秒无有效音 idle 定时器触发时，控制器 MUST 走既有退下 UX（文案/资产「我先退下了」），并 MUST 在恢复唤醒词监听之前确保已在仍打开的 chat 套接字上发送 `type=end`。

#### Scenario: 连续对话中无声超时

- **WHEN** 续听「请说话…」后 5 秒内无有效音
- **THEN** MUST 播退下提示并回待唤醒
- **AND** MUST 向服务端发送 `type=end`
- **AND** MUST NOT 保持服务端侧未 end 的已 start 会话窗

### Requirement: 请说话假死时 MUST 可经话筒恢复

While the landscape UI shows an armed listen caption such as「请说话…」, the listen chip tap MUST remain able to recover from a stuck turn: it MUST NOT be permanently blocked solely by a wake-time `_turnBusy` latch, and MUST be able to force round reset (`end` / stop mic / clear busy) and either re-listen or return to wake. 当横屏 UI 处于「请说话…」等已武装聆听文案时，监听芯片点击 MUST 仍能从卡住的话轮恢复：MUST NOT 仅因唤醒时置位的 `_turnBusy` 而永久拦截；MUST 能强制轮次复位（`end` / 停麦 / 清忙）并重新开听或回唤醒。

#### Scenario: 卡在请说话时点击话筒

- **WHEN** 状态为「请说话…」且上行无进展或忙标记未清
- **THEN** 用户点击话筒芯片 MUST 能触发恢复路径（重新开听或退出本段回唤醒）
- **AND** MUST NOT 无日志地直接 return

### Requirement: 开听武装后 MUST 收窄忙锁

After `beginListen` successfully arms uplink for the current utterance, the controller MUST clear or narrow the wake `_turnBusy` latch so that subsequent chip taps and server-driven continue-listen paths are not blocked for the entire remainder of the turn. 在 `beginListen` 成功武装本轮上行后，控制器 MUST 清除或收窄唤醒期 `_turnBusy`，使后续芯片点击与服务端驱动的续听路径不会在整段话轮剩余时间内被永久阻塞。

#### Scenario: beginListen 成功后可再点芯片

- **WHEN** 唤醒流程已成功 `beginListen` 且文案为「请说话…」
- **THEN** `_turnBusy`（或等价锁）MUST 不再阻止 `onListenChipTap` 的恢复语义
---
---
---
---
---
---
---
---
---

<!-- migrated-from: landscape-voice-overlay-theme -->

### Requirement: 横屏语音字幕弹幕 MUST 经主题语义原子取色

The landscape voice subtitle toast MUST obtain its background, foreground text, and optional border colors only via `AppColor` semantic atoms (panelGlass family and/or paired on-panel text) or documented `AppVisualTokens` fields. It MUST NOT use hardcoded black/gray fills such as `Colors.black` with ad-hoc alpha for the toast chrome. 横屏语音字幕弹幕的底色、前景字色与可选描边 MUST 仅经 `AppColor` 语义原子（panelGlass 族及配对 on-panel 字色）或已文档化的 `AppVisualTokens` 字段取得；MUST NOT 使用 `Colors.black` 等硬编码底作为弹幕 chrome。

#### Scenario: 切换主题后弹幕跟色

- **WHEN** 用户切换应用主题/调色板且字幕非空
- **THEN** 弹幕底与字色 MUST 随当前 panelGlass / onPanelGlass（或等价原子）更新
- **AND** MUST NOT 保持固定黑底

#### Scenario: 禁止黑底硬编码

- **WHEN** 审查 `_LandscapeVoiceSubtitleToast` 实现
- **THEN** 弹幕容器填充 MUST NOT 为 `Colors.black`（及等价硬编码近黑）拼 alpha

### Requirement: 监听 chip MUST 与弹幕同属 panelGlass 浮层语言

The landscape voice listen chip chrome MUST use the same panelGlass semantic family for surface and on-panel text as the subtitle toast, and connection indicator colors MUST come from Theme `ColorScheme` semantic colors (e.g. error for disconnected, primary or tertiary for connected) rather than business-inline pastel hex literals. 横屏语音监听 chip 的表面与压在其上的文案 MUST 与字幕弹幕同属 panelGlass 语义族；连接指示点色 MUST 取自 Theme `ColorScheme` 语义色（如未连用 error、已连用 primary 或 tertiary），MUST NOT 使用业务内联马卡龙 hex。

#### Scenario: chip 与弹幕配对

- **WHEN** 横屏同时展示监听 chip 与字幕弹幕
- **THEN** 二者表面 MUST 均可追溯到 panelGlass 原子
- **AND** chip 主文案 MUST 使用 onPanelGlass（或文档化等价）而非随意 `Colors.white`

#### Scenario: 连接点无马卡龙 hex

- **WHEN** 渲染已连/未连指示点
- **THEN** 颜色 MUST 来自 `ColorScheme`（或后续正式 `AppColor` 状态原子）
- **AND** MUST NOT 保留无注释例外的 `Color(0xFF2EAD4B)` / `Color(0xFFE04545)` 业务硬编码

### Requirement: 弹幕 MUST 提供短出现过渡且圆角与 chip 族接近

When the subtitle toast becomes visible, the UI MUST apply a short fade-in (on the order of ~150–250ms) without blocking pointer events (toast remains non-interactive). Toast corner radius MUST be visually aligned with the listen chip family (chip ~20; toast MUST NOT remain a clearly mismatched sharp 12-only look without rationale). 字幕弹幕变为可见时，UI MUST 施加短淡入（约 150–250ms），且 MUST NOT 拦截点击（保持 IgnorePointer）。弹幕圆角 MUST 与监听 chip 族视觉接近（chip 约 20；弹幕 MUST NOT 无理由维持明显违和的过尖小圆角）。

#### Scenario: 字幕出现淡入

- **WHEN** 字幕由空变为非空并插入 toast
- **THEN** MUST 可见短淡入过渡
- **AND** toast MUST 仍为 IgnorePointer（不抢占横屏手势）

#### Scenario: 圆角对齐

- **WHEN** 并排观察 chip 与弹幕
- **THEN** 弹幕圆角 MUST 与 chip 同族（建议 ≥16，贴近 20）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: landscape-voice-thinking-subtitle -->

### Requirement: 思考态弹幕 MUST 使用更浅的主题字色

While the landscape voice subtitle displays server thinking content, the toast text color MUST use a muted on-panel-glass semantic color (`AppColor.textOnPanelGlassMuted` or documented equivalent), and MUST NOT use the same full-contrast on-panel color as the final answer subtitle. 当横屏语音弹幕展示服务端思考内容时，toast 字色 MUST 使用更浅的 on-panel-glass 语义色（`AppColor.textOnPanelGlassMuted` 或已文档化等价），MUST NOT 与最终答案弹幕使用同一满对比 on-panel 色。

#### Scenario: 思考增量展示为浅字

- **WHEN** 客户端正在展示 `thinking_delta` 累积后的思考字幕
- **THEN** 弹幕文字 MUST 使用 muted 语义字色
- **AND** MUST 仍经 `AppColor` 取色（禁止业务硬编码灰 hex）

#### Scenario: 答案恢复满对比

- **WHEN** 服务端 `answer` 写入弹幕
- **THEN** 弹幕文字 MUST 使用满对比 on-panel 字色（非 thinking muted）

### Requirement: 思考态弹幕 MUST 施加慢而弱的 opacity 脉冲

While the subtitle is in the thinking role, the toast MUST apply a slow, low-amplitude repeating opacity pulse so the user can perceive ongoing thinking. The pulse MUST stop when the subtitle leaves the thinking role (answer, ASR prompt, or clear). 当弹幕处于思考角色时，toast MUST 施加慢、弱幅度的循环 opacity 脉冲，使用户可感知仍在思考；当弹幕离开思考角色（答案、ASR/提示或清空）时，脉冲 MUST 停止。

#### Scenario: 进入思考开始脉冲

- **WHEN** 弹幕角色切换为 thinking 且字幕非空
- **THEN** MUST 开始慢周期、弱幅度的 opacity 脉冲（建议周期约 1.2–1.8s，opacity 下限不宜过低以免不可读）

#### Scenario: 答案到达停止脉冲

- **WHEN** 弹幕切换为 answer（或非 thinking）
- **THEN** MUST 停止脉冲并将 opacity 恢复为稳定可见值

### Requirement: 控制器 MUST 显式暴露弹幕是否为思考态

The landscape voice UI state MUST expose an explicit signal that the current subtitle is thinking content (enum kind or boolean), updated on thinking deltas and cleared/replaced on answer, ASR-driven subtitles, and subtitle clear. The toast MUST NOT infer thinking solely by string-equality heuristics. 横屏语音 UI 状态 MUST 显式暴露「当前字幕是否为思考」（枚举或布尔），在 thinking 增量时置位，在 answer、ASR 驱动字幕与清空时清除/改写；toast MUST NOT 仅靠字符串相等启发式推断思考态。

#### Scenario: thinking_delta 置位

- **WHEN** 处理 `VoiceChatThinkingDelta` 并更新字幕
- **THEN** 状态 MUST 将弹幕标记为 thinking

#### Scenario: answer 改写标记

- **WHEN** 处理 `VoiceChatAnswer` 并更新字幕
- **THEN** 状态 MUST 将弹幕标记为非 thinking（answer）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: landscape-voice-tts-turn-seal -->

### Requirement: audio_end 后 TTS 收口 MUST 发出 TurnEnded

After the client handles a non-discarded `audio_end` for landscape `/voice/chat/ws`, it MUST emit the turn-completion signal (`VoiceChatTurnEnded` or equivalent) once playback finishes successfully, fails, or hits the playback watchdog timeout, carrying the resolved `finish_talk`. The client MUST NOT leave the turn open solely because `onPlayerComplete` never arrives. 横屏 `/voice/chat/ws` 在非 discard 的 `audio_end` 处理路径上，MUST 在播放成功结束、播放失败或播放看门狗超时后发出一次话轮结束信号（`VoiceChatTurnEnded` 或等价），并携带已解析的 `finish_talk`。MUST NOT 仅因 `onPlayerComplete` 未到达而无限挂起话轮。

#### Scenario: 正常播完

- **WHEN** `audio_end` 后 PCM 播放正常触发完成回调且未 discard
- **THEN** 客户端 MUST 发出带 `finish_talk` 的 `VoiceChatTurnEnded`
- **AND** 编排层 MUST 能清答案字幕并按 `finish_talk` 续听或回唤醒

#### Scenario: 播放器声停但 complete 未到

- **WHEN** `audio_end` 后已开始播放，但在看门狗时限内未收到完成回调且未 discard
- **THEN** 客户端 MUST 停止播放器（若仍占用）
- **AND** MUST 仍发出 `VoiceChatTurnEnded`（携带该轮 `finish_talk`）
- **AND** MUST 经 Debug 记录超时收口（如 `tts play timeout seal`）

#### Scenario: barge-in discard 不发 TurnEnded

- **WHEN** `_ttsDiscard`（或等价）已置位且 `audio_end`/播放结束
- **THEN** 客户端 MUST NOT 因本需求补发 `VoiceChatTurnEnded`
- **AND** 话轮收口 MUST 仍由 barge-in 编排路径负责

### Requirement: TTS 播放看门狗时限 MUST 与 PCM 时长相关

The playback wait after `audio_end` MUST use a timeout derived from PCM duration (sample count / sample rate) plus a documented slack, with a documented floor and hard cap that is substantially shorter than a multi-minute hang. `audio_end` 后等待播完的超时 MUST 由 PCM 时长（采样点数/采样率）加文档化 slack 推导，并带文档化下限与硬上限；硬上限 MUST 明显短于数分钟级挂起。

#### Scenario: 短回复

- **WHEN** PCM 时长约 2 秒
- **THEN** 看门狗时限 MUST 为「约 2s + slack」且不低于下限
- **AND** MUST NOT 使用固定约 2 分钟作为唯一等待

#### Scenario: 长回复受硬上限约束

- **WHEN** PCM 时长很长
- **THEN** 看门狗时限 MUST NOT 超过实现文档化的硬上限（建议不超过约 60 秒量级）

### Requirement: audio_chunk 与 audio_end MUST 串行处理

The client MUST process `audio_chunk` and `audio_end` frames for a voice-chat session on a single serial pipeline so that `audio_end` does not take the PCM buffer before previously received chunks have been appended. 同一 voice-chat 会话内，客户端 MUST 在单一串行管道上处理 `audio_chunk` 与 `audio_end`，MUST NOT 在前序 chunk 尚未写入缓冲时抢先 `audio_end` 取走 PCM。

#### Scenario: chunk 紧随 end 同批到达

- **WHEN** 服务端连续下发若干 `audio_chunk` 后立即 `audio_end`
- **THEN** 开播所用 PCM MUST 包含该 `audio_end` 之前已入队的全部 chunk 字节
- **AND** MUST NOT 因并行 unawaited 丢尾包导致系统性半包开播
---
---

### Requirement: App pause MUST release TTS and resume MUST NOT replay it

When prediction voice reply TTS or a local prompt on the same player is still playing and the UI pauses — including screen-off `inactive`, `hidden`, or `paused` — the client MUST stop and release that playback and discard any buffered PCM so the segment cannot continue. When the app returns to `resumed`, the client MUST NOT play that utterance again and MUST stop or release the player once more so a platform player cannot resume it. If a turn was waiting for playback completion, the client MUST close it as discarded and MUST NOT emit a successful playback-complete `VoiceChatTurnEnded` because the app resumed.

预测语音回复 TTS 或同一播放器上的本地提示在界面暂停时（含熄屏 `inactive`、`hidden`、`paused`），客户端 MUST 停止并释放该段播放、丢弃缓冲。回到 `resumed` MUST NOT 再播该句，并 MUST 再停止或释放一次，避免系统播放器续播。若话轮仍在等播完，MUST 按丢弃收口，MUST NOT 因回到前台补发成功播完的 `VoiceChatTurnEnded`。

#### Scenario: 熄屏或暂停时释放

- **WHEN** 回复 TTS 或本地提示正在播放
- **AND** 界面进入 `inactive`、`hidden` 或 `paused`
- **THEN** 客户端 MUST 停止并释放当前播放器源
- **AND** MUST 丢弃未播完缓冲

#### Scenario: 亮屏不补播

- **WHEN** 上一句已因界面暂停被释放
- **AND** App 回到 `resumed`
- **THEN** 客户端 MUST NOT 播放该句
- **AND** MUST NOT 让播放器从暂停处续上
---
---
---
---
---
---
---

<!-- migrated-from: landscape-voice-turn-ux -->

### Requirement: asr_no_result MUST 以「我先退下了」文案与本地音频结束本轮

When the chat WS reports `asr_no_result` (after any client-side listen grace window), the landscape voice UI MUST show the phrase **「我先退下了」** (subtitle and/or status caption) and MUST play a local preset audio for that phrase before returning to wake-waiting. The client MUST NOT use「没听清，再说一次吧」as the primary user-facing copy for this end reason. 在（经过客户端开听宽限后仍）收到 `asr_no_result` 时，横屏语音 UI MUST 展示 **「我先退下了」**，并 MUST 播放对应本地预置音频，然后再回到待唤醒；MUST NOT 以「没听清，再说一次吧」作为该结束原因的主文案。

#### Scenario: 空结果退下

- **WHEN** 本轮上送后服务端下发 `asr_no_result` 且已过开听宽限（若启用）
- **THEN** 用户可见文案 MUST 为「我先退下了」
- **AND** 客户端 MUST 播放本地退下提示音
- **AND** 播完后 MUST 恢复唤醒监听（待唤醒）

### Requirement: 唤醒后开听 MUST 给予用户开口时间

After playing the local「我在」prompt, the client MUST delay briefly before starting uplink listening, and MUST ignore premature `asr_no_result` for a short grace period after listen starts so the user has time to speak. 播放本地「我在」后，客户端 MUST 短暂延迟再开始上送聆听，并 MUST 在开听后的短宽限内忽略过早的 `asr_no_result`，以便用户有时间开口。

#### Scenario: 播完再开麦

- **WHEN** 「我在」本地音播放结束
- **THEN** 客户端 MUST 再等待一短延迟后才 `beginListen`
- **AND** MUST NOT 在播放尚未结束时开始本轮 PCM 上送

#### Scenario: 开听宽限内空结果不退下

- **WHEN** `beginListen` 成功后处于开听宽限窗口内收到 `asr_no_result`
- **THEN** 客户端 MUST NOT 立刻走「我先退下了」结束本轮
- **AND** MUST 继续保持可说话状态直至宽限结束或出现有效 ASR/其它结束事件

### Requirement: 横屏语音字幕弹幕 MUST 随内容布局并自动消失

Landscape voice subtitle toast MUST size to its text (with a max width within screen insets) and MUST wrap long text onto multiple lines. Thinking and answer subtitles MUST auto-clear when that text has not changed for 3 seconds. Status subtitles for wake acknowledgement and in-turn guidance （「我在」「请说话」「连接中」及等价连接文案） MUST stay visible until replaced by a newer subtitle or until the turn returns to wake-waiting, and MUST NOT auto-clear only because 3 seconds passed. 横屏语音字幕弹幕 MUST 按文本收缩宽度（在屏幕边距内设上限）、超长 MUST 换行。思考与回答字幕在文本 **3 秒无变更** 时 MUST 自动清空。唤醒确认与回合引导状态字幕（「我在」「请说话」「连接中」及等价连接文案）MUST 保留到被更新的字幕替换，或直到回到待唤醒，MUST NOT 仅因满 3 秒而清空。

#### Scenario: 短文本收窄

- **WHEN** 字幕为短句（如「我在」）
- **THEN** 弹幕容器 MUST NOT 无必要拉满整屏宽度（应随内容，受 maxWidth 约束）

#### Scenario: 长文本换行

- **WHEN** 字幕长度超过可用最大宽度
- **THEN** 文本 MUST 自动换行完整展示

#### Scenario: 静默 3 秒消失

- **WHEN** 思考或回答字幕展示后连续 3 秒没有新的字幕文本变更
- **THEN** 该字幕 MUST 自动消失（清空）

#### Scenario: 状态字幕不因静默消失

- **WHEN** 字幕正在展示「我在」「请说话」或「连接中」，且该状态仍是当前回合状态
- **THEN** 客户端 MUST NOT 因 3 秒无新文本而清空它

#### Scenario: 新文本重置计时

- **WHEN** 思考或回答字幕在倒计时内被更新为新文本
- **THEN** 自动消失计时 MUST 重新从 3 秒起算

### Requirement: 本轮结束后 MUST 能再次前台唤醒

After a landscape voice turn ends (including the「我先退下了」exit path) while landscape voice remains active, the client MUST restore on-device wake-word listening so the user can wake again without leaving the page. Resume failures MUST be logged and MUST surface a readable status; the client MAY fall back to a full wake engine restart. 在横屏语音仍激活时，一轮对话结束（含「我先退下了」路径）后，客户端 MUST 恢复本地唤醒监听，使用户无需离页即可再次唤醒。resume 失败 MUST 记日志并给出可读状态；MAY fallback 完整重启唤醒引擎。

#### Scenario: 退下后可再唤醒

- **WHEN** `asr_no_result` 退下音播放完成且仍处于预测横屏激活态
- **THEN** 客户端 MUST 恢复 KWS 监听（或等价完整重启成功）
- **AND** 用户 MUST 能再次通过唤醒词或点按进入新一轮
---
---
---
---
---
---
---
---
---

<!-- migrated-from: landscape-voice-wake-barge-in -->

### Requirement: Landscape voice SHALL allow wake-phrase barge-in during thinking and TTS

当预测横屏语音已处于本段对话、且用户上行聆听已结束并进入思考和/或服务端 TTS 播放阶段时，客户端 MUST 恢复本地唤醒词监听，使用户可通过再说唤醒词 **「你好，胖宝」**（或等价已配置关键词）打断当前 AI 回合。打断手段 MUST 为该唤醒词命中；本变更 MUST NOT 将任意人声能量或监听 chip 作为唯一/主打断手段。用户仍在向 chat 上送本轮语音时，客户端 MUST NOT 为 barge-in 与上行并行抢占同一麦克风路径。

#### Scenario: Wake during thinking interrupts turn

- **WHEN** 横屏对话已进入思考阶段（上行已停），用户再说「你好，胖宝」
- **THEN** 客户端 MUST 结束当前 AI 回合（停止后续 TTS 若已开始或即将开始），并向服务端发送会话 `end`（或等价清窗），然后 MUST 重新播放本地「我在」并武装新一轮上行聆听

#### Scenario: Wake during TTS interrupts playback

- **WHEN** 横屏正在播放本轮服务端 TTS，用户再说「你好，胖宝」
- **THEN** 客户端 MUST 立即停止 TTS 播放与本地缓冲，MUST 发送会话 `end`（或等价），然后 MUST 走「我在」+ 新一轮开听，MUST NOT 等当前播报自然结束

#### Scenario: Uplink listening does not dual-arm KWS

- **WHEN** 横屏正处于「请说话…」且 chat 正在上送用户语音
- **THEN** 客户端 MUST NOT 同时恢复 barge-in KWS 与上行录音双开麦；唤醒打断窗口 MUST 仅在上行结束后的思考/TTS 阶段武装

### Requirement: Barge-in SHALL not self-trigger on local「我在」prompt

在 barge-in 或普通唤醒后播放本地「我在」及麦克风交接期间，客户端 MUST 忽略或门控唤醒检测，避免本机扬声器导致自唤醒死循环。

#### Scenario: Local ack does not re-enter barge-in

- **WHEN** 客户端因唤醒或 barge-in 正在播放本地「我在」或正在 pause/开麦交接
- **THEN** 同一时段内的唤醒检测 MUST NOT 再次触发完整 barge-in/唤醒启动链
---
---
---
---
---
---
---
---
---

<!-- migrated-from: predict-active-timing-eta -->

### Requirement: Client SHALL estimate active timing end from duration expect

When a catalog root has an in-progress `time` history record and the root’s duration expect line is confident (per `event-expect-prediction` / duration weighted median gate, including duration sample timestamps anchored at **startTime**), the client SHALL compute `expectEndAt = startAt + expectDurationSec` using the active record’s start instant. When duration is not confident, the client MUST NOT invent an end estimate for that active record. Appointment roots and non-timing actives MUST NOT produce an active ETA.

进行中计时且 duration 有把握时 MUST 用 start+时长秒得 expectEndAt；duration 加权 MUST 遵循 start 锚点规则；无把握 MUST NOT 臆造；预约/非计时 MUST NOT 产出进行中 ETA。

#### Scenario: Confident duration yields end estimate

- **WHEN** 某根存在进行中计时且 duration 中位为 3900 秒、开始于 T0
- **THEN** 客户端 MUST 得到 expectEndAt = T0 + 3900 秒

#### Scenario: Evening active timing uses overnight-start-weighted duration

- **WHEN** 用户于晚间开始睡眠计时，且根下夜间长睡（晚间 start）与日间短睡均足以参与加权
- **THEN** 用于 expectEndAt 的 durationSec MUST 来自按 startTime 分桶/半衰期的 duration 线（不得仍按 endTime 分桶以致系统性地贴近日间短睡中位）

#### Scenario: No duration confidence omits ETA

- **WHEN** 某根进行中但 duration 样本未过门闸
- **THEN** 客户端 MUST NOT 为该进行中记录产生 expectEndAt，且 MUST NOT 将其写入 active-eta 同步列表

### Requirement: Client SHALL sync active ETA list separately from imminent pending

The client SHALL full-replace sync the list of active ETAs to the twin Go App API (path per design; MUST NOT reuse `PUT /device/api/predict/imminent/pending`). Each item MUST include `rootEventId`, `leafEventId`, `startAt`, `expectEndAt`, and MAY include `historyId` and `title`. An empty list MUST clear server state. Sync MUST follow side-effect HTTP governance (**single-flight** and **failure cooldown**; MUST NOT use a successful-content fingerprint to skip the PUT) and SHOULD trigger after eligible local start/stop timing or local mutations that recompute duration while an active timing exists.

进行中 ETA MUST 走独立全量同步，不得复用 imminent pending；空列表清空；须含根/叶子与起止秒；遵守副作用 HTTP 的 single-flight 与失败熔断，**不得** 用成功内容指纹跳过 PUT。

#### Scenario: Start timing with ETA syncs item

- **WHEN** 用户本机开始计时且该根 duration 有把握并触发同步
- **THEN** PUT body items MUST 含对应 leaf/root 与正 startAt/expectEndAt

#### Scenario: Stop timing clears or omits item

- **WHEN** 用户本机停止该计时后触发同步且无其它进行中 ETA
- **THEN** PUT body items MUST 为空数组以清空服务端

#### Scenario: Not merged into imminent pending

- **WHEN** 客户端同步进行中 ETA
- **THEN** 请求 MUST NOT 发往 imminent pending 路径作为唯一载体

### Requirement: Active ETA sync MUST NOT skip HTTP due to content fingerprint

When the client enters active-ETA pending sync after an eligible local start/stop timing or other existing eligible mutation path that calls this sync, the client MUST attempt the dedicated active-ETA full-replace PUT whenever the user is logged in and the sync is not inside an active failure cooldown, and MUST NOT skip that request solely because the computed item list matches a previously successful sync fingerprint. An empty list MUST still be sent when eligible and there are no active ETA items. Single-flight coalescing and failure cooldown SHALL remain.

合格触发进入 active-ETA 同步后，在已登录且非失败熔断窗口内，客户端 **必须** 发起独立 PUT；**不得** 仅因内容指纹相同而跳过；空列表清空语义不变；single-flight 与熔断保留。

#### Scenario: Unchanged ETA list still PUTs after eligible local mutation

- **WHEN** 用户已登录且本机完成合格历史/计时变更并进入 active-ETA 同步，且计算出的 items 与上次成功同步内容相同
- **THEN** 客户端 MUST 仍发起 active-ETA pending PUT（MUST NOT 因内容指纹相同而 return）

#### Scenario: Delete active timing still PUTs ETA

- **WHEN** 用户已登录且本机删除一条进行中计时记录并完成合格 post-mutation（含编辑 sheet 关闭后），且无其它进行中 ETA
- **THEN** 客户端 MUST 发起 active-ETA pending PUT 且 body items MUST 为空数组以清空服务端
---
---
---
---

<!-- migrated-from: predict-affinity-progress -->

### Requirement: Affinity progress SHALL count valid occurrences per prediction bucket

When affinity cannot yet produce a `nextAt` for a prediction bucket, the client SHALL compute affinity progress from real history using the same bucket key as prediction (`predictionBucketKeyForEventId`: merge-predict roots count under the root id; split roots count under the leaf event id). Valid occurrence count MUST sort timestamps ascending and increment only when the gap from the previously counted occurrence is at least 15 minutes. Target count MUST be `kMinSamplesForPrediction + 1` (three valid occurrences when the sample gate is 2). Progress ratio MUST be `min(count, target) / target`.

无亲和 nextAt 时，亲和进度 MUST 按预测桶统计有效发生（≥15 分钟间隔）；目标次数 MUST 为样本门闸 +1（默认 3）；合并根按根、拆分按子。

#### Scenario: 三次有效发生达标

- **WHEN** 某合并根桶内有 3 条真实记录且相邻计入间隔均 ≥15 分钟
- **THEN** 该桶有效发生 count MUST 为 3
- **AND** progress MUST 为 1.0

#### Scenario: 过近记录不计第二次

- **WHEN** 同桶两条记录间隔 <15 分钟
- **THEN** 后一条 MUST NOT 增加有效发生 count

#### Scenario: 拆分根按叶子

- **WHEN** 某根 `mergePredict=false` 且叶子 A、B 各有记录
- **THEN** A 与 B MUST 各自独立计进度
- **AND** MUST NOT 合并进根桶计数

### Requirement: Prediction card SHALL show progress bar when affinity nextAt is absent

On smart-prediction event cards (and equivalent list rows that normally show countdown / next time), when the affinity rail has no definite `nextAt` for that bucket, the client SHALL render a horizontal progress bar in the region that would otherwise show the countdown or next-time chrome, and MUST show copy equivalent to「再有 x 条真实{事件名}记录后即可预估下次时间」, where x is `max(0, target − count)` and `{事件名}` is the display name for that card. When affinity produces a `nextAt`, the client MUST show the existing prediction/countdown UI and MUST NOT keep the progress bar alongside it.

无亲和 nextAt 时卡面 MUST 在原倒计时区展示横条进度与「再有 x 条…」文案；有 nextAt 时 MUST 恢复预测展示且 MUST NOT 并排进度。

#### Scenario: 差一条

- **WHEN** 有效发生 count=2 且 target=3 且无 nextAt
- **THEN** 文案中的 x MUST 为 1
- **AND** 进度条填充 MUST 约为 2/3

#### Scenario: 有预测则不显示进度

- **WHEN** 该桶亲和已产出 nextAt
- **THEN** 卡面 MUST 显示预测/倒计时
- **AND** MUST NOT 同时显示亲和进度条
---

<!-- migrated-from: predict-capability-display-rail -->

### Requirement: Client SHALL split prediction into display rail and silent affinity rail

The Flutter client SHALL maintain two logical prediction rails. The **silent rail** MUST always compute per-root next occurrence using the affinity-weighted interval algorithm (with seed interval only as fallback when affinity cannot produce a median), and MUST feed predict-imminent pending upload. The **display rail** MUST drive user-visible prediction surfaces. When predict display entitlement is inactive, the display rail MUST force seed-interval nextAt for roots that have a valid recall seed (≥15 minutes) and a real lastAt, and MUST NOT show affinity-winning nextAt on those surfaces. When predict display entitlement is active, the display rail MUST use the same nextAt as the silent affinity result for that root.

客户端 MUST 拆分展示轨与静默亲和轨；静默轨 MUST 始终亲和计算并供给 imminent 上传；未 entitle 时展示轨 MUST 强制种子间隔；已 entitle 时展示 MUST 与静默一致。

#### Scenario: 未开通时卡上为种子、pending 为亲和

- **WHEN** 用户无 basic/pro 有效人权益且非 VIP，根 A 有有效种子且亲和亦可算出 nextAt_algo ≠ nextAt_seed
- **THEN** 预测卡 / tip / 接下来3小时 / 小组件 MUST 展示 nextAt_seed
- **AND** `PUT .../predict/imminent/pending` 中 A 的 nextAt MUST 为 nextAt_algo（或静默轨对该根的权威值）

#### Scenario: 开通后展示与静默一致

- **WHEN** 用户 basic 或 pro 人权益未过期，或 isVip=true
- **THEN** 上述展示面 MUST 使用静默亲和轨 nextAt
- **AND** MUST NOT 再强制覆盖为种子间隔

### Requirement: Predict display entitlement SHALL be basic OR pro OR VIP

Predict display entitlement MUST be true when any of: catalog item `predict_capability_basic` is effectively time-valid unlocked; catalog item `predict_capability_pro` is effectively time-valid unlocked; or settled `isVip` is true. The client MUST NOT require catalog `unlocked=true` solely because the user is VIP (Go may leave unlocked false). Expiry of basic/pro without VIP MUST turn display entitlement false and return display rail to seed forcing while silent rail continues.

展示覆盖 MUST = basic∨pro∨VIP；VIP MUST 不依赖 catalog 改写 unlocked；到期无 VIP MUST 回种子展示且静默继续。

#### Scenario: VIP 无功能行仍 entitle 展示

- **WHEN** isVip=true 且 basic/pro catalog unlocked=false
- **THEN** 展示轨 MUST 按已 entitle 使用亲和 nextAt
- **AND** MUST NOT 弹出「基础版已生效」首次提醒窗

#### Scenario: 试用到期回退展示

- **WHEN** basic 权益 expiresAt 已过且非 VIP、无 pro
- **THEN** 展示轨 MUST 强制种子间隔（有种子的根）
- **AND** 静默亲和 MUST 继续计算并可上传 pending

### Requirement: Widget tip and next-three-hours SHALL follow display rail

Home feeding tip, the smart-prediction「接下来3小时」timeline body, and desktop/home widget prediction times MUST all consume the display rail nextAt values, not a parallel affinity-only path.

喂养 tip、接下来3小时、小组件 MUST 一律跟展示轨。

#### Scenario: 未开通小组件与卡一致

- **WHEN** 展示轨对根 A 使用种子 nextAt
- **THEN** 桌面小组件与喂养 tip（若选中 A）MUST 展示同一种子 nextAt 语义
- **AND** MUST NOT 单独展示亲和 nextAt
---

<!-- migrated-from: predict-capability-onboarding -->

### Requirement: Client SHALL remind once per baby when local affinity becomes ready

When the silent rail first has at least one non-appointment root whose affinity path can produce a nextAt, and predict display entitlement is inactive, and the current `deviceNo` has not been marked reminded, the client SHALL show a glass-morphism dialog. The dialog copy MUST state that 智能预测基础版已生效 and that the app will predict the next occurrence from the baby’s feeding frequency (MUST NOT say「本地预测算法已生效」). The dialog MUST show a large circular green background with a white checkmark, and bottom actions「取消」and「立即体验」. As soon as the dialog is shown, the client MUST persist a reminded flag scoped to the current baby `deviceNo` so the dialog MUST NOT appear again for that baby. Binding an existing baby that already meets the affinity gate (skipping interval cold onboarding) MUST still count as a first-remind opportunity when the flag is unset.

任一事件亲和可产出且未 entitle、本宝宝未提醒时 MUST 弹窗；一展示 MUST 写宝宝维已提醒；文案 MUST 为商业基础版口径；新绑固有宝宝亦算首次。

#### Scenario: 弹窗即标记

- **WHEN** 条件满足并成功展示该玻璃弹窗
- **THEN** 本地 MUST 已写入该 deviceNo 的已提醒标记
- **AND** 用户点「取消」关闭后，再次进入预测页 MUST NOT 再弹

#### Scenario: 已 entitle 不弹

- **WHEN** 用户已有 basic 或 pro 有效权益或 isVip=true
- **THEN** MUST NOT 展示该首次提醒弹窗

#### Scenario: 换宝宝独立

- **WHEN** deviceNo 从 A 切换到从未提醒过的 B，且 B 上亲和已就绪且未 entitle
- **THEN** MUST 允许对 B 再展示一次提醒弹窗

### Requirement: 立即体验 SHALL call trial start for basic without opening unlock hub

Tapping「立即体验」MUST call `POST /cash/app/api/feature/trial/start` with `featureId=predict_capability_basic` in the current logged-in bound session, and MUST NOT navigate to the feature unlock hub solely to claim trial. On success, the client MUST refresh feature catalog, then show a glass success dialog stating 智能预测基础版体验成功 and that it will expire in X days (X from entitlement expiresAt or server trial duration of 7 days), with smaller secondary copy that after expiry the surface falls back to 固定间隔节奏. On failure, the client MUST show an error toast or dialog and MUST NOT pretend entitlement was granted.

立即体验 MUST 直接点试用 basic；成功后 MUST 成功弹窗含到期天数与回退固定间隔小字。

#### Scenario: 试用成功

- **WHEN** 用户点「立即体验」且服务端 trial/start 成功
- **THEN** 客户端 MUST 刷新 catalog
- **AND** MUST 展示成功弹窗含剩余/授予天数与回退固定间隔说明
- **AND** 随后展示轨 MUST 按已 entitle 切换为亲和

#### Scenario: 试用已领取

- **WHEN** 服务端返回试用已领取或等价业务错误
- **THEN** 客户端 MUST 提示失败且 MUST NOT 将展示轨误切为已开通

### Requirement: Reminded flag SHALL be wiped with baby-scoped local state

Account wipe or clearing the bound device identity MUST clear the per-deviceNo reminded flag together with other baby-scoped prediction local state.

卸号/清宝宝本地态 MUST 清除已提醒标记。

#### Scenario: wipe 后可再提醒

- **WHEN** 用户执行账号本地擦除或解除绑定清除 deviceNo 后再绑定同一或另一宝宝且条件再次满足
- **THEN** 若新会话下该 deviceNo 无已提醒标记，MUST 允许再次提醒

### Requirement: Predict trial success dialog SHALL NOT direct users to unlock hub

When the client shows the predict capability trial-success confirmation glass dialog, the body copy MUST NOT tell the user to check expiry in the feature unlock hub（「开通中心」）or navigate there. The dialog MAY state that Pro（or the granted tier）is active for about N days and MUST offer a dismiss action.

试用成功确认 MUST NOT 引导去开通中心查看到期；MAY 说明约 N 天有效；MUST 可关闭。

#### Scenario: 成功文案无开通中心

- **WHEN** 用户墙内试用成功并展示确认弹窗
- **THEN** 正文 MUST NOT 出现「开通中心」或等价引导用户打开已退休 Hub 的表述
- **AND** MUST 仍展示可关闭的确认（如「好的」）
---

<!-- migrated-from: predict-capability-tier-wall -->

### Requirement: Next-3-hours title SHALL show predict tier suffix

When the bound smart-prediction「接下来3小时」card is shown and entitlement settle phase is **ready**, the title row MUST append a bold suffix at the same font size as「接下来3小时」, using exactly one of：`· 间隔版` / `· 基础版` / `· Pro版`, chosen by：effective `predict_capability_pro` → Pro版；else effective basic **or** `isVip` → 基础版；else → 间隔版. While settle phase is **syncing**, the client MUST NOT show a final tier suffix as if ready；it MUST show a syncing placeholder（e.g. `· 同步中`）that MUST NOT open the tier wall, **or** omit the tappable suffix until ready. Auth-guest chrome without the 3h card MUST NOT require the suffix.

已绑定 3 小时卡在 settle ready 时 MUST 在标题后加粗同字号展示 `· 间隔版|基础版|Pro版`（pro→basic∨VIP→间隔）；syncing MUST NOT 落最终档，MUST 用不可点同步占位或暂不展示可点后缀。

#### Scenario: VIP 标题为基础版

- **WHEN** settle ready、用户 isVip、且无人购 pro 有效
- **THEN** 标题后缀 MUST 为 `· 基础版`

#### Scenario: 无人权益非 VIP 为间隔版

- **WHEN** settle ready、非 VIP、basic/pro 均无效
- **THEN** 标题后缀 MUST 为 `· 间隔版`

#### Scenario: syncing 不落最终档

- **WHEN** settle 为 syncing
- **THEN** UI MUST NOT 将可点最终档后缀当作已结案展示

### Requirement: Tier suffix SHALL open fullscreen three-tier wall

Tapping the tier suffix（when ready）MUST present a fullscreen overlay/dialog with a close control at the top-trailing corner. The wall MUST contain exactly three predict tiers in order：间隔版、基础版、Pro版. The client MUST use `carousel_slider`（or the pinned package equivalent）so the center card is enlarged and neighboring cards are partially visible, and the user MUST be able to swipe between tiers. The wall MUST open with `initialPage` matching the current title tier. The wall MUST NOT list non-predict hub features.

点版本文案 MUST 打开仅含预测三档的全屏墙；MUST 用 carousel_slider 中卡放大两侧露出；MUST 以当前档为初始页；右上 MUST 可关闭。

#### Scenario: 打开停在当前档

- **WHEN** 标题为 `· 基础版` 且用户点后缀
- **THEN** 墙 MUST 全屏展示且初始中心卡 MUST 为基础版

### Requirement: Tier card chrome SHALL use glass detail and capability color

Each tier card MUST render an upper glassmorphism detail panel（rounded）tinted with that tier’s color：间隔版 MUST use theme primary；基础/Pro MUST use catalog feature color when present else primary. Basic/Pro MUST show catalog `logo` image when the URL is non-empty；间隔版 MUST NOT show a logo/image region. Description/title copy MAY come from catalog for basic/pro and from client copy for 间隔版. Below the detail panel, the card MUST show a separate rounded glass footer control area whose background/text follows the tier color rules above.

每卡上玻璃详情随档色；间隔主题色且 MUST NOT 出图；基础/Pro 有 logo 才展示图；下玻璃底栏随档色。

#### Scenario: 间隔版无图

- **WHEN** 用户滑到间隔版卡
- **THEN** UI MUST NOT 展示间隔版功能图/logo 区域

### Requirement: Tier footer SHALL reflect unlock and VIP rules

The footer label and interactivity MUST follow：

- **间隔版**：if `isVip` →「VIP已开通」not tappable；else → non-purchase copy such as「当前节奏」/「已启用」not tappable（MUST NOT offer 开通试用/立即开通 for 间隔版）.
- **基础版**：if basic entitlement effective →「已开通」not tappable；else if `isVip` →「VIP已开通」not tappable；else if trial available →「开通试用」tappable and MUST call `POST …/feature/trial/start` for `predict_capability_basic` in-wall；else MAY show「立即开通」navigating to unlock hub.
- **Pro版**：if pro entitlement effective →「已开通」not tappable；otherwise（including VIP and non-VIP without pro）→「暂未开放」not tappable（MUST NOT start pro trial or payment from this footer while pro is not launched）.

底栏 MUST 按上表；非 VIP 基础试用 MUST 墙内直调 trial；Pro 在未人购有效时（含 VIP）MUST「暂未开放」。

#### Scenario: 非 VIP 试用基础

- **WHEN** 非 VIP、basic 未开通且 trialAvailable
- **AND** 用户在基础版卡点「开通试用」
- **THEN** 客户端 MUST 调用 basic `trial/start`
- **AND** 成功后 MUST 刷新 catalog 使基础档变为已开通语义

#### Scenario: VIP 时 Pro 暂未开放

- **WHEN** 用户 isVip 且 pro 人权益无效
- **AND** 中心卡为 Pro版
- **THEN** 底栏 MUST 为「暂未开放」且不可点
- **AND** MUST NOT 显示「VIP已开通」于 Pro 底栏

#### Scenario: VIP 时基础 VIP已开通

- **WHEN** 用户 isVip、basic 人权益无效
- **AND** 中心卡为基础版
- **THEN** 底栏 MUST 为「VIP已开通」且不可点

### Requirement: Tier wall SHALL dismiss without a close icon via outside tap

The fullscreen Free/Pro predict capability wall MUST NOT show a top-right close `IconButton` (or equivalent ✕). The client MUST allow dismiss by tapping the dimmed/outside region around the tier cards（or an equivalent non-card backdrop hit target）. Taps that scroll or interact inside a tier card MUST NOT dismiss solely because the dialog content is full-screen. `barrierDismissible` alone MUST NOT be treated as sufficient if the dialog child covers the entire screen without a backdrop hit target.

两档墙 MUST NOT 展示右上关闭图标；MUST 支持点遮罩/外部关闭；卡内滚动 MUST NOT 误关；全屏子树吞点击时 MUST 另设可点背景。

#### Scenario: 无右上关闭

- **WHEN** 两档墙打开
- **THEN** UI MUST NOT 显示右上角关闭图标

#### Scenario: 点外部关闭

- **WHEN** 用户点按档位卡以外的遮罩/背景区域
- **THEN** 客户端 MUST 关闭该墙

### Requirement: Tier wall bodies SHALL render Markdown without algorithm jargon on Free

The Free tier body MUST be client-authored structured capability rows (or Markdown equivalent) that lists product capabilities with a leading emoji（or equivalent glyph）on each item, covering at least: next-time estimate from feeding frequency, smart push reminders, home-widget prediction, household sharing, landscape cast sharing on the prediction page, **long-press voice record via the go-record pill** (MUST NOT advertise a portrait wake voice-ball as the entry), multi-day baby trend charts, and Xiaozhi speaker connection with copy that the speaker connection capability can be paid to unlock. Free copy MUST NOT include a「能做什么」-style heading, MUST NOT show unordered-list `·` markers（emoji serves as the row label）, and MUST NOT mention algorithm internals or keywords such as「亲和」. The Pro tier body MUST render the catalog item `description` as Markdown when non-empty（fallback short plain copy when empty）. Body text MUST be left-aligned in a scroll view（MUST NOT force centered paragraph layout that breaks lists）. Tier hero images MUST use a compact fixed-height contain frame（MUST NOT use a full-width large 16:10 hero）. Non-actionable footers MUST use a light gray background and black/onSurface text.

免费档 MUST 为带行首 emoji 的能力清单；MUST 涵盖智能估算下次、推送提醒、桌面小组件、家庭共享、横向投屏、**长按去记录语音**、多日趋势、小智音箱；MUST NOT 再宣传竖屏语音球唤醒为入口；MUST NOT 出现亲和等算法词。

#### Scenario: Free 含约定能力且行首有图标

- **WHEN** 用户查看免费档/基础版能力列表
- **THEN** 正文 MUST 每条能力行首含 emoji（或等价标签图标）
- **AND** MUST 涵盖智能估算下次、推送提醒、桌面小组件、家庭共享、横向投屏、长按语音记录、多日趋势、小智音箱可付费开通连接
- **AND** MUST NOT 将「语音球唤醒」作为该条能力的现行标题/入口承诺
- **AND** MUST NOT 展示「能做什么」类标题
- **AND** MUST NOT 出现「亲和」等算法关键字

#### Scenario: Pro 渲染 catalog MD

- **WHEN** `predict_capability_pro.description` 非空且含 Markdown 列表标记
- **THEN** 墙内 Pro 正文 MUST 按 Markdown 展示（非原样纯文本一行）

### Requirement: Tier logos SHALL share contain framing

Free and Pro hero images on the wall MUST use the same aspect-ratio frame and MUST use `BoxFit.contain`（or equivalent letterboxing）. The client MUST NOT use `BoxFit.cover` for the Pro network logo in a way that horizontally fills/crops differently from Free.

Free/Pro 墙头图 MUST 同框且 contain；Pro MUST NOT 用 cover 横向撑满裁切。

#### Scenario: Pro 与 Free 同 fit

- **WHEN** Pro 档展示网络 logo
- **THEN** logo MUST 使用与免费档相同的宽高比框与 contain 适配

### Requirement: Tier footers SHALL be non-button status labels this release

This release MUST NOT offer in-wall trial or payment CTAs for Pro. Footer chrome for non-actionable states MUST NOT look like a tappable button（MUST NOT use the filled/glass outlined button chrome with InkWell）. It MUST present as a status label with a **light gray** background and **black / onSurface** text（MUST NOT use tier accent for footer fill or label color）. Labels MUST be：基础版 slide always「正在使用」（including when the user already has Pro）；Pro when time-valid unlocked「正在使用」；otherwise Pro「敬请期待」. When the Pro footer shows「敬请期待」and catalog `predict_capability_pro.defaultProduct.priceFen` is greater than zero, the client MUST append a **smaller** same-line price hint after that label in the form `¥{amount}/月`, where `{amount}` is derived from that `priceFen`（fen→yuan）and the `/月` suffix is a **fixed** product copy（MUST NOT derive the period from `durationDays`）. When there is no default product or `priceFen` is not greater than zero, the client MUST omit the price hint and show only「敬请期待」. The「正在使用」footer MUST NOT show the price hint. Idea collection CTAs（「我有想法」/「我有更多想法」）MUST live **inside** the Pro card (or open a separate compose sheet) and MUST NOT replace these footer status labels. The client MUST NOT show「当前可用」on this wall. The 基础版 slide title MUST be「基础版」（MUST NOT「免费版」）. The client MUST NOT invent a local price when catalog has no usable `priceFen`.

本版墙内 MUST NOT 提供 Pro 试用/支付 CTA；卡外脚 MUST 保持浅灰底黑字「正在使用」/「敬请期待」状态标签；Pro「敬请期待」在有 catalog 价时 MUST 同行小字 `¥金额/月`（`/月` 写死），无价 MUST 隐藏小字；「正在使用」MUST NOT 挂价；想法入口 MUST 在卡内（或独立 Sheet），MUST NOT 替换卡外脚；MUST NOT「当前可用」；标题 MUST NOT「免费版」；MUST NOT 本地编价。

#### Scenario: 基础版脚恒正在使用

- **WHEN** 用户已开通 Pro 并滑到基础版档
- **THEN** 基础版档脚 MUST 显示「正在使用」且不可点、非按钮形态
- **AND** 该档标题 MUST 为「基础版」
- **AND** MUST NOT 在该脚展示价格小字

#### Scenario: Pro 未开通敬请期待带月价

- **WHEN** Pro 未开通且 catalog `predict_capability_pro.defaultProduct.priceFen` > 0
- **THEN** Pro 档脚 MUST 显示「敬请期待」且不可点、非按钮形态
- **AND** MUST 在「敬请期待」同一行后面以更小字号展示 `¥{由 priceFen 换算}/月`
- **AND** `/月` MUST 为固定文案，MUST NOT 由 `durationDays` 推导
- **AND** MUST NOT 因展示价格而提供可点支付/试用

#### Scenario: Pro 未开通无价隐藏小字

- **WHEN** Pro 未开通且无 defaultProduct 或 `priceFen` ≤ 0
- **THEN** Pro 档脚 MUST 仅显示「敬请期待」
- **AND** MUST NOT 展示价格小字或占位金额

#### Scenario: Pro 已开通正在使用

- **WHEN** `predict_capability_pro` 有效开通
- **THEN** Pro 档脚 MUST 显示「正在使用」且不可点、非按钮形态
- **AND** MUST NOT 在该脚展示价格小字

#### Scenario: Ideas CTA not footer

- **WHEN** 用户要提交想法
- **THEN** 入口 MUST 来自卡内「我有想法」或「我有更多想法」（打开 Sheet）
- **AND** MUST NOT 将卡外脚改为可点「提交意见」或支付开通

### Requirement: Basic-tier wall body SHALL show mid-fidelity code-drawn demos per capability

On the 基础版（client free-tier）slide of the predict capability wall, the client MUST NOT rely solely on a single Markdown document for the capability list. The client MUST render an ordered list of capability rows. Each row MUST include: a leading emoji（or equivalent）, a title, a short subtitle matching the product copy for that capability, and a **below-text** mid-fidelity illustrative demo built from Flutter widgets / `CustomPaint`（no external image assets required for these demos）. Demos MUST use fixed fake data, MUST NOT be tappable for navigation or business actions, and MUST NOT read live prediction/history providers solely to populate the demo. The eight capabilities MUST include at least: next-time estimate, smart push reminder, home widget, household sharing, landscape cast sharing, voice-ball wake, multi-day trend chart, and Xiaozhi speaker（with paid-unlock hint）. The Pro slide MAY continue to render catalog Markdown without these demos.

基础版墙 MUST 以结构化条目展示能力，每条含 emoji、标题、短说明及文案下方的中档代码绘制 demo（假数据、不可点、不拉真预测数据）；八条能力 MUST 齐；Pro 档 MAY 仍仅 MD。

#### Scenario: 每条含下方 demo

- **WHEN** 用户打开两档墙并查看基础版
- **THEN** 每个能力条目下方 MUST 出现不可点的示意控件（非空白占位）
- **AND** MUST NOT 仅靠 Markdown 列表而无 demo

#### Scenario: demo 不驱动业务

- **WHEN** 用户点按某条能力的 demo 区域
- **THEN** 客户端 MUST NOT 因此导航、开通、或写入喂养/预测状态

#### Scenario: 八条能力齐全

- **WHEN** 基础版正文渲染完成
- **THEN** 列表 MUST 含智能估算下次、推送提醒、桌面小组件、家庭共享、横向投屏、语音球、多日趋势、小智音箱（可付费开通提示）对应条目与 demo

### Requirement: Basic-tier speaker row MUST use benefit-first copy without Xiaozhi brand on the wall

On the 基础版 slide of the predict capability wall, the speaker capability row title MUST be「家中音箱 · 免动手」（or equivalent benefit-first wording without the brand「小智」）. The subtitle MUST describe connecting a physical hardware speaker, using it without holding the phone, and recording/querying baby daily information by voice alone. The mid-fidelity demo paid hint「可付费开通」MAY remain unchanged. The settings screen title MAY continue to say「小智音箱」.

基础版墙音箱条 MUST 用「家中音箱 · 免动手」类利益优先标题且 MUST NOT 在墙标题中使用「小智」；副标题 MUST 说明实体硬件、脱离手机、纯语音记查；demo「可付费开通」MAY 保留；设置页 MAY 仍用品牌名。

#### Scenario: 墙标题无小智品牌

- **WHEN** 用户查看基础版能力列表中的音箱条目
- **THEN** 条目标题 MUST 为「家中音箱 · 免动手」（或同等无「小智」的利益表述）
- **AND** 副标题 MUST 提及实体硬件音箱与脱离手机的纯语音记查

#### Scenario: 设置页品牌可保留

- **WHEN** 用户从该条目进入音箱设置页
- **THEN** 设置页 AppBar 标题 MAY 仍为「小智音箱」

### Requirement: Basic-tier capability rows SHALL dismiss the wall then navigate or trigger in-page actions

On the 基础版 slide, each capability **row**（title/subtitle/demo chrome）MUST be tappable. On tap the client MUST first dismiss the capability wall, then MUST perform the action for that row’s kind as follows: `nextEstimate` dismiss only; `pushRemind` open `/settings/notifications`; `homeWidget` open `/widgets/showcase`; `familyShare` open `/settings/baby-share`（邀请家人）；`landscapeCast` MUST present the same「进入投屏模式」confirm used by the prediction-page cast control and on confirm MUST lock landscape cast; `voiceBall` MUST reveal the prediction voice ball to **edge-engaged full circle while still edge-docked**（MUST NOT float to free center solely for this action; MUST NOT auto-start listening via pull-business）; `trendChart` open `/trends`; speaker/`xiaozhiSpeaker` open `/settings/xiaozhi-speaker`. The illustrative demo widgets MAY remain non-interactive（e.g. `IgnorePointer`）so that taps hit the row; tapping the demo alone MUST NOT perform a different business action than the row.

基础版能力行 MUST 可点：先关墙再按 kind 落地（估算仅关墙；推送→通知设置；小组件→showcase；家庭共享→邀请家人 `/settings/baby-share`；投屏→同源确认后锁横屏；语音球→贴边 engaged 全圆且不自动听写；趋势→/trends；音箱→小智设置）。Demo MAY IgnorePointer；MUST NOT 与行动作不一致。

#### Scenario: 推送提醒进通知设置

- **WHEN** 用户点按「智能推送提醒」行
- **THEN** 能力墙 MUST 关闭
- **AND** 客户端 MUST 打开 `/settings/notifications`

#### Scenario: 家庭共享进邀请家人

- **WHEN** 用户点按「家庭全员共享」行
- **THEN** 能力墙 MUST 关闭
- **AND** 客户端 MUST 打开 `/settings/baby-share`

#### Scenario: 投屏走确认

- **WHEN** 用户点按「横向投屏共享」行并在确认框选择「已投屏」
- **THEN** 能力墙 MUST 已关闭
- **AND** 客户端 MUST 进入与预测页投屏按钮相同的横屏投屏锁定流程

#### Scenario: 语音球贴边全圆

- **WHEN** 用户点按「语音球唤醒」行且当时语音球为边缘 peek
- **THEN** 能力墙 MUST 关闭
- **AND** 语音球 MUST 变为贴边 engaged 全圆（仍贴边）
- **AND** MUST NOT 仅因此自动开始听写会话

#### Scenario: 音箱进设置

- **WHEN** 用户点按「家中音箱 · 免动手」行
- **THEN** 能力墙 MUST 关闭
- **AND** 客户端 MUST 打开 `/settings/xiaozhi-speaker`

### Requirement: Pro tier SHALL keep catalog body and host ideas empty or list surfaces

On the Pro slide, the primary body MUST continue to render `predict_capability_pro.description` as Markdown when non-empty（existing short fallback when empty）. Below that body the client MUST host the predict-pro-ideas empty state or non-empty list per `predict-pro-idea-client`. The client MUST NOT splice idea texts into the catalog Markdown string. Pro 正文 **必须** 仍来自 catalog；想法区 **必须** 独立托管。

#### Scenario: Catalog body source

- **WHEN** catalog `description` 更新后用户打开 Pro 档
- **THEN** 主正文 MUST 反映服务端当前 description
---

### Requirement: Basic long-press-record row MUST pulse the go-record FAB

When the user taps the basic-tier capability row for long-press voice record (formerly voice-ball wake), the client MUST dismiss the tier wall and MUST publish a go-record FAB heartbeat guidance request so the prediction portrait「去记录」pill heartbeats three times for attention only. The client MUST NOT request portrait EdgeDock engage / showEngaged for that row. 点击基础版「长按语音记录」条目 MUST 关墙并请求「去记录」心跳 3 次；MUST NOT 再 engage 竖屏语音球。

#### Scenario: Tap guides to FAB heartbeat

- **WHEN** 用户在基础版墙点击长按语音记录条目
- **THEN** 墙 MUST 关闭
- **AND**「去记录」pill MUST 收到心跳指引并播放 3 次
- **AND** 客户端 MUST NOT 调用竖屏语音球 `showEngaged`（或等价）

<!-- migrated-from: predict-card-last-from-history-pool -->

### Requirement: Prediction card lastAt SHALL prefer the shared history pool

When building smart-prediction card「上一次」display and the `lastAt` used for next-event math on **non-appointment** roots, the client MUST first resolve occurrence time (and remark when shown) from the shared home history pool for the same prediction bucket: when the card has a non-null `prediction`, MUST use only that `prediction.eventId` bucket; when `prediction` is null, MAY use the catalog root. Only when the pool cannot supply a usable last occurrence for that bucket MAY the client fall back to the tip / `EventLastAtStore` cache for the same id. The client MUST NOT treat `GET /device/history/api/event/latest-by-event` as the primary display source. **Appointment** roots MUST follow `appointment-event-client` / `appointment-local-cache-silent-refresh`（展示只认预约 last 缓存 + 静默不限窗 filter），and MUST NOT read `appointment_next` as last occurrence, and MUST NOT use the shared history pool as the appointment last display primary.

非预约卡上一次 MUST 优先统一历史池同桶；池无 MAY 回落 tip；MUST NOT 以 latest-by-event 为展示主源；预约只认预约 last 缓存；有 prediction 时 MUST 与 `prediction.eventId` 同桶。

#### Scenario: Pool has category last

- **WHEN** 统一历史池对某预测桶已有至少一条匹配真记录
- **AND** 客户端计算该卡 lastAt 展示或 next 推算
- **THEN** 客户端 MUST 使用池内该桶最新记录时间作为 lastAt 主来源
- **AND** MUST NOT 仅因 latest-by-event / tip 返回不同 lastAt 而覆盖池内结果

#### Scenario: Pool empty falls back to tip

- **WHEN** 统一历史池对该预测桶无可匹配记录
- **AND** tip / EventLastAtStore 对该同 id 有可用 lastAt
- **THEN** 客户端 MAY 使用 tip lastAt 作为回落，直到池内出现该桶记录

#### Scenario: Resume 24h merge updates lastAt without seven-day force

- **WHEN** resume 滚动 24h 合并将某桶更新进统一池
- **THEN** 依赖该桶 lastAt 的预测卡与推算 MUST 能反映池内更新
- **AND** MUST NOT 要求再跑一次近 7 日种子或 latest-by-event 才更新卡面

#### Scenario: Non-merge winning child last stays in child bucket

- **WHEN** 非合并根卡胜出子为 AD（`prediction.eventId=AD`），兄弟 3D 的最近发生晚于 AD，且池内 3D/根更新
- **THEN** 该卡展示 lastAt MUST 仍为 AD 桶的最近发生（或 AD 桶无数据则为空/ tip），MUST NOT 展示 3D/根聚合的更新时刻
---

<!-- migrated-from: predict-entitlement-settle -->

### Requirement: Client SHALL expose predict entitlement settle phase syncing or ready

For a logged-in bound baby session, the client SHALL treat predict commercial entitlement inputs as **syncing** until both: settled VIP status is available as `AsyncData` (including null fail-closed), and feature catalog has reached ready for the current `deviceNo` (or failed after attempt). Otherwise the phase MUST be **ready**. Unauthenticated or unbound sessions MUST NOT require syncing chrome for predict entitlement. The client MUST NOT treat the syncing phase as “not entitled” for side-effect gates that claim trial reminders.

已登录已绑定会话 MUST 在 VIP AsyncData 与 catalog ready（或失败结案）之前为 syncing；否则 ready。syncing MUST NOT 当作未开通去触发提醒副作用。

#### Scenario: 冷启动 VIP loading

- **WHEN** 用户已绑定进入预测页且 vipStatus 仍为 loading
- **THEN** 开通相位 MUST 为 syncing

#### Scenario: VIP 与 catalog 均结案

- **WHEN** vipStatus 为 AsyncData 且 catalog.ready 对应当前 deviceNo（或 catalog.failed 已结案）
- **THEN** 相位 MUST 为 ready
---

<!-- migrated-from: predict-free-pro-chrome -->

### Requirement: Free tier SHALL be a client-only label without featureId

The client SHALL present「免费版」as a pure client chrome label with no cash catalog `featureId` and MUST NOT invent a local `predict_capability_basic` (or equivalent) commercial row. Free-tier affinity prediction and affinity progress MUST remain available without payment, trial, or VIP. Pro commercial state MUST come only from catalog item `predict_capability_pro` (and Go Pro eligibility / trial APIs when used).

「免费版」MUST 为无 featureId 的客户端标签；MUST NOT 伪造 basic 商业项；免费亲和预测/进度 MUST 无需付费；Pro MUST 仅来自 `predict_capability_pro`。

#### Scenario: 无 basic catalog 仍显示免费版

- **WHEN** feature catalog 不含 `predict_capability_basic`
- **THEN** 预测页档位后缀仍 MAY 显示「免费版」
- **AND** MUST NOT 因缺少 basic 项而隐藏亲和预测或进度

### Requirement: Predict tier chrome SHALL expose only Free and Pro

When bound smart-prediction「接下来3小时」shows a tier suffix (or the full-screen tier wall), the client MUST use exactly one of：`· 基础版` / `· Pro版`, choosing Pro when `predict_capability_pro` is time-valid unlocked, otherwise the client free-tier label shown as **基础版**. The client MUST NOT show「免费版」「间隔版」or VIP-as-tier copy. While catalog/Pro eligibility needed for the suffix is still loading (syncing), the client MUST show a non-final syncing placeholder that MUST NOT open the wall as if settled, and MUST NOT await VIP status for that decision. When the suffix is **ready**（基础版 or Pro版, not syncing）, tapping **anywhere on the next-3-hours card**（title「接下来3小时」、suffix text, body）MUST open the two-tier wall with `initialTier` matching the current suffix；this MUST apply equally when the current suffix is Pro版（Pro users MAY browse 基础版）. The client MUST NOT render Material `Icons.upgrade`（or equivalent upgrade affordance）beside the 基础版 suffix. The wall MUST remain a two-tier explanation surface (not a three-tier VIP wall).

3h 档位 MUST 仅为「基础版」/「Pro版」；MUST NOT 出现「免费版」/间隔/VIP 档；syncing 占位 MUST NOT 开墙且 MUST NOT 依赖 VIP settle；非 syncing 时 **整卡**（含 Pro）MUST 开两档墙；MUST NOT 在基础版后缀旁展示 `Icons.upgrade`。

#### Scenario: Pro 优先

- **WHEN** `predict_capability_pro` 有效开通
- **THEN** 后缀 MUST 为「· Pro版」

#### Scenario: 非 Pro 为基础版

- **WHEN** Pro 未开通且 catalog/eligibility 已就绪
- **THEN** 后缀 MUST 为「· 基础版」

#### Scenario: 基础版不展示 upgrade 图标

- **WHEN** 后缀为「· 基础版」且非 syncing
- **THEN** UI MUST NOT 在该后缀旁展示 `Icons.upgrade`

#### Scenario: Pro 不展示 upgrade 图标

- **WHEN** 后缀为「· Pro版」
- **THEN** UI MUST NOT 展示 `Icons.upgrade`

#### Scenario: 基础版整卡开墙

- **WHEN** 后缀为「· 基础版」且用户点击三小时卡正文或标题区
- **THEN** 客户端 MUST 打开两档墙且初始档为基础版（`PredictCapabilityTier.free`）

#### Scenario: Pro 整卡也开墙

- **WHEN** 后缀为「· Pro版」且用户点击三小时卡正文或标题区
- **THEN** 客户端 MUST 打开两档墙且初始档为 Pro版

#### Scenario: syncing 不可开墙

- **WHEN** 后缀为同步中占位
- **THEN** 点击三小时卡 MUST NOT 打开两档墙

### Requirement: Client SHALL load predict-pro eligibility separately from affinity progress

Before offering Pro unlock payment or trial CTAs that Go gates on eligibility, the client SHALL call `GET /cash/app/api/predict-pro/eligibility` under the logged-in bound session (deviceNo via gateway headers only), with single-flight and failure circuit-breaker on automatic refresh. Affinity progress UI MUST NOT require this eligibility response. Eligibility failure MUST NOT block free-tier prediction or progress rendering.

Pro 开通前置 MUST 拉 `predict-pro/eligibility`；亲和进度 MUST NOT 依赖该接口；eligibility 失败 MUST NOT 挡住免费预测/进度。

#### Scenario: 进度不挡在 eligibility

- **WHEN** predict-pro eligibility 请求失败或 loading
- **AND** 某卡无亲和 nextAt
- **THEN** 该卡仍 MUST 可展示亲和进度条与文案

### Requirement: Pro wall footer SHALL pay in-wall without hub or invite

When the Free/Pro tier wall shows the Pro card and the footer would previously navigate to the unlock hub for payment（eligible, not unlocked, payment product available, trial not taking precedence）, the client MUST present an in-wall payment confirmation（price and duration from catalog product）and, on confirm on non-Web App builds, MUST call the existing feature payment purchase path for that Pro product. The client MUST NOT `push` `/features/unlock` or any feature-unlock hub. The Pro wall and next-3-hours chrome MUST NOT offer invite-code redemption or「如何获取邀请码」as a Pro unlock path. Trial CTA（when `trialAvailable`）MUST remain in-wall via `trial/start`. Web MUST NOT complete a real purchase（same constraint as former hub）. After successful purchase the client MUST refresh catalog so the Pro footer reflects unlocked.

Pro 墙可付费时 MUST 墙内确认并支付；MUST NOT 跳转开通中心；MUST NOT 邀请码开通；试用仍墙内；Web MUST NOT 真付；支付成功 MUST 刷新 catalog。

#### Scenario: 立即开通墙内付费

- **WHEN** 用户在 Pro 卡点「立即开通」且 eligibility 通过且存在可售 product
- **THEN** 客户端 MUST 展示墙内支付确认（含价格）
- **AND** 确认后在 App 上 MUST 发起该 product 购买
- **AND** MUST NOT 导航至 `/features/unlock`

#### Scenario: 无邀请码开通

- **WHEN** 用户打开免费/Pro 两档墙
- **THEN** UI MUST NOT 展示「输入邀请码」或进入邀请码 howto 作为 Pro 开通手段

#### Scenario: 试用仍在墙内

- **WHEN** Pro 未开通、eligibility 通过且 `trialAvailable`
- **THEN** 底栏 MUST 可「开通试用」且 MUST 墙内调用 trial/start（不经 Hub）

### Requirement: Free tier wall SHALL show local pre_basic logo

When the Free/Pro tier wall shows the Free card, the client MUST render the bundled asset `assets/images/pre_basic.png` as that card’s logo/hero image. The client MUST NOT require a catalog `featureId` or remote URL for the free-tier logo. Pro card network logo behavior from catalog MUST remain when a non-empty http(s) URL is present.

免费档墙 MUST 展示本地 `pre_basic.png`；MUST NOT 依赖 catalog featureId；Pro 有 URL 时仍 MUST 用网络 logo。

#### Scenario: 免费墙出本地图

- **WHEN** 用户在两档墙滑到或停在免费版卡
- **THEN** UI MUST 展示 `assets/images/pre_basic.png`

### Requirement: Next-3-hours card SHALL show tier logo on the leading edge

On the bound「接下来3小时」card, the client MUST show a leading tier logo to the left of the title/body text column, with the logo and text column vertically centered relative to each other (`CrossAxisAlignment.center` or equivalent). Logo selection MUST be：syncing or free suffix → `assets/images/pre_basic.png`；Pro suffix → catalog Pro `logo` when it is a usable http(s) URL；when Pro has no usable logo URL, the client MUST show a fixed-size placeholder icon（MUST NOT leave an empty collapsed gap）.

3h 卡最左 MUST 出档位 logo；syncing/免费 → `pre_basic`；Pro → catalog 图，无 URL → 定尺寸占位；图文 MUST 纵向居中。

#### Scenario: syncing 用免费图

- **WHEN** 3h 档位 chrome 为 syncing
- **THEN** 卡最左侧 MUST 展示 `pre_basic.png`

#### Scenario: 免费档用免费图

- **WHEN** 后缀为「· 免费版」
- **THEN** 卡最左侧 MUST 展示 `pre_basic.png`

#### Scenario: Pro 无 URL 占位

- **WHEN** 后缀为「· Pro版」且 catalog Pro logo 为空或不可用
- **THEN** 卡最左侧 MUST 展示定尺寸占位图标
- **AND** MUST NOT 因缺图导致标题行高度塌陷错位
---

<!-- migrated-from: predict-imminent-client-sync -->

### Requirement: Client SHALL sync predict-imminent pending after local prediction updates
The client SHALL call `PUT /device/api/predict/imminent/pending` with the full list of events that have a definite `nextAt` (unix seconds), or an empty `events` array to clear server-side schedules, **only after** a **local** feeding-history mutation or a **local** feeding-interval (recall seed) mutation has been applied and the locally computed prediction list has been recomputed from those inputs. 客户端 **必须** 仅在本机喂养记录变更或本机喂养间隔变更已落地、且本地预测已按新输入重算完成后，全量同步预测临近待办（或空列表清空）。

The client MUST NOT sync pending solely because predictions recomputed after pulling latest history/range data (including resume bootstrap and range force reload). 仅因拉取最新数据触发的预测重算 **不得** 同步 pending。

The client MUST NOT sync pending when applying remote feeding-history updates received over WebSocket on this device (peer device is responsible for pending sync). 本机合并他端 WS 喂养历史时 **不得** 同步 pending。

#### Scenario: Sync after local feeding record change
- **WHEN** 用户已登录且本机新增、修改、删除或结束计时一条喂养记录，本地预测已按更新后的历史重算完成
- **THEN** 客户端 MUST 发起 pending 同步；若有确定 `nextAt` 则 body 含对应 `eventId` 与 `nextAt`（秒），否则以空 `events` 清空

#### Scenario: Sync after local feeding interval change
- **WHEN** 用户已登录且本机写入或更新喂养间隔（recall 种子）并导致预测重算完成
- **THEN** 客户端 MUST 发起 pending 同步（规则同上）

#### Scenario: No sync after pull-latest recompute
- **WHEN** 客户端因 bootstrap、resume 或 range `ensureLoaded(force)` 等拉取对齐而重算预测
- **THEN** 客户端 MUST NOT 因此次重算发起 pending 同步

#### Scenario: No sync after peer WS history apply
- **WHEN** 本机经历史 WebSocket 合并他端写入的喂养记录（upsert/remove）并重算预测
- **THEN** 客户端 MUST NOT 因此次合并发起 pending 同步

#### Scenario: Clear when no upcoming after eligible local mutation
- **WHEN** 本机合格变更后预测刷新没有任何可上报的确定 `nextAt`
- **THEN** 客户端 MUST 以空 `events` 同步以清空服务端闹钟

#### Scenario: Failure does not crash
- **WHEN** pending 同步 HTTP 失败
- **THEN** 客户端 MUST NOT 崩溃；MUST 记录日志；MAY 短熔断避免紧密重试

### Requirement: Predict-imminent offline delivery SHALL reuse global push registration

Offline delivery of predict-imminent reminders SHALL continue to allow pending sync without a separate third-party push SDK. Device alert tokens remain on `POST /app/api/push/register`. On **iOS**, Live Activity / Push-to-Start tokens MUST use `POST /app/api/push/live-activity/register` per `predict-imminent-live-activity` and twin `predict-live-activity-push`; the client MUST present predict-imminent via Live Activity rather than relying on a normal visible APNs alert UI. On **Android**, visible vendor notification consumption MAY remain. The client MUST still allow pending sync when push / Live Activity tokens are not yet available.

预测临近 pending 同步 MUST NOT 另接第三方推送 SDK；设备 alert token 仍走 `POST /app/api/push/register`。**iOS** Live Activity token MUST 走 `POST /app/api/push/live-activity/register`（见 `predict-imminent-live-activity` 与对端 change）；展示 MUST 按 Live Activity，不得依赖普通可见 alert UI。**Android** MAY 继续可见厂商通知。尚无 token 时仍 MUST 允许 pending 同步。

#### Scenario: No token still allows pending sync

- **WHEN** 设备尚未成功 register 推送或 Push to Start token
- **THEN** 客户端仍 MUST 允许 pending 同步

#### Scenario: iOS client expects Live Activity presentation

- **WHEN** 已登录用户在支持的 iOS 设备上使用预测临近提醒能力
- **THEN** 客户端 MUST 按 Live Activity 路径准备展示（token + Extension），MUST NOT 以本仓实现改回依赖普通预测 alert UI

#### Scenario: Android may keep visible notification

- **WHEN** 在 Android 设备上接收预测临近提醒
- **THEN** MAY 继续使用既有可见厂商通知；本需求 MUST NOT 要求 Android 锁屏 Live Activity

### Requirement: Cleared appointment events MUST be omitted from pending sync

The client MUST omit an appointment root `eventId` from the full `PUT /device/api/predict/imminent/pending` `events` array when that appointment has no next trigger (`nextAt=0`) or was cleared. The client MUST NOT rely on pending items with `nextAt=0` to cancel prior schedules. When `nextAt>0` (including overdue), pending MUST include that eventId with that nextAt in seconds. Existing full-replace pending sync for other events SHALL remain. 无约定或已清空的预约根事件 **必须** 从 pending `events` 中省略；**不得** 依赖 pending 的 `nextAt=0` 取消旧日程；正 nextAt（含过期）**必须** 纳入。

#### Scenario: Cleared appointment omitted from pending

- **WHEN** 用户在编辑页清空某预约事件下次时间并触发 pending 同步
- **THEN** 请求体 events MUST NOT 包含该根 eventId

#### Scenario: Appointment with nextAt included

- **WHEN** 预约事件存在 `nextAt=T>0`（含 T 已过期）且纳入当前预测结果
- **THEN** pending events MUST 包含该根 eventId 且 nextAt 为 T（秒）

#### Scenario: Empty appointment omitted

- **WHEN** 预约事件 `nextAt=0` 且触发 pending 同步
- **THEN** 请求体 events MUST NOT 包含该根 eventId
---

### Requirement: Pending sync SHALL include winning expect structured fields

When the client performs `PUT /device/api/predict/imminent/pending` after an eligible local mutation, each event item that has a winning expect MUST include structured fields aligned with the twin Go contract: `expectKind` (`duration` or `amount`), and for duration `expectDurationSec` (>0), or for amount `expectAmount` (>0) with optional `expectUnit` and `expectLeafTitle`. Events without a winning expect MUST omit these fields (MUST NOT send zero/empty placeholders that imply a prediction). The client MUST NOT send a fully composed push alert string as a substitute for these fields. Existing requirements for full-replace sync triggers, empty clear, appointment omission, and no-sync-on-pull/WS SHALL remain.

合格本机变更后的 pending 同步中，有胜出 expect 的项 MUST 带结构化字段；无胜出 MUST 省略；MUST NOT 用整句 alert 代替；既有同步触发与清空语义不变。

#### Scenario: Duration expect in pending body

- **WHEN** 某根预测有 `nextAt` 且胜出 duration=3900 秒并触发 pending 同步
- **THEN** 请求体该事件 MUST 含 `expectKind` 为 `duration` 且 `expectDurationSec` 为 3900（或等价正秒）

#### Scenario: Amount expect in pending body

- **WHEN** 某根预测有 `nextAt` 且胜出 amount=120 毫升配方奶并触发 pending 同步
- **THEN** 请求体该事件 MUST 含 `expectKind=amount`、反映 120 的 `expectAmount`、`expectUnit` 含毫升语义，且 `expectLeafTitle` 为配方奶（当叶子名与根名不同时）

#### Scenario: No expect fields when unconfident

- **WHEN** 某根仅有 `nextAt`、无胜出 expect 并触发 pending 同步
- **THEN** 该事件 JSON MUST NOT 包含表示已预测用量/用时的 expect 字段

### Requirement: Pending sync MUST NOT skip HTTP due to content fingerprint

When the client enters `PUT /device/api/predict/imminent/pending` sync after an eligible local mutation (or other existing eligible triggers such as local feeding-interval / appointment next updates that already call this path), the client MUST attempt the HTTP request whenever the user is logged in and the sync is not inside an active failure cooldown, and MUST NOT skip that request solely because the computed pending payload matches a previously successful sync fingerprint. Empty `events` to clear server state MUST still be sent when eligible and the local list is empty. Single-flight coalescing and failure cooldown SHALL remain. Existing MUST NOT triggers (pull-only recompute, peer WS history apply) SHALL remain.

合格触发进入 pending 同步后，在已登录且非失败熔断窗口内，客户端 **必须** 发起 HTTP；**不得** 仅因内容与上次成功指纹相同而跳过；空列表清空语义不变；single-flight 与熔断保留；拉取/他端 WS 不得触发的门闸不变。

#### Scenario: Unchanged nextAt still PUTs after local history stop

- **WHEN** 用户已登录且本机停止一条计时并完成合格 post-mutation 重算，且计算结果的 pending 列表与上次成功同步内容相同
- **THEN** 客户端 MUST 仍发起 `PUT .../predict/imminent/pending`（MUST NOT 因内容指纹相同而 return）

#### Scenario: Cooldown still blocks

- **WHEN** imminent pending 同步处于失败熔断冷却窗口内且再次进入同步路径
- **THEN** 客户端 MUST NOT 在冷却结束前发起该次 PUT

#### Scenario: Delete history still PUTs imminent

- **WHEN** 用户已登录且本机删除一条喂养历史并完成合格 post-mutation 重算（含编辑 sheet 关闭后）
- **THEN** 客户端 MUST 发起 `PUT .../predict/imminent/pending`（MUST NOT 因内容指纹或 ephemeral UI dispose 而跳过）
---
---
---

### Requirement: Imminent pending sync SHALL use silent affinity rail nextAt

When the client builds the body for `PUT /device/api/predict/imminent/pending`, each event’s `nextAt` MUST come from the silent affinity prediction rail, even if the display rail is currently forcing seed-interval times for the same roots. The client MUST NOT substitute display-rail seed nextAt into pending solely because the user is not predict-display-entitled. Existing rules for full-replace sync triggers, empty clear, appointment omission, expect fields, single-flight, and failure cooldown SHALL remain.

imminent pending 的 nextAt MUST 取自静默亲和轨；MUST NOT 因未开通展示强制种子而把种子时刻当作上传权威。

#### Scenario: 未开通上传仍为亲和

- **WHEN** 用户未 entitle，展示卡对根 A 显示种子 nextAt，静默轨对 A 算出不同的亲和 nextAt，且发生合格的本机变更触发 pending 同步
- **THEN** pending 中 A 的 nextAt MUST 为静默亲和值
- **AND** MUST NOT 仅为与卡面一致而上传种子 nextAt

### Requirement: Imminent pending sync SHALL use the same affinity nextAt as display

When the client builds the body for `PUT /device/api/predict/imminent/pending`, each event’s `nextAt` MUST come from the single affinity prediction rail that also drives user-visible prediction surfaces. The client MUST NOT maintain a separate seed-forced display rail whose times are withheld from pending, and MUST NOT substitute recall-seed interval nextAt into pending in place of affinity. Existing rules for full-replace sync triggers, empty clear, appointment omission, expect fields, single-flight, and failure cooldown SHALL remain.

imminent pending 的 nextAt MUST 与展示共用单轨亲和结果；MUST NOT 再维护「展示种子 / 上传亲和」双轨分叉；MUST NOT 用种子时刻顶替亲和上传。

#### Scenario: 展示与 pending 同源

- **WHEN** 某根亲和算出 nextAt=T 且发生合格本机变更触发 pending 同步
- **THEN** 预测卡展示的下次时刻 MUST 基于 T（若该根有展示行）
- **AND** pending 中该 event 的 nextAt MUST 为 T

#### Scenario: 无亲和则不上报伪种子

- **WHEN** 某根无亲和 nextAt（仅有回忆种子间隔）且发生合格本机变更
- **THEN** pending MUST NOT 仅为展示进度/种子而上传该根的种子推算 nextAt
- **AND** 若无其它可上报 nextAt 则 MUST 按既有规则空列表或省略该 event
---

<!-- migrated-from: predict-imminent-live-activity -->

### Requirement: iOS client SHALL present Imminent as a dedicated Live Activity type

On iOS, predict-imminent content MUST appear as `kind=imminent` rows inside the unified `BabyLiveActivityAttributes` Live Activity defined by `unified-live-activity`, and MUST NOT use a separate `PredictImminentAttributes` ActivityConfiguration on the product path. When an imminent item is rendered on the lock screen, the row MUST reuse the existing Imminent row chrome: leading event logo resolved locally from `eventId` (fallback brand/orb), primary title from `title` (empty fallback such as「事件即将发生」MAY remain), and trailing short structured expect copy when usable — MUST NOT show nextAt-based time-dimension copy（「预计m分钟后」、到 `nextAt` 的数字倒计时、「已过时」）. Logo size and accent rules for the row MUST remain as before. Push MUST NOT be required to carry logo/color. The product path MUST NOT locally `Activity.request` Imminent; display MUST wait for twin unified Refresh push. This requirement MUST NOT require Android lock-screen Live Activity.

iOS 预测临近内容 MUST 作为统一 LA 的 `kind=imminent` 行展示，MUST NOT 再使用独立 `PredictImminentAttributes`。锁屏行 MUST 复用既有 Imminent 行样式与 expect 右槽语义，MUST NOT 展示基于 nextAt 的时间维文案。MUST NOT 本地 request；MUST NOT 要求 Android LA。

#### Scenario: Imminent as list row

- **WHEN** 统一 ContentState `items` 含 `kind=imminent` 且无可用 expect
- **THEN** 锁屏 MUST 渲染该行 logo+标题且右槽为空，MUST NOT 使用独立 Imminent Activity 类型

#### Scenario: Expect trailing preserved

- **WHEN** imminent 项含可用 `expectKind=duration` 或 `amount`
- **THEN** 该行右侧 MUST 仍按既有短版预计文案展示（字号相对 Timing 已计时基准 −5pt）

#### Scenario: No nextAt countdown on row

- **WHEN** imminent 项的 `nextAt` 仍晚于当前时间且该行在展示
- **THEN** 该行 MUST NOT 展示到 `nextAt` 的数字倒计时或「预计m分钟后」

### Requirement: Imminent tap SHALL open prediction without client dismiss

Tapping an Imminent Live Activity MUST open the app to the prediction surface (same outcome family as consuming `predict_imminent`). The Flutter/iOS client MUST NOT end or dismiss that Imminent Live Activity solely because of the tap; dismissal MUST rely on server-driven Live Activity end pushes from twin `predict-live-activity-push` (e.g. pending clear or slot replace).

点击 Imminent Live Activity MUST 打开 App 并进入预测页族表面。客户端 MUST NOT 仅因点击 end/dismiss 该条；消除 MUST 依赖对端 `predict-live-activity-push` 的服务端 end 推送（如 pending 清场或单槽换新）。

#### Scenario: Tap opens prediction

- **WHEN** 用户点击 Imminent Live Activity
- **THEN** App MUST 打开并进入预测相关主页表面
- **AND** 客户端 MUST NOT 仅因该点击结束该 Live Activity

### Requirement: Client SHALL register Live Activity tokens via live-activity register API

The iOS client MUST register Push-to-Start and per-activity update tokens via `POST /app/api/push/live-activity/register` with body fields `wxId` (non-zero), `deviceKey`, `tokenKind` (`push_to_start` or `activity`), and `token`, per `unified-live-activity`. The client MUST NOT send `attributesKind` of `imminent` or require `activityId` for slotting. Successful registration MUST NOT require Bearer/JWT. The client MUST NOT send Live Activity tokens through `POST /app/api/push/register`. Failure MUST NOT crash the app; new debug tags MUST follow the project whitelist triple update.

iOS 客户端 MUST 经统一 register 契约上报；MUST NOT 再传 `attributesKind=imminent` 或分槽 `activityId`；MUST NOT 经 `/app/api/push/register` 上报 LA token。

#### Scenario: Push-to-start without attributesKind

- **WHEN** 已登录用户收到统一 Attributes 的 Push-to-Start token 且本地有非零 wxId
- **THEN** 客户端 MUST `POST /app/api/push/live-activity/register` 且 body 含该 wxId、`tokenKind=push_to_start`，MUST NOT 依赖 `attributesKind=imminent`

#### Scenario: Activity token without activityId slot

- **WHEN** 系统已拉起统一 Live Activity 且客户端拿到 activity update token 与非零缓存 wxId
- **THEN** 客户端 MUST 再注册 `tokenKind=activity` 与该 wxId，MUST NOT 要求非空 `activityId` 分槽

#### Scenario: Not via device push register

- **WHEN** 客户端上报任意 Live Activity token
- **THEN** 请求 path MUST 为 `/app/api/push/live-activity/register`，MUST NOT 为 `/app/api/push/register`

### Requirement: Live Activity token listening SHALL be eligible when logged in on iOS independent of message-notification preference

On iOS, when the user is logged in, the client MUST be allowed to start ActivityKit Push-to-Start / activity token listening and to POST successful tokens to `/app/api/push/live-activity/register` without requiring the application message-notification preference to be enabled. Existing automatic triggers (post-login bootstrap, resume sync paths that already call into push sync, and device-token refresh sync) MUST remain the automatic channels; this requirement MUST NOT by itself introduce additional automatic register schedules. 已登录 iOS 上，客户端 MUST 可在消息通知偏好关闭时仍监听并上报 LA token。既有自动触发通道 MUST 保持；本需求自身 MUST NOT 新增额外自动 register 日程。

#### Scenario: Logged in with message preference off still listens

- **WHEN** 已登录用户消息通知偏好为关闭且运行于支持的 iOS
- **THEN** 客户端 MUST 仍可启动 LA token 监听
- **AND** 在收到合法 token 时 MUST 仍可请求 `live-activity/register`

#### Scenario: No new automatic register channel required by settings status

- **WHEN** 交付锁屏通知显态与手动重试能力
- **THEN** 客户端 MUST NOT 仅因此新增版本号 one-shot 或其它自动 register 触发点
- **AND** 手动重试 MUST 仍走既有 listen→token→register 管线

### Requirement: iOS Live Activity MethodChannel SHALL remain strongly retained for native-to-Dart token delivery

The iOS client MUST keep a strong reference to the Live Activity `FlutterMethodChannel` (`com.fzy.pangbao/live_activity`) for the lifetime of the Flutter engine, in the same family as the existing UCG/APNs push channel. The client MUST NOT rely solely on a `weak` reference assigned from a local `FlutterMethodChannel` that can be deallocated while the messenger name-handler still accepts Dart→native calls. When ActivityKit delivers a Push-to-Start or per-activity token, the native side MUST `invokeMethod` that payload to Dart so the existing listen→register pipeline can run.

iOS 客户端 MUST 对 Live Activity MethodChannel 保持强引用（对齐现有推送 channel）；MUST NOT 仅用局部变量 + weak 导致 Native→Dart 丢失。ActivityKit 吐出 token 时 MUST `invokeMethod` 交给 Dart 走既有 register 管线。

#### Scenario: Push-to-Start reaches Dart after ActivityKit emit

- **WHEN** 已登录 iOS 上 ActivityKit 对 `PredictImminentAttributes` 或 `PredictTimingAttributes` 发出 Push-to-Start token 且 Live Activity channel 已在引擎中注册
- **THEN** 原生 MUST 将该事件经 MethodChannel 送达 Dart
- **AND** Dart MUST 能将该事件计为 `ptsEventSeen`（并在随后尝试 `live-activity/register`）

#### Scenario: Channel must not be only a weak local

- **WHEN** AppDelegate 完成 Live Activity MethodChannel 的创建与 handler 绑定
- **THEN** 至少一处强引用 MUST 持有该 `FlutterMethodChannel` 实例直至引擎重建或显式替换

### Requirement: Imminent compact Dynamic Island SHALL stay capsule-width

When the system presents an Imminent Live Activity in Dynamic Island **compact** (not expanded, not lock-screen banner), the compact trailing slot MUST report a short intrinsic width suitable for a capsule (equivalent to a hidden `"00:00:00"` placeholder, or the wider of that placeholder and the overdue copy「已过时」). The live countdown MUST render inside that slot and MUST NOT be allowed to set the island's intrinsic width via unbounded `Text(timerInterval:)` measurement. The compact island MUST remain a capsule around the hardware cutout and MUST NOT stretch to approximately full screen width. When current time is at or after `nextAt`, compact trailing MUST show「已过时」as ordinary short text and MUST NOT use `timerInterval` for that copy. This requirement MUST NOT change the lock-screen full-width banner or the expanded island chrome.

当系统以 Dynamic Island **compact**（非 expanded、非锁屏横条）展示 Imminent Live Activity 时，compact trailing MUST 以短占位向岛报告固有宽度（隐藏 `"00:00:00"`，或该占位与「已过时」中较宽者）。倒计时 MUST 画在该槽内，MUST NOT 让无界 `Text(timerInterval:)` 决定岛宽。compact 岛 MUST 保持切口两侧胶囊，MUST NOT 被拉到接近满屏宽。当前时间 ≥ `nextAt` 时，compact trailing MUST 以普通短文案显示「已过时」，MUST NOT 对该文案使用 `timerInterval`。本需求 MUST NOT 改变锁屏满宽横条或 expanded 岛形态。

#### Scenario: Compact island stays capsule while counting down

- **WHEN** 系统以 compact Dynamic Island 展示一条未过期的 Imminent Live Activity
- **THEN** compact 岛 MUST 保持胶囊（切口 + 两侧短内容）
- **AND** MUST NOT 被拉到接近满屏宽
- **AND** compact trailing MUST 仍显示距 `nextAt` 的倒计时

#### Scenario: Overdue copy does not use timerInterval

- **WHEN** Imminent 的 `nextAt` 不晚于当前时间且 compact 岛仍在展示
- **THEN** compact trailing MUST 显示「已过时」
- **AND** MUST NOT 用 `timerInterval` 渲染该文案
- **AND** compact 岛 MUST NOT 因该文案被拉到接近满屏宽

### Requirement: Imminent Dynamic Island SHALL NOT show time-dimension copy

When the unified Live Activity’s Dynamic Island is driven by `items.first` with `kind=imminent`, compact and expanded trailing MUST NOT show nextAt-based time-dimension copy or expect trailing copy. Behavior MUST match the prior Imminent-only Island（无时间维 / 无 expect 右槽）. When `items.first` is not imminent, this requirement MUST NOT force Island chrome. 当 Island 由首条 imminent 驱动时 MUST NOT 展示时间维或 expect；首条非 imminent 时本条 MUST NOT 强改 Island。

#### Scenario: First item imminent

- **WHEN** `items[0].kind=imminent` 且以 Dynamic Island compact 或 expanded 展示
- **THEN** trailing MUST 为空（或不含 nextAt 倒计时 / expect 文案）

### Requirement: Imminent expanded Dynamic Island center title SHALL not use a product line-limit cap

When the system presents an Imminent Live Activity in Dynamic Island **expanded**, the center title MUST use the same `lockTitle` (or equivalent) semantics as today, and MUST NOT apply a product-imposed SwiftUI `lineLimit(1)` or `lineLimit(2)` (or equivalent low fixed line cap) that artificially shortens the title. The system layout MAY still wrap or clip according to ActivityKit chrome. Status empty fallback such as「即将发生」MAY remain.

当系统以 Dynamic Island **expanded** 展示 Imminent Live Activity 时，中心标题 MUST 沿用既有 `lockTitle`（或等价）语义，MUST NOT 再施加产品侧 `lineLimit(1)` / `lineLimit(2)`（或等价低固定行数上限）人为缩短标题。系统布局 MAY 仍按 ActivityKit 区域换行或裁切。空名兜底「即将发生」MAY 保留。

#### Scenario: Expanded center has no low lineLimit

- **WHEN** Imminent expanded 中心渲染非空长标题
- **THEN** UI MUST NOT 因产品代码中的 `lineLimit(1)` 或 `lineLimit(2)` 强制压成最多一两行的人为上限
- **AND** 空回退 MAY 仍为「即将发生」

### Requirement: Imminent lock screen trailing SHALL show short expect duration or amount from structured fields

When the system presents an Imminent Live Activity on the lock screen and ContentState provides a usable structured expect, the trailing slot of the bottom row MUST show short product copy as follows: for `expectKind`=`duration` with `expectDurationSec` ≥ 60,「预计{h}时{m}分钟」when hours ≥ 1 and minutes &gt; 0,「预计{h}时」when hours ≥ 1 and minutes = 0, and「预计{m}分钟」when hours = 0; for `expectKind`=`amount` with positive `expectAmount`,「预计{N}{unit}」where `N` preserves fractional digits when needed and `unit` is `expectUnit` (may be empty). The client MUST prefix amount copy with「预计」. The client MUST NOT append「约」, MUST NOT use「小时」in place of「时」for this lock-screen short form, MUST NOT append `expectLeafTitle`, and MUST NOT derive this trailing copy from `nextAt` countdown math. When `expectKind` is missing/unrecognized, duration &lt; 60 seconds, or amount ≤ 0, the trailing slot MUST be empty (no placeholder width reserved for expect). The point size of that Imminent lock trailing expect text MUST be **5pt smaller** than the lock-screen trailing baseline previously applied to Timing elapsed text (SwiftUI `.title` / equivalent semibold title size used by `LockScreenTwoTier` trailing). This −5pt rule MUST apply only to Imminent expect trailing, MUST NOT shrink Timing elapsed timer type, and MUST NOT change the event-name title size. Dynamic Island compact/expanded trailing MUST NOT show this expect copy. Decoding MUST tolerate older pushes that omit expect fields. This requirement does not restore nextAt-based time-dimension copy such as「预计m分钟后」or「已过时」.

当系统展示 Imminent Live Activity 锁屏且 ContentState 提供可用结构化 expect 时，下层右侧 MUST 按短版展示：`expectKind`=`duration` 且 `expectDurationSec`≥60 时，满小时且有分钟为「预计{h}时{m}分钟」、满小时零分钟为「预计{h}时」、不足 1 小时为「预计{m}分钟」；`expectKind`=`amount` 且 `expectAmount`&gt;0 时为「预计{N}{unit}」（`N` 保留必要小数，`unit` 为 `expectUnit` 可空）。用量文案 MUST 含前缀「预计」。MUST NOT 追加「约」、MUST NOT 在本锁屏短版用「小时」代替「时」、MUST NOT 拼接 `expectLeafTitle`、MUST NOT 用 `nextAt` 倒计时推导该右槽文案。`expectKind` 缺失/未知、duration&lt;60 秒或 amount≤0 时，右槽 MUST 为空（MUST NOT 为 expect 预留占位宽）。该 Imminent 锁屏右槽预计文案字号 MUST 相对 Timing 已计时右槽既有基准（`LockScreenTwoTier` trailing 所用 SwiftUI `.title` / 等价 semibold title）**减小 5pt**；−5pt 仅作用于 Imminent expect 右槽，MUST NOT 缩小 Timing 已计时字号，MUST NOT 改变事件名主标题字号。Dynamic Island compact/expanded trailing MUST NOT 展示该 expect 文案。解码 MUST 容忍旧推送缺省 expect 字段。本需求 MUST NOT 恢复基于 `nextAt` 的「预计m分钟后」「已过时」等时间维文案。

#### Scenario: Duration expect on lock trailing

- **WHEN** Imminent 锁屏 ContentState 为 `expectKind=duration` 且 `expectDurationSec=5400`（1 小时 30 分钟）
- **THEN** 下层右侧 MUST 显示「预计1时30分钟」
- **AND** MUST NOT 显示「预计约…」或「…小时…」

#### Scenario: Amount expect on lock trailing

- **WHEN** Imminent 锁屏 ContentState 为 `expectKind=amount`、`expectAmount=120`、`expectUnit=ml`
- **THEN** 下层右侧 MUST 显示「预计120ml」

#### Scenario: Imminent trailing type is five points smaller than title baseline

- **WHEN** Imminent 锁屏右槽展示短版 expect 文案
- **THEN** 该文案 pointSize MUST 等于既有 trailing `.title`（或等价）基准 pointSize 减 5
- **AND** Timing 锁屏已计时右槽字号 MUST 保持原 `.title` 基准（不因本需求减小）

#### Scenario: No expect keeps empty trailing

- **WHEN** Imminent 锁屏未带可用 expect 字段
- **THEN** 下层右侧 MUST 为空
- **AND** MUST NOT 展示「预计m分钟后」或基于 `nextAt` 的倒计时

#### Scenario: Sub-minute duration omitted

- **WHEN** `expectKind=duration` 且 `expectDurationSec` 小于 60
- **THEN** 下层右侧 MUST 为空

#### Scenario: Island does not show expect

- **WHEN** Imminent 以 Dynamic Island compact 或 expanded 展示且 ContentState 含可用 expect
- **THEN** Island trailing MUST NOT 展示 duration/amount 预计文案

### Requirement: iOS client SHALL start ActivityKit token observation early in process lifetime

On iOS, the client MUST begin observing ActivityKit Push-to-Start and per-activity push token updates early in the app process lifetime (for example during `application(_:didFinishLaunchingWithOptions:)` or an equivalent launch hook that runs before Dart `startListening` is required), for both `imminent` and `timing` attributes kinds when the OS version supports the corresponding APIs. The client MUST NOT require a successful Flutter/Dart `startListening` call as the sole prerequisite to attach these observers for the first time. Native observation MAY run while no `wxId` is cached; HTTP registration on the native path MUST require a non-zero cached `wxId` and MUST use `POST /app/api/push/live-activity/register` only (without requiring Bearer). The client MUST NOT locally `Activity.request` Live Activities for this product path.

iOS 客户端 MUST 在进程生命周期早期开始观察 ActivityKit 的 Push-to-Start 与 per-activity push token（在 OS 支持的前提下覆盖 `imminent` 与 `timing`），MUST NOT 把 Dart `startListening` 成功当作首次挂观察的唯一前提。无缓存 `wxId` 时 MAY 继续原生观察；原生 HTTP 上报 MUST 在有非零缓存 `wxId` 时走 `live-activity/register` 且 MUST NOT 要求 Bearer。MUST NOT 对本产品路径本地 `Activity.request`。

#### Scenario: Observation starts without waiting for Dart startListening

- **WHEN** iOS 主 App 进程完成启动钩子（如 `didFinishLaunching`）且系统版本支持对应 ActivityKit token API
- **THEN** 客户端 MUST 已开始（或已调度开始）对 Imminent / Timing 的 Push-to-Start 与 per-activity token 观察
- **AND** MUST NOT 以「Dart 尚未调用 `startListening`」为由拒绝首次挂观察

#### Scenario: No cached wxId skips register without requiring Bearer session

- **WHEN** 本地无非零缓存 `wxId` 且原生已收到某 Live Activity token 事件
- **THEN** 客户端 MUST NOT 对该 token 成功完成 `POST /app/api/push/live-activity/register`
- **AND** MUST NOT 因缺少 Bearer/登录壳而额外阻塞「有 wxId 时」的原生 register 路径

### Requirement: iOS client SHALL backfill push token observers for already-running Live Activities

Whenever the iOS client starts or restarts ActivityKit token observation for an attributes kind, it MUST enumerate currently active Live Activities of that kind (e.g. `Activity<Attributes>.activities`) and subscribe to each activity’s `pushTokenUpdates` (or equivalent) so that per-activity update tokens for already-presented lock-screen activities can reach the native (and optional Dart) register pipeline. Relying solely on future `activityUpdates` emissions MUST NOT be treated as sufficient for activities that already exist when observation begins. The client MUST NOT treat “user opened the app” as a required automatic catch-up step for uploading activity tokens that were missed while the app was not running.

每当 iOS 客户端开始或重启某 attributes 类型的 token 观察时，MUST 枚举该类型当前已活跃的 Live Activity 并为每一条订阅 `pushTokenUpdates`（或等价 API），以便已在锁屏展示的实例仍能把 per-activity token 交给原生（及可选 Dart）register 管线。MUST NOT 仅依赖之后的 `activityUpdates` 作为「观察开始时已存在」实例的充分覆盖。MUST NOT 将「用户打开 App」作为补报遗漏 activity token 的必需自动步骤。

#### Scenario: Background wake after Push-to-Start registers without opening UI

- **WHEN** App 原先未在前台，系统因 Push-to-Start 拉起 Live Activity 并唤醒主 App 进程，早期观察已挂上，且本地有非零缓存 `wxId`
- **THEN** 客户端 MUST 能经 `activityUpdates` 与/或已有 activities 补扫路径接收该实例的 per-activity token
- **AND** 原生 MUST 尝试 `tokenKind=activity` 的 `live-activity/register`（含该 `wxId`），MUST NOT 以用户未打开 App UI 或 Dart 未登录为由跳过

#### Scenario: Open app is not a required activity-token catch-up

- **WHEN** 系统已在锁屏展示 Live Activity 且 activity token 因故未上报，用户随后仅打开 App（无新的 ActivityKit token 事件）
- **THEN** 客户端 MUST NOT 被本规格要求仅为补报该 activity token 而自动 `restartListening` 或等价强制补扫上报
- **AND** 设置页手动重试 MAY 仍触发重新监听（排障，非自动兜底）

### Requirement: iOS Live Activity tokens SHALL be queued when Dart is not yet ready to receive

When ActivityKit delivers a Push-to-Start or per-activity token and the client elects to also deliver the event to Dart, if the Live Activity MethodChannel is missing or Dart has not yet declared readiness, the native side MUST retain the token event in an in-process pending inbox (deduplicated by a stable identity including at least `tokenKind` and `token`, and MUST NOT require `attributesKind`/`activityId` in that identity) and MUST flush pending events to Dart once the channel is available and Dart is listening. Native HTTP registration using cached `wxId` MUST NOT wait for Dart readiness. The client MUST NOT log raw tokens.

当 ActivityKit 吐出 token 且需投递 Dart 时，若 channel/Dart 未就绪，原生 MUST 进程内 inbox 暂存（去重身份至少含 `tokenKind`+`token`，MUST NOT 再依赖 attributesKind/activityId），就绪后 flush；原生 HTTP MUST NOT 等 Dart；MUST NOT 打原始 token。

#### Scenario: Queue then flush

- **WHEN** Push-to-Start token 到达时 Dart 尚未 `startListening`
- **THEN** 原生 MUST 暂存该事件，并在 Dart 可收后 flush，且去重身份 MUST NOT 要求 `attributesKind`

#### Scenario: Success identity without dual slots

- **WHEN** 客户端已对某一 `wxId + deviceKey + tokenKind + token` 身份成功 `live-activity/register`
- **THEN** 相同身份的后续自动上报 MUST 可幂等跳过（MUST NOT 再把 attributesKind/activityId 当作必需身份维）

### Requirement: iOS client SHALL cache wxId for native Live Activity register

On iOS, when the user completes a successful login (or session refresh) that yields a non-zero `wxId`, the client MUST persist that `wxId` in storage readable by native code during background wake (e.g. Keychain with accessibility suitable for post-unlock background execution). On logout or hard session invalidation, the client MUST clear the cached `wxId`. Native Live Activity register MUST read this cache and MUST NOT invent a `wxId`. The client MUST NOT store access/refresh tokens in native solely for Live Activity register.

iOS 上，当用户成功登录（或会话刷新）得到非零 `wxId` 时，客户端 MUST 将 `wxId` 持久化到原生在后台唤醒时可读取的存储（如合适 accessibility 的 Keychain）。登出或硬失效时 MUST 清除缓存 `wxId`。原生 LA register MUST 读该缓存且 MUST NOT 伪造 `wxId`。MUST NOT 仅为 LA register 在原生侧存储 access/refresh token。

#### Scenario: Login writes wxId for native

- **WHEN** 用户登录成功且 JWT（或等价）含非零 `wxId`
- **THEN** 客户端 MUST 将非零 `wxId` 写入原生可读缓存

#### Scenario: Logout clears wxId

- **WHEN** 用户登出或会话硬失效
- **THEN** 客户端 MUST 清除原生可读的缓存 `wxId`
- **AND** 此后原生收到 LA token 时 MUST NOT 再成功完成带旧 `wxId` 的 register

### Requirement: Server twin SHALL accept live-activity register without Bearer using body wxId

The `go_ai_talk` twin for `POST /app/api/push/live-activity/register` MUST NOT require Bearer/JWT interception for a successful upsert. The handler MUST require a non-zero `wxId` in the request body and MUST persist or update the Live Activity token against that `wxId` together with `deviceKey` / `tokenKind` / `token` under the unified (no attributesKind/activityId slot) contract. This Flutter-repo change MUST document the twin contract; implementing the Go gateway/handler lives in the twin repo.

对端 twin MUST 免 Bearer 并按 body.`wxId` 落库；统一契约 MUST NOT 再要求 attributesKind/activityId 分槽。本仓 MUST 文档化契约；Go 实现在 twin 仓。

#### Scenario: Documented unified register

- **WHEN** 客户端按统一 body 上报（无 attributesKind/activityId）
- **THEN** 契约文档 MUST 标明 twin 接受该 body 且不以分槽字段为成功前置条件

### Requirement: Imminent Dynamic Island title SHALL use local event name not push title

When the unified Live Activity’s Dynamic Island is driven by `items.first` with `kind=imminent`, compactLeading (and expanded center title when showing the event name) MUST use the trimmed local catalog `name` resolved by `eventId` from App Group `laEventVisuals` (or equivalent local index). The Island MUST NOT use ContentState/push `title` as the Island display name. If local `name` is empty after trim, compactLeading MUST show only the logo (or existing fallback art). Lock-screen Imminent rows MUST continue to use push `title` (including empty fallbacks such as「事件即将发生」) unchanged. 当 Island 由首条 imminent 驱动时，展示名 MUST 为本地事件名；MUST NOT 用推送 `title`；本地名为空时 compact MUST 仅 logo；锁屏 MUST 仍用推送 `title`。

#### Scenario: Island uses local name while lock screen uses push title

- **WHEN** `items[0].kind=imminent`，推送 `title` 为较长文案，本地 `name` 为「母乳亲喂」，且以 compact Island 与锁屏同时展示
- **THEN** Island compactLeading MUST 显示「母乳亲喂」（旁以 logo），锁屏主标题 MUST 仍为推送 `title`

#### Scenario: Empty local name on Island

- **WHEN** imminent 为首条，本地 `name` 为空，推送 `title` 非空
- **THEN** Island compactLeading MUST 仅 logo，MUST NOT 回退展示该推送 `title`

### Requirement: Imminent Dynamic Island SHALL apply only when the island-selected item is imminent

When the unified Live Activity’s Dynamic Island selected item (first `kind=timing` in `items`, otherwise `items.first`) has `kind=imminent`, Imminent Island rules MUST apply (no time trailing slot; local name / snug rules when those capabilities apply). When a timing item exists anywhere in `items`, Island MUST NOT be driven by an imminent item even if that imminent appears earlier in the array. When no timing exists, Island MAY be driven by `items.first` imminent as the fallback. 当 Island 选中项为 imminent 时 MUST 走 Imminent Island 规则；只要 `items` 中存在 timing，Island MUST NOT 再由更靠前的 imminent 驱动。

#### Scenario: Timing present blocks earlier imminent on Island

- **WHEN** `items[0].kind=imminent` 且后续存在 `kind=timing`
- **THEN** Island MUST 由该 timing 驱动，MUST NOT 由 `items[0]` imminent 驱动

#### Scenario: No timing falls back to first imminent

- **WHEN** `items` 非空且全部为 `kind=imminent`
- **THEN** Island MUST 由 `items.first` 驱动并遵循 Imminent Island 规则
---
---
---
---
---

<!-- migrated-from: predict-list-accuracy-bars -->

### Requirement: Prediction vertical list cards SHALL show a 7-day accuracy bar chart

The smart prediction **vertical list** (non-compact) card chart region MUST replace the lookback line chart with a near-7-calendar-day **accuracy** bar chart for that card’s event root. Bar height MUST encode that day’s accuracy percent (0–100). Days with at least one eligible sample MUST show an integer percent label above the bar. Days with no eligible sample MUST NOT draw a bar and MUST NOT show `0%`. Accuracy MUST use stored `expectStartTime` only: a sample is eligible iff `expectStartTime > 0` and actual start is present; a hit is `|actualStart − expectStartTime| ≤ 1800` seconds; day percent MUST be `round(100 * hits / samples)`. The client MUST NOT replay the predictor to fabricate expect values for unscored rows. Horizontal / waterfall / cast layouts are out of scope for this requirement. 预测竖列表大卡图区 MUST 以近 7 日准确率柱替换折线；柱高与柱顶 % 表示日准确率；无合格样本日 MUST NOT 画柱或标 0%；计分仅认已存 expectStartTime、30 分钟命中、禁止重放；横滑/瀑布/投屏不在本条范围。

#### Scenario: Day with samples shows bar and percent

- **WHEN** the vertical list card has history rows for a calendar day with eligible `expectStartTime` samples
- **THEN** that day shows a bar whose height matches the day’s accuracy percent and a top label with the rounded integer percent

#### Scenario: Day without samples stays empty

- **WHEN** a calendar day in the 7-day window has zero eligible samples
- **THEN** that day slot shows no bar and no percent label

#### Scenario: No replay of expect

- **WHEN** a history row lacks stored `expectStartTime`
- **THEN** that row MUST NOT be counted as an accuracy sample

### Requirement: Tapping an accuracy bar SHALL replace the in-card chart with that day’s prediction summary

When the user taps a day bar that has eligible samples, the client MUST replace the **same card’s chart region** with that day’s prediction summary (预计 vs 实际 per occurrence for that event root). The summary MUST NOT navigate to another route and MUST NOT be a modal/bottom sheet as the primary presentation. Tapping an empty day slot MUST NOT enter summary mode. The chart region MUST provide a leading back control **and** MUST treat a tap on the whole summary region as returning to the 7-day accuracy bars. 点有样本柱 MUST 在同卡图区替换为当日预测小结；MUST NOT 以跳转/弹层为主呈现；空日 MUST NOT 进入小结；MUST 提供返回控件且整区单击 MUST 可回柱图。

#### Scenario: Tap bar opens summary

- **WHEN** 用户点按有合格样本的准确率柱
- **THEN** 同卡图区 MUST 展示该日预测小结

#### Scenario: Back or region tap restores bars

- **WHEN** 用户点返回箭头或单击小结图区任意处
- **THEN** 图区 MUST 恢复近 7 日准确率柱图

### Requirement: Trends center MUST NOT show prediction-accuracy overlays from the superseded change

The trends-center near-N-day **volume** bar chart MUST NOT display per-day prediction accuracy percent labels introduced by `trends-n-day-predict-accuracy`. Volume top labels for the selected day MAY remain. 趋势中心近 N 日量柱 MUST NOT 展示误落地的按日预测准确率顶标。

#### Scenario: Trends volume chart has no accuracy percent

- **WHEN** the user opens trends center and views the near-N-day volume bar chart
- **THEN** bars do not show accuracy percent labels above them

### Requirement: Empty accuracy chart SHALL show labeled sample bars on every such card

When the smart prediction **vertical list** (non-compact) card chart region has **no** eligible accuracy samples for that event root in the near-window (i.e. every day percent would be null under the existing scoring rules), the client MUST choose between sample demonstration and empty placeholder using a **page-level real-sample gate**:

- If **no** vertical-list accuracy card on the current list has any eligible real sample in its near-window, then every such empty card MUST render a **sample** near-N-day accuracy bar chart (MUST NOT only show「暂无预测对照」as the sole prior behavior without sample teaching). Sample day percents MUST intentionally vary high and low. The client MUST show a short centered caption / title segment stating sample/example data (e.g.「预测准确率分布图 · 示例数据」). Sample chart MUST NOT show next-occurrence or last-occurrence copy inside the chart region.
- If **at least one** vertical-list accuracy card on the current list has ≥1 eligible real sample in its near-window, then every **other** card that still has zero eligible samples MUST render an **empty placeholder** in the chart region (centered「暂无预测对照」or equivalent). Those cards MUST NOT show sample bars, MUST NOT offer sample day summary, and MUST NOT mix sample bars with real bars.

When a given card itself has at least one day with a real eligible sample, the client MUST show only the real accuracy chart for that card and MUST NOT mix sample bars with real bars. Sample data MUST NOT be written to history, accuracy aggregates, or push pending.

当预测竖列表对照卡近窗对该根**无**合格准确率样本时：若**当前列表没有任何**对照卡有真样本，则零样本卡 MUST 仍出示例柱（冷启动教学）；若**至少一张**对照卡已有真样本，则其余零样本卡 MUST 改空态占位「暂无预测对照」，MUST NOT 再出示例柱/示例小结。本卡有真样本时 MUST 只出真柱。示例 MUST NOT 写入 history / 汇总 / pending。

#### Scenario: All cards empty still show sample

- **WHEN** every vertical-list accuracy card’s near-window has zero eligible real samples
- **THEN** each such empty card’s chart region shows the sample accuracy UI with sample/example labeling

#### Scenario: One real card gates others to empty placeholder

- **WHEN** at least one vertical-list accuracy card has ≥1 eligible real sample
- **AND** another card on the same list has zero eligible samples
- **THEN** the zero-sample card’s chart region shows empty placeholder copy（如「暂无预测对照」）
- **AND** MUST NOT show sample accuracy bars or sample day summary

#### Scenario: Real samples replace sample UI on that card

- **WHEN** a card later has at least one eligible accuracy sample in the window
- **THEN** that card’s chart region shows only the real accuracy bars
- **AND** MUST NOT continue showing sample bars alongside real bars

### Requirement: Sample accuracy bars SHALL support in-card sample day summary

When the user taps a sample day bar, the client MUST replace the same card’s chart region with a **sample** day summary listing one or more「预计 HH:mm → 实际 HH:mm」rows (with hit/miss styling consistent with real summary), MUST keep an explicit sample/example indication on that summary, and MUST provide a control to return to the sample bars (e.g.「近7日」). The summary MUST NOT navigate to another route as the primary presentation. The sample summary MUST NOT include next-occurrence or last-occurrence fields. Taps in the chart region MUST NOT trigger the card’s add-event / whole-card tap action.

用户点示例日柱时，客户端 MUST 在同卡图区替换为示例当日小结（预计→实际行，准/偏样式与真小结一致），MUST 保留示例标识，MUST 提供返回示例柱图的控件。MUST NOT 以跳转他页为主呈现。示例小结 MUST NOT 含下次/上一次字段。图区点击 MUST NOT 触发整卡加事件。

#### Scenario: Tap sample bar opens sample summary

- **WHEN** the user taps a sample day bar on an empty-state card
- **THEN** the chart region shows a sample predict-vs-actual summary for that day
- **AND** sample/example labeling remains visible
- **AND** a control returns to the sample bars

#### Scenario: Sample summary has no next/last fields

- **WHEN** the sample day summary is visible
- **THEN** it does not show next-prediction countdown or last-occurrence time rows

### Requirement: Vertical list accuracy card chrome SHALL be accuracy-only

On the smart prediction **vertical list** (non-compact) card that shows the accuracy chart region, the client MUST show only the event logo, event name, forecast enable Switch, and the accuracy chart/summary region. The client MUST hide next-occurrence countdown / appointment countdown blocks, relative-time copy, last-occurrence row, expect secondary copy such as「预计约…」, supplement CTAs (补上一次 / 补充下次 / 补充大概多久一次), and the in-progress timing block (elapsed, expect-end line, and Stop). When that event root is actively timing, the vertical-list card MUST still omit the Stop control and other timing chrome and MUST continue to show only the accuracy chart region (plus title row). Horizontal / waterfall / compact card layouts are out of scope for this requirement.

For that accuracy-only chrome, the event name, event logo, and brand accent color (including panel glass tint and accuracy chart title accent) MUST follow the catalog **root** for that card (`row.eventId` / root definition). The client MUST NOT use the winning child’s logo or brand color as the accuracy-only card identity, even when `mergePredict=false` and a soonest-child prediction is present. Sample/empty demonstration `oneShot` gating for the chart pane MUST also use the root’s event type when on this chrome.

预测竖列表（非 compact）且展示准确率图区的卡，客户端 MUST 仅展示事件 logo、事件名、推演 Switch 与准确率图区/小结。MUST 隐藏下次倒计时/预约倒计时、relative 文案、上一次行、「预计约…」类次级文案、补充 CTA，以及计时中整块（已用时、预计结束、停止）。该根正在计时时，竖列表卡 MUST 仍不展示停止条及其它计时 chrome，MUST 继续只展示准确率图区（外加标题行）。横滑/瀑布/compact 不在本需求范围。

该准确率对照 chrome 下，事件名、logo 与品牌 accent（含面板渐变与准确率图标题色）MUST 跟随该卡目录**根**；即使非合并且存在胜出子预测，MUST NOT 用胜出子 logo/品牌色作为对照卡身份。示例柱 `oneShot` 门闩在本 chrome MUST 用根事件类型。

#### Scenario: Hot card shows title and chart only

- **WHEN** a vertical-list prediction card has a prediction and renders the accuracy chart
- **THEN** the card shows logo, name, forecast Switch, and the accuracy chart region
- **AND** it does not show countdown, last-occurrence, relative-time, expect-about copy, or supplement CTAs

#### Scenario: Active timing still has no Stop on vertical accuracy card

- **WHEN** the same event root is actively timing and the vertical-list accuracy card is visible
- **THEN** the card does not show the Stop control or timing elapsed block
- **AND** the accuracy chart region remains available

#### Scenario: Non-merge accuracy chrome uses root logo and accent

- **WHEN** a non-merge root has children and the vertical-list accuracy-only card is shown with a soonest-child prediction
- **THEN** the card title name, logo, and brand accent MUST match the catalog root
- **AND** MUST NOT use the winning child’s logo or brand color for that chrome

### Requirement: Accuracy chart title SHALL name the distribution and mark samples

The accuracy bar chart region MUST show a centered title「预测准确率分布图」whose text color follows the card event accent. When the chart is in sample/empty demonstration mode, the title MUST be「预测准确率分布图 · 示例数据」with both segments using the event accent (MUST NOT rely solely on a separate muted「示例数据」caption as the only label). The title MUST NOT include next-occurrence or last-occurrence copy.

准确率柱图区 MUST 居中标题「预测准确率分布图」，文案色跟随事件 accent。示例空态标题 MUST 为「预测准确率分布图 · 示例数据」，两段均随 accent；MUST NOT 仅靠单独 muted「示例数据」作为唯一标识。标题 MUST NOT 含下次/上一次文案。

#### Scenario: Real chart title

- **WHEN** the accuracy bars show real samples
- **THEN** the centered title is「预测准确率分布图」in the event accent color

#### Scenario: Sample chart title

- **WHEN** the accuracy bars are sample/empty demonstration data
- **THEN** the centered title is「预测准确率分布图 · 示例数据」in the event accent color

### Requirement: Day summary back control SHALL be a leading arrow

When the in-card day summary is visible, the client MUST provide a leading back control that returns to the near-N-day accuracy bars. That control MUST be an arrow/chevron affordance and MUST NOT use the copy「近7日」as the primary back label.

卡内日小结可见时，客户端 MUST 提供返回近 N 日准确率柱的控件；该控件 MUST 为箭头/chevron，MUST NOT 以「近7日」文案作为主返回标签。

#### Scenario: Back from summary

- **WHEN** the user activates the leading back control on the day summary
- **THEN** the chart region returns to the accuracy bars
- **AND** the back control is not labeled「近7日」

### Requirement: Accuracy detail row SHALL combine time and optional quantity with traffic color

Each eligible occurrence row in the day summary MUST render a single line of the form「预计 HH:mm[ · quantity] → 实际 HH:mm[ · quantity]」and MUST NOT show「准」/「偏」labels. The quantity segment MUST use amount+unit when amount expect/actual are available; otherwise when a duration expect/actual is available the quantity segment MUST use duration copy. For one-shot events (`eventType=one`) or when no quantity/duration dimension is available, the client MUST omit the quantity segments entirely. The whole line text color MUST follow a traffic tier from the composite alignment score: green when score ≥ 70, yellow when score ≥ 40 and &lt; 70, red when score &lt; 40. Sample summary rows MUST follow the same shape and coloring rules and MUST NOT write history.

日小结每条合格发生 MUST 单行展示「预计 HH:mm[ · 量] → 实际 HH:mm[ · 量]」，MUST NOT 展示「准/偏」。量段：有用量期望/实际则用量+单位；否则有时长期望/实际则时长文案。一次性（`eventType=one`）或无任何量/时长维时 MUST 省略量段。整行色 MUST 按合成分：≥70 绿、≥40 且 &lt;70 黄、&lt;40 红。示例小结 MUST 同形态同着色，MUST NOT 写 history。

#### Scenario: Amount event detail line

- **WHEN** a summary row has start expect/actual and amount expect/actual
- **THEN** the line includes both times and amount segments in the预计/实际 form
- **AND** the line color matches the composite score tier
- **AND** no「准」or「偏」label is shown

#### Scenario: One-shot omits quantity

- **WHEN** the event is one-shot (`eventType=one`) or has no quantity/duration dimension
- **THEN** the detail line shows only预计/实际 times without ` · ` quantity segments

#### Scenario: Duration fills quantity slot

- **WHEN** amount expect is absent but duration expect and actual duration are available
- **THEN** the quantity segments use duration copy rather than amount

### Requirement: Daily accuracy percent SHALL use weighted time and quantity alignment

For each eligible history occurrence under the card’s event root, the client MUST compute a time alignment score `S_time` in 0–100 from `|actualStart − expectStart|` (full score when difference ≤ 1800 seconds, zero when difference ≥ 7200 seconds, linear between). When a quantity or duration dimension is present, the client MUST compute `S_qty` in 0–100 from relative error `|actual − expect| / max(|expect|, ε)` (full score at 0 error, zero at relative error ≥ 0.5, linear between). The composite score MUST be `0.7 * S_time + 0.3 * S_qty` when both dimensions are present, and MUST be `S_time` alone when quantity/duration is absent (including one-shot). The day’s accuracy percent on the bar chart MUST be the rounded mean of that day’s composite scores. The client MUST NOT score by replaying the predictor to invent missing expect fields. Sample day percents used in empty demonstration MUST remain deliberately varied but MUST NOT be mixed into real aggregates.

对卡事件根下每条合格历史发生，客户端 MUST 由 `|实际开始 − 预计开始|` 得到 0–100 的 `S_time`（≤1800 秒满分，≥7200 秒零分，中间线性）。存在用量或时长维时 MUST 由相对误差得到 `S_qty`（0 误差满分，相对误差≥0.5 零分，中间线性）。两维都有时合成分 MUST 为 `0.7*S_time+0.3*S_qty`；缺量（含一次性）MUST 仅为 `S_time`。柱图日准确率 % MUST 为该日合成分均值四舍五入。MUST NOT 重放预报伪造缺失 expect。示例假 % 可故意起伏，MUST NOT 混入真聚合。

#### Scenario: Time-only day percent

- **WHEN** a day has eligible rows with start expect only (no quantity/duration)
- **THEN** each row’s composite equals its `S_time`
- **AND** the day’s bar percent is the rounded mean of those scores

#### Scenario: Weighted row with amount

- **WHEN** a row has both start and amount dimensions
- **THEN** its composite is `0.7 * S_time + 0.3 * S_qty`
- **AND** that composite contributes to the day’s mean percent and to the row’s traffic color
---

### Requirement: Accuracy chart pane SHALL dismiss summary on tap of the whole region

When the in-card chart region is in day-summary mode, a single tap anywhere on that chart region (including the title row, empty placeholder, and sample/detail lines) MUST clear summary mode and restore the accuracy bars, with the same outcome as tapping the leading back control. Bars-mode taps on empty chrome MUST continue to absorb the event so they do not trigger the card add path. 小结态整块图区单击 MUST 回柱图（等同返回箭头）；柱图空白单击 MUST 仍吸收、不触发加事件。

#### Scenario: Tap summary body returns to bars

- **WHEN** 用户处于某日预测小结且单击小结正文或空态占位
- **THEN** 客户端 MUST 退出小结并重新展示准确率柱图

### Requirement: Vertical list MUST omit appointment root cards

On the smart prediction **vertical list** (`compact=false`), the client MUST NOT render cards for catalog roots where `catalogRootIsAppointment` is true, including roots with no stored nextAt. Appointment CTAs such as「补充下次」MUST remain available on waterfall/compact appointment cards only. 竖列表 MUST NOT 展示预约根卡；「补充下次」MUST 仅保留在瀑布/compact。

#### Scenario: Appointment hidden from list

- **WHEN** 目录存在预约根且用户处于竖列表布局
- **THEN** 该根 MUST NOT 出现在竖列表，且 MUST NOT 展示其准确率或示例柱

#### Scenario: Waterfall still shows appointment

- **WHEN** 同一预约根在瀑布布局下
- **THEN** 卡 MUST 仍可展示（含「补充下次」或 countdown/改约，按既有热态规则）
---
---
---
---

### Requirement: Accuracy chart pane MUST NOT long-press toggle layout

The accuracy chart pane (bars or summary) on the smart prediction vertical list MUST NOT register a long-press that toggles list↔waterfall (grid) layout. Chart short-press behaviors (day summary / return from summary) MUST remain as previously specified. Layout switching MUST remain available from the title-bar control only (for this gesture family).

准确率图区 MUST NOT 长按切布局；点柱小结等短按行为不变；布局仍仅经标题栏切换。

#### Scenario: Long-press bars does not switch layout

- **WHEN** 竖列表准确率柱图上长按且当前为列表布局
- **THEN** 客户端 MUST NOT 因该长按切换到瀑布/紧凑布局

### Requirement: Accuracy day summary SHALL show leaf identity only for non-merge roots

When the user opens an in-card accuracy day summary for a smart-prediction vertical-list card whose catalog root has `mergePredict=false` and has children, each real (non-sample) summary row that corresponds to a history occurrence MUST show that occurrence’s leaf event logo and leaf event name, and the leaf name text color MUST follow that leaf’s brand/accent color. The existing预计 vs 实际 detail MUST remain visible on the row. Sample/example summary rows MAY omit leaf chrome or use documented sample styling.

When the card’s catalog root has `mergePredict=true`, summary rows MUST NOT show leaf logo or leaf event name (merge summary MUST NOT follow leaves). Roots with no children keep text-only预计→实际 rows.

点柱当日小结：非合并有子时每行 MUST 含子 logo 与子名（名色跟子）；合并根 MUST NOT 展示叶子身份。

#### Scenario: Non-merge summary shows two children

- **WHEN** 营养品类非合并根当日有 AD 与 3D 各至少一条合格样本并进入小结
- **THEN** 小结 MUST 分别出现带 AD logo/名与 3D logo/名的行（名色跟各自子色）

#### Scenario: Merge summary has no leaf chrome

- **WHEN** 喂养类合并根当日有多条子历史合格样本并进入小结
- **THEN** 小结行 MUST 展示预计→实际（或等价）且 MUST NOT 展示叶子 logo 或叶子事件名

#### Scenario: Card header still root-branded

- **WHEN** 非合并根准确率对照卡打开小结
- **THEN** 卡头 logo/名/accent MUST 仍跟目录根（本需求仅约束小结行）

### Requirement: Accuracy empty placeholder MUST NOT be interactive sample chrome

When a vertical-list accuracy chart region is in the gated empty-placeholder state (page has real samples elsewhere; this card has none), taps on that chart region MUST NOT open a sample day summary and MUST NOT navigate away. The region MAY absorb taps so they do not trigger the card add-event path, consistent with bars-mode empty chrome absorption.

页级门闩下的空态占位 MUST NOT 进入示例小结；图区点击 MUST NOT 触发加事件（可吸收）。

#### Scenario: Tap empty placeholder stays on card

- **WHEN** the user taps the gated empty accuracy placeholder
- **THEN** the client MUST NOT show sample summary bars-to-summary transition
- **AND** MUST NOT treat the tap as the card’s primary add-event action

### Requirement: Accuracy chart SHALL rebuild from refreshed unified-pool history after pull

When the smart prediction vertical-list accuracy chart is visible and the user successfully completes card-area pull-to-refresh that updates the unified-pool home history (and any subsequent expect fields arriving via the scheduled post-mutation pipeline or WS upsert), the accuracy bars and day summary MUST recompute from that updated in-memory history using the existing eligible-sample rules (`expectStartTime` stored only; no predictor replay). The client MUST NOT keep showing a stale empty/sample/gated-empty chart solely because the widget ignored a history provider update.

下拉成功更新统一池（及随后 expect 对齐写入）后，准确率柱/小结 MUST 按新内存历史重算；MUST NOT 因未监听更新而卡在旧空态。

#### Scenario: Today bar appears after pull brings expect

- **WHEN** 某根今日记录服务端已有 `expectStartTime`，下拉前内存无该字段导致今日无柱
- **AND** 用户下拉成功使统一池带上该 expect（或管线/WS 随后写入）
- **THEN** 该卡准确率图区 MUST 在随后重建中展示含今日合格样本的真柱（若页级门闩适用则按门闩规则）
---

<!-- migrated-from: predict-merge-dimension -->

### Requirement: Client SHALL parse mergePredict from event options

The client MUST decode optional `mergePredict` (camelCase; 0/1 or bool) on catalog/options into `EventDefinition`. Missing or false MUST mean non-merge. True MUST be honored for roots that have children; if a true flag appears on a leaf, the client MUST NOT invent merge-bucket behavior for that leaf alone. 客户端 MUST 解析 `mergePredict`；缺省非合并。

#### Scenario: Default false

- **WHEN** options 项无 `mergePredict`
- **THEN** 该事件 MUST 按非合并语义参与预测键决策

#### Scenario: Merge root true

- **WHEN** 根事件 `mergePredict` 为真且目录存在直接子
- **THEN** 预测分组 MUST 将该根下子历史并入该根桶

### Requirement: Merge root prediction SHALL be root nextAt only

When a root has `mergePredict=true`, the client MUST produce at most one upcoming prediction for that root from merged child history, MUST NOT emit per-child upcoming predictions for those children, and MUST NOT attach amount/duration expect or child identity to that root prediction. 合并根 MUST 仅根级 nextAt；MUST NOT 子分别预测；MUST NOT 挂用量/用时/子身份。

#### Scenario: Feeding-like merge

- **WHEN** 喂养根 mergePredict=true 且子含配方奶/母乳历史
- **THEN** 输出 MUST 至多一条以喂养根为 eventId 的预测，且 MUST NOT 含 expectKind/amount/duration

### Requirement: Non-merge root SHALL predict per child and show soonest on one card

When a root has `mergePredict=false` and has children, the client MUST predict each child separately. The smart prediction page MUST still show one card per such root. On **hot / countdown** surfaces (waterfall, compact, or any card chrome that shows next-occurrence countdown), that card’s countdown / `nextAt` and logo / brand color MUST reflect the child with the earliest `nextAt` (winning child). The card’s primary title string (top-leading event name, and UI copy that reuses that title string such as last-occurrence / countdown captions that embed the title) MUST use the catalog root’s authoritative trimmed `name`, and MUST NOT use the winning child’s name as that title.

On the smart prediction **vertical list accuracy-only chrome** (non-compact card that shows the accuracy chart region and hides countdown / last-occurrence), logo and brand color MUST follow the catalog root instead of the winning child, consistent with root-scoped accuracy samples. Pending sync MUST include all children that have a definite `nextAt`, each with `title` equal to that child’s name and optional `parentEventName` equal to the catalog root’s authoritative name.

非合并 MUST 子分别预测；卡 MUST 一根一卡。热态/倒计时表面：nextAt 与 logo/色 MUST 跟胜出子；左上角主标题 MUST 为根权威名。竖列表准确率对照 chrome：logo/色 MUST 跟目录根（MUST NOT 跟胜出子）。pending MUST 全量子并可选 parentEventName。

#### Scenario: Vitamin-like non-merge card

- **WHEN** 营养品根非合并，AD nextAt 早于 3D，且展示热态/倒计时 chrome（如瀑布流）
- **THEN** 该根预测卡 MUST 展示 AD 的 logo 与品牌色及 AD 的 nextAt，且左上角标题 MUST 为营养品根目录 name（MUST NOT 为「AD」）

#### Scenario: Non-merge vertical accuracy chrome uses root brand

- **WHEN** 同上且竖列表准确率对照 chrome 可见
- **THEN** 该卡 logo 与品牌色 MUST 为营养品根目录，MUST NOT 为 AD
- **AND** 左上角标题 MUST 仍为营养品根目录 name

#### Scenario: Pending all children with parentEventName

- **WHEN** 同上且 AD、3D 均有 nextAt
- **THEN** pending events MUST 含 AD 与 3D 两条，且各条 parentEventName MUST 为营养品根目录 name

### Requirement: Imminent pending SHALL omit expectLeafTitle and allow optional parentEventName

When syncing `PUT .../predict/imminent/pending`, the client MUST set `title` to the prediction event’s catalog name, MUST NOT send `expectLeafTitle`, and MUST send `parentEventName` only when the prediction event has a parent (value = trimmed root catalog name). Root-level predictions MUST omit `parentEventName`. The client MUST NOT send `parentEventId` as a substitute. 客户端 MUST NOT 发 expectLeafTitle；有父时 MUST 传 parentEventName（根权威名）；MUST NOT 用 parentEventId。

#### Scenario: Root merge pending shape

- **WHEN** 合并根预测同步 pending
- **THEN** body 该项 MUST 含根 eventId 与 title，MUST NOT 含 parentEventName，MUST NOT 含 expectLeafTitle

### Requirement: Merge-root active ETA MAY sync without expectEndAt

When an in-progress timing belongs under a `mergePredict=true` root, the client MAY sync an active-eta item with root/leaf/start (and title/historyId as today) and MUST omit a positive `expectEndAt`. When under a non-merge root and duration is confident, the client MAY include a positive `expectEndAt`. The client MUST NOT attach `parentEventName` on active-eta items. 合并根进行中 ETA MUST NOT 要求正结束时间；非合并有把握 MAY 带正 expectEndAt；active-eta MUST NOT 传 parentEventName。

#### Scenario: Merge active without end

- **WHEN** 喂养合并根下母乳计时中并同步 active-eta
- **THEN** 该项 MUST 含 root/leaf/start，MUST NOT 依赖正 expectEndAt 才允许上报，MUST NOT 含 parentEventName

### Requirement: Prediction last occurrence SHALL use history latest-by-event

The client MUST resolve “last occurrence” for prediction cards primarily from the **shared history pool** for the same prediction bucket (when the card has a non-null `prediction`, MUST use only that `prediction.eventId` bucket; when `prediction` is null, MAY use the catalog root). Only when the pool cannot supply a usable last occurrence for that bucket MAY the client fall back to tip / `EventLastAtStore` for the same id. `GET /device/history/api/event/latest-by-event` MUST NOT be the primary display source (post-mutation or background sync MAY still call it, but MUST NOT override a newer pool last for card display). Appointment card last occurrence MUST follow `appointment-event-client` / `appointment-local-cache-silent-refresh` (pool, then appointment-last cache, then silent unbounded filter) and MUST NOT read `appointment_next` as last occurrence.

For non-appointment cards, the「上一次{事件名}」prefix MUST use the catalog authoritative name of the same bucket used for that last occurrence (`prediction.eventName` / lookup by `prediction.eventId` when prediction is present; otherwise the root display name). The client MUST NOT reuse the card’s top-leading root title string as that prefix when the prediction bucket is a child. Tapping the last-occurrence row on a non-appointment card MUST open the latest real history record in that same bucket (MUST NOT open a sibling child’s record solely because it is newer under the root).

预测卡上一次 MUST 优先统一历史池同桶；池无 MAY tip；MUST NOT 以 latest-by-event 为展示主源；有 prediction 时 MUST 与 `prediction.eventId` 同桶且 MUST NOT 回退根/全窗子；无 prediction 时 MAY 用根；非预约「上一次{名}」与点按编辑 MUST 同桶。

#### Scenario: Pool drives card last line

- **WHEN** 统一历史池含某非预约 eventId 的最近真发生
- **THEN** 对应预测卡「上一次」MUST 使用该时刻（在同桶规则下该卡 lookup id 命中该项时）

#### Scenario: Appointment root last not from nextAt

- **WHEN** 预约根在 history / 预约 last 缓存中有记录
- **THEN** 预约卡「上一次发生」MUST 使用该根历史/缓存发生时刻，MUST NOT 使用 appointment nextAt

#### Scenario: Non-merge winning child last stays in child bucket

- **WHEN** 非合并根卡胜出子为 AD（`prediction.eventId=AD`），兄弟 3D 的最近发生晚于 AD，且池内在根或 3D 上更新
- **THEN** 该卡展示 lastAt MUST 仍为 AD 桶的最近发生（或 AD 桶无数据则为空/ tip），MUST NOT 展示 3D/根聚合的更新时刻；「上一次」前缀 MUST 为 AD 名（MUST NOT 为营养品根名）；点按 MUST 打开 AD 桶最新真记录

#### Scenario: No prediction falls back to root last

- **WHEN** 某根预测卡 `prediction == null` 且根在统一池有最近发生
- **THEN** 展示 lastAt MUST 可使用该根 id；「上一次」前缀 MUST 为根名

### Requirement: Merge-root accuracy day summary MUST NOT attribute rows to child leaves

When rendering the vertical-list accuracy day summary for a root with `mergePredict=true`, the client MUST treat summary rows as root-scoped对照 and MUST NOT label those rows with child event logo or child event name, even when underlying history records use child `eventId`s. Non-merge roots remain governed by `predict-list-accuracy-bars` leaf-identity summary rules.

合并根准确率当日小结 MUST NOT 用子 logo/名标注行；底层历史即使挂在叶子亦同。

#### Scenario: Merge feeding summary anonymous leaves

- **WHEN** 合并喂养根小结列出多条预计→实际
- **THEN** 各行 MUST NOT 出现配方奶/母乳等子事件名或子 logo
---

<!-- migrated-from: predict-missed-cycle-reanchor -->

### Requirement: Live affinity prediction SHALL chase overdue nextAt via predicted tip and re-affinity

For **live** non-appointment affinity prediction（smart prediction cards, next-3-hours, home-widget, feeding next-prompt consumers）, after the client computes a candidate `nextAt` from the normal true-`lastAt` + interval path（including existing TOD density guard / autoSkip）, when `now − nextAt > 2 hours`, the client MUST run a missed-cycle chase of at most **3** steps. Each step MUST: (1) set tip to the current predicted `nextAt`（virtual tip, MUST NOT write into feeding history）; (2) **recollect** affinity-weighted interval samples using that tip as the time-of-day affinity anchor（MUST NOT reuse the interval computed solely against the true last occurrence）; (3) set `nextAt = tip + interval`. Appointment roots MUST NOT use this chase.

live 非预约：候选 nextAt 若过期超过 2 小时，MUST 最多 3 步以预测点为 tip **重算亲和**再推；MUST NOT 复用真 lastAt 间隔硬加；MUST NOT 写入历史；预约 MUST NOT 追赶。

#### Scenario: 过期超过 2h 追赶一步

- **WHEN** live 非预约预测得出 nextAt₀，且 now − nextAt₀ > 2h
- **AND** 以 nextAt₀ 为 tip 重采亲和样本 ≥ 2
- **THEN** 客户端 MUST 得到 nextAt₁ = nextAt₀ + interval'（interval' 相对 nextAt₀ 重算）
- **AND** MUST NOT 使用仅相对真 lastAt 算出的原 interval 作为该步加法

#### Scenario: 满 3 步仍过期则无预测

- **WHEN** 连续追赶 3 步后仍有 now − nextAt > 2h
- **THEN** 该根 live 预测 MUST 视为无 nextAt（不可预测）

#### Scenario: 重采亲和失败则无预测

- **WHEN** 追赶任一步以预测 tip 重采后亲和有效样本不足 2
- **THEN** 该根 live 预测 MUST 视为无 nextAt

#### Scenario: 展示 lastAt 仍为真发生

- **WHEN** 漏记追赶改写或清空了 nextAt
- **THEN** UI 展示的上一次发生时刻 MUST 仍来自真喂养记录 tip（或既有真 last 缓存规则）
- **AND** MUST NOT 把虚拟预测 tip 当作已记录的 lastAt

### Requirement: Missed-cycle chase SHALL retain rolled tips on the live prediction result

When live missed-cycle chase rewrites `nextAt`, the client MUST attach an ordered list of the virtual tips rolled through（each tip that was used as the additive/affinity base for a chase step before the final displayed `nextAt`）on the live prediction result（e.g. `missedTips`). The list MUST contain at most **3** instants, MUST NOT include the final displayed `nextAt`, and MUST NOT be written into feeding history. When chase does not run, or chase fails and yields no `nextAt`, the client MUST treat the tip list as empty / absent for display consumers. Expect-anchor-chain paths with chase disabled MUST NOT invent missed tips.

漏记追赶改写 nextAt 时，MUST 在 live 预测结果上保留有序滚过 tip（最多 3、不含终显 nextAt、不写历史）；未追赶或追赶失败无 nextAt 时 tip 列表对展示视为空；锚点链 MUST NOT 伪造 tip。

#### Scenario: 追赶一步保留原候选 tip

- **WHEN** live 追赶以 nextAt₀ 为 tip 成功得到终显 nextAt₁
- **THEN** 该预测结果的 tip 列表 MUST 含 nextAt₀
- **AND** MUST NOT 把 nextAt₁ 列入 tip 列表

#### Scenario: 多步保留全部滚过 tip

- **WHEN** live 追赶连续两步后得到终显 nextAt₂
- **THEN** tip 列表 MUST 按时间序含 nextAt₀ 与 nextAt₁
- **AND** MUST NOT 含 nextAt₂

#### Scenario: 未追赶无 tip

- **WHEN** 候选 nextAt 未满足 now − nextAt > 2h，未进入追赶
- **THEN** tip 列表 MUST 为空（或不存在）

### Requirement: Missed-cycle chase SHALL apply uniformly to live surfaces and NOT to expect-anchor chain

Smart prediction, next-3-hours timeline, and home-widget prediction MUST use the same live chase result for a given root. The history expect-anchor chain（`buildHistoryExpectAnchorPatches` / post-mutation expect-batch）MUST NOT enable missed-cycle chase when stamping expect* for existing rows（including after mid-list insert recalculation）.

智能预测、3h、Widget MUST 同 live 追赶结果；expect 锚点链（含中间插入重算）MUST NOT 启用漏记追赶。

#### Scenario: Widget 与页内一致

- **WHEN** 同一根在预测页 live 追赶后 nextAt 被改写
- **THEN** 桌面 Widget / 应用内 Widget 预览 MUST 使用同一追赶后的 nextAt（或同为无预测）

#### Scenario: 锚点链不追赶

- **WHEN** 静默管线为历史行计算 expect 补丁
- **THEN** 客户端 MUST NOT 对墙钟 now 做漏记 2h/3 步追赶
- **AND** MUST 仍以 prior 真发生序列为 tip 按既有锚点链打 expect（过期仍可打戳，按既有 fromPrediction 语义）

### Requirement: Absent live nextAt SHALL omit prediction chrome and expect stamps on live record

When live chase yields no `nextAt` for a root, the feeding-page next-prediction glass card MUST NOT be shown for that prompt, and live record/add paths MUST NOT attach `expectStartTime` / related expect* from that missing prediction（so accuracy is not polluted by a chased-or-abandoned forecast）. The 30-minute A/B/C prompt states MUST be evaluated only against a final displayed `nextAt` when one exists.

无 live nextAt 时喂养下一次卡 MUST NOT 展示；活记事 MUST NOT 打 expect*；A/B/C MUST 仅基于终显 nextAt。

#### Scenario: 无 nextAt 无下一次卡

- **WHEN** 某根 live 预测无 nextAt
- **THEN** 喂养页 MUST NOT 展示该根的下一次预测玻璃卡

#### Scenario: 无 nextAt 不打 expect

- **WHEN** 用户在无 live nextAt 上下文记录喂养
- **THEN** 请求 MUST NOT 携带由该缺失预测推导的 expectStartTime（等 expect*）
---

<!-- migrated-from: predict-post-mutation-scheduler -->

### Requirement: History mutations SHALL schedule a unified silent post-mutation pipeline

After a successful feeding-history **add**, **update** (including timing stop), or equivalent local+server mutation that changes the history list used for prediction, the client MUST enqueue a unified silent post-mutation scheduler and MUST return control to the CRUD UX without awaiting that pipeline’s network work. The scheduler MUST, in order within a run: (1) recompute expect* via the same-bucket previous-tip anchor chain and submit expect-batch when patches exist; (2) refresh latest-by-event when that sync is part of the product path; (3) ensure local predictions are recomputed for downstream consumers; (4) sync predict imminent pending; (5) sync active timing ETA. The client MUST NOT stamp expect* from the live tip cache on the CRUD request body as a substitute for this pipeline. Appointment roots MAY skip interval expect-batch while still participating in later pending/ETA steps as today’s product rules require.

喂养历史 add/update（含停表）等成功突变后，客户端 MUST 入队统一静默调度器，且 MUST NOT 在 CRUD 热路径 await 其网络工作。单轮顺序 MUST 为：锚点链 expect + expect-batch → latest-by-event（若适用）→ 本地预测重算 → imminent pending → active ETA。MUST NOT 用 live tip 在 CRUD body 打戳代替本管线。预约根 MAY 跳过 interval expect-batch，pending/ETA 仍按既有规则。

#### Scenario: Add returns before expect-batch completes

- **WHEN** 用户成功 add 一条历史
- **THEN** UI/CRUD 完成路径 MUST NOT 阻塞等待 expect-batch 或 pending/ETA HTTP
- **AND** 调度器 MUST 被调度执行

#### Scenario: Pipeline order puts expect before pending

- **WHEN** 调度器执行一轮完整管线
- **THEN** expect 锚点链与 expect-batch（若有补丁）MUST 先于 imminent pending 与 active ETA 同步

### Requirement: Post-mutation scheduler SHALL coalesce concurrent mutations

The scheduler MUST be single-flight: while a run is in flight, additional mutation triggers MUST set a dirty flag and MUST NOT start a parallel expect-chain computation. When a run finishes, if dirty is set and the expect-batch path is not circuit-broken, the scheduler MUST run again against a fresh local snapshot. The scheduler MUST maintain an epoch (or equivalent generation): results computed or HTTP responses received under a stale epoch MUST NOT be applied. Self-echo WebSocket updates caused by expect-batch MUST be fingerprint-skipped for dirty purposes (same fingerprint MUST NOT re-dirty the scheduler) while the client MUST still upsert the WS payload into local history so expect* become visible; they MUST NOT create an unbounded dirty loop.

调度器 MUST single-flight；in-flight 期间新突变 MUST 仅置脏，MUST NOT 并行开第二趟锚点链。一轮结束后若脏且 expect-batch 未熔断，MUST 用新快照再跑。MUST 有 epoch：过期世代的计算结果或 HTTP 回包 MUST NOT 应用。expect-batch 引起的 WS 自回声 MUST 按指纹跳过置脏，但仍 MUST upsert 进本地历史以使 expect* 可见；MUST NOT 形成无界 dirty 环。

#### Scenario: Add during recompute marks dirty and reruns

- **WHEN** 调度器正在根据快照 S0 重算 expect 链时用户又成功 add 一条
- **THEN** 当前跑 MUST NOT 与另一趟并行重算
- **AND** 本轮结束后 MUST 再跑至少一轮以包含新记录

#### Scenario: Stale expect-batch response is discarded

- **WHEN** 一轮 expect-batch 返回时 epoch 已因更新的突变而前进
- **THEN** 客户端 MUST NOT 将该过期响应视为最终权威写回
- **AND** MUST 依赖后续脏轮重算与提交

### Requirement: Silent pipeline SHALL persist a string resume cursor for kill recovery

Before a silent post-mutation pipeline run begins its expect-chain work, the client MUST persist a resume cursor equal to the starting history row’s `HistoryRecord.id` as a **string** (the same value already held in memory for server-backed rows). The client MUST NOT persist optimistic ids that match the local pending prefix (e.g. `pending:`). After a pipeline run completes successfully (including a successful no-op when there are no expect patches), the client MUST clear that persisted cursor. The client MUST compare the stored cursor to list rows by string equality with `HistoryRecord.id` and MUST NOT require an integer round-trip for prefs storage.

静默管线在开始锚点链工作前，客户端 MUST 将本趟起点行的 `HistoryRecord.id` 以**字符串**持久化为 resume 游标（与内存中服务端落库行 id 同形）。MUST NOT 持久化 `pending:` 等乐观 id。管线成功结束（含无 patch 的成功空跑）后 MUST 清空游标。对照 MUST 用与 `HistoryRecord.id` 的字符串相等；prefs 存取 MUST NOT 强制先转 int 再转回。

#### Scenario: Cursor written before chain work and cleared after success

- **WHEN** 调度器开始对本趟起点行做静默锚点链
- **THEN** 持久化层 MUST 已保存该行非 pending 的 `HistoryRecord.id` 字符串
- **WHEN** 该趟管线成功结束
- **THEN** 该 resume 游标 MUST 被清空

#### Scenario: Pending optimistic id is not stored as resume cursor

- **WHEN** 本地行 id 仍为 `pending:…` 且尚未替换为服务端 id
- **THEN** 客户端 MUST NOT 将该 pending id 写入 resume 游标

### Requirement: Feeding page SHALL resume silent pipeline from persisted cursor after list load

When the user enters the feeding (home history) surface and the history list data for that surface has finished loading, if a resume cursor is still persisted, the client MUST locate the matching row in the current home∪range snapshot by string `HistoryRecord.id` equality and MUST enqueue the same silent post-mutation scheduler starting from that row’s chain context. If no matching row exists in the snapshot, the client MUST clear the stale cursor and MUST NOT start a blind full-library silent run solely because of that cursor.

用户进入喂养页且该页历史列表数据加载完成后，若仍有 resume 游标，客户端 MUST 在当前 home∪range 快照中按 `HistoryRecord.id` 字符串相等定位，并 MUST 从该行链上下文入队同一静默调度器。若快照中无匹配行，MUST 清空陈旧游标，且 MUST NOT 仅因游标存在而盲跑全库。

#### Scenario: Kill before HTTP then re-enter feeding page

- **WHEN** 静默管线已写入 resume 游标但尚未完成（含进程在首个 expect-batch 前被杀）
- **AND** 用户再次进入喂养页且列表已加载
- **THEN** 客户端 MUST 用该游标定位行并再调度静默管线
- **AND** 续跑成功结束后 MUST 清空游标

#### Scenario: Stale cursor with missing row is cleared

- **WHEN** prefs 中有 resume 游标但加载后的快照中无相同 `HistoryRecord.id`
- **THEN** 客户端 MUST 清空该游标
- **AND** MUST NOT 仅因此启动全量静默重算
---

### Requirement: Post-mutation schedule MUST capture a durable provider container

When enqueueing the silent post-mutation pipeline from a `WidgetRef` / `BuildContext` (including a history edit sheet that will close immediately after schedule), the client MUST resolve and retain a durable `ProviderContainer` (or equivalent root `Ref` that outlives the ephemeral widget) **synchronously at schedule time**, and MUST run the deferred pump and subsequent expect / latest-by-event / imminent pending / active-ETA steps against that durable handle. The client MUST NOT rely on a disposed sheet `WidgetRef` for the deferred pump. Returning control to CRUD without awaiting network work SHALL remain.

从即将关闭的编辑 sheet 等 ephemeral UI 入队时，客户端 **必须** 在 schedule 当拍同步解析并持有可跨 dispose 的 `ProviderContainer`（或等价根 Ref），延迟泵与后续 expect / pending / ETA **必须** 使用该句柄；**不得** 依赖已 dispose 的 sheet `WidgetRef`；CRUD 热路径仍 MUST NOT await 网络。

#### Scenario: Delete active timing then close sheet still syncs

- **WHEN** 用户在历史编辑 sheet 成功删除一条进行中计时记录，客户端已 `schedulePredictPostHistoryMutation` 并随即关闭 sheet
- **THEN** 静默管线 MUST 仍跑完并进入 imminent pending 与 active-ETA 同步（在登录且非熔断前提下）
- **AND** MUST NOT 因 sheet `WidgetRef` 已 dispose 而整段跳过

#### Scenario: Save edit then close sheet still schedules durably

- **WHEN** 用户在历史编辑 sheet 成功保存修改并 schedule 后立即关闭 sheet
- **THEN** 延迟泵 MUST 使用入队时捕获的容器（或等价耐久句柄），MUST NOT 依赖已卸载的 sheet ref
---
---
---

### Requirement: Expect-anchor chain SHALL disable missed-cycle chase

When the silent post-mutation pipeline builds expect patches via the same-bucket previous-tip anchor chain（including after inserting a history row in the middle and recomputing subsequent stamps）, the client MUST invoke interval prediction with missed-cycle chase **disabled**. The chain MUST continue to use only prior real occurrences as tip and MAY still stamp overdue expect* per existing `HistoryExpectStamp.fromPrediction` rules.

锚点链 expect 重算（含中间插入）MUST 关闭漏记追赶；tip MUST 仅为 prior 真发生；过期 expect 打戳按既有语义。

#### Scenario: 中间插入不跑 2h 追赶

- **WHEN** 用户在历史中部插入一条记录并触发静默 expect 重算
- **THEN** 后续行的 predictNext MUST NOT 相对墙钟 now 做漏记 2h/3 步追赶

### Requirement: Predict post-mutation pipeline MAY be scheduled from prediction pull refresh

In addition to scheduling after history CRUD mutations, the client MAY and, when required by `smart-prediction-page` pull-refresh accuracy alignment, MUST enqueue `schedulePredictPostHistoryMutation` (or equivalent) after a successful prediction-page rolling-history pull refresh. The pipeline MUST retain existing single-flight, dirty/epoch, expect-batch circuit-breaker, and resume-cursor behavior. The pull-refresh caller MUST NOT treat a full successful expect-batch round-trip as a precondition for completing the RefreshIndicator.

预测页下拉成功后 MUST 可按页需求入队既有静默管线；single-flight/熔断/resume 不变；下拉指示器 MUST NOT 以整趟 batch 成功为结束条件。

#### Scenario: Pull enqueue does not block indicator on batch

- **WHEN** 预测下拉成功并调度静默管线
- **THEN** RefreshIndicator 可在入队（及滚动历史 await）后结束
- **AND** expect-batch MAY 在后台继续
---

<!-- migrated-from: predict-pro-idea-client -->

### Requirement: Client SHALL load submit and like predict Pro ideas via device APIs

The Flutter client SHALL provide a repository that calls Go App endpoints under `/device/app/api/predict-pro-ideas/` for `list`, `submit`, `like`, and `unlike` (or documented equivalents) under the logged-in session. List items MUST map at least `id`, `text`, `babyName`, `likeCount`, `likedByMe`, and `isMine`. Automatic list loads MUST use single-flight. After successful submit or like/unlike, the in-wall idea state MUST refresh or update accordingly. 客户端 **必须** 经 App API 拉列表、提交与点赞。

#### Scenario: Load on Pro wall

- **WHEN** 用户打开两档墙并展示 Pro 档
- **THEN** 客户端 MUST 发起（或复用 in-flight）list 请求

#### Scenario: Submit refreshes wall

- **WHEN** 用户在作曲 Sheet 发送成功
- **THEN** 客户端 MUST 关闭 Sheet 并刷新墙内想法展示

### Requirement: Pro ideas empty state SHALL bottom-align a heartbeat circular CTA

When the ideas list is empty (including after a successful empty load), the Pro card MUST show an empty-state layout with a circular「我有想法」control that uses a continuous heartbeat scale animation, bottom-aligned within the card content area (MUST NOT sit stacked immediately under the title when spare vertical space exists). Below the circle the client MUST show the small helper「具备什么功能，你愿意付费开通」。空态 **必须** 底对齐心跳圆钮并挂付费意愿小字。

#### Scenario: Empty bottom dock

- **WHEN** list 为空且 Pro 档可见
- **THEN** UI MUST 在卡内底部展示圆形「我有想法」与指定小字
- **AND** 圆钮 MUST 呈心跳缩放动画

### Requirement: Pro ideas non-empty state SHALL show copy cards likes and more-ideas CTA

When the ideas list is non-empty, the Pro card MUST show：title「可能扩展包含以下能力」；small line「热度越高越可能被收纳进Pro功能中」；then idea rows ordered as returned by the server (newest-first). The client MUST NOT show the former adoption-incentive line「被采纳的意见提供者后续可联系管理者，获取免费开通Pro版1个月的资格」. Each row MUST be a single compact list row：a list bullet marker, then the idea `text`, with a fire-style like control and `likeCount` on the trailing side, vertically centered with the text block. The client MUST NOT show author label「{babyName}的家长」and MUST NOT use the former indented rectangular body chrome as the primary row layout. Tapping like MUST toggle like/unlike. Below the list the client MUST show button「我有更多想法」and the same付费意愿小字. 有想法时 **必须** 紧凑 bullet 行 + 火赞；**不得** 展示采纳资格文案与家长昵称。

#### Scenario: Header without adoption incentive

- **WHEN** list 含至少一条
- **THEN** UI MUST 展示标题与「热度越高…」小字
- **AND** MUST NOT 展示「被采纳…1个月的资格」文案

#### Scenario: Compact bullet row anatomy

- **WHEN** list 含至少一条
- **THEN** 每条 MUST 为列表 bullet + 想法正文 + 右侧火标热度（与正文块纵向居中）
- **AND** MUST NOT 展示「{宝宝名}的家长」
- **AND** MUST NOT 以缩进矩形正文作为主布局

#### Scenario: Like toggle

- **WHEN** 用户点某条火标
- **THEN** 客户端 MUST 调用 like 或 unlike 并更新该条热度/已赞态

### Requirement: Client SHALL highlight the current user’s own ideas

When `isMine` is true, the idea row MUST use a distinct **full-row** accent/highlight color treatment（bullet and idea text at minimum; like affordance MAY share accent）so the user can locate their own ideas at a glance. When `isMine` is false, the row MUST use the default non-highlight treatment. 本人想法 **必须** 整行 accent 高亮。

#### Scenario: Own idea full-row accent

- **WHEN** 某条 `isMine==true`
- **THEN** 该条 UI MUST 以整行 accent 高亮呈现（相对其他条目可分辨）
- **AND** MUST NOT 仅依赖已删除的家长昵称行来表达本人身份

### Requirement: Compose UI SHALL be a new bottom glass sheet that lifts as a whole with the keyboard

Tapping「我有想法」or「我有更多想法」MUST open a **new** modal bottom sheet (glass-styled) for composing an idea; the client MUST NOT replace the tier-wall dialog structure with an in-wall text dock as the primary compose surface. The sheet MUST dock to the bottom by default. When the keyboard is visible, the client MUST lift the **entire sheet** with `viewInsets` (or equivalent), and MUST NOT only pad the TextField while leaving the sheet shell unmoved. The sheet State MUST own and dispose `TextEditingController` (and FocusNode if any). Empty send MUST be disabled or rejected. 作曲 **必须** 为新建底浮玻璃 Sheet；键盘 **必须** 顶整张 Sheet。

#### Scenario: Open sheet from empty CTA

- **WHEN** 用户点空态「我有想法」
- **THEN** 客户端 MUST 打开新建 Sheet 且两档墙仍可在返回后可见

#### Scenario: Keyboard lifts whole sheet

- **WHEN** Sheet 已打开且键盘弹出
- **THEN** Sheet 整体 MUST 上移（非整窗内仅 TextField 单独上移）

### Requirement: Pro wall markdown and idea list copy SHALL track panel-glass text atoms

Catalog markdown and idea-list titles, helper lines, and default idea body text inside the Pro tier card SHALL use `AppColor.textOnPanelGlass` and/or `AppColor.textOnPanelGlassMuted` (and heading accents MAY use the tier accent). The markdown renderer configuration MUST apply those colors to commonly used nodes (at least paragraph, headings, list, strong/emphasis, link, and code) so night-sky panel glass remains readable. Pro 墙 MD 与想法列表默认文案 **必须** 跟 `textOnPanelGlass`/`Muted`；Markdown 常用节点 **必须** 配色，夜空下可读。

#### Scenario: 夜空下 MD 正文可读

- **WHEN** 夜空主题下 Pro 卡展示服务端返回的 markdown 正文
- **THEN** 段落等默认正文色 MUST 来自 `textOnPanelGlassMuted` 或 `textOnPanelGlass`
- **AND** MUST NOT 依赖包默认深色字导致暗底不可读

#### Scenario: 夜空下想法列表可读

- **WHEN** 夜空主题下想法列表非空
- **THEN** 标题与非本人默认正文 MUST 来自 panelGlass 文本原子
- **AND** 本人高亮 MUST 保持可辨且与玻璃底对比可读（不得以不可读深 accent 字糊在暗玻璃上）

### Requirement: Pro wall internal CTA fills and labels SHALL use theme atoms

Empty-state circular CTA,「我有更多想法」outlined/solid controls, and other in-card action chrome SHALL derive fill/border/label colors from `AppColor` / tier accent blends—not fixed Material light defaults. Labels on any solid filled control inside the card MUST use `AppColor.onFill(context, fill)`. Pro 卡内 CTA 底/边/字 **必须** 经主题原子；实心底标签 MUST 用 `onFill`。

#### Scenario: 夜空下「我有更多想法」可读

- **WHEN** 夜空主题下展示「我有更多想法」
- **THEN** 按钮前景 MUST 为 panelGlass 可读字色或相对实心底的 `onFill`
- **AND** 背景/描边 MUST NOT 呈现与暗壳冲突的默认浅底导致字不清

### Requirement: Client SHALL delete own predict Pro ideas via App delete API

The Flutter client SHALL call `POST /device/app/api/predict-pro-ideas/delete` with `{ "id": <ideaId> }` under the logged-in session when the user confirms deleting their own idea. On success the in-wall list MUST remove that idea (or refresh so it no longer appears). On failure the client MUST surface an error and MUST NOT claim the idea was deleted. 客户端 **必须** 经 App delete 删除本人想法，成功后更新墙内列表。

#### Scenario: Successful author delete

- **WHEN** 用户确认删除一条 `isMine==true` 的想法且服务端成功
- **THEN** 客户端 MUST 调用 delete API
- **AND** 墙内列表 MUST 不再展示该 `id`

#### Scenario: Delete failure

- **WHEN** delete API 失败
- **THEN** 客户端 MUST 提示错误且该想法 MUST 仍留在列表（除非随后 refresh 证明已删）

### Requirement: Own idea long-press SHALL open a delete action sheet then confirm

When the user long-presses an idea row with `isMine==true`, the client MUST open a glass action sheet (or equivalent bottom sheet) that offers a delete action. Choosing delete MUST then show a glass confirm dialog before calling the delete API. Rows with `isMine==false` MUST NOT open this author-delete sheet solely from long-press. 本人想法长按 **必须** 出删除 Sheet 并经确认；非本人长按 **不得** 因此打开作者删除 Sheet。

#### Scenario: Long-press own idea

- **WHEN** 用户长按 `isMine==true` 的想法行
- **THEN** 客户端 MUST 展示含删除的动作 Sheet

#### Scenario: Confirm then delete

- **WHEN** 用户在动作 Sheet 选择删除并在确认框确认
- **THEN** 客户端 MUST 发起 delete API

#### Scenario: Long-press others idea

- **WHEN** 用户长按 `isMine==false` 的想法行
- **THEN** 客户端 MUST NOT 打开作者删除动作 Sheet

### Requirement: Pro idea submit like unlike and delete MUST report client-usage after success

After a successful Pro-idea `submit`, `like`, `unlike`, or author `delete` API call, the client MUST fire-and-forget a client-usage report via the existing reporter with a stable `featureId` dedicated to that action (`predict_pro_idea_submit`, `predict_pro_idea_like`, `predict_pro_idea_unlike`, `predict_pro_idea_delete` or documented equivalents) and a Chinese `description` that MUST NOT contain `|`. The report MUST NOT block the UX; failures MUST be silent. Failed API calls MUST NOT emit the corresponding success usage event. Unauthenticated sessions MUST NOT report. Pro 想法提交/赞/取消赞/删除在 **API 成功后** MUST 各报一条 client-usage；失败 MUST NOT 冒充成功事件。

#### Scenario: Submit success reports

- **WHEN** 用户提交想法且 API 成功
- **THEN** 客户端 MUST 异步上报 `predict_pro_idea_submit`（或等价稳定 id）

#### Scenario: Like and unlike success report separately

- **WHEN** 用户点赞成功
- **THEN** MUST 上报 like 事件
- **WHEN** 用户取消赞成功
- **THEN** MUST 上报 unlike 事件（与 like 不同 featureId）

#### Scenario: Delete success reports

- **WHEN** 作者删除想法且 API 成功
- **THEN** 客户端 MUST 异步上报 `predict_pro_idea_delete`（或等价）
---

<!-- migrated-from: predict-swipe-guide-ucg-gate -->

### Requirement: Auth swipe guide card SHALL mount only when UCG home pager is enabled

When the user is in Auth cold state on the smart prediction page (not logged in, or logged in but unbound), the client SHALL show the swipe guide card if and only if `kUcgHomePagerEnabled` is true. When `kUcgHomePagerEnabled` is false, the client MUST NOT mount the swipe guide card. In Auth cold state, care-alert and next-three-hours panels MUST remain hidden regardless of the UCG pager flag. Soft login/bind gates and the virtual-events banner (when demo skeleton applies) MUST continue per existing rules. Auth 冷态滑动引导大卡 **必须** 仅在 `kUcgHomePagerEnabled` 为 true 时挂载；为 false 时 **必须 NOT** 展示该卡；冷态下留意与接下来3小时仍隐藏。

#### Scenario: UCG 主壳关闭时不展示引导卡

- **WHEN** 用户未登录或未绑定且打开预测页
- **AND** `kUcgHomePagerEnabled` 为 false
- **THEN** UI MUST NOT 展示滑动引导大卡
- **AND** MUST NOT 展示「左滑进广场」相关文案或左箭头
- **AND** 留意与接下来3小时 MUST 仍不展示（冷态规则）

#### Scenario: UCG 主壳开启时展示双指引大卡

- **WHEN** 用户未登录或未绑定且打开预测页
- **AND** `kUcgHomePagerEnabled` 为 true
- **THEN** 页面 MUST 展示滑动引导大卡
- **AND** 文案 MUST 包含「左滑进广场 · 右滑去喂养」
- **AND** UI MUST 展示左、右箭头及既有教学弹框行为

#### Scenario: 关闭 UCG 时冷态仍可有虚拟举例横幅

- **WHEN** `kUcgHomePagerEnabled` 为 false 且 Auth 冷态使用 demo 骨架
- **THEN** 「虚拟事件举例」横幅 MAY 仍按既有骨架规则展示
- **AND** MUST NOT 因此强制恢复滑动引导大卡
---

<!-- migrated-from: predict-timing-live-activity -->

### Requirement: iOS client SHALL present Timing Live Activity separately and only from push

For in-progress timing on iOS, content MUST appear as `kind=timing` rows inside the unified `BabyLiveActivityAttributes` Live Activity defined by `unified-live-activity`, and MUST NOT use a separate `PredictTimingAttributes` ActivityConfiguration or per-historyId multi-slot Live Activities on the product path. When a timing item is rendered on the lock screen, the row MUST reuse the existing Timing row chrome: leading event logo from local `eventId` visuals, primary title equal to `eventName` without a「计时中」suffix (empty MUST fall back to a short label such as「事件」), optional subtitle「预计 HH:mm 结束」when `expectEndAt` is positive, and trailing system-driven elapsed timer from `startTime` via `Text(timerInterval:)` with `countsDown: false` (finite ~99h bound; seconds allowed). Push MUST NOT be required to carry logo/color. The product path MUST NOT locally `Activity.request` Timing; start/update/end MUST wait for twin unified Refresh. Multiple open timings MUST appear as multiple rows in one activity, not multiple activities.

iOS 进行中计时 MUST 作为统一 LA 的 `kind=timing` 行展示，MUST NOT 再使用独立 Timing Attributes 或多槽 Activity。锁屏行 MUST 复用既有 Timing 行样式（事件名、可选预计结束副行、右侧已计时）。MUST NOT 本地 request；多条进行中 MUST 同屏多行而非多条 Activity。

#### Scenario: Timing as list row

- **WHEN** 统一 ContentState `items` 含 `kind=timing` 且事件名为「睡眠」、有正 `startTime`
- **THEN** 锁屏 MUST 在列表中渲染该行：标题「睡眠」、右侧系统已计时，MUST NOT 拉起独立 Timing Activity

#### Scenario: Expect end subtitle preserved

- **WHEN** timing 项含有效正 `expectEndAt`（例如本地 14:30）
- **THEN** 该行标题下 MUST 仍展示「预计 14:30 结束」（无「约」、无超时后缀）

#### Scenario: No multi-slot activities

- **WHEN** 同时存在两条未闭合计时
- **THEN** 客户端 MUST 在同一统一 LA 的 `items` 中展示两行，MUST NOT 为每个 historyId 再请求/解码独立 Timing Live Activity

### Requirement: Timing tap SHALL open the app

Tapping a Timing Live Activity MUST open the app. The client MUST NOT be required to end the Timing Live Activity on tap alone; end MUST come from server push when timing closes (twin `predict-live-activity-push`).

点击 Timing Live Activity MUST 打开 App。MUST NOT 要求仅点击即 end；结束 MUST 来自计时闭合时的服务端 end 推送（对端 change）。

#### Scenario: Tap opens app

- **WHEN** 用户点击 Timing Live Activity
- **THEN** App MUST 打开
- **AND** 客户端 MUST NOT 被要求仅因点击而 end 该 Timing Live Activity

### Requirement: Timing compact Dynamic Island SHALL stay capsule-width

When the system presents a Timing Live Activity in Dynamic Island **compact**, the compact trailing slot MUST report a short intrinsic width suitable for a capsule (equivalent to a hidden `"00:00:00"` placeholder). The elapsed `timerInterval` MUST render inside that slot and MUST NOT be allowed to set the island's intrinsic width via unbounded measurement. The compact island MUST remain a capsule around the hardware cutout and MUST NOT stretch to approximately full screen width. The compact (and any shared elapsed-text helper used there) MUST NOT use `Date.distantFuture` as the `timerInterval` upper bound; the range MUST be capped (approximately 99 hours from `startTime`). This requirement MUST NOT change the lock-screen full-width banner layout (leading logo, title, trailing large-type elapsed time) or the expanded island chrome.

当系统以 Dynamic Island **compact** 展示 Timing Live Activity 时，compact trailing MUST 以短占位（隐藏 `"00:00:00"`）向岛报告固有宽度。已计时 MUST 画在该槽内，MUST NOT 让无界 `timerInterval` 测量决定岛宽。compact 岛 MUST 保持切口两侧胶囊，MUST NOT 被拉到接近满屏宽。compact（及该处共用的已计时 helper）MUST NOT 将 `timerInterval` 上界设为 `Date.distantFuture`，区间 MUST 有上限（约自 `startTime` 起 99 小时）。本需求 MUST NOT 改变锁屏满宽横条（左图、标题、右侧大字已计时）或 expanded 岛形态。

#### Scenario: Compact island stays capsule while elapsed time ticks

- **WHEN** 系统以 compact Dynamic Island 展示一条 Timing Live Activity 且 `startTime` 为有效 unix 秒
- **THEN** compact 岛 MUST 保持胶囊（切口 + 两侧短内容）
- **AND** MUST NOT 被拉到接近满屏宽
- **AND** compact trailing MUST 仍显示自 `startTime` 起的已计时

#### Scenario: Timing interval is not distantFuture

- **WHEN** compact trailing 使用系统 `timerInterval` 展示 Timing 已计时
- **THEN** 区间上界 MUST NOT 为 `Date.distantFuture`
- **AND** 区间 MUST 为自 `startTime` 起的有限时长（约 99 小时量级）

### Requirement: Timing Dynamic Island time SHALL always use hh:mm:ss

When the system presents a Timing Live Activity on Dynamic Island (compact trailing and expanded trailing time slot), the elapsed time MUST be formatted as zero-padded `hh:mm:ss` at all times, including when elapsed time is under one hour. The island MUST NOT collapse to `mm:ss`-only presentation for sub-hour elapsed. Compact trailing MUST remain inside the existing short intrinsic-width slot (`"00:00:00"` placeholder behavior) and MUST NOT use lock-screen Chinese minute copy.

当系统以 Dynamic Island（compact trailing 与 expanded trailing 时间位）展示 Timing Live Activity 时，已计时 MUST 始终格式化为零填充的 `hh:mm:ss`，含不足 1 小时的情形。MUST NOT 在不足 1 小时时收成仅 `mm:ss`。compact trailing MUST 仍落在既有短固有宽占位槽（`"00:00:00"`）内，MUST NOT 使用锁屏中文到分钟文案。

#### Scenario: Sub-hour island elapsed keeps hours field

- **WHEN** Timing compact/expanded 已计时约 5 分 23 秒
- **THEN** 时间位 MUST 显示等价于 `00:05:23` 的 `hh:mm:ss`
- **AND** MUST NOT 仅显示 `05:23`

### Requirement: Timing expanded Dynamic Island center title SHALL not use a product line-limit cap

When the system presents a Timing Live Activity in Dynamic Island **expanded**, the center title MUST use existing `timingIslandTitle` (or equivalent) semantics, and MUST NOT apply a product-imposed SwiftUI `lineLimit(1)` (or equivalent low fixed line cap) that artificially shortens the title. The system layout MAY still wrap or clip according to ActivityKit chrome.

当系统以 Dynamic Island **expanded** 展示 Timing Live Activity 时，中心标题 MUST 沿用既有 `timingIslandTitle`（或等价）语义，MUST NOT 再施加产品侧 `lineLimit(1)`（或等价低固定行数上限）人为缩短标题。系统布局 MAY 仍按 ActivityKit 区域换行或裁切。

#### Scenario: Expanded center has no low lineLimit

- **WHEN** Timing expanded 中心渲染非空长事件名
- **THEN** UI MUST NOT 因产品代码中的 `lineLimit(1)`（或等价低上限）强制压行

### Requirement: Timing lock screen SHALL show optional expect-end subtitle under the event name

When a timing list row is shown on the lock screen and the item provides a positive `expectEndAt` unix-seconds value, the client MUST show a secondary line directly under the event-name title with「预计 HH:mm 结束」. The client MUST NOT append「约」or overdue suffixes. When `expectEndAt` is missing/zero, the client MUST omit the subtitle and MUST NOT reserve empty vertical space. The trailing elapsed timer MUST remain on the right of that row. Dynamic Island MUST show Timing chrome for a timing item only when that item is the Island-selected item (first `kind=timing` in `items`, else not selected when an earlier timing already won, or when Island fell back to a non-timing `items.first`). Decoding MUST tolerate older pushes that omit `expectEndAt`.

timing 列表行有正 `expectEndAt` 时 MUST 在标题下展示「预计 HH:mm 结束」；缺失 MUST 省略副行；已计时 MUST 留在该行右侧；仅当该条为 Island 选中项（优先首条 timing）时 Island 才展示该条 Timing chrome。

#### Scenario: Subtitle on lock row

- **WHEN** timing 行 `expectEndAt` 为正
- **THEN** 标题下 MUST 出现「预计 HH:mm 结束」，右侧 MUST 仍为已计时

#### Scenario: Island only if selected timing

- **WHEN** 某 timing 项不是 Island 选中项（例如存在更靠前的另一条 timing，或 Island 因无 timing 回退到 imminent）
- **THEN** Island MUST NOT 由该未选中 timing 项驱动

### Requirement: Timing Dynamic Island elapsed SHALL use system timerInterval

When the system presents a Timing Live Activity on the Dynamic Island (compact trailing and expanded trailing), the elapsed time SHALL be rendered with SwiftUI `Text(timerInterval:)` (or an equivalent ActivityKit system-driven timer Text) from `startTime` (unix seconds), with `countsDown: false`. The timer interval MUST use a finite upper bound (approximately 99 hours from `startTime`) and MUST NOT use `Date.distantFuture`. The client MUST NOT rely on `TimelineView` plus a manually formatted `hh:mm:ss` string as the primary Island elapsed display. Compact trailing MUST continue to report a short intrinsic width via `CompactIslandTimeSlot` (or equivalent hidden `"00:00:00"` placeholder) so the live timer MUST NOT set the island width by unbounded measurement.

当系统在 Dynamic Island 展示 Timing Live Activity 时（compact trailing 与 expanded trailing），已计时 MUST 使用 SwiftUI `Text(timerInterval:)`（或等价系统驱动计时 Text），自 `startTime`（unix 秒）起、`countsDown: false`。区间 MUST 有有限上界（约自 `startTime` 起 99 小时），MUST NOT 使用 `Date.distantFuture`。MUST NOT 再以 `TimelineView` + 手写 `hh:mm:ss` 作为 Island 主已计时展示。compact trailing MUST 仍经 `CompactIslandTimeSlot`（或等价隐藏 `"00:00:00"` 占位）报告短固有宽度，系统 timer MUST NOT 以无界测量决定岛宽。

#### Scenario: Compact island timer ticks without stretching

- **WHEN** 系统以 compact Dynamic Island 展示一条 Timing Live Activity 且 `startTime` 为有效 unix 秒
- **THEN** compact trailing MUST 以系统 `timerInterval`（或等价）展示自 `startTime` 起的已计时并随时间前进
- **AND** compact 岛 MUST 保持胶囊宽度，MUST NOT 被拉到接近满屏宽

#### Scenario: Expanded island trailing ticks

- **WHEN** 用户展开该 Timing Live Activity 的 Dynamic Island
- **THEN** expanded trailing MUST 以系统 `timerInterval`（或等价）展示自 `startTime` 起的已计时并随时间前进

#### Scenario: No TimelineView primary path

- **WHEN** Timing Live Activity 在 Dynamic Island 展示已计时
- **THEN** 主路径 MUST NOT 仅为 `TimelineView` 周期自算并格式化为固定 `hh:mm:ss` 字符串
---

### Requirement: Timing Dynamic Island title SHALL use local event name not push eventName

When the unified Live Activity’s Dynamic Island is driven by `items.first` with `kind=timing`, compactLeading (and expanded center title when showing the event name) MUST use the trimmed local catalog `name` resolved by `eventId` from App Group `laEventVisuals` (or equivalent local index). The Island MUST NOT use ContentState/push `eventName` as the Island display name. If local `name` is empty after trim, compactLeading MUST show only the logo (or existing fallback art). Compact trailing MUST retain the existing short intrinsic-width elapsed timer slot (`CompactIslandTimeSlot` / hidden `"00:00:00"` or equivalent) so unbounded `timerInterval` MUST NOT set island width. Lock-screen Timing rows MUST continue to use push `eventName` (and expectEndAt subtitle / trailing elapsed) unchanged. 当 Island 由首条 timing 驱动时，展示名 MUST 为本地事件名；MUST NOT 用推送 `eventName`；本地名为空时 compact MUST 仅 logo；compact trailing 短计时占位 MUST 保留；锁屏 MUST 仍用推送 `eventName`。

#### Scenario: Island uses local name while lock screen uses push eventName

- **WHEN** `items[0].kind=timing`，推送 `eventName` 与本地 `name` 不同或推送名更长，且以 compact Island 与锁屏同时展示
- **THEN** Island compactLeading MUST 显示本地 `name`（旁以 logo），锁屏主标题 MUST 仍为推送 `eventName`

#### Scenario: Short local name with timer trailing stays snug

- **WHEN** timing 为首条，本地名为短名，compact trailing 展示已计时
- **THEN** leading MUST 固有宽贴合短名，MUST NOT 在短名与切口之间留大片空白；trailing MUST 仍落在短 `"00:00:00"` 占位槽内
---
---
---
---
---

<!-- migrated-from: prediction-care-alert -->

### Requirement: Alert type priority SHALL be elongated interval then long active then sudden absence

When presenting server-provided care-alert reasons, the client SHALL retain all reasons returned for an event (MUST NOT discard lower-priority types solely because a higher-priority type exists). Type priority **elongated interval** > **long active** > **sudden absence** MUST be used to (1) order reasons within the same event and (2) order aggregated event items across events when the server does not supply an explicit order (best type first, then highest deviation score). When the server returns no items (or all are filtered out), the presented list MUST be empty.

展示服务端 reasons 时客户端 **必须** 保留同事件全部原因；类型优先级 **必须** 用于同事件/跨事件排序（服务端未给序时）；无项或过滤后为空时列表 **必须** 为空。

#### Scenario: 两类同时保留

- **WHEN** 服务端对事件 A 返回间隔拉长且对事件 B 返回进行中过久
- **THEN** 展示列表 MUST 同时包含 A 与 B
- **AND** 按事件排序后 A 的条目 MUST 排在 B 之前（在服务端未提供显式顺序时）

#### Scenario: 无候选

- **WHEN** 服务端返回空列表或过滤后为空
- **THEN** 展示列表 MUST 为空

### Requirement: Care alert detail SHALL expose structured reason fields

When the user opens detail for an aggregated care-alert event item, the detail presentation SHALL list **every** reason provided for that event, each with structured fields available from the API (alert type, own-baseline metrics, age-expectation metrics or unused, observed metrics, and optional detail lines). The copy tone MUST use「值得留意」framing and MUST NOT claim a medical diagnosis. Detail MUST expose actions **忽略** and **追问** per `llm-care-alert-daily`.

打开留意详情时 **必须** 列出该事件全部 API 原因及可得结构化字段；语气 **必须** 为「值得留意」，**不得** 宣称医疗诊断；详情 **必须** 提供忽略与追问（见 `llm-care-alert-daily`）。

#### Scenario: 同事件多原因全量展示

- **WHEN** 事件 A 含两条 reasons，用户打开 A 的详情
- **THEN** 详情 MUST 分别展示两条原因的结构化字段（有则显示）
- **AND** MUST NOT 使用诊断性病名恐吓文案

#### Scenario: 单原因仍结构化

- **WHEN** 用户打开仅含一条原因的事件详情
- **THEN** 页面 MUST 展示该原因的可得对比/说明字段

### Requirement: Care alerts SHALL aggregate by event with one-line multi-issue summary

The client SHALL present care-alert items as event-oriented rows for the marquee. When an event has multiple reasons, the item’s list summary MUST mention each issue in one sentence/phrase (type labels joined in priority order, or use server `summaryLine` when present). The summary line used in the marquee MUST be single-line ellipsis-friendly; full reasons MUST appear only on the detail page.

客户端 **必须** 以事件行展示留意项；多原因时摘要 **必须** 一句话点出（或使用服务端 `summaryLine`）；跑马灯 **必须** 单行友好，完整原因仅详情展示。

#### Scenario: 同事件两规则一行摘要

- **WHEN** 事件「喂奶」含间隔拉长与进行中过久两条 reasons
- **THEN** 聚合项摘要 MUST 同时体现两种类型短标签（或服务端 summaryLine 已概括）
- **AND** 跑马灯展示该摘要时 MUST 为单行（过长则尾部省略由 UI 裁切）

### Requirement: Care-alert marquee SHALL exclude forecast-disabled events

When aggregating or presenting care-alert event items for the「值得留意」marquee, the client MUST exclude any event whose forecast toggle is OFF. Turning forecast OFF for an event that was the only marquee item MUST cause the marquee block to hide if no other items remain.

值得留意跑马灯 **必须** 排除推演关闭的事件；若关闭后无剩余项，跑马灯 **必须** 整块隐藏。

#### Scenario: 关闭后移出跑马灯

- **WHEN** 事件 A 在跑马灯中且用户关闭 A 的推演
- **THEN** 跑马灯 MUST NOT 再展示 A
- **AND** 若无其它留意项，整块 MUST 隐藏

### Requirement: Next-3-hours timeline placement relative to care-alert card

When the next-3-hours timeline is shown on the smart prediction page, it MUST be placed below the care-alert card area and above the event cards area. The timeline MUST NOT require the care-alert filtered list to be non-empty.

「接下来3小时」时间线展示时 **必须** 位于留意卡片区下方、事件卡片区上方；**不得** 要求留意过滤列表非空。

#### Scenario: 顺序

- **WHEN** 时间线有段落（无论留意是否为空态）
- **THEN** 页面自上而下 MUST 为：留意卡片区 → 接下来3小时时间线（若有）→ 事件卡片区

### Requirement: Care-alert list SHALL be server-sourced without local engine fallback

The「值得留意」data path MUST be the daily server cache API. The client MUST NOT run the legacy local dual-baseline rule engine to fill or backfill the marquee when the API is loading or failing.

「值得留意」数据路径 **必须** 为日缓存 API；加载/失败时 **不得** 用遗留本地双基准引擎填充或回退。

#### Scenario: 失败不回退引擎

- **WHEN** 日拉取失败
- **THEN** 客户端 MUST NOT 调用本地 `evaluateCareAlert*` 填充跑马灯

### Requirement: Care alert detail SHALL show VIP CTA when user is not VIP

On the care-alert detail screen, the client MUST load VIP status. When the user is not VIP (including status load failure treated as non-VIP for CTA visibility), the screen MUST show a floating bottom call-to-action labeled「开通 VIP」. When `isVip` is true, the CTA MUST be hidden. Tapping the CTA MUST navigate to the VIP purchase route.

留意详情在非 VIP 时 **必须** 展示「开通 VIP」悬浮 CTA；VIP **必须** 隐藏；点击 **必须** 进入购买页。

#### Scenario: 非 VIP 见 CTA

- **WHEN** 用户打开留意详情且 status `isVip` 为 false
- **THEN** UI MUST 展示底部「开通 VIP」入口

#### Scenario: VIP 隐藏 CTA

- **WHEN** 用户打开留意详情且 status `isVip` 为 true
- **THEN** UI MUST NOT 展示「开通 VIP」CTA

#### Scenario: 点击开通

- **WHEN** 用户点击「开通 VIP」
- **THEN** 客户端 MUST 导航至 VIP 购买页路由

### Requirement: Care-alert daily ensure SHALL require non-empty real prediction history

When the prediction page becomes visible, the client SHALL call care-alert daily `ensureLoaded` only if the user is logged in, a usable deviceNo exists, and the prediction-range real history is ready with at least one record. Otherwise ensure MUST be skipped.

预测页可见时，客户端 **仅当** 已登录、有 deviceNo、且 range 真历史就绪且非空时 **必须** 允许 `ensureLoaded`；否则 **必须** 跳过。

#### Scenario: 有真历史才 ensure

- **WHEN** 已登录已绑定、预测 range 就绪且存在至少一条真历史，用户使预测页可见
- **THEN** 客户端 MUST 按既有副作用治理调用 ensureLoaded

#### Scenario: 空历史跳过 ensure

- **WHEN** 预测 range 就绪但真历史为空，用户使预测页可见
- **THEN** 客户端 MUST NOT 调用 ensureLoaded

### Requirement: Care-alert UI SHALL hide unless successful non-empty list

The client MUST NOT show the prediction-page「值得留意」shell for loading, not-ready, failed, empty-success, VIP upsell, or cold-demo placeholder states. The shell MUST appear only when daily fetch succeeded and the filtered event item list is non-empty (marquee + detail navigation as before). Cold demo states MUST NOT render `_CareAlertDemoHealthyPanel` (or equivalent fixed healthy card).

客户端 **不得** 在 loading / 未就绪 / 失败 / 空成功 / 会员开通文案 / 冷态假卡状态下展示值得留意外壳；**仅当** 成功且非空时展示跑马灯。冷态 **不得** 渲染健康假卡。

#### Scenario: 冷态无假卡

- **WHEN** 智能预测页处于冷态骨架模式（已登录场景下的空历史冷态）
- **THEN** UI MUST NOT 展示值得留意健康假卡

#### Scenario: 失败无开通文案

- **WHEN** care-alert daily 失败且非 loading
- **THEN** 预测页 MUST NOT 展示「开通会员查看每日提醒」
- **AND** MUST NOT 展示「接口异常」留意卡片

#### Scenario: 非空仍可进详情

- **WHEN** 过滤后列表非空且用户点击某条留意
- **THEN** 客户端 MUST 仍可导航至留意详情（忽略/追问等既有能力保留）

### Requirement: Care-alert detail MUST NOT show VIP purchase CTA while pause gate is active

While the VIP purchase pause gate is active, the care-alert detail screen MUST NOT show a bottom「开通 VIP」CTA (or equivalent), regardless of VIP status.

VIP 购买暂停闸门开启时，留意详情 **必须 NOT** 展示底部开通 CTA。

#### Scenario: 详情无开通按钮

- **WHEN** 暂停闸门开启且用户打开留意详情
- **THEN** 页面 MUST NOT 展示「开通 VIP」底部按钮

### Requirement: Care-alert presentation on prediction hub SHALL move off the smart prediction card

The smart prediction page MUST NOT render the care-alert marquee panel or the in-page eligibility/unlock progress shell formerly shown as the「值得留意」card. Care-alert list presentation for unlocked users MUST occur on the AI analysis feeding module as a vertical list (not a prediction-page marquee). Detail navigation MUST continue to use the existing care-alert detail route. 智能预测页 **不得** 再渲染值得留意跑马灯或页内资格/开通进度壳；已开通用户的列表 **必须** 在 AI 分析喂养模块纵向展示；详情 **必须** 仍走既有详情路由。

#### Scenario: 预测页无值得留意卡

- **WHEN** 已登录已绑定用户查看智能预测热态页
- **THEN** 页面 MUST NOT 展示标题为「值得留意」的留意卡片/跑马灯区块

#### Scenario: 分析页列表替代跑马灯

- **WHEN** 用户已开通且已有当日成功刷新的留意列表
- **AND** 打开 AI 分析页
- **THEN** 喂养分析模块 MUST 纵向列出各项
- **AND** MUST NOT 依赖预测页跑马灯展示这些项

### Requirement: Care-alert daily fetch SHALL be manual-only from AI analysis page

The client MUST NOT invoke the care-alert daily fetch (`ensureLoaded` / repository `fetchDaily` / equivalent) from smart-prediction page entry, `UcgHomeShell` prediction-visible hooks, home-widget sync, automatic Shanghai day-rollover side effects, or **AI analysis hub entry**. The only user-facing path that MAY start a daily fetch is the **feeding workspace** 「AI智能分析」 control (plus explicit in-module retry after failure). Eligibility and feature-catalog ensure MAY still run without calling daily. 客户端 **不得** 因进入预测页、壳层可见钩子、小组件 sync、跨日副作用或 **进入 AI 分析 Hub** 自动拉取 care-alert daily；**仅** 喂养工作台「AI智能分析」（及失败重试）可发起日拉取；资格/目录 ensure **可以** 不附带 daily。

#### Scenario: 进入预测页不拉 daily

- **WHEN** 用户进入智能预测页且 session/deviceNo 门闸允许
- **THEN** 客户端 MUST NOT 因此调用 care-alert daily API

#### Scenario: 进入 AI 分析 Hub 不拉 daily

- **WHEN** 用户打开 AI 分析 Hub
- **THEN** 客户端 MUST NOT 因此调用 care-alert daily API

#### Scenario: 进入喂养工作台不自动拉 daily

- **WHEN** 用户进入喂养工作台
- **THEN** 客户端 MUST NOT 仅因进页自动调用 care-alert daily API

#### Scenario: 仅工作台手动拉取

- **WHEN** 用户在喂养工作台且已开通
- **AND** 点击「AI智能分析」
- **THEN** 客户端 MAY/MUST 发起 daily 拉取

### Requirement: Feeding workspace manual AI智能分析 SHALL stay available and toast on error

When care-alert is effectively unlocked (or VIP-covered) on the feeding workspace, the workspace SHALL show a control labeled 「AI智能分析」 and MUST NOT hide that control solely because a prior successful refresh occurred earlier the same Shanghai day. While the daily request is in flight, the module MUST show transitional copy 「正在思考中」 and MUST NOT allow a concurrent second daily request from that control. On business success (non-null daily payload, including empty list), the client MUST update the list and MUST NOT require persisting a client-side once-per-day success mark to hide the control. On network or business failure, the client MUST toast an error (prefer server message when present), MUST keep the 「AI智能分析」 control available for retry, and MUST NOT show a success-limited toast. Same-day idempotent results are provided by server daily cache. 喂养工作台已开通时 **必须** 展示「AI智能分析」，**不得** 仅因同日曾成功而藏钮；请求中 **必须**「正在思考中」且防并发；成功 **必须** 更新列表且 **不得** 依赖客户端一日成功标记藏钮；失败 **必须** Toast 且可重试；同日幂等由服务端日缓存保证。

#### Scenario: 点击分析

- **WHEN** 用户已开通且在喂养工作台点击「AI智能分析」
- **THEN** UI MUST 展示「正在思考中」（或等价加载态）
- **AND** 客户端 MUST 请求 `care-alert/daily`（或既有 repository 等价）

#### Scenario: 同日再次点击仍可请求

- **WHEN** 用户今日已成功获得过日列表
- **AND** 再次点击「AI智能分析」
- **THEN** 客户端 MUST 仍允许发起请求（可由服务端缓存命中快速返回）
- **AND** MUST NOT 因本地「今日已刷」标记而跳过 HTTP

#### Scenario: 失败可重试并 Toast

- **WHEN** daily 请求网络失败或业务失败
- **THEN** 「AI智能分析」MUST 仍可点击
- **AND** 客户端 MUST Toast 错误提示
- **AND** 客户端 MUST NOT 弹出成功日限类 Toast

### Requirement: Feeding analysis list SHALL open existing care-alert detail from workspace

When daily items are available on the feeding workspace, the workspace SHALL list each care-alert event item vertically. Tapping an item MUST navigate to the existing care-alert detail route with that item. 喂养工作台有日列表时 **必须** 纵向展示各项；点击 **必须** 进入既有值得留意详情路由。

#### Scenario: 点击列表项

- **WHEN** 列表展示至少一条值得留意聚合项
- **AND** 用户点击该行
- **THEN** 客户端 MUST 打开既有详情页并传入该 `CareAlertEventItem`（或等价）

### Requirement: Feeding workspace AI智能分析 control SHALL live in the AppBar

When care-alert is effectively unlocked (or VIP-covered) and feeding eligibility is qualified on the feeding workspace, and a daily request is not in flight, the 「AI智能分析」 control MUST be shown in the AppBar actions area (not inside a glass content card). While the daily request is in flight, the workspace MUST continue to show transitional body copy 「正在思考中」 and MUST NOT allow a concurrent second daily request from that control. Visibility and toast / retry semantics of the existing manual-refresh requirement remain in force; this requirement only relocates the control chrome. 喂养工作台在合格已开通且非请求中时，「AI智能分析」**必须** 位于 AppBar；请求中 body「正在思考中」与防并发 / Toast 语义保持既有约定。

#### Scenario: Unlocked qualified shows AppBar CTA

- **WHEN** feeding eligibility is qualified and care-alert is effectively unlocked and daily is not loading
- **THEN** the client MUST show 「AI智能分析」 in the AppBar actions
- **AND** MUST NOT place that primary control inside a glass content card

#### Scenario: Loading keeps thinking in body

- **WHEN** a manual daily refresh is in flight
- **THEN** the workspace body MUST show 「正在思考中」
- **AND** the client MUST NOT start a second concurrent daily request from the analyze control

### Requirement: Care-alert daily response usage fields SHALL drive feeding workspace copy

When the client receives care-alert daily payload fields `usedToday` and `dailyLimit`, it SHALL persist them in analysis UI state and MUST surface them under the feeding workspace CTA as `今日已用 {usedToday}/{dailyLimit} 次`. 客户端 **必须** 解析并展示 daily 返回的已用/上限字段。

#### Scenario: force 生成后刷新已用

- **WHEN** 用户完成一次强制日分析且响应含更新后的 `usedToday`/`dailyLimit`
- **THEN** 喂养工作台用量文案 MUST 更新为最新已用/上限

### Requirement: Feeding manual analyze MAY stream thinking before list update

When the user taps「AI智能分析」and a generate/force path runs, the client SHOULD consume a streamed thinking channel (see `care-alert-thinking-stream`) and MUST NOT rely solely on a static「正在思考中」label once streaming is available. Until the stream completes successfully, the daily list MUST NOT be replaced with a partial invent. 手动分析在具备流式能力后 **必须** 展示思考流；成功完成前 **不得** 用半成品列表冒充结果。

#### Scenario: 分析中展示思考区

- **WHEN** 用户点击「AI智能分析」且思考 SSE（或等价）已连通
- **THEN** 客户端 MUST 展示可更新的思考内容区（支持 `\r` 阶段清理规则）
- **AND** 流正常结束后 MUST 用最终 items 刷新列表

### Requirement: Feeding care-alert list SHALL trust server snapshot items without local day-key expiry

After a successful care-alert daily snapshot is applied to client state (SSE `result` or non-force GET latest hydrate), the feeding workspace list derived for display MUST expose that snapshot's `items` whenever state is `ready`, not `loading`, and not `failed`. The client MUST NOT hide or empty that list solely because a local Shanghai calendar day key differs from the server's `day` field (or from any client-stored `dayKey` metadata). Server `day` MAY be retained for logging or diagnostics but MUST NOT gate list visibility. 喂养分析列表在快照成功写入且非加载/失败时 **必须** 展示服务端 `items`；**不得** 仅因本地日键与服务端 `day`/`dayKey` 不一致而清空列表。

#### Scenario: SSE result shows list immediately

- **WHEN** 用户在喂养工作台完成「AI智能分析」且流式 `result` 已成功写入含非空 `items` 的快照
- **THEN** 客户端 MUST 在同一会话内展示这些 items（思考区可已清空）
- **AND** MUST NOT 要求用户退出并重新进入页面才能看到列表
- **AND** MUST NOT 因服务端 `day` 含时分或与今日 `YYYY-MM-DD` 字符串不等而返回空列表

#### Scenario: Hydrate and stream share display gate

- **WHEN** 同一 `ready` 快照既可来自 GET latest hydrate，也可来自 SSE result
- **THEN** 两者 MUST 使用同一套展示门闩（ready / not loading / not failed）
- **AND** MUST NOT 对其中一条路径额外施加本地日键过期过滤

### Requirement: Feeding analysis SHALL show a long-wait hint while thinking

While a manual feeding-record analysis is in flight, the feeding analysis workspace SHALL show a static hint that analysis is being prepared for this child, that it takes a while, and that the user may leave and return later to see the result. The hint MUST remain visible for the whole in-flight period. The hint MUST NOT be written into the streaming thinking text consumed by `AiThinkingPane`. 喂养分析进行中，工作台 **必须** 展示静态等待说明（为宝宝针对性分析、用时较久、可先离开再回来看结果）；该说明 **必须** 在整个进行中保持可见，且 **不得** 写入思考流正文。

#### Scenario: 思考中可见等待说明

- **WHEN** 用户已点击「AI智能分析」且该次生成尚未结束
- **THEN** 页面 MUST 在思考区之外展示等待说明
- **AND** 思考流增量 MUST NOT 清除或替换该说明

#### Scenario: 未在分析时不展示该说明

- **WHEN** 喂养工作台处于历史列表、空态或未开始分析
- **THEN** 页面 MUST NOT 展示上述等待说明

### Requirement: Re-entering feeding analysis SHALL keep an in-flight run

If a feeding-record analysis request is still in flight, entering the feeding analysis workspace again MUST NOT replace that in-flight state with the cached latest list. The workspace MUST continue to show the thinking area and the long-wait hint. Fetching latest without force MUST remain allowed only when no analysis is in flight. 分析请求尚未结束时再次进入喂养工作台，**不得** 用历史 latest 覆盖进行中状态；**必须** 继续展示思考区与等待说明。仅在没有进行中分析时才允许无 force 的 latest 拉取覆盖列表。

#### Scenario: 退出再进仍为思考中

- **WHEN** 用户在分析尚未结束时离开喂养工作台，并在同一次 App 进程内再次进入
- **THEN** 正文 MUST 仍为思考中（含等待说明）
- **AND** MUST NOT 把正文换成上一次已落库的历史列表

#### Scenario: 没有进行中分析时仍拉历史

- **WHEN** 用户进入喂养工作台且当前没有进行中的分析请求
- **THEN** 客户端 MAY 拉取不扣次数的 latest 并展示历史记录

### Requirement: Repeat analyze tap SHALL say the previous run is still in progress

When the user taps 「AI智能分析」 while a feeding-record analysis is already in flight, the client MUST show a toast that the previous analysis is still in progress, and MUST NOT start another generate request. The analyze control MUST remain activatable during that in-flight period so the toast can be shown. The client MUST NOT wait for the in-flight request to finish before showing this toast. 进行中再次点击「AI智能分析」时，客户端 **必须** 立刻 Toast 上一次仍在分析，**不得** 再发起一次生成，也 **不得** 等到上一次请求结束后才提示。进行中该按钮 **必须** 仍可点。

#### Scenario: 再点立刻提示且不发第二次请求

- **WHEN** 一次喂养分析尚未结束，用户再次点击「AI智能分析」
- **THEN** 客户端 MUST Toast 上一次分析还在进行
- **AND** MUST NOT 再调用 care-alert 生成接口
- **AND** Toast MUST 在本次点击后立即出现，而不是等上一次请求返回

### Requirement: Feeding analysis preflight envelope SHALL toast the server message

When manual feeding analysis calls the care-alert generate stream and the response is an HTTP 200 JSON business envelope with `code != 0` (including daily-limit code 40304), or a non-200 response whose body is that envelope, the client MUST toast the envelope `message` when it is non-empty. The client MUST NOT replace that message with「分析失败，请稍后重试」or an equivalent generic failure string. A real `text/event-stream` body MUST still be parsed as thinking and result events. 喂养分析生成流若收到 HTTP 200（或非 200）的业务 envelope 且 `code != 0`，客户端 **必须** Toast 非空 `message`，**不得** 换成「分析失败，请稍后重试」；真正的 SSE **必须** 仍按思考与结果事件解析。

#### Scenario: 日限 envelope 展示服务端文案

- **WHEN** 用户点击「AI智能分析」且服务端因当日次数用尽返回 HTTP 200 与 `message` 为「今日值得留意分析次数已用完，请明日再来」（或其它非空日限文案）
- **THEN** 客户端 MUST Toast 该 `message`
- **AND** MUST NOT Toast「分析失败，请稍后重试」
- **AND** MUST NOT 把该 JSON 当作空 SSE 结束后再套通用失败文案

#### Scenario: 真正的思考流不被当成 envelope

- **WHEN** 生成接口返回 `text/event-stream` 且推送 thinking 或 result
- **THEN** 客户端 MUST 继续展示思考流并在 result 时更新列表
- **AND** MUST NOT 仅因某一 data 行是 JSON 就中止为业务失败
---
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-catalog-default-count -->

### Requirement: Feature catalog MUST expose defaultCount for prediction unlock
For `prediction_unlock` items in `GET /cash/app/api/feature/catalog`, the server MUST include a non-negative integer field `defaultCount` equal to the feature definition's default free slot count (`default_allowed_count` / `DefaultAllowedCount`). The server MUST NOT change how `allowedCount` is computed (`defaultCount + permanentDelta`, or existing full-access sentinel rules). Clients MUST treat missing `defaultCount` as unknown. 预测 catalog 项必须下发非负 `defaultCount`（定义表默认免费条数）；不得改动 allowedCount 合成；客户端缺字段视为未知。

#### Scenario: Catalog includes defaultCount for prediction
- **WHEN** a bound client fetches feature catalog and the list contains prediction_unlock
- **THEN** that item MUST include `defaultCount` as a non-negative integer matching the feature definition default free count

#### Scenario: allowedCount still includes purchases
- **WHEN** defaultCount is 2 and the device has permanentDelta 3
- **THEN** allowedCount MUST remain 5 (or the existing formula result) and defaultCount MUST remain 2

### Requirement: Full-slot dialog MUST use default copy only when enabledCount equals known defaultCount
When the prediction page shows the slot-full confirm dialog and `defaultCount` is present and greater than 0 and `enabledCount == defaultCount`, the message MUST state that those slots are default-enabled (「默认已开启」). When `defaultCount` is missing or null, the message MUST NOT contain the word「默认」. Slot gating MUST continue to use `allowedCount` only. 仅当 defaultCount 已知且 enabledCount 与其相等时满额文案可用「默认已开启」；缺 defaultCount 时文案不得出现「默认」；闸门仍只认 allowedCount。

#### Scenario: At default quota shows default-enabled copy
- **WHEN** defaultCount is 2, enabledCount is 2, allowedCount is 2, and the user tries to enable another forecast
- **THEN** the dialog message MUST indicate default-enabled slots (含「默认已开启」) and MUST still offer navigation to unlock hub on confirm

#### Scenario: Missing defaultCount never says 默认
- **WHEN** catalog omits defaultCount (legacy server) and the slot-full dialog is shown with allowedCount > 0
- **THEN** the message MUST NOT contain「默认」and MAY say already-enabled count only

#### Scenario: Purchased quota full without equaling default
- **WHEN** defaultCount is 2, allowedCount is 5, enabledCount is 5, and the slot-full dialog is shown
- **THEN** the message MUST NOT claim default-enabled solely because enabledCount equals allowedCount
---
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-demo-skeleton -->

### Requirement: Cold prediction states SHALL show root-event countdown skeleton

When the smart prediction page is in a cold demo state — user not logged in, or logged in but unbound (no usable deviceNo) — the client SHALL render prediction event rows for **every** catalog root event (`parentId == null`) as a skeleton preview. Each skeleton row MUST expose a countdown whose target time lies within the next three hours from page mount. Skeleton rows MUST NOT be persisted as feeding history and MUST NOT be written as recall seeds. When the user is bound, the client MUST NOT use this demo skeleton solely because prediction-range real history is empty; bound empty history MUST use hot catalog-complete rows as specified by `smart-prediction-page`.

冷态（未登录、或已登录未绑定）下，客户端 **必须** 以目录中全部无父根事件渲染预测骨架行；各行倒计时目标 **必须** 落在进入本页后的未来 3 小时内；骨架 **不得** 写入喂养历史或回忆种子。已绑定时，客户端 **不得** 仅因预测 range 真历史为空而使用本 demo 骨架；已绑定空历史 **必须** 走 `smart-prediction-page` 规定的热态目录完备行。

#### Scenario: 未登录展示全根骨架

- **WHEN** 用户未登录并打开智能预测页
- **THEN** UI MUST 展示覆盖全部无父根事件的骨架预测行
- **AND** 各行倒计时目标 MUST 落在未来 3 小时内

#### Scenario: 未绑定展示全根骨架

- **WHEN** 用户已登录但无可用 deviceNo 并打开智能预测页
- **THEN** UI MUST 展示覆盖全部无父根事件的骨架预测行

#### Scenario: 已绑定无历史不走骨架

- **WHEN** 用户已绑定且预测 range 就绪且真历史为空
- **THEN** 预测主内容区 MUST NOT 仅因此展示 demo 骨架行
- **AND** MUST 展示热态目录完备预测卡

#### Scenario: 骨架不落库

- **WHEN** 冷态骨架正在展示
- **THEN** 客户端 MUST NOT 因骨架生成而向 history 仓库写入记录
- **AND** MUST NOT 将骨架行写入回忆种子存储

### Requirement: Skeleton countdown offsets SHALL be stable within a page mount

Within a single mount of the smart prediction page, each skeleton root’s countdown target offset MUST remain fixed across second-tick UI refreshes and incidental rebuilds. The client MUST reshuffle those offsets only when the smart prediction page is fully remounted (leave and re-enter, or equivalent State recreation).

同一预测页 mount 内，各骨架根的倒计时偏移在秒级刷新与偶然 rebuild 时 **必须** 保持固定；**仅**在预测页整页 remount 时 **必须** 重抽偏移。

#### Scenario: 秒 tick 不重抽

- **WHEN** 冷态骨架已展示且仅发生秒级倒计时刷新或同页 rebuild
- **THEN** 各根骨架的 nextAt（相对 mount 的偏移）MUST 保持不变

#### Scenario: 整页重建重抽

- **WHEN** 用户离开智能预测页后再进入导致页面 remount
- **THEN** 客户端 MUST 重新抽取各根骨架倒计时偏移（仍落在未来 3 小时内）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-event-lock -->

### Requirement: Prediction event locks SHALL unlock first allowedCount real rows in display order

On the smart prediction page, the client MUST keep rendering full real prediction event cards. Locked events MUST show `FeatureLockOverlay`（文案「点击开通」）. Unlocking MUST be driven only by the integer `allowedCount` on the catalog item whose `featureId` is `prediction_unlock` (default 0 if missing): taking `smartPredictionRowsProvider` display order, skipping demo/skeleton rows, the first `allowedCount` real rows MUST appear without lock overlay; remaining real rows MUST stay locked. The client MUST NOT require a server list of event IDs. When `isVip` is true, the client MUST unlock all real prediction rows. When `allowedCount` is `-1` (server full-access sentinel), the client MUST unlock all real prediction rows without requiring `isVip`. Tapping a locked overlay MUST navigate to the feature unlock hub.

智能预测页 **必须** 保留完整真实事件展示；锁定行 **必须** 叠 FeatureLockOverlay。解锁 **仅** 由 catalog 中 `prediction_unlock.allowedCount` 决定：按展示顺序跳过骨架后前 N 条无锁；**`allowedCount == -1`（服务端临时/永久全开哨兵）必须全开真实行**。`isVip` 时 **必须** 全部解锁。点击锁定 **必须** 进入开通中心。

#### Scenario: 按数量解锁前 N 条

- **WHEN** `isVip` 为 false 且 `prediction_unlock.allowedCount` 为 2，且真实预测行至少 3 条
- **THEN** 展示顺序中前 2 条真实行 MUST 无锁定浮层
- **AND** 其后真实行 MUST 显示锁定浮层

#### Scenario: 哨兵 -1 全开

- **WHEN** `isVip` 为 false 且 `prediction_unlock.allowedCount` 为 `-1`
- **THEN** 所有真实预测行 MUST NOT 显示锁定浮层

#### Scenario: VIP 全解锁

- **WHEN** `isVip` 为 true
- **THEN** 所有真实预测行 MUST NOT 显示锁定浮层（与 `allowedCount` 无关）

#### Scenario: 骨架行不计入名额

- **WHEN** 页面处于 demo/skeleton 展示路径
- **THEN** 骨架行 MUST NOT 消耗 `allowedCount` 名额

#### Scenario: 点击锁定进开通中心

- **WHEN** 用户点击某条锁定预测卡的「点击开通」浮层
- **THEN** 客户端 MUST 导航至开通中心页

#### Scenario: allowedCount 来自 catalog

- **WHEN** 客户端已成功拉取 feature/catalog
- **THEN** 预测锁所用 `allowedCount` MUST 取自 `featureId=prediction_unlock` 项（缺失则按 0）
- **AND** MUST NOT 依赖独立 allowed-count HTTP 路径

#### Scenario: 冷启落在预测页须 ensure catalog

- **WHEN** 用户冷启且主壳初始页为预测页（`onPageChanged` 未触发）
- **THEN** 客户端 MUST 在首帧可见时 ensure 加载 feature/catalog
- **AND** MUST NOT 仅依赖滑入预测页才拉取，以免 `allowedCount` 默认为 0 导致真实事件卡全锁

### Requirement: Smart prediction SHALL not apply commercial slot locks
The smart prediction page SHALL render real prediction events without commercial slot-count lock overlays driven by `prediction_unlock`. 智能预测页 **必须** 不再使用预测槽位商业锁。

#### Scenario: No slot overlay
- **WHEN** 用户打开智能预测页查看真实预测事项
- **THEN** MUST NOT 因槽位不足显示「点击开通」类槽位锁浮层
---
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-fab-hold-voice -->

### Requirement: Portrait go-record long-press MUST start a no-wake PTT session

On the smart prediction page in **portrait**, when the user long-presses the go-record pill past the long-press threshold and keeps holding, the client MUST start a press-to-talk voice session without on-device wake-word listening. After the hold becomes active, the client MUST play the same local short ding asset used by landscape wake acknowledgement (asynchronously) and MUST begin PCM uplink on `/voice/chat/ws` via `beginListen` (or equivalent). The client MUST NOT require the user to say「胖宝」. The client MUST NOT play the landscape exit asset（`wo_xian_tui_xia_le` or equivalent）for this portrait PTT path.

预测竖屏长按「去记录」超过阈值并按住时，客户端 MUST 启动无唤醒 PTT；MUST 异步播放与横屏唤醒相同的本地叮，并 MUST 经 chat WS `beginListen` 上送 PCM；MUST NOT 要求说「胖宝」；本路径 MUST NOT 播放退场音。

#### Scenario: Long-press starts listen with ding

- **WHEN** 用户在预测竖屏长按「去记录」超过阈值且仍按住
- **THEN** 客户端 MUST 启动无 KWS 的聆听上送
- **AND** MUST 异步播放本地叮
- **AND** MUST NOT 等待唤醒词

#### Scenario: No exit chime on PTT

- **WHEN** 竖屏 PTT 一轮结束或取消
- **THEN** 客户端 MUST NOT 播放横屏退场音 asset

### Requirement: Portrait PTT release MUST coordinate with in-flight startHold

If the user releases (commit or cancel) while `startHold` / `beginListen` is still in flight, the client MUST NOT no-op and leave a later listen orphaned. Cancel release MUST signal abort so in-flight start abandons and stops mic if already opened. Commit release MUST await successful open-mic then send business `commit`. 松手与开麦竞态时：取消 MUST 中止 in-flight；发送 MUST 等开麦成功再 commit。

#### Scenario: Early cancel aborts in-flight open

- **WHEN** 长按已触发 startHold 但 beginListen 尚未完成，用户滑出取消并松手
- **THEN** 客户端 MUST 放弃本轮开听
- **AND** MUST NOT 在放弃后保持开麦上送
- **AND** MUST NOT 发送业务 `commit`

#### Scenario: Early commit waits for open-mic

- **WHEN** 长按已触发 startHold 但 beginListen 尚未完成，用户在 keep 区内松手
- **THEN** 客户端 MUST 等待开麦成功
- **AND** MUST 随后发送业务 `commit`

### Requirement: Portrait prediction surface MUST preconnect chat WS without KWS

While the portrait smart-prediction surface is visible on non-web Android/iOS and the go-record pill is available, the client MUST preconnect `/voice/chat/ws` (socket ready) without starting on-device wake-word listening and without opening the microphone uplink until a hold session starts. Leaving the portrait prediction surface MUST tear down or end the portrait hold preconnect session per existing chat WS lifecycle rules. 竖屏预测表面可见时 MUST 预连 chat WS 且 MUST NOT 启 KWS/开麦；离开表面 MUST 按既有规则拆除预连会话。

#### Scenario: Visible portrait preconnects

- **WHEN** 用户停留在预测竖屏且 pill 可见
- **THEN** 客户端 MUST 建立或复用 `/voice/chat/ws` 连接
- **AND** MUST NOT 因表面可见而启动「胖宝」唤醒监听
- **AND** MUST NOT 因表面可见而 `beginListen`

### Requirement: Finger-up inside keep zone MUST be the sole business commit

While a portrait PTT hold is active, the client MUST treat finger-up inside the keep zone as the sole business utterance commit and MUST call client `commit` (`commitUtterance` or equivalent). Server `interrupt_commit` (or equivalent early commit) that arrives while the finger is still down MUST NOT drive the portrait PTT business completion path; the client MUST wait for finger-up (or cancel). 按住期间服务端抢先 commit MUST NOT 作为业务收口；松手在 keep 区内 MUST 为唯一业务 commit。

#### Scenario: Release commits

- **WHEN** 用户在 keep 区内松手且本轮已开听
- **THEN** 客户端 MUST 发送 `commit`（或等价）
- **AND** MUST 停麦上送

#### Scenario: Server early commit ignored until release

- **WHEN** 按住期间服务端下发 `interrupt_commit`
- **THEN** 客户端 MUST NOT 因此进入竖屏 PTT 的答复完成/续听主路径
- **AND** MUST 仍等待松手或取消

### Requirement: Sliding beyond inflated keep zone MUST cancel on release

The keep zone MUST be the go-record pill bounds inflated by a documented constant of approximately 24–40 logical pixels (default 32). While holding, if the pointer is outside the keep zone the client MUST enter a cancel-armed visual/state. Releasing outside the keep zone MUST cancel the utterance: stop mic, MUST NOT send business `commit`, and MUST discard in-flight reply presentation for that hold. Releasing inside the keep zone MUST commit as above. 滑出 pill 外扩容错区后松手 MUST 取消；keep 区内松手 MUST commit。

#### Scenario: Release outside cancels

- **WHEN** 用户长按开听后将手指移出 keep 区并松手
- **THEN** 客户端 MUST 取消本轮
- **AND** MUST NOT 发送业务 `commit`

#### Scenario: Edge brush does not cancel

- **WHEN** 用户手指仍在 pill 外扩 keep 区内
- **THEN** 客户端 MUST NOT 将状态标为取消武装（仅因擦到 pill 描边）

### Requirement: Portrait PTT MUST use text output modality and subtitle toast

For portrait PTT sessions the client MUST send `outputModality=text` on chat WS `start` (input remains audio/PCM). The client MUST present ASR / thinking / answer via `LandscapeVoiceSubtitleToast` (or the same widget already used in landscape). The client MUST NOT play server TTS audio for portrait PTT replies. When `outputModality=text`, the client MUST seal the turn from `answer` (including `finish_talk` when present) and MUST NOT block forever waiting for `audio_end`. 竖屏 PTT MUST `outputModality=text`、用横屏同款字幕 toast 展示、MUST NOT 播 TTS，并 MUST 以 `answer` 收口。

#### Scenario: Text start and answer seal

- **WHEN** 竖屏 PTT 开始一轮 `start`
- **THEN** `start` MUST 含 `outputModality` 为 `text`
- **AND** 当服务端下发 `answer` 且无后续 `audio_*` 时，客户端 MUST 展示答复文案并完成话轮收口

#### Scenario: Subtitle toast reused

- **WHEN** 竖屏 PTT 收到非空 ASR 或 answer 文案
- **THEN** UI MUST 通过 `LandscapeVoiceSubtitleToast`（或等价同款组件）展示

### Requirement: Orientation change MUST retarget output modality

When the user rotates between portrait and landscape while prediction voice surfaces are involved, the client MUST cancel any in-flight portrait hold and MUST end the current chat audio session window, then rebind for the new orientation: portrait → preconnect without KWS and future `start` with `outputModality=text`; landscape → existing landscape wake session with `outputModality=audio` (or omit defaulting to audio). Subsequent turns MUST use the modality matching the orientation after the switch. 旋转 MUST 撕进行中会话并按新方向切换 text/audio。

#### Scenario: Portrait to landscape switches to audio

- **WHEN** 用户从预测竖屏旋转到横屏
- **THEN** 客户端 MUST 结束竖屏 hold/预连会话窗
- **AND** 随后横屏对话 `start` MUST 为 audio 输出（可播 TTS）

#### Scenario: Landscape to portrait switches to text

- **WHEN** 用户从预测横屏旋转到竖屏
- **THEN** 客户端 MUST 结束横屏唤醒会话窗
- **AND** 随后竖屏 PTT `start` MUST 为 `outputModality=text`

### Requirement: Portrait PTT hold MUST keep mic uplink despite server early commit frames

While a portrait go-record PTT hold is active (`_holdActive` / equivalent), the client MUST keep the microphone PCM uplink running even if the server sends `interrupt_commit` or an early `asr_no_result`. The client MUST NOT treat those frames as permission to stop the mic or end the user utterance for business purposes. Finger-up inside the keep zone (or explicit cancel) remains the sole business commit / cancel. 竖屏 PTT 按住期间即使收到服务端抢先 `interrupt_commit` / 早到 `asr_no_result`，客户端 MUST 保持开麦上行；MUST NOT 据此停麦或结束本轮用户话轮业务；松手（或取消）仍为唯一业务 commit/取消。

#### Scenario: interrupt_commit during hold does not stop mic

- **WHEN** 用户按住「去记录」PTT 且上行已开听
- **AND** 服务端下发 `interrupt_commit`
- **THEN** 客户端 MUST 继续 PCM 上送（MUST NOT `_stopMicOnly` 因该帧）
- **AND** MUST NOT 进入横屏式思考/ barge-in 收口
- **AND** 松手 keep 区内仍 MUST 发送业务 `commit`

#### Scenario: early asr_no_result during hold does not stop mic

- **WHEN** 用户按住 PTT 且尚未松手
- **AND** 服务端下发 `asr_no_result`
- **THEN** 客户端 MUST NOT 因该帧停麦
- **AND** MUST NOT 在按住期间用「没听清」替换「请说话…」作为成功聆听伪装的替代误导（可打日志；松手后若仍无有效结果再提示）

#### Scenario: Listening UI matches real mic state

- **WHEN** 按住期间麦克风实际上行已停止（异常路径）
- **THEN** UI MUST NOT 继续展示等同于正在聆听的「请说话…」而不作区分
- **AND** MUST 通过字幕或 pill 文案反映失败/需重试，或自动恢复上行

### Requirement: Portrait PTT MUST NOT play ding while uplink recording is active

While portrait go-record PTT has successfully started PCM uplink (`beginListen` / equivalent), the client MUST NOT play the local landscape wake ding asset concurrently with that recording session. The client MAY omit the ding entirely for portrait PTT, or MAY play it only before uplink starts and only after playback fully ends. 竖屏 PTT 在已开 PCM 上行后 MUST NOT 并行播放本地叮；MAY 省略叮，或仅在开麦前且播完后再开听。

#### Scenario: No concurrent ding after listen armed

- **WHEN** 竖屏长按已成功 `beginListen`
- **THEN** 客户端 MUST NOT 在录音进行中调用与横屏唤醒相同的 ding 播放
- **AND** 按住期间 MUST 能产生可上送的 PCM（真机 Debug 下应出现有效音/chunk 诊断，或等价能量）

#### Scenario: Hold commit after speech has uplink

- **WHEN** 用户在「请说话…」期间正常说话并在 keep 区松手
- **THEN** 客户端 MUST 发送业务 `commit`
- **AND** MUST NOT 在仅因「开听后并行 ding 导致空上行」时表现为整轮无 ASR

<!-- migrated-from: prediction-gate-dialog -->

### Requirement: Unauthenticated prediction page SHALL show a login gate Dialog

When the user is not logged in and opens the smart prediction page, the client SHALL present a login gate Dialog over the demo skeleton. The Dialog MUST expose a primary action that navigates to `/login` (or the same login entry used elsewhere). The client MUST NOT provide a permanent dismiss that suppresses this Dialog while the user remains unauthenticated.

未登录打开智能预测页时，客户端 **必须** 在骨架之上展示登录引导 Dialog；主操作 **必须** 进入 `/login`（或等价登录入口）；在仍未登录期间 **不得** 提供永久不再弹。

#### Scenario: 未登录自动展示登录 Dialog

- **WHEN** 用户未登录并进入智能预测页
- **THEN** UI MUST 展示登录引导 Dialog
- **AND** 底层 MUST 仍为冷态骨架

#### Scenario: CTA 去登录

- **WHEN** 用户点击登录引导 Dialog 的主按钮
- **THEN** 客户端 MUST 导航至 `/login`（或等价）

### Requirement: Bound-missing prediction page SHALL show a bind-baby gate Dialog

When the user is logged in but has no usable deviceNo (unbound baby) and opens the smart prediction page, the client SHALL present a bind-baby gate Dialog over the demo skeleton. The primary action MUST navigate to `/settings/bind-baby` (same destination as the feeding-home bind CTA). The client MUST NOT provide a permanent dismiss that suppresses this Dialog while the user remains unbound. This Dialog MUST NOT be shown when the user is not logged in (login gate takes priority).

已登录但无可用 deviceNo 时，客户端 **必须** 展示绑定宝宝引导 Dialog；主操作 **必须** 进入 `/settings/bind-baby`；未绑定期间 **不得** 永久不再弹；未登录时 **必须** 优先登录引导而非本 Dialog。

#### Scenario: 已登录未绑定展示绑定 Dialog

- **WHEN** 用户已登录、无可用 deviceNo，进入智能预测页
- **THEN** UI MUST 展示绑定宝宝引导 Dialog
- **AND** MUST NOT 同时展示登录引导 Dialog

#### Scenario: CTA 去绑定

- **WHEN** 用户点击绑定引导 Dialog 的主按钮
- **THEN** 客户端 MUST 导航至 `/settings/bind-baby`

### Requirement: Login and bind gate Dialogs SHALL soft-dismiss and reopen like recall

The login and bind gate Dialogs MUST be dismissible by tapping the scrim/barrier (soft dismiss). Soft dismiss MUST NOT permanently suppress the gate. After a soft dismiss, a **tap/click** on any interactive region of the smart prediction page **except** the header baby avatar MUST reopen the currently applicable gate Dialog for as long as the gate condition still holds. Reopen MUST NOT be triggered solely by pointer-down / touch-down without a completed tap (so scrolling or brushing MUST NOT reopen). Tapping the avatar MUST navigate to settings (with the existing unauthenticated login gate) and MUST NOT reopen the gate Dialog as that tap’s primary action.

登录/绑定引导 Dialog **必须** 可点遮罩软关；软关 **不得** 永久抑制；条件仍满足时，软关后除顶栏头像外对预测页的**点击** **必须** 再弹；**不得**仅因按下触点（未完成点击）或滑动浏览再弹；点击头像 **必须** 走设置/登录门且 **不得** 以再弹为该次主行为。

#### Scenario: 点遮罩软关登录 Dialog

- **WHEN** 登录引导 Dialog 打开且用户点击外部遮罩
- **THEN** Dialog MUST 关闭
- **AND** 客户端 MUST NOT 永久禁止再次展示

#### Scenario: 软关后再弹

- **WHEN** 登录或绑定引导已软关且条件仍满足，用户点击预测页非头像区域
- **THEN** 客户端 MUST 再次展示对应引导 Dialog

#### Scenario: 滑动触碰不误弹

- **WHEN** 引导已软关且条件仍满足，用户在预测页主体上按下并滑动浏览（未完成点击）
- **THEN** 客户端 MUST NOT 仅因此重新打开引导 Dialog

#### Scenario: 软关后点头像不抢弹

- **WHEN** 引导已软关且条件仍满足，用户点击预测顶栏头像
- **THEN** 客户端 MUST 按既有规则进入设置或登录
- **AND** MUST NOT 仅因该点击重新打开引导 Dialog

### Requirement: Gate Dialogs SHALL stop only when their condition clears

The login gate MUST stop showing and stop reopening once the user is logged in. The bind gate MUST stop showing and stop reopening once a usable deviceNo exists. After login while still unbound, the client SHALL switch to the bind gate (MUST NOT leave the user with no gate while unbound).

登录引导 **必须** 在已登录后停止；绑定引导 **必须** 在出现可用 deviceNo 后停止；登录后仍未绑定 **必须** 切换为绑定引导。

#### Scenario: 登录成功停登录引导

- **WHEN** 用户完成登录且会话变为已登录
- **THEN** 登录引导 Dialog MUST 不再展示
- **AND** 若仍无 deviceNo，绑定引导 MUST 可展示

#### Scenario: 绑定成功停绑定引导

- **WHEN** 用户完成绑定且出现可用 deviceNo
- **THEN** 绑定引导 Dialog MUST 不再展示与再弹

### Requirement: At most one prediction gate Dialog SHALL be active

The client MUST show at most one of: login gate, bind gate, or recall onboarding Dialog at a time, using priority unauthenticated > unbound > recall(empty history).

同一时刻 **最多** 展示登录、绑定、量身定做 Dialog 之一；优先级未登录 > 未绑定 > 量身定做。

#### Scenario: 未登录不展示绑定与量身定做

- **WHEN** 用户未登录
- **THEN** UI MUST NOT 展示绑定引导 Dialog
- **AND** MUST NOT 展示量身定做 Dialog

### Requirement: 登录与绑定门闸 MUST NOT 在进入预测页时自动展示

When the user opens the smart prediction page while not logged in, or while logged in but unbound, the client MUST NOT automatically present the login or bind gate Dialog solely due to page entry. The applicable gate Dialog MUST open only after an intentional trigger: tapping a demo-skeleton prediction event card, or an explicit login/bind CTA control (the gate Dialog primary button counts only after the Dialog is already shown). Blank-area taps, scroll gestures, and layout-toggle taps MUST NOT open the login or bind gate. Soft dismiss MUST still close the Dialog without permanently suppressing future intentional opens. Navigation to `/login` or `/settings/bind-baby` MUST remain on the gate Dialog primary CTA (or equivalent explicit CTA), not on skeleton card tap alone. Recall onboarding auto-show behavior is out of scope for this requirement.

未登录或已登录未绑定进入智能预测页时，客户端 **不得** 仅因进页自动展示登录或绑定门闸 Dialog。适用门闸 **必须** 仅在意图触发后打开：点击冷态骨架预测事件卡，或明确的登录/绑定 CTA（门闸主按钮仅在 Dialog 已展示后计）。空白区点击、滑动、布局切换 **不得** 打开登录/绑定门闸。软关仍关闭 Dialog 且 **不得** 永久禁止后续意图打开。进入 `/login` 或 `/settings/bind-baby` **必须** 仍由门闸主按钮（或等价明确 CTA）触发，**不得** 仅因骨架卡点击。量身定做自动展示不在本需求范围。

#### Scenario: 未登录进页不自动弹登录门闸

- **WHEN** 用户未登录并进入智能预测页
- **THEN** UI MUST NOT 自动展示登录引导 Dialog
- **AND** 底层 MUST 仍为冷态骨架

#### Scenario: 已登录未绑定进页不自动弹绑定门闸

- **WHEN** 用户已登录、无可用 deviceNo，进入智能预测页
- **THEN** UI MUST NOT 自动展示绑定宝宝引导 Dialog
- **AND** 底层 MUST 仍为冷态骨架

#### Scenario: 未登录点骨架卡打开登录门闸

- **WHEN** 用户未登录、登录门闸尚未可见，冷态骨架展示中
- **AND** 用户点击某一预测事件卡片
- **THEN** 客户端 MUST 展示登录引导 Dialog
- **AND** MUST NOT 仅因该点击导航至 `/login`

#### Scenario: 已登录未绑定点骨架卡打开绑定门闸

- **WHEN** 用户已登录、无可用 deviceNo、绑定门闸尚未可见，冷态骨架展示中
- **AND** 用户点击某一预测事件卡片
- **THEN** 客户端 MUST 展示绑定宝宝引导 Dialog
- **AND** MUST NOT 仅因该点击导航至 `/settings/bind-baby`

#### Scenario: 空白点击不打开登录或绑定门闸

- **WHEN** 用户未登录或已登录未绑定，门闸未可见
- **AND** 用户点击预测页空白/非骨架卡区域（非明确登录/绑定 CTA）
- **THEN** 客户端 MUST NOT 因此打开登录或绑定引导 Dialog

#### Scenario: 切布局不打开登录或绑定门闸

- **WHEN** 用户未登录或已登录未绑定，门闸未可见
- **AND** 用户点击布局切换按钮
- **THEN** 客户端 MUST NOT 因此打开登录或绑定引导 Dialog

#### Scenario: 门闸 CTA 仍可去登录

- **WHEN** 登录引导 Dialog 可见且用户点击其主按钮
- **THEN** 客户端 MUST 导航至 `/login`（或等价）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-go-record-fab -->

### Requirement: Prediction portrait SHALL show a bottom go-record pill FAB

On the smart prediction page in **portrait** orientation, the client MUST show a fixed floating pill affordance centered near the bottom of the page (same placement family as the former `PredictionWidgetShowcaseFab`: horizontally centered, inset from the bottom safe content edge). The pill MUST use `ColorScheme.primaryContainer` fill, `onPrimaryContainer` foreground, elevated material, and a large corner radius consistent with that former FAB (approximately 24). The leading control MUST be an edit-style icon (e.g. `Icons.edit_outlined`). Idle label MUST be the single-line text「去记录 · 长按语音记录」(MUST NOT wrap onto a second line). Pill width MUST size to content (`mainAxisSize.min` / intrinsic), not stretch to the full horizontal inset band. The client MUST NOT use this pill for home-widget showcase navigation. The client MUST NOT show this pill in landscape.

智能预测**竖屏** MUST 在页面底部居中展示悬浮 pill。填充 MUST 为 `primaryContainer`，前景 MUST 为 `onPrimaryContainer`，并带 elevation 与约 24 圆角。左侧 MUST 为编辑类图标；空闲文案 MUST 为单行「去记录 · 长按语音记录」（MUST NOT 换行）；宽度 MUST 随内容自适应。MUST NOT 用该 pill 进小组件展示页。横屏 MUST NOT 展示。

#### Scenario: Portrait shows go-record pill with hold hint

- **WHEN** the user is on the smart prediction page in portrait
- **THEN** a bottom-centered pill MUST be visible with single-line「去记录 · 长按语音记录」and an edit icon
- **AND** the pill MUST size width to its content without wrapping the idle label
- **AND** the pill colors MUST follow `primaryContainer` / `onPrimaryContainer`

#### Scenario: Landscape hides pill

- **WHEN** the smart prediction page is in landscape
- **THEN** the client MUST NOT show the go-record pill

#### Scenario: Pill is not the widget showcase entry

- **WHEN** the user activates the go-record pill with a short tap
- **THEN** the client MUST NOT navigate to the home-widget showcase route as the primary action of that activation

### Requirement: Go-record pill MUST switch the home pager to feeding

A **short tap** (pointer up before the long-press threshold without entering PTT) on the go-record pill MUST request the home PageView feeding page via the shared pager request API (e.g. `homePagerRequestProvider.requestPage(HomePagerPage.feeding)` or equivalent). The client MUST NOT push a duplicate full-screen feeding route solely for this affordance when the feeding page is already a home pager sibling. Long-press PTT MUST NOT perform this feeding navigation as its primary action.

**短按**「去记录」pill MUST 经共享 pager 请求切到喂养页；当喂养已是主壳 PageView 页时 MUST NOT 仅为该入口再 push 一套喂养全屏路由。长按 PTT MUST NOT 以切喂养为主动作。

#### Scenario: Tap switches to feeding

- **WHEN** the user short-taps「去记录」on the prediction portrait pill
- **THEN** the home pager MUST navigate to the feeding page

#### Scenario: Long-press does not switch pager as primary

- **WHEN** the user long-presses into PTT on the go-record pill
- **THEN** the client MUST NOT treat feeding pager navigation as that gesture’s primary success path

### Requirement: Prediction card list MUST pad for the go-record pill

While the go-record pill is shown (portrait), the prediction event card list (and empty/skeleton scrollables that share the same bottom inset) MUST use an increased bottom padding sufficient to keep the last content clear of the pill (approximately the former widget-FAB pad of 96 logical pixels, or an equivalent measured reserve). When the pill is hidden (landscape), the client MUST NOT keep that enlarged pill-only bottom pad.

展示「去记录」pill 时，预测事件卡列表（及共用底 inset 的空/骨架可滚区）MUST 加大底垫以免末行被挡（约对齐旧小组件 FAB 的 96）。横屏隐藏 pill 时 MUST NOT 保留该 pill 专用加高底垫。

#### Scenario: Portrait list clears the pill

- **WHEN** the go-record pill is visible and the user scrolls prediction cards to the end
- **THEN** the last card content MUST remain readable above the pill (not fully covered)

#### Scenario: Landscape uses compact bottom pad

- **WHEN** landscape hides the go-record pill
- **THEN** the card list MUST NOT retain the enlarged go-record-only bottom pad
---

### Requirement: Go-record pill tap MUST report client-usage

When the user activates the prediction portrait「去记录」pill, the client MUST asynchronously report `prediction_go_record_fab_tap` (or equivalent) with a Chinese description indicating the go-record tap, MUST NOT contain `|`, MUST NOT await the report before requesting the feeding pager page, and MUST follow existing client-usage silent-failure and auth rules. 点击「去记录」pill **必须** 异步上报且 **不得** 阻塞切到喂养页。

#### Scenario: Tap go-record reports

- **WHEN** 用户点击竖屏「去记录」pill
- **THEN** 客户端 MUST 发起 `prediction_go_record_fab_tap` 上报
- **AND** MUST 仍请求主壳切到喂养页
---

### Requirement: Go-record pill MUST heartbeat three times on basic-tier guidance request

When a guidance request token for the go-record pill is published (after dismissing the predict capability tier wall from the former voice-ball / long-press-record basic feature row, or equivalent), the go-record pill MUST play a heartbeat scale animation exactly three times to attract attention, then stop. The animation MUST NOT automatically start microphone uplink or PTT. 基础版墙引导请求到达后，「去记录」pill MUST 心跳缩放恰 3 次后停止；MUST NOT 自动开麦或进入 PTT。

#### Scenario: Three heartbeats only

- **WHEN** 基础版能力条目触发去记录引导且墙已关闭
- **THEN**「去记录」pill MUST 播放 3 次心跳动画
- **AND** MUST NOT 因此自动 `beginListen`

<!-- migrated-from: prediction-history-resume-refresh -->

### Requirement: Logged-in app resume SHALL refresh feeding surfaces from the home shell

When the App returns to the foreground and the user is logged in, the client MUST orchestrate resume HTTP refresh from the home pager shell (`UcgHomeShell` or equivalent), and MUST NOT depend on the feeding `HomeScreen` being mounted. The resume history path MUST fetch a **rolling 24-hour** window (`now − 24h` through `now`) via history `filter` (or equivalent), **merge** by record id into the shared history pool, and **preserve** local records whose `startTime` is strictly before that window start. The client MUST NOT force a full near-seven-day seed solely because of resume. The resume bundle MUST also sync UCG unread (or equivalent) and MUST **silently refresh appointment next and appointment last** for appointment roots (same silent paths as prediction enter/pull; MUST NOT skip solely because memory already has values; MUST NOT depend on the prediction page being mounted). Appointment-only failure MUST NOT toast and MUST keep last good appointment cache. Logged-out resume MUST NOT fire that bundle. The bundle MUST obey side-effect HTTP governance (single-flight, failure circuit-break, short-window de-dupe). History WebSocket silent heal MUST remain independent: a ready WS MUST NOT skip the HTTP resume refresh via early return. The feeding page MUST NOT also run the same resume HTTP bundle (no double fire). Cold start / explicit seven-day seed paths MUST remain a separate near-seven-day filter and are out of scope for this resume window. Disk/memory history and appointment caches MUST be showable before the resume HTTP completes.

The client MUST NOT require `predictionRangeHistory.ensureLoaded(force: true)` or care-alert full ensure as part of this resume bundle after the unified history pool is the sole near-window source (range/care resume doubles from the pre-pool era are retired).

已登录 resume MUST 在主壳：滚动 24h 历史合并 + UCG unread + 预约 next/last 静默刷新；MUST NOT 因 resume force 近 7 日；MUST NOT 依赖喂养页或预测页 mount；WS heal MUST NOT 跳过 HTTP；预约失败 MUST NOT toast。冷启 7 日种子保持独立。

#### Scenario: Resume merges rolling 24h

- **WHEN** 用户已登录且 App resume，统一池已有更旧于 24h 的记录
- **AND** 滚动 24h filter 成功
- **THEN** 客户端 MUST 将 24h 内远端记录按 id 合并进池
- **AND** MUST 保留合并前已存在、且 startTime 早于窗起点的更旧记录
- **AND** MUST NOT 仅因该 resume 将池替换为仅近 7 日全窗重拉结果

#### Scenario: Resume on prediction without feeding mounted

- **WHEN** 用户已登录，停留预测页（喂养页未必 mount），切后台再回前台且服务端近 24h 有更新
- **THEN** 客户端 MUST 仍执行滚动 24h 历史刷新，使预测无需先进入喂养页即可反映近窗更新

#### Scenario: WS ready does not skip HTTP resume history

- **WHEN** 用户已登录、历史 WS 已 ready，且 App resume
- **THEN** 客户端 MUST 仍执行滚动 24h 历史 HTTP 刷新（及 unread），MUST NOT 因 WS ready 早退跳过

#### Scenario: Logged-out resume skips bundle

- **WHEN** 用户未登录且 App resume
- **THEN** 客户端 MUST NOT 因本要求发起 resume 历史/unread bundle

#### Scenario: Rapid resume is de-duplicated

- **WHEN** 已登录用户在短时间窗内连续触发多次 App resume
- **THEN** resume HTTP MUST 受 short-window 去重或 single-flight 约束

#### Scenario: Cache visible before resume HTTP

- **WHEN** 用户已登录、磁盘或内存已有历史快照，且 App resume
- **THEN** UI MUST 可在滚动 24h HTTP 完成前展示已有历史（含更旧于 24h 的缓存行）

#### Scenario: Resume does not force seven-day range or care-alert

- **WHEN** 用户已登录且 App resume
- **THEN** 客户端 MUST NOT 仅因该 resume 再 force 独立近 7 日预测 range 拉取
- **AND** MUST NOT 仅因该 resume 再跑 care-alert full ensure（若该能力已从产品路径移除则自然不适用）

#### Scenario: Resume silently refreshes appointment next and last

- **WHEN** 用户已登录且 App resume（预测页未必可见）
- **AND** 目录中存在预约根且 deviceNo 可用
- **THEN** 客户端 MUST 发起预约 next 与 last 的静默网络刷新
- **AND** 刷新完成前 MUST 继续展示已有预约缓存（若有）
- **AND** 预约单路失败 MUST NOT 单独 toast

### Requirement: Cold start SHALL not double-hit seven-day seed in a short window

After a successful near-seven-day history seed for the current session/device, the client MUST NOT immediately run a second full seven-day seed solely because both gateway cold-start sync and the feeding home bootstrap invoke the same cold-start entry. Prefer: after gateway completes ColdStart history seed, HomeScreen MUST NOT call the full ColdStart history path again and MAY only retry empty catalog. 当前会话/设备一次成功近 7 日种子后，MUST NOT 仅因 Gateway 与喂养页冷启入口各调一次而立刻再打满第二次 7 日。

#### Scenario: Gateway then home does not seed twice immediately

- **WHEN** Gateway cold-start 已成功完成近 7 日种子
- **AND** 喂养页随即再次触发同一 ColdStart / bootstrap 历史路径
- **THEN** 客户端 MUST NOT 在无新 force 语义需求时立刻再发第二次近 7 日 filter
---

<!-- migrated-from: prediction-landscape-tv-safe-theme -->

### Requirement: Prediction landscape SHALL force a dark shell while preserving seed tint

当智能预测页处于横屏且当前生效主题为浅壳时，该页展示子树 MUST 使用 **TV 压暗** 视觉：在当前浅色主题的壳 / 表面气质上降低亮度以减轻投屏刺眼，MUST 保留种子色相与不同浅色之间的可辨差异，MUST NOT 再经 `deriveDarkBundle`（或等价「明度夹死到同一暗区」）把不同浅色压成近乎相同的灰黑壳。压暗结果的字色 / 面板对比 MUST 经 `AppVisualTokens` / `AppColor` 保持可读。竖屏或非预测页横屏 MUST NOT 被本要求强制改色。当生效主题已是暗壳时，横屏 MUST 保持暗壳、不刺眼，MUST NOT 被强制切换为浅壳。

#### Scenario: Distinct light themes stay distinguishable when dimmed

- **WHEN** 用户分别选用两种明显不同的浅色主题（例如偏粉与偏蓝，或色盘上两种不同浅色），并进入智能预测页横屏
- **THEN** 两横屏页壳色 MUST 仍可被人眼区分（色相和/或相对深浅），MUST NOT 呈现为同一灰黑壳

#### Scenario: Light landscape is dimmed not full night-crush

- **WHEN** 用户生效主题为浅色，且进入智能预测页横屏
- **THEN** 页壳 MUST 明显暗于同主题竖屏（投屏不刺眼），且整体气质 MUST 仍可辨认为该浅色主题的压暗版，MUST NOT 整页变成与 seed 无关的固定夜空灰黑

#### Scenario: Portrait restores original theme immediately

- **WHEN** 用户从预测页横屏回到竖屏（或离开预测页横屏条件）
- **THEN** 界面 MUST 立即恢复进入横屏前的全局生效主题外观，且 MUST NOT 将横屏压暗写回用户主题 baseline 持久化

#### Scenario: Already-dark theme stays non-glaring

- **WHEN** 用户生效主题已是暗壳（如夜空），且进入预测页横屏
- **THEN** 预测页 MUST 保持暗壳、不刺眼；MUST NOT 被强制切换为浅壳

### Requirement: Landscape TV-safe theme SHALL cover identity bar, voice chip, and subtitle toast together

预测页横屏暗壳覆盖范围 MUST 一体包含：页壳/事件卡等主内容 chrome、身份栏、横屏语音 chip、以及语音弹幕 toast（字幕条）。上述控件 MUST 经 `AppColor` / `AppVisualTokens` 取色并落在同一暗壳 `Theme` 子树（或文档化等价），MUST NOT 出现「内容已暗、弹幕/chip/身份栏仍浅亮」的割裂。

#### Scenario: Overlay chrome matches dark shell

- **WHEN** 预测页横屏且身份栏、语音 chip、弹幕 toast 同时可见
- **THEN** 三者与页壳 MUST 同属暗壳对比关系（字色可读、面板非高亮度浅玻璃），视觉一体

#### Scenario: Business UI still uses AppColor

- **WHEN** 实现或调整预测横屏护眼取色
- **THEN** 业务 UI MUST 继续经 `AppColor.*`（或 tokens 成对字段）取色，MUST NOT 为护眼在业务组件内硬编码马卡龙 `Color(0x…)` 或私自按 `isDarkShell` 拼白叠

### Requirement: Landscape TV dim SHALL NOT use deriveDarkBundle for light shells

浅壳主题的预测横屏护眼派生 MUST NOT 调用 `deriveDarkBundle` 作为壳色配方；MUST 使用横屏专用压暗（对当前浅色 bundle 的 shell/surface 降亮并保留 seed tint）或文档化等价实现。

#### Scenario: Implementation path avoids night crush

- **WHEN** 浅壳用户进入预测横屏触发护眼 Theme 派生
- **THEN** 派生路径 MUST NOT 以 `deriveDarkBundle(lightSeed)` 作为壳色来源
---
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-landscape-voice -->

### Requirement: 预测横屏 MUST 前台常驻唤醒监听（Android 与 iOS）

While the **landscape** prediction voice session is active and the app is in the foreground, the client MUST run on-device wake-word listening for the phrase **「胖宝」** on **both Android and iOS** in **landscape**, without requiring the user to press a hold-to-talk control. The keyword line MUST keep boost `:2.0` and threshold `#0.25`. `keywordsThreshold` MUST stay `0.25` and `keywordsScore` MUST stay `1.5`. The client MUST NOT raise any of these scores to compensate for the shorter phrase. Listening MUST stop when the landscape session is inactive, the app is backgrounded, the controller is disposed, or the UI leaves landscape prediction voice. The client MUST NOT run this always-on wake path for portrait prediction (portrait uses go-record PTT instead). The client MUST NOT require background / lock-screen always-on wake.

预测**横屏**语音会话在前台激活时，客户端 MUST 在 Android 与 iOS 横屏上对「胖宝」常驻本地监听；MUST NOT 要求按住说话。关键词分数阈值保持不变。离开横屏会话/进后台/dispose 时 MUST 停止。竖屏 MUST NOT 走本常驻唤醒（竖屏为去记录 PTT）。MUST NOT 要求后台/锁屏常听。

#### Scenario: Android 横屏前台开始听

- **WHEN** 用户在 Android 进入已激活的预测横屏语音、App 前台且麦克风权限已授予
- **THEN** 客户端 MUST 启动对「胖宝」的本地唤醒监听
- **AND** MUST NOT 提高既有唤醒分数阈值

#### Scenario: iOS 横屏前台开始听

- **WHEN** 用户在 iOS 进入已激活的预测横屏语音、App 前台且麦克风权限已授予
- **THEN** 客户端 MUST 启动对「胖宝」的本地唤醒监听

#### Scenario: 竖屏不启常驻唤醒

- **WHEN** 用户停留在预测竖屏（无横屏语音会话）
- **THEN** 客户端 MUST NOT 因竖屏可见而启动「胖宝」常驻唤醒监听

#### Scenario: 进后台停止听

- **WHEN** App 从已激活的预测横屏语音进入后台
- **THEN** 客户端 MUST 停止本地唤醒监听
- **AND** MUST NOT 在后台继续采集麦克风用于唤醒

### Requirement: 麦克风权限 MUST 先用途说明再系统申请

Before the first microphone access needed for prediction wake listening (or dialogue uplink) when permission is not yet granted, the client MUST show an in-app rationale dialog explaining the microphone purpose (wake phrase and/or voice dialogue transcription; not background recording), and MUST request the OS microphone permission only after the user confirms. That first access MUST be triggered by an explicit user gesture: tap on the landscape listen chip, or long-press on the portrait go-record pill (or equivalent listen affordance), NOT merely by the prediction voice surface becoming visible or by lifecycle `activate` on surface want. When the surface becomes visible and permission is not granted, the client MUST only perform a non-prompting grant check, MUST NOT show the rationale dialog, and MUST NOT call OS permission request APIs. If the user cancels the rationale or the OS denies permission, the client MUST NOT start wake listening / PTT uplink and MUST surface a clear status. If permission is already granted at gesture time, the client MUST skip the rationale dialog.

当预测唤醒或对话上送首次需要麦克风且尚未授权时，MUST 先用途说明再系统申请；首次访问 MUST 由横屏点 chip 或竖屏长按「去记录」触发，MUST NOT 仅因表面可见触发。

#### Scenario: 表面可见未授权不弹框

- **WHEN** 用户进入预测横屏或竖屏预测表面，且麦克风尚未授权
- **THEN** 客户端 MUST NOT 展示应用内用途说明弹框
- **AND** MUST NOT 发起系统麦克风权限申请

#### Scenario: 点横屏监听入口未授权时先弹用途框

- **WHEN** 用户点按横屏监听 chip，且麦克风尚未授权，且本会话未处于「已拒绝不再硬弹」熔断
- **THEN** 客户端 MUST 先展示应用内用途说明弹框
- **AND** MUST NOT 在用户确认前直接发起系统申请

#### Scenario: 竖屏长按未授权时先弹用途框

- **WHEN** 用户长按「去记录」进入 PTT，且麦克风尚未授权，且未熔断
- **THEN** 客户端 MUST 先展示应用内用途说明弹框
- **AND** MUST NOT 在用户确认前直接发起系统申请

### Requirement: 唤醒后 MUST 本地播放「我在」并展示字幕

On wake-word detection, the client MUST show **「我在」** in the subtitle region and MUST start uplink listening without waiting for the acknowledgement sound to finish. The acknowledgement sound MUST be a short local **叮** played asynchronously, and MUST NOT be the spoken asset 「我在」. The client MUST NOT wait for server TTS for this acknowledgement. 检测到唤醒词后，客户端 MUST 在字幕区展示「我在」，并 MUST 在不等待确认音结束的情况下开始上行聆听。确认音 MUST 是异步播放的短本地「叮」，MUST NOT 再播放人声「我在」。该确认 MUST NOT 等待服务端 TTS。

#### Scenario: 唤醒播报

- **WHEN** 本地 KWS 命中「胖宝」
- **THEN** 字幕区 MUST 出现「我在」
- **AND** 客户端 MUST 异步播放短「叮」
- **AND** MUST 立即开始 `beginListen`，不得等「叮」播完

### Requirement: 唤醒后 MUST 以 PCM 上送后续语音并连接 chat WS

After wake acknowledgement on **landscape**, the client MUST ensure `/voice/chat/ws` is connected, stream subsequent user speech as **PCM on both Android and iOS** per `voice-chat-ws` (server-side STT), present server `thinking_delta` / `answer` / ASR text in the subtitle region, and MUST play TTS audio for landscape replies (`outputModality=audio` or server default audio). The client MUST NOT complete the landscape dialogue turn via `type=text` uplink. 横屏唤醒后 MUST PCM 上送并展示思考/答复，且 MUST 播放 TTS；MUST NOT 以 `type=text` 作为用户话轮上行。

#### Scenario: 横屏进入即准备通道

- **WHEN** 用户进入预测横屏且已绑定 `deviceNo`
- **THEN** 客户端 MUST 建立或复用 `/voice/chat/ws` 连接（或在首次唤醒前完成可接受的等价就绪策略，但唤醒后首轮对话 MUST 可上送）

#### Scenario: 双端 PCM 上送

- **WHEN** 用户在 Android 或 iOS 预测横屏唤醒后说话
- **THEN** 客户端 MUST 以 PCM 二进制上送该轮语音
- **AND** MUST NOT 以 `type=text` 代替该轮 PCM

#### Scenario: 思考字幕与 TTS

- **WHEN** 服务端下发 `thinking_delta` 与后续 audio 帧
- **THEN** 横屏字幕区 MUST 展示思考内容（可累积）
- **AND** 客户端 MUST 播放 TTS 音频（audio 输出）

### Requirement: 左下角监听状态 UI

In landscape prediction, the client MUST show a listening affordance anchored to the **physical screen** bottom-start (left in LTR), not merely the event-grid pane's bottom-start (i.e. it MAY overlay the identity rail region). The affordance MUST include an icon and horizontal caption text that wraps when too long. While waiting for wake, the caption MUST communicate wake-word guidance including 「胖宝」. In-turn statuses 「请说话」「连接中」「语音通道连接中」 and 「正在接通会话」, and the wake acknowledgement 「我在」, MUST be shown as subtitles with the same breathing opacity animation as thinking subtitles, not as that caption. The portrait voice ball MUST use the same caption split. Failure text that the user can tap to retry MUST remain on the affordance. 预测横屏 MUST 在**整屏**左下（LTR）展示监听入口（MUST NOT 仅相对事件网格左下；MAY 叠在身份栏区域之上）：图标 + 横向说明文案，超长 MUST 换行。待唤醒文案 MUST 包含「胖宝」。「请说话」「连接中」「语音通道连接中」「正在接通会话」以及唤醒确认「我在」MUST 作为字幕展示，并 MUST 使用与思考字幕相同的呼吸透明度，MUST NOT 写在该入口文案上。竖屏语音球 MUST 使用同一分工。可点按重试的失败文案 MUST 留在入口上。

#### Scenario: 整屏左下角可见

- **WHEN** 预测页横屏且语音监听功能启用
- **THEN** 监听图标与待唤醒说明文案 MUST 锚定在屏幕物理左下附近（相对整页布局，而非仅瀑布流面板）
- **AND** 待唤醒文案 MUST 包含「胖宝」

#### Scenario: 回合状态不写在球旁

- **WHEN** 会话进入请说话或连接中
- **THEN** 该状态 MUST 出现在字幕区，并 MUST 使用与思考字幕相同的呼吸透明度
- **AND** 球旁或芯片旁 MUST NOT 再显示这句状态

### Requirement: 字幕区位置

Spoken and server text shown for the landscape voice session MUST appear in a bottom-upper subtitle region (approximately the lower half subtitle band), as toast-like overlay copy, without permanently occupying the identity rail. 横屏语音会话中展示的播报文案与服务端文案 MUST 出现在底部偏上的字幕区域（约半屏字幕带），以 toast 类浮层呈现，MUST NOT 永久占据身份栏。

#### Scenario: 字幕不贴物理底边独占

- **WHEN** 展示「我在」或 thinking/answer 字幕
- **THEN** 文案区域 MUST 位于屏幕底部偏上
- **AND** MUST NOT 替代事件网格为主内容

### Requirement: 喂养语音球逐步废弃（规划）

After landscape voice assistant ships as the primary voice entry, the feeding-page hold-to-talk voice orb MUST be treated as deprecated for product direction; this change MAY hide or soften the orb entry but is NOT required to delete all orb code in the same change. 横屏语音助手作为主语音入口上线后，喂养页按住说话语音球 MUST 在产品方向上视为废弃；本变更 MAY 隐藏或弱化球入口，但不要求同变更删除全部球代码。

#### Scenario: 文档化废弃

- **WHEN** 本变更新增横屏语音主路径
- **THEN** OpenSpec/任务 MUST 标明喂养球逐步废弃
- **AND** 完整拆除 MAY 留待后续 change

### Requirement: 横屏语音 MUST 在平放远场验收集上可识别小声

On **both Android and iOS**, when the device is placed **flat with the screen facing up**, the smart prediction page is in **landscape** and **foreground**, and the user speaks at approximately **2 meters** at **normal quiet volume** after wake, the client MUST achieve reliable ASR for a defined utterance set. Success MUST mean at least **8 of 10** fixed short Chinese test utterances produce usable `asr_partial` and semantically acceptable `asr_final` (or equivalent dialogue outcome) on each platform using representative devices. Wake-word detection at the same fixture MUST use the shared PCM capture configuration and the phrase 「胖宝」, without raising keyword scores. 在 **Android 与 iOS** 上，当设备 **平放且屏幕朝上**、智能预测页 **横屏且前台**、用户唤醒后于约 **2 米**以**正常小声**说话时，客户端 MUST 在定义的 utterance 集上可靠完成 ASR。成功 MUST 定义为：各平台代表机型上，固定 10 句中文短句中至少 **8 句**产生可用 `asr_partial` 与语义可接受的 `asr_final`（或等价对话结果）。同一场景下的唤醒词检测 MUST 使用共享 PCM 采集配置与「胖宝」，且 MUST NOT 调高关键词分数。

#### Scenario: Android 平放 2m 小声对话

- **WHEN** Android 代表机型平放屏朝上、预测横屏前台、用户约 2m 以正常小声说出测试句之一
- **THEN** 客户端 MUST 在 ≥8/10 句上产生可接受的 ASR 结果
- **AND** MUST NOT 因 5s 无有效音 idle 在用户尚未完成有效开口前过早退下（在已触发有效音的轮次）

#### Scenario: iOS 平放 2m 小声对话

- **WHEN** iOS 代表机型平放屏朝上、预测横屏前台、用户约 2m 以正常小声说出测试句之一
- **THEN** 客户端 MUST 在 ≥8/10 句上产生可接受的 ASR 结果

#### Scenario: 2m 小声唤醒

- **WHEN** 用户在上述平放 2m 场景以正常小声说出唤醒词「胖宝」
- **THEN** 客户端 MUST 在验收集上达到与对话段一致的唤醒成功率目标（≥8/10）
- **AND** KWS PCM 采集 MUST 与 chat 上送共用 `AppVoiceRecordConfig`
- **AND** MUST NOT 通过调高唤醒分数来达成该目标

### Requirement: Landscape prediction voice SHALL be gateable by compile-time flag

When `kPredictionLandscapeVoiceEnabled` is `false`, the smart prediction page in landscape MUST NOT mount the landscape voice lifecycle binder, MUST NOT show the listen chip or voice subtitle toast, and MUST NOT call `LandscapeVoiceController.activate` (including via `syncLandscapeVoiceLifecycle`) for prediction-visible landscape. The client MUST NOT request microphone permission solely for landscape prediction voice while the flag is off. When the flag is `true`, existing landscape wake / chat / chip behavior MUST remain available subject to platform constraints (non-web Android/iOS). The product shipping default for `kPredictionLandscapeVoiceEnabled` MUST be `true` (flip to `false` only for emergency disable).

当 `kPredictionLandscapeVoiceEnabled` 为 `false` 时，智能预测页横屏 MUST NOT 挂载语音生命周期 binder，MUST NOT 展示监听 chip 或语音字幕 toast，MUST NOT 对预测可见横屏调用 `activate`（含经 `syncLandscapeVoiceLifecycle`）；MUST NOT 仅因横屏预测语音在 flag 关闭时请求麦克风。flag 为 `true` 时，既有横屏唤醒/会话/chip 行为 MUST 在平台约束下仍可用。产品发版默认 `kPredictionLandscapeVoiceEnabled` MUST 为 `true`（仅紧急关闭时翻 `false`）。

#### Scenario: flag 关闭无横屏语音表面

- **WHEN** `kPredictionLandscapeVoiceEnabled == false` 且用户在预测页横屏
- **THEN** MUST NOT 展示左下监听 chip
- **AND** MUST NOT 展示语音字幕 toast
- **AND** MUST NOT 因进入该横屏预测会话而 activate KWS / chat

#### Scenario: flag 开启恢复横屏语音

- **WHEN** `kPredictionLandscapeVoiceEnabled == true` 且非 Web 的 Android/iOS 预测页横屏可见
- **THEN** 客户端 MUST 按既有契约 activate 并展示监听 chip

#### Scenario: 产品默认开启横屏语音

- **WHEN** 使用发版默认编译配置（未人为将横屏 flag 翻为 false）
- **THEN** `kPredictionLandscapeVoiceEnabled` MUST 为 `true`

### Requirement: 主壳回到前台 MUST 重建空闲唤醒流

When the home shell resumes and the shared prediction voice session is active but not inside an uplink listen, thinking window, or reply TTS playback, the client MUST rebuild the wake capture by stopping the chat mic if any, pausing wake listening so the existing PCM subscription is cleared, then resuming wake listening so a new stream is started. Calling resume alone while the previous subscription is still held MUST NOT count as this rebuild. If a turn-end restore is already performing this rebuild, a second call MUST NOT start another capture. 主壳回到前台且共享预测语音已激活、但不在上行聆听、思考窗或回复 TTS 播放中时，客户端 MUST 先停掉对话麦（若有），再 pause 唤醒监听以清掉既有 PCM 订阅，然后 resume 以启动新流。订阅仍在时只调用 resume MUST NOT 算完成重建。若话轮结束恢复已在做同一重建，第二次调用 MUST NOT 再开一路采集。

#### Scenario: 后台回来唤醒流已断

- **WHEN** 用户从后台回到主壳，语音会话仍激活且当前不在聆听、思考或 TTS
- **AND** 唤醒订阅对象还在，但系统侧麦克风流已经停止
- **THEN** 客户端 MUST 先 pause 再 resume
- **AND** 用户随后说出「胖宝」MUST 能再次命中

#### Scenario: 回合进行中不重建

- **WHEN** 主壳回到前台时用户仍处于上行聆听、思考窗或回复 TTS
- **THEN** 客户端 MUST NOT 为了重建唤醒流打断该回合
---
---
---
---
---
---

### Requirement: Ungranted soft activate MAY prepare chat WS without microphone

When prediction voice surface want is true, `deviceNo` is bound, and the microphone is not yet granted, the client MAY establish or reuse the `/voice/chat/ws` connection as part of soft activate, but MUST NOT start on-device wake-word listening and MUST NOT open a microphone capture stream until permission is granted via the listen-affordance path. Soft activate MUST NOT set the session「已拒绝」熔断 flag solely because permission is not yet granted (as opposed to user cancel / OS deny). 表面 want 为真、已绑定 `deviceNo` 且尚未授予麦克风时，客户端 MAY 在 soft activate 中建立或复用 `/voice/chat/ws`，但 MUST NOT 启动本地唤醒监听，MUST NOT 打开麦克风采集流，直至经监听入口授权成功。soft activate MUST NOT 仅因「尚未授权」而置会话拒绝熔断（与用户取消用途框 / 系统拒绝区分）。

#### Scenario: 未授权可预连通道

- **WHEN** 用户进入预测语音表面、已绑定宝宝、麦克风尚未授权
- **THEN** 客户端 MAY 连接或复用 `/voice/chat/ws`
- **AND** MUST NOT 启动对「胖宝」的本地唤醒监听
- **AND** MUST NOT 打开用于唤醒或上行的麦克风采集

#### Scenario: 授权后补启唤醒

- **WHEN** 用户在未授权 soft 会话中经监听入口完成用途框确认并获得系统麦克风授权
- **THEN** 客户端 MUST 启动本地唤醒监听（或等价地进入可听「胖宝」状态）

### Requirement: Prediction voice MUST re-activate when deviceNo arrives while surface wants session

While the prediction voice surface want is true (landscape prediction visible or portrait shell-voice surface, per existing lifecycle gates) and the shared voice session is not yet active because `deviceNo` was missing or empty at the first activate attempt, the client MUST attempt `LandscapeVoiceController.activate` again when `deviceNo` becomes a non-empty value (e.g. after local cache refresh or bind). The re-activate path MUST use the same microphone soft-check rules as surface-visible activate (MUST NOT prompt for microphone solely because `deviceNo` arrived). The client MUST NOT leave the listen affordance permanently showing the bind-baby caption after a non-empty `deviceNo` is available and surface want remains true. 当预测语音 surface want 为真，且因首次 activate 时 `deviceNo` 缺失/为空而未能激活会话时，客户端 MUST 在 `deviceNo` 变为非空后再次尝试 `activate`。补激活 MUST 遵循表面可见 soft-check 麦权规则（MUST NOT 仅因 dn 到达而弹用途框/系统申请）。在 dn 已非空且 surface want 仍为真时，MUST NOT 让监听入口永久停留在「绑定宝宝」类文案。

#### Scenario: 冷启 dn 晚到后补激活

- **WHEN** 用户进入预测语音表面时 `deviceNo` 尚为空，监听入口曾提示需绑定宝宝
- **AND** 随后本地 `deviceNo` 变为非空，且 surface want 仍为真
- **THEN** 客户端 MUST 再次调用 `activate`（或等价补激活）
- **AND** MUST NOT 在仅因 dn 到达时弹出麦克风用途框或系统权限申请

#### Scenario: 已授权则进入可唤醒

- **WHEN** 上述补激活发生且麦克风权限已授予
- **THEN** 客户端 MUST 进入可本地监听「胖宝」的状态（或等价 listening 就绪）
- **AND** 监听入口 MUST NOT 继续展示「绑定宝宝后可语音…」

#### Scenario: 未授权则 micDenied 点按路径

- **WHEN** 上述补激活发生且麦克风尚未授权
- **THEN** 客户端 MUST 进入未授权可读状态（可点按申请）
- **AND** MUST NOT 自动弹出用途框（遵循 soft-check）

#### Scenario: 离表面后 dn 到达不误开

- **WHEN** 预测语音 surface want 已为 false（已 deactivate）
- **AND** 随后 `deviceNo` 才变为非空
- **THEN** 客户端 MUST NOT 仅因此启动预测语音会话或开麦

### Requirement: Listen affordance tap MAY retry activate when session inactive with deviceNo

When the user taps the landscape listen chip or portrait voice ball while the prediction voice session is not active and a non-empty `deviceNo` is already available, the client MUST attempt to activate (or complete mic grant + arm wake per existing mic rules) rather than no-op. If `deviceNo` is still empty, the client MAY keep the bind-baby caption. 当用户点按监听入口且会话未激活、但 `deviceNo` 已非空时，客户端 MUST 尝试激活（或按既有麦权规则完成申请并武装唤醒），MUST NOT 无操作吞掉点按。若 dn 仍空，MAY 保持绑定提示。

#### Scenario: 未激活但已绑定点球补激活

- **WHEN** 预测语音会话未激活，`deviceNo` 已非空，用户点按监听 chip 或竖屏语音球
- **THEN** 客户端 MUST 尝试 activate 或等价补会话/麦权路径
---

### Requirement: Landscape dialogue start MUST request audio output modality

When starting a landscape prediction voice chat audio session (`start` after wake or listen-chip tap), the client MUST use `outputModality=audio` (explicitly or by documented default equivalent to audio) so the server synthesizes TTS. Portrait PTT MUST NOT reuse a stale text-modality session after rotating to landscape without an `end`→`start` retarget. 横屏对话 `start` MUST 为 audio 输出；旋转后 MUST NOT 沿用竖屏 text 会话窗。

#### Scenario: Landscape start is audio

- **WHEN** 用户在预测横屏开始一轮 chat `start`
- **THEN** 该 `start` MUST 使服务端按 audio 输出（可下发 `audio_chunk`/`audio_end`）

### Requirement: Landscape idle MUST restore on-device wake listening after a turn

After a landscape prediction voice turn returns to wake-waiting (chip-started or keyword-started), the client MUST restore on-device「胖宝」KWS listening while the landscape surface remains active. Tap-to-listen on the landscape chip MUST remain available whether or not KWS restore succeeded. If restore fails, the client MUST surface a short readable status and MUST log via `AppDebugLog` (`[LandscapeVoice]` / `[LandscapeKws]`). 横屏话轮回到待唤醒后 MUST 恢复「胖宝」KWS；点 chip MUST 仍可用；恢复失败 MUST 有可读状态与日志。

#### Scenario: Wake phrase works after chip turn

- **WHEN** 用户在横屏点 chip 完成一轮对话并回到待唤醒
- **AND** 横屏表面仍激活
- **THEN** 客户端 MUST 尝试恢复 KWS 监听
- **AND** 用户再说「胖宝」MUST 能再次进入开听（在 KWS 恢复成功的前提下）

#### Scenario: Chip still works if KWS restore fails

- **WHEN** `restoreWake` / KWS resume 失败
- **THEN** 用户点横屏监听 chip MUST 仍能开听
- **AND** status / 日志 MUST 表明唤醒恢复失败

<!-- migrated-from: prediction-next-clock-10m -->

### Requirement: Far-upcoming nextAt SHALL use estimated clock when remaining exceeds ten minutes

When a hot (non-demo) smart prediction card shows the next-occurrence countdown block and `nextAt` is still in the future, if the remaining duration until `nextAt` is **strictly greater than ten minutes**, the large time area MUST display only the estimated local clock for `nextAt` (same day-boundary formatting as today: today `HH:mm` without 「今天」; yesterday with 「昨天」; earlier days with month-day plus `HH:mm`), and MUST NOT display the live `H:MM:SS` countdown. When remaining duration is less than or equal to ten minutes and not overdue, the large time area MUST remain the live `H:MM:SS` countdown. When in estimated-clock mode for this far-upcoming reason OR because `nextAt` is overdue, the block title MUST be 「预计{eventName}时刻」; when showing live countdown (not overdue and remaining ≤ ten minutes), the title MUST remain 「距离下次{eventName}倒计时」. Appointment and non-appointment cards that share this block MUST behave the same. 剩余 **严格大于 10 分钟** MUST 只展示预估本地时刻；≤ 10 分钟且未逾期 MUST 为 `H:MM:SS`；标题语义随态切换。

#### Scenario: Remaining greater than ten minutes shows clock

- **WHEN** 热态卡有倒计时区块，`nextAt` 在未来，且剩余时长 &gt; 10 分钟
- **THEN** 主时间区 MUST 为预估本地时刻（非 `H:MM:SS`）
- **AND** 标题 MUST 为「预计{事件名}时刻」类文案

#### Scenario: Remaining at most ten minutes keeps countdown

- **WHEN** 热态卡有倒计时区块，`nextAt` 在未来，且剩余时长 ≤ 10 分钟
- **THEN** 主时间区 MUST 为向 `nextAt` 的 `H:MM:SS` 倒计时
- **AND** 标题 MUST 为「距离下次{事件名}倒计时」类文案

#### Scenario: Exactly ten minutes still countdown

- **WHEN** 剩余时长恰好等于 10 分钟且未逾期
- **THEN** 主时间区 MUST 仍为倒计时（阈值为严格大于 10 分钟）

### Requirement: Estimated clock digits SHALL NOT use countdown-enlarged type size

When the prediction card shows estimated-clock mode (overdue or remaining strictly greater than ten minutes), the `HH:mm` digits (and any date prefix) MUST NOT use the live-countdown enlarged type size (`countdownFontSize` / equivalent hero digit size). The clock typography MUST read as a normal time point (approximately caption/body scale), and MUST be visually smaller than the live `H:MM:SS` countdown digits on the same card layout. A date prefix, when present, MAY be slightly smaller than `HH:mm` but the pair MUST NOT appear as enlarged countdown numerals. 时刻态 MUST NOT 放大；字号 MUST 明显小于倒计时大号。

#### Scenario: Today clock not enlarged

- **WHEN** 时刻态展示落在本地今天的 `HH:mm`
- **THEN** 该 `HH:mm` MUST NOT 使用倒计时大号字号

#### Scenario: Prefixed clock not enlarged

- **WHEN** 时刻态展示带「昨天」或月日前缀的预估时刻
- **THEN** 前缀与 `HH:mm` MUST NOT 使用倒计时大号字号
- **AND** 前缀字号 MAY 小于 `HH:mm` 但仍同属非放大层级

### Requirement: Clock-mode soft TOD copy SHALL follow estimated-clock vs countdown with ten-minute threshold

When a hot non-appointment card is in estimated-clock mode (overdue or remaining &gt; ten minutes) and time-of-day low-confidence, the client MUST render a single title line「此刻把握不足 · 预计{eventName}时刻」and MUST NOT place the soft copy on a separate row. When in live countdown mode (not overdue and remaining ≤ ten minutes) and low-confidence, soft copy MUST stay on its own row above「距离下次{eventName}倒计时」. Appointment roots MUST NOT show the soft copy. 软标合并规则随 10 分钟时刻态阈值。

#### Scenario: Soft inline in clock mode over ten minutes

- **WHEN** 非预约卡剩余 &gt; 10 分钟处于时刻态且钟点把握不足
- **THEN** 标题 MUST 为单行「此刻把握不足 · 预计{事件名}时刻」
---
---
---
---
---

<!-- migrated-from: prediction-off-card-add -->

### Requirement: Forecast-off card tap MUST add event without supplement
On hot-state prediction event cards (logged-in, baby bound, not demo skeleton), when `forecastEnabled` is false and the card is not in active timing, a tap on the card body MUST open the feeding add flow with `EventRecordIntent.add`, including when `lastAt` is null. The client MUST NOT use `EventRecordIntent.supplement` for that tap. Forecast-off cards MUST still omit the「补充上一次」and interval-recall CTAs. The「上一次」label edit path MUST remain available independently of forecastEnabled. 热态关推演且非计时中时，点卡必须走 add（含无 lastAt），不得走 supplement；关推演仍不展示补齐/间隔 CTA；「上一次」编辑不受推演开关影响。

#### Scenario: Forecast off with lastAt taps card to add
- **WHEN** a hot card has forecastEnabled false, lastAt non-null, and is not active timing, and the user taps the card body
- **THEN** the client MUST start EventRecordIntent.add (not supplement, not no-op)

#### Scenario: Forecast off without lastAt taps card to add
- **WHEN** a hot card has forecastEnabled false, lastAt null, and is not active timing, and the user taps the card body
- **THEN** the client MUST start EventRecordIntent.add and MUST NOT start supplement onboarding

#### Scenario: Forecast on without lastAt still supplements
- **WHEN** a hot card has forecastEnabled true, lastAt null, and the user taps the card body (or「补充上一次」CTA)
- **THEN** the client MUST keep using EventRecordIntent.supplement as today

#### Scenario: Forecast off hides supplement CTAs
- **WHEN** a hot card has forecastEnabled false
- **THEN** the client MUST NOT show「补充上一次」or interval-recall CTAs on that card
---
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-portrait-voice-dock -->

### Requirement: Portrait voice dock host MUST be home shell

In portrait orientation, when `kPredictionPortraitVoiceEnabled` is true, the client MUST mount the EdgeDock portrait voice ball (and independent subtitle toast) on the home shell (`UcgHomeShell` or equivalent) above the home PageView, so the ball remains available on feeding, prediction, and UCG pages while the shell route is current. The smart prediction screen MUST NOT mount a second portrait EdgeDock instance. 竖屏 flag 开启时，贴边球与字幕 toast **必须** 挂在主壳 PageView 之上，喂养/预测/UCG 竖屏可见；预测页 **不得** 再挂第二颗竖屏球。

#### Scenario: 喂养页可见竖屏球

- **WHEN** `kPredictionPortraitVoiceEnabled` 为 true 且用户在主壳喂养页竖屏且主壳为当前路由
- **THEN** UI MUST 展示 EdgeDockShell 竖屏语音球

#### Scenario: 预测页无双球

- **WHEN** 用户在主壳预测页竖屏
- **THEN** 客户端 MUST 仅渲染一颗竖屏语音球（壳层宿主）
- **AND** MUST NOT 在 `SmartPredictionScreen` 内再挂一套竖屏 EdgeDock

### Requirement: Portrait voice activate MUST follow shell route currency

For portrait prediction voice, the client MUST treat session `want` as true only when the home shell remains the effective page surface (home shell `PageRoute` is not covered by another `PageRoute`), portrait orientation applies, `kPredictionPortraitVoiceEnabled` is true, platform is non-web Android/iOS, and other existing surface gates (e.g. unqualified UCG page) still pass. The client MUST NOT require the prediction PageView page to be visible for portrait activate.

The client MUST NOT deactivate portrait voice solely because a same-navigator **Overlay** modal (`PopupRoute` / `ModalBottomSheetRoute` / glass dialog via `showDialog` or equivalent) makes `ModalRoute.isCurrent` false on the home shell. Opening or dismissing feeding event catalog sheets, event record sheets, or in-shell glass confirms MUST NOT call `LandscapeVoiceController.deactivate` / `_tearDown` (including `wake.stop` that frees `KeywordSpotter` and chat `endSession(reason: teardown)`) and MUST NOT force a full KWS cold start (`KeywordSpotter` reconstruct / native encoder init) on dismiss.

When the user pushes a covering **`PageRoute`** over the home shell (settings, login, or other full page), the client MUST deactivate portrait voice. 竖屏会话 activate **必须** 以主壳 Page 级表面为准，**不得** 再要求预测页可见；**不得** 仅因 Overlay Modal 翻转 `isCurrent` 而 teardown / 全量重载 KWS；推入覆盖性 **PageRoute** 时 MUST deactivate。

#### Scenario: 切到喂养仍保持会话资格

- **WHEN** 竖屏 flag 开启且用户从预测滑到喂养（主壳仍为当前 Page，无其它 PageRoute 覆盖）
- **THEN** 客户端 MUST 保持或重新满足竖屏 `activate` 条件（不得因离开预测页而强制长期 deactivate）

#### Scenario: 推入设置后 deactivate

- **WHEN** 用户从主壳推入设置（或其它覆盖主壳的 **PageRoute**）
- **THEN** 客户端 MUST deactivate 竖屏预测语音会话

#### Scenario: 打开喂养 Overlay sheet 不得 teardown

- **WHEN** 竖屏预测语音已 activate，且用户打开喂养事件选择 / 记录 `showModalBottomSheet`（或等价 Overlay）
- **THEN** 客户端 MUST NOT 仅因此调用 `deactivate` / `_tearDown`
- **AND** MUST NOT 仅因此打印成对的 `endSession reason=teardown` 并释放 KeywordSpotter

#### Scenario: 关闭 Overlay 不得冷启动 KWS

- **WHEN** 用户关闭上述 Overlay（点外部、点 ✕ 或完成选择返回）
- **THEN** 客户端 MUST NOT 因关闭而再次 `activate` 触发的全量 `KeywordSpotter` 重建（native InitEncoder 冷路径）
- **AND** 若会话在打开 Overlay 前已 active，关闭后 MUST 保持会话热态（无需整模重载）

### Requirement: Portrait voice MUST hide on unqualified UCG page

When the home PageView current page is UCG and UCG eligibility is not qualified, the client MUST NOT show the portrait voice EdgeDock (or portrait voice subtitle toast) above the UCG feature lock, and MUST NOT keep portrait voice activated solely for that locked page. 当前页为 UCG 且未合格时 **必须** 藏竖屏球与字幕，且 **不得** 仅因锁页而保持 activate。

#### Scenario: 未合格 UCG 无球

- **WHEN** 用户滑到 UCG 页且资格未合格
- **THEN** UI MUST NOT 展示竖屏语音球叠在 FeatureLockOverlay 上
- **AND** 客户端 MUST deactivate 或等效停止竖屏预测语音会话

### Requirement: Portrait voice Overlay dismiss MUST NOT hitch from KWS reload

When portrait prediction voice is enabled and active on the home shell, dismissing an in-shell Overlay used for feeding event add/edit (catalog picker or record sheet) MUST NOT block the UI isolate with sherpa-onnx KeywordSpotter reconstruction. The client SHALL keep KWS warm across such Overlay open/close cycles. 竖屏已激活时，关闭喂养 Overlay **必须不得** 因 KWS 全量重建卡住 UI isolate；开闭 Overlay 周期内 KWS **应当** 保持热态。

#### Scenario: 关 sheet 无 InitEncoder 冷启动

- **WHEN** 竖屏语音已就绪，用户打开再关闭喂养玻璃 sheet
- **THEN** 正常路径 MUST NOT 在关闭瞬间出现因新建 KeywordSpotter 导致的主线程卡顿（logcat 不得出现与本次关闭成对的 InitEncoder 冷启动）
- **AND** sheet 关闭动画 MUST 可在不被 KWS 重载阻塞的情况下进行
---
---
---
---
---
---

### Requirement: Portrait surface activate MUST soft-check mic without prompting

When `kPredictionPortraitVoiceEnabled` is true and portrait shell-voice surface want becomes true, the client MUST still call `LandscapeVoiceController.activate` (via `syncLandscapeVoiceLifecycle` or equivalent) per the existing portrait activate requirement, but that activate path MUST only soft-check whether the microphone is already granted. If not granted, the client MUST NOT show the mic rationale dialog and MUST NOT request OS microphone permission solely because the portrait surface became visible. The portrait voice ball tap MUST be a valid trigger for the full rationale + OS request path defined by `prediction-landscape-voice`. 当竖屏 flag 开启且竖屏壳层 surface want 为真时，客户端 MUST 仍按既有要求调用 `activate`，但该路径 MUST 仅 soft-check 麦克风是否已授权；未授权时 MUST NOT 仅因竖屏表面可见而展示用途框或申请系统权限。竖屏语音球点按 MUST 可作为 `prediction-landscape-voice` 所定义的完整用途框 + 系统申请触发入口。

#### Scenario: 竖屏进表面未授权不弹麦权

- **WHEN** `kPredictionPortraitVoiceEnabled == true`，用户处于主壳竖屏语音表面，且麦克风尚未授权
- **THEN** 客户端 MUST 调用 `activate`（含经 lifecycle）
- **AND** MUST NOT 展示麦克风用途说明弹框
- **AND** MUST NOT 发起系统麦克风权限申请

#### Scenario: 点竖屏球才可申请

- **WHEN** 用户点按竖屏预测语音球，且麦克风尚未授权，且本会话未处于拒绝熔断
- **THEN** 客户端 MUST 展示用途说明弹框（确认后发起系统申请）
- **AND** MUST NOT 在用户确认前直接发起系统申请

### Requirement: Portrait shell voice MUST share deviceNo re-activate behavior

When portrait prediction voice surface want is true on the home shell, late arrival of a non-empty `deviceNo` MUST trigger the same re-activate behavior required by `prediction-landscape-voice` for the shared `LandscapeVoiceController`. The portrait voice ball MUST NOT remain stuck on the bind-baby caption after `deviceNo` is available while portrait surface want remains true. 主壳竖屏语音 surface want 为真时，非空 `deviceNo` 晚到 MUST 触发与 `prediction-landscape-voice` 相同的共享 controller 补激活；在 dn 已可用且竖屏 surface want 仍为真时，竖屏球 MUST NOT 永久停在绑定宝宝文案。

#### Scenario: 竖屏冷启 dn 晚到

- **WHEN** 主壳竖屏语音表面首帧 activate 时 `deviceNo` 为空，随后变为非空，且竖屏 surface want 仍为真
- **THEN** 客户端 MUST 补激活共享预测语音会话
- **AND** 竖屏球 MUST NOT 继续仅显示「绑定宝宝后可语音…」作为终态
---

### Requirement: Portrait prediction MUST NOT show an EdgeDock voice ball

On the home shell in **portrait**, the client MUST NOT present a prediction-voice `EdgeDockShell` ball (`PredictionVoiceEdgeDock` or equivalent), MUST NOT keep `kPredictionPortraitVoiceEnabled` (or equivalent) as a shipping gate for that ball, and MUST NOT activate wake-word listening solely because the home shell is visible in portrait. Portrait hands-free/record voice entry MUST be the go-record pill long-press PTT described by `prediction-fab-hold-voice` / `prediction-go-record-fab`. **Landscape** prediction voice (fixed listen chip + KWS) MUST remain available independently.

主壳竖屏 MUST NOT 展示预测语音贴边球，MUST NOT 再以 portrait 编译开关作为该球发版门禁，MUST NOT 仅因竖屏壳可见而启唤醒；竖屏语音入口 MUST 为「去记录」长按 PTT。横屏语音 MUST 不受影响。

#### Scenario: No portrait dock

- **WHEN** 用户在主壳竖屏预测相关表面
- **THEN** UI MUST NOT 展示可拖动的预测语音 EdgeDock 球
- **AND** MUST NOT 因竖屏壳可见而启动「胖宝」唤醒监听

#### Scenario: Landscape chip unaffected

- **WHEN** 用户在智能预测页横屏且语音入口可见
- **THEN** UI MUST 仍可展示固定监听 chip（按 `prediction-landscape-voice`）

<!-- migrated-from: prediction-range-history -->

### Requirement: Client SHALL load seven-day history via range API into an isolated store

The client SHALL fetch feeding history for the local calendar window from the start of `(today - 6 days)` through `now` using `GET /device/history/api/filter` (empty `eventIds`, `startTime`/`endTime` Unix seconds, `limit` up to 500) and, when a single response is truncated at the limit, MUST continue with `GET /device/history/api/v2/list` for the same window until the window is exhausted or a circuit-break applies. Results MUST be held in a Riverpod store distinct from `homeHistoryProvider`. The client MUST NOT merge this fetch into the feeding home pagination state (`items` / `highestPageLoaded` used by the home history list).

客户端 **必须** 用 range 接口拉取本地近 7 日历史并放入与 `homeHistoryProvider` **隔离** 的 store；触达 filter 上限时 **必须** 用 v2/list 补全；**不得** 写入喂养分页状态。

#### Scenario: 进页拉取 filter

- **WHEN** 预测消费方首次需要近 7 日历史且 range store 未就绪
- **THEN** 客户端 MUST 请求 `GET /device/history/api/filter`（或等价封装）并带上近 7 日 `startTime`/`endTime`
- **AND** MUST NOT 为此调用喂养列表的 `loadNextHistoryPage` / `refreshFromRemote`

#### Scenario: 500 条截断后补页

- **WHEN** filter 返回条数等于约定上限（500）
- **THEN** 客户端 MUST 使用同时间窗的 `GET /device/history/api/v2/list` 继续分页直至无更多或熔断

#### Scenario: 不污染喂养分页

- **WHEN** range 拉取成功
- **THEN** 喂养 `homeHistoryProvider.highestPageLoaded` 与列表 items 深度 MUST NOT 仅因该拉取而被截断或替换为 range 结果

### Requirement: Prediction UI and widget SHALL share the range history store

Smart prediction page rows/charts, the feeding-home prediction tip bar, and desktop widget prediction (`predictAllUpcoming` / equivalent) SHALL read history for prediction from the isolated seven-day range store (not from feeding-home pagination depth). While a range fetch is in flight for that consumer, prediction chart areas that depend on the window MUST show a loading affordance instead of a final empty-window state caused solely by unloaded range data.

预测页、喂养顶栏贴士、桌面小组件预测 **必须** 共用该 7 日 store；range 拉取中图区 **必须** 显示加载中。

#### Scenario: 预测与小组件同源

- **WHEN** range store 已成功加载同一份 7 日列表
- **THEN** 预测页与小组件用于 `predictAllUpcoming` 的 history 输入 MUST 来自该 store（允许各自再叠加 skip / 推演开关过滤）

#### Scenario: 拉取中图区 loading

- **WHEN** 用户在智能预测页且 range 拉取尚未完成
- **THEN** 推演开启事件的折线区域 MUST 显示加载中

### Requirement: Range history fetch SHALL obey side-effect HTTP governance

Ensure/refetch of the seven-day range store triggered by navigation, widget sync, or history mutations MUST use single-flight deduplication, MUST circuit-break after repeated consecutive failures in the same session until logout or explicit retry, and MUST NOT start unbounded automatic retries from Riverpod provider construction alone.

range 拉取 **必须** single-flight、失败熔断，且 **不得** 在 provider 构造时无防护地无限自动重试。

#### Scenario: single-flight

- **WHEN** 预测页与小组件 sync 同时 ensure range
- **THEN** 客户端 MUST 仅运行一个 in-flight range 拉取 Future
- **AND** 后续调用 MUST await 同一 Future

#### Scenario: 历史变更后重拉

- **WHEN** 本地喂养历史因 create/update/delete（含 WS）发生变化
- **THEN** 客户端 MUST 使 range store 失效并 single-flight 重新拉取（MAY 短防抖）
- **AND** MUST NOT 将 range 结果写回喂养分页 items 作为唯一真相源

### Requirement: Range history fetch SHALL NOT succeed as empty when deviceNo is unavailable

When the client lacks a usable local `deviceNo` for authenticated history APIs, attempts to load the seven-day prediction range (filter / v2 list or equivalent wrappers) MUST NOT be treated as a successful empty result. The client MUST NOT mark the range store `ready` with an empty item list solely because `deviceNo` was missing. After login, ensure/load paths MUST attempt to refresh local `deviceNo` from persistence before calling the network; if `deviceNo` remains unavailable, the load MUST fail or defer without locking a successful empty ready state.

本地无可用 `deviceNo` 时，近 7 日 range 拉取 **不得** 被当成成功空列表，**不得** 仅因此将 store 标为 `ready` 且 items 为空。已登录 ensure **必须** 先尝试从本地持久化刷新 `deviceNo`；仍无则失败或推迟，**不得** 锁死假成功空态。

#### Scenario: deviceNo 空不标 ready

- **WHEN** 已登录但内存中 `deviceNo` 不可用且尚未从本地缓存刷新成功
- **AND** 触发 range ensure / filter 封装
- **THEN** 客户端 MUST NOT 将 range store 标记为成功 ready 且 items 为空
- **AND** MUST NOT 把「无 deviceNo」路径记为与「窗内确无记录」相同的成功空拉取

#### Scenario: ensure 前刷新 deviceNo

- **WHEN** 已登录用户触发 range ensure 且当前 `deviceNo` 为空
- **THEN** 客户端 MUST 先尝试 `deviceNo` 本地 refresh（或等价读缓存）
- **AND** 若 refresh 后已有 `deviceNo`，MUST 再发起 filter（或等价）网络拉取

### Requirement: Range ensure SHALL retry when ready-empty but deviceNo becomes available

If the range store is already marked ready with an empty item list, and a usable `deviceNo` is now available, a subsequent ensure (including when opening the smart prediction page) MUST force a refetch instead of skipping solely because ready is true. A refetch that returns a genuine empty window MAY remain ready-empty.

若 range 已 ready 且 items 为空、但此时已有可用 `deviceNo`，后续 ensure（含进入智能预测页）**必须** 强制重拉，**不得** 仅因 ready 跳过。窗内确无记录时允许仍为空。

#### Scenario: 进页自愈假空

- **WHEN** range store 为 ready、items 为空，且本地已有非空 `deviceNo`
- **AND** 用户打开智能预测页（或其它消费方 ensure）
- **THEN** 客户端 MUST 重新请求近 7 日 range（filter 或等价）
- **AND** MUST NOT 因先前 ready 标志而跳过该次拉取

### Requirement: Successful range history load SHALL schedule home widget sync

After the seven-day range store successfully loads or refetches items and sets `ready` to true, the client MUST schedule a single-flight home widget sync so desktop predictions reflect the new range data. This callback MUST NOT bypass existing widget sync single-flight deduplication and MUST NOT trigger additional HTTP beyond the completed range fetch.

7 日 range 拉取或重拉成功并 ready 后，客户端 **必须** 调度 single-flight 小组件 sync，使桌面预测反映最新 range；**不得** 因此额外发起 HTTP。

#### Scenario: ensureLoaded 成功写 state

- **WHEN** `PredictionRangeHistoryNotifier` 完成 `_loadImpl` 并写入非 loading 的 ready state
- **THEN** 客户端 MUST `scheduleHomeWidgetSync`（或等价 unawaited 调用）

#### Scenario: debounce 重拉成功

- **WHEN** 历史变更经 debounce 触发 `ensureLoaded(force: true)` 并成功更新 items
- **THEN** 客户端 MUST 再次 schedule widget sync

#### Scenario: 与 range single-flight 共存

- **WHEN** 多个 consumer 同时 await 同一 range ensure Future
- **THEN** widget sync MUST 至多在 range 成功边界触发一次（或经 widget sync loop 合并连续触发）
---
---

### Requirement: User explicit range retry SHALL reset the failure circuit counter

When the user initiates an explicit retry of the seven-day prediction range load from the smart prediction page pull-to-refresh path (or an equivalent documented user retry), the client MUST reset the session consecutive-failure circuit counter for the range store to zero before starting that force reload. After the reset, the force reload MUST proceed even if the circuit was previously open. Automatic ensure paths that are not user-explicit retries MUST continue to respect an open circuit (skip non-force ensure while open) until logout, successful load (which clears the counter), or another explicit user retry.

用户从预测页下拉（或文档约定的等价显式重试）重拉 range 时，客户端 **必须** 在 force 拉取前将会话内连续失败熔断计数清零；清零后本次 force **必须** 可执行。非用户显式重试的自动 ensure **必须** 继续遵守熔断（非 force 且已开路则 skip），直至登出、成功拉取清零、或再次显式重试。

#### Scenario: 下拉前清零熔断

- **WHEN** range 连续失败已达熔断阈值（circuit open）
- **AND** 用户在预测页完成一次下拉刷新
- **THEN** 客户端 MUST 在发起该次 range force 拉取前将连续失败计数重置为 0
- **AND** MUST 仍执行该次 force 拉取（不得因「曾熔断」而跳过本次用户重试）

#### Scenario: 自动 ensure 仍尊重熔断

- **WHEN** range circuit 仍 open（用户尚未显式重试且尚未成功拉取）
- **AND** 非 force 的自动 ensure 被触发（例如进页幂等 ensure 且非 force）
- **THEN** 客户端 MUST 跳过该次网络拉取（既有熔断语义）
---
---
---
---
---
---
---

<!-- migrated-from: prediction-recall-card-nav -->

### Requirement: Recall onboarding SHALL offer previous-card back with per-root drafts

On event cards after the first, while the thinking overlay is not showing and the current page is not the finale, the client MUST show a bottom-left control labeled to the effect of「上一步」. Activating it MUST navigate programmatically to the previous root card’s **form** (MUST NOT replay that card’s thinking overlay) and MUST restore that root’s in-session draft for last-occurrence time and interval. The first event card, the thinking overlay, and the finale page MUST NOT show「上一步」. Changing pages MUST NOT reset an already captured draft for a root back to the card’s first-visit defaults.

量身定做在非首张事件卡、且非思考盖层、且非收尾页时，**必须**在左下展示「上一步」；点按 **必须**程序回到上一张**表单**（**不得**重播该卡思考）并恢复该根会话内草稿。第一张事件卡、思考播放中、收尾页 **不得**展示上一步。切页 **不得**把已有草稿打回该根首次默认值。

#### Scenario: 第二张卡上一步回到上一张表单

- **WHEN** 用户在第 2 张或之后的事件卡表单上点「上一步」
- **THEN** 客户端 MUST 回到上一根事件的表单页
- **AND** MUST 恢复该根已填的上次时间与间隔
- **AND** MUST NOT 自动播放上一张的思考盖层

#### Scenario: 第一张卡无上一步

- **WHEN** 当前为队列中第一张事件卡的表单
- **THEN** UI MUST NOT 展示「上一步」

#### Scenario: 思考中与收尾无上一步

- **WHEN** 正在播放思考盖层，或当前为收尾页
- **THEN** UI MUST NOT 展示「上一步」

### Requirement: Recall skip SHALL sit on the event-name row

While an event card form is visible (thinking overlay not showing), the client MUST show a skip control on the same row as the root event name, trailing on the right, labeled exactly「跳过」(MUST NOT keep the long copy「不记得了，跳过」in the bottom-left). Skip semantics remain: disable forecast for that root, do not play long thinking, advance to the next card or finale.

事件卡表单可见（非思考盖层）时，客户端 **必须**在根事件名同一行右侧展示文案恰为「跳过」的控件，**不得**再把「不记得了，跳过」放在左下。跳过语义仍为：关闭该根推演、不播长思考、进入下一卡或收尾。

#### Scenario: 跳过与事件名同行

- **WHEN** 渲染某一根事件的量身定做表单卡
- **THEN** 「跳过」MUST 与事件名同一行且位于右侧
- **AND** 底栏左侧 MUST NOT 再使用「不记得了，跳过」文案

### Requirement: Confirm SHALL re-enable forecast for that root

When the user successfully confirms a recall card (draft accepted and seed written), the client MUST set that root’s forecast enabled (same persistence as the prediction forecast toggle), even if the user had previously skipped the same root in this session.

用户成功确认一卡（草稿被接受并写入种子）时，客户端 **必须**将该根推演设为开启（与预测推演开关同一持久化），即使本会话曾跳过该根。

#### Scenario: 先跳过再确认恢复推演

- **WHEN** 用户对根事件 A 先跳过，再经上一步回到 A 并成功确认
- **THEN** A 的推演 MUST 为开启（持久化）
- **AND** A 的回忆种子 MUST 已写入

### Requirement: Unmodified recall form SHALL block confirm with a hint

When the user activates「确认」on an event card, the client MUST compare the current last-occurrence time (to the minute) and interval with that root’s first-visit default snapshot. If neither value differs, the client MUST NOT write a seed, MUST NOT play thinking, and MUST show small red hint copy exactly「请认真回忆事件」above the confirm button. After the user changes time or interval away from that snapshot, the hint MUST be cleared and a subsequent confirm MAY proceed (subject to existing interval minimum rules).

用户点「确认」时，客户端 **必须**把当前上次时刻（到分钟）与间隔对照该根首次进入时的默认快照；若两者都未改变，**不得**写种子、**不得**播思考，并 **必须**在确认按钮上方以小红字展示「请认真回忆事件」。时间或间隔相对快照改变后 **必须**清除该提示，之后的确认 **可**继续（仍受既有最短间隔约束）。

#### Scenario: 未改默认则拦截并提示

- **WHEN** 用户未改上次时间与间隔（仍为该根首次默认）并点确认
- **THEN** 客户端 MUST NOT 写入回忆种子
- **AND** MUST NOT 进入思考盖层
- **AND** UI MUST 在确认按钮上方展示「请认真回忆事件」

#### Scenario: 改过后确认可通过

- **WHEN** 用户已将上次时间或间隔改为与首次默认不同的值并点确认
- **THEN** 客户端 MUST NOT 仅因「请认真回忆事件」拦截
- **AND** MUST 按既有规则写种子并进入思考（间隔过短等既有错误仍可拦截）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-recall-card-ux -->

### Requirement: Recall thinking completion SHALL auto-advance to the next card

After the user confirms a prediction-recall onboarding card and the thinking typewriter finishes rendering its full copy, the client MUST automatically advance to the next root card or the finale page within a short delay (approximately 400ms) without requiring a separate「继续」tap. While typing is in progress, the user MAY skip the animation; after the full text is shown, advance MUST still occur automatically under the same rule.

用户确认量身定做单卡且思考打字机播完全文后，客户端 **必须** 在短延迟（约 400ms）内自动进入下一根事件卡或收尾页，**不得**依赖另点「继续」。打字中 **可** 跳过动画；全文展示后 **必须** 仍按同一规则自动前进。

#### Scenario: 思考播完自动下一卡

- **WHEN** 思考文案已全部展示且当前不是收尾页
- **THEN** 在约 400ms 内客户端 MUST 自动切换到下一页（下一根或收尾）

#### Scenario: 跳过动画后仍自动前进

- **WHEN** 用户在打字未完成时跳过动画使全文立刻显示
- **THEN** 客户端 MUST 仍自动前进到下一页（不得永久停在思考盖层）

### Requirement: Recall card SHALL show child events as read-only containment

On each prediction-recall onboarding root card, when the catalog has one or more real child events under that root, the client MUST show a read-only section titled to the effect of「该事件包含」listing those children. Each listed child MUST show that child’s `EventLogo` (or equivalent event logo widget) beside its name. The section MUST NOT use button morphology (`Chip`, `ChoiceChip`, `InkWell` tap targets, or equivalent selectable chips). The client MUST NOT require the user to select a specific child. When the root has no children, that section MUST NOT be shown. The recall seed written on confirm MUST use the root event id as `leafEventId` (MUST NOT depend on a user-selected leaf).

量身定做根卡片在存在真实子事件时 **必须** 只读展示「该事件包含」；每条子事件 **必须** 在名称旁展示该子事件 logo，**不得** 使用 `Chip` / `ChoiceChip` / 可点 InkWell 等按钮形态，**不得** 强制用户选择某一种；无子事件时 **不得** 展示该区块；确认写入种子时 `leafEventId` **必须** 为根事件 id。

#### Scenario: 有子事件只读展示

- **WHEN** 当前根在目录中有至少一个子事件
- **THEN** 卡片 MUST 展示「该事件包含」及子事件名称，且 MUST NOT 提供可选中态

#### Scenario: 子事件带 logo 且非按钮

- **WHEN** 「该事件包含」区正在展示子事件
- **THEN** 每个子事件 MUST 显示其事件 logo 与名称
- **AND** UI MUST NOT 以 Material Chip / ChoiceChip 或等价可点按钮形态展示这些子事件

#### Scenario: 无子事件隐藏

- **WHEN** 当前根没有子事件
- **THEN** UI MUST NOT 展示「该事件包含 / 当时是哪一种」区块

### Requirement: Recall card SHALL show event logo and event-tinted glass

Each prediction-recall onboarding event card MUST show the root event’s logo to the left of the event name, and MUST tint the floating card glass using that event’s brand color (`resolveEventColor` or equivalent) via the modal glass `eventAccent` path, rather than only the theme primary.

量身定做事件卡 **必须** 在事件名左侧展示根事件 logo，且浮卡玻璃 **必须** 以该事件品牌色作 accent 渐变，**不得** 仅用主题 primary。

#### Scenario: logo 与事件色

- **WHEN** 渲染某一根事件的量身定做卡片
- **THEN** 标题行 MUST 含该事件 logo，且卡片外壳 MUST 使用该事件色 accent
---
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-recall-onboarding -->

### Requirement: Each recall card SHALL collect last time interval and leaf by controls only

Each card SHALL let the user select: (1) last occurrence time to the minute via the glass last-time picker（for `time` event types, the prompt MUST mean last **end** time）; (2) typical interval via wheel with minimum at least 15 minutes. Child events, when shown, MUST follow the read-only containment rules of `prediction-recall-card-ux` (MUST NOT collect a selected leaf via buttons). The card MUST offer skip on the event-name row as specified by `prediction-recall-card-nav`. The UI MUST NOT require free-text keyboard input for these fields.

每卡 **必须** 用滚轮/玻璃选择器采集上次时刻（到分钟；`time` 型为上次结束）与间隔（≥15 分钟）；子事件展示 **必须** 遵循 `prediction-recall-card-ux` 只读包含规则（**不得** 再用按钮采集叶子）。卡片 **必须** 按 `prediction-recall-card-nav` 在事件名行提供跳过。**不得** 要求键盘手输上述字段。

#### Scenario: 禁止手输

- **WHEN** 用户在回忆卡上操作
- **THEN** UI MUST NOT 出现用于填写上次时间/间隔/叶子的文本输入框

#### Scenario: 不再用按钮选叶子

- **WHEN** 当前根有或没有子事件
- **THEN** 卡片 MUST NOT 要求用户用按钮/Chip 选中某个叶子才能确认

### Requirement: Skip SHALL disable forecast for that root without long thinking

When the user skips a card via the title-row「跳过」control, the client MUST disable forecast for that root event (same persistence as prediction forecast toggle), MUST NOT play the long per-card thinking typewriter for that skip, and MUST advance to the next queue item (or finale if none remain).

用户通过标题行「跳过」跳过卡时，客户端 **必须** 关闭该根推演、**不得** 播放该卡长思考逐字动画，并 **必须** 进入下一队列项或收尾。

#### Scenario: 跳过关推演

- **WHEN** 用户在根事件 A 的卡片上选择跳过
- **THEN** A 的推演 MUST 被关闭（持久化）
- **AND** MUST NOT 播放结合 A 填写内容的长思考逐字
- **AND** 引导 MUST 进入下一缺口卡或收尾

### Requirement: Completing a card SHALL play slow typewriter thinking then continue

After the user confirms a filled card, the client MUST play a thinking script that interpolates that card’s selected event name, leaf name, last time, and interval, revealed character-by-character at a deliberately slow pace. After that segment finishes, the client MUST proceed to the next gap card, or to the finale CTA when the queue is empty.

用户确认一卡后，客户端 **必须** 慢速逐字播放插值该卡内容的思考文案，然后进入下一缺口卡；队列空则进入收尾 CTA。

#### Scenario: 逐卡思考

- **WHEN** 用户为根事件 A 确认上次时刻、间隔与叶子
- **THEN** UI MUST 展示包含 A 名称/叶子/时间/间隔信息的逐字思考文案
- **AND** 播放结束后 MUST 进入下一缺口卡或收尾

### Requirement: Finale CTA SHALL reveal normal prediction UI

When the gap queue is exhausted, the client SHALL show a short finale and a primary CTA「体验胖宝智能预测」(or equivalent). Activating the CTA MUST dismiss the onboarding layer and show the normal smart prediction content driven by merged history and seeds. If the user later returns and new root gaps exist, the onboarding MUST be allowed to appear again.

队列耗尽后 **必须** 展示收尾与 CTA；点击后 **必须** 关闭引导并展示正常预测；日后若再出现缺口 **必须** 允许再次引导。

#### Scenario: CTA 进入预测

- **WHEN** 用户完成队列并点击「体验胖宝智能预测」
- **THEN** 量身定做层 MUST 关闭
- **AND** 智能预测页 MUST 展示正常预测内容（含可用种子/历史合并结果）

### Requirement: Childless root recall card SHALL show only the root control

When a catalog root event has no child events, the recall card for that root SHALL present only a single control for the root itself (MUST NOT present an empty multi-leaf chooser).

无子节点的根事件回忆卡 **必须** 仅展示根自身一钮。

#### Scenario: 无子根单钮

- **WHEN** 当前量身定做卡片对应的根在目录中无子事件
- **THEN** UI MUST 仅展示该根自身的一个选择控件

### Requirement: Bound empty history MUST NOT auto-present recall onboarding Dialog

When the user is bound and prediction-range real history is empty (or any other gap condition), the client MUST NOT automatically present the量身定做 / recall onboarding Dialog, soft-reopen it after mask dismiss, or reopen it from an empty-state「回忆宝宝习惯」control. Fill flows MUST use hot catalog-complete prediction cards with「补充上一次」(and appointment「补充下次」where applicable) and MUST NOT rely on「补充大概多久一次」or recall-seed interval entry. 已绑定且预测 range 真历史为空（或其它缺口）时，客户端 MUST NOT 自动展示量身定做 Dialog，MUST NOT 遮罩软关后再弹，MUST NOT 经空态「回忆宝宝习惯」重开。补齐 MUST 走热态卡「补充上一次」（预约则「补充下次」），MUST NOT 依赖「补充大概多久一次」或回忆种子入口。

#### Scenario: 空库不弹 Dialog

- **WHEN** 用户已绑定、range 就绪且真历史为空，进入智能预测页
- **THEN** UI MUST NOT 自动展示量身定做 Dialog
- **AND** MUST 展示目录完备热态预测卡

#### Scenario: 无空态再开

- **WHEN** 用户在空历史热态预测页操作
- **THEN** 客户端 MUST NOT 提供仅用于重开量身定做 Dialog 的「回忆宝宝习惯」主空态 CTA

#### Scenario: 补齐不走间隔种子

- **WHEN** 热态卡需要用户补齐缺口
- **THEN** UI MAY 展示「补充上一次」或预约「补充下次」
- **AND** MUST NOT 展示「补充大概多久一次」

### Requirement: Recall onboarding MUST NOT write interval seeds

If any residual recall-onboarding UI remains reachable, it MUST NOT upsert `PredictionRecallSeed` or present「大概多久一次」as a seed-writing control. Prefer deleting unreachable onboarding panel code. 若仍有可达的量身定做 UI，MUST NOT upsert 回忆种子，MUST NOT 展示写种子的「大概多久一次」。不可达代码优先删除。

#### Scenario: 无写种子控件

- **WHEN** 审计客户端预测相关 UI
- **THEN** MUST NOT 存在确认后写入 `PredictionRecallSeed` 的「大概多久一次」控件
---

<!-- migrated-from: prediction-recall-per-card-interval -->

### Requirement: Appointment cards MUST keep next-trigger supplement without interval recall

For appointment prediction cards, the client MUST present next-trigger-time supplement/edit via the dedicated next-appointment sheet and MUST NOT use per-card interval recall. Non-appointment cards MUST NOT present interval-recall CTAs. 预约卡 MUST 以专用「补充下次」sheet 为主路径且 MUST NOT 走间隔回忆；非预约卡 MUST NOT 展示间隔回忆 CTA。

#### Scenario: Appointment card opens next-time editor

- **WHEN** 用户在预约预测卡上发起「补充下次」类操作
- **THEN** 客户端 MUST 进入专用下一次预约 sheet
- **AND** MUST NOT 打开「大概多久一次」间隔 picker

#### Scenario: Non-appointment has no interval CTA

- **WHEN** 非预约热态卡无亲和预测且有真 lastAt
- **THEN** 客户端 MUST NOT 展示「补充大概多久一次」
---

<!-- migrated-from: prediction-recall-pickers -->

### Requirement: Prediction recall last-time picker SHALL use glass date/time atoms

When the user picks the last occurrence/end time during prediction recall onboarding, the client MUST present a **single** glass adaptive bottom sheet (same family as add-event / history time sheets). The sheet MUST default to clock-time wheels (hour and minute). The top-left control MUST show the current time of day and, when activated, MUST switch the middle wheels to calendar-date mode (and MUST allow switching back to time). Confirming MUST write a combined `DateTime` not after now. The client MUST NOT require a separate date sheet followed by a separate time sheet, and MUST NOT use the system white `CupertinoDatePicker` modal popup for this path.

量身定做选择上次发生/结束时间时，客户端 **必须** 打开**一层**与添加事件/历史编辑同族的玻璃底部 Sheet；**必须** 默认展示时分滚轮；左上角 **必须** 为当前时分，点按 **必须** 把中部切换为日期滚轮（并 **必须** 能切回时分）；确认 **必须** 写出不晚于当前时刻的完整日期时间。**不得** 再拆成先日期 Sheet 再时分 Sheet，**不得** 走系统白底 `CupertinoDatePicker` popup。

#### Scenario: 打开上次时间选择

- **WHEN** 用户在量身定做卡片点击上次时间入口
- **THEN** UI MUST 打开单层玻璃 Sheet，且 MUST 默认显示时分滚轮
- **AND** MUST NOT 使用系统白底 DatePicker popup
- **AND** MUST NOT 先弹出独立日期 Sheet 再弹出独立时分 Sheet

#### Scenario: 左上角切换日期

- **WHEN** 该 Sheet 处于时分模式且用户点击左上角时分控件
- **THEN** 中部滚轮 MUST 切换为日期选择
- **AND** 用户 MUST 能再切回时分模式

#### Scenario: 确认上次时间

- **WHEN** 用户确认所选日期与时刻
- **THEN** 卡片时间展示 MUST 更新，且所选时刻 MUST NOT 晚于确认时的当前时间
---
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-recall-seeds -->

### Requirement: Different roots SHALL allow seed interval and affinity prediction to coexist

The client SHALL evaluate recall-seed retention and affinity readiness **per catalog root**. Affinity becoming ready on root B MUST NOT clear or invalidate root A’s seed, and MUST NOT prevent root A from displaying a seed-based nextAt when the display rail requires seeds.

不同事件根 MUST 可同时存在固定间隔种子与亲和算法预测；B 达标 MUST NOT 破坏 A 的种子展示。

#### Scenario: A 种子 B 算法

- **WHEN** 根 B 亲和可产出 nextAt，根 A 仅有有效种子且亲和尚不可产出
- **THEN** A 的种子 MUST 仍保留（在展示未 entitle 或 A 仍依赖种子时）
- **AND** A 的展示轨 MUST 能给出种子 nextAt（有 lastAt 时）
- **AND** MUST NOT 因 B 就绪而让 A 长期停在「补充大概多久一次」且无 pred

### Requirement: Display-unentitled clients SHALL retain seeds needed for display rail

While predict display entitlement is inactive, the client MUST NOT discard a root’s recall seed solely because raw real-history interval sample counts meet a predictor sample gate, if that root still needs the seed interval for the display rail. Silent affinity MAY continue for that root without deleting the seed.

未 entitle 时 MUST NOT 仅因原始样本达标就丢仍需展示的种子。

#### Scenario: 亲和静默成功仍留种子

- **WHEN** 用户未 entitle，根 A 有种子，且静默亲和已能产出 A 的 nextAt
- **THEN** A 的种子 MUST 仍可用于展示轨强制间隔
- **AND** MUST NOT 被自动清除导致展示无 pred

### Requirement: Client MUST NOT keep a recall-seed store for prediction

The client MUST NOT maintain a dedicated prediction recall-seed persistence layer, MUST NOT synthesize pseudo occurrence points from user-supplied intervals for prediction, and MUST NOT merge such synthetics into prediction inputs. 客户端 MUST NOT 再维护回忆种子持久化层，MUST NOT 按用户间隔合成伪发生点用于预测，MUST NOT 将此类合成点合并进预测输入。

#### Scenario: 无种子 prefs 消费

- **WHEN** 设备上仍残留旧 `prediction_recall_seeds_v1` 数据
- **THEN** 预测管线 MUST NOT 读取该数据生成 nextAt
- **AND** 客户端 MUST 删除或永久忽略该 key（wipe/启动清理 MUST 可移除）
---

<!-- migrated-from: prediction-slot-enabled-cap -->

### Requirement: Non-VIP hot state MUST cap forecast-enabled count to allowedCount
On the smart prediction page in hot state (logged-in, baby bound, not demo skeleton), when VIP status is settled and the user is not VIP, and permanent `allowedCount` is a non-negative finite cap, the client MUST ensure the number of forecast-enabled root events is less than or equal to `allowedCount`. When `enabledCount` exceeds `allowedCount`, the client MUST disable forecast for enough currently enabled events and persist those disables so that `enabledCount <= allowedCount` afterward. Which excess events are disabled is unspecified (any deterministic choice is allowed). The client MUST NOT change the prediction list sort comparator or the prediction algorithm (nextAt / interval / chart inputs) to achieve this cap. 已登录已绑定热态、VIP 已结算且非 VIP、永久 allowedCount 为非负有限值时，推演开启数必须 ≤ allowedCount；超额必须关闭并持久化足够条数；关谁任意；不得借此改排序或预测算法。

#### Scenario: New user default-all-on is trimmed to N
- **WHEN** hot state loads with empty disabled set (all roots forecast-enabled), isVip is false, allowedCount is 2, and root count is greater than 2
- **THEN** after alignment the client MUST have at most 2 forecast-enabled roots persisted

#### Scenario: Downgrade or smaller allowedCount trims excess
- **WHEN** hot state has 5 forecast-enabled roots, isVip is false, and allowedCount becomes 2
- **THEN** the client MUST disable enough enabled roots so that enabledCount is 2, without auto-enabling any previously disabled root

#### Scenario: Under quota MUST NOT auto-enable
- **WHEN** isVip is false, allowedCount is 5, and enabledCount is 2
- **THEN** the client MUST NOT automatically enable additional roots to fill slots

#### Scenario: VIP exempt from trim
- **WHEN** isVip is true and enabledCount exceeds allowedCount
- **THEN** the client MUST NOT force-disable forecast roots for slot capping

#### Scenario: Demo skeleton exempt from trim
- **WHEN** the prediction page shows the unbound/unauthenticated demo skeleton
- **THEN** skeleton cards MAY remain forecast-enabled for demo and MUST NOT run permanent-slot trim

#### Scenario: Sort and prediction math unchanged
- **WHEN** slot alignment runs because enabledCount > allowedCount
- **THEN** list ordering rules and nextAt/prediction computation MUST remain the same as before this change (only forecastEnabled / disabled persistence may change)
---
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-toggle-slot-gate -->

### Requirement: Forecast toggle SHALL not be gated by prediction slot cap
Turning forecast on for an event SHALL NOT be blocked by a commercial prediction slot cap or slot-full invite redemption flow. 开启预测 **不得** 再受槽位上限或满额邀码闸限制。

#### Scenario: Toggle on without slot dialog
- **WHEN** 非 VIP 用户在曾受槽位限制的场景下打开某事项预测开关
- **THEN** MUST NOT 弹出「预测槽位已满」邀请对话框；开关 MUST 按非槽位业务规则处理（若另有非商业规则则仍可适用）
---

### Requirement: Prediction page MUST drop dead invite-code dialog import
The smart prediction screen SHALL NOT import or reference the shared invite-code dialog solely for the removed slot-full unlock flow. 智能预测页 **不得** 仅为已删除的槽位满额邀码流程保留对共享邀请码弹窗的引用。

#### Scenario: No unused invite dialog import
- **WHEN** 检查 `smart_prediction_screen.dart` 源码
- **THEN** MUST NOT 存在对 `feature_unlock/invite_code_dialog.dart` 的无用 import
- **AND** MUST NOT 存在「预测槽位已满」邀码开通调用路径
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-vip-overlay-client -->

### Requirement: Prediction lock ORs VIP with permanent count
On the smart prediction page, commercial slot gating MUST be enforced via the per-event forecast toggle as defined by `prediction-toggle-slot-gate`, NOT via a `FeatureLockOverlay` on the card. A non-VIP user MAY have at most permanent `allowedCount` events with forecast enabled at once; VIP users MUST be allowed to enable forecast without that permanent-count ceiling. The client MUST NOT treat VIP as increasing the permanent activation inventory shown on the unlock hub. The client MUST NOT use sorted display index as the prediction-page lock key. 预测页槽位改为开关开启计数（见 prediction-toggle-slot-gate）；不得再用卡片锁浮层或排序下标作为锁键；VIP 开推演不受永久条数天花板限制，且不增加 Hub 永久库存展示。

#### Scenario: VIP unlocks view without buying
- **WHEN** isVip is true and enabled forecast count is already >= allowedCount
- **THEN** the user can still enable forecast on another event without a slot-purchase dialog

#### Scenario: VIP expires
- **WHEN** isVip becomes false and enabled forecast count is greater than allowedCount
- **THEN** already-enabled forecasts MAY remain on, but enabling any additional forecast MUST show the slot dialog until enabledCount is below allowedCount or the user re-subscribes / purchases slots

#### Scenario: Sort does not change which events are gated
- **WHEN** the prediction list re-sorts
- **THEN** which events may enable forecast MUST depend on enabledCount vs allowedCount (and VIP), NOT on the new display indices
---
---
---
---
---
---
---
---
---

<!-- migrated-from: prediction-widget-showcase -->

### Requirement: Portrait prediction SHALL expose a floating home-widget showcase entry

On the smart prediction **portrait** surface on Android or iOS, when the user is **logged in and bound** to a baby (`deviceNo` non-empty) and the prediction tab is visible, the client MUST show a **draggable EdgeDock circular affordance** (peek / engaged / floating) mounted on the **home shell** (same overlay layer family as the portrait prediction voice dock), not a full-width bottom pill FAB. Tapping the affordance MUST navigate to the home-widget showcase screen. The visual ball MUST be icon-led (e.g. widgets icon) to minimize chrome. The client MUST expose the pin-state label「添加桌面小组件」or「查看桌面小组件」via accessibility Semantics and/or a short engaged caption, as determined by `HomeWidget.getInstalledWidgets()` (or equivalent). The client MUST register the dock in the shared edge-dock occupancy table so it does not permanently overlap the voice or UCG square docks. The client MUST NOT show this affordance when the user is not logged in, when logged in but unbound, in landscape, when the prediction tab is not visible, on Web, or on platforms without home widgets. The client MUST NOT reserve a large list bottom inset solely for a bottom-center pill FAB. When install-state lookup fails, the client MUST treat the user as not pinned (Semantics/caption「添加桌面小组件」) if the affordance is otherwise shown.

智能预测**竖屏**且预测 Tab 可见（Android/iOS）、**已登录已绑定**时，客户端 MUST 在**主壳**上展示可拖拽的 EdgeDock 圆形入口（peek/engaged/floating），MUST NOT 使用底栏通栏 pill FAB。点按 MUST 进入小组件展示页。球面 MUST 以图标为主以降低占用。钉态文案「添加桌面小组件」/「查看桌面小组件」MUST 经 Semantics 和/或 engaged 短 caption 可达（`getInstalledWidgets` 或等价）。MUST 登记共享贴边占位，避免与语音/广场球长期重叠。未登录、未绑定、横屏、非预测 Tab、Web、无小组件平台 MUST NOT 展示。MUST NOT 仅为底栏 pill 预留大块列表底垫。查询失败且入口可见时 MUST 按未钉文案处理。

#### Scenario: 未钉竖屏可达文案

- **WHEN** 用户已登录已绑定、在预测页竖屏且 `getInstalledWidgets` 为空
- **THEN** 壳上 MUST 展示小组件 EdgeDock 球
- **AND** Semantics 或 engaged 短 caption MUST 表达「添加桌面小组件」

#### Scenario: 已钉竖屏可达文案

- **WHEN** 用户已登录已绑定、在预测页竖屏且已钉至少一个胖宝小组件
- **THEN** 壳上 MUST 展示小组件 EdgeDock 球
- **AND** Semantics 或 engaged 短 caption MUST 表达「查看桌面小组件」

#### Scenario: 点按进入展示页

- **WHEN** 用户点按小组件 EdgeDock 球
- **THEN** 客户端 MUST 导航至小组件展示页（既有 showcase 路由）

#### Scenario: 未登录无入口

- **WHEN** 用户未登录并进入预测页竖屏
- **THEN** UI MUST NOT 展示该小组件贴边球

#### Scenario: 未绑定无入口

- **WHEN** 用户已登录、无可用 deviceNo，进入预测页竖屏
- **THEN** UI MUST NOT 展示该小组件贴边球

#### Scenario: 横屏无入口

- **WHEN** 用户在预测页横屏
- **THEN** UI MUST NOT 展示该小组件贴边球

#### Scenario: Web 无入口

- **WHEN** 应用在 Web 运行
- **THEN** UI MUST NOT 展示该小组件贴边球

#### Scenario: 无底栏 pill 与超额底垫

- **WHEN** 小组件入口以 EdgeDock 球展示
- **THEN** 预测竖屏 MUST NOT 再展示底栏居中「添加/查看桌面小组件」pill FAB
- **AND** MUST NOT 仅为该 pill 保留约一屏底栏量级的列表底垫

### Requirement: Showcase page SHALL branch copy and refresh by pin state

The home-widget showcase screen MUST include a Flutter preview of the **large** widget only (visual affinity to the native large layout; pixel-perfect parity is NOT required). When the user has **not** pinned a widget, the screen MUST show setup / how-to-add instructions and MUST NOT show a「刷新小组件数据」control. When the user **has** pinned at least one widget, the screen MUST show capability-oriented copy instead of setup instructions, and MUST provide「刷新小组件数据」that refreshes widget payload via the existing ensure/sync path (`ensureWidgetReadyFromRef` or equivalent) and confirms success to the user.

展示页 **必须** 仅含 large Flutter 预览。未钉：**必须** 设置说明且 **必须 NOT** 刷新按钮。已钉：**必须** 能力说明（非安装教程）且 **必须** 提供刷新（既有 sync）并成功提示。

#### Scenario: 未钉页无刷新

- **WHEN** 用户进入展示页且未钉小组件
- **THEN** 页内 MUST 展示如何添加的说明
- **AND** MUST NOT 展示「刷新小组件数据」
- **AND** MUST 展示 large 预览

#### Scenario: 已钉页有刷新与能力说明

- **WHEN** 用户进入展示页且已钉小组件
- **THEN** 页内 MUST 展示能力说明且 MUST NOT 以安装步骤作为主文案
- **AND** MUST 展示「刷新小组件数据」
- **AND** MUST 展示 large 预览

#### Scenario: 刷新成功

- **WHEN** 已钉用户点击「刷新小组件数据」且 sync/ensure 成功
- **THEN** 客户端 MUST 更新桌面小组件数据
- **AND** MUST 向用户给出成功反馈（Toast/SnackBar 或等价）

### Requirement: Large in-app preview SHALL reuse widget data semantics

The large Flutter preview MUST derive header/rows/visual styling from the same widget prediction inputs and builders used for home-widget payload sync (e.g. `buildWidgetRows` with large kind and theme visual tokens). The preview MUST handle empty and loading-ready states with user-visible copy consistent with widget empty/loading messaging. The preview MUST NOT call backend APIs solely for preview beyond what sync already uses.

large 预览 **必须** 复用与桌面 sync 同源的行/头/视觉语义；**必须** 覆盖空/准备中态；**不得** 仅为预览另拉专用后端。

#### Scenario: 有预测行时预览

- **WHEN** 本地可构建 large 行数据
- **THEN** 预览 MUST 展示头部（若有宝宝）与 large 桌面同构区块（tip / 预测即将发生 hero / 横向后续留意）
- **AND** MUST 以事件 logo（非仅色条）展示 hero 与 recent 项

#### Scenario: 无内容时预览

- **WHEN** 无可用 active/predict 行
- **THEN** 预览 MUST 展示 empty 或 loading 语义文案（与小组件常量一致或等价）

### Requirement: Large preview SHALL show event logos and match desktop large layout

The in-app large preview MUST render event logos for hero and recent cells (from enriched `logoFile` and/or catalog logo assets with placeholder fallback) and MUST NOT use color-bar-only rows as the primary event affordance. The preview layout MUST follow the desktop large structure: header with brand mark, optional tip section, centered upcoming hero row with logo, and a horizontal recent strip (up to three cells with logos). Pixel-perfect RemoteViews parity is NOT required.

应用内 large 预览 **必须** 展示事件 logo（enrich/`logoFile` 或 catalog 占位），**不得** 仅以色条作为主标识；排版 **必须** 对齐桌面 large（头+品牌标、tip、居中 hero+logo、横向最多三格 recent+logo）。

#### Scenario: Logo and large layout

- **WHEN** large 预览渲染有事件行
- **THEN** hero 与 recent MUST 展示事件 logo（或占位）
- **AND** 布局 MUST 含头、可选 tip、居中 hero、横向 recent
---
---
---
---
---
---
---
---
---

<!-- migrated-from: retire-interval-recall-seed-stack -->

### Requirement: Client MUST NOT present interval-recall CTA or seed stack

The client MUST NOT show「补充大概多久一次」or equivalent interval-recall controls on smart prediction cards (including adjust-interval affordances that reopen the same flow). The client MUST NOT persist or upsert `PredictionRecallSeed` (or equivalent), MUST NOT open the per-card「大概多久一次」interval glass sheet, and MUST NOT feed recall-seed intervals into the prediction pipeline, home tip, next-3-hours, or desktop widget as a substitute for affinity `nextAt`. When a row has no affinity `nextAt`, the client MUST use affinity-progress chrome per `predict-affinity-progress` (or equivalent) and MUST NOT invent a seed-based countdown presented as a forecast. 客户端 MUST NOT 展示「补充大概多久一次」及等价调间隔入口；MUST NOT 持久化/upsert 回忆种子；MUST NOT 打开 per-card 间隔玻璃 Sheet；MUST NOT 将种子间隔喂入预测管线 / tip / 3h / 桌面 widget 冒充亲和 nextAt。无亲和 nextAt 时 MUST 走亲和进度，MUST NOT 用种子倒计时冒充预测。

#### Scenario: 有 lastAt 无预测不出现间隔钮

- **WHEN** 热态非预约卡推演开启、真 `lastAt` 非空、亲和 `prediction` / `nextAt` 为空
- **THEN** UI MUST NOT 展示「补充大概多久一次」
- **AND** MUST NOT 展示仅用于改种子间隔的「调间隔」入口
- **AND** 卡面 MUST 按亲和进度（或其它非种子空态）呈现，MUST NOT 仅因旧种子 prefs 出现倒计时

#### Scenario: 管线无种子旁路

- **WHEN** 客户端构建智能预测行或 widget 同步输入
- **THEN** MUST NOT 读取或合并 `PredictionRecallSeed` / `recallIntervalsByRoot` 间隔旁路
- **AND** MUST NOT 将 `recall_seed_` 伪历史写入喂养池

#### Scenario: 预约补充下次仍可用

- **WHEN** 用户在预约预测卡上需要补充下次时间
- **THEN** 客户端 MAY 展示「补充下次」并打开专用预约 sheet
- **AND** MUST NOT 因此恢复间隔回忆 CTA
---

<!-- migrated-from: smart-prediction-page -->

### Requirement: Home pager page 0 SHALL host the smart prediction page

The Flutter `/home` PageView index **1** SHALL render the smart prediction page (not Clinic/companion chat) and SHALL be the default landing page. Deep link `/pangbao` (or equivalent legacy companion entry) MUST request navigation to the prediction page (index 1). Because prediction is the default landing, cold start at `/home` MUST mount the prediction page without requiring a prior swipe.

App `/home` PageView index 1 **必须** 为智能预测页（默认着陆）而非 Clinic/陪伴聊天；冷启动进入 `/home` **必须** 挂载预测页；`/pangbao` 等旧入口 **必须** 切到预测页（index 1）。

#### Scenario: 冷启动挂载预测页

- **WHEN** 用户冷启动进入 `/home`
- **THEN** App SHALL 挂载智能预测页于 page 1
- **AND** MUST NOT 挂载陪伴聊天 UI 作为 pager 页职责

#### Scenario: /pangbao 进入预测页

- **WHEN** 用户打开 `/pangbao` 深链（或等价）
- **THEN** 客户端 MUST 导航至 `/home` 并请求 PageView 显示预测页（index 1）

### Requirement: Smart prediction page SHALL use glassmorphism visual language

The smart prediction page UI SHALL use a glassmorphism (玻璃拟化) visual language and MUST NOT reuse companion soft-neumorphism chrome as its primary surface system.

智能预测页 UI **必须** 采用玻璃拟化，**不得** 以陪伴软拟态作为主表面体系。

#### Scenario: 首屏为玻璃风格

- **WHEN** 用户打开智能预测页
- **THEN** 主列表/卡片表面 MUST 呈现玻璃拟化样式（可复用仓库既有 glass overlay/panel 模式）

### Requirement: Prediction list SHALL sort by nextAt and show per-event next point and countdown

The page SHALL list events that participate in local prediction, sorted by predicted `nextAt` ascending (overdue first per `event-interval-prediction`). For each event with prediction enabled and a computable prediction, the row MUST show that event’s own next occurrence affordance and a live countdown (or overdue copy). The client MUST NOT limit “highlight next point” to a fixed top-three subset.

列表 **必须** 按 `nextAt` 升序；每条启用且可预测的事件 **必须** 展示自己的下一点与倒计时（或已超时文案），**不得** 仅高亮固定 Top3。

#### Scenario: 两条事件各自倒计时

- **WHEN** 事件 A、B 均推演开启且均可预测，A.nextAt 早于 B.nextAt
- **THEN** 列表 MUST 先展示 A 再展示 B
- **AND** A 与 B 行均 MUST 展示各自的下次时间点与倒计时（或已超时）

### Requirement: Each prediction row SHALL show the event logo

For each listed event, the row SHALL display that event’s logo via shared `EventLogo` (catalog branding) adjacent to the event name. When forecast is OFF, the logo MAY remain visible under the same grayed opacity as the row.

每事件行 **必须** 在名称旁展示 `EventLogo`；推演关闭时 logo MAY 随行置灰。

#### Scenario: 行内展示 logo

- **WHEN** 智能预测页列出事件 A
- **THEN** A 行 MUST 展示 A 的事件 logo（或缺省占位）

### Requirement: Seven-day chart SHALL show one TOD-near point per day as dashed line

For each event with forecast ON and a computable prediction, the page SHALL render a chart over calendar days in `[now-6d, now]` explaining the predicted `nextAt` time-of-day.

For each **past** local calendar day in that window (from the start of `now-6d` through **yesterday**), if the day has at least one local occurrence (`occurrenceInstant` ≤ `now`), the client MUST plot **at most one** point—the occurrence whose time-of-day is closest to `nextAt`’s time-of-day (circular minute distance). Past days with no occurrence MUST omit a point.

For **today** (local calendar day of `now`): the client MUST plot a point at `nextAt` **if and only if** `nextAt` falls on that same local calendar day (including when `nextAt` is earlier than `now` on that day). The client MUST NOT choose today’s chart point from already-occurred occurrences. If `nextAt` is on a later local calendar day, today MUST omit a point even if occurrences exist today.

One axis MUST be calendar day; the other MUST be time-of-day. Connecting segments MUST be drawn as a **dashed** line. The chart MUST NOT plot every raw occurrence in the window. Chart value scales MUST accommodate today’s `nextAt` when it is plotted (even if after `now`).

推演开启且可预测时，折线 **必须** 解释 `nextAt` 时刻：过去各日（今日前）每天至多一点（最接近 `nextAt` 时刻的 occurrence）；**今天** 仅当 `nextAt` 落在今天时画点，且点 **必须** 为 `nextAt`，**不得** 用今日已发生记录替代；`nextAt` 不在今天则今日不画点。连接 **必须** 为虚线。

#### Scenario: 过去日每天至多一点

- **WHEN** 事件 A 在同一过去自然日有多次 occurrence，且存在 `nextAt`
- **THEN** 该过去日 MUST 仅贡献一个点（TOD 距 `nextAt` 时刻最近者）

#### Scenario: 今日点为 nextAt

- **WHEN** 事件 A 的 `nextAt` 落在本地今天，且推演开启
- **THEN** 折线今日点 MUST 为 `nextAt`
- **AND** MUST NOT 使用今天已发生的 occurrence 作为今日代表点

#### Scenario: nextAt 不在今天则今日无点

- **WHEN** 事件 A 的 `nextAt` 落在明天或更晚，即使今天已有 occurrence
- **THEN** 折线 MUST NOT 为今天绘制数据点

#### Scenario: 虚线连接

- **WHEN** 至少有两个图表点（含今日 `nextAt` 点与过去日点的组合）
- **THEN** 连接折线 MUST 为虚线样式

#### Scenario: 关闭无折线

- **WHEN** 事件 A 推演关闭
- **THEN** UI MUST NOT 展示 A 的折线图

### Requirement: Entering prediction page SHALL prefetch seven-day history with chart loading

When the user navigates to the smart prediction page and the isolated seven-day range history store is not ready, the client MUST ensure that store via the range history API (same path as widget prediction: `filter` / `v2/list` for local `[today-6d start, now]`), using single-flight shared with widget range ensure. The client MUST NOT background-page `homeHistory` / `loadNextHistoryPage` to span seven days for this purpose. While the range fetch is in flight, each forecast-enabled row’s chart area MUST show a loading affordance（「正在加载中」or equivalent）instead of treating missing range data as a final empty chart.

进入预测页时 **必须** ensure 独立 7 日 range store（与小组件同源接口）；**不得** 再分页拉取 `homeHistory`；拉取期间图区 **必须** 显示加载中。

#### Scenario: 拉取中图区 loading

- **WHEN** 用户进入预测页且 7 日 range 尚未就绪
- **THEN** 推演开启事件的折线区域 MUST 显示加载中
- **AND** MUST NOT 以「近 7 日暂无记录点」作为 range 完成前的最终态（若仅因未加载）

#### Scenario: range 就绪后出图

- **WHEN** range store 已成功加载且某事件在窗口内有每日代表点
- **THEN** 该事件折线 MUST 按每日一点规则渲染

#### Scenario: 不调用喂养 loadMore

- **WHEN** 用户仅打开智能预测页触发 7 日 ensure
- **THEN** 客户端 MUST NOT 因此调用 `loadNextHistoryPage` 以加深喂养列表

### Requirement: Prediction page SHALL use existing event_next_predictor without new shared extract layer

Predicted `nextAt` / ranking MUST be computed via existing `predictAllUpcoming` / `predictNextForEventKey` (or equivalent wrappers) in `event_next_predictor.dart`. This change MUST NOT introduce an additional shared “prediction toolkit” abstraction layer beyond that module for algorithm reuse.

`nextAt`/排序 **必须** 经既有 `event_next_predictor`；本变更 **不得** 为复用算法再抽一层公共工具包。

#### Scenario: 与小组件同源算法

- **WHEN** 相同 history、catalog、birthDate、now 且无额外过滤
- **THEN** 预测页排序所用 `nextAt` MUST 与 `predictAllUpcoming` 结果一致（再叠加推演开关与 skip 过滤）

### Requirement: Prediction page SHALL show widget tip card when same-day tip cache exists

The smart prediction page SHALL show a top tip text card when a same-calendar-day desktop-widget tip cache entry exists (shared with home-widget tip cache, e.g. trimmed text). When no same-day tip cache text is available, the client MUST hide the entire tip card (no empty placeholder). The card MAY display the trimmed tip text used by the widget.

预测页顶部 **必须** 在存在当日小组件 tip cache 时展示文案卡；无当日 cache **必须** 隐藏整卡（不得空占位）。卡面文案 MAY 使用与桌面一致的 trim 文本。

#### Scenario: 有 cache 展示卡

- **WHEN** 当日 widget tip cache 存在非空文案
- **AND** 用户打开智能预测页
- **THEN** 页顶 MUST 展示 tip 文案卡

#### Scenario: 无 cache 隐藏卡

- **WHEN** 当日无可用 widget tip cache 文案
- **AND** 用户打开智能预测页
- **THEN** UI MUST NOT 渲染 tip 文案卡（无「暂无小贴士」占位）

### Requirement: Tip card tap SHALL push companion as the sole product entry

Tapping the prediction-page widget tip card MUST open companion chat via push navigation (e.g. full-screen route / `PangbaoAiScreen`), and MUST NOT mount companion as PageView index 0. For this change, that tip-card path MUST be the only user-visible product entry into companion (settings/other entries MUST remain closed or absent). Companion implementation sources MUST be retained.

点击 tip 卡 **必须** push 进入陪伴（不得再挂 PageView page 0）。本变更中该路径 **必须** 为唯一用户可见陪伴入口；陪伴源码 **必须** 保留。

#### Scenario: 点卡 push 陪伴

- **WHEN** 预测页展示 tip 文案卡
- **AND** 用户点击该卡
- **THEN** 客户端 MUST push 打开陪伴界面
- **AND** PageView index 0 MUST 仍为智能预测页（返回后可见）

#### Scenario: 无其它陪伴入口

- **WHEN** 审查本变更产品路径
- **THEN** 用户 MUST NOT 能从设置中心或其它本阶段入口进入陪伴（唯一入口为 tip 卡）

#### Scenario: 陪伴源码保留

- **WHEN** 完成本变更的代码审查
- **THEN** 陪伴主界面与 Clinic 客户端相关源文件 MUST 仍存在于工程中

### Requirement: Prediction chart SHALL show time tooltip above touched spots

When the user touches or presses a plotted data point on the prediction chart, the client SHALL show a floating affordance above that point displaying that point’s concrete local time as `HH:mm` (or equivalent zero-padded hour:minute). The tooltip MUST reflect the underlying chart point time (including today’s `nextAt` when that point is plotted).

用户触碰折线数据点时，**必须**在点上方浮层展示该点具体时间（`HH:mm`）。

#### Scenario: 触碰历史点

- **WHEN** 用户触碰某一过去日数据点
- **THEN** UI MUST 在该点上方展示该点对应的 `HH:mm`

#### Scenario: 触碰今日预测点

- **WHEN** 今日点已绘制为 `nextAt` 且用户触碰该点
- **THEN** 浮层 MUST 展示 `nextAt` 的本地 `HH:mm`

### Requirement: Prediction chart SHALL use solid history segments and a dashed link to today’s nextAt

Connecting segments among past-day chart points（days before today）SHALL be drawn as a **solid** line. When a today point is plotted at `nextAt`, the segment from the chronologically last past-day point to that today point SHALL be drawn as a **dashed** line. If there is no today point, the chart MUST NOT require a dashed prediction segment. If there is only a today point and no past points, the client MAY show the point without a connecting segment.

过去日之间连接 **必须** 为实线；仅「最后过去点 → 今日 nextAt」**必须** 为虚线；无今日点则无该虚线段。

#### Scenario: 有过去点与今日 nextAt

- **WHEN** 折线至少有一个过去日点且今日点为同日 `nextAt`
- **THEN** 过去点之间的连接 MUST 为实线
- **AND** 最后过去点到今日点的连接 MUST 为虚线

#### Scenario: 无今日点

- **WHEN** `nextAt` 不在今天因而无今日点
- **THEN** 折线 MUST 仅为实线历史段（若有点可连）
- **AND** MUST NOT 绘制连向今日的虚线段

### Requirement: Prediction chart Y-axis SHALL show exactly three time labels

For each forecast-enabled chart on the smart prediction page, the left/time-of-day axis SHALL display **exactly three** time-of-day tick labels under normal ranges (bottom / middle / top of the visible Y scale). The client MUST derive tick spacing as approximately half the visible Y span (then snap to a readable minute step) so three labels are shown. Degenerate ranges（near-zero span）MAY show fewer than three labels solely as a numeric stability fallback.

预测页折线 Y 轴时刻刻度在正常范围内 **必须** 固定为 **3** 个；仅零跨度等退化情形 MAY 更少。

#### Scenario: 正常窗口三档标签

- **WHEN** 折线 Y 轴可见范围大于退化阈值
- **THEN** 左侧时刻刻度标签数量 MUST 为 3

#### Scenario: 零跨度退化

- **WHEN** 可见 Y 跨度接近 0
- **THEN** 客户端 MAY 显示少于 3 个标签以避免除零或重叠

### Requirement: Smart prediction page SHALL show a strict one-line care-alert marquee between tip and list

The smart prediction page SHALL render a「值得留意」block between the tip card region and the prediction event card area (list or grid). When aggregated care-alert event items are non-empty, the block MUST show a vertical marquee viewport that **strictly clips to exactly one content row** (MUST NOT peek the next row). The marquee MUST remain full-width and MUST NOT be laid out as a grid cell when the event cards use grid layout. When the list is empty, the page MUST hide the entire block. The block MUST remain usable when the tip card is absent.

智能预测页 tip 与事件卡片区（纵向或网格）之间 **必须** 提供「值得留意」跑马灯；有聚合项时 viewport **必须** 严格裁切只见一行（**不得** 露出下一条）；跑马灯 **必须** 全宽，**不得** 在网格布局下缩进为网格单元；无项时 **必须** 整块隐藏；tip 缺失时区块 **仍可** 单独出现。

#### Scenario: 多条严格单行

- **WHEN** 存在 2 个及以上事件聚合留意项
- **THEN** 跑马灯可见区域 MUST 只完整显示当前一条内容行
- **AND** MUST NOT 同时露出下一条的可见片段

#### Scenario: 网格布局下仍全宽

- **WHEN** 事件卡片为网格（左右）排列且存在留意项
- **THEN** 值得留意跑马灯 MUST 仍为全宽置于卡片区上方
- **AND** MUST NOT 与事件卡同处同一网格单元格

#### Scenario: 无项隐藏

- **WHEN** 聚合留意列表为空
- **THEN** 页面 MUST NOT 渲染值得留意区块占位

### Requirement: Care-alert marquee SHALL auto-scroll when multiple items and allow manual scroll

When there are two or more aggregated items, the marquee SHALL automatically advance vertically through items in a loop. When there is exactly one item, the marquee MUST remain static (no idle spinning). The user MUST be able to manually scroll to a specific item. After a manual scroll interaction, auto-advance MAY pause briefly then resume.

≥2 条时 **必须** 自动上下循环轮播；恰 1 条时 **必须** 静止；用户 **必须** 能手动滚到目标条。

#### Scenario: 单条不空转

- **WHEN** 仅有 1 个事件聚合留意项
- **THEN** 区块 MUST 静止展示该条
- **AND** MUST NOT 无意义自动翻页

#### Scenario: 手动可达目标条

- **WHEN** 存在多条聚合项且用户向上/下滑动跑马灯
- **THEN** 客户端 MUST 能将目标条滚入当前严格单行视口

### Requirement: Tapping the current marquee item SHALL open that event’s full-reason detail

Tapping the currently visible marquee item SHALL navigate to the care-alert detail route with that event’s aggregated payload so the detail page can show all firing reasons for the event (not only a one-line summary).

点击当前可见跑马灯条 **必须** 进入该事件留意详情，并 **必须** 能展示该事件全部命中原因。

#### Scenario: 点进对应事件详情

- **WHEN** 跑马灯当前条为事件 A，用户点击该条
- **THEN** 客户端 MUST 导航至护理留意详情
- **AND** 详情 MUST 对应该事件 A 的聚合原因集合

### Requirement: Smart prediction page SHALL toggle list and grid card layouts from the title bar

The smart prediction page SHALL expose a single tappable icon in the title row (top-trailing) that toggles event chart cards between a vertical list layout and a two-column grid layout. The selected layout MUST persist locally across app restarts. The default layout MUST be **grid**.

智能预测页标题行右上角 **必须** 提供可点图标以在纵向列表与双列网格间切换；所选布局 **必须** 本地持久化；默认 **必须** 为网格。

#### Scenario: 默认网格

- **WHEN** 用户首次安装或无已存布局偏好时打开智能预测页
- **THEN** 事件卡片区 MUST 以双列网格展示

#### Scenario: 切换并持久化

- **WHEN** 用户在网格态点击标题右上角图标切到纵向，再杀死并重启 App 后打开预测页
- **THEN** 事件卡片区 MUST 仍为纵向列表

### Requirement: List layout SHALL omit the「下次 ·」prefix but keep relative time

In vertical list layout, when a relative-time line is shown for a predicted event, the client MUST NOT prefix it with「下次 ·」(or equivalent). The relative-time text itself MUST still be shown (e.g. existing upcoming/overdue phrasing without that prefix).

纵向布局展示相对时间时 **不得** 加「下次 ·」前缀，但 **必须** 仍展示相对时间正文。

#### Scenario: 纵向无下次前缀

- **WHEN** 纵向布局下事件 A 可预测且展示相对时间
- **THEN** 文案 MUST NOT 以「下次」作为前缀
- **AND** MUST 仍包含相对时间含义（如「约 x 分钟后」或「已超时 …」类）

### Requirement: Per-event compact forecast toggle SHALL appear in list and grid layouts

Each prediction event card in both vertical list and two-column grid layouts SHALL expose a compact forecast（推演）toggle defaulting to ON. Toggle state MUST persist locally across app restarts. When OFF, the client MUST gray out the card, MUST NOT show relative-time copy for that event, and MUST NOT render that event’s chart. The home prediction tip MUST NOT select an event while its forecast is OFF.

纵向与网格卡片 **必须** 提供紧凑推演开关（默认开、本地持久化）；关闭后 **必须** 置灰、无相对时间、无折线；首页 tip **不得** 选用关闭推演的事件。

#### Scenario: 网格关闭推演

- **WHEN** 用户在网格布局关闭事件 A 的推演
- **THEN** A 卡 MUST 置灰
- **AND** MUST NOT 展示 A 的相对时间与折线

#### Scenario: 重启保持关闭

- **WHEN** 用户关闭事件 A 推演后杀死并重启 App
- **THEN** A 的推演开关 MUST 仍为关闭

### Requirement: Prediction chart X-axis SHALL use relative day labels for the last three calendar days

On smart prediction event line charts, bottom X-axis day labels SHALL use relative Chinese day names for the three local calendar days ending today: day-before-yesterday MUST show「前天」, yesterday MUST show「昨天」, and today MUST show「今天」。Any earlier day within the chart window MUST keep a compact calendar date label of the form `M/d` (month/day). This rule MUST apply in both list layout (seven-day window) and grid layout (three-day window); chart point windows, Y-axis visibility, and forecast toggles MUST remain unchanged by this requirement.

智能预测事件折线底部 X 轴：相对今天为 **前天 / 昨天 / 今天** 的三个本地自然日 **必须** 分别显示「前天」「昨天」「今天」；窗内更早之日 **必须** 仍为 `M/d`。该规则 **必须** 同时适用于列表（近 7 日）与网格（近 3 日）；取点窗口、Y 轴显隐、推演开关 **不得** 因本需求改变。

#### Scenario: 列表近七日混排刻度

- **WHEN** 布局为纵向列表且事件卡展示近 7 日折线
- **THEN** X 轴对应今天−6 … 今天−3 的刻度 MUST 为 `M/d` 形式日期
- **AND** 对应前天、昨天、今天的刻度 MUST 分别为「前天」「昨天」「今天」

#### Scenario: 网格近三日全相对日

- **WHEN** 布局为网格且事件卡展示近 3 日折线
- **THEN** X 轴三个日刻度 MUST 分别为「前天」「昨天」「今天」
- **AND** MUST NOT 仅用 `M/d` 代替该三日相对日文案

### Requirement: Grid layout SHALL show an HH:MM:SS countdown to nextAt instead of a line chart

In grid layout, when forecast is enabled and a prediction exists **and the event does not have an active timing history record**, the event card main area SHALL display a countdown to `nextAt` formatted as hours:minutes:seconds (hours MAY exceed 24; minutes and seconds MUST be two-digit zero-padded). The client MUST NOT show a lookback line chart in grid layout. While not overdue, the card MUST NOT show the short relative-time line (e.g.「x 小时后」). The countdown MUST refresh at least every second while the page is visible. When an active timing record exists for the event, the active-timing chrome requirement applies instead.

网格布局下，推演开启、可预测、**且该事件无进行中计时历史**时，事件卡主区 **必须** 展示指向 `nextAt` 的时:分:秒倒计时（小时可超过 24；分/秒两位补零）；**不得** 再展示回顾折线；未超时时 **不得** 展示「x 小时后」类短相对时间行；页面可见时倒计时 **必须** 至少每秒刷新。当该事件存在进行中计时时，改适用「计时中 chrome」要求。

#### Scenario: 未超时仅倒计时

- **WHEN** 布局为网格、推演开启、事件 A 可预测、`nextAt` 晚于当前时刻、且 A **无**进行中计时
- **THEN** 卡片主区 MUST 显示递减的 `H:MM:SS`（或等价三节）倒计时
- **AND** MUST NOT 展示折线图
- **AND** MUST NOT 展示未超时短相对时间行（如「2 小时后」）

#### Scenario: 超时停表并提示

- **WHEN** 布局为网格、推演开启、事件 A 可预测、已逾期、且 A **无**进行中计时
- **THEN** 倒计时显示 MUST 为 `00:00:00`（不得继续负向或正计时走表）
- **AND** MUST 展示「超时 …」类短文案（如「超时 12 分钟」）

#### Scenario: 列表不受影响

- **WHEN** 布局为纵向列表且事件 A 可预测
- **THEN** 卡片 MUST 仍展示近 7 日折线与既有相对时间规则
- **AND** MUST NOT 被要求改为网格倒计时主区

### Requirement: Smart prediction empty state SHALL distinguish loading from true empty range

The smart prediction page MUST NOT show the final copy「暂无可用预测数据」(or equivalent) while the seven-day range store is still loading or not ready. That empty copy MUST be shown only when the range store is ready and the derived event row list is empty. While loading or not ready, the page MUST show a loading affordance instead.

智能预测页在 range **加载中或未 ready** 时 **不得** 展示「暂无可用预测数据」；该文案 **必须** 仅在 range 已 ready 且事件行为空时出现；加载中 **必须** 展示加载中提示。

#### Scenario: 未就绪显示加载

- **WHEN** 用户打开智能预测页且 range store 正在加载或尚未 ready
- **THEN** 事件卡片区 MUST 显示加载中（或等价）
- **AND** MUST NOT 显示「暂无可用预测数据」

#### Scenario: ready 且无事件才真空

- **WHEN** range store 已 ready 且由该 store 派生的预测事件行为空
- **THEN** 事件卡片区 MUST 显示「暂无可用预测数据」（或等价真空文案）

### Requirement: Compact prediction layout SHALL be a two-column waterfall

When the smart prediction page uses the compact (non-list) card layout, event cards SHALL be arranged in a two-column waterfall (masonry-like) such that card heights follow content and MUST NOT be forced to a uniform cell aspect ratio. The compact layout MUST remain the default for first-time users, and the user’s list-vs-compact choice MUST continue to persist locally. The persisted compact preference MAY reuse the existing `grid` storage value.

智能预测紧凑布局 **必须** 为双列瀑布流（高度随内容，**不得** 强制统一宽高比）；紧凑 **必须** 仍为首次默认；列表/紧凑偏好 **必须** 本地持久化（紧凑键可沿用既有 `grid`）。

#### Scenario: 瀑布流非等高

- **WHEN** 布局为紧凑且存在至少两张内容高度不同的事件卡
- **THEN** 双列排列 MUST 允许卡片顶边不对齐（错落）
- **AND** MUST NOT 使用强制统一 `childAspectRatio` 裁切内容

#### Scenario: 默认与记忆

- **WHEN** 用户首次无布局偏好打开智能预测页
- **THEN** MUST 以紧凑（瀑布流）展示
- **AND** 用户切到列表并重启后 MUST 仍为列表

### Requirement: Waterfall cards SHALL place a larger event logo above the countdown

In compact/waterfall cards, when forecast is enabled and a prediction exists, the client MUST show a larger centered event logo above the countdown (and MUST NOT require a small logo in the title row). The title row MUST still show the event name and forecast toggle. Countdown and overdue copy rules from prior changes MUST remain unchanged.

瀑布流卡在推演开启且可预测时，**必须** 在倒计时上方居中展示更大事件图，标题行 **不得** 再要求小 logo；标题行 **必须** 仍有事件名与推演开关；倒计时/超时规则不变。

#### Scenario: 图在倒计时上

- **WHEN** 紧凑布局下事件 A 推演开启且可预测
- **THEN** 卡片 MUST 在倒计时上方展示居中放大的事件 logo
- **AND** 标题行 MUST NOT 再放置该事件小 logo（仅名 + 开关）

### Requirement: Soonest upcoming event logo SHALL pulse with a heartbeat animation

Among compact cards that are forecast-enabled, have a prediction, and are not overdue, the client MUST pick the event with the earliest `nextAt` and MUST apply a continuous heartbeat (scale pulse) animation to that card’s large logo. Other cards’ logos MUST remain static. If no such non-overdue predicted event exists, no heartbeat animation is required.

在推演开启、可预测且未超时的事件中，**必须** 对 `nextAt` 最早者的大图施加持续心跳缩放；其它卡大图静止；若无此类事件则不要求心跳。

#### Scenario: 最近未超时者心跳

- **WHEN** 紧凑布局下事件 A 的 `nextAt` 早于其它未超时可预测事件，且 A 推演开启
- **THEN** A 的大图 MUST 持续心跳动画
- **AND** 其它事件大图 MUST NOT 同步心跳

#### Scenario: 全超时无心跳

- **WHEN** 所有可预测开启事件均已逾期
- **THEN** 紧凑卡大图 MUST NOT 被要求展示心跳动画

### Requirement: Smart prediction page SHALL show a next-3-hours timeline under care alerts when both have content

When there exists at least one forecast-enabled predicted event whose `nextAt` is at or before `now + 3 hours` (including overdue `nextAt` values), the client MUST render a timeline block titled「接下来3小时」in the smart prediction page chrome (typically below the care-alert card area). Each segment MUST be formatted like `HH:mm 左右{eventName}` and segments MUST be joined with「 → 」, ordered by ascending `nextAt`. Forecast-disabled events MUST NOT appear. The timeline MUST NOT require a non-empty「值得留意」list. If no segment qualifies, the timeline block MUST NOT be shown.

当存在推演开启、可预测且 `nextAt ≤ now+3h`（含已超时）的事件时，客户端 **必须** 在智能预测页展示「接下来3小时」时间线（通常在留意卡片区下方）；段落为 `HH:mm 左右{事件名}`，以「 → 」连接并按 `nextAt` 升序；推演关闭 **不得** 入列；**不得** 要求「值得留意」非空；无窗内段落时 **不得** 展示该块。

#### Scenario: 有窗内事件

- **WHEN** 事件 A、B 推演开启、`nextAt` 均在 now+3h 内（可含超时）
- **THEN** 页面 MUST 出现「接下来3小时」时间线
- **AND** 文案 MUST 含按时间排序的「左右」段落并以「 → 」连接

#### Scenario: 空留意仍可展示

- **WHEN** 值得留意为空，且存在窗内预测事件
- **THEN** MUST 仍可展示「接下来3小时」时间线块

#### Scenario: 推演关闭排除

- **WHEN** 事件 C 推演关闭且其 `nextAt` 本在窗内
- **THEN** 时间线 MUST NOT 包含事件 C

### Requirement: Next-3-hours timeline SHALL wrap with expand/collapse and navigate to feeding home

The timeline body MUST wrap onto multiple lines when content is long. By default the body MUST be collapsed to a limited number of visible lines; the client MUST provide an expand/collapse control that toggles full vs collapsed text without navigating. Activating the primary timeline tap target (the timeline content or card, excluding the expand/collapse control) MUST navigate to the feeding home page of the main pager and MUST NOT open companion chat.

时间线正文过长时 **必须** 折行；默认收起为有限行数；**必须** 提供仅切换展开/收起、不导航的控件；点击时间线主热区 **必须** 进入喂养主页，**不得** 打开陪伴聊天。

#### Scenario: 展开收起

- **WHEN** 时间线正文超出默认收起行数
- **THEN** 用户 MUST 能通过展开/收起控件在完整与收起间切换
- **AND** 该控件 MUST NOT 单独触发页面导航

#### Scenario: 点击进喂养页

- **WHEN** 用户点击时间线主内容区（非展开控件）
- **THEN** 客户端 MUST 切换至喂养主页（PageView feeding）
- **AND** MUST NOT 打开陪伴聊天

### Requirement: Grid prediction event cards SHALL start the same add-event flow as feeding home

When the smart prediction page is in grid/waterfall layout, activating a prediction event card (excluding the forecast toggle control) MUST start the same add-event flow as tapping that event on the feeding home event grid: if the event has children in the catalog, the client MUST present the event catalog picker and continue only with the selected leaf; then the client MUST apply the same type-specific add behavior for `time` / `one` / `number` (including remote/device gate, active-timing guard for timing events, and number sheet when required) and MUST submit via the existing history add API. After a successful add, the client MUST remain on the smart prediction page (MUST NOT force-navigate to feeding solely because of this tap). Activating the forecast toggle MUST NOT start the add-event flow. List/non-compact cards are out of scope for this requirement.

智能预测页处于网格/瀑布流布局时，激活事件卡片（不含推演开关）**必须** 启动与喂养主页事件格相同的加事件流程：有子事件时 **必须** 弹出目录选择并仅对所选叶子继续；随后 **必须** 按 `time`/`one`/`number` 走同一类型逻辑（含远程/设备门闩、计时中守卫、数量 sheet）并经现有历史添加 API 提交；成功后 **必须** 留在智能预测页（**不得** 仅因该点击强制切到喂养页）；操作推演开关 **不得** 触发加事件；非 compact 列表卡不在本要求范围内。

#### Scenario: 网格父事件选叶子后添加

- **WHEN** 用户在网格布局点击某父事件卡片且 catalog 有子事件
- **THEN** 客户端 MUST 展示事件目录选择 sheet
- **AND** 用户选定叶子后 MUST 按该叶子类型执行添加（与喂养主页一致）
- **AND** 成功后 MUST 仍停留在智能预测页

#### Scenario: 网格叶子直接添加

- **WHEN** 用户在网格布局点击无子事件的叶子卡片且事件类型为 time 或 one
- **THEN** 客户端 MUST 先弹出确认是否添加该事件
- **AND** 用户确认后 MUST 按该事件类型执行添加
- **AND** MUST NOT 因此改变喂养主页事件格（喂养页无此确认）

#### Scenario: 网格 number 叶子不经确认

- **WHEN** 用户在网格布局点击无子事件且类型为 number 的叶子卡片
- **THEN** 客户端 MUST NOT 先弹出「是否添加」确认
- **AND** MUST 直接进入数量录入 sheet（与喂养主页一致）

#### Scenario: picker 选出的叶子不经确认

- **WHEN** 用户在网格布局点击父事件并在目录中选定叶子
- **THEN** 客户端 MUST NOT 再弹出「是否添加」确认
- **AND** MUST 按该叶子类型执行添加

#### Scenario: 推演开关不触发添加

- **WHEN** 用户仅切换网格卡片上的推演开关
- **THEN** 客户端 MUST NOT 因此打开子事件选择或提交历史添加

### Requirement: Prediction bottom tip visibility SHALL match widget tip text presence

The smart prediction page bottom tip bar SHALL become visible when the locally cached widget tip body text (trimmed) is non-empty, and MUST NOT hide that bar solely because the tip day key is missing or is not the current local calendar day. When the trimmed tip body is empty or absent, the page MUST hide the entire bottom tip bar. 智能预测页底栏 tip **必须**在本地缓存的小组件 tip 正文（trim 后）非空时展示，**不得**仅因 tip 的 dayKey 缺失或非当日而隐藏；正文空或缺省时 **必须**隐藏整条底栏。

#### Scenario: 有 tip 正文即显示底栏（不要求当日）

- **WHEN** SharedPreferences（或等价）中小组件 tip 正文 trim 后非空，且 dayKey 缺失或不是今天
- **AND** 用户停留在智能预测页
- **THEN** 页面 MUST 渲染底部 tip 条（横向跑马灯形态沿用既有底栏要求）
- **AND** MUST NOT 因 dayKey 非当日而隐藏该条

#### Scenario: 无 tip 正文则隐藏

- **WHEN** tip 正文缺失或 trim 后为空
- **THEN** 页面 MUST NOT 渲染底部 tip 条占位

### Requirement: Tip cache updates SHALL refresh prediction tip display

After the client successfully writes a non-empty widget tip body into the tip cache used by the prediction page (including home-widget sync paths that persist tip text for display), the smart prediction tip provider (or equivalent) MUST re-read that cache so a previously empty bottom tip bar can appear without requiring an unrelated navigation away from the prediction page. 客户端将非空 tip 正文写入预测页所用 tip 缓存后（含会持久化 tip 文案的小组件 sync 路径），预测 tip provider（或等价）**必须**重新读取缓存，使先前为空的底栏可在不离开预测页的情况下出现。

#### Scenario: sync 写入 tip 后底栏出现

- **WHEN** 用户已在智能预测页且当时 tip 缓存为空故底栏隐藏
- **AND** 随后小组件 tip 同步将非空正文写入 tip 缓存
- **THEN** 预测页 MUST 在合理时间内展示底部 tip 条（经 invalidate / 重 peek 或等价），MUST NOT 一直停留在「已有文案仍不显示」状态直至用户强制杀进程

### Requirement: Bottom tip horizontal marquee SHALL scroll at half prior speed

When the bottom tip bar scrolls horizontally due to overflow, the marquee linear speed MUST be approximately half of the previous client default (previously about 36 logical pixels per second, now about 18). Short text that does not overflow MUST remain static. 当底栏 tip 因溢出而横向滚动时，跑马灯线速度 **必须**约为先前默认的一半（先前约 36 逻辑像素/秒，现约 18）；未溢出短文 **必须**保持静止。

#### Scenario: 溢出文案更慢滚动

- **WHEN** 底栏 tip 正文宽度超过可视宽度因而启用横向跑马灯
- **THEN** 滚动线速度 MUST 约为变更前一半（约 18 logical px/s）

#### Scenario: 短文仍静止

- **WHEN** 底栏 tip 正文宽度未超过可视宽度
- **THEN** 文案 MUST NOT 横向滚动动画

### Requirement: Prediction header SHALL show baby avatar nickname and age

The smart prediction page top bar MUST NOT show the static title「智能预测」as the primary heading. It SHALL show the current baby’s avatar, nickname, and age-in-months text derived from `birthDate` (via `formatBabyAgeText` or equivalent). Layout toggle and other existing trailing actions MAY remain.

智能预测顶栏 **不得** 以「智能预测」作为主标题；**必须** 展示宝宝头像、昵称与由生日计算的月龄文案；布局切换等既有尾部动作 MAY 保留。

#### Scenario: 有宝宝资料时展示身份条

- **WHEN** 用户打开智能预测页且本地宝宝资料可用
- **THEN** 顶栏 MUST 展示头像、昵称与月龄文案
- **AND** MUST NOT 展示主标题「智能预测」

#### Scenario: 月龄随生日计算

- **WHEN** 宝宝生日对应完整月龄为 N（N≥1）
- **THEN** 顶栏月龄文案 MUST 与 `formatBabyAgeText` 规则一致（如「N个月啦」或岁/月组合）

### Requirement: Tapping prediction header avatar SHALL open baby profile editor

Only the baby avatar hit target on the prediction header SHALL navigate to the app settings route (`/settings`). Tapping nickname or age text MUST NOT open settings solely for that tap. Unauthenticated users MUST follow the same login gate as other settings entries. This **replaces** the prior requirement that the avatar open `/settings/baby`.

仅头像热区 **必须** 进入设置总页 `/settings`；点击昵称/月龄 **不得** 仅因此进入设置；未登录 **必须** 与设置入口同一登录门；本要求 **取代** 头像进入 `/settings/baby` 的既有约定。

#### Scenario: 点击头像进设置

- **WHEN** 已登录用户在预测顶栏点击宝宝头像
- **THEN** 客户端 MUST 打开 `/settings`

#### Scenario: 点击昵称不进设置

- **WHEN** 用户点击预测顶栏昵称或月龄文案（非头像）
- **THEN** 客户端 MUST NOT 仅因此打开 `/settings`

#### Scenario: 未登录点头像

- **WHEN** 未登录用户点击预测顶栏头像
- **THEN** 客户端 MUST 走与设置入口一致的登录引导（如 `/login`）

### Requirement: Smart prediction empty gap state SHALL host recall onboarding

While root-event prediction gaps exist, the smart prediction page main content area SHALL host the recall onboarding PageView (floating cards) as specified by `prediction-recall-onboarding`. After the user completes the finale CTA, the page SHALL show the normal prediction list/grid (and related chrome) using history merged with any remaining seeds.

存在根事件推演缺口时，智能预测主内容区 **必须** 承载量身定做 PageView；用户完成收尾 CTA 后 **必须** 展示合并种子后的正常预测列表/瀑布流。

#### Scenario: 缺口时主区为引导

- **WHEN** 智能预测页检测到至少一个根事件缺口且引导未结束
- **THEN** 主内容区 MUST 展示量身定做悬浮卡流程
- **AND** MUST NOT 仅以无 CTA 的「暂无可用预测数据」作为唯一空态

#### Scenario: CTA 后正常预测

- **WHEN** 用户已点击收尾 CTA 且种子/历史已可驱动至少部分预测
- **THEN** 页面 MUST 展示正常智能预测卡片列表或瀑布流（及既有顶栏等 chrome）

### Requirement: Cold prediction page SHALL keep identity header over skeleton

In cold demo states, the smart prediction page SHALL keep the baby identity header (avatar, nickname, age placeholders as applicable) while showing skeleton rows and the fixed healthy care-alert card. Layout toggle MAY remain.

冷态下预测页 **必须** 保留身份顶栏，并同时展示骨架行与固定健康留意卡；布局切换 MAY 保留。

#### Scenario: 冷态顶栏与骨架同屏

- **WHEN** 智能预测页处于冷态骨架模式
- **THEN** UI MUST 展示身份顶栏
- **AND** MUST 展示骨架预测行
- **AND** MUST 展示固定健康值得留意卡

### Requirement: Cold prediction page SHALL layer auth or bind gate over skeleton

While the smart prediction page is in a cold demo state due to not being logged in or not being bound, the client SHALL keep the demo skeleton and fixed healthy care-alert card visible underneath the applicable login or bind gate Dialog from `prediction-gate-dialog`. Layout toggle and identity header MAY remain.

因未登录或未绑定而处于冷态时，客户端 **必须** 在登录/绑定引导 Dialog 下方保留骨架与固定健康留意卡；布局切换与身份顶栏 MAY 保留。

#### Scenario: 未登录骨架与登录 Dialog 同屏

- **WHEN** 用户未登录打开智能预测页且登录引导可见
- **THEN** Dialog 下方 MUST 仍展示骨架预测行与假留意卡

#### Scenario: 未绑定骨架与绑定 Dialog 同屏

- **WHEN** 用户已登录未绑定且绑定引导可见
- **THEN** Dialog 下方 MUST 仍展示骨架预测行与假留意卡

### Requirement: Grid card SHALL show active-timing chrome instead of nextAt countdown

When the smart prediction page is in grid/waterfall（compact）layout and the event for a card has an active timing history record (`eventNumber == 0` and end unset per existing `isActiveTimingRecord` rules), the card MUST NOT show the `nextAt` countdown main area or the large logo above that countdown. The card SHALL show: the **leaf** event logo (resolved from the active timing record via catalog lookup such as `lookupEventForRecord`) to the left of the **leaf** event display name; elapsed active duration in the card body using the same formatting rules as feeding active timing (`MM:SS` under one hour, `HH:MM:SS` at one hour or more); a bottom Stop control that ends the timing session via the existing history update API without a confirmation dialog; and MUST keep the forecast（推演）toggle on the title row. Elapsed text color and Stop control emphasis color MUST use the leaf event brand accent when resolvable. While Stop is enabled (not in-flight), the Stop control MUST play a continuous heartbeat scale animation. While a stop request is in flight, the heartbeat animation MUST pause and the control MAY show a busy label. If the leaf definition cannot be resolved, the client MUST fall back to a non-empty name (record or root row name) and a safe logo/accent fallback without crashing. Elapsed display MUST refresh at least every second while visible. Vertical list（non-compact）cards are out of scope for this requirement.

智能预测页处于网格/瀑布流（compact）布局且该卡事件存在进行中计时历史时，卡片 **不得** 展示指向 `nextAt` 的倒计时主区及其上方大图；**必须** 在标题左侧展示由进行中历史解析出的**叶子**事件 logo，标题文案 **必须** 为该叶子展示名；卡身 **必须** 展示已计时长（格式与喂养进行中计时一致）；底部「停止」经既有历史更新接口结束计时、**不得** 二次确认；标题行 **必须** 仍保留推演开关。已计时长与停止强调色在可解析时 **必须** 使用叶子事件品牌色。停止可点时 **必须** 持续心跳缩放动画；停止请求进行中时 **必须** 暂停心跳并可显示忙碌态。叶子定义不可解析时 **必须** 回退为非空名称与安全 logo/色，不得崩溃。可见时已计时长 **必须** 至少每秒刷新。纵向列表（非 compact）卡不在本要求范围内。

#### Scenario: 计时中展示叶子身份

- **WHEN** 布局为网格且根事件卡下存在叶子事件的进行中计时，且目录可解析该叶子
- **THEN** 标题旁 logo MUST 为该叶子事件图
- **AND** 标题文案 MUST 为该叶子事件名
- **AND** 已计时长与停止控件强调色 MUST 使用该叶子品牌色（可解析时）

#### Scenario: 计时中网格卡布局

- **WHEN** 布局为网格且事件 A 存在进行中计时记录
- **THEN** 卡身 MUST 显示递增的已计时长（非 `nextAt` 倒计时）
- **AND** 底部 MUST 有「停止」控件
- **AND** 标题行 MUST 仍显示推演开关
- **AND** MUST NOT 展示 `nextAt` 倒计时主区或倒计时上方大图

#### Scenario: 停止按钮心跳

- **WHEN** 网格计时中卡片展示「停止」且未在停止请求中
- **THEN** 「停止」控件 MUST 持续播放心跳缩放动画

#### Scenario: 停止进行中暂停心跳

- **WHEN** 用户已点击「停止」且请求尚未结束
- **THEN** 心跳动画 MUST 暂停
- **AND** 控件 MUST 呈现忙碌态（如「…」）且不可再次触发

#### Scenario: 停止结束计时

- **WHEN** 用户在网格计时中卡片点击「停止」且更新成功
- **THEN** 该历史记录 MUST 变为已结束
- **AND** 该卡片 MUST 退出计时中 chrome（恢复适用的非计时网格展示）

#### Scenario: 列表态不变

- **WHEN** 布局为纵向列表且事件 A 存在进行中计时
- **THEN** 本 Requirement MUST NOT 要求列表卡改为网格计时中 chrome

### Requirement: Prediction care-alert strip SHALL recover from never-fetched idle

On the smart prediction page, the care-alert card MUST not remain indefinitely on「加载中…」when no care-alert fetch is in flight. After the fetch gate becomes allowed, the page’s host MUST ensure daily load is attempted; if the card is idle-not-ready, the user MUST be able to force refresh via the empty-family refresh control.

智能预测页留意条在无进行中的拉取时 **不得** 无限「加载中…」；门闸放行后宿主 **必须** 尝试 ensure；若处于未就绪空闲，用户 **必须** 能经空态族刷新 force 重试。

#### Scenario: 冷启动后出现 daily 请求或可刷新空态

- **WHEN** 用户冷启动进入预测主页且七日 range 已成功返回非空列表
- **THEN** 在合理时间内客户端 MUST 发起 care-alert daily，或卡片 MUST 进入可刷新空态族（不得永久仅「加载中…」）

### Requirement: Auth 冷态预测页 MUST 用滑动引导大卡替换留意与接下来3小时

When the user is not logged in, or is logged in but unbound, the smart prediction page MUST hide the care-alert（值得留意）panel and the next-three-hours（接下来3小时）panel, including any demo/skeleton variants of those panels. In their place the client MUST show a single large guide card that instructs the user to swipe left to the square（UCG）page and swipe right to the feeding page. The guide card MUST NOT include navigation action buttons, MUST NOT navigate the home pager on card body tap, and MUST NOT open the login or bind gate by itself. The prediction event demo-skeleton grid MUST remain visible below the guide card. Left and right chevron/arrow affordances on the guide card MUST continuously animate with horizontal motion and a heartbeat-style scale pulse to draw attention. When the user is logged in and bound, care-alert and next-three-hours behavior MUST remain as before（including demo panels during bound empty-history onboarding）.

未登录或已登录未绑定时，智能预测页 **必须** 隐藏「值得留意」与「接下来3小时」面板（含其演示/骨架变体），并代之以一张滑动引导大卡，提示左滑进广场、右滑进喂养。大卡 **不得** 含跳转操作按钮、**不得** 因点中间文案区切换主壳、**不得** 自行打开登录/绑定门闸。大卡下方 **必须** 仍展示预测事件冷态骨架网格。大卡左右箭头 **必须** 持续水平位移并配合心跳式缩放以吸睛。已登录已绑定时，值得留意与接下来3小时行为 **必须** 保持原状（含已绑定空历史量身定做期间的演示面板）。

#### Scenario: 未登录展示滑动引导大卡

- **WHEN** 用户未登录并进入智能预测页
- **THEN** UI MUST NOT 展示「值得留意」面板
- **AND** MUST NOT 展示「接下来3小时」面板
- **AND** MUST 展示滑动引导大卡（含左滑广场 / 右滑喂养说明）
- **AND** MUST 仍展示预测事件骨架网格
- **AND** 大卡 MUST NOT 含跳转按钮

#### Scenario: 已登录未绑定同样替换

- **WHEN** 用户已登录、无可用 deviceNo，进入智能预测页
- **THEN** UI MUST 与未登录相同：滑动引导大卡替换留意与接下来3小时，并保留骨架网格

#### Scenario: 已绑定空历史不替换为滑动引导

- **WHEN** 用户已登录已绑定且处于空历史量身定做冷态
- **THEN** UI MUST NOT 因本需求强制展示滑动引导大卡替代留意/接下来3小时
- **AND** MAY 继续展示演示留意卡与接下来3小时（或既有量身定做 chrome）

#### Scenario: 箭头持续动效

- **WHEN** 滑动引导大卡可见
- **THEN** 左右箭头 affordance MUST 持续播放水平位移动画与心跳式缩放动画

### Requirement: Tap swipe-guide chevrons MUST show directional teach dialogs
When the Auth cold-state swipe guide card is visible, tapping the left chevron MUST show a glass instructional dialog whose title is「请向左滑动」and body is「左滑可进入广场，看看真实带娃家庭」. Tapping the right chevron MUST show a glass instructional dialog whose title is「请向右滑动」and body is「右滑可进入喂养，记录宝宝作息」. Either dialog MUST dismiss via a confirmation control such as「知道了」and MUST NOT change the home pager page, MUST NOT navigate to UCG or feeding routes, and MUST NOT open the login or bind gate. Tapping only the center title/subtitle of the guide card MUST NOT open those dialogs. Auth 冷态滑动引导大卡：点左/右箭头分别弹出左右文案不同的玻璃引导弹框；关闭后不跳页、不开门闸；仅点中间文案不得弹框。

#### Scenario: Tap left chevron teaches left swipe
- **WHEN** 滑动引导大卡可见且用户点击左箭头
- **THEN** 客户端 MUST 展示引导弹框，标题为「请向左滑动」，正文含左滑进广场说明
- **AND** MUST NOT 切换主壳 PageView 或打开登录/绑定门闸

#### Scenario: Tap right chevron teaches right swipe
- **WHEN** 滑动引导大卡可见且用户点击右箭头
- **THEN** 客户端 MUST 展示引导弹框，标题为「请向右滑动」，正文含右滑去喂养说明
- **AND** MUST NOT 切换主壳 PageView 或打开登录/绑定门闸

#### Scenario: Center copy does not open teach dialog
- **WHEN** 用户仅点击滑动引导大卡中间标题或副文案
- **THEN** 客户端 MUST NOT 因此打开左/右引导弹框

### Requirement: 预测页横屏 MUST 使用左身份栏与右多列瀑布

When the smart prediction page is displayed in `Orientation.landscape`, the client MUST lay out a left identity rail and a right event-card region. The left rail MUST show the baby display nickname and, when age is shown, the age text, using vertical typography; when vertical space is insufficient, the client MUST truncate the age text from the tail (and MAY truncate the nickname from the tail) rather than overflowing the rail. The client MUST lay out landscape as **three horizontal regions**: left identity rail, **center** compact waterfall (`Expanded`), and a **dedicated right column** for the density control. Event cards MUST NOT render under or overlap the density column. The right column MUST show vertical hint text **「拖动调整大小」** stacked above the track using the same vertical typography style as the identity rail. The track MUST extend from below the hint to the bottom safe area (dynamic height, not a fixed short track). The user MUST adjust column count by **dragging** on the track: **up** MUST decrease columns (larger cards), **down** MUST increase columns (smaller cards). The UI MUST NOT display the numeric column count. The track MUST clamp column count to the inclusive range **3–7** and MUST persist locally. When no persisted column count exists, the default MUST be **3** when `MediaQuery` shortest side is below 600 logical pixels and **5** when shortest side is at least 600. The center region MUST render the compact waterfall using the effective column count. Portrait orientation MUST keep two-column waterfall when compact and MUST NOT show the landscape density track.

智能预测页横屏时 **必须** 左身份栏 + 中 compact 瀑布 + 右密度轨三栏布局；事件卡 **不得** 盖住右缘拖动区。左栏 **必须** 竖排昵称与月龄；高度不足时 **必须** 从尾部省略月龄（**可** 省略昵称尾部），**不得** 越界。右栏 **必须** 展示纵向密度轨（真拖）：轨上方 **必须** 竖排提示「拖动调整大小」；轨 **必须** 自提示下方拉满至屏底安全区（动态高度）；**向上** 减少列数（大卡）、**向下** 增加列数（小卡）；**不得** 展示列数数字；范围 **3–7** 并持久化；无存档时手机默认 **3** 列、平板默认 **5** 列。竖屏 **不得** 展示该控件。

#### Scenario: 手机横屏默认三列

- **WHEN** 用户在横屏打开预测页、最短边 < 600 且无持久化列数
- **THEN** 瀑布 MUST 为三列

#### Scenario: 平板横屏默认五列

- **WHEN** 用户在横屏打开预测页、最短边 ≥ 600 且无持久化列数
- **THEN** 瀑布 MUST 为五列

#### Scenario: 密度轨拖动增减列数

- **WHEN** 用户在密度轨上向下拖至更大档位且当前列数 < 7
- **THEN** 列数 MUST 增加并重排瀑布
- **WHEN** 用户在密度轨上向上拖至更小档位且当前列数 > 3
- **THEN** 列数 MUST 减少

#### Scenario: 密度轨不展示数字

- **WHEN** 用户在横屏查看右缘密度轨
- **THEN** UI MUST NOT 展示列数阿拉伯数字标签

#### Scenario: 右缘密度轨竖排提示与满高轨道

- **WHEN** 用户在横屏查看智能预测页
- **THEN** 右缘 MUST 在密度轨上方竖排展示「拖动调整大小」
- **AND** 密度轨 MUST 自提示下方延伸至屏底安全区

#### Scenario: 三栏布局事件不遮挡密度轨

- **WHEN** 用户在横屏查看智能预测页且存在事件卡
- **THEN** 布局 MUST 为左身份栏、中瀑布、右密度轨
- **AND** 事件卡 MUST NOT 覆盖或绘制于右密度轨列之上

### Requirement: 预测页横屏 MUST 沉浸隐藏系统栏并保持亮屏

When the smart prediction page is visible and the device orientation is landscape, the App client MUST enter an immersive system UI mode that hides the status bar (sticky immersive equivalent to `SystemUiMode.immersiveSticky` or documented equivalent) and MUST maximize the prediction content by not applying top/bottom `SafeArea` insets that reserve status-bar space. While that condition holds, the client MUST keep the screen awake (wakelock) so the system MUST NOT auto-lock/sleep solely due to idle timeout. When orientation returns to portrait, or the smart prediction page is no longer the visible home pager page, the client MUST restore normal system UI (e.g. edge-to-edge) and MUST release the wakelock. Web MAY no-op these platform APIs. Feeding and UCG pages are out of scope for this requirement.

智能预测页可见且设备为横屏时，App 客户端 **必须** 进入隐藏状态栏的沉浸式系统 UI（sticky 沉浸，等价于 `SystemUiMode.immersiveSticky` 或已文档化等价物），并 **必须** 通过取消顶/底 `SafeArea` 状态栏占位以最大化预测内容。该条件成立期间客户端 **必须** 保持屏幕常亮（wakelock），使系统 **不得** 仅因空闲超时自动熄屏锁屏。当恢复竖屏，或智能预测页不再是主页 PageView 的当前可见页时，客户端 **必须** 恢复常规系统 UI（如 edge-to-edge）并 **必须** 释放 wakelock。Web MAY 对这些平台 API 空操作。喂养页与 UCG 页不在本需求范围。

#### Scenario: 预测页横屏进入沉浸与常亮

- **WHEN** 用户在智能预测页且设备为横屏
- **THEN** 客户端 MUST 隐藏系统状态栏（沉浸 sticky）
- **AND** 预测内容 MUST NOT 被状态栏 SafeArea 顶/底占位压缩
- **AND** 客户端 MUST 启用屏幕常亮

#### Scenario: 回竖屏恢复

- **WHEN** 用户仍在智能预测页但设备转回竖屏
- **THEN** 客户端 MUST 恢复常规系统 UI
- **AND** MUST 关闭屏幕常亮

#### Scenario: 滑离预测页恢复

- **WHEN** 用户处于预测页横屏沉浸中，滑到喂养或广场页
- **THEN** 客户端 MUST 恢复常规系统 UI
- **AND** MUST 关闭屏幕常亮

#### Scenario: 喂养横屏不受影响

- **WHEN** 用户在喂养页且设备为横屏
- **THEN** 本需求 MUST NOT 要求喂养页启用预测页的沉浸与常亮策略

### Requirement: 预测横屏瀑布流 MUST 保留上边距

When the smart prediction page renders the landscape event waterfall/grid, the client MUST apply a non-zero top content padding so the first card row is not flush against the physical top edge under immersive mode. The top padding SHOULD align visually with the landscape identity rail top inset (approximately 12 logical pixels). Portrait layout padding rules MAY remain unchanged. 智能预测页横屏渲染事件瀑布流/网格时，客户端 MUST 施加非零顶部内容边距，使第一行卡片在沉浸模式下不贴齐物理顶边；顶部边距 SHOULD 与横屏身份栏上内边距视觉对齐（约 12 逻辑像素）。竖屏边距规则 MAY 保持不变。

#### Scenario: 横屏第一行不贴顶

- **WHEN** 用户在智能预测页且设备为横屏并展示事件网格
- **THEN** 第一行卡片顶部与屏幕物理顶边之间 MUST 存在可见空隙（非零 top padding）

#### Scenario: 竖屏不受本需求强制

- **WHEN** 用户在智能预测页竖屏展示瀑布流
- **THEN** 本需求 MUST NOT 要求改变既有竖屏 top padding 契约

### Requirement: 冷态骨架 MUST 在事件列表上方标注虚拟举例

When the smart prediction page uses the demo skeleton (`useDemoSkeleton`: not logged in, not bound, or bound with empty history), the client MUST show a centered banner above the prediction event list/grid with primary text「虚拟事件举例」and secondary text「请右滑补充喂养记录」. The banner MUST appear in both portrait and landscape. When the swipe-guide card is also shown (auth guest chrome), the banner MUST coexist with it (not replace it). When not using the demo skeleton, the banner MUST NOT be shown. 智能预测页使用冷态骨架（`useDemoSkeleton`：未登录、未绑定或已绑定空历史）时，客户端 MUST 在预测事件列表/网格上方居中展示主文「虚拟事件举例」与副文「请右滑补充喂养记录」；竖屏与横屏 MUST 均展示；若同时展示滑动引导大卡，横幅 MUST 与大卡并存；非骨架态 MUST NOT 展示该横幅。

#### Scenario: 未登录骨架显示虚拟举例

- **WHEN** 用户未登录进入智能预测页（`useDemoSkeleton`）
- **THEN** 事件列表上方 MUST 居中显示「虚拟事件举例」与「请右滑补充喂养记录」，且滑动引导大卡仍可展示

#### Scenario: 横屏骨架同步

- **WHEN** 用户在智能预测页横屏且处于 `useDemoSkeleton`
- **THEN** 右侧事件网格上方 MUST 同样显示上述两行文案

#### Scenario: 热态不展示

- **WHEN** 用户已登录已绑定且非空历史（非 `useDemoSkeleton`）
- **THEN** MUST NOT 显示「虚拟事件举例」横幅

### Requirement: Care-alert card SHALL render only when daily fetch succeeded with non-empty items

The smart prediction page MUST render the「值得留意」card if and only if the care-alert daily fetch has succeeded (ready, not failed, not loading) and the client-filtered item list is non-empty. Otherwise the care-alert card area MUST NOT be shown (`SizedBox.shrink` or equivalent), including loading, empty success ("宝宝成长得真棒！"), API failure (including former VIP upsell copy), and cold-demo healthy placeholder cards. The next-3-hours timeline MUST NOT require a non-empty care-alert list.

智能预测页 **仅当** 日拉取成功且过滤后列表非空时 **必须** 展示「值得留意」卡片；loading / 空成功 / 接口异常（含原开通会员文案）/ 冷态健康假卡 **必须** 整块不展示。「接下来3小时」**不得** 要求留意非空。

#### Scenario: 有条目才展示

- **WHEN** 日拉取成功且过滤后至少一项
- **THEN** 页面 MUST 显示值得留意跑马灯卡片

#### Scenario: 空或失败不展示

- **WHEN** 日拉取失败，或成功但过滤后为空，或仍在 loading
- **THEN** 页面 MUST NOT 渲染值得留意卡片占位

#### Scenario: 空留意仍可显示三小时时间线

- **WHEN** 留意过滤后为空或不展示留意卡，且存在推演开启且 nextAt 在 now+3h 内的预测
- **THEN** 页面 MUST 仍可显示「接下来3小时」时间线

### Requirement: Prediction page MUST NOT show a bottom tip marquee

The smart prediction page MUST NOT render a bottom-fixed tip bar or horizontal tip marquee, even when widget tip text is non-empty.

智能预测页 **即使** 有 tip 文案也 **必须 NOT** 渲染底部 tip 条/横向跑马灯。

#### Scenario: 有 tip 文案也不展示底栏

- **WHEN** `widgetTipCardTextProvider`（或等价）返回非空文案
- **THEN** 预测页 MUST NOT 渲染底部 tip 跑马灯

### Requirement: Landscape compact cards MUST scale with cell width

When rendering compact prediction cards in landscape, the client MUST compute a scale factor from the current waterfall cell width relative to the reference cell width at the device-class baseline column count (3 for phone, 5 for tablet). Title font size, auxiliary copy, countdown numerals, title and hero event logos, forecast switch scale, card padding, card border radius, and inter-card gaps MUST multiply the existing compact baseline constants by this scale so that cards fit their column without overflow. Hero logo above the countdown MUST shrink with scale and MUST NOT be replaced solely due to high column count.

横屏 compact 预测卡 **必须** 按当前单元格宽度相对设备档基准列宽计算 scale，并将标题字号、辅助文案、倒计时数字、title/hero logo、推演 Switch 缩放、卡内边距、**卡片圆角**与卡间距在既有 compact 基准上乘以 scale，使各列数下内容可完整展示；倒计时上方 hero logo **必须** 随 scale 缩小，**不得** 仅因列数多而强制改为侧 logo。

#### Scenario: 七列仍完整展示

- **WHEN** 用户将横屏列数设为 7
- **THEN** 事件卡 MUST NOT 因固定字号/logo 尺寸而水平溢出列宽

#### Scenario: 七列圆角随 scale 缩小

- **WHEN** 用户将横屏列数设为 7
- **THEN** 卡片圆角 MUST 随 scale 缩小（基准 18×scale）
- **AND** MUST NOT 保持固定 18dp 导致小卡相对圆角过大

#### Scenario: 基准列数 scale 为 1

- **WHEN** 有效列数等于设备档默认（手机 3 / 平板 5）
- **THEN** scale MUST 约为 1（与变更前视觉一致）

### Requirement: Compact forecast toggle header MUST align title with switch

When rendering a compact prediction event card header, the client MUST lay out two rows. Row 1 MUST vertically center-align the event title with the forecast switch only. The switch layout slot MUST be `52 × switchScale` wide (using `FittedBox`, not layout-inflating `Transform.scale`). Row 2 MUST show overdue relative copy (when present) and the forecast toggle caption on the **same line**, right-aligned so the **right edge** of the caption row aligns with the switch right edge. Both texts MUST use a single line with tail ellipsis and MUST NOT wrap. The client MUST NOT use magic vertical offsets (`toggleLabelOffsetY`) to align toggle copy.

compact 预测卡 header **必须** 两行：第 1 行事件名 **必须** 仅与推演 Switch 纵向对齐；Switch 占位 **必须** 为 `52×switchScale`（`FittedBox`，**不得** 用占满 intrinsic 的 `Transform.scale`）。第 2 行 **必须** 将超时相对文案（若有）与开关说明「关闭/开启{事件名}预测」**同一行**展示，整段右对齐且 **右缘 MUST 与 Switch 右缘对齐**；两段 **必须** 单行尾部省略、**不得** 换行；**不得** 再用 magic 纵向偏移对齐开关文案。

#### Scenario: 列数变化时开关文案仍对齐 Switch

- **WHEN** 用户调整横屏列数导致卡片变窄或变宽
- **THEN** 开关说明文案右缘 MUST 仍与 Switch 右缘对齐
- **AND** 事件名 MUST 仍与 Switch 纵向居中对齐

#### Scenario: 超时与开关文案同一行

- **WHEN** compact 卡片展示超时相对文案且展示开关说明
- **THEN** 两段文案 MUST 位于同一行
- **AND** 整行 MUST 右对齐于 Switch 右缘

#### Scenario: 七列文案单行省略

- **WHEN** 用户在 7 列横屏查看事件卡且文案过长
- **THEN** 超时文案与开关说明 MUST 单行展示且 MUST 尾部省略

### Requirement: Landscape identity rail MUST show baby avatar above nickname

When the smart prediction page is in landscape, the left identity rail MUST show the baby avatar above the vertically stacked nickname. The avatar MUST use the same `BabyAvatar` component and baby display inputs as portrait (`babyId`, `sex`). The avatar MAY be tappable to open settings when the portrait header provides the same affordance.

横屏左身份栏 **必须** 在竖排昵称上方展示宝宝头像，使用与竖屏一致的 `BabyAvatar` 与 `babyId`/`sex` 入参；**可** 与竖屏顶栏一样支持点按进入设置。

#### Scenario: 横屏左栏头像在昵称上

- **WHEN** 用户在横屏查看智能预测页
- **THEN** 左栏 MUST 在竖排昵称上方展示宝宝头像

### Requirement: Landscape density rail MUST provide exit-to-portrait control

When the smart prediction page is displayed in `Orientation.landscape`, the right density column MUST show a compact control **above** the vertical hint「拖动调整大小」. When the user activates this control, the client MUST switch the UI to portrait and MUST restore full device orientation freedom by calling `SystemChrome.setPreferredOrientations(DeviceOrientation.values)`. The control MUST NOT overlap or block vertical dragging on the density track below. Landscape immersive UI and wakelock MUST release through existing landscape lifecycle when orientation returns to portrait.

横屏智能预测页右密度栏 **必须** 在竖排提示「拖动调整大小」**上方** 提供返回竖屏控件。用户触发后 **必须** 切回竖屏，并 **必须** 通过 `SystemChrome.setPreferredOrientations(DeviceOrientation.values)` **恢复全方向**旋转；**不得** 阻挡下方密度轨纵向拖动。回竖屏后横屏沉浸/常亮 **必须** 经现有横屏生命周期释放。

#### Scenario: 点击返回竖屏

- **WHEN** 用户在横屏预测页点击右栏返回竖屏控件
- **THEN** 页面 **MUST** 以竖屏布局展示
- **AND** 系统 **MUST** 允许 `DeviceOrientation.values` 中的全部方向（恢复全方向）

#### Scenario: 返回竖屏不阻挡密度轨

- **WHEN** 用户在横屏查看右密度栏
- **THEN** 返回竖屏控件 **MUST** 位于密度轨与竖排提示之上
- **AND** 密度轨 **MUST** 仍可纵向拖动调整列数

### Requirement: Cast-mode dialog MUST describe exit affordance

The portrait cast-mode confirmation dialog on the smart prediction page MUST NOT state that the user must restart the app to exit landscape. It MUST inform the user that landscape can be exited via the return-to-portrait control on the landscape right rail.

竖屏投屏确认对话框 **不得** 再写「需重启应用才能退出」；**必须** 说明可在横屏右栏使用返回竖屏控件退出。

#### Scenario: 投屏对话框可发现退出方式

- **WHEN** 用户在竖屏打开投屏确认对话框
- **THEN** 文案 **MUST** 提及横屏右栏返回竖屏入口
- **AND** 文案 **MUST NOT** 要求重启应用才能退出横屏

### Requirement: Prediction event cards SHALL show last occurrence left-aligned on hot state

On the smart prediction page, for each rendered prediction event card in hot state (logged-in, bound, not demo skeleton), the client MUST show a left-aligned caption line formatted as `上一次{eventName}：{time}` where `{time}` uses the same local calendar rules as `formatWidgetLastAt` (today `HH:mm`, yesterday `昨天 HH:mm`, else `M月D日`). `{eventName}` MUST match the card title name shown for that row. The last occurrence instant MUST be derived from the root event’s merged history using the same `occurrenceInstant` semantics as prediction (`includeActive: true` for storage on the row). Cards MUST NOT show this line when the card is in active-timing chrome (`activeTiming != null`) or when the card is demo skeleton (`onToggle == null` / equivalent cold demo). Forecast-disabled cards MUST still show the last-occurrence line. Both list layout and grid/waterfall compact layout MUST show the line left-aligned.

智能预测页热态事件卡片 **必须** 靠左展示「上一次{事件名}：{时间}」；数据 **必须** 与 `occurrenceInstant` 一致并写入行模型；进行中计时与冷态骨架 **不得** 展示；推演关闭 **必须** 仍展示；列表与网格 **必须** 均靠左。

#### Scenario: 热态有历史无 nextAt

- **WHEN** 用户已登录已绑定且某事件卡片有历史但 `prediction == null`
- **THEN** 该卡片 MUST 靠左展示「上一次{事件名}：{时间}」
- **AND** MUST NOT 仅展示空 countdown 区而无上次时刻

#### Scenario: 推演关闭仍展示

- **WHEN** 用户关闭某事件推演且该 root 仍有历史记录
- **THEN** 该卡片 MUST 仍展示「上一次{事件名}：{时间}」

#### Scenario: 进行中计时不展示

- **WHEN** 网格卡片处于 active timing chrome（进行中计时）
- **THEN** 该卡片 MUST NOT 展示「上一次」行
- **AND** MUST 仍展示进行中 elapsed 与停止控件

#### Scenario: 冷态骨架不展示

- **WHEN** 预测页处于 demo skeleton（未登录或未绑定）
- **THEN** 骨架卡片 MUST NOT 展示「上一次」行

#### Scenario: 列表与网格均靠左

- **WHEN** 用户在列表布局或网格/瀑布布局查看同一热态事件
- **THEN** 两种布局 MUST 均靠左展示相同的「上一次」文案

### Requirement: Prediction card caption row SHALL place relative time left and toggle hint right

On prediction event cards, the caption row below the title MUST place relative prediction time text (including grid overdue `超时 …` or list `已超时 · …` / upcoming phrases) on the leading (left) side and the forecast toggle hint (`开启/关闭{eventName}预测`) on the trailing (right) side using horizontal space-between alignment. The client MUST NOT keep both strings in a single right-aligned cluster.

预测卡片标题下 caption 行 **必须** 左放相对时间/超时文案、右放推演开关说明；**不得** 再将二者整段靠右堆叠。

#### Scenario: 网格 overdue 左右分布

- **WHEN** 紧凑卡片 overdue 且展示 grid relativeText「超时 X 分钟」
- **THEN** 「超时 X 分钟」MUST 靠左
- **AND** 「关闭{事件名}预测」MUST 靠右

#### Scenario: 列表 upcoming 左右分布

- **WHEN** 列表卡片有 upcoming relativeText
- **THEN** relativeText MUST 靠左
- **AND** toggle hint MUST 靠右

#### Scenario: 无 relativeText 时

- **WHEN** 卡片无 relativeText（例如网格未 overdue）
- **THEN** toggle hint MUST 仍靠右
- **AND** 「上一次」行 MUST 在下一行靠左展示（热态且非计时非骨架）

### Requirement: Prediction cards SHALL offer interval-only recall when prediction is missing but lastAt exists

On the smart prediction page, for each real prediction event card (not demo skeleton) where forecast is enabled, `SmartPredictionRow.prediction` is null, and `SmartPredictionRow.lastAt` is non-null, the card chrome MUST include a visible control to open the per-card interval recall flow defined in `prediction-recall-per-card-interval`. The control MUST NOT appear when forecast is disabled, when a prediction exists, when `lastAt` is null, or on demo skeleton cards.

智能预测页上，对每条真实预测事件卡（非 demo 骨架），当推演开启、`prediction` 为空且 `lastAt` 非空时，卡片 chrome **必须** 包含打开 per-card 仅间隔回忆流程的可见控件；推演关闭、已有 prediction、`lastAt` 为空或 demo 骨架时 **不得** 展示该控件。

#### Scenario: 热态单事件不足样本

- **WHEN** 用户已绑定且有真历史（非空库）且某根卡 `prediction == null` 且 `lastAt != null` 且推演开启
- **THEN** 该卡 MUST 展示间隔回忆控件
- **AND** 点击 MUST 进入仅间隔 Sheet

#### Scenario: 已有 prediction 不展示

- **WHEN** 某根卡已有 `prediction` 与 countdown
- **THEN** 该卡 MUST NOT 展示间隔回忆控件

#### Scenario: 关闭推演不展示

- **WHEN** 用户关闭该根推演
- **THEN** 该卡 MUST NOT 展示间隔回忆控件（与置灰卡一致）

### Requirement: Auth swipe guide card MUST restore UCG swipe hint copy

When the user is logged-out or unbound on the smart prediction page, the swipe guide card MUST remain visible and MUST include the copy「左滑进广场 · 右滑去喂养」(in addition to any generic swipe headline). The card MUST NOT itself contain action buttons that open login/bind. Locked prediction event overlays (when applicable) MUST follow `prediction-event-lock` and MUST NOT replace this auth guide card.

未登录或未绑定时，预测页滑动引导大卡 **必须** 保留，且文案 **必须** 含「左滑进广场 · 右滑去喂养」；大卡 **不得** 自带登录/绑定按钮。

#### Scenario: 大卡含广场文案

- **WHEN** 用户未登录或未绑定且打开预测页，且 UCG 主壳已重开
- **THEN** 页面 MUST 展示滑动引导大卡
- **AND** 文案 MUST 包含「左滑进广场 · 右滑去喂养」

### Requirement: Prediction page MAY host event lock overlays without restoring tip marquee

The smart prediction page MUST apply commercial event lock overlays per `prediction-event-lock` on real rows. The page MUST NOT reintroduce the bottom tip horizontal marquee removed by `pause-ucg-vip-slim-prediction-chrome`. Care-alert visibility MUST remain non-empty-success-only unless a later change explicitly revises it.

预测页 **必须** 按 `prediction-event-lock` 叠事件锁；**不得** 恢复底 tip 跑马灯；留意卡非空成功态规则 **保持**（除非后续变更显式修改）。

#### Scenario: 无底 tip 跑马灯

- **WHEN** 存在 tip 文案缓存
- **THEN** 预测页 MUST NOT 渲染底部 tip 横向跑马灯

### Requirement: Prediction page build MUST NOT ensure feature catalog

While `SmartPredictionScreen` (or equivalent prediction page) is building, the client MUST NOT invoke `featureCatalogStateProvider.notifier.ensureLoaded` (or equivalent) in a way that synchronously updates that notifier’s state during build. Catalog ensure for prediction unlock chrome MUST remain on the home pager shell enter-prediction path (or post-frame / non-build side-effect), not inside the prediction page `build` method.

`SmartPredictionScreen`（或等价预测页）在 `build` 期间 **不得** 调用会同步更新 catalog notifier state 的 `ensureLoaded`。预测开通态所需的 catalog ensure **必须** 留在主壳进预测路径（或 post-frame / 非 build 副作用），**不得** 写在预测页 `build` 内。

#### Scenario: 进预测不依赖 build 内 catalog ensure

- **WHEN** 用户进入智能预测页且需要 catalog 开通态
- **THEN** catalog ensure MUST 由壳层进预测（或其它非 build）路径触发
- **AND** 预测页 `build` MUST NOT 再同步 kick `featureCatalog.ensureLoaded`

#### Scenario: 无 build 期 Riverpod 修改断言

- **WHEN** 已登录用户打开预测页渲染值得留意分支
- **THEN** 客户端 MUST NOT 因预测页 `build` 内 catalog ensure 触发「Tried to modify a provider while the widget tree was building」

### Requirement: Bound hot prediction rows SHALL be catalog-root complete

When the user is logged in and bound (usable deviceNo) and the smart prediction page is rendering hot (non-demo-skeleton) rows, the client MUST emit one prediction row for every catalog root event (`parentId == null`), including roots with no merged history and roots whose forecast is disabled. Absence of history MUST NOT omit the row; it MUST only leave `lastAt` / `prediction` / chart points empty as applicable. The client MUST NOT show the「回忆宝宝习惯」`AppEmptyStateGallery` (or equivalent empty-copy CTA that only reopens recall onboarding) solely because merged history is empty when the catalog has at least one root.

已登录已绑定且热态（非 demo 骨架）时，客户端 **必须** 为目录每一个非子根事件（`parentId == null`）产出一行预测卡，**包括**无合并历史与已关推演的根；无历史 **不得** 省略该行，仅可使 `lastAt` / `prediction` / 图表点为空。当目录至少有一个根时，**不得** 仅因合并历史为空展示「回忆宝宝习惯」类缺省 Gallery（或其仅用于重开量身定做的等价空态 CTA）。

#### Scenario: 空库仍全量根卡

- **WHEN** 用户已绑定、预测 range 就绪且真历史为空、目录含多个无父根
- **THEN** 主内容 MUST 展示覆盖这些根的热态预测卡
- **AND** MUST NOT 展示「回忆宝宝习惯」缺省 Gallery

#### Scenario: 半记录仍出未记过的根卡

- **WHEN** 用户仅对部分根有真历史
- **THEN** UI MUST 仍展示尚未出现过历史的其它无父根卡
- **AND** 有历史的根 MUST 按既有规则填 `lastAt` / `prediction`

#### Scenario: 已关推演仍占位

- **WHEN** 某无父根在 `forecastDisabledIds` 中
- **THEN** 该根 MUST 仍出现在行列表中且 `forecastEnabled == false`
- **AND** MUST NOT 因此被从列表中删除

### Requirement: Sparse hot cards SHALL offer heartbeat add-last CTA when forecast enabled and lastAt missing
热态预测卡在推演开启、`prediction == null` 且 `lastAt == null` 时，**必须** 展示与间隔 CTA /「停止」同风格的全宽事件色心跳控件「补充上一次」；点击 **必须** 走与点卡相同的加事件路径（网格含 `confirmDirectLeafBeforeAdd: true`）且 intent 为 supplement。`lastAt == null` 时 **不得** 展示间隔回忆 CTA。推演关闭时 **不得** 展示「补充上一次」与间隔 CTA。推演关闭时整卡点击 **必须** 仍可加喂养，且 **必须** 使用 `EventRecordIntent.add`（**不得** 使用 supplement）；该行为由 `prediction-off-card-add` 约束。When forecast is enabled, prediction is null, and lastAt is null, the card MUST show the heartbeat「补充上一次」CTA wired to the same path as card tap with supplement intent. When forecast is disabled, those CTAs MUST be hidden, but card-body tap MUST still add via `EventRecordIntent.add` (not supplement).

#### Scenario: 无 lastAt 展示补充上一次
- **WHEN** 热态某根卡 `forecastEnabled == true`、`lastAt == null`、`prediction == null`
- **THEN** 卡上 MUST 出现「补充上一次」心跳按钮
- **AND** MUST NOT 出现「补充大概多久一次」

#### Scenario: 点补充上一次等同点卡补齐
- **WHEN** 用户点击该「补充上一次」
- **THEN** App MUST 走与点该卡相同的 `handleEventGridTap` 补齐路径（supplement）

#### Scenario: 关推演无补齐 CTA
- **WHEN** 热态某根卡 `forecastEnabled == false`
- **THEN** 卡上 MUST NOT 出现「补充上一次」或「补充大概多久一次」

#### Scenario: 关推演点卡仍可 add
- **WHEN** 热态某根卡 `forecastEnabled == false` 且非计时中，用户点击卡片主体
- **THEN** App MUST 以 `EventRecordIntent.add` 打开加喂养流程
- **AND** MUST NOT 走 supplement 补齐引导

### Requirement: Prediction event card chrome SHALL be driven by parameters not per-type widgets

The hot prediction event card MUST render sparse / interval-fill / countdown / active-timing chrome from a single card widget (or equivalent) whose visible actions and body are determined by input parameters or a derived action list, and MUST NOT introduce separate top-level card widget types solely for empty-history vs partial-history vs interval-gap.

热态预测事件卡的稀疏补齐 / 间隔补齐 / 倒计时 / 计时中 chrome **必须** 由单一卡片组件（或等价）依据入参或派生 action 列表展示，**不得** 仅为空历史、半历史、缺间隔等分别引入顶层分型卡片 Widget。

#### Scenario: 同一卡组件切换状态

- **WHEN** 同一根事件从无 `lastAt` 变为有 `lastAt` 仍无 `prediction`，再变为有 `prediction`
- **THEN** UI MUST 仍由同一卡片组件实例族渲染
- **AND** 可见 CTA / body MUST 随入参从「补充上一次」变为「补充大概多久一次」再变为 countdown

### Requirement: Hot prediction cards SHALL open feeding history edit sheet from last-occurrence label

When a hot (non-demo-skeleton) prediction event card shows the「上一次{事件名}：…」label and the client can resolve a **real** feeding `HistoryRecord` (not a recall-seed synthetic record) as the latest occurrence under that catalog root from home and/or prediction-range history, activating the label MUST open the same `showHomeHistoryEditSheet` used on the feeding history list for that record. The tap MUST NOT trigger the card’s add-event path. When the label shows「暂无」or no real record can be resolved, the label MUST NOT be tappable for edit.

热态预测卡展示「上一次{事件名}：…」且客户端能从喂养 home 与/或预测 range **真历史**解析出该目录根下最新一条非回忆种子 `HistoryRecord` 时，点按该文案 **必须** 打开与喂养历史列表相同的 `showHomeHistoryEditSheet`。该点按 **不得** 触发整卡加事件路径。「暂无」或无法解析真记录时，该文案 **不得** 作为编辑入口可点。

#### Scenario: 有真记录点上一次进编辑

- **WHEN** 热态某根卡展示「上一次…」且该 root 在真喂养历史中存在至少一条记录
- **THEN** 点按该文案 MUST 打开 `showHomeHistoryEditSheet`，record 为该 root 最近发生的真记录
- **AND** MUST NOT 因此调用加喂养 `handleEventGridTap`

#### Scenario: 暂无不可点编辑

- **WHEN** 热态某根卡「上一次」文案为「暂无」或仅有回忆种子伪记录、无真历史
- **THEN** 该文案 MUST NOT 打开历史编辑 Sheet

### Requirement: Card lastAt SHALL match real feeding history

On the smart prediction page, for each hot (non-demo-skeleton) prediction event card, when a「上一次」line is shown, its instant (`SmartPredictionRow.lastAt`) MUST equal the latest real feeding occurrence under that catalog root resolved from home and/or prediction-range history (same semantics as the edit-sheet record lookup, excluding recall-seed synthetics), or—when that union yields no occurrence—the device-scoped event-last-at cache tip for that root. When neither window nor cache provides a real occurrence, `lastAt` MUST be null and the client MUST NOT render the「上一次…」row (MUST NOT show「暂无」or equivalent empty last-occurrence copy). After a real record is created, updated, or deleted such that home history already reflects the change, the next rows rebuild that watches home (and the last-at cache) MUST update the card label accordingly without waiting solely on recall-seed state. Cache-only `lastAt` MUST still count as non-null for forecast-on「补充上一次」/ card-tap supplement gating. When `lastAt` is null and existing forecast-on supplement gates pass, the client MUST still show the「补充上一次」CTA so cold-start users can add a first occurrence. Opening the history edit sheet from the label MUST still require a resolvable real `HistoryRecord` in home∪range.

热态预测卡若展示「上一次」行，时刻 MUST 与 home∪range 真喂养最新发生一致；窗口未命中时 MUST 回退 tip 缓存。窗与缓存皆无时 `lastAt` MUST 为 null，且 **MUST NOT** 渲染「上一次」行（**不得**「暂无」）。真记录变化后下一帧 MUST 更新。仅缓存命中仍视为有 lastAt（不得误出「补充上一次」）。`lastAt` 为空且满足既有开推演补记门闩时 **MUST** 仍展示「补充上一次」。点文案进编辑仍须窗内真记录。

#### Scenario: 改时间后文案对齐

- **WHEN** 用户经「上一次」编辑 Sheet 修改真记录发生时刻并保存成功，且 home 列表已含更新后的记录
- **THEN** 该卡「上一次」文案 MUST 显示与该真记录一致的本地可读时刻
- **AND** MUST NOT 继续显示仅由回忆种子决定的旧时刻

#### Scenario: 删除后文案对齐

- **WHEN** 用户删除该根下一条真记录且 home 已去掉该 id，且该根仍有其它真记录
- **THEN** 「上一次」MUST 变为剩余真记录中的最新发生时刻

#### Scenario: 无 lastAt 时隐藏上一次行

- **WHEN** 热态卡 `lastAt` 为 null（窗与 tip 皆无）
- **THEN** 该卡 MUST NOT 渲染「上一次…」行
- **AND** MUST NOT 展示「暂无」作为上一次文案

#### Scenario: 无 lastAt 时仍可补充上一次

- **WHEN** 热态卡开推演、`lastAt` 为 null，且既有「补充上一次」门闩满足（非计时中、非预约仅下次等排除条件按现网）
- **THEN** 该卡 MUST 仍展示「补充上一次」入口

#### Scenario: 删 tip 且窗内无该根

- **WHEN** 用户删除该根缓存 tip 对应真记录，乐观同步后 home∪range 该根无真发生，且事件最近发生缓存已按 tip 失效移除该根
- **THEN** 该卡 `lastAt` MUST 为 null，MUST NOT 渲染「上一次」行
- **AND** 该卡 MUST NOT 展示由回忆种子撑起的 countdown / nextAt
- **AND** 客户端 MUST 清除该根 `PredictionRecallSeed`（若存在）

#### Scenario: 窗外曾见过则展示真实时刻

- **WHEN** 热态某根在 home∪range 无真记录，但事件最近发生缓存有该根时刻 T
- **THEN** 该卡 `lastAt` MUST 为 T，MUST 展示「上一次」可读时刻（MUST NOT 为「暂无」）
- **AND** 开推演时 MUST NOT 仅因窗口为空而展示「补充上一次」

### Requirement: Range history snapshot SHALL drop deleted ids eagerly

When home history removes a record id (successful delete), the client MUST also remove that id from the in-memory prediction-range history snapshot before or as part of the same user-visible update cycle, and MAY still schedule a debounced range refetch. The client MUST NOT leave a deleted id solely in range such that `latestReal…(home∪range)` still resolves it after home has removed it.

home 成功删除某记录 id 后，客户端 MUST 同步从预测 range 内存快照去掉该 id（仍可 debounce 重拉）；MUST NOT 在 home 已无该 id 时仍仅因 range 残留而使真 `lastAt` 解析到已删记录。

#### Scenario: 删除后并集不再命中旧 id

- **WHEN** home `removeRecord(id)` 完成且 range 尚未完成网络刷新
- **THEN** 以 home∪range 解析的该根最新真记录 MUST NOT 仍为已删除的 id

### Requirement: Smart prediction page SHALL NOT show the care-alert card above the timeline

The smart prediction page MUST NOT place a「值得留意」care-alert card (marquee or eligibility/unlock shell) above the next-3-hours timeline for bound warm states. Auth-guest swipe guide chrome MAY remain where previously substituted for that slot. Relative ordering MUST be: optional guest guide (if any), then next-3-hours (when present), then event cards—without an intervening care-alert panel. 已绑定热态下，智能预测页在三小时时间线之上 **不得** 再放值得留意卡；游客滑动引导可保留；顺序为可选引导 → 三小时（若有）→ 事件卡，中间无留意面板。

#### Scenario: 热态无留意介于三小时之上

- **WHEN** 用户已登录已绑定且非 demo 冷态骨架
- **AND** 页面展示「接下来3小时」
- **THEN** 「接下来3小时」之上 MUST NOT 出现「值得留意」卡片

### Requirement: Next-3-hours card SHALL show AI分析 entry and full body text

When the next-3-hours timeline block is shown on the smart prediction page, the client MUST show the timeline body in full without expand/collapse controls. The title row MUST NOT render an「AI分析」control and MUST NOT navigate to a retired AI analysis page. The card body, empty areas, and the fixed title text「接下来3小时」MUST NOT navigate to the feeding pager. When Free/Pro tier chrome is **ready**（非 syncing）, tapping **anywhere on the card**（including title「接下来3小时」、tier suffix、optional `Icons.upgrade`、body）MUST open the two-tier Free/Pro wall per `predict-free-pro-chrome`, including when the current suffix is Pro版. When chrome is syncing, the card MUST NOT open the wall. When the ready suffix is 免费版, the title row MUST show `Icons.upgrade` beside the free label per `predict-free-pro-chrome`. This supersedes prior「ONLY that suffix MAY be tappable」rules from `align-go-free-predict-retire` / older tier-wall deltas.

当展示「接下来3小时」块时，正文 **必须** 全量展示且无展开/收起；**不得** 显示「AI分析」或进入已删 AI 分析页；整卡/正文/「接下来3小时」六字 **不得** 进喂养；档位就绪时 **整卡**（含 Pro）MUST 开两档墙；免费版 MUST 旁挂 `Icons.upgrade`；syncing MUST NOT 开墙。

#### Scenario: 有三小时则无 AI分析

- **WHEN** 智能预测页正在展示「接下来3小时」时间线块
- **THEN** 标题行 MUST NOT 显示「AI分析」按钮
- **AND** MUST NOT 显示「展开」或「收起」

#### Scenario: 整卡与正文不进喂养

- **WHEN** 用户点击三小时卡正文或标题区
- **THEN** 客户端 MUST NOT 因此切换到喂养主页

#### Scenario: 非 syncing 整卡开墙

- **WHEN** Free/Pro 档位 chrome 已就绪且用户点击三小时卡任意区域（含正文）
- **THEN** 客户端 MUST 打开免费/Pro 两档墙
- **AND** 初始档 MUST 对应当前标题后缀

#### Scenario: Pro 整卡同样开墙

- **WHEN** 当前后缀为「· Pro版」且用户点击三小时卡正文
- **THEN** 客户端 MUST 打开两档墙且初始为 Pro版

### Requirement: Next-3-hours card SHALL stay visible with empty-window copy when bound

On the smart prediction page, when the user is logged in and baby-bound (not auth-guest chrome), the client MUST always show the「接下来3小时」card, including when there are no in-window forecast segments for the next three hours. When segments exist, the body MUST remain the existing joined timeline text (`HH:mm 左右{事件名}` connected by「 → 」). When segments are empty, the body MUST be exactly：`接下来 3 小时暂无事项，享受属于自己的时光吧。` The title row MUST NOT require an「AI分析」entry. Auth-guest chrome MUST continue to hide this card. 已绑定态下三小时卡 **必须** 常显；空窗正文 **必须** 为指定庆祝/空闲文案；**不得** 再要求「AI分析」入口；Auth 冷态仍隐藏。

#### Scenario: Empty window shows card with fixed copy

- **WHEN** the user is logged in and bound
- **AND** there are no forecast-enabled in-window events for the next three hours
- **THEN** the「接下来3小时」card MUST still be visible
- **AND** the body text MUST be「接下来 3 小时暂无事项，享受属于自己的时光吧。」
- **AND** the title row MUST NOT show「AI分析」

#### Scenario: Non-empty window unchanged body

- **WHEN** the user is logged in and bound
- **AND** there is at least one in-window timeline segment
- **THEN** the body MUST show the joined timeline segments as before
- **AND** MUST NOT show「AI分析」

#### Scenario: Auth guest still hides the card

- **WHEN** the user is not logged in or not baby-bound (auth-guest chrome)
- **THEN** the client MUST NOT show the「接下来3小时」card (including empty copy)

### Requirement: Portrait prediction page SHALL show a session-dismissible notification opt-in banner when unauthorized

On the smart prediction page in **portrait** orientation, when the user is logged in, the app notification preference is enabled, OS notification permission is not granted, and the user has not dismissed the banner in the current app session, the client MUST show a banner at the top of the main content column (above the「接下来3小时」timeline when that timeline is shown) that explains enabling notifications allows service alerts when events are about to happen so the user need not watch the phone constantly and is less likely to forget recording. The banner MUST provide a control to start authorization (request permission or open system settings when permanently denied) and MUST provide a dismiss control that hides the banner for the **current session only**. In **landscape** orientation the client MUST NOT show this banner. 竖屏且未授权等条件满足时 **必须** 在正文顶展示可会话关闭的引导横条；横屏 **不得** 展示。

#### Scenario: Show banner when OS notifications off

- **WHEN** 已登录用户在竖屏预测页且系统通知未授权、应用偏好开启、本会话未关闭横条
- **THEN** 客户端 MUST 在正文顶部展示引导横条（含价值说明与开启入口）
- **AND** MUST 提供关闭控件，关闭后本会话内 MUST NOT 再展示该横条

#### Scenario: No banner in landscape

- **WHEN** 预测页处于横屏（含投屏）
- **THEN** 客户端 MUST NOT 展示该通知引导横条

#### Scenario: No banner when preference off

- **WHEN** 应用层消息通知偏好已关闭
- **THEN** 预测页 MUST NOT 展示该引导横条

#### Scenario: Banner hidden after grant

- **WHEN** 用户经横条或系统设置完成通知授权且探测为已授权
- **THEN** 客户端 MUST 隐藏该横条
---
---

### Requirement: Appointment hot cards MUST show tappable countdown in portrait and landscape

When a hot appointment root card has forecast enabled and a computable appointment prediction (`nextAt`), the card MUST render a countdown block (caption plus live HMS or overdue copy) in **both** portrait compact waterfall layout and landscape layout. Activating that block MUST open the dedicated next-appointment sheet as specified by `appointment-event-client`. Landscape MUST NOT omit the countdown solely because a lookback chart is shown; if both appear, countdown MUST remain tappable. 热态预约卡在推演开启且有预约预测时，竖屏与横屏 **必须** 均展示可点 countdown 块；横屏 **不得** 因展示折线图而省略该块；点按行为见 `appointment-event-client`。

#### Scenario: Landscape appointment card shows countdown

- **WHEN** 用户在横屏热态查看某预约根且该根有正 `nextAt` 预测
- **THEN** 该卡 MUST 展示与竖屏同语义的倒计时块（文案 + 时刻/逾期）
- **AND** 点按该块 MUST 可打开改约 sheet

#### Scenario: Portrait appointment card keeps countdown

- **WHEN** 用户在竖屏瀑布流查看同卡
- **THEN** 该卡 MUST 继续展示可点 countdown（行为与既有竖屏倒计时展示兼容并增加点按改约）

### Requirement: Prediction cards SHALL show winning expect as secondary copy

When a hot prediction card has a non-null `nextAt` prediction, the client MAY compute a winning expect per `event-expect-prediction`, but card secondary「预计约…」copy MUST follow these display gates:

- **Duration expect** (`expectKind` duration / 下次用时): the client MUST NOT render the card secondary expect line for duration, even when a winning duration expect exists.
- **Amount expect** (`expectKind` amount / 下次用量): the client MUST render the secondary「预计约…」amount line only when the card countdown is in the **overdue** state (`isOverdue` or equivalent). While the countdown is not overdue, the client MUST NOT show amount expect copy.
- When no expect line is shown, the client MUST NOT reserve an empty placeholder.
- Active-timing compact cards' estimated-end line (`activeEtaLabel` / 「预计还要多久结束」) MUST NOT be changed by this requirement; it remains independent of the next-expect gates above.
- When the card also renders a countdown block and an amount expect line is shown (overdue only), that line MUST remain immediately above the countdown text (below any hero logo above that countdown). Landscape compact layout MAY omit the leaf title while keeping quantity/unit.

热态卡次级「预计约…」：**用时（duration）MUST NOT 展示**；**用量（amount）仅倒计时已超时才展示**；无文案 MUST NOT 空白占位；计时中预计结束行 MUST NOT 因本条改动；超时展示用量时仍紧贴倒计时上方；横屏 MAY 省略叶子名。

#### Scenario: Duration expect hidden on card

- **WHEN** 热态卡存在 `nextAt` 且胜出 expect 为 duration（无论是否超时）
- **THEN** 卡片 MUST NOT 展示「预计约…」用时次级文案

#### Scenario: Amount expect hidden before overdue

- **WHEN** 热态卡存在 `nextAt`、胜出 expect 为 amount，且倒计时未超时
- **THEN** 卡片 MUST NOT 展示「预计约…」用量次级文案

#### Scenario: Amount expect shown when overdue

- **WHEN** 热态卡存在 `nextAt`、胜出 expect 为 amount，且倒计时已超时
- **THEN** 卡片 MUST 展示「预计约…」用量文案（含数量与单位；竖屏 MAY 含叶子名）
- **AND** 该文案 MUST 位于倒计时正上方（有大 logo 时在 logo 与倒计时之间）

#### Scenario: Active timing ETA unchanged

- **WHEN** 紧凑卡处于计时中且有 duration 把握的预计结束文案
- **THEN** 客户端 MUST 仍按既有规则展示计时中预计结束行
- **AND** MUST NOT 因本变更的 duration/amount 门闩隐藏或改写该行

#### Scenario: No expect — no placeholder

- **WHEN** 热态卡有 `nextAt` 但不满足上述用量超时展示条件（含无胜出 amount、或仅有 duration）
- **THEN** 卡片 MUST NOT 展示空的预计用量/用时行

### Requirement: Active timing cards SHALL show estimated end in list and grid

When the prediction surface shows an in-progress timing on a card (list or grid/compact), and an `expectEndAt` is available for that active record, the client SHALL show secondary copy using wall-clock time:「预计约 HH:mm 结束」. When `now` is after `expectEndAt`, the client MUST still show that original clock time and MUST append an overdue marker equivalent to「已超时」(copy form MAY use middle-dot separator). When no `expectEndAt` exists, the client MUST NOT reserve an empty ETA placeholder. Existing elapsed timer and stop control behavior SHALL remain.

列表与网格进行中卡在有 ETA 时 MUST 展示预计结束；超时 MUST 保留原时刻并标「已超时」；无 ETA MUST NOT 空占位；已过时长与停止控件不变。

#### Scenario: Grid card shows ETA

- **WHEN** 网格进行中卡存在 expectEndAt 且尚未超时
- **THEN** 卡上 MUST 出现含「预计约」与结束时刻的文案

#### Scenario: List card shows ETA

- **WHEN** 列表态进行中卡存在 expectEndAt
- **THEN** 卡上 MUST 同样展示预计结束文案（不得仅网格可见）

#### Scenario: Overdue keeps original estimate

- **WHEN** now 已晚于 expectEndAt
- **THEN** 文案 MUST 仍包含原预计时刻语义，且 MUST 含「已超时」

#### Scenario: No ETA no placeholder

- **WHEN** 进行中但无 expectEndAt
- **THEN** 卡 MUST NOT 展示空白预计结束行

### Requirement: Smart prediction page SHALL support pull-to-refresh on the cards region

When the smart prediction page is visible (portrait or landscape), the event cards region MUST expose top pull-to-refresh via `RefreshIndicator` (or equivalent). Empty and short card lists MUST remain pullable using always-scrollable physics. The client MUST NOT implement bottom upward-pull refresh on the prediction page. Fixed chrome above the cards region (header, care/guide, notification banner, three-hour timeline) MAY stay outside the pull scrollable.

智能预测页（竖屏与横屏）卡片区 **必须** 支持顶部下拉刷新；空态与短列表 **必须** 仍可拉；**不得** 实现底部上拉刷新。卡片区上方固定 chrome MAY 不在下拉滚动树内。

#### Scenario: 列表可下拉

- **WHEN** 用户在预测页卡片列表（或瀑布）顶部下拉超过系统阈值后松手
- **THEN** 客户端 MUST 触发一次预测页下拉刷新路径（见刷新范围 Requirement）
- **AND** MUST 通过 `RefreshIndicator`（或等价）展示下拉反馈

#### Scenario: 空态可下拉

- **WHEN** 预测页卡片区为空（或内容不足以产生 overscroll）且用户下拉
- **THEN** 客户端 MUST 仍能触发同一下拉刷新路径（MUST 使用 `AlwaysScrollableScrollPhysics` 或等价）

#### Scenario: 无底部上拉

- **WHEN** 用户在预测页卡片区底部向上拖拽
- **THEN** 客户端 MUST NOT 因此触发与顶部下拉相同的刷新路径

### Requirement: Prediction pull-to-refresh SHALL reload home page 1 and seven-day range

On each user pull-to-refresh gesture on the smart prediction page, the client MUST refresh the shared history pool with the same **rolling 24-hour** merge semantics as logged-in app resume (`now − 24h` through `now`, merge by id, preserve older local rows outside the window). The client MUST NOT force a full near-seven-day history seed solely because of this gesture, MUST NOT deepen history via `loadNextHistoryPage` / load-more, and MUST NOT run the full home-shell resume HTTP bundle (UCG unread sync and other resume-only work). The client MUST NOT invoke predict-imminent or active-ETA pending PUT APIs solely because the user pulled to refresh; those remain driven by existing post-mutation schedule / eligible local-mutation sync paths after history updates (not by pull alone). Per gesture, the client MUST initiate at most one active rolling-24h history refresh (additional coalescing by existing single-flight is allowed).

In the same gesture, the client MUST also silently refresh appointment **next** and appointment **last** for appointment roots (network ensure that MUST NOT skip solely because memory already holds values), in parallel with the history refresh. Appointment-only failure MUST NOT by itself count as the history-path failure toast defined below.

用户每次下拉 MUST 对统一池做滚动 24h 合并，并并行静默刷新预约 next/last；MUST NOT force 近 7 日种子、触顶加载更多、整包 resume、或仅因下拉直接打 imminent / active-ETA PUT。

#### Scenario: 一手势刷新 24h 历史与预约

- **WHEN** 用户在已绑定且已登录状态下完成一次预测页下拉刷新
- **THEN** 客户端 MUST 对统一历史池执行滚动 24h filter 合并（保留窗外更旧行）
- **AND** MUST 发起预约 next 与 last 的网络刷新（可与历史并行）
- **AND** MUST NOT 仅因本次下拉 force 近 7 日历史种子
- **AND** MUST NOT 因此调用 `loadNextHistoryPage`（或等价加载更旧页）

#### Scenario: 不整包 resume

- **WHEN** 用户仅触发预测页下拉刷新（非 App 回前台）
- **THEN** 客户端 MUST NOT 仅因此执行 UCG unread sync（resume bundle 其余项）

#### Scenario: 不直接打 pending PUT

- **WHEN** 用户下拉刷新，且本手势未伴随本机合格历史/间隔/预约变更同步路径
- **THEN** 客户端 MUST NOT 仅因该下拉手势新增一轮 imminent / active-ETA pending PUT

### Requirement: Prediction pull-to-refresh failure SHALL toast

When the rolling-24h history refresh initiated by a prediction pull-to-refresh gesture fails (network/API failure or documented equivalent), the client MUST show an error toast via `showAppToast` (or equivalent) informing the user that refresh failed. Failure of appointment next/last silent refresh alone MUST NOT cause that failure toast. When the history path succeeds, the client MUST NOT show a success toast solely for that gesture. The `RefreshIndicator` MUST complete (stop spinning) after the history path and the appointment next/last refresh paths initiated by the gesture have all settled, whether those paths succeed or fail. Prior successful history pool and appointment cache MUST remain visible on failure.

下拉刷新时历史 24h 路径失败 MUST Toast；**仅**预约静默刷新失败 MUST NOT 单独触发该失败 Toast；历史成功 MUST NOT 仅因此弹成功 Toast；指示器 MUST 在历史与预约路径均结算后结束；失败 MUST 保留上次成功展示。

#### Scenario: 历史失败 Toast

- **WHEN** 用户下拉且滚动 24h 历史刷新失败（无论预约刷新成败）
- **THEN** 客户端 MUST 展示错误 Toast（刷新失败语义）
- **AND** `RefreshIndicator` MUST 结束加载反馈
- **AND** MUST 继续展示下拉前已有历史/预约数据

#### Scenario: 仅预约失败不 Toast

- **WHEN** 用户下拉且滚动 24h 历史成功，但预约 next 或 last 静默刷新失败
- **THEN** 客户端 MUST NOT 仅因此展示「刷新失败」错误 Toast
- **AND** `RefreshIndicator` MUST 仍在本手势路径均结算后结束

#### Scenario: 双成功无成功 Toast

- **WHEN** 用户下拉且历史与预约路径均成功
- **THEN** 客户端 MUST NOT 仅因此展示成功 Toast
- **AND** `RefreshIndicator` MUST 在含预约在内的本手势路径均结算后结束加载反馈

### Requirement: Hot non-appointment cards SHALL show low TOD confidence copy above countdown

When a hot (non-demo, non-skeleton) smart prediction card for a **non-appointment** catalog root shows a live next-occurrence countdown (or overdue countdown copy) driven by a computable prediction, and that prediction is marked time-of-day low-confidence per `event-interval-prediction`, the client MUST show the fixed copy 「此刻把握不足」 within the countdown block, above the countdown title/digits row. The client MUST NOT show that copy when the prediction is not marked time-of-day low-confidence, when histogram density guard is skipped for insufficient samples, for appointment roots, for demo-skeleton cards, when forecast is OFF, or when there is no computable prediction (including when the card shows 「补充大概多久一次」 instead of a countdown). Amount expect secondary copy（「预计约…」）MAY still appear; when both appear, the low-confidence copy MUST remain visible in the countdown block.

热态非骨架、**非预约**预测卡在展示由可计算预测驱动的下次倒计时（含逾期文案），且该预测按 `event-interval-prediction` 标记为钟点把握不足时，客户端 MUST 在倒计时区块内、倒计时标题/数字上方展示固定文案「此刻把握不足」。未标记把握不足、密度护栏因样本不足跳过、预约根、骨架卡、推演关闭、或无可计算预测（含展示「补充大概多久一次」而无倒计时）时 MUST NOT 展示该文案。用量 expect「预计约…」MAY 仍出现；两者同时出现时，把握不足文案 MUST 仍可见。

#### Scenario: 冷区软标展示文案

- **WHEN** 非预约热态卡有倒计时，且对应预测标记为钟点把握不足
- **THEN** 倒计时区块 MUST 展示「此刻把握不足」
- **AND** MUST 仍展示倒计时（或逾期文案）

#### Scenario: 热区候选不展示文案

- **WHEN** 非预约热态卡有倒计时，且对应预测未标记钟点把握不足
- **THEN** 卡上 MUST NOT 展示「此刻把握不足」

#### Scenario: 无预测不展示文案

- **WHEN** 非预约热态卡因不可预测展示「补充大概多久一次」或无倒计时
- **THEN** MUST NOT 展示「此刻把握不足」

#### Scenario: 预约卡不展示文案

- **WHEN** 预约热态卡展示 countdown
- **THEN** MUST NOT 因间隔直方图钟点把握不足展示「此刻把握不足」

### Requirement: Overdue prediction countdown SHALL show estimated nextAt clock time

When a hot (non-demo) smart prediction card shows the next-occurrence countdown block and the prediction’s `nextAt` is overdue relative to now, the large time digits MUST display the estimated `nextAt` as a local clock string, and MUST NOT display the frozen `00:00:00` stopwatch. When `nextAt` falls on the same local calendar day as now, the digits MUST be `HH:mm` and MUST NOT include a 「今天」 prefix. When `nextAt` is on the previous local calendar day, the digits MUST use a 「昨天 HH:mm」 form. When `nextAt` is on an earlier local day, the digits MUST include a month-day label with `HH:mm` (same day-boundary spirit as the card’s last-occurrence clock formatting). While not overdue, the digits MUST remain a live countdown `H:MM:SS` (hours may exceed 24). In the overdue state, the countdown block title MUST be 「预计{eventName}时刻」 (using the same event display name as the non-overdue title). While not overdue, the title MUST remain 「距离下次{eventName}倒计时」。This requirement applies to appointment and non-appointment cards that share that countdown block. Secondary relative copy such as 「已超时」MAY remain unchanged.

热态非骨架预测卡在展示下次倒计时区块且 `nextAt` 相对现在已逾期时，大数字 MUST 展示预估 `nextAt` 的本地钟点串，MUST NOT 再固定为停表 `00:00:00`。`nextAt` 与现在同本地自然日时 MUST 为 `HH:mm` 且 MUST NOT 含「今天」；为昨日本地日时 MUST 为「昨天 HH:mm」；更早 MUST 含月日 + `HH:mm`（日界精神与卡上「上一次」钟点一致）。未逾期时大数字 MUST 仍为实时倒计时 `H:MM:SS`（小时可超过 24）。逾期时倒计时区标题 MUST 为「预计{事件名}时刻」（事件名与未逾期标题同源）；未逾期 MUST 仍为「距离下次{事件名}倒计时」。共用该倒计时区块的预约与非预约卡 MUST 一致。旁侧「已超时」等相对文案 MAY 保持不变。

#### Scenario: 今日逾期显示 HH:mm 且无「今天」

- **WHEN** 热态卡有倒计时区块，且 `nextAt` 已逾期并落在本地今天
- **THEN** 大数字 MUST 为 `HH:mm`（由 `nextAt` 本地时分得出）
- **AND** MUST NOT 包含「今天」
- **AND** MUST NOT 为 `00:00:00`

#### Scenario: 昨日逾期显示昨天前缀

- **WHEN** 热态卡有倒计时区块，且 `nextAt` 已逾期并落在本地昨天
- **THEN** 大数字 MUST 匹配「昨天 HH:mm」语义

#### Scenario: 逾期标题切换

- **WHEN** 热态卡倒计时区块处于逾期态
- **THEN** 标题 MUST 为「预计{事件名}时刻」
- **AND** MUST NOT 仍为「距离下次{事件名}倒计时」

#### Scenario: 未逾期保持倒计时与原标题

- **WHEN** 热态卡有倒计时区块且 `nextAt` 仍在未来
- **THEN** 大数字 MUST 为向 `nextAt` 的 `H:MM:SS` 倒计时
- **AND** 标题 MUST 为「距离下次{事件名}倒计时」

### Requirement: Far upcoming countdown SHALL show estimated clock only when remaining exceeds six hours

When a hot (non-demo) smart prediction card shows the next-occurrence countdown block and `nextAt` is still in the future, if the remaining duration until `nextAt` is **strictly greater than six hours**, the large time area MUST display only the estimated local clock for `nextAt` (same day-boundary formatting as the overdue estimated-clock path: today `HH:mm` without 「今天」; yesterday with a 「昨天」prefix; earlier days with a month-day prefix plus `HH:mm`), and MUST NOT display the live `H:MM:SS` countdown. When remaining duration is less than or equal to six hours and not overdue, the large time area MUST remain the live `H:MM:SS` countdown. When the card is in estimated-clock display mode for this far-upcoming reason OR because `nextAt` is overdue, the countdown block title MUST be 「预计{eventName}时刻」; when showing the live countdown (not overdue and remaining ≤ six hours), the title MUST remain 「距离下次{eventName}倒计时」. Appointment and non-appointment cards that share the countdown block MUST follow the same rules.

热态非骨架预测卡在展示下次倒计时区块且 `nextAt` 仍在未来时，若距 `nextAt` 的剩余时长**严格大于 6 小时**，大数字区 MUST **只**展示预估本地时刻（日界与逾期预估时刻一致：今天仅 `HH:mm` 且无「今天」；昨天带「昨天」前缀；更早为月日 + `HH:mm`），MUST NOT 展示实时 `H:MM:SS` 倒计时。剩余时长 ≤ 6 小时且未逾期时，大数字 MUST 仍为实时 `H:MM:SS`。因远距或因逾期而处于预估时刻展示态时，标题 MUST 为「预计{事件名}时刻」；展示实时倒计时（未逾期且剩余 ≤ 6 小时）时标题 MUST 仍为「距离下次{事件名}倒计时」。共用该倒计时区块的预约与非预约卡 MUST 一致。

#### Scenario: 剩余大于 6 小时只显示时刻

- **WHEN** 热态卡有倒计时区块，`nextAt` 在未来，且剩余时长 &gt; 6 小时
- **THEN** 大数字区 MUST 为预估本地时刻（非 `H:MM:SS`）
- **AND** 标题 MUST 为「预计{事件名}时刻」

#### Scenario: 剩余不超过 6 小时保持倒计时

- **WHEN** 热态卡有倒计时区块，`nextAt` 在未来，且剩余时长 ≤ 6 小时
- **THEN** 大数字区 MUST 为向 `nextAt` 的 `H:MM:SS` 倒计时
- **AND** 标题 MUST 为「距离下次{事件名}倒计时」

#### Scenario: 恰好 6 小时仍倒计时

- **WHEN** 剩余时长恰好等于 6 小时且未逾期
- **THEN** 大数字区 MUST 仍为倒计时（因阈值为严格大于 6 小时）

### Requirement: Estimated clock date prefix SHALL use a smaller type size than HH:mm

When the prediction card large time area displays an estimated `nextAt` clock string that includes a date prefix（「昨天」or a month-day label）, that date prefix MUST be rendered at a noticeably smaller font size than the `HH:mm` digits. When the clock falls on the local today and has no date prefix, the `HH:mm` digits MAY use the existing large countdown type size alone. This applies both to overdue estimated-clock mode and to far-upcoming estimated-clock mode（remaining &gt; six hours）.

当预测卡大数字区展示含日期前缀（「昨天」或月日）的预估 `nextAt` 时刻时，该日期前缀字号 MUST 明显小于 `HH:mm`。落在本地今天、无日期前缀时，`HH:mm` MAY 单独使用既有大号倒计时字号。本条适用于逾期预估时刻态与远距（剩余 &gt; 6 小时）预估时刻态。

#### Scenario: 跨日时刻日期更小

- **WHEN** 大数字区展示带「昨天」或月日的预估时刻
- **THEN** 日期前缀字号 MUST 小于 `HH:mm` 字号

#### Scenario: 今日时刻无日期前缀

- **WHEN** 大数字区展示落在本地今天的预估时刻
- **THEN** MUST NOT 出现「今天」前缀
- **AND** 大数字可为单独的 `HH:mm`

### Requirement: Clock-mode low-TOD copy SHALL share one title line with estimated-clock caption

When a hot non-appointment smart prediction card shows the countdown block in **estimated-clock mode**（`nextAt` overdue, or remaining duration strictly greater than six hours）and the prediction is marked time-of-day low-confidence, the client MUST render a single title line whose visible text is「此刻把握不足 · 预计{eventName}时刻」（middle dot with surrounding spaces as「 · 」), and MUST NOT place「此刻把握不足」on a separate row above that title. When the same card is in **live countdown mode**（not overdue and remaining ≤ six hours）and still low-confidence, the client MUST keep「此刻把握不足」on its own row above the title「距离下次{eventName}倒计时」and MUST NOT merge them with「 · 」. When the prediction is not low-confidence, title lines MUST remain unchanged（「预计{eventName}时刻」or「距离下次{eventName}倒计时」with no soft prefix）. Amount expect secondary copy（「预计约…」）MAY still appear on its own row; when present with the merged clock title, both MUST remain visible. Appointment roots MUST NOT show the soft copy.

热态非预约卡处于**预估时刻态**（逾期或剩余 &gt; 6 小时）且钟点把握不足时，标题 MUST 为单行「此刻把握不足 · 预计{事件名}时刻」，MUST NOT 再把「此刻把握不足」单独成行。处于**实时倒计时态**（未逾期且剩余 ≤ 6 小时）且把握不足时，MUST 仍将「此刻把握不足」独占一行置于「距离下次{事件名}倒计时」之上，MUST NOT 用「 · 」合并。未标记把握不足时标题 MUST 保持原样。用量 expect「预计约…」MAY 单独成行并与合并标题并存。预约根 MUST NOT 展示该软标。

#### Scenario: 时刻态软标与预计时刻同行

- **WHEN** 非预约热态卡为预估时刻态，且预测标记钟点把握不足
- **THEN** 倒计时区块标题行 MUST 包含「此刻把握不足 · 预计」与事件名及「时刻」
- **AND** MUST NOT 在该标题行上方再单独占一行「此刻把握不足」

#### Scenario: 倒计时态软标仍独占一行

- **WHEN** 非预约热态卡为实时倒计时态（未逾期且剩余 ≤ 6 小时），且预测标记钟点把握不足
- **THEN** MUST 单独展示「此刻把握不足」一行
- **AND** 其下标题 MUST 为「距离下次{事件名}倒计时」
- **AND** MUST NOT 出现「此刻把握不足 · 距离下次」形式的合并标题

#### Scenario: 热区时刻态无软标前缀

- **WHEN** 非预约热态卡为预估时刻态，且预测未标记钟点把握不足
- **THEN** 标题 MUST 为「预计{事件名}时刻」
- **AND** MUST NOT 含「此刻把握不足」

### Requirement: Smart prediction cards MUST NOT offer manual overdue skip

Hot smart prediction cards MUST NOT present a「跳过本次」（or equivalent）control that persists a local missAnchor or otherwise advances prediction by a device-local skip action. Overdue and cold handling MUST rely on shared-history interval prediction（including at-most-one automatic cold reanchor）only. Soft low-confidence copy「此刻把握不足」MAY still appear when the prediction is marked time-of-day low-confidence.

热态智能预测卡 MUST NOT 展示「跳过本次」（或等价）控件以持久化本机 missAnchor 或其它仅本机跳档。逾期与冷区 MUST 仅依赖共享历史间隔预测（含至多一次自动换锚）。预测标记钟点把握不足时，「此刻把握不足」MAY 仍展示。

#### Scenario: 逾期卡无跳过按钮

- **WHEN** 非预约热态卡展示逾期预估时刻或倒计时
- **THEN** 卡上 MUST NOT 出现「跳过本次」

#### Scenario: 触顶仍冷可软标

- **WHEN** 非预约热态卡有倒计时且预测标记钟点把握不足
- **THEN** 倒计时区块 MUST 仍可展示「此刻把握不足」（含时刻态与标题同行规则，若已落地）
---

### Requirement: Fixed-interval display rows SHALL offer an adjust-interval control beside predicted time

When a prediction row’s display-rail nextAt comes from a recall seed interval (including when predict display entitlement is inactive and seed forcing applies), the row MUST show a small control adjacent to the predicted time that opens the existing interval picker to update that root’s seed. Saving a new interval MUST refresh the display rail and MUST trigger the same local interval-mutation side effects as other seed upserts (including imminent pending sync request). Rows whose display nextAt comes from affinity while entitled MUST NOT be required to show this adjust control.

固定间隔展示的预测时刻旁 MUST 有调间隔小按钮；保存 MUST 刷新展示并触发间隔变更副作用。

#### Scenario: 未开通有种子可调间隔

- **WHEN** 用户未 entitle，根 A 展示种子 nextAt
- **THEN** A 行预测时刻旁 MUST 有可点的调间隔入口
- **AND** 用户选定新间隔后 MUST 更新种子且卡上 nextAt MUST 按新间隔重算

#### Scenario: 已开通亲和行不强制调间隔钮

- **WHEN** 用户已 entitle 且 A 行展示亲和 nextAt
- **THEN** 客户端 MUST NOT 要求仍展示「补充大概多久一次」大按钮作为唯一间隔入口

### Requirement: Smart prediction rows SHALL use affinity nextAt or affinity progress only

Visible smart-prediction rows, home feeding tip, and next-3-hours segments MUST consume affinity-rail `nextAt` values only. The client MUST NOT force recall-seed interval times onto those surfaces as a substitute prediction. When a row has no affinity `nextAt`, it MUST follow `predict-affinity-progress` for in-card progress chrome instead of showing a seed-based countdown presented as a forecast.

预测卡/tip/3h MUST 仅用亲和 nextAt；MUST NOT 用回忆种子间隔冒充预测；无 nextAt 时 MUST 走亲和进度。

#### Scenario: 未购 Pro 仍显示亲和预测

- **WHEN** 用户未开通 Pro 且某根亲和已产出 nextAt
- **THEN** 对应预测卡 MUST 显示该 nextAt/倒计时
- **AND** MUST NOT 仅因未开通而改回种子时刻

### Requirement: Hot prediction cards MUST NOT offer interval-recall fill

On hot-state (non-demo) smart prediction event cards, the client MUST NOT render「补充大概多久一次」or any control that opens the interval-recall seed sheet. Cards that lack affinity `nextAt` MUST follow affinity-progress requirements instead of interval-seed countdown. 「补充上一次」(when `lastAt` is null) and appointment「补充下次」MAY remain. 热态预测卡 MUST NOT 渲染间隔回忆 CTA；无亲和 nextAt MUST 走亲和进度；「补充上一次」与预约「补充下次」MAY 保留。

#### Scenario: 样本不足无间隔钮

- **WHEN** 非预约热态卡 `forecastEnabled`、有真 `lastAt`、无亲和预测
- **THEN** 卡上 MUST NOT 出现「补充大概多久一次」
- **AND** MUST NOT 出现调间隔入口

### Requirement: Next-3-hours card content SHALL lay out logo and copy vertically centered

When the「接下来3小时」card is shown, the client MUST place the tier logo on the leading (left) side and the title row plus body copy in a trailing column. The logo and the text column MUST be vertically centered with respect to each other. Existing behaviors（full body text, no AI分析, whole-card opens Free/Pro wall when not syncing, free-tier `Icons.upgrade` beside suffix）MUST remain.

3h 卡 MUST 左 logo、右标题+正文，图文纵向居中；既有开墙/upgrade/无 AI分析 MUST 保持。

#### Scenario: 图文纵向居中

- **WHEN** 已绑定用户看到「接下来3小时」卡（含有正文）
- **THEN** 左侧档位 logo 与右侧文案列 MUST 垂直居中对齐
- **AND** 标题行仍 MUST 含「接下来3小时」与档位后缀（免费时可含 upgrade 图标）

### Requirement: Portrait smart prediction card SHALL show read-only missed-cycle tips

On a **portrait** hot (non-demo, non-accuracy-only) smart prediction event card for a **non-appointment** root, when the live prediction carries a non-empty missed-cycle tip list from `predict-missed-cycle-reanchor`, the client MUST render a single read-only caption row between the「上一次」occurrence row（when present）and the countdown / estimated-clock block. The row MUST use the fixed prefix `可能漏记：` followed by each tip formatted with `formatRelativeCalendarDayAndTime`（or a thin wrapper of that helper; today MAY omit the day word per existing last-at conventions）, joined by ` · `. The row MUST NOT be tappable, MUST NOT open add/edit flows, and MUST NOT present the tips as recorded `lastAt`. In **landscape** orientation the client MUST NOT render this row. Feeding next-predict glass card, next-3-hours timeline, and home widget MUST NOT render this missed-tip row.

竖屏热态非预约智能预测卡在有漏记 tip 时，MUST 在「上一次」与倒计时之间只读展示 `可能漏记：…`（相对自然日时分、` · ` 连接）；MUST NOT 可点或冒充真记录；横屏 / 玻璃卡 / 3h / Widget MUST NOT 展示该行。

#### Scenario: 竖屏展示漏记行

- **WHEN** 竖屏热态非预约预测卡有 live nextAt，且 tip 列表为 11:05 与 14:20（同日本地日）
- **THEN** 卡上 MUST 出现只读文案 `可能漏记：11:05 · 14:20`（今日省略日词时）
- **AND** 该行 MUST 位于「上一次」行下方、倒计时/预计区块上方（有「上一次」时）

#### Scenario: 横屏不展示

- **WHEN** 横屏智能预测卡同一根带有非空 tip 列表
- **THEN** 客户端 MUST NOT 渲染「可能漏记」行

#### Scenario: 无 tip 不占位

- **WHEN** 竖屏热态卡 live 预测 tip 列表为空
- **THEN** 客户端 MUST NOT 渲染「可能漏记」行或空占位

#### Scenario: 不可点补录

- **WHEN** 用户点按「可能漏记」行文案
- **THEN** 客户端 MUST NOT 因此打开记事编辑 / 补充上一次 / 预填 add sheet

### Requirement: Portrait prediction cards MUST NOT long-press toggle list and grid layouts

On the smart prediction page in **portrait** orientation, a long-press on an event card (including non-skeleton hot cards) MUST NOT switch the persisted cards layout between grid/waterfall and vertical list. Layout changes MUST occur only via the title-bar layout toggle (or other explicitly documented non-long-press controls). Short-press card actions (add event, chart day summary, etc.) MUST remain governed by existing requirements. Landscape cards MUST continue to not use card long-press to change the portrait layout preference.

竖屏预测事件卡长按 MUST NOT 切换 list/瀑布布局；布局切换 MUST 仅经标题栏（或其它非长按的明示控件）。短按既有行为不变。

#### Scenario: Long-press does not leave grid

- **WHEN** 竖屏为瀑布/网格布局且展示热态卡
- **AND** 用户长按整张事件卡
- **THEN** 卡片布局 MUST NOT 因该长按变为纵向列表

#### Scenario: Long-press does not leave list

- **WHEN** 竖屏为纵向列表布局且展示热态卡
- **AND** 用户长按整张事件卡
- **THEN** 卡片布局 MUST NOT 因该长按变为瀑布/网格

#### Scenario: Title bar toggle remains

- **WHEN** 用户点击标题栏布局图标
- **THEN** 布局 MUST 仍按既有标题栏规则切换并持久化

### Requirement: Prediction card-area pull refresh SHALL schedule accuracy alignment

When the user completes pull-to-refresh on the smart prediction page card area (`RefreshIndicator` / `onCardsPullRefresh` or equivalent), the client MUST continue to refresh the unified-pool rolling history window and silently refresh appointment next/last as today. After a **successful** rolling-history refresh, the client MUST schedule the existing predict post-mutation silent pipeline (`schedulePredictPostHistoryMutation` or documented equivalent) so expect-batch / accuracy-eligible samples can catch up. The pull gesture MUST NOT be required to await the full expect-batch HTTP completion before dismissing the refresh indicator. If rolling history refresh fails, the client MUST NOT be required to schedule the pipeline solely for this pull, and MUST keep existing failure Toast behavior.

预测页卡片区下拉：滚动历史成功后 MUST 调度静默 expect/准确率对齐管线；MUST NOT 为等 batch 完成而拖死下拉指示器；历史刷新失败时本路径不必调度。

#### Scenario: Successful pull schedules post-mutation

- **WHEN** 用户下拉且 `refreshRollingWindow` 成功
- **THEN** 客户端 MUST 已调度 `schedulePredictPostHistoryMutation`（或等价）
- **AND** 预约 next/last 静默刷新 MUST 仍执行

#### Scenario: Failed rolling history skips mandatory schedule

- **WHEN** 下拉时滚动历史刷新失败并 Toast
- **THEN** 本需求 MUST NOT 要求仍强制调度静默管线

### Requirement: Next-three-hours card tap SHALL force-refresh feature catalog

When settle is not syncing and the user taps the「接下来3小时」card to open the predict capability tier wall, the client MUST invoke a **forced** feature catalog reload (`featureCatalog` `refresh` / `ensureLoaded(force: true)` or equivalent) for the current bound session. The wall MUST still open (failure MUST keep prior cached catalog items). The force refresh MAY run concurrently with opening the wall; the client MUST NOT block opening the wall on catalog HTTP success. Syncing state MUST remain non-tappable for opening the wall.

非 syncing 点三小时开墙时 MUST force 刷新功能包 catalog；失败保留旧 cache 仍可开墙；MUST NOT 阻塞开墙至 HTTP 成功。

#### Scenario: Tap opens wall and forces catalog

- **WHEN** 后缀非 syncing 且用户点击三小时卡
- **THEN** 客户端 MUST 发起 feature catalog force 刷新
- **AND** MUST 打开两档能力墙

#### Scenario: Catalog force failure still opens wall

- **WHEN** catalog force 刷新失败但本地仍有旧 items
- **THEN** 两档墙 MUST 仍可打开并展示旧 cache（或既有空/失败展示规则）

### Requirement: Next-three-hours card tap that opens the tier wall MUST report client-usage

When the user taps the「接下来3小时」card while it is allowed to open the predict capability tier wall (non-syncing), the client MUST asynchronously report `predict_next_three_hours_card_tap` (or equivalent) with a Chinese description indicating that tap, MUST NOT contain `|`, MUST NOT block opening the wall on the report, and MUST follow existing client-usage silent-failure and auth rules. Taps that do not open the wall (e.g. syncing / non-interactive) MUST NOT emit this event. 非 syncing 整卡开墙点击 **必须** 上报；不可开墙时 **不得** 冒充本事件。

#### Scenario: Open wall reports

- **WHEN** 用户点击可开墙的接下来3小时卡并打开两档墙
- **THEN** 客户端 MUST 异步上报 `predict_next_three_hours_card_tap`（或等价）

#### Scenario: Syncing does not report open-wall event

- **WHEN** settle 为 syncing 导致整卡不可开墙
- **THEN** 客户端 MUST NOT 因点按该卡上报 `predict_next_three_hours_card_tap`
---
