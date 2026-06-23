#!/bin/bash
# 测试 Docker 镜像是否正常工作
set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

echo "=== 测试 Android 开发 Docker 镜像 ($DOCKER_IMAGE) ==="
echo ""

echo "1. 测试 Java 版本:"
docker run --rm "$DOCKER_IMAGE" java -version
echo ""

echo "2. 测试 Gradle 版本:"
docker run --rm "$DOCKER_IMAGE" gradle --version | head -20
echo ""

echo "3. 测试 Android SDK 组件:"
docker run --rm "$DOCKER_IMAGE" /opt/android-sdk/cmdline-tools/latest/bin/sdkmanager --list_installed
echo ""

echo "4. 测试 adb:"
docker run --rm "$DOCKER_IMAGE" adb version
echo ""

echo "5. 测试环境变量:"
docker run --rm "$DOCKER_IMAGE" env | grep -E "(ANDROID_HOME|ANDROID_SDK_ROOT|PATH)"
echo ""

echo "6. 测试持久化目录挂载:"
ensure_cache_dirs
docker_run -- adb get-state 2>/dev/null || true
echo "    ~/.gradle ~/.android ~/.adb 已就绪"
echo ""

echo "=== 所有测试通过！ ==="
