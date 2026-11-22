# media

## Purpose

语音采集与 ASR、相册相机权限、喂养事件媒体以及 UCG 上传播放与 CDN 相关行为。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: android-on-device-asr -->

### Requirement: Android 使用内置 Vosk 模型进行离线转写

The Android client MUST perform press-and-hold speech recognition using an on-device Vosk model bundled in the application package, without requiring the user to install a system speech engine or download the model from the network on first use. Android 客户端必须使用**随安装包内置**的 Vosk 中文小模型（`vosk-model-small-cn-0.22` 或设计文档指定的等价版本）完成按住说话转写；**不得**要求用户安装 Google Speech Services 或其它系统语音引擎；**不得**将「首次联网下载模型」作为主交付路径。

#### Scenario: 安装后离线按住说话

- **WHEN** 用户在 Android 上已安装应用、无 Google 语音服务、设备可访问麦克风，且用户按住说话并松手
- **THEN** 系统必须在本地将语音转为文本，且不得弹出引导前往应用市场安装语音引擎的对话框

#### Scenario: 无网络仍可转写

- **WHEN** 设备处于飞行模式或无法访问互联网，且用户完成一次按住说话
- **THEN** 系统仍必须完成本地转写（若麦克风与模型可用）；仅在上传指令时可能因无网失败，该失败与 ASR 无关

### Requirement: 模型随 APK 内置并在本地解压复用

The Android client MUST ship the Vosk model inside the installable artifact and MUST copy or extract it to app-private storage before recognition. 中文 Vosk 模型目录必须包含在可安装的 APK/AAB 产物中（Flutter `assets` 或 Android `assets`）；首次需要识别时，客户端必须将模型解压或复制到应用私有目录并在后续识别中复用，**不得**依赖用户从应用市场或浏览器下载模型文件。

#### Scenario: 首次使用语音前准备模型

- **WHEN** 用户第一次在 Android 上触发语音输入且私有目录中尚无可用模型文件
- **THEN** 客户端必须从内置资源解压模型到私有目录，完成后方可开始识别；该过程不得要求用户离开应用去外部商店下载

### Requirement: 音频格式与识别输出

The Android client MUST capture mono PCM at 16 kHz (or the sample rate required by the loaded Vosk model) and MUST expose partial and final transcript text to the home input flow. 录音必须为与 Vosk 兼容的格式（默认 **16 kHz、单声道、PCM16**）；按住期间可向 UI 提供 **partial** 文本；松手后必须产出 **final** 文本供主页逻辑使用。

#### Scenario: 松手后提交文本指令

- **WHEN** 用户松手且 final 转写文本经 trim 后非空
- **THEN** 系统必须以该文本为载荷调用与现有主页一致的指令发送逻辑（`sendCommand` 或 Mock 等价物），且不得上传原始音频到 ASR 厂商

### Requirement: 识别失败时回退文字输入

The Android client MUST allow text input when on-device ASR is unavailable and MUST NOT block non-voice features. 当模型解压失败、麦克风权限被拒、或识别引擎初始化失败时，系统必须允许用户继续使用文字输入发送指令；**不得**因语音不可用而阻止登录、历史浏览或其它非语音功能。

#### Scenario: 麦克风权限被拒

- **WHEN** 用户拒绝 `RECORD_AUDIO` 并尝试语音输入
- **THEN** 系统必须提示权限原因并保留文字输入路径，且不得反复弹出「安装语音引擎」类引导

### Requirement: 不得引导安装第三方系统语音引擎（Android）

The Android client MUST NOT prompt the user to install or switch Google Speech Services (or equivalent system recognition packages) as a prerequisite for home voice input. 在 Android 上，系统**不得**再展示「前往应用市场安装 Google 语音服务」或「切换默认识别引擎」作为使用主页语音的前置条件（相关检测与弹窗必须移除或仅用于已废弃路径）。

#### Scenario: 华为无 GMS 设备打开语音

- **WHEN** 用户在华为等无 Google 移动服务的设备上选择语音输入模式
- **THEN** 系统必须直接进入内置 Vosk 流程或展示与 Vosk 相关的准备状态，而非应用市场安装 Google 引擎的引导

### Requirement: iOS 可在设置中心切换语音后端并记忆

The Settings center MUST NOT present the speech-engine selection tile (`SpeechEngineTile` / 「语音识别」) on iOS or Android. The client MAY continue to persist and read a previously chosen speech engine for **companion** (and any other non-feeding) voice paths. When no persisted choice exists, the client MUST use the platform default (Android on-device Vosk; iOS existing default). Companion voice input MUST remain available. Feeding page voice input UI is out of scope for this requirement (see `feeding-buttons-only`).

设置中心在 iOS/Android **不得** 再展示「语音识别」引擎切换模块。客户端 MAY 继续读写既有引擎偏好供**陪伴**等非喂养语音路径使用；无偏好时 MUST 使用平台默认。陪伴语音 **必须** 仍可用。

#### Scenario: 设置中心无语音识别模块

- **WHEN** 用户在 iOS 或 Android 打开设置中心
- **THEN** UI MUST NOT 展示 `SpeechEngineTile` /「语音识别」切换控件

#### Scenario: 陪伴仍可语音

- **WHEN** 用户进入陪伴页并使用语音输入（非 Web）
- **THEN** 系统 MUST 仍能按持久化引擎或平台默认完成转写准备/识别流程
- **AND** MUST NOT 因设置项隐藏而强制禁用陪伴语音
---
---
---
---
---
---
---
---
---

<!-- migrated-from: app-voice-capture -->

### Requirement: App MUST 暴露唯一 PCM 采集配置

The Flutter app MUST define a single shared PCM capture configuration (e.g. `AppVoiceRecordConfig.pcm16kMono`) as the sole source of truth for all in-app voice input that uses the `record` package to stream PCM. The shared configuration MUST use 16 kHz, 16-bit, mono PCM, MUST enable automatic gain control (`autoGain: true`) on platforms where supported, MUST keep `noiseSuppress` and echo cancellation disabled during uplink listen phases in this change (`noiseSuppress: false`, `echoCancel: false`), and MUST set Android `audioSource` to `voiceRecognition` via `AndroidRecordConfig`. Client code MUST NOT define divergent inline `RecordConfig` instances for landscape chat WS, home cloud ASR WS, or landscape KWS. 客户端 MUST 提供唯一共享 PCM 采集配置（如 `AppVoiceRecordConfig.pcm16kMono`），作为所有经 `record` 包流式上送 PCM 的语音输入的唯一真相源；MUST 为 16 kHz / 16-bit / mono，MUST 在支持平台启用 `autoGain: true`，本变更听音阶段 MUST 保持 `noiseSuppress: false` 与 `echoCancel: false`，Android MUST 通过 `AndroidRecordConfig` 使用 `voiceRecognition` 音源。横屏 chat WS、首页云端 ASR WS、横屏 KWS **不得**再 inline 分散定义 `RecordConfig`。

#### Scenario: 横屏 chat 使用共享配置

- **WHEN** `VoiceChatWsClient` 调用 `startStream` 上送用户语音
- **THEN** MUST 使用 `AppVoiceRecordConfig.pcm16kMono`（或等价唯一常量）
- **AND** MUST NOT 使用本地私有 inline `RecordConfig`

#### Scenario: 首页云端 ASR 使用共享配置

- **WHEN** 用户选择云端识别并按住说话，`VoiceAsrWsClient` 开始 PCM 流
- **THEN** MUST 使用与横屏相同的共享 `RecordConfig`

#### Scenario: 横屏 KWS 使用共享配置

- **WHEN** `LandscapeWakeWord` 在 `start` 或 `resume` 后采集 PCM 供 KWS
- **THEN** MUST 使用与 chat WS 相同的共享 `RecordConfig`

#### Scenario: 系统 STT 例外

- **WHEN** 用户选择系统识别引擎（`SystemSttHomeSpeechRecognizer` / `speech_to_text`）
- **THEN** 该路径 MAY 继续不使用 `AppVoiceRecordConfig`
- **AND** 规格 MUST 将系统 STT 记录为本能力的明确例外

### Requirement: 共享配置 MUST NOT 在本变更启用客户端掐帧

The shared capture configuration and uplink paths in this change MUST continue streaming all PCM frames to the server without client-side energy gating that drops sub-threshold frames. Far-field improvement MUST rely on gain and threshold alignment, not silence frame suppression. 本变更中共享采集配置与上送路径 MUST 继续向服务端流式发送全部 PCM 帧，MUST NOT 以客户端能量门控丢弃低于阈值的帧。远场改善 MUST 依赖增益与门槛对齐，而非静音掐帧。

#### Scenario: 低能量帧仍上送

- **WHEN** 开听期间出现低于有效音门槛的 PCM 块
- **THEN** 客户端 MUST 仍将该块经 WebSocket 二进制帧上送（在 `_listening` / utterance 活跃期间）
- **AND** MUST NOT 因块级 avgAbs 低于门槛而跳过 `sink.add`

### Requirement: 有效音能量常量 MUST 集中定义

The app MUST define the client-side effective-speech energy threshold (e.g. `AppVoiceRecordConfig.effectiveChunkAvgAbs`) in the same module as the shared `RecordConfig`. Landscape chat idle cancellation and `hasEffectiveSpeech` detection MUST read this constant. The initial value MUST be lower than the previous default (~200) to support far-field capture; final values MUST be validated on device in the flat screen-up 2 m quiet-speech fixture. 客户端 MUST 在与共享 `RecordConfig` 相同模块中定义有效音能量阈值（如 `effectiveChunkAvgAbs`）。横屏 chat 的 idle 取消与 `hasEffectiveSpeech` MUST 读取该常量。初值 MUST 低于原默认（约 200）以支持远场；最终值 MUST 在平放屏朝上 2m 小声验收集上经真机标定。

#### Scenario: 横屏开听读取集中阈值

- **WHEN** `VoiceChatWsClient` 检测块级 avgAbs 是否计入有效音
- **THEN** MUST 使用 `AppVoiceRecordConfig.effectiveChunkAvgAbs`
- **AND** MUST NOT 硬编码分散阈值常量

#### Scenario: 诊断日志

- **WHEN** 横屏 chat 上送 PCM 且处于 debug 构建
- **THEN** 客户端 SHOULD 经 `AppDebugLog.landscapeVoice` 记录块级与会话 avgAbs（至少在有 effective 状态变化或标定阶段）
---
---
---
---
---
---
---
---
---

<!-- migrated-from: camera-scan-permission-rationale -->

### Requirement: 宝宝共享扫码申请相机前须用途说明

Before requesting the system camera permission on the baby-share QR scan screen, the client MUST show an in-app purpose disclosure when permission is not yet granted. 在宝宝共享扫码页，当相机权限尚未授予时，客户端必须在调用系统 `Permission.camera`（或等价）申请**之前**展示应用内用途说明；已授权时可不展示用途框并直接进入扫码。

#### Scenario: 未授权时先用途框再系统申请

- **WHEN** 用户进入宝宝共享扫码页且相机权限未授予
- **THEN** 系统必须先展示用途说明（说明用于扫描宝宝共享码以加入家庭共享），用户确认后才可弹出系统相机权限请求

#### Scenario: 用途框取消不申请系统权限

- **WHEN** 用户在相机用途说明中选择取消或不继续
- **THEN** 系统**不得**调用系统相机权限申请，且不得进入可用扫码预览态

#### Scenario: 已授权跳过用途框

- **WHEN** 用户进入宝宝共享扫码页且相机权限已授予
- **THEN** 系统可以不展示用途说明框，并直接进入扫码就绪态

<!-- migrated-from: event-media-local-cache -->

