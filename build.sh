#!/bin/bash
# 构建 Docker 镜像并运行测试
# 用法: ./build.sh [版本标签]   默认标签为 YYYYMMDD
set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
VERSION="${1:-$(date +%Y%m%d)}"

export DOCKER_BUILDKIT=1
docker build \
    -t xianii/android-dev:latest \
    -t "xianii/android-dev:${VERSION}" \
    -t android-dev \
    "$SCRIPT_DIR"

ANDROID_DEV_IMAGE=xianii/android-dev "$SCRIPT_DIR/test.sh"
echo "镜像已构建: xianii/android-dev:latest, xianii/android-dev:${VERSION}"
