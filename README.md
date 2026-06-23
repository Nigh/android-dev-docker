# Android Dev Docker

[![Docker Hub](https://img.shields.io/docker/pulls/xianii/android-dev)](https://hub.docker.com/r/xianii/android-dev)

精简的 Android 开发 Docker 镜像，用于**在容器内完成编译与 adb 操作**。请勿混用本机 `adb` 与容器 `adb`，否则会出现反复 USB 授权或 APK 签名不一致无法覆盖安装的问题。

## 镜像信息

| 组件 | 版本 | 说明 |
|------|------|------|
| JDK | OpenJDK 21 | Eclipse Temurin |
| Gradle | — | 使用项目 `./gradlew`（不预装全局 Gradle） |
| Android SDK | 35 (Android 15) | compileSdk 35 |
| Build Tools | 35.0.0 | APK 构建 |
| Platform Tools | 37.0.0 | adb 等工具（版本已 pin） |

## 推荐用法：三个持久化目录

容器每次 `docker run --rm` 都是全新文件系统。以下三个宿主机目录**应始终挂载**，否则每次构建/安装都会出问题：

| 宿主机路径 | 容器路径（root） | 容器路径（`--user`） | 作用 |
|------------|------------------|----------------------|------|
| `~/.gradle` | `/root/.gradle` | `/home/android-dev/.gradle` | Gradle 依赖与构建缓存 |
| `~/.android` | `/root/.android` | `/home/android-dev/.android` | **debug 签名密钥**（`debug.keystore`） |
| `~/.adb` | `/root/.adb` | `/home/android-dev/.adb` | **adb RSA 密钥**（USB 调试授权） |

`./adb.sh`、`./dev.sh adb/install` 与默认 `./run.sh` 均以 **`--user $(id -u):$(id -g)`** 运行，并挂载到 `/home/android-dev/`，避免 root 在宿主机 `~/.adb` 写入密钥导致后续权限错误。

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

挂载 `~/.adb`，传入 USB 设备，并以当前用户运行（与 `./adb.sh` 相同）。`adb` 一律在容器内执行，**不要用本机 adb**。

```bash
docker run --rm \
    --device=/dev/bus/usb \
    --group-add "$(getent group plugdev | cut -d: -f3)" \
    --user "$(id -u):$(id -g)" \
    -e HOME=/home/android-dev \
    -v "$HOME/.adb:/home/android-dev/.adb" \
    xianii/android-dev \
    adb devices
```

或直接：`./adb.sh devices`

### 编译 + 安装（推荐）

```bash
./dev.sh install -u /path/to/your-app --package com.example.app
```

等价于：挂载三个持久化目录 → `assembleDebug` → 卸载旧包（若指定 `--package`）→ `adb install`。

手动分步示例见下方；也可在外部项目用类似 `build.sh` 封装（如 [retroid-controller](https://github.com/xianii/retroid-controller)）。

### 编译 + 安装（手动分步）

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
    --device=/dev/bus/usb \
    --group-add "$(getent group plugdev | cut -d: -f3)" \
    --user "$(id -u):$(id -g)" \
    -e HOME=/home/android-dev \
    -v "$HOME/.adb:/home/android-dev/.adb" \
    -v "$PROJECT:/workspace" \
    -w /workspace \
    xianii/android-dev \
    bash -c 'adb start-server && adb uninstall com.example.app 2>/dev/null; adb install -r -t '"$APK"
```

实际项目里建议用 `./dev.sh` 或项目根目录的封装脚本。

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

或 docker compose（Linux + USB）：

```bash
mkdir -p ~/.gradle ~/.android ~/.adb
docker compose run --rm android-dev
```

## 使用脚本

本仓库脚本默认使用 Hub 镜像 `xianii/android-dev`（可通过环境变量 `ANDROID_DEV_IMAGE` 覆盖）。所有脚本自动挂载 `~/.gradle`、`~/.android`；涉及 adb 时挂载 `~/.adb`。

### dev.sh - 统一入口（推荐）

```bash
./dev.sh compile -u . assembleDebug
./dev.sh install -u . --package com.example.app
./dev.sh adb devices
./dev.sh shell -u
```

### compile.sh - 编译项目

```bash
./compile.sh /path/to/project assembleDebug
./compile.sh -u . assembleRelease    # -u 避免 build/ 归属 root
```

### adb.sh - 容器内 adb

```bash
./adb.sh devices
./adb.sh install -r -t /workspace/app/build/outputs/apk/debug/app-debug.apk
```

### run.sh - 交互式容器

```bash
./run.sh              # 交互式 shell（USB，默认当前用户）
./run.sh --root       # 以 root 运行（不推荐，可能污染 ~/.adb 权限）
```

### build.sh - 构建镜像

```bash
./build.sh              # 标签 latest + 今日日期 (YYYYMMDD)，构建后自动 test
./build.sh 1.2.0        # 额外打 xianii/android-dev:1.2.0
```

CI：推送到 `main` 会 build+test；推送 `v*` 标签会发布到 Docker Hub（需配置 `DOCKERHUB_USERNAME` / `DOCKERHUB_TOKEN` secrets）。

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
4. **Android SDK Platform-Tools 37.0.0** - adb、fastboot 等工具
5. **libusb-1.0-0、usbutils** - 容器内 adb USB 访问
6. **`/home/android-dev`** - `--user` 模式下的 HOME（adb 密钥等）

版本通过 Dockerfile `ARG` 固定，重建镜像不会漂移。项目构建使用 `./gradlew`，不预装全局 Gradle。

### 环境变量

```bash
ANDROID_HOME=/opt/android-sdk
ANDROID_SDK_ROOT=/opt/android-sdk
PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools
```

### 镜像大小

约 1.47GB（JDK + Android SDK；已移除预装 Gradle）

## adb 与设备授权

### 统一使用容器内 adb

| 做法 | 结果 |
|------|------|
| 编译、安装、调试全部走 Docker + 挂载 `~/.adb`（脚本默认 `--user`） | 授权一次，后续稳定 |
| 本机 `adb` 与 Docker `adb` 混用 | 两套密钥，设备反复弹授权 |
| 不挂载 `~/.adb` 或以 root 写密钥 | 每次容器生成新密钥或宿主机权限错误 |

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

### Q: 为什么不预装 Gradle？

A: Android 项目通过 `./gradlew` 使用 wrapper 指定版本。预装全局 Gradle 占 ~145MB 且版本常与项目不一致，已移除。

### Q: 构建时出现权限错误怎么办？

A: 编译时使用 `./compile.sh -u` 或 `./dev.sh compile -u`，以当前用户身份运行容器。`--user` 模式下缓存目录挂载到 `/home/android-dev/` 而非 `/root/`。adb 相关脚本（`adb.sh`、`dev.sh install`）已默认 `--user`。

### Q: USB adb 设备列表为空怎么办？

A:
1. 确认宿主机用户在 `plugdev` 组（`groups` 应包含 `plugdev`）
2. 使用 `./adb.sh devices`（已含 `--device=/dev/bus/usb` 与 `--group-add plugdev`）
3. 确认镜像含 `libusb-1.0-0`（本仓库 Dockerfile 已安装）
4. 若 `~/.adb/adbkey` 曾被 root 创建：`sudo chown -R $USER:$USER ~/.adb` 后重新授权

### Q: 如何使用其他 Android SDK 版本？

A: 在容器内用 `sdkmanager` 安装，或修改 Dockerfile 中的 `ARG` 后 `./build.sh` 重建。

### Q: USB adb 在 macOS/Windows 上可用吗？

A: 基本不行。`--device=/dev/bus/usb` 依赖 Linux 原生 Docker；Docker Desktop 不支持同等 USB 透传。任意平台可编译；adb 安装请用 Linux 或网络 adb（`adb connect`）。

### Q: adb 设备显示 unauthorized 怎么办？

A:
1. 确认使用**容器内** adb，且挂载了 `-v "$HOME/.adb:/home/android-dev/.adb"`（或 `./adb.sh`）
2. 不要用本机 `adb` 与容器 adb 交替连接同一设备
3. 设备端撤销旧授权后重新允许，并勾选「始终允许」
4. 若密钥文件属主为 root，见上条 `chown` 说明

### Q: 安装时报签名不同无法覆盖？

A: 编译时未持久化 `~/.android`，或设备上残留了其他环境安装的同包名应用。挂载 `~/.android` 后重新编译，并 `adb uninstall <package>` 再安装。

### Q: 如何在多个容器间共享 adb 授权？

A: 所有容器挂载同一个 `~/.adb` 即可（`./adb.sh`、`./dev.sh adb` 已默认挂载）：

```bash
./adb.sh devices
```

## 构建自定义镜像

如需自定义镜像，可修改 Dockerfile 后重新构建：

```bash
git clone <repository-url>
cd android-dev-docker

./build.sh
# 等价于: DOCKER_BUILDKIT=1 docker build -t xianii/android-dev:latest -t xianii/android-dev:YYYYMMDD ...

docker tag xianii/android-dev myusername/android-dev:latest
docker push myusername/android-dev:latest
```

## 许可证

MIT License