### Requirement: 同步关闭时 MUST 本地复制媒体

When sync is OFF, the client SHALL copy selected media files into the app documents directory and persist a history-id-to-local-paths mapping. Re-edit MUST support replace, delete, and reorder against local copies.

当「同步广场」关闭时，客户端 MUST 将所选媒体复制到应用 documents 目录，并 MUST 持久化 history id → 本地路径映射。再次编辑时 MUST 支持替换、删除与重排本地副本。

#### Scenario: 首次本地保存

- **WHEN** 用户保存且同步关闭且含至少 1 个新媒体文件
- **THEN** 客户端 MUST 将文件复制到 `documents/history_media/{historyId}/` 并写入 `EventMediaLocalStore` 映射

#### Scenario: 再次打开回显本地媒体

- **WHEN** 用户打开编辑 Sheet、记录无 `postId` 且本地映射存在
- **THEN** 客户端 MUST 从本地路径加载缩略图并展示在横向条带

#### Scenario: 编辑替换移除旧文件

- **WHEN** 用户在本地模式下删除某媒体并保存
- **THEN** 客户端 MUST 从映射移除该项并 MUST 删除对应磁盘文件

### Requirement: 设置页 MUST 提供定向清理

Settings SHALL expose an action to clear history event local media cache only: delete copied files under `history_media/` and remove all `EventMediaLocalStore` keys. It MUST NOT invoke full `feedRepository.clearCache()`.

设置中心 MUST 提供「清除历史媒体缓存」操作：删除 `history_media/` 下复制的文件并清空全部 event→path 映射。**不得**调用 `feedRepository.clearCache()` 全量清缓存。

#### Scenario: 确认清理本地媒体

- **WHEN** 用户在设置页确认「清除历史媒体缓存」
- **THEN** 客户端 MUST 删除本地复制的历史媒体文件与映射，且 MUST NOT 清除喂养历史 list 磁盘缓存或 UCG feed 全量缓存

#### Scenario: 清理后编辑回显

- **WHEN** 用户清理后打开曾仅本地缓存的历史记录
- **THEN** 媒体条带 MUST 为空（备注等非媒体字段不受影响）
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: growth-trajectory-voice-input -->

### Requirement: Growth asking text input MUST support hold-to-talk Chinese ASR

While the growth-trajectory workspace is in the asking phase and a text input is visible (`format=free_text`, or `format=choice` after the user opens manual text entry), the client MUST offer a press-and-hold speech control that fills the answer field with Chinese speech-to-text. The client MUST use the shared `HomeSpeechRecognizer` / global `VoiceAsrWsClient` path and MUST NOT open a second ASR WebSocket or use `/voice/chat/ws` for this fill. Releasing the hold MUST write the final transcript into the field and MUST NOT auto-submit the answer; the user MUST still use the existing submit control. 成长轨迹提问且文本框可见时 **必须** 提供按住说话中文转写填框；**必须** 共用全局 ASR；**不得** 新建第二条 ASR 或改用 chat/ws；松手 **不得** 自动提交，**必须** 仍经现有提交。

#### Scenario: Free-text question shows hold-to-talk

- **WHEN** 流返回 `question` 且 `format` 为 `free_text`
- **THEN** 客户端 MUST 展示文本输入、提交控件，以及按住说话控件

#### Scenario: Choice manual entry shows hold-to-talk

- **WHEN** `format` 为 choice 且用户进入「手动输入」
- **THEN** 客户端 MUST 在文本输入旁展示按住说话控件

#### Scenario: Choice buttons only have no mic

- **WHEN** `format` 为 choice 且未进入手动输入
- **THEN** 客户端 MUST NOT 展示按住说话控件

#### Scenario: Hold fills field without auto-submit

- **WHEN** 用户在追问文本输入态按住说话并松手且转写非空
- **THEN** 客户端 MUST 将最终中文转写写入答题输入框
- **AND** MUST NOT 仅因松手而调用 `submitAnswer` / 开启下一 turn

#### Scenario: Shared ASR singleton

- **WHEN** 成长轨迹页发起按住说话
- **THEN** 客户端 MUST 经 `createHomeSpeechRecognizer`（或等价）使用全局 ASR 客户端
- **AND** MUST NOT 为轨迹页单独 `new` 第二条 `VoiceAsrWsClient`

#### Scenario: Cancel listening when leaving ask or starting turn

- **WHEN** 用户提交答案进入思考流，或收到新 question，或离开提问态
- **THEN** 客户端 MUST 结束或取消进行中的语音采集会话

### Requirement: Growth ask voice fill UI MUST follow growth-ask-composer-ui chrome

When growth-trajectory asking text input is shown with hold-to-talk fill (per existing ASR reuse rules), the visible composer chrome (auto-growing field, feature-accent light glass, and listening side VoiceLevelBars) MUST conform to `growth-ask-composer-ui`. ASR transport, singleton reuse, and no-auto-submit-on-release rules SHALL remain as previously specified. 成长追问语音填框在展示时 **必须** 符合 `growth-ask-composer-ui` 的输入壳与能量条布局；ASR 共用与松手不自动提交等既有规则 **保持不变**。

#### Scenario: Free-text ask uses composer chrome

- **WHEN** free_text 追问展示按住说话
- **THEN** UI MUST 使用最大高度 120 的自适应输入与功能色浅玻璃按住条，且按住时左右为共享 VoiceLevelBars
---
---
---
---
---
---
---

<!-- migrated-from: history-event-media -->

### Requirement: 历史编辑 Sheet MUST 支持多媒体附件

The history edit sheet SHALL allow attaching up to nine images OR one video for every history event type (not feeding-only). Media selection MUST use the existing UCG compose entry (`showUcgComposeEntrySheet` → `UcgAlbumPickerScreen`) via a "+" control to the right of the remark input.

历史编辑 Sheet 必须为**全部**历史事件类型（非仅喂养）提供多媒体附件能力：最多 **9 张图片**或 **1 条视频**（互斥）。备注输入框右侧 MUST 提供「+」按钮，唤起既有 UCG 相册选择器（`showUcgComposeEntrySheet` / `UcgAlbumPickerScreen`）。

#### Scenario: 添加图片

- **WHEN** 用户点击备注右侧「+」且当前无视频、图片少于 9 张
- **THEN** 客户端 MUST 打开 UCG 相册选择器，选中后 MUST 将缩略图追加到媒体列表

#### Scenario: 图片与视频互斥

- **WHEN** 用户已选 1 条视频
- **THEN** 客户端 MUST NOT 允许再添加图片，且相册选择器 MUST 禁用图片或提示互斥

#### Scenario: 已达 9 张上限

- **WHEN** 用户已选 9 张图片
- **THEN** 「+」按钮 MUST 禁用或点击后 MUST 提示已达上限

### Requirement: 媒体 MUST 以横向条带展示

The client SHALL render attached media in a horizontal scroll strip below the remark field, NOT in a nine-grid layout. Each cell MUST show delete affordance at top-right and MUST support drag reorder consistent with `UcgComposeImageGrid` ordering behavior.

客户端 MUST 在备注输入框**下方**以**横向可滚动条带**展示媒体（**不得**使用九宫格）。每个缩略图右上角 MUST 提供删除；用户 MUST 可通过拖拽调整顺序，排序逻辑与 `UcgComposeImageGrid` 等价。

#### Scenario: 横向条带展示

- **WHEN** 用户已附加至少 1 个媒体项
- **THEN** Sheet MUST 在备注下方展示横向 `ListView` 缩略图条带，且 MUST NOT 渲染九宫格布局

#### Scenario: 删除单个媒体

- **WHEN** 用户点击某缩略图右上角删除
- **THEN** 该媒体 MUST 从编辑态列表移除且界面立即更新

#### Scenario: 拖拽重排

- **WHEN** 用户长按并拖拽某缩略图到新位置
- **THEN** 媒体顺序 MUST 更新且保存时 MUST 按新顺序提交

### Requirement: pending 记录不得编辑媒体

The client MUST NOT allow media pick, delete, or reorder on `pending:*` history records, consistent with read-only pending rules in `home-history-edit-sheet`.

对 `pending:*` 乐观记录，客户端 MUST NOT 提供媒体添加、删除或排序（与历史编辑 Sheet 只读 pending 规则一致）。

#### Scenario: 打开 pending 行

- **WHEN** 用户打开 id 为 `pending:*` 的历史编辑 Sheet
- **THEN** 客户端 MUST NOT 展示可用的「+」或媒体编辑控件

### Requirement: History edit media strip SHALL support tap-to-preview

`HistoryEventMediaStrip` MUST open fullscreen preview when the user taps the thumbnail center: images via pinch lightbox, videos via fullscreen player. Long-press drag reorder and top-right remove MUST remain unchanged.

历史编辑媒体条带点击缩略图中间须放大预览（图片 lightbox、视频全屏），长按排序与右上角删除行为不变。

#### Scenario: 点击图片放大
- **WHEN** 用户在历史编辑 sheet 点击图片缩略图中间
- **THEN** App SHALL 打开全屏图片 lightbox

#### Scenario: 点击视频全屏
- **WHEN** 用户点击本地或远程视频缩略图中间
- **THEN** App SHALL 打开全屏视频播放器
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-event-media-api -->

### Requirement: History 实体 MUST 暴露 postId 与媒体字段

The go_ai_talk `entity.History` and history list/update API responses SHALL include `postId`, `mediaType`, `imageKeys`, and `videoKey` so clients can render synced media and re-edit linked UCG posts.

go_ai_talk 的 `entity.History` 及历史 list/update API 响应 MUST 包含 `postId`、`mediaType`、`imageKeys`、`videoKey`，供客户端回显已同步媒体并关联 UCG 帖子再编辑。

#### Scenario: list 返回已同步记录

- **WHEN** 客户端请求 `GET /device/history/api/list` 且某行曾同步广场
- **THEN** 响应项 MUST 含非零 `postId`（若已关联）及对应 `imageKeys` 或 `videoKey`

#### Scenario: 无媒体旧记录兼容

- **WHEN** 数据库历史行无媒体且无 `postId`
- **THEN** API MUST 返回 `postId=0`、`mediaType=0`、空 `imageKeys`、空 `videoKey`（或省略字段由客户端按零值处理）

#### Scenario: WebSocket update 携带媒体

- **WHEN** 服务端经历史 WebSocket 推送 `update` 且记录含媒体
- **THEN** payload MUST 含与 list 一致的 `postId` 与媒体字段

### Requirement: event/update MUST 接受 postId 回写

The history event update endpoint SHALL accept optional `postId` in the request body so the client can persist UCG linkage after create/update/delete.

历史 `event/update` 接口 MUST 在请求体中接受可选 `postId`，供客户端在 UCG 发帖/更新/删帖后回写关联。

#### Scenario: 客户端回写 postId

- **WHEN** 客户端 `createPost` 成功获得新帖子 id
- **THEN** 客户端 MAY 在后续 `event/update` 请求中携带 `postId`，服务端 MUST 持久化该关联

#### Scenario: 删帖后回写清零

- **WHEN** 客户端 `deletePost` 成功后更新历史
- **THEN** 客户端 MAY 提交 `postId=0`，服务端 MUST 清除关联
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: history-voice-realtime -->

### Requirement: 历史列表分页查询

The client SHALL load history using **GET** `/device/history/api/list` with query parameters **`deviceNo`**, **`page`** starting at **1**, and **`pageSize` defaulting to 20** for the home history surface. The server response `data` SHALL follow the agreed shape: `list`, `total`, `page`, `pageSize`. 主页历史 surface MUST 默认 **`pageSize=20`**；加载更多 MUST 递增 `page`；排序以服务端为准（倒序返回，客户端转升序展示）。

