# platform-release

## Purpose

Android/iOS/Web 发布流水线、隐私门闸、版本检查、冷启动品牌与商店元数据。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: android-apk-cached-install -->

### Requirement: Version-update UX MUST NOT use cached APK install

The client MUST NOT use the version-check `download_url` / `androidApkUrl` as an in-app APK download source for the user-facing update flow. Android update confirmation MUST follow `android-official-site-update` (open the official site) instead of caching an APK under `apk_updates/` and installing via FileProvider. 面向用户的更新流程 MUST NOT 再用版本接口下载 URL 做应用内 APK 缓存安装；MUST 走官网外链。

#### Scenario: Update prompt does not start APK cache download

- **WHEN** 用户在 Android 确认更新
- **THEN** 客户端 MUST NOT 将 APK 下载到 `apk_updates/`（或等价缓存）并调起安装器

<!-- migrated-from: android-china-push -->

### Requirement: Android push token SHALL be obtained via china_push only
On Android, the client SHALL initialize the `china_push` package to obtain a push registration id and manufacturer, and MUST NOT use the removed in-repo HMS/MiPush MethodChannel stack for token acquisition. 安卓推送 token **必须** 仅经 `china_push` 获取，**不得** 再使用已拆除的自研 HMS/Mi 栈。

#### Scenario: Successful init yields token path
- **WHEN** 已登录用户在已配置对应厂商密钥的 Android 设备上触发全局推送注册
- **THEN** 客户端 MUST 经 `china_push` 取得 regId，并在可映射为服务端支持 channel 时调用 `POST /app/api/push/register`

#### Scenario: Init or token failure is acceptable
- **WHEN** `china_push` 初始化失败或无法取得 regId（含未配置厂商密钥）
- **THEN** 客户端 MUST NOT 因此崩溃；MUST 跳过或失败本次注册并记录调试日志；本版该设备可不收离线推送

### Requirement: Client SHALL map china_push manufacturer to apns-hms-mipush channels only
For Android registration, the client SHALL map manufacturer to `hms` or `mipush` when applicable for the current Go senders, and MUST NOT register unknown manufacturers against unsupported channels in phase one. 一期 Android 注册 channel **必须** 仅为服务端已支持的 `hms` 或 `mipush`（iOS 仍为 `apns`）。

#### Scenario: Huawei maps to hms
- **WHEN** china_push 报告的厂商为华为系（如 HMS）且取得 regId
- **THEN** register 请求的 `channel` MUST 为 `hms`

#### Scenario: Xiaomi maps to mipush
- **WHEN** china_push 报告的厂商为小米系（如 MI）且取得 regId
- **THEN** register 请求的 `channel` MUST 为 `mipush`

#### Scenario: Unsupported manufacturer skipped
- **WHEN** 厂商无法映射到 `hms` 或 `mipush`
- **THEN** 客户端 MUST NOT 调用 register（或等价跳过），并接受该设备本版无推送
---
---
---
---
---
---
---
---
---

<!-- migrated-from: android-native-privacy-gate -->

### Requirement: Android 未同意时 LAUNCHER 必须为原生门闩且不起 FlutterEngine

On Android, when privacy policy consent is not yet persisted, the LAUNCHER entry MUST present a native privacy consent UI and MUST NOT create or attach a `FlutterEngine` (or otherwise start the Flutter Dart isolate for the main app) until the user accepts. 在 Android 上，当本地尚未持久化隐私政策同意时，LAUNCHER 入口必须展示原生隐私同意界面，且在用户同意之前**不得**创建或附着 `FlutterEngine`（或其它方式启动主应用 Dart isolate）。

#### Scenario: 首次安装冷启动见原生门闩

- **WHEN** 本地尚未记录隐私政策同意，且用户从桌面图标冷启动 Android App
- **THEN** 系统必须展示原生隐私门闩 UI，且此时进程内**不得**已启动主业务用的 `FlutterEngine`

#### Scenario: 已同意直达 Flutter 主界面

- **WHEN** 本地已持久化隐私政策同意，且用户从桌面图标冷启动 Android App
- **THEN** 系统必须进入现有 Flutter `MainActivity` 路径，且**不得**再强制展示原生门闩

### Requirement: 同意前不得调用敏感权限申请与机审敏感采集接口路径

Until privacy policy consent is accepted on Android, the client MUST NOT request runtime privacy-sensitive permissions (e.g. camera, microphone, notifications, photos/storage) and MUST NOT run the Flutter plugin / push-init paths that historically precede the Flutter privacy gate and trigger lab-flagged APIs such as sensor-list enumeration. 在 Android 用户同意隐私政策之前，客户端**不得**申请运行时隐私敏感权限（如相机、麦克风、通知、相册/存储等），且**不得**跑会在 Flutter 门闩之前触发机审敏感接口（例如传感器列表枚举）的 Flutter 插件注册 / 推送 init 等路径（以实现上「同意前不起 FlutterEngine、不主动 init 推送」为默认手段）。

#### Scenario: 同意前无系统权限申请框

- **WHEN** 用户停留在原生隐私门闩且尚未点击同意
- **THEN** 系统**不得**弹出相机 / 麦克风 / 通知 / 存储等运行时权限系统申请框

#### Scenario: 同意前不起主 Flutter 引擎

- **WHEN** 用户尚未同意且仅看到原生门闩
- **THEN** 系统**不得**为进入主业务而创建 `FlutterEngine`（从而避免同意前全量插件注册）

### Requirement: 原生门闩 UI 与退出语义

The native gate MUST show readable privacy policy content with fixed actions to decline-and-exit or accept-and-continue; decline and system back MUST exit without persisting consent. 原生门闩必须展示可阅读的隐私政策内容，并提供固定操作「不同意并退出」与「同意并继续」；不同意与系统返回必须退出应用且**不得**写入同意。

#### Scenario: 底栏双按钮

- **WHEN** 用户看到原生隐私门闩
- **THEN** 界面必须提供「不同意并退出」与「同意并继续」，且上半为可滚动的隐私政策内容（本地 asset 或等价，同意前不得依赖业务冷启动联网）

#### Scenario: 不同意退出

- **WHEN** 用户点击「不同意并退出」
- **THEN** 系统必须结束进程（或等价退出），且本地同意标志仍为未同意

#### Scenario: 返回键等同不同意

- **WHEN** 用户在原生门闩按下系统返回键
- **THEN** 系统必须按不同意处理：退出且**不得**写入同意

### Requirement: 同意必须与 Flutter 同意键互通

Accepting the native gate MUST persist consent in the same SharedPreferences logical store used by Flutter `PrivacyPolicyConsentStore` (`privacy_policy_consent_v1`), so subsequent Flutter cold starts skip the Flutter full-screen gate. 用户在原生门闩点击「同意并继续」后，系统必须将同意写入与 Flutter `PrivacyPolicyConsentStore` 相同的 SharedPreferences 逻辑存储（键 `privacy_policy_consent_v1`，含 Android 侧必要前缀对齐），使后续 Flutter 冷启动跳过 Flutter 全屏门闩。

#### Scenario: 原生同意后 Flutter 不再全屏门闩

- **WHEN** 用户已在原生门闩同意并成功写入本地，随后进入 Flutter 主流程
- **THEN** Flutter 侧必须读到已同意，且**不得**再展示首启全屏隐私门闩

#### Scenario: 历史 Flutter 同意对原生生效

- **WHEN** 用户曾仅通过 Flutter 门闩写入同意，并再次从桌面冷启动
- **THEN** 原生 LAUNCHER 必须识别已同意并直达 `MainActivity`，**不得**再次强制原生门闩

<!-- migrated-from: android-official-site-update -->

### Requirement: Android update confirm MUST open the official site in an external browser

When the user confirms an Android in-app update prompt (including forced update), the client MUST open the official site URL `https://www.pangbao.cuplay.top/` (or the single documented constant equivalent) using the system browser / external application launch mode. The client MUST NOT download an APK in-app and MUST NOT initiate PackageInstaller / FileProvider APK install as part of this update confirmation. 用户确认 Android 更新时，客户端 MUST 用系统浏览器打开官网 `https://www.pangbao.cuplay.top/`；MUST NOT 应用内下载 APK，MUST NOT 调起安装未知应用装包流程。

#### Scenario: Tap 去更新 opens official site

- **WHEN** 用户在 Android 更新弹窗点击「去更新」（或等价确认文案）
- **THEN** 客户端 MUST 以外部应用方式打开 `https://www.pangbao.cuplay.top/`
- **AND** MUST NOT 开始应用内 APK 下载

#### Scenario: Force update still opens site only

- **WHEN** 更新为强制更新且用户确认前往更新
- **THEN** 客户端 MUST 仍仅打开官网
- **AND** MUST NOT 因强制更新而恢复应用内装包

### Requirement: Android release MUST NOT declare REQUEST_INSTALL_PACKAGES for updates

The Android application Manifest used for store release MUST NOT declare `android.permission.REQUEST_INSTALL_PACKAGES` for the purpose of in-app updates. Any installer MethodChannel / APK cache install path tied to version updates MUST be removed or permanently disabled so it cannot be invoked from the update UI. 上架用 Manifest MUST NOT 为应用内更新声明 `REQUEST_INSTALL_PACKAGES`；更新相关安装通道 MUST 拆除或永久不可从更新 UI 调用。

#### Scenario: Manifest has no install-packages permission

- **WHEN** 审查正式包 AndroidManifest
- **THEN** MUST NOT 出现为更新保留的 `REQUEST_INSTALL_PACKAGES` 声明

<!-- migrated-from: app-store-connect-privacy-labels -->

### Requirement: App Privacy 申报 MUST 与代码及政策一致

