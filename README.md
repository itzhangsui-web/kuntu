# 困图（Flutter 手机版修图 App）

跨平台原生 App，主目标 iOS（同时含 Android 工程）。纯 Dart 图像处理，核心算法不依赖原生编译。

## 功能

- **人像**：一键美颜、磨皮、美白、红润、瘦脸、大眼、瘦鼻（纯 Dart 本地人脸关键点估计，无原生 SDK）
- **塑形**：长腿增高（下半身纵向拉伸，头部不变形）
- **证件照**：人像抠图换底色（白/蓝/红/灰/浅蓝/渐变蓝）、7 种规格裁剪（一寸~二寸、护照、美签）、6 寸相纸排版导出
- **滤镜**：清透/暖阳/冷调/胶片/黑白/复古/鲜艳/柔光/夜景/海岛/落日/森系/雪景/日系，含「旅行照一键美化」
- **调节**：亮度/对比度/饱和度/色温/曝光/高光/阴影/锐化
- **裁剪**：旋转、按比例裁剪、重置
- **贴纸**：Emoji 贴纸，可拖拽移动、双击删除
- **文字**：自定义文字、颜色，可拖拽移动
- **消除**：点击消除画面元素
- **通用**：撤销/重做、保存到相册

## 技术结构

```
lib/
  core/
    image_engine.dart     # 图像处理（调节/锐化/磨皮/美白/瘦脸/大眼/瘦鼻/消除/长腿增高）
    filter_presets.dart   # 滤镜预设与矩阵
    face_detector.dart    # 纯 Dart 人脸关键点估计（肤色连通域）
    segmentation.dart     # 纯 Dart 人像前景分割（证件照换底）
    id_photo.dart         # 证件照：规格/底色/换底合成/规格裁剪/6 寸排版
  models/
    editor_state.dart     # 状态管理 + isolate 渲染管线 + 导出
  screens/                # 首页 / 编辑页
  widgets/                # 画布 / 滑块 / 各功能面板
```

预览在缩略图（≤1200px）上经 `compute` isolate 实时计算；导出时对原图跑同一管线，保证质量。

## 在本机（Windows）已完成

- Flutter 3.50.2 项目生成
- 依赖解析（`flutter pub get`）
- 静态分析（`flutter analyze`）：0 error / 0 warning
- 单元测试（`flutter test`）：通过
- iOS 工程配置：无 Podfile、Info.plist 权限、中文应用名、原创 AppIcon/启动图（`dart run scripts/gen_icon.dart` 重生成）
- 已移除全部 Google ML Kit 原生依赖（原 SPM framework 在侧载重签后 dyld 加载失败导致闪退），人脸关键点与前景分割改为纯 Dart 实现
- CI 工作流（未签名 + 签名两条）+ IPA 打包脚本（shell 语法已校验）
- `ExportOptions` 双模板（App Store / Ad Hoc）

## 最佳路径：付费账号签名构建与上架（仍无需 Mac）

你已有 ¥688/年 的 Apple Developer Program 账号，可直接产出**已签名 IPA** 并上架/TestFlight，不再受 7 天重签限制。

### 账号能承载多少 App

| 项目 | 付费 Developer Program（¥688/年） | 免费 Apple ID（Apple 官方口径） |
|---|---|---|
| App Store 上架 App 数量 | **无官方硬上限**，按年费计费、不按个收费（实操有 100~150 软上限说法，可提工单提额） | 不能上架 |
| 签名有效期 | 1 年 | 7 天 |
| 每台设备可装侧载 App | 无 3 个限制 | 3 个 |
| 可注册设备 | 每种设备类型 100 台 | 3 台，7 天过期 |
| App ID | 无 7 天过期限制 | 10 个，7 天过期 |
| TestFlight | 内部 100 人 / 外部 10,000 人，构建 90 天 | 无 |

真正会卡住的不是数量，而是 **App Review 4.3**：批量上架高度雷同/换皮 App 会被拒审甚至封号，且一款违规可能牵连同账号其他 App。每个平台一次只能提交一个版本审核。

### 三条路径怎么选

| 想做什么 | 用哪个工作流 |
|---|---|
| 上架 App Store / TestFlight | `ios-signed-ipa.yml`，method = `app-store` |
| 免商店装到自己的几台设备（1 年有效） | `ios-signed-ipa.yml`，method = `ad-hoc` |
| 不折腾证书，快速试用 | `ios-unsigned-ipa.yml` + Sideloadly |