#### Scenario: 分页请求

- **WHEN** 客户端请求第 2 页且每页 20 条
- **THEN** Query 必须包含 `page=2` 与 `pageSize=20` 以及有效 `deviceNo`

#### Scenario: 解析 list 项

- **WHEN** `code` 为 0 且 `data.list` 非空
- **THEN** 客户端必须将每条记录的 `id` 规范为字符串键用于列表与 WebSocket 合并，并完整保留服务端字段供展示与编辑

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: speech-engine-without-vosk -->

### Requirement: 移除 Vosk 引擎选项

The system MUST NOT ship, register, or offer Vosk on-device ASR in the client. 客户端**不得**再打包、注册或提供 Vosk 端侧语音识别；必须移除 `vosk_flutter_service`、内置 Vosk 模型 assets 及相关识别实现。

#### Scenario: 设置页引擎列表

- **WHEN** 用户在 Android 或 iOS 设置中心查看语音识别引擎选项
- **THEN** 列表**不得**包含「本地识别 / Vosk」；必须仅包含云端识别与系统识别（及平台既有默认可选项）

#### Scenario: 安装包体积

- **WHEN** 构建 release 安装包
- **THEN** 产物**不得**再包含 `vosk-model-small-cn-0.22.zip` 或等价 Vosk 模型资源

### Requirement: 旧 Vosk 偏好迁移

The system SHALL migrate persisted `speech_engine=vosk` to a supported engine on load. 当本地 prefs 中语音识别引擎为已废弃的 `vosk` 时，系统必须在读取时迁移：Android 写回 **云端识别**（`cloudAsr`），iOS 写回 **系统识别**（`systemStt`），并持久化新值。

#### Scenario: 升级后首次启动

- **WHEN** 用户从含 Vosk 的旧版本升级并冷启动
- **THEN** 系统不得崩溃或停留在无效引擎；按住说话必须使用迁移后的引擎路径

### Requirement: 语音不可用时不阻塞非语音功能

The system MUST allow non-voice home input and other features when the selected speech engine is unavailable. 当云端或系统 STT 不可用时，系统 MUST 仍允许非语音功能（登录、历史、设置等）；**不得**因语音不可用而阻塞应用。

#### Scenario: 云端未连接（移动端）

- **WHEN** 用户在 Android/iOS 选择云端识别但 WebSocket 未就绪
- **THEN** 主页 MUST 提示连接状态，且 Toast/文案 MUST 引导用户**切换到事件按钮记录模式**（或稍后重试），**不得**再引导「改用文字输入」

#### Scenario: 云端未连接（Web）

- **WHEN** 用户在 Web 上选择云端识别但 WebSocket 未就绪
- **THEN** 主页 MUST 提示连接状态并允许切换文字输入或系统识别（若平台可用），行为与变更前一致

### Requirement: iOS 系统 STT 使用简体中文 locale

The system SHALL pass an explicit Simplified Chinese locale to `speech_to_text` when using system STT on iOS. 当用户在 iOS 选择「系统识别」并按住说话时，客户端必须在调用 `speech_to_text.listen()` 时传入简体中文 `localeId`（与 App UI `zh_CN` 对齐），**不得**依赖设备 `Locale.current` 作为唯一语言来源。

#### Scenario: 系统语言为英文时仍识别中文

- **WHEN** 用户在 iOS 上将系统首选语言设为英文，且在设置中心选择「系统识别」后按住说话并说中文
- **THEN** 系统 STT 必须使用简体中文 locale 启动识别，转写结果应为中文（在设备已安装中文听写语言包的前提下）

#### Scenario: prepare 阶段解析可用中文 locale

- **WHEN** `SystemSttHomeSpeechRecognizer.prepare()` 成功完成
- **THEN** 实现必须从 `speech_to_text.locales()` 中按约定优先级（`zh_CN`/`zh-CN` → `cmn-Hans-CN` → 其它 `zh`/`cmn-Hans` 前缀）解析并缓存首选 `localeId`，供后续 `listen()` 使用

#### Scenario: 设备无中文听写包时不崩溃

- **WHEN** 设备未安装中文听写语言包导致系统 STT 无法启动或识别失败
- **THEN** 应用不得崩溃；用户必须仍可改用文字输入或「云端识别」（若可用），行为符合既有「语音不可用时不阻塞非语音功能」要求

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-album-picker -->

### Requirement: Compose entry bottom sheet SHALL offer capture and gallery sources

This requirement applies when media entry is triggered **from compose page controls**, not from Dock short-tap. Dock「+」MUST bypass this sheet per `ucg-compose-post`.

相册/拍摄入口 sheet MUST NOT 阻塞 Dock 直达 compose。

#### Scenario: Dock 不触发入口 sheet

- **WHEN** 用户从 Shell Dock 短按「+」
- **THEN** App MUST NOT 调用 `showUcgComposeEntrySheet` 作为第一步

#### Scenario: compose 内仍可相册选图

- **WHEN** 用户已在 compose 页点击添加图片
- **THEN** App MAY 打开相册 picker（`deferUpload: true`）或拍摄流程

### Requirement: Album picker SHALL enforce photo-video mutual exclusion at selection time

The custom album picker MUST enforce mutual exclusion while the user selects assets: once the user selects a video, photo cells SHALL become disabled; once the user selects one or more photos, video cells SHALL become disabled. The picker MUST allow at most 9 images OR 1 video per session **when `AppEnv.ucgVideoUploadEnabled` is `true`**. When `ucgVideoUploadEnabled` is `false`, the picker MUST NOT allow selecting `AssetType.video` or equivalent video MIME in Web fallbacks; photo-only selection MUST remain available up to the session limit.

相册 picker MUST 在 `ucgVideoUploadEnabled` 为 true 时维持图文互斥（≤9 图或 1 视频）。为 false 时 MUST NOT 允许选择视频；仅图片选择 MUST 仍可用。

#### Scenario: 上传关闭时相册不可选视频

- **WHEN** 用户打开 UCG 相册且 `ucgVideoUploadEnabled` 为 false
- **THEN** 视频资源格 MUST NOT 可选或 MUST NOT 展示为可选
- **AND** 用户 MUST 仍可选择最多 9 张图片

#### Scenario: 先选视频进入 video 模式

- **WHEN** `ucgVideoUploadEnabled` 为 true 且用户选中一条视频
- **THEN** App SHALL 进入 video 模式并选中该视频
- **AND** 图片格 MUST 禁用

#### Scenario: Web 降级 picker 过滤视频

- **WHEN** `ucgVideoUploadEnabled` 为 false 且 Web 使用 `pickMultipleMedia` 或等价文件选择
- **THEN** Client MUST 拒绝或过滤 `video/*` 选择
- **AND** MUST NOT 进入 compose 带本地视频

### Requirement: Album picker SHALL use glass-styled full-screen UI on native platforms

On iOS and Android,「从手机相册选择」SHALL navigate to a full-screen album picker with glass-styled chrome (top bar with cancel/complete, grid thumbnails). The complete action MUST use `ColorScheme.primary` capsule styling consistent with the compose publish button. For UCG compose flow, complete MUST return local media without blocking OSS upload on the picker page.

原生相册页须为玻璃全屏；UCG compose 路径点「完成」须返回本地媒体，不得在相册页阻塞 OSS 上传。

#### Scenario: compose 路径完成返回本地媒体
- **WHEN** 用户在 UCG 发布相册页选中媒体并点击「完成」
- **THEN** App SHALL pop 本地媒体列表（`deferUpload`）
- **AND** App SHALL NOT 在相册页展示 OSS 上传 loading
- **AND** App SHALL 进入 compose 并以本地缩略图预填

#### Scenario: 相册页取消
- **WHEN** 用户点击相册页「取消」
- **THEN** App SHALL 返回入口前状态且不进入 compose

### Requirement: Album picker SHALL degrade on Web

On Web, when native album access is unavailable, the app MAY use system `pickMultipleMedia` or equivalent file picker. If the user selects mixed photos and videos, the app MUST reject the selection with a user-visible message and MUST NOT proceed to compose.

Web 平台可降级系统文件选择；若混选图片与视频则须拒绝并提示，不得进入 compose。

#### Scenario: Web 混选拒绝
- **WHEN** Web 降级 picker 返回同时含图片与视频的结果
- **THEN** App SHALL 提示只能选一种类型
- **AND** App SHALL NOT 上传或打开 compose

### Requirement: Album grid SHALL separate preview tap from selection toggle

In `UcgAlbumPickerScreen`, tapping the thumbnail center MUST open a fullscreen preview without changing selection state. Only tapping the top-right selection badge MUST toggle select/deselect. Unselected items MUST show a hollow selection circle affordance.

相册网格点击缩略图中间须全屏预览且不改变选中态；仅点右上角圆圈切换选中；未选中须显示空心圆。

#### Scenario: 预览不选中
- **WHEN** 用户点击未选中资源的缩略图中间
- **THEN** App SHALL 打开全屏预览
- **AND** 该资源 SHALL 保持未选中

#### Scenario: 圆圈选中
- **WHEN** 用户点击右上角选择圈
- **THEN** App SHALL toggle 选中状态
- **AND** SHALL NOT 打开全屏预览
---

### Requirement: Album picker selection SHALL update cells incrementally

On the native full-screen album picker grid, toggling selection on one asset MUST update only that cell's selection chrome (badge, disabled overlay on other cells if mode changes) and MUST NOT rebuild the entire grid in a way that restarts all thumbnail `FutureBuilder`s or causes a full-screen flash.

原生全屏相册网格中，选中/取消选中某一资源时，必须仅局部更新该格及因互斥规则受影响的格的选中态，不得重建整表导致缩略图 Future 全部重跑或全屏闪一下。

#### Scenario: 点选单张不闪全屏

- **WHEN** 用户在相册网格中点击某一缩略图的选中角标
- **THEN** UI SHALL 即时更新该格选中态与顶部计数文案
- **AND** 其他未受影响格子的缩略图 SHALL NOT 重新加载或闪烁

#### Scenario: 进入 photo 模式仅禁用视频格

- **WHEN** 用户首次选中一张图片进入 photo 模式
- **THEN** 视频格 SHALL 显示 disabled 遮罩
- **AND** 已加载的图片缩略图格 SHALL 保持原有图像缓存不重绘

#### Scenario: 滚动位置保持

- **WHEN** 用户在中部滚动位置切换选中状态
- **THEN** 列表滚动偏移 SHALL 保持不变
- **AND** SHALL NOT 跳回顶部
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-image-cache -->

### Requirement: UCG 远程图片 MUST 使用磁盘与内存双层缓存

All UCG CDN remote images loaded through `UcgNetworkImage` or `UcgAvatar` SHALL use a disk-backed image cache (e.g. `cached_network_image`) in addition to in-memory caching. List surfaces, avatars, and feed thumbnails MUST benefit from cache hits across app restarts and scroll-back without re-downloading identical URLs.

所有经 `UcgNetworkImage` / `UcgAvatar` 加载的 UCG CDN 远程图片必须使用带磁盘持久化的图片缓存（如 `cached_network_image`），在杀进程重进、列表滚回时已加载 URL 时应优先命中缓存而非重新下载。

#### Scenario: 杀进程重进后列表图命中磁盘缓存

- **WHEN** 用户曾浏览广场 feed 并加载过某帖 `thumbnailUrl`，随后完全退出 App 再次进入同一 feed
- **THEN** 相同 URL 的图片 SHALL 优先从磁盘缓存展示，且 MUST NOT 重复发起完整网络下载（除非缓存被系统清理）

