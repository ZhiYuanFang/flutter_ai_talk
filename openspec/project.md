# 项目上下文

本文件是仓库 **唯一** AI / OpenSpec 项目入口（Cursor 规则与 `openspec/config.yaml` 均指向此处）。**不再维护** 根目录 `AGENTS.md`。行为级 MUST 以 `openspec/specs/<domain>/spec.md` 为准；下文只提供名片、布局与短指针。

## 项目目标

胖宝（`pangbao_app`）Flutter 客户端，覆盖 iOS / Android / Web。业务含喂养历史、UCG 社交、胖宝诊疗、设备登录等。后端联调见兄弟仓 `go_ai_talk`。

## 技术栈

- Flutter / Dart（Riverpod、go_router）
- Android：Kotlin、`china_push`（厂商通道）、R8 / ProGuard
- iOS：APNs、Xcode 签名与 TestFlight
- OpenSpec CLI 2.1.x（`spec-driven`：proposal → specs → design → tasks）

## OpenSpec 布局

- **真相**：`openspec/specs/<domain>/spec.md`（十八域，见下）。
- **变更**：`openspec/changes/<change-id>/`；delta 位于 `changes/<id>/specs/<domain>/spec.md`。
- **归档**：合并 delta 进主规格（若实现阶段已写妥主规格可 `--skip-specs`），然后 **删除**该 change 目录；默认 **不保留** `openspec/changes/archive/`。
- **制品语言**：简体中文；每条 `### Requirement` 须含英文 **SHALL** 或 **MUST**。
- 细则见域规格 `observability`（工作流 / 测试文件 / dynamic Ref / 日志）、`network-transport`、`platform-release`、`ui-shell` 等。

### 十八域

| 域 | 摘要 |
|---|---|
| `ui-shell` | 主题、玻璃、弹框、思考窗、相对日词、视觉原子 |
| `network-transport` | HTTP/WS 传输、副作用 HTTP、会话×WS |
| `media` | 语音/ASR、相册相机、事件与 UCG 媒体 |
| `data-local` | 磁盘缓存、outbox、本地擦除 |
| `push-system` | 推送、通知、Live Activity |
| `platform-release` | Android/iOS/Web 发布与隐私门闸 |
| `observability` | 日志白名单、上报、测试策略、OpenSpec 约定 |
| `identity-auth` | 登录与账号 |
| `baby-profile` | 宝宝绑定与画像 |
| `home-feeding` | 首页喂养壳与录入 |
| `history-sync` | 喂养历史同步与详情 |
| `prediction` | 预测页与相关语音 |
| `companion-clinic` | 陪伴与诊疗 |
| `trends-growth` | 趋势与生长 |
| `ucg-social` | UCG 社交 |
| `commerce-unlock` | 解锁与 VIP |
| `devices-widgets` | 小智、Widget、Web 输入 |
| `settings-legal` | 设置、反馈、法律文案 |

## 工程约束指针

实现代码前对照对应域规格（勿在本文件重复长文 MUST）：

- WebSocket / 副作用 HTTP → `network-transport`
- Debug 日志白名单 → `observability`
- Android Release / R8 → `platform-release`
- 相对自然日 / 主题色 / 弹框 controller / AI 思考窗 → `ui-shell`
- 测试文件默认不新建、`dynamic ref` 读 AsyncValue → `observability`

## 重要约束（评审检查项）

- 行为变更是否落到某域 `### Requirement` / `#### Scenario`，禁止规格悬空。
- 是否误用已删除的 `v*.md` 巨石或 `sync_specs_to_version.py`。
- 归档是否合并（或 skip-specs）并删除 change，而非堆 `changes/archive/`。
- Android 原生改动：ProGuard 是否已按 `platform-release` 更新；release 构建是否在**合并前 / CI**验证（apply 阶段禁止自动全量 release 打包）。
- 日志 / WS / 主题 / 思考窗等是否违反对应域规格。
