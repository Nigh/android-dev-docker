#!/bin/bash
# 容器内 adb — 勿用本机 adb
# 用法: ./adb.sh <adb-args...>
# 示例: ./adb.sh devices

set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

if [ $# -eq 0 ]; then
    echo "用法: $0 <adb-args...>   例: $0 devices" >&2
    exit 1
fi

warn_adb_key_permissions

# shellcheck disable=SC2046
docker_run --usb --user bash -c "$ADB_INIT
ensure_adb_key
exec adb $(printf '%q ' "$@")
"
