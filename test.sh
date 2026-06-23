#!/bin/bash
# 测试 Docker 镜像是否正常工作
set -e

DOCKER_IMAGE="android-dev"

echo "=== 测试 Android 开发 Docker 镜像 ==="
echo ""

echo "1. 测试 Java 版本:"
docker run --rm $DOCKER_IMAGE java -version
echo ""

echo "2. 测试 Gradle 版本:"
docker run --rm $DOCKER_IMAGE gradle --version | head -20
echo ""

echo "3. 测试 Android SDK 组件:"
docker run --rm $DOCKER_IMAGE /opt/android-sdk/cmdline-tools/latest/bin/sdkmanager --list_installed
echo ""

echo "4. 测试环境变量:"
docker run --rm $DOCKER_IMAGE env | grep -E "(ANDROID_HOME|ANDROID_SDK_ROOT|PATH)"
echo ""

echo "=== 所有测试通过！ ==="