### 步骤 1：在 Windows 上生成签名材料（无需 Mac）

1. 用 OpenSSL 生成私钥与 CSR：
   ```
   openssl genrsa -out ios_distribution.key 2048
   openssl req -new -key ios_distribution.key -out ios_distribution.csr -subj "/emailAddress=你的邮箱/CN=你的名字/C=CN"
   ```
2. 登录 `developer.apple.com/account` → Certificates, Identifiers & Profiles → Certificates → `+` → 选 **Apple Distribution** → 上传 CSR → 下载 `distribution.cer`
3. 转成 .p12：
   ```
   openssl x509 -in distribution.cer -inform DER -out distribution.pem -outform PEM
   openssl pkcs12 -export -out cert.p12 -inkey ios_distribution.key -in distribution.pem -password pass:你的密码
   ```
4. Identifiers → `+` 注册 App ID，Bundle ID 填 `com.xiutu.studio.photoEditor`（或你自己的）
5. Profiles → `+` → 选 **App Store** 或 **Ad Hoc** → 关联上面的 App ID 与证书 → Ad Hoc 还需勾选设备 UDID → 下载 `.mobileprovision`
6. Membership 页面查到 **Team ID**（10 位字符）

### 步骤 2：配置 GitHub Secrets

仓库 → Settings → Secrets and variables → Actions → New repository secret：

| Secret / Variable | 值 |
|---|---|
| `APPLE_CERT_P12_BASE64` (Secret) | `base64 -w0 cert.p12` 的输出（Windows 可用 `certutil -encode`） |
| `APPLE_CERT_P12_PASSWORD` (Secret) | 上一步 `-password pass:` 里的密码 |
| `APPLE_PROVISIONING_PROFILE_BASE64` (Secret) | `.mobileprovision` 的 base64 |
| `APPLE_TEAM_ID` (Secret) | 10 位 Team ID |
| `IOS_BUNDLE_ID` (Variable，可选) | 默认 `com.xiutu.studio.photoEditor` |

### 步骤 3：触发构建

Actions → `Build signed iOS IPA` → Run workflow → 选 `app-store` 或 `ad-hoc` → 下载 artifact 里的 IPA。

`app-store` 产物用 `Transporter`（Mac）或 `altool`/App Store Connect API 上传；`ad-hoc` 产物可用 Sideloadly 的 `normal install` 或 Apple Configurator 装到已登记设备，有效期 1 年。

> `ios/ExportOptions-AppStore.plist` 与 `ExportOptions-AdHoc.plist` 是模板，CI 会自动把占位符替换为你的 Team ID / Bundle ID / 描述文件名。

## 快速测试路径：Sideloadly 侧载（Windows 即可，无需 Mac）

Sideloadly 负责**给 IPA 签名并安装到 iPhone**，但不负责编译。缺的 IPA 由 GitHub Actions 的 macOS runner 免费产出，二者拼成完整链路：

```
GitHub Actions (macos-latest, 免费)
  → flutter build ios --release --no-codesign
  → scripts/package_unsigned_ipa.sh 打包未签名 IPA
  → 下载 photo-editor-unsigned.ipa
  → Sideloadly 用你的 Apple ID 重签
  → 安装到 iPhone
```

全程不需要 Mac、不需要付费开发者账号、不需要证书或描述文件。

### 前置条件（Windows）

- 已安装 Sideloadly（只从 `sideloadly.io` 下载）
- **网页版 iTunes 与 iCloud**：若装的是 Microsoft Store 版本，先卸载再装官网版，否则 Sideloadly 无法与设备通信
- 一个 Apple ID（免费即可）、数据线
- iPhone 为 iOS 16 及以上时，需开启**开发者模式**：设置 → 隐私与安全性 → 开发者模式 → 开启并重启

### 步骤

1. 把 `E:\修图app` 整个目录推到 GitHub 仓库（**公开仓库**可免费无限使用 macOS runner；私有仓库 macOS 分钟数按 10 倍计费）
2. 仓库 → `Actions` → `Build unsigned iOS IPA` → `Run workflow`
3. 构建完成后，在该次运行页面底部 `Artifacts` 下载 `photo-editor-unsigned-ipa`，解压得到 `photo-editor-unsigned.ipa`
4. 打开 Sideloadly，把 IPA 拖进窗口，填入 Apple ID 与密码（凭证只发往 Apple 服务器），设备选你的 iPhone，点 `Start`
5. 首次安装后，iPhone 上：设置 → 通用 → VPN 与设备管理 → 信任你的 Apple ID 开发者证书，然后打开 App

