#!/bin/bash
# 运行 Android 开发容器
# 用法: ./run.sh [选项]
#   -u, --user    使用当前用户权限（需要先确保 SDK 目录可写）
#   -h, --help    显示帮助信息

DOCKER_IMAGE="android-dev"
USE_CURRENT_USER=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -u|--user)
            USE_CURRENT_USER=true
            shift
            ;;
        -h|--help)
            echo "用法: ./run.sh [选项]"
            echo "  -u, --user    使用当前用户权限（需要先确保 SDK 目录可写）"
            echo "  -h, --help    显示帮助信息"
            exit 0
            ;;
        *)
            echo "未知选项: $1"
            exit 1
            ;;
    esac
done

DOCKER_ARGS="-it --rm"
DOCKER_ARGS="$DOCKER_ARGS -v \"$(pwd):/workspace\""

if [ "$USE_CURRENT_USER" = true ]; then
    DOCKER_ARGS="$DOCKER_ARGS --user $(id -u):$(id -g)"
fi

eval docker run $DOCKER_ARGS $DOCKER_IMAGE