#### Scenario: Web 仍经统一组件加载

- **WHEN** 用户在 Web 端浏览 UCG 且 CDN 图片可正常加载
- **THEN** App SHALL 仍通过 `UcgNetworkImage`/`UcgAvatar` 展示，且 MUST 保持既有 Web HTML-element / CORS 兼容策略

### Requirement: 列表表面图片 SHOULD 按显示尺寸解码

When `UcgNetworkImage` is given explicit `width` and/or `height` for list/grid/avatar surfaces, the implementation SHALL pass decode cache dimensions scaled by device pixel ratio (`memCacheWidth` / `memCacheHeight`) to avoid decoding full-resolution bitmaps for small on-screen cells.

当调用方为列表格子或头像传入明确 `width`/`height` 时，实现必须按设备像素比计算解码缓存尺寸，避免为小格子解码过大位图。

#### Scenario: 瀑布流封面按格子尺寸解码

- **WHEN** 瀑布流卡片以约半屏宽展示封面图并传入宽高
- **THEN** 图片解码尺寸 SHALL 与 on-screen 逻辑尺寸 × DPR 相当，且 MUST NOT 按原图像素全尺寸解码

#### Scenario: 大图 lightbox 不强制缩略解码

- **WHEN** 用户在 lightbox 中查看全分辨率 `cdnUrl` 且未传入固定宽高
- **THEN** 实现 MAY 省略 `memCacheWidth`/`memCacheHeight` 以保留全图清晰度
---

### Requirement: Lightbox 远程原图加载 MUST 展示 loading

When the client displays a **full-resolution** remote image in a fullscreen photo lightbox (`showUcgPhotoLightbox`, `showUcgLocalImageLightbox` with network URL, or equivalent pinch-zoom viewers that load the full `cdnUrl` without fixed width/height), the UI MUST show a visible in-viewport loading indicator (e.g. centered progress spinner) from the start of the load until the image is ready to paint. The client MUST NOT leave the user on an empty black scrim with no feedback for the duration of a normal network/decode wait. List/grid/avatar surfaces using `UcgNetworkImage` with explicit small dimensions MUST NOT enable this loading indicator by default.

当客户端在全屏图片 lightbox 中展示**全分辨率**远程图（`showUcgPhotoLightbox`、`showUcgLocalImageLightbox` 网络 URL，或等价 pinch-zoom 全 `cdnUrl` 且未传固定宽高）时，从加载开始至图像可绘制前，UI **MUST** 在视口内展示可见 loading（如居中 progress spinner）；**MUST NOT** 在正常网络/解码等待期间仅呈现无内容的黑色遮罩。列表/格子/头像等小尺寸 `UcgNetworkImage` **MUST NOT** 默认启用该 loading。

#### Scenario: 首次打开原图 lightbox 显示 spinner

- **WHEN** 用户打开 photo lightbox 且当前页 full-resolution URL 尚未在内存/磁盘中就绪
- **THEN** 客户端 MUST 在 black scrim 上展示居中 loading 指示
- **AND** MUST NOT 在加载完成前仅显示空白黑屏

#### Scenario: 原图加载完成后隐藏 spinner

- **WHEN** 远程原图解码完成并可展示
- **THEN** loading 指示 MUST 消失
- **AND** 全分辨率图片 MUST 以 `BoxFit.contain`（或等价）呈现

#### Scenario: 列表缩略图不默认转圈

- **WHEN** 广场/聊天/头像等列表表面通过 `UcgNetworkImage` 加载带明确宽高的 thumbnail
- **THEN** 客户端 MUST NOT 因本 Requirement 在格子内默认展示 fullscreen 同款 loading spinner

#### Scenario: 加载失败仍有反馈

- **WHEN** lightbox 远程原图加载失败
- **THEN** 客户端 MUST 停止 loading 指示
- **AND** MUST 展示既有 error 占位（如 broken 图标或 `errorBuilder`），而非无限 spinner

#### Scenario: 与全图解码策略并存

- **WHEN** lightbox 按「大图 lightbox 不强制缩略解码」省略 `memCacheWidth`/`memCacheHeight`
- **THEN** 本 Requirement 的 loading 指示 MUST 仍生效
- **AND** MUST NOT 为缩短等待而强制列表级缩略解码替代原图

### Requirement: Lightbox MUST 在可用时先展示缩略图再加载原图

When the client opens a fullscreen photo lightbox and the caller can supply a **preview/thumbnail URL** distinct from the full-resolution URL for the same image (e.g. feed `imageThumbnailUrls`, chat `previewUrl`), the lightbox MUST immediately display the preview/thumbnail with `BoxFit.contain` (or equivalent) while loading the full-resolution URL in the background. When the full-resolution image becomes ready to paint, the client MUST transition to showing the full image (MAY use a short crossfade). If no distinct preview URL is available for a page, or preview equals full URL, the client MUST fall back to the existing lightbox remote loading indicator behavior per the lightbox loading requirement.

当全屏 photo lightbox 打开且调用方能提供与全分辨率 URL **不同**的 preview/thumbnail URL（如 Feed `imageThumbnailUrls`、聊天 `previewUrl`）时，客户端 **MUST** 立即以 `BoxFit.contain`（或等价）展示 preview/thumbnail，并在后台加载 full URL；full 可绘制时 **MUST** 切换为全分辨率展示（MAY 短 crossfade）。若某页无独立 preview、或 preview 与 full 相同，**MUST** 回退至既有 lightbox 远程 loading 指示行为。

#### Scenario: 帖子九宫格打开 lightbox 先见缩略图

- **WHEN** 用户在 `UcgMomentsMediaGrid` 点击某张图片且该 index 存在非空 `thumbnailUrls[i]` 且与 `fullUrls[i]` 不同
- **THEN** lightbox MUST 立即展示 `thumbnailUrls[i]`
- **AND** MUST 在后台加载 `fullUrls[i]`
- **AND** full 就绪后 MUST 展示全分辨率图

#### Scenario: 聊天图片打开 lightbox 使用 previewUrl

- **WHEN** 用户点击聊天消息中的图片且存在 `previewUrl` 与 `fullUrl`
- **THEN** lightbox MUST 先展示 `previewUrl`
- **AND** full 加载完成后 MUST 展示 `fullUrl`

#### Scenario: 无独立缩略图时回退 loading 指示

- **WHEN** 打开 lightbox 时未提供 `thumbnailUrls` 或某条 preview 为空或与 full 相同
- **THEN** 该页 MUST NOT 依赖不存在的 preview
- **AND** MUST 使用全分辨率 URL 加载路径及可见 loading 指示（spinner）

#### Scenario: 多图 PageView 各页独立渐进

- **WHEN** 用户在 multi-image lightbox 中滑动至另一页且该页有独立 preview URL
- **THEN** 该页 MUST 独立执行「先 preview 后 full」逻辑
- **AND** MUST NOT 复用上一页 full 图作为下一页占位

#### Scenario: 原图加载失败保留缩略图反馈

- **WHEN** preview 已展示但 full URL 加载失败
- **THEN** 客户端 MUST 停止 full 层 loading 指示
- **AND** MAY 继续展示 preview 或展示 error 占位
- **AND** MUST NOT 无限 spinner
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-lightbox-save-album -->

### Requirement: Photo lightbox long-press SHALL offer save to device album on native

On iOS and Android, when the user **long-presses** the current image in a fullscreen photo lightbox opened via `showUcgPhotoLightbox`, `showUcgLocalImageLightbox`, or equivalent pinch-zoom full-image viewer, the client MUST offer saving that image to the device photo library (after an explicit confirm step such as a dialog, unless product later opts out). On success the client MUST show user-visible success feedback; on failure MUST show user-visible failure feedback. The client MUST request album **write/add** permission as required by the platform before saving; if permission is denied, the client MUST NOT pretend success and MAY offer opening app settings. Saving MUST target the image bytes (network full URL / local file / in-memory bytes), not a screenshot of the zoomed viewport.

在 iOS/Android 全屏图片 lightbox 中长按当前图时，客户端 **必须** 在确认后尝试保存到系统相册；成功/失败 **必须** 有可见反馈；写权限拒绝时 **必须 NOT** 伪造成功。保存 **必须** 基于图像字节而非缩放视口截图。

#### Scenario: 网络大图长按保存成功

- **WHEN** 用户在原生端 lightbox 查看远程图并长按且确认保存且权限已授予且下载/解码成功
- **THEN** 客户端 MUST 将图片写入系统相册
- **AND** MUST 展示成功反馈

#### Scenario: 拒绝写权限

- **WHEN** 用户确认保存但相册写权限被拒绝
- **THEN** 客户端 MUST NOT 写入相册
- **AND** MUST 展示失败或需授权的可见提示（MAY 引导设置）

#### Scenario: 本地图长按可保存

- **WHEN** 用户在原生端本地图片 lightbox（bytes 或可读 filePath）长按并确认保存且权限已授予
- **THEN** 客户端 MUST 将对应图像写入系统相册

### Requirement: Web lightbox save-to-album SHALL be unavailable with visible feedback

On Web, long-press save-to-system-album MUST NOT silently fail. The client MUST show user-visible feedback that saving to the device album is unsupported on Web (optional: offer browser download instead, if implemented).

Web 上长按保存系统相册 **必须 NOT** 静默失败；**必须** 给出不支持（或下载替代）的可见反馈。

#### Scenario: Web 长按有提示

- **WHEN** 用户在 Web lightbox 长按意图保存
- **THEN** 客户端 MUST 展示不支持系统相册（或提供下载）的可见反馈
- **AND** MUST NOT 静默无响应

### Requirement: Lightbox save MUST NOT break existing dismiss and zoom gestures

Adding long-press save MUST preserve existing lightbox behaviors: vertical dismiss, tap-to-dismiss (if any), and pinch-zoom via `InteractiveViewer` (or equivalent). Long-press MUST NOT be required to open the lightbox.

增加长按保存 **必须** 保留下拉关闭与 pinch-zoom 等既有手势；打开 lightbox **不得** 依赖长按。

#### Scenario: 仍可 pinch 与关闭

- **WHEN** 用户在已支持长按保存的 lightbox 中双指缩放或按既有方式关闭
- **THEN** 缩放与关闭行为 MUST 仍可用
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-media-cdn -->

### Requirement: Media URLs SHALL be built from objectKey and fixed CDN base

The app SHALL store and transmit OSS `objectKey` only in DTOs/local draft. Display URLs MUST be constructed as `https://resorce.cuplay.top/{objectKey}` via a single helper (e.g. `UcgMediaUrl.objectKeyToCdn`).

#### Scenario: 展示帖子图片
- **WHEN** Feed 返回 `objectKey` 为 `social/2026/06/abc.jpg`
- **THEN** Image widget SHALL load `https://resorce.cuplay.top/social/2026/06/abc.jpg`

#### Scenario: 上传后仅存 objectKey
- **WHEN** presign 上传完成
- **THEN** App SHALL 在发帖请求 body 中仅提交 objectKey，且 SHALL NOT 持久化完整 CDN URL 到 draft JSON 作为权威字段（可缓存派生 URL）
---

### Requirement: ucg-service SHALL expose server-owned image thumbnail URLs in DTOs

The ucg-service MUST centralize CDN URL construction via `BuildCdnURL(objectKey)` and `BuildImageThumbnailURL(objectKey)` using OSS process string `image/auto-orient,1/resize,m_lfit,w_200/quality,q_90/format,jpg`. Image-bearing responses SHALL populate thumbnail fields. **Video** media in post `media[]` SHALL include `thumbnailUrl` built by `BuildVideoSnapshotURL` for list-surface display. List-surface avatar enrichment (Feed author, liker grid, follow list, conversation list, chat peer) SHALL expose `avatarThumbnailUrl` (or `peerAvatarThumbnailUrl`) alongside full `avatarUrl` for profile-header-only consumption.

