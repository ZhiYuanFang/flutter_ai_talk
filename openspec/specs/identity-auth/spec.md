# identity-auth

## Purpose

登录注册、微信与 Apple 登录、guest 会话、账号注销以及本地会话设备绑定。 This domain owns the migrated OpenSpec requirements for its boundary.

## Requirements

<!-- migrated-from: account-registration -->

### Requirement: 注册入口必须跳转到独立注册页
The app MUST navigate to a dedicated registration page when user taps "注册账号" on the login page.

当用户在登录页点击“注册账号”时，系统必须进入独立注册页面，并提供明确的返回路径回到登录页。

#### Scenario: 从登录页进入注册页
- **WHEN** 用户在登录页点击“注册账号”按钮
- **THEN** 系统进入独立注册页，而不是在登录页内联展开注册表单

#### Scenario: 从注册页返回登录页
- **WHEN** 用户在注册页执行返回操作
- **THEN** 系统返回登录页且不破坏原有登录流程状态

### Requirement: 注册表单必须校验确认密码一致性
The registration form SHALL require confirm-password to match password before submission.

注册页必须包含“密码”和“确认密码”字段；当两者不一致时，系统不得发起注册请求，且必须展示可理解的错误提示。

#### Scenario: 密码与确认密码不一致
- **WHEN** 用户输入的密码与确认密码不同并点击注册提交
- **THEN** 系统阻止提交并在表单中提示“确认密码与密码不一致”或同等语义文案

#### Scenario: 密码与确认密码一致
- **WHEN** 用户输入的密码与确认密码一致并满足其他字段校验
- **THEN** 系统允许继续执行注册提交流程

### Requirement: 注册页视觉风格必须与登录页一致

The registration page MUST keep visual style consistent with the login page, and both pages MUST resolve shared visual tokens through `AppColor.*` (or paired `AppVisualTokens`) under the effective app theme—including night-sky—rather than fixed cream/marble hard-coded colors.

注册页在布局层级、输入框样式、按钮样式、主题色与间距节奏上必须与登录页保持统一，不得引入明显风格割裂；主表单区域 MUST 采用与登录页相同的贴底布局（`Column` 在撑满视口高度的滚动子树内 `mainAxisAlignment: end`），使多字段表单靠近视口底部而非自上而下单列堆叠。登录与注册的共享色令牌 MUST 经 `AppColor` 随有效主题变化，MUST NOT 依赖固定大理石硬编码作为常规页底/正文。

#### Scenario: 关键视觉元素一致

- **WHEN** 注册页渲染标题、输入框、主按钮与背景
- **THEN** 这些关键元素的样式令牌与登录页保持一致或复用同一组件实现
- **AND** 背景与正文令牌 MUST 来自 `AppColor`（或成对 token）

#### Scenario: 交互状态一致

- **WHEN** 用户触发输入框聚焦、按钮禁用/可用、错误提示等交互状态
- **THEN** 注册页交互反馈与登录页遵循同一视觉与动效规范

#### Scenario: 主表单贴底布局与登录页一致

- **WHEN** 注册页在标准手机竖屏下渲染完整表单
- **THEN** 主表单区域 MUST 贴近视口底部（与登录页同一布局策略）

#### Scenario: 夜空下注册与登录同主题

- **WHEN** 有效主题为夜空且用户打开注册页
- **THEN** 页底与主文案 MUST 随暗壳主题原子变化且可读
- **AND** MUST NOT 单独保留奶油大理石硬编码底

### Requirement: 注册页确认密码聚焦时 MUST 可稳定输入
The registration page SHALL allow reliable text entry when any password field (password or confirm-password) is focused and the system keyboard is visible.

在 Android 14 及同等 IME inset 行为环境下，用户聚焦「密码」或「确认密码」并弹出系统键盘时，页面 MUST NOT 因布局顶起循环而卡死、无响应或导致应用进程被杀；被聚焦的密码类输入框 MUST 保持可编辑直至用户完成输入或主动收起键盘。内联 auth 键盘顶起 MUST NOT 在 Widget `build()` 方法内注册 postFrameCallback 或等效副作用调度。

#### Scenario: Android 14 真机确认密码可输入
- **WHEN** 用户在 Android 14 设备上打开注册页并聚焦「确认密码」
- **THEN** 系统键盘 SHALL 正常弹出
- **AND** 用户 SHALL 可持续键入字符
- **AND** 应用 MUST NOT 出现长时间无响应或连接断开

#### Scenario: Android 14 真机密码可输入
- **WHEN** 用户在 Android 14 设备上打开注册页并聚焦「密码」
- **THEN** 系统键盘 SHALL 正常弹出
- **AND** 密码输入框 MUST 被顶起至键盘上方且可持续键入
- **AND** 应用 MUST NOT 出现长时间无响应或连接断开

#### Scenario: 键盘下一项进入确认密码
- **WHEN** 用户在「密码」字段通过键盘「下一项」将焦点移至「确认密码」
- **THEN** 焦点 MUST 落于确认密码框
- **AND** 输入行为 MUST 与直接点击确认密码框一致且可正常输入

#### Scenario: 键盘 inset 动画期间不得 build 副作用循环顶起
- **WHEN** 注册页已聚焦任一密码类字段且系统键盘 inset 在弹出动画中逐帧变化
- **THEN** 客户端 MUST NOT 在每次 `build()` 中重复调度键盘顶起
- **AND** 顶起调度 MUST 仅在 inset 实质变化或聚焦变化时触发

### Requirement: 内联 auth 键盘顶起 MUST 幂等且可共享
Inline auth pages (register, login, change-password, baby-bind) SHALL share a single keyboard-lift scheduling path that is idempotent within a focus session.

注册、登录、改密、绑定等内联 auth 页 MUST 共用同一套键盘顶起调度 helper；同一聚焦字段在单次键盘弹出周期内 MUST NOT 因重复 `animateTo` 叠加导致 layout 震荡。

#### Scenario: 连续 inset 变化不叠加滚动动画
- **WHEN** 用户在注册页聚焦密码字段且 `viewInsets.bottom` 在 300ms 内连续变化
- **THEN** 客户端 MUST 合并或跳过冗余顶起请求
- **AND** `ScrollController` MUST NOT 同时运行多个冲突的顶起动画

#### Scenario: 登录页同路径受益
- **WHEN** 用户在登录页聚焦密码字段并弹出系统键盘
- **THEN** 顶起行为 MUST 与注册页采用相同 helper 且 MUST NOT 出现卡死或无响应
---
---
---
---
---
---
---
---
---

<!-- migrated-from: apple-sign-in -->

### Requirement: iOS 登录页在提供微信登录时必须同时提供 Sign in with Apple
The iOS login surface SHALL offer Sign in with Apple whenever WeChat sign-in is offered on the same screen.
在 iOS 上，当登录页展示微信登录入口时，必须同时展示「通过 Apple 登录」入口，并与账号密码入口并存；Android 与 Web 不得强制展示 Apple 按钮。

#### Scenario: iOS 未登录用户进入登录页
- **WHEN** 用户在 iOS 设备访问 `/login` 且页面展示「微信登录」
- **THEN** 页面必须同时可见 Sign in with Apple 按钮
- **AND** 账号密码表单与隐私协议入口仍必须可见

#### Scenario: Android 登录页
- **WHEN** 用户在 Android 设备访问 `/login`
- **THEN** 页面必须仍可展示微信登录与账号密码入口
- **AND** 不得要求展示 Sign in with Apple 按钮

### Requirement: 客户端必须通过 apple_login 网关建立 Apple 会话
The client SHALL obtain an Apple identity token and call `POST /device/app/api/apple_login` to establish a session.
客户端必须通过 `sign_in_with_apple`（或等价 iOS 授权流程）取得 `identityToken`，并以 lowerCamelCase 请求体调用 `POST /device/app/api/apple_login`（含 `identityToken` 与 `platform: ios`）；服务端与客户端身份仅以 JWT 内 Apple `sub` 为准，**不得**上传或本地持久化 Apple 邮箱。

#### Scenario: Apple 授权成功并完成网关登录
- **WHEN** 用户在 iOS 点击 Apple 登录并同意系统授权，且网关 `apple_login` 返回成功
- **THEN** 客户端必须解析响应中的 `accessToken` 与 `refreshToken` 并持久化
- **AND** 必须按返回值更新 `deviceNo`（若有）与登录状态，语义与微信登录一致
- **AND** 必须将 `SignInChannel` 设为 `apple`

#### Scenario: 网关返回缺少 token
- **WHEN** `apple_login` 业务成功但 `data` 缺少 `accessToken` 或 `refreshToken`
- **THEN** 客户端必须视为失败并提示错误
- **AND** 不得进入已登录状态

#### Scenario: 用户取消 Apple 授权
- **WHEN** 用户在系统 Apple 登录 sheet 上取消授权
- **THEN** 客户端必须向用户展示可理解提示（如 Toast「已取消 Apple 登录」）
- **AND** 不得写入错误 token 或覆盖有效会话

### Requirement: 用户 MAY 仅使用单一登录方式
The client SHALL allow users to use only Apple or only WeChat without binding a second provider.
用户可以不绑定第二登录方式，仅通过 Apple 或仅通过微信使用应用；本能力不强制账号绑定（绑定行为见 `apple-wechat-account-bind`）。