App Store Connect App Privacy questionnaire answers MUST align with `privacy-policy.html` and actual data flows documented in this change.

ASC App Privacy 问卷 MUST 按下列对照申报；与政策或代码不符时 MUST 先更新政策再申报。

#### Scenario: 联系信息 — 用户 ID

- **WHEN** 填写「Contact Info」类数据
- **THEN** MUST 申报收集用户 ID（微信 OpenID、Apple sub、社区昵称等标识）
- **AND** 用途 MUST 包含 App Functionality

#### Scenario: 用户内容 — UGC 与私信

- **WHEN** 填写「User Content」类数据
- **THEN** MUST 申报帖子、评论、图片/视频、私信内容
- **AND** 用途 MUST 包含 App Functionality
- **AND** MUST NOT 申报用于 Tracking（无 IDFA）

#### Scenario: 照片或视频 — UGC 媒体

- **WHEN** 填写「Photos or Videos」
- **THEN** MUST 申报用户上传的社区图片/视频
- **AND** 链接至 OSS/CDN 存储披露

#### Scenario: 精确定位 — UCG 距离展示（可选）

- **WHEN** 问卷询问 Location（Precise Location）
- **THEN** MUST 申报在用户授权时收集精确位置
- **AND** 用途 MUST 为 App Functionality（展示 UCG 动态距离）
- **AND** MUST 标注为可选（用户可拒绝且仍可使用 UGC）
- **AND** MUST NOT 用于 Tracking

#### Scenario: 不申报项 — 通讯录

- **WHEN** 问卷询问 Contacts
- **THEN** MUST 选择不收集（应用无通讯录权限）

#### Scenario: 不申报项 — 追踪

- **WHEN** 问卷询问「Data Used to Track You」
- **THEN** MUST 选择否（当前无 IDFA、无第三方广告/追踪 SDK）

#### Scenario: 第三方 AI 数据处理

- **WHEN** 问卷询问数据是否共享给第三方
- **THEN** MUST 按隐私政策披露 DashScope 润笔与 Green 审核（App Functionality / 内容安全）
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: app-store-metadata-checklist -->

### Requirement: App Store Connect 截图 MUST 含原生 iOS 状态栏

App Store listing screenshots MUST be captured from real iOS devices or Simulator with the native iOS status bar visible, per Apple Guideline 2.3.10.

提审前 MUST 按清单核对：所有 iPhone 截图来自真机或 Simulator，且可见原生 iOS 状态栏（时间、信号、电量等）；不得使用纯 App 内容裁剪图或 Android/Web 素材。

#### Scenario: 提审前截图自检

- **WHEN** 运营人员准备 v1.0.2 App Store 截图
- **THEN** 每张截图 MUST 包含顶部原生 iOS 状态栏
- **AND** MUST NOT 使用无状态栏的 marketing 纯界面图

#### Scenario: 多设备尺寸

- **WHEN** ASC 要求 6.7"、6.5"、5.5" 等尺寸截图
- **THEN** 每个尺寸 MUST 独立截取，且均含原生状态栏

### Requirement: 提审清单 MUST 覆盖权限、隐私 URL 与 build 选择

A release checklist MUST document manual ASC steps: privacy policy URL, App Privacy labels cross-check, permission strings verification, and build selection before Submit for Review.

`docs/` 或变更 tasks 中 MUST 提供可勾选的提审清单，涵盖：隐私政策 URL 可访问、App Privacy 与政策一致、`.ipa` 权限字符串已验证、已选正确 build。

#### Scenario: 提审前清单执行

- **WHEN** 提交 App Store 审核前
- **THEN** 负责人 MUST 完成清单全部必选项
- **AND** 清单 MUST 包含 Guideline 2.3.10 截图项与 5.1.1 权限文案项

### Requirement: 提审清单 MUST 包含 App Store 语言标签自检

The release checklist MUST include verification that the App Store product page language field reflects Simplified Chinese after the localized build is processed.

`docs/github-ios-ipa.md` 或 `docs/ios-github-actions-checklist.md` 中的 App Store 提审/发布核对清单 MUST 增补必检项：上传声明 `zh-Hans` 的新 build 并经 ASC 处理完成后，确认 App Store 商品页「信息 → 语言」为中文（简体中文），不得仍为仅「英语」。

#### Scenario: 提审前语言标签核对

- **WHEN** 运营人员准备基于新 IPA 提交 App Store 审核
- **THEN** 清单 MUST 包含「确认商品页语言为中文」勾选项
- **AND** 核对 MUST 在 ASC build 处理完成之后进行（非上传瞬间）

#### Scenario: 文档说明语言字段来源

- **WHEN** 维护人员阅读 iOS 发布文档
- **THEN** 文档 MUST 说明 App Store「语言」来自 IPA bundle 本地化声明，而非仅 App Store Connect 商品描述语言
- **AND** MUST 指向 `prepare_ios_project.sh` 的 `zh-Hans` 注入为修复手段
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: app-versioning -->

### Requirement: 版本检测结果提示

The system SHALL compare the running build to a supplied version descriptor (mock in M1) and SHALL surface an update prompt when newer is indicated. 系统必须将当前运行版本与后端或配置提供的版本描述（M1 可为 Mock）比较，当指示存在更高版本时，必须向用户展示更新提示。

#### Scenario: 发现新版本

- **WHEN** 版本检查表明远端版本高于当前构建
- **THEN** 系统必须展示用户可见的更新提示

### Requirement: iOS 经 App Store 更新

The system SHALL on iOS guide users to the App Store listing and SHALL open the App Store URL on acceptance. 在 iOS 上，当按产品规则需要或建议更新时，系统必须引导用户前往 App Store 中本应用的页面，且用户确认后必须打开 App Store URL。

#### Scenario: 用户在 iOS 确认前往商店

- **WHEN** 用户在 iOS 上从更新提示确认前往 App Store
- **THEN** 系统必须打开 **胖宝** 在 App Store 的商品页

### Requirement: Android 应用内下载并安装

The system SHALL on Android guide users to install the latest build from the official website and SHALL open `https://www.pangbao.cuplay.top/` in an external browser when the user confirms the update prompt. The system MUST NOT download the update package in-app and MUST NOT initiate OS APK install via FileProvider / PackageInstaller as part of the version-update UX. 在 Android 上，当按产品规则提供更新时，系统 MUST 引导用户前往官网安装最新版，用户确认后 MUST 用系统浏览器打开官网；MUST NOT 应用内下载安装包，MUST NOT 经 FileProvider/系统安装器装包。

#### Scenario: 用户在 Android 确认去更新

- **WHEN** 用户接受 Android 更新提示
- **THEN** 系统 MUST 打开官网 `https://www.pangbao.cuplay.top/`
- **AND** MUST NOT 触发应用内 APK 下载或安装流程

### Requirement: Web 刷新引导

The system SHALL on Web prompt refresh or re-entry when a newer deployment is detected and SHALL NOT attempt APK installation. 在 Web 上，当检测到较新的部署或版本令牌时，系统不得尝试安装 APK；必须提示用户刷新页面或重新进入应用。

#### Scenario: Web 端提示新版本

- **WHEN** Web 客户端检测到已部署的较新版本
- **THEN** 系统必须展示刷新或重新加载应用壳的说明或控件

---
---
---
---
---
---
---

### Requirement: 设置中心展示当前版本

The settings screen SHALL display the running application version and SHALL provide a manual "check for update" entry visible to both guest and signed-in users. 设置中心（`/settings`）MUST 提供「检查更新」入口，并在该入口的副标题或等价位置展示当前运行版本（`package_info` 的 `version` 字段）；该入口 MUST 对游客与已登录用户均可见，且 MUST NOT 要求登录。

#### Scenario: 进入设置页看到版本

- **WHEN** 用户打开设置中心且 `readPackageVersion` 已成功
- **THEN** 「检查更新」入口 MUST 展示当前版本号（如 `2.0.3`）

### Requirement: 设置中心手动检查更新

The system SHALL on user tap of the settings "check for update" entry invoke the existing version check API with the current version and SHALL reuse the existing update prompt flow when an update is indicated. 用户点击「检查更新」时，系统 MUST 以当前版本调用既有 `GET /device/app/api/version/check`（或等价 `VersionRepository.checkForUpdate`）；当接口表明需更新时，MUST 复用既有 `maybeShowVersionPrompt` 流程（含 iOS App Store、**Android 官网引导**、Web 刷新引导）。

#### Scenario: 手动检查发现新版本

- **WHEN** 用户在设置中心点击「检查更新」且接口返回 `needUpdate=true`（或等价语义）
- **THEN** 系统 MUST 展示与主页被动检查相同的更新提示 UI

#### Scenario: 手动检查已是最新

- **WHEN** 用户在设置中心点击「检查更新」且接口成功返回无需更新（`needUpdate=false` 或等价语义）
- **THEN** 系统 MUST 向用户展示「已是最新版本」类轻提示（如 `AppToast`），且 MUST NOT 展示更新弹窗

#### Scenario: 手动检查进行中防重复

- **WHEN** 版本检查请求尚未完成
- **THEN** 系统 MUST 防止重复发起检查，并 MUST 展示进行中的 loading 反馈

#### Scenario: 手动检查失败

- **WHEN** 用户在设置中心点击「检查更新」且版本检查请求失败（网络错误或 API 业务/HTTP 错误）
- **THEN** 系统 MUST 展示「检查失败，请稍后重试」类轻提示，且 MUST NOT 展示「已是最新版本」

### Requirement: 主壳挂载后自动版本检查 MUST 含游客且排在 notify 之后