ucg-service 必须通过 `BuildCdnURL` / `BuildImageThumbnailURL` 集中拼装图片缩略图 URL；帖子 `media[]` 中**视频**项必须包含 `BuildVideoSnapshotURL` 生成的 `thumbnailUrl` 供列表封面使用；头像列表仍提供 `avatarThumbnailUrl`。

#### Scenario: Feed post image media includes thumbnailUrl

- **WHEN** `GET /feed/recommend` or `/feed/following` returns a post with `mediaKind=image`
- **THEN** each image media item SHALL include `cdnUrl` (full resolution) and `thumbnailUrl` (server-built OSS thumb URL)

#### Scenario: Feed post video media includes snapshot thumbnailUrl

- **WHEN** `GET /feed/recommend` or `/feed/following` returns a post with `mediaKind=video`
- **THEN** the video media item SHALL include `cdnUrl` (playable video) and `thumbnailUrl` (OSS `video/snapshot` still image for list cover)
- **AND** Flutter list surfaces MUST consume `thumbnailUrl` for video posters without initializing VideoPlayer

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
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-media-dedup -->

### Requirement: Client SHALL hash final prepared media bytes before upload

The Flutter client MUST compute SHA-256 (hex lowercase, 64 characters) on the final prepared bytes immediately after `ucgCompressImageBytes` or video normalize (via `ucgUploadLocalVideo`) and before any upload or resolve call. For **images**, the client MUST attach `transform_version` `"v1"`. For **native normalized video**, the client MUST attach `transform_version` `"v2"`. For **Web raw video** pending server transcode, the client MUST attach `transform_version` `"v1"`.

客户端 MUST 在图片压缩或视频 normalize 完成后、上传/resolve 前对 prepared bytes 计算 SHA-256。图片 MUST 使用 `transform_version` `"v1"`；原生 normalize 后的视频 MUST 使用 `"v2"`；Web 直传视频 MUST 使用 `"v1"`。

#### Scenario: 图片上传前哈希

- **WHEN** 用户经任意图片入口完成 pick 且 `ucgUploadBytes` 已执行 `ucgCompressImageBytes`
- **THEN** Client SHALL 对压缩后 bytes 计算 SHA-256
- **AND** SHALL 以 `transform_version` `"v1"` 调用 resolve

#### Scenario: 原生 normalize 视频上传前哈希

- **WHEN** 用户上传本地视频且 `ucgUploadLocalVideo` 已完成 native ffmpeg normalize
- **THEN** Client SHALL 对 normalized bytes 计算 SHA-256
- **AND** SHALL 以 `transform_version` `"v2"` 调用 resolve

#### Scenario: Web 视频直传哈希

- **WHEN** Web 用户上传本地视频且未经客户端 normalize
- **THEN** Client SHALL 对 raw prepared bytes 计算 SHA-256
- **AND** SHALL 以 `transform_version` `"v1"` 调用 resolve

#### Scenario: 相同 prepared bytes 跨用户 dedup

- **WHEN** 两名用户上传产生 bitwise 相同的 prepared bytes 与相同 `transform_version`
- **THEN** resolve SHALL 对第二名用户返回 hit
- **AND** 第二名用户 SHALL NOT 再次 PUT OSS

### Requirement: Different picker entry points with different prepared bytes SHALL NOT deduplicate

When the same gallery photo is picked via different client entry points (e.g. `photo_manager` vs `image_picker` with `imageQuality: 85`) and the resulting prepared bytes differ, the system MUST treat them as distinct content hashes and MUST NOT deduplicate across those uploads.

当同一相册原图经不同 picker 入口（如 `photo_manager` 与 `image_picker(imageQuality:85)`）产生不同 prepared bytes 时，系统必须视为不同 content hash，不得跨入口 dedup。

#### Scenario: photo_manager 与 image_picker 产生不同 bytes
- **WHEN** 用户 A 经 `photo_manager` 上传某图得到 hash H1
- **AND** 用户 B 经 `image_picker(imageQuality:85)` 上传同一原图得到不同 prepared bytes 与 hash H2
- **THEN** 系统 SHALL 将 H1 与 H2 视为不同 blob
- **AND** SHALL 执行两次独立 OSS 存储（若均为 miss）

#### Scenario: 相同 prepared bytes 跨用户 dedup
- **WHEN** 两名用户上传产生 bitwise 相同的 prepared bytes 与相同 `transform_version`
- **THEN** resolve SHALL 对第二名用户返回 hit
- **AND** 第二名用户 SHALL NOT 再次 PUT OSS

### Requirement: ucg_media_blob table SHALL index content hash to object key

Database migration in `go_ai_talk` MUST create `ucg_media_blob` in `ai_voice_ucg` with at minimum: primary key, `content_hash` (CHAR 64), `transform_version` (VARCHAR), UNIQUE `(content_hash, transform_version)`, `object_key` (UNIQUE), `media_kind` (1=image, 2=video), `ref_count` (INT, default 0), `created_at`. Table MUST be registered in `hack/config.yaml` before `gf gen dao`.

须在 `ai_voice_ucg` 创建 `ucg_media_blob` 表，以 `(content_hash, transform_version)` 唯一索引映射至 `object_key`，并维护 `ref_count`。

#### Scenario: migration 创建 blob 表
- **WHEN** 部署 ucg-service migration
- **THEN** 数据库 SHALL 存在 `ucg_media_blob` 及 `(content_hash, transform_version)` 唯一约束

#### Scenario: resolve hit 查表
- **WHEN** `POST /media/resolve` 收到已存在的 `(contentHash, transformVersion)`
- **THEN** 服务 SHALL 返回对应 `objectKey` 与 `cdnUrl`
- **AND** 响应 `hit` SHALL 为 true

### Requirement: Upload flow SHALL resolve before upload and register after ownership

The client and ucg-service MUST implement resolve-then-upload: on resolve miss, presign and PUT OSS, then register blob and ownership; on resolve hit, register ownership and increment ref_count without PUT. Presign MUST NOT insert `ucg_media_upload` until register completes.

上传流程必须为 resolve →（hit：register ownership、跳过 PUT | miss：presign + PUT → register blob 与 ownership）。presign 成功不得在未完成 upload 时写入 ownership。

#### Scenario: resolve miss 完整上传
- **WHEN** resolve 返回 `hit: false`
- **THEN** Client SHALL 调用 presign、PUT OSS、再调用 register（`dedupHit: false`）
- **AND** 服务 SHALL insert `ucg_media_blob`（`ref_count=1`）与 `ucg_media_upload`

#### Scenario: resolve hit 跳过上传
- **WHEN** resolve 返回 `hit: true` 含 `objectKey`
- **THEN** Client SHALL NOT PUT OSS
- **AND** SHALL 调用 register（`dedupHit: true`）
- **AND** 服务 SHALL increment `ucg_media_blob.ref_count` 并 insert `ucg_media_upload`

#### Scenario: presign 不写 ownership
- **WHEN** `PresignUpload` 返回 objectKey 且客户端尚未完成 PUT 与 register
- **THEN** 服务 SHALL NOT insert `ucg_media_upload`

### Requirement: Blob ref_count SHALL gate OSS deletion

When deleting owned media, the service MUST decrement `ucg_media_blob.ref_count` for the object key after removing the ownership row. OSS DeleteObject MUST occur only when `ref_count` reaches zero AND the key is not referenced in `ucg_post_media`.

删除 owned media 时须在移除 ownership 行后递减 blob `ref_count`；仅当 `ref_count` 为 0 且无 `ucg_post_media` 引用时才删除 OSS 对象。

#### Scenario: 多用户共享 blob 部分 delete
- **WHEN** blob `ref_count=2` 且用户 A 删除其 ownership 行
- **THEN** `ref_count` SHALL 变为 1
- **AND** OSS 对象 SHALL 保留

#### Scenario: 最后一引用 delete
- **WHEN** blob `ref_count=1` 且无 `ucg_post_media` 引用且用户删除 ownership
- **THEN** 服务 SHALL 删除 OSS 对象
- **AND** SHALL 删除 `ucg_media_blob` 行

#### Scenario: 已发帖引用仍跳过 OSS 删除
- **WHEN** objectKey 存在于 `ucg_post_media`
- **THEN** 服务 SHALL NOT 删除 OSS
- **AND** 该 key SHALL 出现在 delete 响应 `skipped` 中
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-media-upload -->

### Requirement: go_ai_talk SHALL record ownership in oss_presign and oss_upload

When presign or server-side upload succeeds, `go_ai_talk/internal/services/ucg/` MUST NOT insert `ucg_media_upload` on presign alone. Ownership MUST be recorded only via `POST /media/register` after OSS object exists (miss path) or after resolve hit (dedup path). `UploadMediaObject` Web proxy path MUST follow the same register semantics if used without prior register.

presign 或同域 upload 成功时**不得**仅在 presign 阶段写 `ucg_media_upload`；ownership 须通过 `POST /media/register` 在 OSS 对象就绪（miss）或 resolve hit 后登记。

#### Scenario: presign 不写 ownership
- **WHEN** `PresignUpload` 返回 objectKey 给已登录用户且客户端尚未 register
- **THEN** 服务 SHALL NOT insert `ucg_media_upload`

#### Scenario: register 写 ownership
- **WHEN** 客户端完成 PUT 并调用 `POST /media/register`（`dedupHit: false`）
- **THEN** 服务 SHALL insert `ucg_media_upload` with caller wxId 与 objectKey

#### Scenario: dedup hit register 写 ownership
- **WHEN** 客户端 resolve hit 后调用 register（`dedupHit: true`）
- **THEN** 服务 SHALL insert `ucg_media_upload` for caller wxId
- **AND** SHALL increment `ucg_media_blob.ref_count`

### Requirement: ucg-service SHALL record media ownership on presign upload

The ucg-service MUST record media ownership exclusively through `POST /ucg/app/api/media/register`, not at presign time. Each successful register MUST insert or upsert `ucg_media_upload` with `wx_id`, `object_key`, `media_kind`, and `created_at`. The `object_key` MUST remain unique in the ownership table per wxId scope (upsert per wxId+objectKey).

ucg-service 必须仅经 `POST /media/register` 记录媒体所有权，不得在 presign 时写入。register 成功须 insert/upsert `ucg_media_upload`（wx_id、object_key、media_kind、created_at）。

#### Scenario: register 后写入 ownership
- **WHEN** 已登录用户完成 register（miss 或 hit）
- **THEN** 服务 SHALL 在 `ucg_media_upload` 记录 wxId 与 objectKey

#### Scenario: 重复 register 幂等
- **WHEN** 同一 wxId 对同一 objectKey 再次 register
- **THEN** 服务 SHALL 保持单行 ownership 记录（upsert 或 ignore duplicate）

### Requirement: Media delete SHALL protect published post references

Before deleting OSS, the delete handler MUST query `ucg_post_media` for each objectKey. Keys referenced by any post MUST NOT be deleted from OSS. For non-skipped keys, the handler MUST remove the `ucg_media_upload` row, decrement `ucg_media_blob.ref_count` when a blob row exists, and delete OSS only when `ref_count` reaches zero after decrement.

删除前必须检查 `ucg_post_media`；已发帖引用的 key 不得删除 OSS。对非 skip 的 key，须删除 ownership 行、递减 blob `ref_count`（若存在），且仅当递减后 `ref_count=0` 时删除 OSS。

