# 多宝宝兼容说明（merchant-console-multi-baby）

与兄弟仓 `go_ai_talk` 同发窗口对齐。

## 新 App（本仓）

- 列出全部成员宝宝：`GET /device/app/api/user/babies`
- 切换焦点：`POST /device/app/api/user/babies/focus`，并同步本地 `deviceNo`、JWT、历史 SSE
- parent 创建虚拟宝宝：`POST /device/app/api/user/babies/create`（已有宝宝时）；无宝宝仍走旧 `auto_save`
- 绑定：保留扫码 `bind_preview` + `bindwx`（无宝宝→一个）
- **无解绑 UI**（`/babies/unbind` 服务端恒拒绝）

## staff vs 旧 App

- **staff** 可被商户分发多个宝宝；新 App 在设置「我的宝宝」与首页昵称处切换焦点。
- **旧 App** 只消费登录/`detail` 返回的标量焦点 `deviceNo`，看不到其它成员；商户分发时应指定默认焦点。
- parent / staff 均无 App 内解绑；staff 的宝宝增删由商户台管理。