#### Scenario: Apple 登录后不绑定微信
- **WHEN** 用户通过 Apple 登录成功且未执行绑定微信
- **THEN** 客户端必须允许正常使用应用
- **AND** 不得在登录成功流程中强制跳转绑定

### Requirement: AuthRepository 必须暴露 signInWithApple
The `AuthRepository` interface SHALL include `signInWithApple()` implemented by the remote auth repository.
`AuthRepository` 必须声明 `signInWithApple()`，由 `RemoteAuthRepository` 实现并供登录页调用；实现不得依赖微信 `jsCode` 或账号密码字段。

#### Scenario: 登录页调用仓库方法
- **WHEN** 用户在 iOS 点击 Apple 登录按钮
- **THEN** 登录页必须调用 `auth.signInWithApple()`（经 `authRepositoryProvider`）
- **AND** 成功后将用户导航至与微信/账号登录相同的主页会话态

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: apple-wechat-account-bind -->

### Requirement: 已登录用户 SHALL 可选绑定第二登录方式到当前账号
The client SHALL allow logged-in users to optionally bind a second auth provider (Apple or WeChat) to the current `wx` row via Bearer bind APIs.
已登录用户必须能够（可选）将第二登录方式绑定到**当前**会话对应账号：Apple-only 用户可绑定微信；WeChat-only 用户（iOS）可绑定 Apple。绑定须调用 Bearer 接口 `POST /device/app/api/user/wx/bindwx` 或 `POST /device/app/api/user/apple/bind`，且**不得**尝试合并两条已独立存在的完整账号。

#### Scenario: Apple-only 用户绑定微信成功
- **WHEN** 用户以 Apple 登录且 profile 显示未绑定微信（`isWxBound=false`），在账号管理点击「绑定微信」并完成微信授权
- **THEN** 客户端必须调用 `bindWx`（`wx/bindwx` + `jsCode`）
- **AND** 绑定成功后必须刷新 profile，展示微信已绑定状态
- **AND** 当前 `wxId` 与会话 token 必须保持不变

#### Scenario: WeChat-only 用户绑定 Apple 成功（iOS）
- **WHEN** 用户以微信登录且 profile 显示未绑定 Apple（`isAppleBound=false`），在账号管理点击「绑定 Apple」并完成 Apple 授权
- **THEN** 客户端必须取得 `identityToken` 并调用 `bindApple`（`apple/bind`）
- **AND** 绑定成功后必须刷新 profile，展示 Apple 已绑定状态

#### Scenario: 双绑完成后只读展示
- **WHEN** profile 显示 `isAppleBound=true` 且 `isWxBound=true`（或 `authProviders` 同时含 `apple` 与 `wechat`）
- **THEN** 账号管理必须展示只读绑定状态
- **AND** 不得再展示可触发的重复绑定入口（除非产品后续允许解绑，本变更不要求）

#### Scenario: 用户不绑定第二方式
- **WHEN** 用户仅使用 Apple 或仅使用微信且从未打开绑定流程
- **THEN** 客户端必须允许正常使用
- **AND** 账号管理不得强制弹出绑定

### Requirement: 绑定冲突须展示明确不可合并提示
When bind APIs return identifier-taken or merge-conflict errors, the client SHALL show a clear message that two separately created accounts cannot be merged.
当用户曾分别以 Apple、微信各独立登录并产生两个 `wxId`，事后尝试绑定时，后端将返回 `ErrAppleSubTakenByOther`、`ErrUnionIDTakenByOther` 或 `ErrAccountMergeConflict`；客户端必须映射为可理解提示，明确说明**无法合并两个已独立创建的账号**。

#### Scenario: Apple 标识已被其他账号占用
- **WHEN** `bindApple` 返回 `ErrAppleSubTakenByOther` 或 `ErrAccountMergeConflict`
- **THEN** 客户端必须 Toast 或对话框说明该 Apple 账号已关联其他胖宝账号、无法合并
- **AND** 不得覆盖当前会话或切换账号

#### Scenario: 微信 unionid 已被其他账号占用
- **WHEN** `bindWx` 返回 `ErrUnionIDTakenByOther` 或 `ErrAccountMergeConflict`
- **THEN** 客户端必须 Toast 或对话框说明该微信已关联其他胖宝账号、无法合并
- **AND** 不得覆盖当前会话或切换账号

### Requirement: AuthRepository 必须暴露 bindApple 与 bindWx
The `AuthRepository` interface SHALL include `bindApple` and `bindWx` (or equivalent) calling the generalized backend bind endpoints with Bearer authorization.
`AuthRepository` 必须声明 `bindApple` 与 `bindWx`（或语义等价方法），由 `RemoteAuthRepository` 以 Bearer 调用 `POST /device/app/api/user/apple/bind` 与 `POST /device/app/api/user/wx/bindwx`；`bindWx` 必须适用于 Apple-only 账号，不得仅限用户名账号路径 `username/bindwx`。

#### Scenario: bindApple 请求体
- **WHEN** 用户触发绑定 Apple
- **THEN** 客户端必须 POST `{ identityToken, platform: ios }` 至 `apple/bind`
- **AND** 不得上传 Apple 邮箱

#### Scenario: bindWx 使用泛化端点
- **WHEN** Apple-only 用户触发绑定微信
- **THEN** 客户端必须 POST `{ jsCode, platform }` 至 `wx/bindwx`
- **AND** 不得要求用户先创建用户名密码

### Requirement: 账号管理界面必须提供绑定入口
The account management surface (`account_management_sheet` or equivalent) SHALL expose bind actions based on profile binding state on iOS.
账号管理界面（含 `account_management_sheet`）必须依据 profile 绑定状态展示：未绑微信 →「绑定微信」；未绑 Apple（iOS）→「绑定 Apple」；均已绑定 → 只读状态。

#### Scenario: account_management_sheet 展示绑定微信
- **WHEN** 已登录 Apple 用户打开账号管理且 `isWxBound=false`
- **THEN** 界面必须可见「绑定微信」入口

#### Scenario: account_management_sheet 展示绑定 Apple
- **WHEN** 已登录微信用户（iOS）打开账号管理且 `isAppleBound=false`
- **THEN** 界面必须可见「绑定 Apple」入口

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: auth-agreement-checkbox -->

### Requirement: 登录与注册须勾选协议而非隐含同意

Login and register screens MUST replace implied-consent copy with an unchecked checkbox acknowledging both the user agreement and the privacy policy, each link opening its respective URL. 登录页与注册页必须废除「登录/注册即代表您已阅读并同意」类隐含同意文案；必须提供默认**未勾选**的勾选说明，涵盖《用户协议》与《隐私政策》，且两链接必须分别打开 `AppEnv.userAgreementUrl` 与 `AppEnv.privacyPolicyUrl`。

#### Scenario: 默认未勾选

- **WHEN** 用户打开登录页或注册页且尚未勾选
- **THEN** 协议勾选框必须处于未勾选状态，且界面**不得**展示「登录即代表…」或「注册即代表…」作为唯一同意方式

#### Scenario: 两份文档入口分离

- **WHEN** 用户分别点击《用户协议》与《隐私政策》
- **THEN** 系统必须分别打开用户协议 URL 与隐私政策 URL（不得将二者强行合并为同一文案入口却指向错误文档）

### Requirement: 未勾选时登录须确认并可自动勾选后继续

If the user attempts password/WeChat (or equivalent) login or register submit without checking the agreement box, the client MUST show an explicit confirm dialog; on confirm it MUST check the box and continue the attempted action; on cancel it MUST NOT proceed. 用户未勾选协议即尝试登录（含微信登录）或注册提交时，客户端必须弹出明确确认（同意文案须清晰表达「同意」，不得仅用「好的/我知道了」）；用户确认后必须自动勾选并继续原操作；取消则**不得**继续登录/注册。

#### Scenario: 未勾选点登录弹出确认

- **WHEN** 协议未勾选，且用户点击登录或微信登录
- **THEN** 系统必须展示确认弹窗，且在用户确认前**不得**发起登录请求或拉起微信授权

#### Scenario: 确认后自动勾选并继续

- **WHEN** 用户在上述确认弹窗中确认同意
- **THEN** 系统必须将勾选框置为已勾选，并继续执行刚才触发的登录/注册流程

#### Scenario: 取消确认不登录

- **WHEN** 用户在上述确认弹窗中取消
- **THEN** 勾选框保持未勾选，且**不得**发起登录/注册

<!-- migrated-from: auth-theme-surfaces -->

### Requirement: Login and register surfaces SHALL follow effective theme atoms

The login page, register page, and shared auth chrome helpers (e.g. `auth_ui`) SHALL resolve page background, primary/secondary/muted body text, field chrome, and solid primary action label colors through `AppColor.*` (or paired `AppVisualTokens` fields). They MUST NOT hard-code cream/marble fills such as `#FBF8F3`, fixed brown body hex such as `#4A3428`, or fixed hint greys as ordinary chrome, and MUST NOT mix those fixed light fills with dark-shell foreground tokens. 登录/注册及共享 auth chrome **必须** 经 `AppColor` 取色；**不得** 固定奶油大理石底/棕灰正文，**不得** 浅色硬编码底混用暗壳前景。

#### Scenario: 夜空下登录页可读

- **WHEN** 有效主题为夜空（或其它暗壳）且用户打开登录页
- **THEN** 页底 MUST 来自 `AppColor.pageBg`（或等价壳底原子）
- **AND** 主标题与说明正文 MUST 来自 `AppColor.textPrimary` / `textSecondary` / `textMuted`（或等价）
- **AND** MUST NOT 呈现固定奶油底配暗壳浅字导致不可读

