# World Fog iOS Client（世界迷雾）

基于 SwiftUI 开发的 iOS 应用，使用 Passkey（WebAuthn/FIDO2）进行无密码认证。

---

## 项目概览

| 项目 | 信息 |
|------|------|
| Bundle ID | `deutdrsium.world-fog` |
| 开发团队 | `AGNCHWS5B5` |
| 最低部署版本 | iOS 26.2 |
| 支持平台 | iOS · iPadOS · macOS · visionOS |
| Swift 版本 | Swift 5.0（启用 Swift 6.2 并发特性） |
| UI 框架 | SwiftUI |
| 认证方式 | Passkey（WebAuthn/FIDO2） |
| 后端 API | `https://api.xuefz.cn` |

---

## 目录结构

```
world-fog-client-ios/
├── world-fog/
│   ├── world_fogApp.swift          # App 入口，根据认证状态切换界面
│   ├── world_fog.entitlements      # Associated Domains（Passkey 域名绑定）
│   ├── Models/
│   │   └── AuthModels.swift        # API 请求/响应数据模型
│   │   └── FogModels.swift         # 迷雾区块和显示设置模型
│   ├── Network/
│   │   └── APIClient.swift         # URLSession 网络层（async/await）
│   ├── Auth/
│   │   ├── PasskeyManager.swift    # ASAuthorizationController 封装
│   │   └── AuthViewModel.swift     # 认证状态机（@Observable）
│   │   └── FogTracker.swift        # 本地 GPS 记录和 100m 网格点亮状态
│   ├── Views/
│   │   ├── AuthView.swift          # 登录界面 + 注册 Sheet
│   │   └── HomeView.swift          # 登录后主页
│   └── Assets.xcassets/
├── world-fog-watch/
│   ├── world_fog_watchApp.swift    # Apple Watch App 入口
│   ├── Tracking/
│   │   └── WatchFogTracker.swift   # Watch 端定位和区块上报
│   ├── Models/
│   │   └── WatchFogCell.swift      # Watch 端 100m 网格计算
│   └── Views/
│       └── WatchContentView.swift  # Watch 端记录状态界面
├── world-fogTests/
├── world-fogUITests/
├── world-fog.xcodeproj/
└── openapi.yaml                    # 后端 API 规范
```

> 项目使用 Xcode 16 的 `PBXFileSystemSynchronizedRootGroup`，`world-fog/` 目录下的所有 Swift 文件均被自动纳入编译，无需手动维护 `.pbxproj` 文件引用。

---

## 认证流程

### Passkey 登录

```
用户点击「使用 Passkey 登录」
    │
    ▼
POST /api/v1/auth/login/begin
    │  ← session_id, public_key.publicKey.challenge（base64url）
    ▼
base64url 解码 challenge → Data
    │
    ▼
ASAuthorizationController（iOS 展示 Passkey 选择界面）
    │  ← ASAuthorizationPlatformPublicKeyCredentialAssertion
    ▼
序列化断言结果为 WebAuthn JSON 格式（base64url 编码）
    │
    ▼
POST /api/v1/auth/login/finish
    │  ← JWT token, user_id
    ▼
保存 token → GET /api/v1/me → 进入主界面
```

### Passkey 注册

```
用户输入显示名称，点击「使用 Passkey 创建账户」
    │
    ▼
POST /api/v1/auth/register/begin  { display_name }
    │  ← session_id, user_id, public_key.publicKey.challenge, public_key.publicKey.user.id
    ▼
base64url 解码 publicKey.user.id → Data（作为 Passkey userID）
base64url 解码 challenge → Data
    │
    ▼
ASAuthorizationController（iOS 展示 Passkey 创建界面）
    │  ← ASAuthorizationPlatformPublicKeyCredentialRegistration
    ▼
序列化注册结果为 WebAuthn JSON 格式
    │
    ▼
POST /api/v1/auth/register/finish
    │  ← JWT token, user_id
    ▼
保存 token → GET /api/v1/me → 进入主界面
```

---

## 主要模块说明

### `FogTracker`

- iPhone 端不再主动启动 GPS
- 通过 WatchConnectivity 接收 Apple Watch 上报的 100m 点亮区块
- 当前版本仅本地保存点亮区块，并在地图上用半透明颜色显示
- 点亮颜色可在「设置」页面切换，默认淡红色

### `WatchFogTracker`

- Apple Watch 端使用 CoreLocation 记录前台位置
- 将位置映射到 Web Mercator 100m x 100m 网格
- 通过 WatchConnectivity 优先实时发送到 iPhone；不可达时使用 `transferUserInfo` 排队传输
- Watch 端界面提供开始/暂停记录和已发送区块数量

### `PasskeyManager`

- 单例，`@MainActor` 隔离
- 将 `ASAuthorizationController` 的委托回调桥接为 `async throws` 接口
- 提供 `base64url` 编解码工具方法
- 支持 iOS（UIKit）和 macOS（AppKit）双平台的 presentation context

### `AuthViewModel`

- `@Observable` class，状态包括 `isAuthenticated`、`isLoading`、`errorMessage`、`currentUser`
- JWT token 持久化至 `UserDefaults`（生产环境建议迁移至 Keychain）
- 应用启动时调用 `restoreSession()` 自动恢复登录状态
- 用户主动取消 Passkey 操作时静默处理，不展示错误

### `APIClient`

- `actor` 类型，线程安全
- 泛型 `perform<T: Decodable>` 统一处理 HTTP 错误和 JSON 解码
- 错误统一包装为 `APIError`（含 HTTP 状态码和服务器错误消息）

---

## 环境配置

### Associated Domains（必须）

应用的 `world_fog.entitlements` 已配置：

```xml
<key>com.apple.developer.associated-domains</key>
<array>
    <string>webcredentials:xuefz.cn</string>
</array>
```

**服务端需同步配置**：`https://xuefz.cn/.well-known/apple-app-site-association` 的 `webcredentials.apps` 数组中必须包含：

```
AGNCHWS5B5.deutdrsium.world-fog
```

> openapi.yaml 中的示例 `ABCDE12345.cn.xuefz.worldfog` 为占位符，需替换为上述实际值。

### 测试环境要求

| 场景 | 要求 |
|------|------|
| 真机调试 | 设备已登录 iCloud，已设置锁屏密码 |
| Apple Watch 调试 | Watch 已与 iPhone 配对；若用命令行安装，需要先在 Xcode 中完成开发配对 |
| 模拟器调试 | macOS 14+，Xcode 15+，模拟器已登录 iCloud 并设置 PIN |
| 网络 | 可访问 `https://api.xuefz.cn`（或修改 `APIClient.baseURL` 指向本地 `http://localhost:8443`）|

---

## 待办 / 后续计划

- [ ] 将 JWT token 存储迁移至 Keychain（`Security.SecItem`）
- [ ] 添加「管理 Passkey」功能（查看已注册的凭证列表）
- [ ] 完善登录后的主体功能（地图迷雾揭示等核心玩法）
- [ ] 添加单元测试（`APIClient`、`AuthViewModel` 的 mock 测试）
- [ ] 国际化（中英双语支持）

---

## API 参考

完整接口定义见 [openapi.yaml](openapi.yaml)。

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/api/v1/auth/register/begin` | 发起 Passkey 注册挑战 |
| POST | `/api/v1/auth/register/finish` | 完成注册，返回 JWT |
| POST | `/api/v1/auth/login/begin` | 发起 Passkey 登录挑战 |
| POST | `/api/v1/auth/login/finish` | 完成登录，返回 JWT |
| GET  | `/api/v1/me` | 获取当前用户信息（需 Bearer Token）|