After `UcgHomeShell` mounts on `/home`, the client SHALL run the automatic version check (and show `maybeShowVersionPrompt` when an update is indicated) for **both guest and signed-in users**. This automatic check MUST run only as the second step of the home-shell dialog bootstrap (after notify handling completes, including awaiting any notify dialog dismiss). The client MUST NOT run this automatic check on app resume or when the user signs in while the shell is already mounted. The settings-screen manual「检查更新」entry MUST remain available to guests and signed-in users unchanged. 主壳挂载后自动版本检查 **必须** 对游客与已登录用户均执行；**必须** 作为启动编排第二步（notify 完成之后）；resume 与登录中途 **不得** 自动弹；设置手动检查 **必须** 保留。

#### Scenario: 游客冷启发现新版本

- **WHEN** 未登录用户进入 `/home`，notify 未展示弹窗（或已关闭），且 version/check 表明需要更新
- **THEN** 客户端 MUST 展示与已登录用户相同的更新提示 UI

#### Scenario: notify 关闭前不弹 version

- **WHEN** notify 可关闭公告弹窗仍在展示中
- **THEN** 客户端 MUST NOT 同时展示版本更新弹窗

#### Scenario: 登录中途不自动 version

- **WHEN** 主壳已挂载期间用户登录成功
- **THEN** 客户端 MUST NOT 因此自动发起版本弹窗（用户仍可在设置中手动检查）

#### Scenario: resume 不自动 version

- **WHEN** 应用 resume 且主壳仍挂载
- **THEN** 客户端 MUST NOT 仅因 resume 自动展示版本更新弹窗
---
---
---
---
---
---
---
---
---

<!-- migrated-from: cold-start-splash -->

### Requirement: 原生启动窗口不得长时间纯白

The system SHALL use a branded native launch window background (color and/or logo) consistent with the app theme instead of a plain white screen until the first Flutter frame. 系统在 Flutter 首帧绘制前，原生启动窗口**不得**长时间呈现无品牌信息的纯白屏；必须使用与 App 主题一致的品牌色和/或 Logo（Android `LaunchTheme`、iOS LaunchScreen 等等价配置）。

#### Scenario: Android 冷启动

- **WHEN** 用户在 Android 上冷启动应用
- **THEN** 从点击图标到 Flutter 首帧之间，用户必须看到品牌色或 Logo 背景，而非默认纯白空窗

### Requirement: Flutter Splash 品牌连续

The system SHALL show a branded Flutter splash route that visually continues the native launch experience. Flutter `/splash` 路由必须使用与原生启动一致的视觉语言（背景色/Logo）；**不得**仅展示白底 Scaffold 加孤立转圈作为唯一品牌元素。

#### Scenario: 进入 Splash 路由

- **WHEN** 应用路由至 `/splash`
- **THEN** 页面必须展示品牌背景与可识别的应用标识（Logo 或应用名），转圈（若有）必须为次要元素

### Requirement: Splash 仅本地门禁后进入主页

The system MUST navigate to `/home` (or login when unauthenticated) after local-only bootstrap without awaiting remote version check, baby profile fetch, history remote sync, event catalog remote sync, or event logo precache/download. Splash 启动流程**必须**在仅完成本地恢复与磁盘 hydrate 后进入 `/home`（未登录则按既有路由进入登录）；**不得**在 Splash 内 `await` 远程版本检查（`version/check`）、`loadBaby`（`user/get`）、`homeHistory.refreshFromRemote`、`eventCatalog.refreshFromRemote` / `bootstrap` 的网络部分，或 `EventLogoStartupWarmup.precacheCatalog` 作为进入主页的前置条件。

#### Scenario: 已登录弱网冷启动

- **WHEN** 用户已登录且网络不可用或极慢
- **THEN** Splash 在本地 session 恢复及 catalog/history 磁盘 hydrate（若可读）完成后必须进入 `/home`，且不得因 history、event/options 或 logo 下载/预热超时而一直停留在 Splash

#### Scenario: 本地恢复项

- **WHEN** Splash 执行启动逻辑
- **THEN** 允许阻塞的仅为：会话 token restore、登录渠道 prefs、本地已缓存的主题/宝宝性别（若有）、`eventCatalog.loadFromDisk()`、`homeHistory.loadFromDisk()`（及 hydrate 后必要的 `initialLoadDone` 标记）；`deviceNo` 网络 refresh、history/catalog 远端同步与 logo 文件下载/预热必须移至 `/home` 展示之后

#### Scenario: 有磁盘缓存时首帧非空

- **WHEN** 用户已登录且磁盘存在有效 catalog 或 history 快照
- **THEN** Splash MUST 在 `go(/home)` 前完成对应 `loadFromDisk`，使进主页首帧可展示磁盘中的目录与历史列表

### Requirement: 主页后台补全网络状态

The system SHALL run version check, baby profile fetch, deviceNo remote refresh, history/catalog remote sync, and event logo file downloads after the home shell is shown without blocking the initial route transition. 系统必须在展示主页壳子之后执行版本检查、宝宝信息拉取、`deviceNo` 远端 refresh、历史与事件目录远端同步及事件 logo 文件下载；这些任务**不得**阻塞从 Splash 到 `/home` 的路由跳转。自动版本检查 MUST 由 `UcgHomeShell` 启动编排触发（对游客与已登录均适用），MUST 排在 notify banner 处理之后，MUST NOT 依赖喂养页 mount，且 MUST NOT 因 resume 或登录中途单独再跑一遍自动弹窗链。

#### Scenario: 进主页后版本提示

- **WHEN** 用户已进入 `/home`（含游客）且版本检查发现新版本，且 notify 启动步骤已结束（无弹窗或弹窗已关闭）
- **THEN** 系统必须按既有 `maybeShowVersionPrompt` 规则展示提示（非强制更新可延迟，但不得回到 Splash 阻塞）

#### Scenario: 进主页后 catalog 与 logo 补全

- **WHEN** 用户已进入 `/home` 且已登录
- **THEN** 系统 MUST 在后台触发 `event/options` 对比刷新与 logo 文件下载，且不得要求用户再次经过 Splash 等待

#### Scenario: 预测页着陆也可版本提示

- **WHEN** 用户冷启进入 `/home` 且停在智能预测页
- **THEN** 系统 MUST 仍可在 notify 步骤之后展示版本提示，不得要求用户先滑到喂养页

### Requirement: Android 12+ 原生启动窗口图标 MUST 与 Flutter 品牌连续
The native launch window on Android 12+ SHALL present a splash icon that visually continues into the Flutter cold-start branding overlay without jarring shape changes.

在 API 31 及以上，从点击应用图标到 Flutter 首帧之间，原生启动窗口除渐变背景外，若展示中心图标，该图标 MUST 与后续 Flutter 冷启动遮罩使用同源品牌资产且形状一致（圆形填满），不得因系统 SplashScreen API 默认裁剪而出现与 Flutter 圆形图标明显不一致的方形容器外观。

#### Scenario: Android 12+ 冷启动无图标形状跳变
- **WHEN** 用户在 Android 12 及以上设备冷启动应用并观察原生 Splash 至 Flutter 遮罩的过渡
- **THEN** 中心图标 MUST NOT 从圆角正方形突变为圆形（或反之）
- **AND** 渐变背景 MUST 保持品牌连续

#### Scenario: API 30 及以下行为不变
- **WHEN** 用户在 Android 11 及以下设备冷启动应用
- **THEN** 原生启动窗口 MUST 继续使用 `launch_background.xml` layer-list 展示渐变与居中图标
- **AND** MUST NOT 因本变更而退化或移除品牌展示
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: first-launch-privacy-consent -->

### Requirement: 未同意隐私政策不得进入业务冷启动联网

The client MUST NOT run cold-start networking that can expose personal information or network identifiers to the server until the user has accepted the privacy policy gate. 在用户完成首启隐私政策同意前，客户端**不得**执行会向服务端暴露个人信息或网络标识的冷启动联网（含游客事件目录拉取、iOS 网络探针、推送 token 注册、设备型号上报等）。

#### Scenario: 首次安装未同意时不拉事件目录

- **WHEN** 本地尚未记录隐私政策同意，且用户冷启动 App
- **THEN** 系统必须展示首启隐私门闩，且**不得**请求 `/device/history/api/event/options`（或等价事件目录接口）

#### Scenario: 首次安装未同意时不跑 iOS 探针

- **WHEN** 本地尚未记录隐私政策同意，且用户在 iOS 上冷启动 App
- **THEN** 系统**不得**发起 `IosNetworkPermissionProbe` 所使用的 `version/check`（或等价）请求

#### Scenario: 同意后恢复正常冷启动

- **WHEN** 用户在首启门闩点击「同意并继续」，且本地已写入同意
- **THEN** 系统必须继续既有冷启动与后续 sync（含在适用条件下的目录拉取等），行为与门闩引入前的已同意用户一致

### Requirement: 首启门闩展示可滚动隐私政策 WebView

The first-launch privacy gate MUST load `AppEnv.privacyPolicyUrl` in a scrollable WebView without an extra title/AppBar, and MUST show fixed bottom actions to accept or decline. 首启隐私门闩必须在可滚动 WebView 中加载 `AppEnv.privacyPolicyUrl`，**不得**再叠加独立标题栏/AppBar（网页自带标题即可）；必须提供固定底栏「不同意并退出」与「同意并继续」。

#### Scenario: 无额外标题

- **WHEN** 用户看到首启隐私门闩
- **THEN** 界面上半为隐私政策 Web 内容且可滚动，且**不得**出现与网页标题重复的原生「隐私政策」AppBar 标题

#### Scenario: 加载失败可重试且不得默认同意

- **WHEN** 隐私政策 URL 加载失败
- **THEN** 系统必须提示失败并允许重试，且**不得**将失败视为已同意，**不得**自动进入业务冷启动联网

### Requirement: 不同意必须退出应用