#### Scenario: 注册页与登录页同原子

- **WHEN** 同一有效主题下打开注册页
- **THEN** 页底与主文案原子角色 MUST 与登录页一致
- **AND** MUST NOT 单独保留大理石硬编码色

#### Scenario: 浅色主题仍可读

- **WHEN** 有效主题为经典或其它浅色壳且打开登录/注册
- **THEN** 页底与正文 MUST 仍经 `AppColor` 解析且对比可读
---

<!-- migrated-from: auth-wechat-privacy -->

### Requirement: 全平台微信真实登录

The system SHALL provide real WeChat-based sign-in on Android, iOS, and Web using each platform’s official mechanisms (mobile SDKs; Web site / OAuth as required by WeChat). 具体而言：系统必须在 Android、iOS、Web 上提供基于微信的真实登录能力，且使用各平台官方要求的方式（移动端 SDK；Web 端网站应用 / OAuth 等网页授权流程）。

#### Scenario: 用户在移动端完成登录

- **WHEN** 用户在 Android 或 iOS 上发起微信登录且流程成功
- **THEN** 应用必须建立可用于后续 API 与 SSE 的已认证会话

#### Scenario: 用户在 Web 完成登录

- **WHEN** 用户在 Web 上发起微信登录且网页授权流程成功
- **THEN** 应用必须建立与移动端目的等价的已认证会话

### Requirement: 登录页隐私提示文案

The system SHALL display the privacy notice copy below the primary login control. 系统必须在登录页主登录操作下方展示文案 **「请阅读并同意隐私政策」**。

#### Scenario: 用户打开登录页

- **WHEN** 用户进入登录界面
- **THEN** 上述提示必须出现在微信登录按钮（或主登录按钮）下方

### Requirement: 隐私政策应用内打开

The system SHALL open the configured privacy policy URL in-app on mobile (WebView) and inside the app surface on Web (embedded web or equivalent) by default. 系统必须允许用户从登录页通过点击该提示或关联控件打开隐私政策，并在 Android、iOS 上于应用内 WebView 加载配置的隐私政策 URL；在 Web 上必须在应用界面内展示该 URL 内容（嵌入网页或等效方式），默认不得依赖跳转到系统浏览器作为唯一路径。

#### Scenario: 从登录页打开隐私政策

- **WHEN** 用户在登录页激活隐私政策入口
- **THEN** 系统必须按平台约定在应用内展示该 URL 的内容

### Requirement: 认证模块可替换 Mock

The system SHALL allow swapping the auth repository from mock to production without rewriting navigation or session consumers. 除纯 UI 占位外，微信相关集成必须能在**不整体重写认证模块**的前提下替换为生产实现；用于离线演示的 Mock 实现仅允许出现在仓库接口实现之后。

#### Scenario: 从 Mock 切换到生产仓库

- **WHEN** 工程人员将认证仓库由 Mock 换为生产实现
- **THEN** 依赖导航与会话状态的代码必须保持不变

> 客户端 `fluwx`、网页 OAuth 与 `lib/wechat/*` 的实现细节见 OpenSpec 变更 `openspec/changes/app-wechat-sdk-login`。

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: device-identity -->

### Requirement: 绑定后 token 与会话 deviceNo 一致

The system MUST keep the access JWT `device_no` claim consistent with the persisted baby ID after bind, not only SharedPreferences. 系统在宝宝 ID 绑定成功后，**必须**保证 access JWT 内 `device_no` 与持久化宝宝 ID 一致，**不得**仅更新本地 prefs 而不更新会话 token；**不得**在 JWT 仍含与目标 ID 不同的旧 `device_no` 时视为已对齐。

#### Scenario: deviceNo 变更触发 WS 重连且 token 对齐

- **WHEN** `deviceNoNotifierProvider` 从空变为非空（绑定成功）
- **THEN** 下游历史 WS 重连**必须**在 token 含最新 `device_no` 后执行
- **AND** 重连时 `_deviceNoGetter` 与 JWT `device_no`**必须**一致

#### Scenario: 切换绑定至不同宝宝 ID

- **WHEN** 用户将本地宝宝 ID 从 A 绑定/切换为 B，且绑定 API 成功
- **THEN** 客户端**必须** refresh access token 使 JWT `device_no` 等于 B
- **AND** **必须**在 JWT 与 B 一致后才持久化 B 并触发依赖 `deviceNo` 的服务重连
- **AND** 历史 WebSocket auth**不得**再出现「device_no 与 token 不一致」

### Requirement: Reliable Identity Validation for Services

Core services (such as WebSocket) MUST read a consistent baby ID **and** use an access token whose JWT `device_no` matches that ID when subscribing to history push. 核心服务（如 WebSocket）在自动重连或建立链路时，**必须**确保读取到的宝宝 ID 与 access JWT 内 `device_no` 一致；**不得**因 Provider 临时 Loading 回滚为 `null`，**不得**在 JWT 仍缺 `device_no` **或与本地 ID 不一致**时发起 WS auth。

#### Scenario: WebSocket reconnect after binding

- **WHEN** 收到 `deviceNo` 变更通知并触发历史 WS 重连
- **THEN** 内部 `_deviceNoGetter` 获取到的必须是刚绑定成功的 ID
- **AND** 使用的 access token **必须**已在本次绑定后 refresh 且含该 `device_no`

#### Scenario: WebSocket reconnect after binding with stale JWT

- **WHEN** 本地 `deviceNo` 已非空但 JWT 仍无 `device_no` **或 JWT `device_no` 与本地不等**
- **THEN** 服务**必须**先 refresh token，**不得**直接发送 WS auth
---
---
---
---
---
---

### Requirement: 宝宝绑定或切换成功后 MUST 触发 HTTP 历史 bootstrap
After a successful baby bind or create (`bindwx` / `auto_save`) or any persisted `deviceNo` change while logged in, the client MUST trigger home history HTTP bootstrap without requiring the feeding `HomeScreen` widget to be mounted.

宝宝 ID 绑定或切换成功且用户已登录时，客户端**必须**触发主页历史的 HTTP bootstrap（`bootstrap` 或等价的 disk hydrate + `refreshFromRemote`），**不得**仅依赖历史 WebSocket 重连回填列表；**不得**依赖喂养页 `HomeScreen` 已挂载才注册监听。

#### Scenario: 预测页门闸绑定已有宝宝
- **WHEN** 用户在智能预测主页（默认着陆）通过绑定门闸进入绑定页，成功 `bindwx` 已有宝宝 ID 并返回
- **THEN** 客户端 MUST 在 `deviceNoNotifierProvider` 更新后发起主页历史 HTTP 拉取
- **AND** `homeHistoryProvider` MUST 反映该宝宝的远端第一页或等价的合并结果（含磁盘缓存 hydrate）
- **AND** MUST NOT 长期保持绑定前空列表或上一宝宝残留列表

#### Scenario: 换绑至不同已有宝宝
- **WHEN** 用户已将本地 `deviceNo` 从 A 绑定/切换为 B（A 非空且 A ≠ B）
- **THEN** 客户端 MUST 作废针对 A 的 in-flight 主页历史加载
- **AND** MUST 拉取 B 对应的历史列表
- **AND** MUST NOT 将 A 的记录 merge 展示为 B 的历史

#### Scenario: 绑定成功仍执行 WS 重连
- **WHEN** 绑定流程在 HTTP bootstrap 之前或并行执行 history WebSocket reconnect
- **THEN** HTTP bootstrap MUST 仍独立执行
- **AND** token 对齐与 WS 行为 MUST 继续符合 `history-ws-token-sync-after-bind` 基线
---
---
---
---
---
---
---
---
---

<!-- migrated-from: device-identity-sync -->

### Requirement: Device-Identity Atomic Persistence
系统在修改 `deviceNo` 时，其内存状态的变更与持久化存储（SharedPreferences）的写入 **MUST** 保持原子性（即内存状态更新必须发生在成功持久化之后）。

#### Scenario: User binds a new baby ID
- **WHEN** 用户触发 `setLocal(deviceNo)` 操作
- **THEN** 系统先完成磁盘写入，待 Future 返回后再更新 `state` 广播给监听者

### Requirement: Device-Identity Consistent Broadcast
系统针对 `deviceNo` 的变化广播 **SHALL** 确保下游监听者（如 WebSocket 模块）获取到的永远是持久化后的有效标识。

#### Scenario: Listening to deviceNo change in HomeScreen
- **WHEN** `deviceNoNotifierProvider` 的 `state` 发生变更
- **THEN** 下游服务直接读取到的 `AsyncData` 值应当与磁盘内的最新数据严格对应

### Requirement: 绑定后 token 与会话 deviceNo 一致 (variant 2)

The system MUST keep the access JWT `device_no` claim consistent with the persisted baby ID after bind, not only SharedPreferences. 系统在宝宝 ID 绑定成功后，**必须**保证 access JWT 内 `device_no` 与持久化宝宝 ID 一致，**不得**仅更新本地 prefs 而不更新会话 token。

#### Scenario: deviceNo 变更触发 WS 重连且 token 对齐

