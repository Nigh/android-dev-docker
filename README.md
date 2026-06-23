# Android Dev Docker

[![Docker Hub](https://img.shields.io/docker/pulls/xianii/android-dev)](https://hub.docker.com/r/xianii/android-dev)

精简的 Android 开发 Docker 镜像，用于**在容器内完成编译与 adb 操作**。请勿混用本机 `adb` 与容器 `adb`，否则会出现反复 USB 授权或 APK 签名不一致无法覆盖安装的问题。

## 镜像信息

| 组件 | 版本 | 说明 |
|------|------|------|
| JDK | OpenJDK 21 | Eclipse Temurin |
| Gradle | 8.9 | 预装 |
| Android SDK | 35 (Android 15) | compileSdk 35 |
| Build Tools | 35.0.0 | APK 构建 |
| Platform Tools | 37.0.0 | adb 等工具 |

## 推荐用法：三个持久化目录

容器每次 `docker run --rm` 都是全新文件系统。以下三个宿主机目录**应始终挂载**，否则每次构建/安装都会出问题：

| 宿主机路径 | 容器路径 | 作用 |
|------------|----------|------|
| `~/.gradle` | `/root/.gradle` | Gradle 依赖与构建缓存 |
| `~/.android` | `/root/.android` | **debug 签名密钥**（`debug.keystore`） |
| `~/.adb` | `/root/.adb` | **adb RSA 密钥**（USB 调试授权） |

```bash
mkdir -p ~/.gradle ~/.android ~/.adb
```

### 编译

```bash
docker run --rm \
    -v "$(pwd):/workspace" \
    -v "$HOME/.gradle:/root/.gradle" \
    -v "$HOME/.android:/root/.android" \
    -w /workspace \
    xianii/android-dev \
    ./gradlew assembleDebug
```

### adb（连接 USB 设备）

挂载 `~/.adb`，并传入 USB 设备。`adb` 命令一律在容器内执行，**不要用本机安装的 adb**。

```bash
docker run --rm \
    -v "$(pwd):/workspace" \
    -v "$HOME/.adb:/root/.adb" \
    -w /workspace \
    --device=/dev/bus/usb \
    xianii/android-dev \
    adb devices
```

### 编译 + 安装（完整示例）

```bash
PROJECT=/path/to/your-app
APK=/workspace/app/build/outputs/apk/debug/app-debug.apk

# 编译
docker run --rm \
    -v "$PROJECT:/workspace" \
    -v "$HOME/.gradle:/root/.gradle" \
    -v "$HOME/.android:/root/.android" \
    -w /workspace \
    xianii/android-dev \
    ./gradlew assembleDebug

# 安装（先卸载旧包可避免签名冲突残留）
docker run --rm \
    -v "$PROJECT:/workspace" \
    -v "$HOME/.adb:/root/.adb" \
    -w /workspace \
    --device=/dev/bus/usb \
    xianii/android-dev \
    bash -c 'adb start-server && adb uninstall com.example.app 2>/dev/null; adb install -r -t '"$APK"
```

实际项目里建议用项目根目录的 `build.sh` 封装上述逻辑（参见 [retroid-controller](https://github.com/xianii/retroid-controller) 的 `build.sh`：`build` / `install` / `adb` 子命令共用同一套挂载）。

## 快速开始

### 拉取镜像

```bash
docker pull xianii/android-dev:latest
```

### 交互式开发

```bash
./run.sh
```

或手动：

```bash
docker run -it --rm \
    -v "$(pwd):/workspace" \
    -v "$HOME/.gradle:/root/.gradle" \
    -v "$HOME/.android:/root/.android" \
    -v "$HOME/.adb:/root/.adb" \
    --device=/dev/bus/usb \
    -w /workspace \
    xianii/android-dev \
    bash
```

## 使用脚本

本仓库脚本默认使用 Hub 镜像 `xianii/android-dev`（可通过环境变量 `ANDROID_DEV_IMAGE` 覆盖，例如本地 `./build.sh` 构建的 `android-dev`）。所有脚本自动挂载 `~/.gradle`、`~/.android`、`~/.adb`。

### compile.sh - 编译项目

```bash
./compile.sh /path/to/project assembleDebug
./compile.sh . assembleRelease
```

### adb.sh - 容器内 adb

```bash
./adb.sh devices
./adb.sh install -r -t /workspace/app/build/outputs/apk/debug/app-debug.apk
```

### run.sh - 交互式容器

```bash
./run.sh              # 交互式 shell（含 USB）
./run.sh --user       # 使用当前用户权限
```

### build.sh - 构建镜像

```bash
./build.sh            # 打标签 xianii/android-dev 与 android-dev
```

### test.sh - 测试镜像

```bash
./test.sh
```

共享逻辑在 `common.sh`（供上述脚本 source，勿直接运行）。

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

## adb 与设备授权

### 统一使用容器内 adb

| 做法 | 结果 |
|------|------|
| 编译、安装、调试全部走 Docker + 挂载 `~/.adb` | 授权一次，后续稳定 |
| 本机 `adb` 与 Docker `adb` 混用 | 两套密钥，设备反复弹授权 |
| 不挂载 `~/.adb` | 每次容器生成新密钥，设备显示 `unauthorized` |

本机 Android Studio 的 adb 密钥通常在 `~/.android/adbkey`，与 Docker 使用的 `~/.adb/adbkey` **不是同一套**。若已混用过，请在设备 **开发者选项 → 撤销 USB 调试授权**，再用容器 adb 重新授权并勾选「始终允许」。

### 首次授权流程

```bash
mkdir -p ~/.adb
./adb.sh devices
```

设备弹出对话框后点击「允许 USB 调试」，建议勾选「始终允许来自此计算机」。密钥会写入宿主机 `~/.adb/adbkey`，后续容器自动复用。

### 验证状态

```bash
./adb.sh devices
```

## debug 签名与覆盖安装

Debug APK 默认由 `~/.android/debug.keystore` 签名。若不挂载 `~/.android`，每个新容器可能生成**不同的 debug 密钥**，导致：

```
INSTALL_FAILED_UPDATE_INCOMPATIBLE: Existing package ... signatures do not match
```

**解决办法：**

1. 始终挂载 `-v "$HOME/.android:/root/.android"` 参与编译
2. 安装前先卸载旧包：`adb uninstall <package>`
3. 若曾用其他环境（本机 Android Studio、另一台机器）装过同包名应用，必须先卸载再装

## 常见问题

### Q: 为什么需要预装 Gradle？

A: 虽然项目通常使用 `gradlew` 自动下载 Gradle，但预装可以避免首次构建时的下载等待。

### Q: 如何使用其他 Android SDK 版本？

A: 可以在容器内使用 `sdkmanager` 安装其他版本，或基于此镜像创建自定义 Dockerfile。

### Q: 构建时出现权限错误怎么办？

A: Docker 容器默认以 root 用户运行，生成的文件属于 root。可使用 `--user $(id -u):$(id -g)` 参数，但需确保 SDK 目录可写。

### Q: adb 设备显示 unauthorized 怎么办？

A:
1. 确认使用**容器内** adb，且挂载了 `-v "$HOME/.adb:/root/.adb"`
2. 不要用本机 `adb` 与容器 adb 交替连接同一设备
3. 设备端撤销旧授权后重新允许，并勾选「始终允许」

### Q: 安装时报签名不同无法覆盖？

A: 编译时未持久化 `~/.android`，或设备上残留了其他环境安装的同包名应用。挂载 `~/.android` 后重新编译，并 `adb uninstall <package>` 再安装。

### Q: 如何在多个容器间共享 adb 授权？

A: 所有容器挂载同一个 `~/.adb` 即可（`./adb.sh` 与 `compile.sh` 已默认挂载）：

```bash
./adb.sh devices
```

## 构建自定义镜像

如需自定义镜像，可修改 Dockerfile 后重新构建：

```bash
git clone <repository-url>
cd android-dev-docker

./build.sh
# 等价于: docker build -t xianii/android-dev -t android-dev .

docker tag xianii/android-dev myusername/android-dev:latest
docker push myusername/android-dev:latest
```

## 许可证

MIT License