When the user declines the first-launch privacy gate, the client MUST exit the application and MUST NOT persist acceptance. 用户选择不同意时，客户端必须退出应用，且**不得**将同意状态写入本地。

#### Scenario: 点击不同意并退出

- **WHEN** 用户在首启门闩点击「不同意并退出」
- **THEN** 系统必须结束进程（或等价退出），且本地同意标志仍为未同意

#### Scenario: 系统返回键等同不同意

- **WHEN** 用户在首启门闩按下系统返回键（Android back 或等价）
- **THEN** 系统必须按不同意处理：退出应用且**不得**写入同意

### Requirement: 同意必须持久化

Accepting the first-launch privacy gate MUST persist consent locally so subsequent cold starts skip the gate. 用户点击「同意并继续」后，系统必须将同意持久化到本地；之后冷启动**不得**再展示该门闩（除非更换同意键/版本策略另有规定）。

#### Scenario: 再次冷启动跳过门闩

- **WHEN** 用户曾同意并成功写入本地，并再次冷启动 App
- **THEN** 系统**不得**再次展示首启隐私门闩，并按已同意路径启动

<!-- migrated-from: ios-adhoc-pgyer-distribution -->

### Requirement: ad-hoc 工作流必须自动上传 IPA 到蒲公英

The ad-hoc workflow MUST upload the exported IPA to Pgyer automatically after build succeeds.
当 `ad-hoc` 入口完成签名与 IPA 导出后，系统必须自动调用蒲公英上传接口，不得要求人工二次上传作为主路径。

#### Scenario: ad-hoc 构建成功后自动触发上传

- **WHEN** 用户触发 `ad-hoc` 工作流且 IPA 构建成功
- **THEN** 系统自动执行蒲公英上传步骤并记录上传请求结果

### Requirement: 蒲公英上传失败必须阻断工作流

Pgyer upload failure SHALL fail the ad-hoc workflow.
当蒲公英上传返回错误（鉴权失败、网络失败、接口失败或响应格式异常）时，工作流必须以失败状态结束，不得降级为仅告警。

#### Scenario: 蒲公英返回失败码

- **WHEN** 上传步骤收到非成功响应或命令退出码非零
- **THEN** 工作流立即标记失败并在日志输出可操作的错误信息

### Requirement: 上传成功后必须输出可分发结果

Successful Pgyer upload MUST produce distribution metadata for operators.
当上传成功时，系统必须输出最小可追溯分发信息（如版本标识、构建号、上传状态），用于快速校验分发结果；系统不得将“安装短链/二维码链接”作为必需输出。

#### Scenario: 上传成功并产生日志摘要

- **WHEN** 蒲公英接口返回成功结果
- **THEN** 工作流在日志或 summary 中输出可追溯的分发结果字段

### Requirement: 蒲公英凭据必须通过 Repository Secrets 配置

Pgyer credentials MUST be sourced from GitHub Repository Secrets and validated before upload.
系统必须通过 GitHub Repository Secrets 注入蒲公英凭据，不得在工作流中硬编码凭据；上传前必须校验凭据存在性并在缺失时失败。

#### Scenario: 蒲公英凭据缺失时失败

- **WHEN** ad-hoc 工作流启动并检测到蒲公英必需凭据未配置
- **THEN** 工作流在上传前失败，并输出明确的 Secrets 配置指引

### Requirement: 文档必须说明蒲公英 Secrets 配置

The release documentation MUST describe required Pgyer secrets and configuration steps.
发布文档必须明确蒲公英所需 Repository Secrets 名称、配置位置与最小配置步骤，确保首次配置者可独立完成。

#### Scenario: 新维护者可按文档完成蒲公英配置

- **WHEN** 新维护者阅读 iOS 发布文档
- **THEN** 新维护者可根据文档在仓库 Secrets 中完成蒲公英凭据配置并触发 ad-hoc 上传

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ios-adhoc-test-api-base -->

### Requirement: ad-hoc 构建必须编译测试 API 基址

The ad-hoc iOS build MUST inject the test gateway base URL at compile time.
当 `target_channel` 为 `adhoc` 且执行 `flutter build ipa` 时，系统必须通过 `--dart-define=API_BASE_URL=https://test.pangbao.cuplay.top` 将测试网关基址写入产物；不得依赖 `AppEnv` 默认生产基址。

#### Scenario: ad-hoc 工作流构建 IPA

- **WHEN** 用户触发 `Build iOS ad-hoc` 且构建步骤执行 `flutter build ipa`
- **THEN** 构建命令包含 `--dart-define=API_BASE_URL=https://test.pangbao.cuplay.top`
- **AND** 构建日志输出可识别的 `API_BASE_URL` 摘要

### Requirement: 非 ad-hoc 入口不得注入测试 API 基址

TestFlight and App Store iOS builds MUST NOT inject the test `API_BASE_URL`.
当 `target_channel` 为 `testflight` 或 `appstore` 时，系统不得为 `flutter build ipa` 传入测试域 `API_BASE_URL`。

#### Scenario: TestFlight 构建不注入测试基址

- **WHEN** 用户触发 `Build iOS TestFlight` 且构建步骤执行 `flutter build ipa`
- **THEN** 构建命令不得包含指向 `test.pangbao.cuplay.top` 的 `API_BASE_URL` dart-define

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ios-app-bundle-localization -->

### Requirement: iOS 发布构建 MUST 在 IPA 中声明简体中文本地化

The iOS release build pipeline MUST declare Simplified Chinese (`zh-Hans`) in the app bundle so App Store product pages show Chinese as a supported language.

GitHub Actions iOS 发布构建（`app/tool/ci/prepare_ios_project.sh` 执行路径）必须在写入 `Info.plist` 时：

- 设置 `CFBundleDevelopmentRegion` 为 `zh-Hans`；
- 设置 `CFBundleLocalizations` 包含 `zh-Hans`（v1 仅简体中文，不得仅保留默认 `en`）；
- 创建 `ios/Runner/zh-Hans.lproj/InfoPlist.strings`，且 MUST 非空；`CFBundleDisplayName` MUST 使用 `IOS_APP_DISPLAY_NAME`（若已设置且非空），否则 MUST 默认为 `胖宝`。

#### Scenario: CI 执行 prepare 脚本后 plist 含中文区域

- **WHEN** `prepare_ios_project.sh` 在 iOS 工程已存在时完成执行
- **THEN** `ios/Runner/Info.plist` MUST 含 `CFBundleDevelopmentRegion` = `zh-Hans`
- **AND** `CFBundleLocalizations` MUST 包含 `zh-Hans`

#### Scenario: CI 生成 zh-Hans 资源目录

- **WHEN** `prepare_ios_project.sh` 完成执行
- **THEN** MUST 存在 `ios/Runner/zh-Hans.lproj/InfoPlist.strings`
- **AND** 该文件 MUST 含 `CFBundleDisplayName` 键且值为非空中文字符串

#### Scenario: 上传新 build 后 App Store 语言标签为中文

- **WHEN** 使用声明 `zh-Hans` 的 IPA 经 `testflight` 或 `appstore` workflow 上传至 App Store Connect 且 build 处理完成
- **THEN** App Store Connect 中该 build 的 Included Localizations MUST 包含 Chinese (Simplified) 或等效项
- **AND** 中国区 App Store 商品页「语言」字段 MUST 显示中文（简体中文）而非仅「英语」
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ios-app-icon-parity -->

### Requirement: iOS 图标必须与 Android 同源
The iOS app icon source **MUST** be the same master asset used by Android.

iOS 打包所使用的图标源文件必须与 Android 主图标资产同源，项目不得为 iOS 维护独立且不一致的图标主源。默认主源为 `app/assets/images/app_icon.png`，若后续调整路径，必须同步更新 Android 与 iOS 生成配置，确保最终视觉结果一致。

#### Scenario: 读取图标源配置
- **WHEN** 开发者检查 `app/pubspec.yaml` 中的图标配置
- **THEN** iOS 与 Android 图标生成输入必须指向同一个主图标源文件

### Requirement: iOS 图标集必须由统一生成流程产出
The iOS app icon set **SHALL** be generated through a single managed pipeline rather than manual edits.

项目必须通过统一图标生成流程（`flutter_launcher_icons`）产出 iOS `AppIcon.appiconset`，不得将手工改动 `app/ios/Runner/Assets.xcassets/AppIcon.appiconset/` 作为长期维护方式。生成后文件需纳入版本控制，保证本地与 CI 结果可复现。

#### Scenario: 生成 iOS 图标集
- **WHEN** 运行既定的图标生成流程
- **THEN** `app/ios/Runner/Assets.xcassets/AppIcon.appiconset/` 必须包含完整且可用于打包的图标文件与 `Contents.json`

### Requirement: iOS 打包前必须执行图标一致性校验
The iOS packaging workflow **MUST** validate icon parity before producing IPA artifacts.

iOS 打包流程在产出 IPA 前必须执行图标一致性校验。校验至少应覆盖：主图标源存在、iOS 图标集存在且完整、配置未偏离同源策略。若校验失败，流程必须中止并输出可执行的修复指引。

#### Scenario: 图标一致性校验通过
- **WHEN** CI 或本地打包前执行图标一致性检查且所有条件满足
- **THEN** 流程继续执行归档与导出步骤

#### Scenario: 图标一致性校验失败
- **WHEN** 图标源缺失、配置不一致或 iOS 图标集不完整
- **THEN** 流程必须失败并提示重新生成图标及同步配置的修复步骤

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ios-appstore-asc-upload-only -->

### Requirement: appstore 入口必须仅上传到 ASC

The appstore workflow MUST upload build artifacts to App Store Connect only.
`appstore` 入口的自动化行为必须限定为上传构建到 App Store Connect，不得在同一流程中自动提交审核或自动发布。