### 限制与刷新

| 项 | 免费 Apple ID |
|---|---|
| 签名有效期 | 7 天 |
| 同时安装的侧载 App | 最多 3 个 |
| 每周 App ID 额度 | 10 个 |

在 Sideloadly 设置里开启 **Automatic App Refreshing**，电脑与手机通过 USB 或同一 Wi-Fi 连接时会自动重签，避免 7 天后过期。若同一 Bundle ID 撞上限，可在 Sideloadly 的 `Change Bundle ID` 改成唯一值。

> 项目默认值：Bundle ID `com.xiutu.studio.photoEditor`，最低 iOS 15.0，应用名「困图」。

### 本机与 CI 的对应关系

| 文件 | 作用 |
|---|---|
| `.github/workflows/ios-unsigned-ipa.yml` | 未签名 IPA 工作流；编译、校验 arm64、上传 artifact |
| `.github/workflows/ios-signed-ipa.yml` | 签名 IPA 工作流；导入 p12 + 描述文件，产出 app-store / ad-hoc IPA |
| `ios/ExportOptions-AppStore.plist` / `ExportOptions-AdHoc.plist` | 导出选项模板 |
| `scripts/package_unsigned_ipa.sh` | 把 `Runner.app` 封装为 `Payload/Runner.app` 未签名 IPA，保留符号链接与可执行权限 |

此前 `google_mlkit_*` 走 Swift Package Manager 引入二进制 framework，在未签名 IPA + Sideloadly 重签链路上因 framework 签名/嵌入失效导致启动闪退，现已全部移除，人脸关键点与前景分割改为纯 Dart 实现。工程内不保留 `Podfile`。CI 首次构建需联网拉 Dart/Flutter 依赖。

## 备选路径：在 Mac 上编译 / 运行 / 上架

> 若你已有 Mac，可直接在本地编译，无需走 CI。`flutter build ipa` 本身仍依赖 Xcode，Windows 本地无法产出 IPA。

### 1. 环境准备

- 安装 Xcode（App Store）
- 安装 Flutter SDK 并加入 PATH
- 接受 Xcode 许可：`sudo xcodebuild -runFirstLaunch`
- 安装 CocoaPods：`sudo gem install cocoapods`

### 2. 打开 iOS 工程

```
open ios/Runner.xcworkspace
```

> 必须用 `.xcworkspace`，不能用 `.xcodeproj`（含 CocoaPods 依赖）。

### 3. 配置签名

1. 选中 `Runner` target → `Signing & Capabilities`
2. 勾选 `Automatically manage signing`
3. Team 选择你的 Apple 开发者账号（个人账号可真机调试，上架需付费账号）
4. 修改 `Bundle Identifier`（默认 `com.xiutu.studio`）为你的唯一标识
5. 确认 `Info.plist` 相册/相机权限描述已配置（本项目已配置）

### 4. 真机运行

手机开启开发者模式并用数据线连接 Mac：

```
flutter devices          # 确认看到你的 iPhone
flutter run              # 首次编译较慢
```

或直接在 Xcode 选设备点 Run（⌘R）。

### 5. 构建 Release IPA

```
flutter build ipa --release
```

或用 Xcode：`Product → Archive` → `Distribute App` 生成 IPA。

### 6. 上架 App Store

1. App Store Connect 创建 App（Bundle ID 与工程一致）
2. Xcode：`Product → Archive` → `Distribute App` → `App Store Connect` → Upload
3. 填写截图、描述、隐私政策，提交审核
4. App Privacy 中如实申报相册/相机使用（无第三方 SDK、无数据上传）

## 注意事项

- **纯本地**：无 ML Kit 等原生 SDK，无数据上传；人脸关键点/前景分割为启发式算法，极端角度或复杂背景精度有限。
- **性能**：磨皮/瘦脸为 CPU 像素运算，超大图（>4000px）导出稍慢，属正常。
- **消除笔**：邻域纹理填充，适合小面积瑕疵；大面积效果有限，后续可接入 AI inpainting。
- **贴纸/文字导出**：已通过 `core/overlay_compositor.dart` 将图层按预览比例烧录进导出图（输出 PNG）。
- **Bundle ID / 应用名**：发布前按第 3 步改为你的信息。

## 常用命令

```
flutter pub get       # 拉依赖
flutter analyze       # 静态检查
flutter test          # 测试
flutter run           # 真机/模拟器运行
flutter build ipa     # 打 IPA
```
