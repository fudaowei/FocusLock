# 专注锁 (FocusLock) 安装配置指南

## 目录
1. [安装 Android Studio 和 Flutter](#1-安装-android-studio-和-flutter)
2. [创建 Firebase 项目（可选，用于云端同步）](#2-创建-firebase-项目)
3. [编译安装 APK](#3-编译安装-apk)
4. [在手机上开启无障碍权限](#4-在手机上开启无障碍权限)
5. [常见问题](#5-常见问题)

---

## 1. 安装 Android Studio 和 Flutter

### 安装 Android Studio

1. 访问 https://developer.android.com/studio 下载 Android Studio
2. 运行安装程序，按默认设置安装
3. 首次启动时，安装向导会自动下载 Android SDK
4. 确保安装了以下组件（Android Studio → SDK Manager → SDK Tools）：
   - Android SDK Build-Tools
   - Android Emulator
   - Android SDK Platform-Tools
   - NDK (Side by side)
   - Android SDK Command-line Tools

### 安装 Flutter SDK

1. 访问 https://flutter.dev/docs/get-started/install/windows 下载 Flutter SDK
2. 解压到合适位置，例如 `C:\flutter`（路径中不能有空格和中文）
3. 将 Flutter 的 bin 目录添加到系统环境变量 PATH：
   - 右键"此电脑" → 属性 → 高级系统设置 → 环境变量
   - 在"系统变量"中找到 Path，点击"编辑"
   - 新建一条：`C:\flutter\bin`（替换为你实际的路径）
4. 打开命令提示符（cmd），运行：
   ```
   flutter doctor
   ```
5. 按照输出的提示解决所有报告的问题（主要是安装 Android SDK、设置 ANDROID_HOME 等）

### 配置 Android Studio Flutter 插件

1. 打开 Android Studio
2. File → Settings → Plugins → 搜索 "Flutter" → 安装
3. 同时会自动安装 Dart 插件
4. 重启 Android Studio

### 验证配置

```bash
flutter doctor -v
```

所有项目都显示绿色勾才算配置完成。

---

## 2. 创建 Firebase 项目

> **注意：Firebase 是可选的！** 不配置 Firebase 时，应用所有本地功能正常，只是无法使用云端同步功能。

### 创建项目

1. 访问 https://console.firebase.google.com
2. 点击"添加项目"
3. 输入项目名称，例如"FocusLock"
4. 根据需要选择是否启用 Google Analytics
5. 点击"创建项目"

### 添加 Android 应用

1. 在 Firebase 控制台，点击 Android 图标
2. 填写 Android 软件包名称：`com.focuslock`
3. 应用昵称：专注锁（可选）
4. 点击"注册应用"
5. **下载 google-services.json 文件**
6. 将下载的 `google-services.json` 替换 `android/app/google-services.json`

### 启用所需 Firebase 服务

在 Firebase 控制台中：

**Cloud Firestore（数据库）：**
1. 左侧菜单 → Firestore Database → 创建数据库
2. 选择"以测试模式启动"（后续可添加安全规则）
3. 选择数据库位置（建议选亚洲区域，如 asia-east1）

**Firebase Storage（文件存储，用于证据图片）：**
1. 左侧菜单 → Storage → 开始使用
2. 选择"以测试模式启动"
3. 选择存储位置

### 更新安全规则（正式使用时）

Firestore 规则（暂时的开发规则，生产环境需要加认证）：
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
```

Storage 规则：
```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /{allPaths=**} {
      allow read, write: if true;
    }
  }
}
```

---

## 3. 编译安装 APK

### 打开项目

1. 打开 Android Studio
2. File → Open → 选择 FocusLock 文件夹
3. 等待 Gradle 同步完成（第一次可能较慢，需下载依赖）

### 安装 Flutter 依赖

打开终端（Android Studio 底部 Terminal 或系统命令提示符），在项目根目录运行：

```bash
cd C:\Users\20861\FocusLock
flutter pub get
```

### 生成 APK（调试版）

```bash
flutter build apk --debug
```

生成的 APK 位于：`build/app/outputs/flutter-apk/app-debug.apk`

### 生成 APK（发布版）

```bash
flutter build apk --release
```

生成的 APK 位于：`build/app/outputs/flutter-apk/app-release.apk`

> 注意：发布版 APK 需要签名密钥。如果还没有，可以先用调试版测试。

### 安装到手机

**方法一：使用 ADB（需开启 USB 调试）**

1. 手机开启开发者模式：设置 → 关于手机 → 连续点击"版本号"7次
2. 设置 → 开发者选项 → 打开 USB 调试
3. 用数据线连接手机
4. 在项目目录运行：
   ```bash
   adb install build/app/outputs/flutter-apk/app-debug.apk
   ```

**方法二：复制 APK 安装**

1. 将 APK 文件复制到手机存储
2. 在手机上找到 APK 文件，点击安装
3. 需要在设置中允许"安装未知来源应用"

**方法三：直接连接手机运行（开发时）**

```bash
flutter run
```

---

## 4. 在手机上开启无障碍权限

无障碍权限是专注锁实现应用锁定功能的核心，**必须开启**才能锁定其他应用。

### 开启步骤

1. 打开手机"设置"
2. 进入"无障碍"（Accessibility）菜单
   - 不同手机位置不同，可能在：
     - 设置 → 无障碍
     - 设置 → 辅助功能
     - 设置 → 系统 → 无障碍
3. 找到"专注锁 - 应用锁定服务"
4. 点击进入，打开开关
5. 系统会提示此服务可以监控屏幕内容，点击"确定"或"允许"

### 不同手机品牌的注意事项

**MIUI（小米/红米）：**
- 设置 → 应用设置 → 授权管理 → 无障碍权限
- 还需要在"后台管理"中将专注锁设置为"始终保持后台运行"

**EMUI/HarmonyOS（华为）：**
- 设置 → 辅助功能 → 无障碍
- 建议同时开启：设置 → 应用 → 省电管理 → 找到专注锁 → 关闭省电

**ColorOS（OPPO/一加）：**
- 设置 → 其他设置 → 辅助功能
- 建议同时：设置 → 电池 → 自定义耗电管理 → 专注锁 → 关闭省电限制

**Flyme（魅族）：**
- 设置 → 辅助功能 → 无障碍
- 同时需要在后台管理中解除对专注锁的限制

**原生 Android/Pixel：**
- 设置 → 无障碍 → 已安装的应用
- 找到专注锁，开启开关

### 验证是否成功

开启权限后，打开专注锁 → 设置 → 权限设置，可以看到"无障碍权限"显示"已开启 - 应用锁定功能正常"。

---

## 5. 常见问题

### Q: 编译时报错 "SDK location not found"
**A:** 需要创建 `android/local.properties` 文件，内容为：
```
sdk.dir=C:\\Users\\你的用户名\\AppData\\Local\\Android\\Sdk
flutter.sdk=C:\\flutter
```
（路径替换为你实际的安装位置，注意 Windows 路径用双反斜杠）

### Q: 编译时 Gradle 下载很慢
**A:** 可以配置国内镜像。在 `android/build.gradle` 中的 `repositories` 部分添加：
```gradle
maven { url 'https://maven.aliyun.com/repository/google' }
maven { url 'https://maven.aliyun.com/repository/jcenter' }
```

### Q: 安装 APK 时提示"解析包时出现问题"
**A:** 可能原因：
- APK 编译失败，文件不完整
- 手机 Android 版本低于最低要求（需要 Android 7.0 / API 24 以上）
- 已安装旧版本，需要先卸载再安装

### Q: 应用可以正常安装，但无障碍服务无法找到
**A:**
- 确认安装的是正确的 APK（包名 com.focuslock）
- 重启手机后再尝试
- 检查手机安全软件是否阻止了服务

### Q: 专注模式下仍然能打开其他应用
**A:**
- 确认已开启无障碍权限
- 部分手机需要同时关闭省电模式对该应用的限制
- MIUI 等系统可能需要在后台管理中设置为常驻后台

### Q: 关于 Firebase 配置出错
**A:**
- 如果不需要云同步，可以保留占位符的 `google-services.json`，应用会自动检测并禁用 Firebase 功能
- 如果需要云同步，必须使用真实的 `google-services.json`（从 Firebase 控制台下载）

### Q: 图片上传失败
**A:**
- 检查是否授予了相机和存储权限
- 首次运行时，Android 系统会请求权限，需要点击"允许"
- 如果已拒绝，需要到 手机设置 → 应用管理 → 专注锁 → 权限 中手动开启

---

## 技术架构说明

```
专注锁 技术架构
├── Flutter (Dart) - UI 层
│   ├── Provider - 状态管理
│   ├── sqflite - 本地 SQLite 数据库
│   ├── shared_preferences - 会话状态存储
│   ├── image_picker - 拍照/选图
│   └── firebase_* - 云端同步（可选）
│
└── Android Native (Kotlin)
    ├── AppLockAccessibilityService - 无障碍服务（核心锁定功能）
    ├── SessionForegroundService - 前台服务（显示通知）
    ├── BootReceiver - 开机自启
    └── MainActivity - Flutter 与原生通信桥接
```

**SharedPreferences 通信机制：**
Flutter 通过 `shared_preferences` 写入会话状态，Kotlin 无障碍服务读取这些值来判断是否需要锁定应用：
- `flutter.session_active` - 是否处于专注会话中
- `flutter.whitelist_packages` - 允许访问的应用包名列表（JSON数组）
- `flutter.session_end_time` - 会话结束时间戳

---

## 支持的 Android 版本

- 最低：Android 7.0 (API 24)
- 推荐：Android 10.0 (API 29) 及以上
- 目标：Android 14 (API 34)

---

*如有问题，请检查 Android Studio 底部的日志输出。*
