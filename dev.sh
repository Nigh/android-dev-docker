#!/bin/bash
# 统一开发入口：compile / install / adb / shell
# 用法:
#   ./dev.sh compile [-u] [项目路径] [gradle 任务]
#   ./dev.sh install [-u] [--apk PATH] [--package PKG] [项目路径] [gradle 任务]
#   ./dev.sh adb <adb-args...>
#   ./dev.sh shell [-u]

set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

usage() {
    cat <<'EOF'
用法:
  ./dev.sh compile [-u] [项目路径] [gradle 任务]
  ./dev.sh install [-u] [--apk PATH] [--package PKG] [项目路径] [gradle 任务]
  ./dev.sh adb <adb-args...>
  ./dev.sh shell [-u]

示例:
  ./dev.sh compile . assembleDebug
  ./dev.sh install -u . --package com.example.app
  ./dev.sh adb devices
  ./dev.sh shell -u
EOF
}

cmd="${1:-}"
shift || true

case "$cmd" in
    compile)
        exec "$SCRIPT_DIR/compile.sh" "$@"
        ;;
    adb)
        exec "$SCRIPT_DIR/adb.sh" "$@"
        ;;
    shell)
        exec "$SCRIPT_DIR/run.sh" "$@"
        ;;
    install)
        USE_CURRENT_USER=false
        APK=""
        PACKAGE=""
        PROJECT_PATH=""
        GRADLE_TASK="assembleDebug"

        while [[ $# -gt 0 ]]; do
            case $1 in
                -u|--user) USE_CURRENT_USER=true; shift ;;
                --apk) APK="$2"; shift 2 ;;
                --package) PACKAGE="$2"; shift 2 ;;
                -h|--help) usage; exit 0 ;;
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
        PROJECT_PATH="$(realpath "$PROJECT_PATH")"

        compile_args=("$PROJECT_PATH" "$GRADLE_TASK")
        if [ "$USE_CURRENT_USER" = true ]; then
            compile_args=(-u "$PROJECT_PATH" "$GRADLE_TASK")
        fi
        "$SCRIPT_DIR/compile.sh" "${compile_args[@]}"

        if [ -n "$APK" ]; then
            APK="$(realpath "$APK")"
        else
            APK="$(find "$PROJECT_PATH" -path '*/build/outputs/apk/*/*.apk' -type f ! -name '*-unsigned.apk' -printf '%T@ %p\n' 2>/dev/null \
                | sort -rn | head -1 | cut -d' ' -f2-)"
            if [ -z "$APK" ]; then
                echo "错误: 未找到 APK，请用 --apk 指定路径"
                exit 1
            fi
            echo "使用 APK: $APK"
        fi

        case "$APK" in
            "$PROJECT_PATH"/*) ;;
            *)
                echo "错误: APK 须在项目目录内: $PROJECT_PATH"
                exit 1
                ;;
        esac

        container_apk="/workspace/${APK#"$PROJECT_PATH"/}"
        adb_args=(install -r -t "$container_apk")
        install_cmd="$ADB_INIT
ensure_adb_key"
        if [ -n "$PACKAGE" ]; then
            install_cmd="$install_cmd
adb uninstall '$PACKAGE' 2>/dev/null || true"
        fi
        install_cmd="$install_cmd
exec adb $(printf '%q ' "${adb_args[@]}")"

        # shellcheck disable=SC2086
        docker_run --usb --user --project "$PROJECT_PATH" bash -c "$install_cmd"
        ;;
    ""|-h|--help|help)
        usage
        ;;
    *)
        echo "未知子命令: $cmd"
        usage
        exit 1
        ;;
esac