#### Scenario: appstore 入口执行后仅完成上传

- **WHEN** 用户触发 `appstore` 工作流且上传成功
- **THEN** 构建状态为“已上传到 ASC”，且未触发提审/发布动作

### Requirement: appstore 入口必须使用 app-store 导出语义

The appstore workflow SHALL enforce app-store export semantics.
`appstore` 入口必须强制使用 `app-store` 导出语义与对应签名材料，不得接受 `ad-hoc` 或 `development` 导出组合。

#### Scenario: 导出参数与 app-store 语义不一致时失败

- **WHEN** 上传链路检测到非 `app-store` 导出语义
- **THEN** 工作流在校验阶段失败并提示修正方式

### Requirement: ASC 上传失败必须显式失败

ASC upload failure MUST fail the appstore workflow.
当 ASC 上传过程失败时，工作流必须返回失败状态，并输出错误上下文以支持人工重试。

#### Scenario: ASC API 调用失败

- **WHEN** 上传命令返回错误或鉴权校验不通过
- **THEN** 工作流结束为失败状态并记录失败原因

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ios-deployment-target -->

### Requirement: 主 App 最低部署版本为 15

iOS Runner 工程的 `IPHONEOS_DEPLOYMENT_TARGET` MUST 默认为 **17.0**（或通过 `IOS_DEPLOYMENT_TARGET` 设置为不低于 17.0 的值）。主 App MUST NOT 以 12.x、13.0、15.0 或「仅满足 FlutterFramework / mobile_scanner 地板」作为仓库默认基线。

#### Scenario: 提交中的 Runner 工程

- **WHEN** 检查仓库内 `app/ios/Runner.xcodeproj` 各相关 build configuration
- **THEN** `IPHONEOS_DEPLOYMENT_TARGET` 均为 17.0（或显式配置的 ≥17.0 覆盖值）

#### Scenario: 拒绝降级到 13 或 15 作为默认

- **WHEN** 因 SPM 报错或 CocoaPods（如 `mobile_scanner` 要求 15.5）而调整部署版本
- **THEN** 默认对齐结果为 17.0（或更高覆盖），而不是仅提升到 13.0 或 15.x

### Requirement: CocoaPods 与主 App 部署版本同步

`prepare_ios_project.sh`（或等价入口）MUST 将 `ios/Podfile` 的 `platform :ios` 设为与 `IOS_DEPLOYMENT_TARGET` 默认一致的 **17.0**（可覆盖，不得默认低于 17），并 MUST 在 `post_install` 中将各 Pod target 的 `IPHONEOS_DEPLOYMENT_TARGET` 同步为同一值。

#### Scenario: prepare 后的 Podfile

- **WHEN** 执行 `prepare_ios_project.sh` 且未设置更低的覆盖值
- **THEN** Podfile 含 `platform :ios, '17.0'`（或等价覆盖 ≥17.0），且 post_install 会写入对应的 `IPHONEOS_DEPLOYMENT_TARGET`

#### Scenario: mobile_scanner 可被 CocoaPods 解析

- **WHEN** 依赖含 `mobile_scanner` 6.x（podspec 平台 ≥15.5）且已执行 prepare + `pod install`
- **THEN** MUST NOT 因主 App / Podfile 平台低于该 pod 要求而失败

### Requirement: AppFrameworkInfo 声明 MinimumOSVersion 15

仓库内 `ios/Flutter/AppFrameworkInfo.plist` MUST 包含 `MinimumOSVersion` 且默认值为 **17.0**（或与 `IOS_DEPLOYMENT_TARGET` 一致且不低于 17）。`prepare_ios_project.sh` MUST 幂等保证该键存在，以免 Flutter 生成 SPM 包时落回 12.0。

#### Scenario: plist 含 17.0

- **WHEN** 检查提交的 `AppFrameworkInfo.plist` 或执行 prepare 之后
- **THEN** 存在 `MinimumOSVersion` 且值为 17.0（或 ≥17 的覆盖值）

### Requirement: ephemeral SPM Package.swift 平台不低于主 App 基线

在启用 Swift Package Manager 的构建中，于生成 ephemeral Packages 之后、执行 **Xcode archive 正前**，构建流程 MUST 将消费方 `Package.swift`（含 `FlutterGeneratedPluginSwiftPackage`、以及 `$PUB_CACHE` / `package_config` 中依赖 `FlutterFramework` 的插件如 `photo_manager`）中低于主 App 基线（默认 17.0）的 `.iOS("…")` 提升到该基线。`FlutterFramework` 的 platforms MUST 仅保证不低于 13.0，MUST NOT 被抬到主 App 17 作为产品要求。CI MUST 通过直调 `xcodebuild archive`（而非依赖 PATH 包装的裸 `flutter build ipa`）保证对齐不被绕过。

#### Scenario: CI 消除 FlutterFramework 与 SPM 12.0 冲突

- **WHEN** 完成 config-only、ensure Widget、align 后执行 `xcodebuild archive`
- **THEN** 不得再出现「FlutterFramework 要求 13.0，但 this target supports 12.0」的 Target Integrity 失败

#### Scenario: FlutterFramework 不被抬到 17

- **WHEN** align 处理 `FlutterFramework/Package.swift` 且其声明为 13.0
- **THEN** 保持 13.0（或 ≥13），不得改写成 17.0

#### Scenario: 已高于基线的声明不被降低

- **WHEN** 某消费方 `Package.swift` 已声明 `.iOS("17.0")`（或其它 ≥ 基线的值）
- **THEN** 对齐脚本 MUST NOT 将其降低到低于当前主 App 基线的值

### Requirement: Widget Extension 保持 17 且不被主 App 覆盖

PangbaoWidget Extension 的 `IPHONEOS_DEPLOYMENT_TARGET` MUST 默认为 **17.0**（或 `IOS_WIDGET_DEPLOYMENT_TARGET` 覆盖）。配置签名或主 App 部署版本的脚本 MUST NOT 将 Widget 的部署版本改写为低于 17.0 的值（包括不得因历史「主 App=15」逻辑把 Widget 写成 15.0）。

#### Scenario: 签名配置后 Widget 仍为 17

- **WHEN** 运行 `configure_ios_project.rb`（或等价签名配置）且存在 PangbaoWidget target
- **THEN** Widget 的 `IPHONEOS_DEPLOYMENT_TARGET` 仍为 17.0（或 Widget 专用覆盖值），Runner 为 17.0（或主 App ≥17 覆盖值）

### Requirement: 厂商 SDK 最低版本不充当 App 基线

vendored `WechatOpenSDK` 的 podspec / `MinimumOSVersion` 为 12.0 时，系统 MUST 允许其保持不变；App / Pods / SPM 对齐基线仍以 **17.0** 为准。

#### Scenario: 不改 WechatOpenSDK 的 12.0

- **WHEN** 对齐主 App / Pods / SPM 到 17.0
- **THEN** 不要求修改 WechatOpenSDK 二进制或 podspec 中的 12.0 最低版本声明

<!-- migrated-from: ios-microphone-usage-string -->

### Requirement: iOS 构建产物 MUST 包含具体麦克风用途说明

The iOS release build MUST set `NSMicrophoneUsageDescription` in `Info.plist` to a user-facing string that explains why the app needs microphone access, includes a concrete usage example, and states that the microphone is not used for background recording or advertising. Empty environment variables MUST fall back to script defaults.

iOS 发布构建 MUST 在 `Info.plist` 写入 `NSMicrophoneUsageDescription`；文案须说明麦克风用途、给出**具体使用示例**，并明确仅用于语音输入、不会在后台录音或用于广告。当 `IOS_MICROPHONE_USAGE_DESCRIPTION` 未设置或为空白字符串时，MUST 回退至 `prepare_ios_project.sh` 内置默认文案，不得写入空值。

#### Scenario: CI 未覆盖时使用默认文案

- **WHEN** 执行 `app/tool/ci/prepare_ios_project.sh` 且未设置 `IOS_MICROPHONE_USAGE_DESCRIPTION` 或该值为空白字符串
- **THEN** 写入 `Info.plist` 的 `NSMicrophoneUsageDescription` MUST 为脚本默认文案
- **AND** 默认文案 MUST 包含育儿语音记录示例（如「宝宝刚刚喝了 120ml 奶」）
- **AND** 文案 MUST 说明麦克风用于将用户说出的育儿记录转换为文字并保存

#### Scenario: CI 通过环境变量覆盖

- **WHEN** 构建流程设置非空且非空白 `IOS_MICROPHONE_USAGE_DESCRIPTION`
- **THEN** `prepare_ios_project.sh` MUST 将该值写入 `NSMicrophoneUsageDescription`
- **AND** 覆盖值仍须满足「具体用途 + 示例 + 非后台/非广告」的审核语义（由发布检查清单人工确认）

#### Scenario: App Store 审核读取权限弹窗

- **WHEN** 用户在 iOS 上首次触发需要麦克风的语音输入功能且系统展示权限请求
- **THEN** 系统弹窗显示的说明文字 MUST 与 `Info.plist` 中更新后的 `NSMicrophoneUsageDescription` 一致
- **AND** 弹窗 MUST NOT 显示空白说明

### Requirement: iOS 构建产物 MUST 包含语音识别用途说明且空值回退

The iOS release build MUST set non-empty `NSSpeechRecognitionUsageDescription` in `Info.plist`, falling back to script default when the environment variable is unset or blank.

`NSSpeechRecognitionUsageDescription` MUST 非空；当 `IOS_SPEECH_RECOGNITION_USAGE_DESCRIPTION` 未设置或为空白字符串时，MUST 回退至脚本默认文案。

#### Scenario: 语音识别权限默认文案

