# Voice Phase B 详细部署手册

这份文档对应你当前仓库中的：
- Edge Function: `supabase/functions/voice-call-invite/index.ts`
- 数据迁移: `supabase/migrations/011_voice_phase_b_tables.sql`
- Flutter 客户端：已支持通知点击跳转、自动接听入口、弱网重连、质量监控

---

## 0. 先回答你刚才的问题

不是二选一，而是同一条链路的两部分，都要做：
1. **实现 APNs/FCM 推送发送端**：就是 `voice-call-invite` 这段函数逻辑。
2. **按文档部署它**：把函数和 secrets 真正发布到 Supabase，客户端才能收到真实云推送。

---

## 1. 你需要准备的密钥

### 1.1 FCM（Android）

你需要从 Firebase 项目拿到：
- `FCM_PROJECT_ID`
- `FCM_CLIENT_EMAIL`（Service Account）
- `FCM_PRIVATE_KEY`（Service Account 私钥）

获取路径：
1. Firebase Console -> 项目设置 -> 服务账号
2. 生成新的私钥 JSON
3. 从 JSON 里取：
  - `project_id` -> `FCM_PROJECT_ID`
  - `client_email` -> `FCM_CLIENT_EMAIL`
  - `private_key` -> `FCM_PRIVATE_KEY`

---

### 1.2 APNs（iOS/macOS）

你需要从 Apple Developer 准备：
- `APNS_KEY_ID`（Key ID）
- `APNS_TEAM_ID`（Team ID）
- `APNS_PRIVATE_KEY`（.p8 文件内容）
- `APNS_BUNDLE_ID_IOS`（iOS 包名）
- `APNS_BUNDLE_ID_MACOS`（macOS 包名，可选，没填就用 iOS 包名）
- `APNS_USE_SANDBOX`（开发阶段建议 `true`）

准备步骤：
1. Apple Developer -> Certificates, IDs & Profiles -> Keys
2. 新建一个启用 APNs 的 key，下载 `.p8`
3. 记录 Key ID、Team ID
4. 确认 App ID 的 bundle identifier 与你项目一致

---

## 2. 执行数据库迁移

你可以用 Supabase Dashboard SQL Editor 执行，或者用 CLI 推送迁移。

最少要保证这两个表存在：
- `push_device_tokens`
- `voice_call_quality_logs`

它们已经在：
- `supabase/migrations/011_voice_phase_b_tables.sql`

---

## 3. 部署 Edge Function

### 3.1 登录并链接项目

```bash
supabase login
supabase link --project-ref <你的_project_ref>
```

### 3.2 设置 secrets

```bash
supabase secrets set \
  FCM_PROJECT_ID="<your_fcm_project_id>" \
  FCM_CLIENT_EMAIL="<your_service_account_email>" \
  FCM_PRIVATE_KEY="<your_private_key_with_escaped_newlines>" \
  APNS_KEY_ID="<your_apns_key_id>" \
  APNS_TEAM_ID="<your_team_id>" \
  APNS_PRIVATE_KEY="<your_apns_p8_with_escaped_newlines>" \
  APNS_BUNDLE_ID_IOS="<your.ios.bundle.id>" \
  APNS_BUNDLE_ID_MACOS="<your.macos.bundle.id>" \
  APNS_USE_SANDBOX="true"
```

注意：
- `FCM_PRIVATE_KEY` 和 `APNS_PRIVATE_KEY` 要把换行转义成 `\n`，例如：
  - `-----BEGIN PRIVATE KEY-----\nMIIEv...\n-----END PRIVATE KEY-----`

### 3.3 部署函数

```bash
supabase functions deploy voice-call-invite
```

部署后，函数名默认就是 `voice-call-invite`，和客户端环境变量 `VOICE_PUSH_FUNCTION` 默认值一致。

---

## 4. Flutter 客户端运行参数

你需要在 `flutter run` 时带上（至少这些）：

```bash
--dart-define=SUPABASE_URL=... \
--dart-define=SUPABASE_ANON_KEY=... \
--dart-define=VOICE_PUSH_FUNCTION=voice-call-invite \
--dart-define=DEVICE_PUSH_TOKEN=<当前设备token> \
--dart-define=RTC_TURN_URL=turn:xxx:3478 \
--dart-define=RTC_TURN_USERNAME=... \
--dart-define=RTC_TURN_CREDENTIAL=...
```

说明：
- `DEVICE_PUSH_TOKEN` 当前是你手动注入，用于注册到 `push_device_tokens`。
- 后续建议升级为自动接 Firebase Messaging / APNs SDK 获取 token。

---

## 5. 联调验证（建议按这个顺序）

1. 设备 A、B 都登录并进入同一情侣关系。
2. 两端都进入一次“语音电话”页面，确保 token 已注册。
3. 到 Supabase SQL 确认：
   - `select * from push_device_tokens order by created_at desc;`
4. A 发起语音通话。
5. 看 B 是否在前台或后台收到来电推送通知。
6. B 点击通知，是否自动进入语音页并触发自动接听入口。
7. 通话中观察“通话质量监控”卡片是否有评分与指标。
8. 挂断后，确认：
   - `select * from voice_call_quality_logs order by created_at desc limit 20;`

---

## 6. 失败排查清单

### 6.1 函数返回 sent=0
- 目标账号没有 `push_device_tokens` 记录
- `toProfileId` 传错

### 6.2 APNs 失败
- `APNS_BUNDLE_ID_IOS` 与 App 实际 bundle id 不一致
- `APNS_KEY_ID / APNS_TEAM_ID / APNS_PRIVATE_KEY` 不匹配
- sandbox/production 环境用错（`APNS_USE_SANDBOX`）

### 6.3 FCM 失败
- Service Account 信息不完整
- `FCM_PRIVATE_KEY` 换行转义错误
- `FCM_PROJECT_ID` 与 token 所属项目不一致

### 6.4 客户端收不到但函数显示 sent>0
- 设备系统通知权限未打开
- token 失效（建议后续做失效 token 回收）

---

## 7. 生产建议（下一步）

1. 把 `DEVICE_PUSH_TOKEN` 的手动注入，改成自动 SDK 注册。
2. 在 `voice-call-invite` 里加入失效 token 自动清理逻辑（根据 APNs/FCM error code 删除）。
3. iOS 若要更接近微信来电体验，建议再接入 CallKit + PushKit（VoIP push）。
