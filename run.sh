#!/bin/bash
# 运行 Android 开发容器（交互式，含 USB adb）
# 用法: ./run.sh [选项]
#   --root        以 root 运行（默认以当前用户运行，避免 ~/.adb 等被 root 写入）
#   -u, --user    同默认行为（兼容旧用法）
#   -h, --help    显示帮助信息

set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

USE_ROOT=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --root)
            USE_ROOT=true
            shift
            ;;
        -u|--user)
            shift
            ;;
        -h|--help)
            echo "用法: ./run.sh [选项]"
            echo "  --root        以 root 运行"
            echo "  -u, --user    以当前用户运行（默认）"
            echo "  -h, --help    显示帮助信息"
            exit 0
            ;;
        *)
            echo "未知选项: $1"
            exit 1
            ;;
    esac
done

if [ "$USE_ROOT" = true ]; then
    docker_run --interactive --usb --project "$(pwd)" -- bash
else
    docker_run --interactive --usb --user --project "$(pwd)" -- bash
fi