- **WHEN** 执行 `prepare_ios_project.sh` 且 `IOS_SPEECH_RECOGNITION_USAGE_DESCRIPTION` 未设置或为空
- **THEN** MUST 写入默认语音识别用途说明（将语音转换为文字）

#### Scenario: 文档示例不得引导笼统麦克风文案

- **WHEN** 维护者参考 `docs/ios-github-actions-checklist.md` 填写 GitHub Secret
- **THEN** 麦克风示例 MUST 与合规默认句式一致或更具体
- **AND** MUST NOT 使用「需要麦克风权限以支持语音输入与录音」等笼统描述作为推荐示例
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ios-network-permission-probe -->

### Requirement: iOS cold start SHALL fire a non-blocking network probe once per install

On iOS native builds, the app MUST issue one fire-and-forget unauthenticated HTTP GET during cold start to trigger the system wireless-data permission dialog on China-region devices, without awaiting or handling the response. iOS 冷启动 MUST 并行发起一次无鉴权轻量 GET（复用 `version/check` 或等价接口），不 `await`、不解析响应，用于在国行设备上尽早触发「无线局域网与蜂窝网络」系统弹窗。

#### Scenario: 首次安装触发探测

- **WHEN** iOS 应用冷启动且本地尚无 `ios_network_probe_attempted` 标记
- **THEN** App SHALL `unawaited` 发起 GET 请求，且 MUST NOT 阻塞 `ColdStartBootstrap` 或 Splash 路由跳转

#### Scenario: 已探测过则跳过

- **WHEN** iOS 应用冷启动且 `ios_network_probe_attempted` 已为 true
- **THEN** App SHALL NOT 再次发起 probe 请求

#### Scenario: 探测失败不提示用户

- **WHEN** probe 请求超时、无网络或被用户拒绝无线数据
- **THEN** App SHALL 静默忽略，且 MUST NOT 展示 Toast 或错误页

#### Scenario: 非 iOS 平台不探测

- **WHEN** 应用运行于 Web 或非 iOS 平台
- **THEN** App SHALL NOT 执行 `IosNetworkPermissionProbe`
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ios-photo-camera-usage-strings -->

### Requirement: iOS 构建产物 MUST 包含相册与相机用途说明

The iOS release build MUST set non-empty `NSPhotoLibraryUsageDescription` and `NSCameraUsageDescription` in `Info.plist` with user-facing strings explaining UGC compose media selection and capture.

iOS 发布构建 MUST 在 `Info.plist` 写入非空的 `NSPhotoLibraryUsageDescription` 与 `NSCameraUsageDescription`；文案 MUST 说明用途为 UGC 社区发帖时从相册选择或拍摄图片/视频，不得为空或笼统的「需要访问相册/相机」。

#### Scenario: CI 未覆盖时使用默认文案

- **WHEN** 执行 `app/tool/ci/prepare_ios_project.sh` 且未设置或为空 `IOS_PHOTO_LIBRARY_USAGE_DESCRIPTION` / `IOS_CAMERA_USAGE_DESCRIPTION`
- **THEN** 脚本 MUST 写入内置默认文案至对应 plist 键
- **AND** 默认相册文案 MUST 提及从相册选择图片或视频用于社区发帖
- **AND** 默认相机文案 MUST 提及拍摄照片或视频用于社区发帖

#### Scenario: CI 通过环境变量覆盖

- **WHEN** 构建流程设置非空 `IOS_PHOTO_LIBRARY_USAGE_DESCRIPTION` 或 `IOS_CAMERA_USAGE_DESCRIPTION`
- **THEN** `prepare_ios_project.sh` MUST 将非空值写入对应 plist 键

#### Scenario: 用户首次从相册选图发帖

- **WHEN** 用户在 UGC 发帖页触发相册选择且系统展示权限请求
- **THEN** 系统弹窗说明 MUST 与 `Info.plist` 中 `NSPhotoLibraryUsageDescription` 一致

#### Scenario: 用户首次使用相机拍摄发帖

- **WHEN** 用户在 UGC 发帖页触发相机拍摄且系统展示权限请求
- **THEN** 系统弹窗说明 MUST 与 `Info.plist` 中 `NSCameraUsageDescription` 一致

### Requirement: iOS 工作流 MUST 传递相册与相机 Secret

GitHub Actions iOS 构建工作流 MUST expose optional secrets `IOS_PHOTO_LIBRARY_USAGE_DESCRIPTION` and `IOS_CAMERA_USAGE_DESCRIPTION` to `prepare_ios_project.sh`.

`.github/workflows/ios-build-core.yml` MUST 将 `IOS_PHOTO_LIBRARY_USAGE_DESCRIPTION`、`IOS_CAMERA_USAGE_DESCRIPTION` 作为可选 env 传入 CI 脚本。

#### Scenario: 工作流 env 映射

- **WHEN** 维护者配置 GitHub Secrets 并触发 iOS 构建
- **THEN** 工作流 MUST 将上述 Secret 映射为同名环境变量供 `prepare_ios_project.sh` 读取
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ios-release-workflow-split -->

### Requirement: iOS 发布入口必须按分发目标拆分

The system SHALL provide separate iOS release workflows per delivery target.
系统必须提供独立的 `ad-hoc`、`testflight`、`appstore` 三个发布入口，入口语义与分发目标一一对应。

#### Scenario: 用户触发工作流时按目标选择入口

- **WHEN** 用户在 GitHub Actions 页面手动触发 iOS 发布
- **THEN** 用户可直接选择目标入口，而非在单一入口内再选择模式

### Requirement: 各入口必须仅暴露该目标需要的参数

Each workflow MUST expose only target-relevant dispatch inputs.
每个入口必须仅声明本目标必需的输入参数，不得暴露与当前目标无关的分发参数，以降低误填概率。

#### Scenario: ad-hoc 入口不显示 TestFlight 组参数

- **WHEN** 用户打开 `ad-hoc` 入口
- **THEN** 表单中不出现仅用于 TestFlight 的分组参数

#### Scenario: appstore 入口不显示蒲公英参数

- **WHEN** 用户打开 `appstore` 入口
- **THEN** 表单中不出现蒲公英上传相关参数

### Requirement: 三个入口必须复用统一构建核心

Separate entry workflows MUST share a reusable core build pipeline.
为避免逻辑漂移，三个入口必须通过统一核心流程复用签名、构建、导出与产物解析步骤。

#### Scenario: 核心构建步骤变更可被三个入口继承

- **WHEN** 核心流程中的公共构建步骤更新
- **THEN** 三个入口在不复制粘贴逻辑的前提下获得一致行为

### Requirement: 旧单入口工作流必须退场

The legacy single-entry iOS workflow MUST be retired once split workflows are available.
当 `ad-hoc`、`testflight`、`appstore` 三入口可用后，旧单入口工作流必须立即退场，不得继续作为可触发主入口。

#### Scenario: 新入口上线后旧入口不可继续使用

- **WHEN** 发布入口拆分上线
- **THEN** 旧入口被移除或改为明确失败提示，并指向三个新入口

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ios-testflight-release-modes -->

### Requirement: 工作流必须提供发布意图模式输入

The workflow MUST expose a dedicated TestFlight release entry as the primary behavior selector for iOS internal delivery.
对于 TestFlight 路径，系统必须提供独立 `testflight` 入口作为主要行为选择器；不得再依赖单入口中的 `release_mode` 进行模式分流。

#### Scenario: 触发 TestFlight 发布时选择独立入口

- **WHEN** 用户在 GitHub Actions 手动触发 TestFlight 分发
- **THEN** 用户通过 `testflight` 独立入口进入流程，且无需填写与 ad-hoc/appstore 相关参数

### Requirement: 内部测试模式必须约束为 app-store 导出并执行上传

Internal TestFlight workflow SHALL enforce app-store export semantics and execute the upload path.
当用户触发 `testflight` 入口时，系统必须使用 `app-store` 导出语义并执行 TestFlight 上传流程，不得允许与 `development` 或 `ad-hoc` 导出语义混用。

#### Scenario: 导出语义不一致时失败

- **WHEN** `testflight` 入口检测到与 `app-store` 不一致的导出或签名参数
- **THEN** 工作流在校验阶段失败，并输出可操作的中文错误提示说明如何修正

#### Scenario: 导出语义一致时进入上传

- **WHEN** `testflight` 入口的导出与签名参数满足 `app-store` 约束
- **THEN** 工作流成功执行 IPA 构建并进入 TestFlight 上传步骤

### Requirement: 内部测试模式应支持自动分配内部测试组

Internal TestFlight workflow MUST support assigning the uploaded build to configured internal tester groups.
当触发 `testflight` 入口并提供内部测试组配置时，系统必须支持将上传后的构建分配到指定内部测试组，并在日志中输出分配目标与结果。

#### Scenario: 已配置内部测试组并分配成功

- **WHEN** 工作流检测到有效的内部测试组配置
- **THEN** 上传后自动执行分配，并输出“上传成功 + 内部分配成功”的结果

#### Scenario: 未配置内部测试组时给出显式结果

- **WHEN** `testflight` 入口缺少内部测试组配置
- **THEN** 工作流仍应完成 TestFlight 上传，并输出“未分配测试组”的显式提示与后续手工分配指引

### Requirement: 工作流文档必须明确模式差异与推荐路径

The documentation MUST clearly describe workflow entry differences and the recommended internal testing path.
文档必须说明 `ad-hoc`、`testflight`、`appstore` 三入口的适用场景、前置 Secret 要求、常见误配与排障建议，并明确内部测试推荐入口为 `testflight`。

#### Scenario: 新用户按文档可完成内部测试首发

- **WHEN** 新用户按文档配置并触发 `testflight` 入口
- **THEN** 用户可在无需外部分发或提审的前提下，将构建用于 TestFlight 内部测试

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ios-wechat-login-reliability -->