#### Scenario: 发帖后 delete 跳过
- **WHEN** 用户发布帖子引用了 objectKey 后调用 delete
- **THEN** OSS 对象 SHALL 保留
- **AND** 响应 SHALL 将该 key 标记为 skipped

#### Scenario: 孤儿 delete 递减 ref_count
- **WHEN** 用户 delete 未发帖引用的自有 objectKey 且 blob 存在 ref_count=1
- **THEN** 服务 SHALL 删除 OSS 对象与 blob 行
- **AND** SHALL 删除 `ucg_media_upload` 行

### Requirement: Client SHALL delete orphan media on chip remove and compose discard

The Flutter client MUST call `deleteMedia` when user removes a media chip from compose grid, when user chooses「放弃」on compose exit, and when clearing session uploads that were never published. Client MUST track session-uploaded keys to batch delete on discard.

客户端须在移除 chip、放弃 compose 时调用 delete；须跟踪会话 upload keys。

#### Scenario: 移除 chip 触发 delete
- **WHEN** 用户在 compose 9 宫格移除一张已上传图片
- **THEN** Client SHALL 调用 media delete API 传入该 objectKey

#### Scenario: 放弃 compose 批量 delete
- **WHEN** 用户选择「放弃」且会话中存在已上传未发布的 objectKeys
- **THEN** Client SHALL 批量调用 media delete API

#### Scenario: 发布成功不 delete 已用 keys
- **WHEN** 用户成功发布帖子
- **THEN** Client SHALL NOT 对帖内 objectKeys 调用 delete

### Requirement: ucg_media_upload table SHALL be created in ai_voice_ucg via migration

Database migration in `go_ai_talk` MUST create `ucg_media_upload` in database `ai_voice_ucg` with at minimum: primary key, `wx_id` (indexed), `object_key` (unique), `media_kind` (1=image, 2=video), `created_at`. Table MUST be registered in `hack/config.yaml` ucg domain tables list before `gf gen dao`.

须在 go_ai_talk `ai_voice_ucg` 库创建表并在 hack/config.yaml 注册后 gen dao。

#### Scenario: migration 创建表
- **WHEN** 部署 ucg-service migration
- **THEN** 数据库 SHALL 存在 `ucg_media_upload` 表及 wx_id、object_key 索引

### Requirement: ucg_media_upload table SHALL store upload audit fields

Database migration MUST create `ucg_media_upload` with at minimum: primary key, `wx_id` (indexed), `object_key` (unique), `media_kind` (1=image, 2=video), `created_at`.

数据库须创建 `ucg_media_upload` 表及必要索引。

#### Scenario: migration 创建表
- **WHEN** 部署 ucg-service migration
- **THEN** 数据库 SHALL 存在 `ucg_media_upload` 表及 wx_id、object_key 索引

### Requirement: Legacy ucg_media_upload rows without blob index SHALL remain deletable

Existing `ucg_media_upload` rows created before dedup deployment MAY have no corresponding `ucg_media_blob` row. Delete handler MUST still process ownership and post-reference checks; blob ref_count logic MUST apply only when a blob row exists for the objectKey.

dedup 部署前创建的 `ucg_media_upload` 行可能无对应 blob 记录。delete 仍须处理 ownership 与 post 引用校验；仅当存在 blob 行时才执行 ref_count 递减。

#### Scenario: 无 blob 行的存量 key 删除
- **WHEN** objectKey 存在于 `ucg_media_upload` 但无 `ucg_media_blob` 行且无 post 引用
- **THEN** 服务 SHALL 删除 OSS 对象与 ownership 行
- **AND** SHALL NOT 因缺少 blob 行而失败
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-network-image-loading -->

### Requirement: CachedNetworkImage loading indicators MUST be mutually exclusive

When `UcgNetworkImage` enables an in-image loading indicator on non-Web platforms (`showLoadingIndicator` true), the client MUST set **exactly one** of `CachedNetworkImage.placeholder` or `CachedNetworkImage.progressIndicatorBuilder` to non-null, and MUST leave the other null. The client MUST NOT pass both non-null (octo_image asserts). Web MAY continue using `Image.network` `loadingBuilder`. Fullscreen lightbox full-resolution remote loads MUST still show a visible loading indicator until the image is ready (baseline lightbox loading behavior unchanged).

非 Web 且开启 loading 时，`UcgNetworkImage` **必须** 只设置 `placeholder` 与 `progressIndicatorBuilder` 之一为非 null，**必须 NOT** 同时非 null。Web 可用 `loadingBuilder`。全屏 lightbox 全分辨率加载 **必须** 仍展示可见 loading。

#### Scenario: lightbox 加载不触发互斥断言

- **WHEN** 用户打开全屏图片 lightbox 加载远程全分辨率图且启用 loading
- **THEN** 客户端 MUST 展示可见 loading 指示
- **AND** MUST NOT 因同时设置 placeholder 与 progressIndicatorBuilder 而抛出 octo_image 断言

#### Scenario: 关闭 loading 时两者皆空

- **WHEN** `showLoadingIndicator` 为 false
- **THEN** 原生 CachedNetworkImage 的 placeholder 与 progressIndicatorBuilder MUST 均为 null
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-video-upload-gate -->

### Requirement: Client SHALL gate local video upload with UCG_VIDEO_UPLOAD_ENABLED

The application MUST expose `AppEnv.ucgVideoUploadEnabled` as `bool.fromEnvironment('UCG_VIDEO_UPLOAD_ENABLED', defaultValue: false)`. When the flag is `false`, the client MUST NOT present any UI that allows picking or capturing a **new local video** for upload (UCG compose, UCG chat attachment, history square sync, album immediate upload, and Web file picker equivalents). When the flag is `false`, `ucgUploadLocalVideo` MUST reject before OSS upload with a user-visible error. When the flag is `true`, existing unified upload gate behavior MUST apply using v1 raw upload (see `ucg-video-upload-normalize`). Playback of **existing** remote or CDN `videoKey` content MUST remain available regardless of the flag.

应用 MUST 通过 `UCG_VIDEO_UPLOAD_ENABLED`（默认 `false`）控制本地视频上传。为 `false` 时 MUST NOT 展示任何新本地视频选择/拍摄入口，且 `ucgUploadLocalVideo` MUST 在上传前拒绝。为 `true` 时走 v1 直传门闸。无论开关如何，**已有**远程视频 MUST 仍可播放。

#### Scenario: 默认关闭无上传入口

- **WHEN** 应用以默认构建（未传 `UCG_VIDEO_UPLOAD_ENABLED`）启动
- **THEN** UCG 发布入口 MUST NOT 提供「录像」或相册视频选择
- **AND** UCG 私信附件 MUST NOT 提供「视频」
- **AND** 历史编辑媒体选择 MUST NOT 提供本地视频

#### Scenario: 门闸函数拒绝上传

- **WHEN** 任意代码路径在 `ucgVideoUploadEnabled` 为 false 时调用 `ucgUploadLocalVideo`
- **THEN** 调用 MUST 失败并给出用户可理解错误
- **AND** MUST NOT 发起 OSS 上传

#### Scenario: 开关开启后允许选视频

- **WHEN** 构建时传入 `--dart-define=UCG_VIDEO_UPLOAD_ENABLED=true`
- **THEN** 上述上传入口 MUST 恢复可见
- **AND** 选视频后 MUST 经 `ucgUploadLocalVideo` v1 直传

#### Scenario: 关闭开关仍播放已有视频

- **WHEN** `ucgVideoUploadEnabled` 为 false 且 Feed/详情/聊天消息含已有 `videoKey` 或 CDN URL
- **THEN** Client MUST 仍允许 inline 或全屏播放
- **AND** MUST NOT 因开关关闭而隐藏仅读播放控件
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ucg-video-upload-normalize -->

### Requirement: Client SHALL upload local video only through ucgUploadLocalVideo

The Flutter client MUST route every local video file upload to OSS (compose slot, chat attachment, history square sync, album immediate upload, and equivalent paths) through a single API `ucgUploadLocalVideo`. The API MUST validate source media, read final prepared **raw** bytes (no client-side transcode on any platform), compute content hash on those bytes, and invoke resolve/register upload with `transform_version` **`v1`**. Business code MUST NOT call `ucgPrepareVideoBytes` followed by `ucgUploadBytes(isVideo: true)` directly. Remote-only slots (`objectKey` already on OSS) MUST NOT re-upload. The API MUST honor `AppEnv.ucgVideoUploadEnabled` (see `ucg-video-upload-gate`).

Flutter 客户端 MUST 将所有本地视频 OSS 上传统一至 `ucgUploadLocalVideo`；该 API 负责校验、读取 raw bytes、哈希与 v1 resolve/register 上传，**不得**在任意平台做客户端转码。业务代码 MUST NOT 直接组合 prepare + `ucgUploadBytes(isVideo:true)`。远程 `objectKey` MUST NOT 再次上传。须遵守 `ucgVideoUploadEnabled` 门闸。

#### Scenario: Compose slot background upload uses unified gate

- **WHEN** compose 视频槽 `needsUpload` 且 `localPath` 非空且 `ucgVideoUploadEnabled` 为 true
- **THEN** Client SHALL 调用 `ucgUploadLocalVideo`
- **AND** 成功后槽位 `objectKey` SHALL 指向 v1 上传结果

#### Scenario: Chat local video upload uses unified gate

- **WHEN** 用户在聊天中选择本地视频并发送且上传开关为 true
- **THEN** Client SHALL 经 `ucgUploadLocalVideo` 上传
- **AND** MUST 使用 `transform_version` `v1`

#### Scenario: Remote video slot skips upload

- **WHEN** compose 编辑帖仅含远程 `objectKey` 无 `localPath`
- **THEN** Client SHALL NOT 调用 `ucgUploadLocalVideo`

### Requirement: Web SHALL validate and upload raw video without client ffmpeg

On **all platforms** (`kIsWeb`, iOS, Android), `ucgUploadLocalVideo` MUST validate duration/size (and MIME where applicable) then upload prepared **raw** bytes with `transform_version` **`v1`** without client-side ffmpeg, ffmpeg.wasm, or equivalent native transcode. Canonical MP4 normalize MUST be performed server-side (go_ai_talk backlog).

**全平台** MUST 校验后直传 raw（`transform_version` `v1`），不得使用客户端 ffmpeg/wasm/原生转码；canonical 转码 MUST 由服务端异步完成。

#### Scenario: Web compose upload skips wasm

- **WHEN** Web 用户选择视频并发帖上传且上传开关为 true
- **THEN** Client SHALL 调用 `ucgUploadLocalVideo`
- **AND** MUST NOT 加载 ffmpeg.wasm

#### Scenario: Native compose upload skips ffmpeg

- **WHEN** iOS 或 Android 用户选择视频并上传且上传开关为 true
- **THEN** Client SHALL 调用 `ucgUploadLocalVideo` 读取 raw bytes 直传
- **AND** MUST NOT 调用 FFmpegKit 或等价 native 转码

#### Scenario: All platforms use v1 transform version

- **WHEN** 任意平台视频 upload register 完成
- **THEN** resolve/register MUST 携带 `transform_version` `v1`

### Requirement: Server-side video normalize backlog SHALL mirror native v2 output

The go_ai_talk service (out of Flutter repo scope) MUST eventually transcode **`transform_version` `v1`** video blobs from **Web and native mobile** uploads to canonical MP4 (BT.709, H.264 Main, AAC, faststart, ≤15s, ≤20MB target). Until server transcode completes, Flutter MAY show list thumbnail; inline playback of not-yet-transcoded v1 blobs MAY fail without requiring client-side normalize.