- **WHEN** `deviceNoNotifierProvider` 从空变为非空（绑定成功）
- **THEN** 下游历史 WS 重连**必须**在 token 含最新 `device_no` 后执行
- **AND** 重连时 `_deviceNoGetter` 与 JWT `device_no`**必须**一致

### Requirement: Reliable Identity Validation for Services (variant 2)

Core services (such as WebSocket) MUST read a consistent baby ID **and** use an access token whose JWT `device_no` matches that ID when subscribing to history push. 核心服务（如 WebSocket）在自动重连或建立链路时，**必须**确保读取到的宝宝 ID 与 access JWT 内 `device_no` 一致；**不得**因 Provider 临时 Loading 回滚为 `null`，**不得**在 JWT 仍缺 `device_no` 时发起 WS auth。

#### Scenario: WebSocket reconnect after binding

- **WHEN** 收到 `deviceNo` 变更通知并触发历史 WS 重连
- **THEN** 内部 `_deviceNoGetter` 获取到的必须是刚绑定成功的 ID
- **AND** 使用的 access token **必须**已在本次绑定后 refresh 且含该 `device_no`

#### Scenario: WebSocket reconnect after binding with stale JWT

- **WHEN** 本地 `deviceNo` 已非空但 JWT 仍无 `device_no`
- **THEN** 服务**必须**先 refresh token，**不得**直接发送 WS auth

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: guest-home-routing -->

### Requirement: Cold start SHALL navigate unauthenticated users to home

The client MUST navigate to `/home` after local-only cold start bootstrap completes, regardless of `session.isLoggedIn`. 冷启动在本地 session restore 与主题缓存完成后，无论是否已登录，目标路由 MUST 为 `/home`；不得将未登录用户默认导向 `/login`。

#### Scenario: 未登录冷启动进主页

- **WHEN** 用户未登录且冷启动 bootstrap 完成
- **THEN** App SHALL `go('/home')`，且 SHALL NOT 默认 `go('/login')`

#### Scenario: 已登录冷启动进主页

- **WHEN** 用户已登录且冷启动 bootstrap 完成
- **THEN** App SHALL `go('/home')`（行为与变更前一致）

### Requirement: Router SHALL allow guest access to home trends and settings shell

The `go_router` redirect MUST allow unauthenticated access to `/home`, `/trends`, and `/settings` without redirecting to `/login`. 未登录用户 MUST 可访问 `/home`、`/trends`、`/settings` 壳路由；敏感账号子路由仍须登录门禁。

#### Scenario: 游客访问主页

- **WHEN** 未登录用户位于 `/home` 或冷启动后进入 `/home`
- **THEN** redirect MUST return `null`（不重定向至 `/login`）

#### Scenario: 游客访问趋势与设置

- **WHEN** 未登录用户导航至 `/trends` 或 `/settings`
- **THEN** redirect MUST 允许进入对应页面

#### Scenario: 游客访问敏感设置子路由

- **WHEN** 未登录用户直达 `/settings/bind-baby`、`/settings/change-password` 或 `/settings/feedback`
- **THEN** redirect MUST 重定向至 `/login`

#### Scenario: 已登录用户离开登录页

- **WHEN** 已登录用户位于 `/login` 或 `/register`
- **THEN** redirect MUST 重定向至 `/home`（保持既有行为）
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: guest-session-auth -->

### Requirement: 冷启动 MUST 静默清理无效会话且不得对游客弹过期 Toast

On cold start, when `ensureFreshSession` fails after token restore, the client SHALL sign out locally without showing the「登录已过期，请重新登录」toast if the user has no valid logged-in session. 冷启动路径在 refresh 失败或 refresh token 缺失时 MUST 仅清除本地 session，不得向游客或已失效会话用户弹出过期登录 Toast。

#### Scenario: 残留过期 token 冷启动

- **WHEN** 本地存有已过期 access 且 refresh 失败或 refresh token 为空
- **THEN** App SHALL 在 Splash 阶段静默 `signOut` 并导航至 `/home`
- **AND** App MUST NOT 展示「登录已过期，请重新登录」Toast

#### Scenario: 有效登录冷启动

- **WHEN** 本地 session 可通过 refresh 恢复为有效登录态
- **THEN** App SHALL 保持登录并正常进入 `/home`
- **AND** 行为 MUST 与变更前一致

### Requirement: 公开 UCG 读接口在游客浏览时 MUST 不带 Bearer

