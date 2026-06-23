#!/bin/bash
# 运行 Android 开发容器（交互式，含 USB adb）
# 用法: ./run.sh [选项]
#   -u, --user    使用当前用户权限（需要先确保缓存目录可写）
#   -h, --help    显示帮助信息

set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

USE_CURRENT_USER=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -u|--user)
            USE_CURRENT_USER=true
            shift
            ;;
        -h|--help)
            echo "用法: ./run.sh [选项]"
            echo "  -u, --user    使用当前用户权限"
            echo "  -h, --help    显示帮助信息"
            exit 0
            ;;
        *)
            echo "未知选项: $1"
            exit 1
            ;;
    esac
done

ensure_cache_dirs

PROJECT="$(pwd)"
EXTRA=()
if [ "$USE_CURRENT_USER" = true ]; then
    EXTRA+=(--user "$(id -u):$(id -g)")
fi

docker run -it --rm "${EXTRA[@]}" \
    -v "$PROJECT:/workspace" \
    -v "$HOME/.gradle:/root/.gradle" \
    -v "$HOME/.android:/root/.android" \
    -v "$HOME/.adb:/root/.adb" \
    --device=/dev/bus/usb \
    -w /workspace \
    "$DOCKER_IMAGE" \
    bash