go_ai_talk MUST（后续）将 **Web 与 Native** 提交的 v1 blob 转码为 canonical 格式；完成前内联播放 MAY 失败，**不得**要求客户端 ffmpeg。

#### Scenario: Server transcode documented as Phase 2

- **WHEN** 评审本 Flutter change
- **THEN** tasks MUST 列出 go worker 为 Phase 2 backlog
- **AND** 本仓库 MUST NOT 阻塞于服务端已部署

#### Scenario: Native v1 blob eligible for server transcode

- **WHEN** Native 客户端在开关开启后上传 v1 视频
- **THEN** 服务端 MUST 将同一 v1 pipeline 与 Web 上传等同处理
- **AND** Flutter MUST NOT 再产生 v2 client-normalized blob
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: voice-asr-ws -->

### Requirement: 云端语音转写 WebSocket

The client MUST connect to `/voice/asr/ws` without an auth frame, send a JSON `start` with `deviceNo` and audio parameters, stream PCM s16le as binary frames, and handle `asr_partial` and `asr_final` text JSON messages. `asr_partial` is the unstable draft for the current segment; `asr_final` MAY arrive multiple times before client `commit` as silence-locked segments and MUST be accumulated by `VoiceAsrWsClient`. 客户端必须连接语音转写 WebSocket（路径 `/voice/asr/ws`），连接后发送 `start`（含 `deviceNo`、16kHz/16bit/单声道），按住期间上传裸 PCM 二进制帧，并解析下行 `asr_partial`（当前段预览）与 `asr_final`（静音锁定的句段，commit 前可多次，须累积）。

#### Scenario: 按住说话一轮

- **WHEN** 用户选择云端引擎并按住说话后松开
- **THEN** 客户端必须发送 `commit` 与 `end`，并使用 `endUtterance` 返回的**累积全文**作为指令载荷（非空时调用 `sendCommand`）

### Requirement: 平台默认语音识别引擎

The client MUST default speech engine to cloud ASR on Android and system STT on iOS when no user preference is stored. 未保存用户偏好时，**Android** 默认必须为**云端实时转写**；**iOS** 默认必须为**系统语音识别**。

#### Scenario: 首次安装 Android

- **WHEN** Android 用户首次打开设置中心查看语音识别
- **THEN** 默认选中项必须为云端实时转写

### Requirement: 语音转写连接断开反馈

The client MUST surface voice ASR WebSocket disconnection on the home voice control and MUST attempt reconnect before the next utterance when cloud ASR is selected. 云端模式下 WebSocket 断开时，主页语音控件必须提示未连接；用户再次按住时必须先尝试重连，成功后才可开始 `start` 与上传音频。

#### Scenario: 断线后再次按住

- **WHEN** 云端模式下语音 WebSocket 已断开且用户按住说话
- **THEN** 客户端必须先连接 WebSocket，失败则提示且不得开始上传音频

---
---
---
---
---
---
---
---
---
---

### Requirement: 云端 ASR WS MUST 使用 App 共享 PCM 采集配置

When the user selects cloud ASR for home hold-to-talk, `VoiceAsrWsClient` MUST use the same shared PCM capture configuration (`AppVoiceRecordConfig.pcm16kMono`) as landscape voice chat and KWS. PCM format parameters in the `start` frame MUST remain 16 kHz, 16-bit, mono. 当用户选择首页云端 ASR 按住说话时，`VoiceAsrWsClient` MUST 使用与横屏对话及 KWS 相同的共享 PCM 采集配置（`AppVoiceRecordConfig.pcm16kMono`）。`start` 帧 PCM 参数 MUST 仍为 16 kHz、16-bit、单声道。

#### Scenario: 按住说话采集

- **WHEN** 用户在云端 ASR 模式下开始一轮 utterance 并上传 PCM
- **THEN** `VoiceAsrWsClient` MUST 通过共享 `RecordConfig` 调用 `startStream`
- **AND** MUST NOT 保留独立的 inline 裸采集配置

#### Scenario: 与横屏采集一致

- **WHEN** 同一设备先后使用横屏对话与首页云端 ASR
- **THEN** 两处 PCM 采集的 `autoGain` 与 Android 音源设置 MUST 一致（均来自共享模块）
---
---

### Requirement: VoiceAsrWsClient MUST accumulate silence-segment finals within one utterance

Within a single client utterance (`beginUtterance` until `endUtterance` / `cancelUtterance`), the cloud MAY emit multiple `asr_final` frames due to silence VAD (segment lock). `VoiceAsrWsClient` MUST treat each pre-commit `asr_final` as a committed segment append, MUST expose `committed + current partial` via `onPartial`, and MUST NOT treat the first `asr_final` as end-of-utterance. Whole-utterance completion MUST wait until after the client sends `commit` (then final / `asr_no_result` / timeout). Feature code and future realtime-translation reuse MUST NOT implement a parallel “first final wins” path. 单次 utterance 内云端 MAY 因静音多次 `asr_final`；`VoiceAsrWsClient` **必须**句段累积并通过 `onPartial` 上送全文；**不得**将首次 `asr_final` 视为整轮结束；整轮收束 **必须**在 client `commit` 之后。

#### Scenario: Pause then continue speech

- **WHEN** 用户按住云端 ASR 说话产生第一段后静音触发 `asr_final`，再继续说话产生第二段 partial
- **THEN** `onPartial` MUST 呈现已锁定第一段与第二段草稿的拼接全文，MUST NOT 仅显示第二段覆盖第一段

#### Scenario: Release after multi-segment

- **WHEN** 上述多段后用户松手触发 `endUtterance`（`commit`）
- **THEN** 返回文本 MUST 包含各段累积结果（语义上覆盖停顿前后所说内容），MUST NOT 仅等于第一次中途 `asr_final`

#### Scenario: Cancel discards accumulation

- **WHEN** 用户取消本次 utterance
- **THEN** 客户端 MUST 丢弃本轮累积且 MUST NOT 将中途段 final 当作有效提交文本
---
---
---
---
---
---
---

<!-- migrated-from: voice-chat-asr-open-clock -->

### Requirement: 首字等待时钟 MUST 在流式 ASR 建连成功时重置

For `/voice/chat/ws` stream mode, the server-side timer used to decide “no first STT callback since listen/ASR armed” (`wsInitialNoASRGap`) MUST be anchored to stream ASR session open success (or an equivalent first-effective-audio arming instant), and MUST NOT continue using a stale session-`start` timestamp that predates ASR connection when judging that timeout. After resetting, the server MUST still allow the configured gap for the first STT callback before interrupt-committing an empty fragment. 在 `/voice/chat/ws` 流式模式下，用于判定「尚无首个 STT 回调」的超时（`wsInitialNoASRGap`）MUST 以流式 ASR 会话建连成功（或等价的首个有效音武装时刻）为锚点，MUST NOT 在 ASR 尚未建连或刚建连时继续用早于建连的会话 `start` 时刻做该超时判定。重置后，服务端仍 MUST 按配置的间隙等待首个 STT，再对空片段做 interrupt commit。

#### Scenario: 久静后出声不立即空 commit

- **WHEN** 会话 `start` 后长时间无有效音（ASR 未建连），随后出现有效音并成功建立流式 ASR
- **THEN** 服务端 MUST 重置首字等待时钟
- **AND** MUST NOT 在建连当下仅因 `start` 已超过 `wsInitialNoASRGap` 而立即 interrupt 空 commit

#### Scenario: 建连后仍无字才超时

- **WHEN** 流式 ASR 已建连且在重置后的 `wsInitialNoASRGap` 内仍无首个有效 STT 回调
- **THEN** 服务端 MUST 按既有策略 interrupt commit（允许空结果与 `asr_no_result`）
- **AND** 该超时起算 MUST 不早于本次 ASR 建连（或锚点重置）时刻
---
---
---
---
---
---
---
---
---

<!-- migrated-from: voice-chat-ws -->

### Requirement: App MUST 实现 `/voice/chat/ws` 客户端（仅 PCM 上行）

The Flutter app MUST implement a dedicated `/voice/chat/ws` client that connects without JWT auth, sends JSON `start` with `deviceNo` and PCM parameters matching the existing hardware/ASR configuration (`mode=stream`, 16 kHz, 16-bit, mono unless server contract changes), and streams user speech as PCM s16le binary frames on both Android and iOS. The client MAY send `commit` and `end`. For this change, the client MUST NOT use `type=text` as the dialogue turn uplink. 客户端 MUST 实现专用 `/voice/chat/ws` 客户端：无 JWT 鉴权；`start` 含 `deviceNo` 与现网硬件/ASR 一致的 PCM 参数；**Android 与 iOS** 均以二进制帧上送用户语音 PCM s16le；MAY 发送 `commit`/`end`。本变更范围内客户端 MUST NOT 以 `type=text` 作为对话话轮上行。

#### Scenario: start 与 PCM 上行（双端）

- **WHEN** 用户在 Android 或 iOS 上开始一轮语音对话上送
- **THEN** MUST 先发送合法 `start`（含 `deviceNo` 与 `mode=stream`）
- **AND** MUST 以二进制帧上送 PCM
- **AND** MUST NOT 依赖 `type=text` 完成本轮用户话轮

#### Scenario: 本期无 text 上行

- **WHEN** 实现本变更的 App chat WS 客户端
- **THEN** MUST NOT 将 `type=text` 作为交付范围内的对话上送路径

### Requirement: 客户端 MUST 解析思考、答案与流式音频帧

The client MUST parse server JSON frames including at least `asr_partial`, `asr_final`, `thinking_delta`, `answer`, `audio_chunk`, `audio_end`, `interrupt_commit`, `exit`, and `error`. Thinking subtitle text MUST come from `thinking_delta` (or documented equivalent server thinking frames) and MUST NOT be fabricated locally. Final reply text MUST be taken from `answer` when present. TTS playback MUST consume `audio_chunk` / `audio_end` as today on hardware. Unknown types MUST be ignored without disconnecting. 客户端 MUST 解析至少含 `asr_partial`、`asr_final`、`thinking_delta`、`answer`、`audio_chunk`、`audio_end`、`interrupt_commit`、`exit`、`error` 的服务端 JSON 帧。思考字幕 MUST 来自 `thinking_delta`（或已文档化的等价思考帧），MUST NOT 本地编造。最终回复文案在存在 `answer` 时 MUST 取自该帧。TTS 播放 MUST 消费 `audio_chunk`/`audio_end`。未知 type MUST 忽略且不得因此断连。

#### Scenario: 思考来自服务端

- **WHEN** 服务端下发一条或多条 `thinking_delta`
- **THEN** 客户端 MUST 将 delta 累积/展示为思考文案
- **AND** MUST NOT 用本地模板替换为虚假思考

#### Scenario: 答案与 TTS

- **WHEN** 服务端下发 `answer` 随后 `audio_chunk`/`audio_end`
- **THEN** 客户端 MUST 可展示 `answer.text`（或约定字段）
- **AND** MUST 播放流式音频

#### Scenario: 旧帧兼容

- **WHEN** 服务端尚未下发 `thinking_delta`/`answer`（仅 ASR+TTS）
- **THEN** 客户端 MUST 仍能完成音频播放
- **AND** MUST NOT 因缺少思考帧而失败整轮

### Requirement: PCM 与转写配置 MUST 对齐现网

Sample rate, bit depth, channels, and stream mode for `/voice/chat/ws` MUST align with the existing voice ASR / hardware chat configuration used by the product unless an explicit server contract change says otherwise. Speech-to-text for App landscape dialogue MUST be performed by the server (Baidu STT via chat WS) in this change; on-device STT for dialogue uplink is out of scope. `/voice/chat/ws` 的采样率、位深、声道与 stream 模式 MUST 与现网语音 ASR/硬件对话配置一致，除非服务端契约明确变更。本变更中 App 横屏对话的语音转写 MUST 由服务端（经 chat WS 的 Baidu STT）完成；对话上行的端侧 STT 不在范围。