### Requirement: iOS 构建产物 MUST 包含微信运行时必需参数

The iOS release build MUST include `WECHAT_APP_ID` and `WECHAT_UNIVERSAL_LINK` in Dart compile-time defines so that runtime WeChat auth client initialization can read valid values.

iOS 发布构建必须将 `WECHAT_APP_ID` 与 `WECHAT_UNIVERSAL_LINK` 注入 Dart 编译期参数，确保运行时微信授权客户端读取到有效值；仅设置环境变量而未进入编译参数不得视为满足要求。

#### Scenario: 发布构建参数缺失

- **当** iOS 发布构建缺少 `WECHAT_APP_ID` 或 `WECHAT_UNIVERSAL_LINK` 编译注入
- **则** 构建流程必须给出明确失败或阻断级告警，且不得默默产出用于发布的包

#### Scenario: 参数注入成功

- **当** iOS 构建流程完整注入微信参数并完成打包
- **则** 应用运行时初始化微信授权客户端时可读取到非空有效配置

### Requirement: 登录入口 SHALL 在 iOS 微信不可用时提供明确反馈

The login UI SHALL display a clear error message when iOS WeChat authorization cannot proceed due to SDK registration failure, launch failure, callback configuration mismatch, or platform exceptions.

当 iOS 微信授权因 SDK 注册失败、无法拉起、回调配置不一致或平台异常而无法继续时，登录入口必须向用户展示明确错误提示，不得出现点击后无反馈。

#### Scenario: SDK 注册失败

- **当** `registerApi` 返回失败或抛出可识别异常
- **则** 登录页必须提示与 `WECHAT_APP_ID`/`WECHAT_UNIVERSAL_LINK` 或 Universal Link 配置相关的可理解信息

#### Scenario: 未捕获平台异常

- **当** 微信登录流程出现未被业务异常包装的运行时异常
- **则** UI 层必须通过兜底异常处理展示错误提示，并恢复按钮可点击状态

### Requirement: iOS 发布流程 MUST 校验微信 Universal Link 依赖一致性

The iOS release process MUST validate that Associated Domains capability, `apple-app-site-association`, and WeChat Open Platform Universal Link settings are aligned before release.

iOS 发布前必须校验 Apple Associated Domains 能力、域名 `apple-app-site-association` 与微信开放平台 Universal Link 配置一致；任一不一致时不得通过发布检查。

#### Scenario: Associated Domains 未配置

- **当** iOS 工程未配置对应 `applinks:` 能力或与微信登记域名不一致
- **则** 发布检查必须失败并输出可执行修复指引

#### Scenario: 发布检查通过

- **当** 上述三处配置一致且微信登录冒烟通过
- **则** 该构建可进入 TestFlight 或正式发布流程

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: ios-wechat-login-visibility -->

### Requirement: 登录页 MUST 按微信安装状态条件展示微信入口
The login surface SHALL check `fluwx.isWeChatInstalled` before rendering the WeChat sign-in entry; when WeChat is not installed, the entry MUST be hidden.

登录页在展示「微信登录」入口前必须检测 `fluwx.isWeChatInstalled`（或与现有 `FluwxMobileWeChatAuthClient` 一致的等价 API）；当设备未安装微信时，必须**隐藏**微信登录按钮/入口，**不得**展示用户无法使用的微信登录控件。

#### Scenario: iOS 未安装微信时隐藏微信按钮
- **WHEN** 用户在 iOS 设备访问 `/login` 且 `isWeChatInstalled` 为 `false`
- **THEN** 页面不得展示「微信登录」按钮
- **AND** 页面不得弹出「未安装微信」类错误 Toast 或对话框

#### Scenario: iOS 已安装微信时展示微信按钮
- **WHEN** 用户在 iOS 设备访问 `/login` 且 `isWeChatInstalled` 为 `true`
- **THEN** 页面必须展示「微信登录」按钮
- **AND** 点击后必须继续通过 `fluwx` SDK 拉起微信客户端授权

#### Scenario: 检测完成前避免按钮闪烁
- **WHEN** 登录页正在异步检测 `isWeChatInstalled` 且结果尚未返回
- **THEN** 页面不得先展示微信按钮再在检测完成后隐藏
- **AND** 默认应在确认已安装后再展示微信入口（或等价无闪烁策略）

### Requirement: 未安装微信时 MUST NOT 实现网页 OAuth 回退
When WeChat is not installed, the client SHALL NOT launch in-app browser or Safari web OAuth as a fallback for WeChat sign-in.

当设备未安装微信时，客户端**不得**通过应用内浏览器（`ASWebAuthenticationSession`、`SFSafariViewController`、`LaunchMode.inAppBrowserView` 等）或 Safari 发起微信网页 OAuth 作为登录回退；**不得**为 iOS 原生新增 `WECHAT_OAUTH_REDIRECT_URI` 回退配置或 `flutter_web_auth_2` 依赖 solely 服务该场景。

#### Scenario: 未安装微信且无网页 OAuth 路径
- **WHEN** 用户在未安装微信的设备上打开登录页
- **THEN** 应用不得打开微信 OAuth 授权网页
- **AND** 用户须通过 Sign in with Apple（iOS）或账号密码完成登录

#### Scenario: 已安装微信时不强制网页 OAuth
- **WHEN** 用户在已安装微信的设备上点击「微信登录」
- **THEN** 应用必须通过 `fluwx` SDK 授权
- **AND** 不得强制走网页 OAuth 路径

### Requirement: 未安装微信时 MUST 提供替代登录路径
When the WeChat entry is hidden, the login surface MUST still offer Sign in with Apple (iOS) and username-password sign-in.

当微信登录入口因未安装微信而隐藏时，登录页仍必须提供 Sign in with Apple（iOS）与账号密码登录，使用户无需安装微信即可进入应用，符合 App Store 指南 4.2.3(i) 合规策略。

#### Scenario: 未安装微信用户通过 Apple 或账号密码登录
- **WHEN** 审核人员或用户在未安装微信的 iOS 设备上访问登录页
- **THEN** 页面必须可见 Sign in with Apple 按钮与账号密码表单
- **AND** 用户必须能够完成登录并进入应用主流程

#### Scenario: 未安装微信用户不得被引导仅安装微信
- **WHEN** 用户在未安装微信的设备上使用登录页
- **THEN** 应用不得展示无法使用的微信登录入口
- **AND** 不得弹出仅引导用户去 App Store 安装微信而无法继续登录的阻断流程

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: startup-branding-tagline -->

### Requirement: Startup overlay shows tagline below logo

The cold-start Flutter branding overlay SHALL display the tagline「最懂你的胖宝」directly below the pulsing logo, centered horizontally.

#### Scenario: Tagline visible during branding

- **WHEN** the app shows `StartupBrandingOverlay` after native splash is dismissed
- **THEN** the user sees the logo pulse and the tagline「最懂你的胖宝」beneath it on the brand background color

### Requirement: Tagline reveal completes within 1.5 seconds

The tagline SHALL animate once from smaller/lighter to larger/bolder within **1500ms**, then remain at the final style until the overlay fades out.

#### Scenario: Animation reaches final state at 1.5s

- **WHEN** the branding overlay has been visible for 1.5 seconds
- **THEN** the tagline has reached its maximum configured font size and weight and stops changing size or weight

#### Scenario: Tagline holds after reveal

- **WHEN** the branding overlay remains visible after 1.5 seconds and before fade-out begins
- **THEN** the tagline stays at the final size, weight, and color without repeating the reveal animation

### Requirement: Tagline color follows theme primary

The tagline color SHALL derive from `Theme.of(context).colorScheme.primary`, animating from a lower opacity to full opacity during the reveal.

#### Scenario: Primary color at end of reveal

- **WHEN** the tagline reveal animation completes
- **THEN** the tagline text uses the current theme primary color at full opacity

### Requirement: Tagline fades with overlay

The tagline SHALL fade out together with the existing startup overlay opacity animation without requiring a separate dismiss interaction.

#### Scenario: Overlay fade-out

- **WHEN** the app begins the startup overlay fade-out (`kStartupBrandingFadeOut`)
- **THEN** both the logo and tagline fade out with the overlay

### Requirement: Startup timing unchanged

The change MUST NOT alter native splash behavior, `kMinStartupBrandingDisplay`, or cold-start bootstrap routing.

#### Scenario: Minimum display duration preserved

- **WHEN** cold start runs with this change applied
- **THEN** the minimum branding overlay display duration remains 2400ms as before

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: startup-splash-gradient-visual -->

### Requirement: Vertical gradient startup background

The Flutter cold-start branding overlay and the `/splash` placeholder screen SHALL use a full-screen vertical gradient background with a soft pink tone at the top and a soft cyan tone at the bottom, matching the product reference.

冷启动品牌遮罩与 `/splash` 占位页 MUST 使用全屏**自上而下**线性渐变背景：顶部为浅粉、底部为浅青（中部过渡为近白）；MUST NOT 再使用单一灰色 `#ECEFF1` 作为遮罩主背景。

#### Scenario: Overlay displays gradient

- **WHEN** 应用冷启动且 `StartupBrandingOverlay` 可见
- **THEN** 用户 MUST 看到铺满屏幕的竖向渐变背景（非纯色灰底）

#### Scenario: Splash route matches overlay

- **WHEN** 路由位于 `/splash` 且遮罩尚未淡出
- **THEN** 占位页背景 MUST 与遮罩渐变一致，避免明显色差闪烁

### Requirement: Blue tagline on startup

The startup tagline text SHALL remain「最懂你的胖宝」and SHALL be rendered in a fixed brand blue color that does not follow `ColorScheme.primary`.

