#!/bin/bash
# 使用 Docker 编译 Android 项目
# 用法: ./compile.sh <项目路径> [gradle 任务]
# 示例: ./compile.sh /path/to/project assembleDebug

set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

PROJECT_PATH="${1:-.}"
GRADLE_TASK="${2:-assembleDebug}"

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

docker_run --project "$PROJECT_PATH" -- ./gradlew "$GRADLE_TASK"

echo "编译完成！"
