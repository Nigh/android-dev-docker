# Android Dev Docker

[![Docker Hub](https://img.shields.io/docker/pulls/xianii/android-dev)](https://hub.docker.com/r/xianii/android-dev)

精简的 Android 开发 Docker 镜像，用于编译 Android 应用。

## 镜像信息

| 组件 | 版本 | 说明 |
|------|------|------|
| JDK | OpenJDK 21 | Eclipse Temurin |
| Gradle | 8.9 | 预装 |
| Android SDK | 35 (Android 15) | compileSdk 35 |
| Build Tools | 35.0.0 | APK 构建 |
| Platform Tools | 37.0.0 | adb 等工具 |

## 快速开始

### 拉取镜像

```bash
docker pull xianii/android-dev:latest
```

### 编译项目

```bash
# 编译 Debug APK
docker run --rm -v "/path/to/project:/workspace" -w /workspace xianii/android-dev ./gradlew assembleDebug

# 编译 Release APK
docker run --rm -v "/path/to/project:/workspace" -w /workspace xianii/android-dev ./gradlew assembleRelease
```

### 交互式开发

```bash
docker run -it --rm -v "$(pwd):/workspace" xianii/android-dev bash
```

## 使用脚本

项目提供以下便捷脚本：

### compile.sh - 编译项目

```bash
# 用法: ./compile.sh <项目路径> [gradle 任务]
./compile.sh /path/to/project assembleDebug
```

### run.sh - 运行容器

```bash
# 交互式运行
./run.sh

# 使用当前用户权限（需确保 SDK 目录可写）
./run.sh --user
```

### test.sh - 测试镜像

```bash
./test.sh
```

## 适用范围

### 支持的项目类型

- Android 应用项目（使用 Gradle 构建）
- Kotlin/Java 混合项目
- Jetpack Compose 项目
- 使用 Android Gradle Plugin 8.x 的项目

### 版本要求

| 组件 | 最低版本 | 推荐版本 |
|------|----------|----------|
| AGP | 8.0 | 8.7.3 |
| Kotlin | 1.9 | 2.0.21 |
| minSdk | 21 | 28 |
| targetSdk | 35 | 35 |

### 不支持的场景

- 使用旧版 Gradle（<7.0）的项目
- 需要 Google Play Services 的项目（需额外配置）
- 需要 NDK 的原生 C/C++ 项目（需额外安装 NDK）

## 镜像构成

### 基础镜像

```
eclipse-temurin:21-jdk (~350MB)
```

### 安装的组件

1. **Android SDK cmdline-tools** - SDK 管理工具
2. **Android SDK Platform 35** - Android 15 平台
3. **Android SDK Build-Tools 35.0.0** - APK 构建工具
4. **Android SDK Platform-Tools** - adb、fastboot 等工具
5. **Gradle 8.9** - 构建工具

### 环境变量

```bash
ANDROID_HOME=/opt/android-sdk
ANDROID_SDK_ROOT=/opt/android-sdk
PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools
```

### 镜像大小

约 1.76GB（包含 JDK、Android SDK、Gradle）

## 高级用法

### 使用 Gradle 缓存

挂载本地 Gradle 缓存目录以加速后续构建：

```bash
docker run --rm \
    -v "/path/to/project:/workspace" \
    -v "$HOME/.gradle:/root/.gradle" \
    -w /workspace \
    xianii/android-dev \
    ./gradlew assembleDebug
```

### 使用 Android SDK 缓存

挂载本地 Android SDK 缓存以避免重复下载：

```bash
docker run --rm \
    -v "/path/to/project:/workspace" \
    -v "$HOME/.android:/root/.android" \
    -w /workspace \
    xianii/android-dev \
    ./gradlew assembleDebug
```

### 自定义 SDK 组件

如需安装额外 SDK 组件，可在容器内执行：

```bash
docker run -it --rm xianii/android-dev bash
sdkmanager --install "ndk;26.1.10909125"
```

### 使用 adb 连接设备

adb 授权密钥存储在 `~/.adb` 目录。**必须挂载该目录**，否则每次容器运行会生成新密钥，导致设备需要重新授权。

#### 为什么指纹会变化？

- 容器默认不保存状态，每次运行生成新的 RSA 密钥对
- 设备端记录的是旧密钥的指纹，新密钥指纹不同，因此显示 `unauthorized`

#### 正确用法

```bash
# 挂载 adb 密钥目录（必须）
docker run --rm \
    -v "/path/to/project:/workspace" \
    -v "$HOME/.adb:/root/.adb" \
    -w /workspace \
    xianii/android-dev \
    ./gradlew installDebug
```

#### 首次授权流程

**场景：宿主机没有 adb 密钥**

如果宿主机 `~/.adb` 目录不存在或为空，容器会自动生成新密钥。由于挂载了 volume，密钥会自动持久化到宿主机。

```bash
# 1. 创建 adb 密钥目录（如不存在）
mkdir -p ~/.adb

# 2. 运行容器，执行 adb 命令
docker run --rm \
    -v "$HOME/.adb:/root/.adb" \
    xianii/android-dev \
    adb devices

# 3. 设备端弹出授权对话框，点击"允许 USB 调试"（建议勾选"始终允许"）

# 4. 验证密钥已生成并持久化到宿主机
ls -la ~/.adb/
# 应看到 adbkey 和 adbkey.pub 文件
```

**场景：已有 adb 密钥，需要在容器中使用**

如果宿主机已有 adb 密钥（例如 Android Studio 生成的），直接挂载即可：

```bash
# 直接挂载已有密钥
docker run --rm \
    -v "$HOME/.adb:/root/.adb" \
    xianii/android-dev \
    adb devices

# 设备端直接显示 "device"（无需重新授权）
```

#### 验证授权状态

```bash
# 检查设备连接状态
docker run --rm -v "$HOME/.adb:/root/.adb" xianii/android-dev adb devices

# 已授权设备显示：device
# 未授权设备显示：unauthorized
```

## 常见问题

### Q: 为什么需要预装 Gradle？

A: 虽然项目通常使用 `gradlew` 自动下载 Gradle，但预装可以避免首次构建时的下载等待。

### Q: 如何使用其他 Android SDK 版本？

A: 可以在容器内使用 `sdkmanager` 安装其他版本，或基于此镜像创建自定义 Dockerfile。

### Q: 构建时出现权限错误怎么办？

A: Docker 容器默认以 root 用户运行，生成的文件属于 root。可使用 `--user $(id -u):$(id -g)` 参数，但需确保 SDK 目录可写。

### Q: adb 设备显示 unauthorized 怎么办？

A: 这是因为未挂载 `~/.adb` 目录，或挂载目录为空导致容器生成了新密钥。解决方法：
1. 确保挂载 `-v "$HOME/.adb:/root/.adb"`
2. 在设备端点击"允许 USB 调试"（勾选"始终允许"）
3. 授权后密钥保存到宿主机，后续容器自动复用

### Q: 如何在多个容器间共享 adb 授权？

A: 所有容器都挂载同一个 `~/.adb` 目录即可共享授权：
```bash
docker run --rm -v "$HOME/.adb:/root/.adb" xianii/android-dev adb devices
```

## 构建自定义镜像

如需自定义镜像，可修改 Dockerfile 后重新构建：

```bash
# 克隆项目
git clone <repository-url>
cd android-dev-docker

# 修改 Dockerfile 后构建
docker build -t my-android-dev .

# 推送到 Docker Hub
docker tag my-android-dev myusername/my-android-dev:latest
docker push myusername/my-android-dev:latest
```

## 许可证

MIT License