When the user is not logged in, public UCG read HTTP calls (recommend feed, post detail, others' profile and posts) SHALL use `withAuthorization: false` so stale local tokens do not trigger 401 refresh chains. 未登录用户浏览公开 UCG 内容时，推荐 Feed、帖子详情、他人主页与帖子列表等读请求 MUST 设置 `withAuthorization: false`，不得附带过期 Bearer。

#### Scenario: 游客加载推荐 Feed

- **WHEN** 未登录用户打开广场推荐 Tab
- **THEN** `GET /feed/recommend` MUST 以无 Bearer 方式请求并成功展示列表
- **AND** App MUST NOT 因本地残留 token 触发 401 与过期 Toast

#### Scenario: 游客打开他人帖子详情

- **WHEN** 未登录用户从推荐流进入帖子详情
- **THEN** 帖子详情请求 MUST 使用 `withAuthorization: false`
- **AND** App MUST NOT 展示过期登录 Toast

#### Scenario: 已登录用户关注与写操作仍鉴权

- **WHEN** 已登录用户请求关注 Feed、我的帖子或执行点赞/评论/发布
- **THEN** 对应请求 MUST 携带 Bearer
- **AND** 鉴权失败时 MUST 允许 refresh 与过期 Toast（见下条需求）

### Requirement: 真实登录态下的鉴权失败 MUST 仍提示重新登录

When the user is actively logged in and an authorized request or WS connect fails after silent refresh with a hard invalid refresh outcome, the client SHALL show「登录已过期，请重新登录」（或等价文案）, sign out, and navigate to `/login`. 用户处于有效登录态且运行中鉴权请求在静默 refresh 仍明确失败时，App MUST 登出、Toast 提示重新登录，并 MUST 导航至 `/login`；不得仅清会话后留在游客可访问的壳路由。

#### Scenario: 已登录发送评论时 token 过期

- **WHEN** 已登录用户发表评论且 access 已失效且 refresh 明确失败
- **THEN** App MUST 展示「登录已过期，请重新登录」Toast
- **AND** App MUST 清除本地 session
- **AND** App MUST 导航至 `/login`

#### Scenario: 已登录喂养主动操作时 WS token 准备失败

- **WHEN** 已登录用户已在主页完成历史初始加载且 WS 建连前 refresh 明确失败
- **THEN** App MUST 展示会话过期或刷新失败 Toast（与现网一致）
- **AND** App MUST 清除本地 session（若尚未清除）
- **AND** App MUST 导航至 `/login`
- **AND** App MUST NOT 将此类失败与游客后台路径同等静默

#### Scenario: 运行中硬登出不得留在游客主页

- **WHEN** 用户曾处于登录态且位于 `/home`（或其它游客可访问壳路由）
- **AND** 运行中发生 refresh 明确无效导致硬登出
- **THEN** App MUST `go('/login')`（或等价导航）
- **AND** App MUST NOT 仅以游客态继续停留在原壳路由作为最终态

### Requirement: 游客或未登录 surface 上后台 WS refresh 失败 MUST 抑制过期 Toast

When the user is not logged in or is browsing guest-only surfaces, background history WS token preparation failures SHALL NOT show the expired-login toast. 未登录或游客浏览场景下，喂养历史 WS 后台 refresh 失败 MUST 静默返回，不得弹出「登录已过期，请重新登录」。

#### Scenario: 游客停留在主页时 WS 后台尝试

- **WHEN** 未登录用户位于 `/home` 且后台逻辑尝试准备 WS access token
- **THEN** App MUST 直接跳过或静默失败
- **AND** App MUST NOT 展示过期登录 Toast

#### Scenario: 游客浏览 UCG 广场时并行 WS 失败

- **WHEN** 未登录用户在 UCG 广场且并行发生的 WS/session 后台刷新失败
- **THEN** App MUST NOT 展示过期登录 Toast
- **AND** 推荐 Feed 展示 MUST 不受影响
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: login-credential-history -->

### Requirement: 客户端必须在本地安全记住最近成功登录的账号密码凭据
The client MUST persist up to five most recently successful username-password login credentials locally, with passwords stored only in platform secure storage.
客户端在账号密码登录成功后，必须将规范化后的 `account` 与对应 `password` 写入本地凭据历史；账号展示顺序最多保留 **5** 条（最近成功者优先、同账号去重）；**密码不得**写入 SharedPreferences 或明文日志，必须写入 `flutter_secure_storage`（iOS Keychain / Android Keystore；Web 使用插件提供的安全存储实现）。

#### Scenario: 账号密码登录成功写入凭据
- **WHEN** 用户通过 `username_login` 成功建立会话
- **THEN** 客户端必须调用凭据 store 更新该账号顺序位置
- **AND** 必须将该账号密码写入 secure storage

#### Scenario: 超过 5 条时淘汰最旧条目
- **WHEN** 写入第 6 个不同账号的成功凭据
- **THEN** 客户端必须仅保留最近 5 个账号的顺序
- **AND** 必须删除被淘汰账号在 secure storage 中的密码键

#### Scenario: 同一账号再次登录成功
- **WHEN** 某账号已在历史中且再次登录成功
- **THEN** 该账号必须移到顺序首位
- **AND** 必须更新 secure storage 中的密码为本次登录所用密码

### Requirement: 登录页必须通过账号框下拉菜单展示并回填历史凭据
The login screen MUST expose saved credentials via a dropdown anchored to the account field and MUST fill both account and password on selection without auto-focusing the password field.
登录页**不得**在账号输入框下方 inline 展示历史账号 Chip 或类似列表；当存在至少一条本地凭据历史时，账号输入框右侧必须展示向下箭头；用户点击箭头后必须在输入框附近弹出小菜单（视觉风格须对齐登录页：米色底、圆角约 14、棕色系文字），列出历史账号供选择；选中某条后必须同时回填账号与密码输入框，**不得**自动将焦点移至密码框。

#### Scenario: 无历史时不展示箭头
- **WHEN** 本地凭据历史为空
- **THEN** 账号输入框不得展示下拉箭头
- **AND** 页面不得展示「最近账号」类 inline 列表

#### Scenario: 有历史时弹出菜单并回填
- **WHEN** 本地存在凭据历史且用户点击账号框右侧箭头
- **THEN** 必须在输入框附近弹出菜单并列出历史账号（最多 5 条）
- **AND** 用户选中某账号后必须回填账号与密码字段
- **AND** 不得自动聚焦密码输入框

#### Scenario: 历史条目无本地密码时仅回填账号
- **WHEN** 用户选中一条仅有账号顺序、secure storage 无密码的条目（例如自 v1 迁移或改密后尚未重新登录）
- **THEN** 客户端必须回填账号
- **AND** 密码框必须置空或保持用户可编辑状态，不得填入过期密码

#### Scenario: 键盘顶栏桥接已 attach 时同步 draft
- **WHEN** 用户通过菜单回填且账号或密码框当前 attach 了 `keyboardInputBridgeController`
- **THEN** 回填后必须同步更新桥接 draft，使顶栏显示与输入框一致

### Requirement: 改密与注销必须使本地凭据与服务器状态一致
The client MUST invalidate or remove locally stored credentials when the user changes password or deactivates the account.
改密成功并强制重新登录前，必须清除该账号在 secure storage 中的密码（账号可仍保留在顺序列表中）；用户注销账户成功后，必须移除该账号在顺序列表与 secure storage 中的全部本地条目；切换账号（清 session 返回登录）**不得**清除凭据历史 store。

#### Scenario: 改密成功后清除本地密码
- **WHEN** 用户在改密页成功修改密码并即将 signOut 跳转登录页
- **THEN** 客户端必须删除该账号在 secure storage 中的密码
- **AND** 跳转登录页时仍可通过 query 预填账号但不得回填旧密码

#### Scenario: 注销成功后移除凭据条目
- **WHEN** 用户完成账户注销且本地 profile 含非空 `account`
- **THEN** 客户端必须从历史顺序与 secure storage 中移除该账号

#### Scenario: 切换账号保留凭据历史
- **WHEN** 用户在账号管理中选择切换账号并清本地会话
- **THEN** 客户端不得清除凭据历史 store 中的条目

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: login-device-no -->

### Requirement: 胖宝号默认登录

The system SHALL present device-number (“胖宝号”) login as the primary and default login path on the login screen and SHALL submit the trimmed value as `device_no` to `POST /device/app/api/device_login`. 登录页必须将「胖宝号登录」作为主路径展示（含输入框与主操作按钮），用户提交前必须对输入做 trim；必须调用网关 `POST /device/app/api/device_login`，JSON 请求体字段名为 **`device_no`**，值为用户输入的胖宝号。

#### Scenario: 用户使用胖宝号登录成功

- **WHEN** 用户输入非空胖宝号并点击主登录按钮且网关返回成功信封
- **THEN** 系统必须持久化 access/refresh token（与现有会话模型一致），按需写入本地 `deviceNo`，并进入应用主流程（与现有登录成功导航一致）

#### Scenario: 网关业务失败

- **WHEN** 网关返回业务错误（如 `code != 0`）
- **THEN** 系统必须向用户展示服务端 `message`（或等价 Toast），且不得错误地标记为已登录

### Requirement: 微信登录入口未开放提示

The system SHALL keep a visible WeChat login entry but SHALL NOT initiate WeChat authorization, web OAuth redirect, or WeChat gateway login when the user activates that entry; it SHALL only notify with the exact text: `当前功能未开放`. 登录页可保留「微信登录」控件，但用户点击时必须仅提示固定文案「当前功能未开放」，不得调用 fluwx、不得跳转微信网页授权、不得请求 `POST /device/app/api/login`。

#### Scenario: 用户点击微信登录

- **WHEN** 用户点击微信登录按钮
- **THEN** 系统必须展示「当前功能未开放」且不得发起任何微信相关网络或 SDK 流程

### Requirement: Web 登录页不与微信自动登录耦合

The system SHALL NOT auto-complete login using a pending WeChat web OAuth code while WeChat login is disabled for users. 在关闭微信登录能力期间，登录页不得因 sessionStorage 等处的待处理微信 code 而自动调用原微信登录成功路径；若检测到残留待处理 code，应提示用户使用胖宝号或静默忽略（具体实现以 tasks 为准），且不得进入已登录态。

#### Scenario: Web 从旧回调返回带 code

- **WHEN** Web 端存在历史 OAuth 回调写入的待处理微信 code
- **THEN** 系统不得自动完成微信网关登录；用户仅能通过胖宝号登录进入应用

### Requirement: Android APK 下载至应用缓存

The system SHALL on Android download the APK from the version API `download_url` (or equivalent) into an app-writable cache or temporary directory before install and SHALL NOT rely on external-browser download as the sole install path for the in-app update flow. 在 Android 上，应用内更新流程必须先将 APK 从接口提供的 HTTPS（或约定）URL **下载到应用私有缓存/临时目录**（不得依赖用户手动从浏览器下载作为唯一路径），下载完成后再进入安装步骤。

#### Scenario: 用户确认 Android 更新且 URL 合法

- **WHEN** 用户在更新对话框确认更新且 `download_url` 为有效 http(s) 地址
- **THEN** 系统必须发起下载并在本地生成可读的 APK 文件供后续安装步骤使用

#### Scenario: 下载失败或磁盘不足

- **WHEN** 下载中断或写入失败
- **THEN** 系统必须向用户展示失败原因或通用错误提示，并允许用户重试（若 UI 提供重试）

### Requirement: Android 调起系统安装

The system SHALL initiate installation via Android-supported mechanisms (e.g. `FileProvider` + `ACTION_VIEW` with grant URI permission) and SHALL declare required manifest entries for target SDK. Android 安装步骤必须通过系统支持的 `content://` URI（如 **FileProvider**）与 **`Intent.ACTION_VIEW`**（类型 `application/vnd.android.package-archive`）等方式调起 **PackageInstaller** 流程，并在 Manifest 中声明 **FileProvider** 与安装相关权限（含按需的 **REQUEST_INSTALL_PACKAGES** 或跳转设置授权）。

#### Scenario: 下载完成后发起安装

- **WHEN** APK 文件已完整写入应用缓存且系统允许本应用发起安装
- **THEN** 系统必须调起系统安装界面

#### Scenario: 系统拒绝安装权限

- **WHEN** 系统策略禁止当前应用安装未知来源包或用户未授权
- **THEN** 系统必须提示用户前往系统设置开启相应权限或「允许此来源」后重试，且不得崩溃

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: session-device-and-user -->

### Requirement: 微信登录与用户体系

The system SHALL use WeChat as the only login method; Web and App MUST share the same user system and the same backend identity. OAuth authorization and code-to-token exchange SHALL be encapsulated by the server; the mobile/Web client only invokes the login entry provided by the product/backend documentation. 客户端不得在 OpenSpec 中硬编码未公开的 OAuth path。

#### Scenario: 同一用户跨端

- **WHEN** 用户分别在 Web 与 App 完成微信登录
- **THEN** 后端必须将其识别为同一用户体系下的身份（具体 unionid/openid 策略由服务端实现）

### Requirement: access_token 与 refresh 静默续期

The client SHALL attach `access_token` to protected API calls as agreed with the server (e.g. header); the system MUST support refresh-token-based silent renewal before access token expiry. 续期失败时的处理（清会话、回登录）由实现阶段在 `design` 补充；本需求要求 **必须具备静默续期能力**。

#### Scenario: 受保护接口携带凭证

- **WHEN** 客户端调用需要登录的 REST 接口
- **THEN** 请求必须携带当前有效的访问凭证（形式由与服务端约定为准）

### Requirement: 登出不调用服务端

The client SHALL clear local session and tokens on user sign-out without calling a server sign-out API. 产品已确认登出 **不需要** 调用服务端接口。

#### Scenario: 本地登出

- **WHEN** 用户确认登出或切换账号
- **THEN** 客户端必须清除本地会话状态且不得依赖服务端登出接口成功

### Requirement: 用户详情与 deviceNo 映射

The client SHALL call `GET /device/wx/api/detail` and map the returned `device_no` field to the in-app canonical field **`deviceNo` (string)** for all downstream API usage. 若 `device_no` 缺失或为空，客户端必须视为 **尚未绑定宝宝**（与「无有效 deviceNo」等价）。

#### Scenario: 映射 device_no

- **WHEN** `data` 中包含 `"device_no":"D202405080001"`
- **THEN** 客户端内部必须使用 `deviceNo == "D202405080001"` 参与后续 `deviceNo` Query/Body

### Requirement: 绑定与创建宝宝

The client SHALL support binding an existing baby with **POST** `/device/profile/api/bindwx` where **`data` 入参**（即请求体在业务层）包含 `deviceNo`. The client SHALL support creating a baby with **POST** `/device/profile/api/auto_save` with **`birthday`** and **`sex`** in `data`; the server response `data` MUST include the assigned **`deviceNo`** and this operation SHALL imply binding. 创建接口 **不得** 要求客户端预先传入 `deviceNo`。

#### Scenario: 绑定已有宝宝

- **WHEN** 用户输入已有宝宝 ID 并确认绑定
- **THEN** 客户端必须调用 `bindwx` 且请求体携带该 `deviceNo`

#### Scenario: 创建新宝宝

- **WHEN** 用户填写生日与性别并提交创建
- **THEN** 客户端必须调用 `auto_save` 且仅传 `birthday` 与 `sex`；成功后必须持久化返回的 `deviceNo` 供后续接口使用

### Requirement: 登录成功不等于可调用业务接口

The system SHALL treat WeChat login success and possession of `access_token` as insufficient for business APIs until a valid **`deviceNo`** is available (from user detail or after bind/create). 客户端必须在 **已登录但未绑定** 时引导用户前往绑定流程；在未登录时引导登录。

#### Scenario: 已登录未绑定拦截

- **WHEN** 用户已登录但 `deviceNo` 无效或为空
- **THEN** 客户端不得将需要 `deviceNo` 的接口当作已成功配置；必须展示「请绑定宝宝信息」类引导并支持跳转绑定

### Requirement: 默认进入主页与历史失败文案

The app SHALL allow entering the home screen for both logged-in and logged-out states as product default. When the history list request fails for a user who is **not logged in**, the UI SHALL still show the copy **「请绑定宝宝信息」**, and tapping that entry SHALL navigate to the **login** flow. When the user is **logged in but not bound**, a failed history list SHALL show **「请绑定宝宝信息」** and SHALL navigate the user to **baby binding**. 文案由产品固定为上述字符串（若需 i18n 后续变更）。

#### Scenario: 未登录历史失败点击

- **WHEN** 未登录且历史列表请求失败并展示「请绑定宝宝信息」
- **THEN** 用户点击该提示或入口后必须跳转至登录

#### Scenario: 已登录未绑定历史失败点击

- **WHEN** 已登录但未绑定且历史列表请求失败并展示「请绑定宝宝信息」
- **THEN** 用户点击后必须跳转至绑定宝宝信息流程

### Requirement: 点击事件范围与未登录拦截

For users who are **not logged in**, taps on **a history row**, **voice recording control**, or **send natural-language text** SHALL show a dialog or equivalent prompting login; non-interactive areas MAY show placeholders. 已登录未绑定时，上述交互必须引导 **绑定宝宝**（与历史失败跳转策略一致）。

#### Scenario: 未登录点击语音或发送

- **WHEN** 未登录用户点击语音录制或发送文案
- **THEN** 客户端必须拦截并弹框或等效提示前往登录，且不得发起 `/voice/text/chat` 请求

### Requirement: 设置页宝宝信息占位

When the user is **not logged in**, the settings screen baby profile section SHALL show placeholders instead of editable real profile fields. 已登录后的展示与编辑跳转行为由现有「设置中心 / 编辑宝宝页」产品继续演进，但至少须与「是否已绑定 deviceNo」一致且不展示伪造服务端数据。

#### Scenario: 未登录设置占位

- **WHEN** 用户未登录并打开设置中心
- **THEN** 宝宝信息区域必须展示占位符而非真实宝宝档案编辑表单

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: user-account-profile -->

### Requirement: 客户端必须在已登录态拉取用户账号 profile
The client SHALL fetch the authenticated user account profile from `GET /device/app/api/user/profile` (Bearer) and expose `account` and `isWxBound` to account-management UI.

客户端在 Bearer 会话下必须调用 `GET /device/app/api/user/profile`，解析响应 `data` 中的 `account`（string，纯微信用户为空）与 `isWxBound`（boolean），并供账号管理与改密页读取。

#### Scenario: 已登录用户拉取 profile 成功
- **WHEN** 用户已登录且客户端请求 `GET /device/app/api/user/profile`
- **THEN** 客户端必须使用 Bearer 鉴权调用该接口
- **AND** 必须解析并暴露 `account` 与 `isWxBound` 供 UI 条件渲染

#### Scenario: 未登录时不得调用 profile
- **WHEN** 本地无有效 access token
- **THEN** 客户端不得发起 `GET /device/app/api/user/profile`
- **AND** 账号管理相关 UI 不得展示（由路由/登录态拦截）

#### Scenario: profile 请求失败
- **WHEN** `GET /device/app/api/user/profile` 返回业务错误或网络错误
- **THEN** 客户端必须向用户展示可读错误提示
- **AND** 不得崩溃；账号管理 Sheet 应允许用户关闭

#### Scenario: 纯微信用户 account 为空
- **WHEN** profile 返回 `isWxBound == true` 且 `account` 为空字符串或 null
- **THEN** 客户端必须将 `account` 规范化为空
- **AND** 账号管理 UI 不得展示「修改密码」入口

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: user-deactivation -->

### Requirement: 注销确认需手动输入文本
为了防止用户误操作导致账号被永久删除，系统在执行注销逻辑前，**MUST** 要求用户在确认对话框中手动输入指定的短语“确定注销”。如果输入内容不匹配，确认按钮应处于禁用状态。

#### Scenario: 用户输入错误或未输入时点击确认
- **WHEN** 用户在注销确认框中输入“退出”或保持为空。
- **THEN** “确认注销”按钮应当保持禁用状态或点击后提示输入不匹配，流程不继续。

#### Scenario: 用户输入正确短语后确认
- **WHEN** 用户在确认框中输入“确定注销”并点击确认。
- **THEN** 系统进入下一步调用服务端注销接口的逻辑。

### Requirement: 调用服务端永久注销接口
系统 **MUST** 调用 `/device/app/api/user/deactivate` 接口发起账号销毁请求。该请求 **MUST** 使用 `POST` 方法，并且 **MUST** 包含当前用户的 Authorization 令牌。

#### Scenario: 成功发起注销请求
- **WHEN** App 发送 POST 请求至 `/device/app/api/user/deactivate`，Header 携带有效的 Bearer Token。
- **THEN** 服务端应解析此 Token 并标记该账号为待销毁状态。

### Requirement: 错误处理与状态保持
若注销接口调用失败（网络错误、HTTP 非 200、或业务返回码非 0），系统 **MUST** 中断注销流程。系统 **SHALL NOT** 清除本地会话状态或退出登录，以确保用户能在修复问题后重试，并意识到账号尚未被注销。

#### Scenario: 注销接口返回失败
- **WHEN** 请求注销接口返回错误（如 500 系统错误）。
- **THEN** 系统弹出 Toast 提示“注销连接失败，请重试”，并在当前页面停留，不对本地 Session 执行任何清理。

### Requirement: 成功后的本地清理与跳转
只有在注销接口返回业务成功（code=0）后，系统 **MUST** 清理本地所有敏感信息（包括 Access Token, Refresh Token, Device No, Sign-in Channel），并 **MUST** 将用户导航回初始首页。

#### Scenario: 注销成功
- **WHEN** 服务端返回成功响应（code=0）。
- **THEN** App 自动执行 `SessionController.signOut()` 及相关清理，并重定向至首页。

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: username-account-management -->

### Requirement: 客户端必须支持用户名账号注册与业务登录校验接口
The client SHALL support username registration; the business login endpoint MAY remain in the repository but MUST NOT be exposed in production UI.

客户端必须支持 `POST /device/app/api/user/username/register` 及与主登录一致的账号密码规范化；`POST /device/app/api/user/username/login` 可保留于仓储层供联调，但生产 UI 不得暴露「业务登录校验」入口。

#### Scenario: 注册新账号成功
- **WHEN** 用户提交合法 `account` 与 `password`
- **THEN** 客户端必须调用 `POST /device/app/api/user/username/register`
- **AND** 成功后必须给出成功反馈并允许继续登录流程

### Requirement: Bearer 账号管理接口必须在已登录态可用
The client MUST expose authenticated change-password and WeChat-bind user flows; bind-device and create-username MUST NOT appear in account-management UI.

客户端在 Bearer 会话下必须支持用户可见的改密（`/user/username/change_password`）与绑微信（`/user/username/bindwx`）；不得在账号管理 UI 暴露绑定设备号或补齐用户名密码。

#### Scenario: 已登录用户修改密码
- **WHEN** 用户在改密页提交旧密码与新密码
- **THEN** 客户端必须调用 `POST /device/app/api/user/username/change_password`（Bearer）
- **AND** 成功后必须清除会话并导航至登录页预填 `account`

#### Scenario: 已登录用户绑定微信
- **WHEN** 用户通过 OAuth 提交 `jsCode` 与 `platform`
- **THEN** 客户端必须调用 `POST /device/app/api/user/username/bindwx`（Bearer）
- **AND** 成功后不得改变当前 token 持久化状态（直至用户主动登出或改密重登）

### Requirement: 登录渠道状态必须兼容新增账号密码路径
The sign-in channel model MUST support username login while keeping backward compatibility.
客户端登录渠道状态必须新增 `username` 语义；历史 `device`、`wechat`、`unknown` 读取兼容保持不变，并确保新增路径不会误写 `device` 渠道。

#### Scenario: 用户通过账号密码登录成功
- **WHEN** `username_login` 建会话成功
- **THEN** 客户端必须将登录渠道写为 `username`
- **AND** 后续读取必须可用于资料保存分支判断

#### Scenario: 读取历史旧版本渠道值
- **WHEN** 本地存在 `device`、`wechat` 或空值
- **THEN** 客户端必须保持既有解析行为不变
- **AND** 不得因新增 `username` 破坏旧会话恢复

### Requirement: 账号管理必须使用玻璃 BottomSheet 集中展示生命周期操作
The account management entry MUST present switch-account, deregister, conditional change-password, and conditional WeChat bind actions inside a glassmorphism bottom sheet.

设置页在已登录态必须提供单一「账号管理」入口；点击后必须通过 `showGlassAdaptiveBottomSheet`（或等价玻璃 overlay 入口）展示操作列表。切换账号与注销账户必须从设置页顶层移入该 Sheet。Sheet 内文字 MUST 使用 `historyEditGlassTextColor` / `historyEditGlassLabelColor`（或等价 token）。

#### Scenario: 打开账号管理 Sheet
- **WHEN** 已登录用户在设置页点击「账号管理」
- **THEN** 客户端必须展示玻璃 BottomSheet
- **AND** MUST NOT 使用实心 Material bottom sheet 作为可见面板

#### Scenario: Sheet 展示切换账号与注销
- **WHEN** 账号管理 Sheet 打开
- **THEN** 必须包含「切换账号」与「注销账户」操作项
- **AND** 设置页顶层 MUST NOT 再独立展示这两项

#### Scenario: 打开 Sheet 时刷新 profile
- **WHEN** 账号管理 Sheet 即将展示
- **THEN** 客户端必须拉取或刷新 `user/profile`
- **AND** 根据 `account` 与 `isWxBound` 条件渲染改密与微信项

### Requirement: 修改密码必须使用独立页面并在成功后强制重新登录
The change-password flow MUST use a dedicated screen showing read-only `account`, and MUST force re-login with prefilled account after success.

当 `profile.account` 非空时，账号管理 Sheet 必须展示「修改密码」；点击后必须 `push` 至独立改密页。改密页必须只读展示当前 `account`（不可编辑），并提供旧密码、新密码输入。改密 API 成功后必须清除会话 token、保留本地宝宝与历史缓存，并导航至 `/login?account={account}`；登录页必须预填该账号。

#### Scenario: 有 account 时展示改密入口
- **WHEN** `profile.account` 非空
- **THEN** 账号管理 Sheet 必须展示「修改密码」
- **WHEN** `profile.account` 为空
- **THEN** MUST NOT 展示「修改密码」

#### Scenario: 改密页展示当前账号
- **WHEN** 用户进入改密页
- **THEN** 必须只读展示 `profile.account`
- **AND** 用户不得在该页修改账号字段

#### Scenario: 改密成功后强制重登
- **WHEN** `POST /device/app/api/user/username/change_password` 成功
- **THEN** 客户端必须清除 access/refresh token（signOut）
- **AND** MUST NOT 清除本地 `deviceNo`、宝宝 profile prefs、历史缓存（与「切换账号」全量清理区分）
- **AND** 必须导航至登录页并预填 `account` query 参数
- **AND** 必须提示用户密码已修改、请重新登录

### Requirement: 绑定微信必须由 OAuth 获取 code 且已绑定不可改绑
WeChat binding in account management MUST use platform OAuth to obtain `jsCode`; bound users MUST see a read-only state without rebind.

当 `profile.isWxBound == false` 时，Sheet 必须展示可点击的「绑定微信」；点击后必须调起微信 OAuth（`WeChatAuthClient.obtainWxCode()` 或 Web 等价流程）取得 `code`，并调用 `POST /device/app/api/user/username/bindwx`（Bearer）。成功后必须展示玻璃确认对话框提示绑定成功，并刷新 profile。当 `isWxBound == true` 时必须展示「已绑定微信」且不可点击、不可改绑。

#### Scenario: 未绑定微信时发起 OAuth 绑定
- **WHEN** `isWxBound == false` 且用户点击「绑定微信」
- **THEN** 客户端必须调起微信授权获取 `code`
- **AND** 必须调用 `bindUsernameWx` 提交 `jsCode` 与 `platform`
- **AND** MUST NOT 要求用户手动输入 `jsCode`
- **AND** 成功后必须弹框提示「绑定微信账号成功」（或等价产品文案）

#### Scenario: 用户取消微信授权
- **WHEN** 用户在 OAuth 流程中取消
- **THEN** 客户端必须轻量提示（如 Toast）已取消
- **AND** MUST NOT 展示技术堆栈或联调向错误

#### Scenario: 已绑定微信只读展示
- **WHEN** `isWxBound == true`
- **THEN** Sheet 必须展示「已绑定微信」
- **AND** 该项 MUST NOT 可点击或提供改绑入口

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: username-password-auth -->

### Requirement: 登录页必须提供微信与账号密码双入口
The login surface MUST provide username-password sign-in; WeChat sign-in MUST be shown only when WeChat is installed; on iOS Sign in with Apple MUST be provided when WeChat sign-in is offered.
登录页必须提供账号密码登录入口并保留隐私协议入口；微信登录入口须在检测到已安装微信时展示，未安装微信时必须隐藏（见 `ios-wechat-login-visibility`）。在 iOS 上当展示微信登录时，必须同时提供 Sign in with Apple 入口。不得再限制为单一微信登录方式。

#### Scenario: 未登录用户进入登录页（已安装微信）
- **WHEN** 用户访问 `/login` 且 `isWeChatInstalled` 为 `true`
- **THEN** 页面必须可见微信登录按钮与账号密码表单入口
- **AND** 页面必须展示用户协议与隐私政策入口
- **AND** 在 iOS 上必须同时可见 Sign in with Apple 按钮

#### Scenario: 未登录用户进入登录页（未安装微信，iOS）
- **WHEN** 用户在 iOS 设备访问 `/login` 且 `isWeChatInstalled` 为 `false`
- **THEN** 页面不得展示微信登录按钮
- **AND** 页面必须可见 Sign in with Apple 按钮与账号密码表单入口
- **AND** 页面必须展示用户协议与隐私政策入口

#### Scenario: 登录页发起账号密码登录
- **WHEN** 用户输入账号与密码并点击账号登录
- **THEN** 客户端必须调用 `POST /device/app/api/username_login` 完成交互式建会话
- **AND** 成功后必须沿用现有会话成功链路（持久化 token、刷新 `deviceNo`、进入主页）

### Requirement: 账号字段必须在提交前规范化并校验
The client SHALL normalize and validate account/password before username login submission.
客户端在发起账号登录或注册前，必须对 `account` 执行 `trim + lowercase`，并校验仅允许 `a-z0-9_` 且长度为 `4-32`；`password` 长度必须为 `6-64`。

#### Scenario: account 含空格与大写
- **WHEN** 用户输入 `"  Test_User  "` 并提交
- **THEN** 客户端必须按 `test_user` 发送到服务端
- **AND** 本地校验通过时才允许发起请求

#### Scenario: account 不符合规则
- **WHEN** 用户输入 `ab` 或 `abc-1`
- **THEN** 客户端不得发起登录请求
- **AND** 必须展示账号规则错误提示（4-32 位，仅 `a-z0-9_`）

#### Scenario: password 长度不符合规则
- **WHEN** 用户输入少于 6 位或超过 64 位密码并提交
- **THEN** 客户端不得发起登录请求
- **AND** 必须展示密码长度错误提示

### Requirement: 用户名登录必须建立与微信一致的会话语义
The system MUST persist session data from username login in the same way as WeChat login.
当 `POST /device/app/api/username_login` 返回成功时，客户端必须解析并持久化 `accessToken` 与 `refreshToken`，并按返回值更新 `deviceNo` 与登录状态，语义与微信登录一致。

#### Scenario: username_login 返回完整会话数据
- **WHEN** 接口返回 `accessToken`、`refreshToken`、可选 `deviceNo`
- **THEN** 客户端必须持久化 token 并更新会话为已登录
- **AND** 若 `deviceNo` 为空，客户端必须清理本地 `deviceNo` 缓存以维持状态一致

#### Scenario: username_login 响应缺少 token
- **WHEN** 接口业务成功但缺少 `accessToken` 或 `refreshToken`
- **THEN** 客户端必须视为失败并提示错误
- **AND** 不得错误进入已登录状态

### Requirement: 账号密码登录成功必须更新本地凭据历史
The client MUST update local credential history after a successful username-password login before navigating away from the login flow.
当 `POST /device/app/api/username_login` 成功并完成既有会话语义（持久化 token 等）后、进入主页之前，客户端必须调用凭据历史 store 记录本次使用的规范化账号与密码；该行为须与 `login-credential-history` 能力中定义的条数上限与安全存储规则一致。

#### Scenario: 登录成功链路写入凭据
- **WHEN** 用户在登录页提交合法账号密码且 `username_login` 成功
- **THEN** 客户端必须在 `context.go('/home')`（或等价进主页导航）之前完成凭据历史写入
- **AND** 写入失败不得阻止进入已登录态（可记录 debug 日志，但不得崩溃）

#### Scenario: 微信登录不得写入账号密码凭据历史
- **WHEN** 用户仅通过微信登录成功
- **THEN** 客户端不得向账号密码凭据历史 store 写入条目

---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: wechat-oauth-login -->

### Requirement: 客户端 MUST 通过微信开放平台能力获取 wxCode 并完成网关登录

The client SHALL obtain a valid WeChat authorization `code` (used as `wxCode` for the gateway) through platform-appropriate means before calling `POST /device/app/api/login`, except when an explicit development override is configured.

应用在调用网关 `POST /device/app/api/login` 之前，必须通过各平台适用的微信开放平台授权流程取得临时 `code`（作为请求体中的 `wxCode`）；仅在显式配置了开发用覆盖（如 `WX_LOGIN_CODE`）且未启用生产取码路径时，才允许跳过 SDK/OAuth。

#### Scenario: Android 成功取码并登录

- **WHEN** 用户在 Android 设备上点击「微信登录」且已完成微信 SDK 注册与拉起授权，用户同意授权  
- **THEN** 应用获得 `wxCode` 并成功调用网关登录接口，会话令牌与 `deviceNo`（若有）按现有逻辑持久化

#### Scenario: iOS 成功取码并登录

- **WHEN** 用户在 iOS 设备上点击「微信登录」且 Universal Link / URL Scheme 配置正确，用户同意授权  
- **THEN** 应用获得 `wxCode` 并成功完成网关登录与会话持久化

#### Scenario: Web 网页授权成功

- **WHEN** 用户在 Web 上点击「微信登录」且 `redirect_uri` 已在开放平台登记，用户完成网页授权重定向回应用  
- **THEN** 应用从回调参数读取 `code` 作为 `wxCode` 并成功完成网关登录

#### Scenario: 用户取消或授权失败

- **WHEN** 用户在微信授权界面取消，或 SDK 返回业务错误  
- **THEN** 应用 MUST 向用户展示可理解提示（如 Toast），且不得写入错误 token 或覆盖有效会话

### Requirement: 应用 MUST NOT 在客户端仓库中嵌入微信 AppSecret

The application MUST NOT bundle WeChat `AppSecret` or equivalent server-only credentials in source code, `--dart-define` defaults, or committed config files.

任何构建产物与仓库源码中不得包含微信 `AppSecret` 或等价仅服务端持有的密钥；`dart-define` 默认值与已提交配置文件中亦不得出现。

#### Scenario: 代码审查与构建检查

- **WHEN** 审查人员检查本仓库与 CI 构建日志  
- **THEN** 未发现 AppSecret 明文；客户端仅包含 AppId、合法回调路径等非机密配置

### Requirement: 登录入口 SHALL 在取码不可用时给出明确指引

The login UI SHALL surface a clear message when WeChat SDK/OAuth is unavailable (e.g., misconfiguration, Web not HTTPS, plugin not registered).

当微信 SDK 未注册、缺少 AppId、Web 非安全上下文或未配置回调等导致无法取码时，登录入口 MUST 提示用户或开发者检查配置，而非无响应或仅静默失败。

#### Scenario: 缺少必要配置

- **WHEN** 未配置微信 AppId（或等价必选参数）用户点击登录  
- **THEN** 界面或 Toast 给出与配置相关的错误说明，且不发起无效的网关请求

---
---
---
---
---
---
---
---
---

### Requirement: WeChat OAuth login SHALL remain the App primary path

App fluwx login MUST continue using OAuth2 authorization code flow per existing `wechat-oauth-login` capability. Mini program login is an additional `platform` branch on device-service, not a replacement for App OAuth.

App fluwx OAuth 仍为主路径；小程序为 device login 新增分支。

#### Scenario: App OAuth 不受影响

- **WHEN** App 用户经 fluwx 授权登录

- **THEN** 流程 SHALL 与 v2.0.3 基线一致
- **AND** MUST NOT 要求 `platform=miniprogram`

### Requirement: Device login SHALL accept miniprogram platform with jscode2session

`POST /device/app/api/login` MUST accept `platform: "miniprogram"` with `code` from `wx.login`. The server MUST exchange the code via WeChat mini program `jscode2session`, resolve `unionid`, and issue JWT identical in shape to App fluwx OAuth login. Invalid or expired codes MUST return 401 with clear error envelope.

device login MUST 支持 `platform=miniprogram` 与 jscode2session，unionid 与 App 一致。

#### Scenario: 小程序合法 code 登录

- **WHEN** 请求体为 `{ "platform": "miniprogram", "code": "<valid>" }`

- **THEN** 响应 SHALL 含 access token 与 refresh 机制（与 App 一致）

#### Scenario: 无效 code 拒绝

- **WHEN** `code` 无效或过期

- **THEN** 服务端 SHALL 返回 401
---
---
---
---
---
---
---
---
---
---

<!-- migrated-from: wechat-only-sign-in -->

### Requirement: 登录页仅提供微信登录入口
The login entry MUST expose WeChat sign-in as the only interactive sign-in method.
登录页必须仅展示微信登录入口，不得再展示胖宝号输入框、设备号登录按钮，或任何引导用户通过设备号完成登录的文案。

#### Scenario: 打开登录页时仅看到微信登录
- **WHEN** 未登录用户进入 `/login`
- **THEN** 页面只提供微信登录入口与必要的隐私政策入口
- **AND** 页面不得出现胖宝号输入框、设备号提交按钮或“默认使用胖宝号登录”等说明

#### Scenario: Web 登录页不再清理微信授权结果并提示设备号登录
- **WHEN** Web 用户从微信 OAuth 回调返回登录页且本地存在待消费的微信授权结果
- **THEN** 登录页不得清空该授权结果并提示“请使用胖宝号登录”
- **AND** 页面必须允许该授权结果继续用于微信登录流程

### Requirement: 微信登录必须成为唯一交互式建会话路径
The client SHALL use WeChat authorization as the only interactive sign-in path.
客户端必须以 `AuthRepository.signInWithWeChat()` 作为唯一交互式登录路径；当微信授权成功且网关返回有效 token 时，系统必须建立会话、持久化 token、刷新 `deviceNo` 缓存并进入主页。

#### Scenario: 微信登录成功后进入主页
- **WHEN** 用户在登录页完成微信授权且 `POST /device/app/api/login` 返回有效 `accessToken` 与 `refreshToken`
- **THEN** 客户端必须持久化会话并更新后续业务所需的 `deviceNo` 本地状态
- **AND** 客户端必须完成登录后跳转到主页而不是停留在登录页

#### Scenario: 微信授权失败时展示微信相关错误
- **WHEN** 微信授权被取消、未安装微信、缺少微信配置，或网关登录失败
- **THEN** 客户端必须向用户展示与微信登录相关的明确错误提示
- **AND** 提示内容不得再要求用户改用胖宝号登录

### Requirement: 设备号登录能力必须从客户端产品面移除
The client MUST remove device-number sign-in from the exposed product behavior.
客户端必须移除设备号登录这一产品能力，不得再通过页面交互、公开仓储接口或用户文档鼓励或支持用户使用 `POST /device/app/api/device_login` 完成登录。

#### Scenario: 用户文档与界面不再声明设备号登录是当前方式
- **WHEN** 用户查看登录页说明或 README 中的登录说明
- **THEN** 文档和界面必须声明当前支持微信登录
- **AND** 不得把胖宝号登录描述为默认、推荐或可用的当前登录方式

#### Scenario: 历史数据字段仍可继续使用
- **WHEN** 微信登录成功后的业务响应继续返回 `deviceNo` 供历史、画像或绑定功能使用
- **THEN** 客户端仍可把 `deviceNo` 作为后续业务标识使用
- **AND** 这不得被视为仍然保留了设备号登录能力
---
---
---
---
---
---
---
---
---
---
---
---
---
---

### Requirement: 冷启动无效会话清理 MUST NOT 因本变更强制进登录页

Cold-start silent cleanup of invalid residual tokens SHALL remain navigate-to-`/home` without expired-login toast or forced `/login`. 冷启动路径在 Splash 阶段因 refresh 失败或 refresh 缺失而静默清会话时，MUST 仍导航至 `/home`，MUST NOT 因本变更改为强制 `/login`，MUST NOT 弹出「登录已过期，请重新登录」。

#### Scenario: 冷启动残留过期 token

- **WHEN** 冷启动 Splash 恢复本地过期 access 且 refresh 失败或 refresh token 为空
- **THEN** App SHALL 静默 `signOut` 并导航至 `/home`
- **AND** App MUST NOT 导航至 `/login` 作为该路径的默认结果
- **AND** App MUST NOT 展示「登录已过期，请重新登录」Toast

### Requirement: 瞬时 refresh 失败 MUST NOT 强制进登录页

When silent refresh fails with a transient (retryable) outcome rather than an explicitly invalid refresh token, the client MUST NOT hard sign-out solely for that reason and MUST NOT navigate to `/login`. 静默 refresh 仅因网络/5xx 等瞬时失败时，App MUST NOT 因此硬登出并强制进登录页。

#### Scenario: 网络抖动导致 refresh 瞬时失败

- **WHEN** 已登录用户触发 refresh 且结果为瞬时失败（非 refresh 明确无效）
- **THEN** App MUST NOT 仅因此导航至 `/login`
- **AND** App MUST NOT 将瞬时失败与硬登出路径同等处理