#### Scenario: 16k 单声道

- **WHEN** 客户端发送 `start`
- **THEN** 默认音频参数 MUST 为 16 kHz、16-bit、单声道、`mode=stream`（或与当时现网 ASR 客户端常量一致）

### Requirement: chat WS 上送 MUST 使用 App 共享 PCM 采集配置

The `/voice/chat/ws` client MUST use the app-wide shared PCM capture configuration from `app-voice-capture` for `AudioRecorder.startStream`. Uplink MUST remain continuous PCM without client-side frame dropping in this change. Client-side effective-speech detection MUST use the centralized `effectiveChunkAvgAbs` constant. `/voice/chat/ws` 客户端 MUST 使用 `app-voice-capture` 定义的 App 级共享 PCM 采集配置调用 `startStream`。本变更上送 MUST 保持连续 PCM，不得客户端掐帧。客户端有效音检测 MUST 使用集中定义的 `effectiveChunkAvgAbs` 常量。

#### Scenario: beginListen 使用共享配置

- **WHEN** `VoiceChatWsClient.beginListen` 成功启动 PCM 流
- **THEN** MUST 使用 `AppVoiceRecordConfig.pcm16kMono`
- **AND** MUST 在 `_sendPcm` 路径用集中阈值更新 `hasEffectiveSpeech`

#### Scenario: 协议不变

- **WHEN** 本变更部署后客户端上送 PCM
- **THEN** `start` JSON 参数 MUST 仍为 16 kHz / 16-bit / mono / stream
- **AND** MUST NOT 变更 WebSocket 帧协议或引入 text 上行
---
---
---
---
---
---
---
---
---

### Requirement: Chat WS start MUST carry orientation-appropriate outputModality

The `/voice/chat/ws` client MUST include `outputModality` on JSON `start` according to the active prediction voice mode: portrait go-record PTT MUST send `text`; landscape wake/listen dialogue MUST send `audio` (or an explicit value that selects server TTS). The client MUST refresh modality on the next `start` after orientation or mode switches (via `end` then `start` when a session was already started). 客户端 `start` MUST 按模式携带 `outputModality`（竖屏 text / 横屏 audio），模式切换后 MUST 在下一轮 `start` 更新。

#### Scenario: Portrait PTT start is text

- **WHEN** 竖屏「去记录」PTT 发送 `start`
- **THEN** JSON MUST 含 `outputModality`=`text`

#### Scenario: Landscape start is audio

- **WHEN** 横屏唤醒或点麦芯对话发送 `start`
- **THEN** JSON MUST 含 `outputModality`=`audio`（或等价默认 audio）

### Requirement: Text output modality MUST seal the turn without waiting for audio_end

When the active session `outputModality` is `text`, the client MUST treat a successful `answer` frame (honoring `finish_talk` when present) as sufficient to complete the turn-completion signal for UI controllers, and MUST NOT hang waiting for `audio_chunk` / `audio_end`. When `outputModality` is `audio`, the client MUST continue to consume TTS frames and seal after playback (or empty audio) per existing landscape TTS turn-seal behavior. `outputModality=text` 时 MUST 以 `answer` 收口，MUST NOT 死等 `audio_end`；audio 模式 MUST 仍按既有 TTS 收口。

#### Scenario: Text mode seals on answer

- **WHEN** 当前会话为 text 输出且服务端下发 `answer` 且无 `audio_*`
- **THEN** 客户端 MUST 发出话轮结束信号供编排层继续
- **AND** MUST NOT 无限等待 `audio_end`

#### Scenario: Audio mode still plays TTS

- **WHEN** 当前会话为 audio 输出且服务端下发 `audio_chunk`/`audio_end`
- **THEN** 客户端 MUST 播放流式音频并按既有规则 seal

### Requirement: Chat WS MUST honor hold uplink protection against server mic-stop frames

The `/voice/chat/ws` client MUST support an explicit hold-uplink protection latch (name implementation-defined) that portrait PTT sets while the finger hold is active. When that latch is enabled, handling of server `interrupt_commit` and `asr_no_result` MUST still notify listeners as today where applicable, but MUST NOT call mic-stop (`_stopMicOnly` or equivalent). When the latch is disabled (landscape dialogue and after portrait release/teardown), existing behavior MUST remain: `interrupt_commit` and `asr_no_result` MAY stop the mic as they do today. `/voice/chat/ws` 客户端 MUST 提供 hold 上行保护门闩；门闩开启时 `interrupt_commit` / `asr_no_result` MUST NOT 停麦；门闩关闭时横屏既有停麦行为 MUST 保持。

#### Scenario: Protected interrupt_commit keeps recording

- **WHEN** hold 上行保护门闩为开启
- **AND** 收到 `interrupt_commit`
- **THEN** 客户端 MUST NOT 停止麦克风采集
- **AND** MUST 仍向编排层投递 interrupt 事件（供忽略业务收口）

#### Scenario: Protected asr_no_result keeps recording

- **WHEN** hold 上行保护门闩为开启
- **AND** 收到 `asr_no_result`
- **THEN** 客户端 MUST NOT 停止麦克风采集
- **AND** MUST 仍向编排层投递对应结束/空结果事件（编排层按住期间 MUST NOT 误导性改写为已失败收口 UI）

#### Scenario: Landscape unprotected path unchanged

- **WHEN** hold 上行保护门闩为关闭（横屏对话）
- **AND** 收到 `interrupt_commit`
- **THEN** 客户端 MUST 按既有横屏行为停止麦克风（或等价停麦）

<!-- migrated-from: voice-chat-ws-round-lifecycle -->

### Requirement: 客户端 MUST 解析并暴露 finish_talk

The `/voice/chat/ws` client MUST parse the boolean `finish_talk` field from server `answer` and/or `audio_end` frames (when present) and MUST expose it on the turn-completion signal consumed by UI controllers (e.g. `VoiceChatTurnEnded` or an equivalent typed event). Missing `finish_talk` MUST be treated as a documented default that ends the dialogue segment (return-to-wake path), not as silent ignore. `/voice/chat/ws` 客户端 MUST 解析服务端 `answer` 与/或 `audio_end` 帧中的布尔字段 `finish_talk`（若存在），并 MUST 在 UI 控制器消费的话轮结束信号上暴露该值。缺失 `finish_talk` 时 MUST 按已文档化的缺省（结束本段对话、走回唤醒路径）处理，MUST NOT 静默忽略导致无限假听。

#### Scenario: audio_end 携带 finish_talk

- **WHEN** 服务端下发 `audio_end` 且含 `finish_talk`
- **THEN** 客户端 MUST 在随后的话轮结束事件中带上该布尔值供编排层使用

#### Scenario: 缺省 finish_talk

- **WHEN** 成功答完路径未出现可解析的 `finish_talk`
- **THEN** 客户端 MUST 按「结束本段对话」缺省暴露（等价于需回唤醒），并可用 Debug 日志记录缺省

### Requirement: 下一音频窗前 MUST end 再 start

After a successful server commit/answer path that arms server-side `waitEndAfterCommit`, the client MUST send JSON `type=end` and then a new JSON `type=start` (with `deviceNo` and PCM meta) before streaming further user PCM on the same socket. The client MUST NOT assume an already-started session flag alone re-opens the audio window. 在服务端成功 commit/应答并武装 `waitEndAfterCommit` 之后，客户端在同一套接字上再次上送用户 PCM 之前 MUST 先发送 JSON `type=end`，再发送新的 JSON `type=start`（含 `deviceNo` 与 PCM 元数据）。客户端 MUST NOT 仅凭「会话已 start」标志认定音频窗仍开放。

#### Scenario: 续听前重启音频轮次

- **WHEN** 本轮 TTS/答完后编排层需要继续聆听用户下一句
- **THEN** 客户端 MUST 在 `beginListen`（或等价开听）之前完成 `end`→`start`
- **AND** MUST 随后才上送 PCM

#### Scenario: 禁止跳过 end

- **WHEN** `_sessionStarted` 已为 true 且服务端可能仍在 `waitEndAfterCommit`
- **THEN** `ensureSessionStarted` / 开听路径 MUST NOT 因已 start 而跳过 `end`→`start` 清门闩

### Requirement: exit 帧 MUST 结束对话段

When the server sends `exit`, the client MUST stop uplink listening and MUST signal the landscape (or host) controller to end the dialogue segment (return to wake waiting), and MUST send `end` to clear server wait/session state when the socket remains open. 当服务端下发 `exit` 时，客户端 MUST 停止上行聆听，并 MUST 通知横屏（或宿主）控制器结束本段对话（回待唤醒）；若连接仍保持，MUST 发送 `end` 以清除服务端等待/会话态。

#### Scenario: 收到 exit

- **WHEN** 解析到 `type=exit`
- **THEN** MUST 停止本轮麦克风上送
- **AND** MUST 触发结束对话段 / 回唤醒编排
- **AND** 连接仍开时 MUST 发送 `type=end`

### Requirement: 客户端主动结束本段 MUST 发送 end

Whenever the App ends a dialogue segment on its own initiative while the `/voice/chat/ws` socket remains open—including the landscape 5-second no-effective-speech idle exit that plays the leave prompt and returns to wake—the client MUST send JSON `type=end` (e.g. via `endSession`) after stopping the mic and MUST clear the local session-started flag. Stopping the mic alone MUST NOT be treated as sufficient to close the server audio/session window. 凡 App 在 `/voice/chat/ws` 连接仍保持时主动结束本段对话——包括横屏 5 秒无有效音 idle 退下（播退下音并回待唤醒）——客户端在停麦之后 MUST 发送 JSON `type=end`（例如经 `endSession`），并 MUST 清除本地「会话已 start」标志。仅停麦 MUST NOT 视为已关闭服务端音频/会话窗。

#### Scenario: 5s idle 退下发 end

- **WHEN** 开听后 5 秒内无有效音触发 idle 退下路径
- **THEN** 客户端 MUST 停止上行麦克风
- **AND** MUST 在回唤醒前向服务端发送 `type=end`（连接仍开时）
- **AND** MUST NOT 仅 `ensureMicStopped` 而不发 `end`

#### Scenario: finish_talk 结束本段亦发 end

- **WHEN** 编排层因 `finish_talk=true`（或缺省结束本段）回唤醒且连接仍开
- **THEN** 客户端 MUST 发送 `type=end` 再恢复唤醒监听
---
---
---
---
---
---
---
---
---

<!-- migrated-from: voice-level-bars-atom -->

### Requirement: VoiceLevelBars SHALL be a reusable accent-driven energy meter

The client MUST provide a shared voice level bars widget that renders a multi-bar energy meter from a normalized level in `[0,1]`. Callers MUST be able to supply an accent color for active bars and a cancelled visual state. The widget MUST NOT hard-depend on Home-only theme roles as its only accent source. 客户端 **必须** 提供可复用的语音能量柱组件；**必须** 支持传入 accent 与取消态；**不得** 仅能使用首页 primary 作为唯一着色来源。

#### Scenario: Accent bars at mid level

- **WHEN** 调用方传入 `level≈0.5` 与非空 accent 且 `cancelled=false`
- **THEN** 组件 MUST 以 accent 系颜色绘制多柱，高度随 level 与柱系数变化

#### Scenario: Cancelled state

- **WHEN** `cancelled=true`
- **THEN** 组件 MUST 使用错误/取消语义色系（非普通 accent 高亮）绘制柱条
---
---
---
---
---
---
---