标语 MUST 仍为「最懂你的胖宝」；MUST 使用**固定品牌蓝色**展示；MUST NOT 随当前 Material `primary` 主题色变化而改变标语颜色。

#### Scenario: Tagline color is brand blue

- **WHEN** 用户查看冷启动遮罩上的标语
- **THEN** 标语 MUST 为可读的中蓝色，与参考稿一致

#### Scenario: No decorative line under tagline

- **WHEN** 用户查看冷启动遮罩上的标语「最懂你的胖宝」
- **THEN** 标语下方 MUST NOT 显示下划线、分隔线或类似装饰横线

### Requirement: Logo layout unchanged

The system SHALL keep the centered startup icon layout, but MUST switch the icon source to the same master asset as the desktop app icon and render it as a circle-filled image.

冷启动遮罩与 `/splash` 占位页的中心图标布局必须保持居中，但图标资源必须改为与桌面 App 图标同源资产；图标必须以圆形裁剪并填满容器（例如 `BoxFit.cover`），不得出现明显内缩留白或非圆形外观。

#### Scenario: Overlay uses desktop icon source

- **WHEN** 应用冷启动且 `StartupBrandingOverlay` 可见
- **THEN** 中心图标必须使用桌面图标同源资产，而不是独立 `splash_logo` 资源

#### Scenario: Overlay icon is circle-filled

- **WHEN** 用户查看冷启动遮罩中心图标
- **THEN** 图标必须呈现圆形且内容填满圆形容器，不得出现明显空白边框

#### Scenario: Splash placeholder matches overlay icon style

- **WHEN** 路由位于 `/splash` 且遮罩尚未淡出
- **THEN** 占位页中心图标必须与遮罩使用同一图标来源与同等圆形填满样式，避免视觉跳变

### Requirement: Cold start timing unchanged

The gradient and tagline styling MUST NOT add blocking work to `ColdStartBootstrap` or extend mandatory splash duration beyond local-only bootstrap. 渐变与标语样式 MUST NOT 在 `ColdStartBootstrap` 中增加新的阻塞任务；Splash 亦 MUST NOT 因渐变/标语而 `await` history/catalog 远端同步或事件 logo 预热/下载。

#### Scenario: Bootstrap order preserved

- **WHEN** 已登录用户冷启动
- **THEN** Splash MUST 在完成本地 session/主题恢复及 catalog/history 磁盘 hydrate 后立即 `go(/home)`；history/catalog 远端同步与 logo 文件下载 MUST 在主页展示之后异步执行

---
---
---
---
---

### Requirement: Android 12+ 原生 Splash 图标 MUST 按安全区呈现圆形品牌图标
The Android 12+ native splash screen icon SHALL use a dedicated splash asset derived from the same master icon as the desktop app, laid out within the system splash icon safe zone so that the visible result is a filled circular brand icon consistent with Flutter `StartupBrandingIcon`.

在 API 31 及以上，原生 `windowSplashScreenAnimatedIcon` MUST 使用按 Google Splash Icon 安全区（288dp 画布、中心约 2/3 直径有效区）设计的专用 drawable，内容源自与桌面图标同源的 `app_icon_round`；系统遮罩施加后，用户看到的图标 MUST 为圆形填满的品牌图标，不得呈现明显圆角正方形容器或方形留白跳变。

#### Scenario: Android 14 冷启动原生图标为圆形
- **WHEN** 用户在 Android 12 及以上设备冷启动应用
- **THEN** 原生 Splash 阶段的中心图标 MUST 呈现为圆形品牌图标
- **AND** MUST NOT 呈现明显圆角正方形容器包裹图标

#### Scenario: 原生图标与 Flutter 遮罩视觉连续
- **WHEN** 原生 Splash 过渡到 `StartupBrandingOverlay`
- **THEN** 中心图标形状与填满方式 MUST 与 Flutter `ClipOval` + `BoxFit.cover` 展示一致或无明显跳变

#### Scenario: 图标底板与渐变背景融合
- **WHEN** 系统在原生 Splash 绘制图标底板（`windowSplashScreenIconBackgroundColor`）
- **THEN** 底板色 MUST 与启动渐变中间色（`#F7F8FA` 量级）一致，不得出现与背景对比强烈的方形色块
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: startup-splash-static-300ms -->

### Requirement: Flutter startup overlay is static branding

The cold-start Flutter branding overlay SHALL display a static logo and static tagline without pulse, scale, glow, or reveal animations. 冷启动 Flutter 品牌遮罩**必须**展示静态 Logo 与静态标语，**不得**使用心跳缩放、光晕、标语 Reveal 等动画作为品牌展示手段。

#### Scenario: No motion on overlay

- **WHEN** `StartupBrandingOverlay` is visible during cold start
- **THEN** the logo and tagline remain visually static with no repeating or one-shot animation controllers driving their appearance

### Requirement: Overlay navigation follows bootstrap completion

The system SHALL navigate and remove the startup overlay immediately after all required **local-only** cold-start bootstrap work completes, without an additional minimum display delay. 系统**必须**在冷启动所需**仅本地** bootstrap（含已登录用户的 catalog/history 磁盘 hydrate）全部完成后**立即**跳转并移除启动遮罩，**不得**再设置额外的最短展示等待（如固定 300ms）；**不得**将 history/catalog 远端同步或 logo 预热/下载纳入「bootstrap 完成」的前置条件。

#### Scenario: Navigate as soon as bootstrap finishes

- **WHEN** 本地 cold start bootstrap（`ColdStartBootstrap`、登录渠道 prefs 恢复、已登录时的 `loadFromDisk` hydrate）完成
- **THEN** 应用必须立即导航至目标路由并移除遮罩，且 MUST NOT 等待 history/event-options 网络或 logo precache/下载

### Requirement: Startup branding MUST NOT enforce a fixed minimum overlay duration

The system MUST NOT keep the cold-start branding overlay visible for a fixed minimum duration (such as 300 milliseconds) after navigation preconditions are met. Once preparation is complete, the client MUST proceed to the target route without an artificial delay.

冷启动品牌遮罩在导航前置条件满足后 MUST NOT 再强制固定最短停留；准备工作完成后 MUST 立即进入目标路由。

#### Scenario: Ready path skips artificial delay

- **WHEN** cold-start preparation and navigation preconditions are met
- **THEN** the branding overlay MUST be dismissible without waiting for a fixed minimum timer

### Requirement: Overlay removes without fade animation

The system SHALL remove the startup overlay immediately after navigation preconditions are met, without an opacity fade-out animation. 满足跳转与最短展示条件后，系统**必须**立即移除启动遮罩，**不得**再执行淡出动画（如原 `kStartupBrandingFadeOut` / `AnimatedOpacity`）。

#### Scenario: Instant overlay dismiss

- **WHEN** cold start is ready to show the target route (`/home` or login)
- **THEN** the overlay is removed in the same frame transition without a timed fade-out

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: tobias-android-only -->

### Requirement: Tobias plugin SHALL register on Android only

The app dependency graph MUST arrange the Alipay Flutter plugin so that Flutter plugin tooling registers `TobiasPlugin` on Android and MUST NOT register an iOS Tobias/Alipay plugin target. iOS archive and device builds MUST NOT link AlipaySDK or require `UTDevice` / UTDID from Alipay.

应用依赖图 **必须** 使支付宝 Flutter 插件仅在 Android 注册；iOS **不得** 注册 Tobias/Alipay 插件目标，**不得** 链接 AlipaySDK，也 **不得** 因支付宝侧 UTDID 缺少 `UTDevice` 而链接失败。

#### Scenario: iOS 生成插件清单不含 tobias

- **WHEN** 在完成依赖切换后执行 `flutter pub get` 并生成 iOS 插件注册信息
- **THEN** `GeneratedPluginRegistrant`（或等价 registrant）MUST NOT 包含 Tobias/tobias 的 iOS 注册
- **AND** CocoaPods / SPM 依赖树 MUST NOT 拉入 AlipaySDK（Standard 或 NoUtdid）

#### Scenario: Android 仍可调起支付宝

- **WHEN** Android 用户在 VIP 购买页走支付宝渠道且服务端返回有效 `alipayOrderStr`
- **THEN** 客户端 MUST 仍能通过插件调起支付宝 SDK（行为与变更前 Android 路径一致）

### Requirement: Non-Android Dart callers SHALL NOT invoke Alipay SDK

On iOS and Web, Dart entrypoints that wrap Alipay MUST stub or refuse payment and MUST NOT require a native Alipay channel implementation to be present.

在 iOS 与 Web 上，封装支付宝的 Dart 入口 **必须** stub 或拒绝支付，且 **不得** 依赖原生支付宝通道已安装。

#### Scenario: iOS 误调用支付封装

- **WHEN** iOS 运行时调用 `payWithAlipay` / `isAlipayInstalled`（非购买主路径）
- **THEN** MUST NOT 崩溃于缺失插件
- **AND** `isAlipayInstalled` MUST 视为 false 或等价否定；支付 MUST 以错误/不支持结束
---
---
---
---
---
---
---
---
---

### Requirement: Android native changes MUST pass release build with ProGuard updates

When changing `app/android/**` native code, Gradle deps, local AAR/JAR, or Manifest-registered components, maintainers MUST verify `flutter build apk --release` (or appbundle) before merge, and MUST update `proguard-rules.pro` for keep/dontwarn as required by R8.

改动 Android 原生相关路径时，合并前 MUST 通过 release 构建，并按需更新 `proguard-rules.pro`。

#### Scenario: Native change gate

- **WHEN** PR 含 `app/android/**` 原生或 SDK 变更
- **THEN** 合并前 MUST 有通过的 release 构建验证
- **AND** 若引入新 SDK/组件 MUST 同步 ProGuard 规则
