#!/bin/bash
# 使用 Docker 编译 Android 项目
# 用法: ./compile.sh [选项] <项目路径> [gradle 任务]
# 示例: ./compile.sh /path/to/project assembleDebug
#       ./compile.sh -u . assembleDebug

set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

USE_CURRENT_USER=false
PROJECT_PATH=""
GRADLE_TASK="assembleDebug"

while [[ $# -gt 0 ]]; do
    case $1 in
        -u|--user)
            USE_CURRENT_USER=true
            shift
            ;;
        -h|--help)
            echo "用法: $0 [选项] <项目路径> [gradle 任务]"
            echo "  -u, --user    使用当前用户权限（避免 build/ 归属 root）"
            exit 0
            ;;
        -*)
            echo "未知选项: $1"
            exit 1
            ;;
        *)
            if [ -z "$PROJECT_PATH" ]; then
                PROJECT_PATH="$1"
            else
                GRADLE_TASK="$1"
            fi
            shift
            ;;
    esac
done

PROJECT_PATH="${PROJECT_PATH:-.}"

if [ ! -d "$PROJECT_PATH" ]; then
    echo "错误: 项目路径不存在: $PROJECT_PATH"
    exit 1
fi

if [ ! -f "$PROJECT_PATH/gradlew" ]; then
    echo "错误: 项目路径中未找到 gradlew 脚本"
    exit 1
fi

echo "使用 Docker 镜像 $DOCKER_IMAGE 编译项目: $PROJECT_PATH"
echo "执行 Gradle 任务: $GRADLE_TASK"

if [ "$USE_CURRENT_USER" = true ]; then
    docker_run --user --project "$PROJECT_PATH" -- ./gradlew "$GRADLE_TASK"
else
    docker_run --project "$PROJECT_PATH" -- ./gradlew "$GRADLE_TASK"
fi

echo "编译完成！"
