# Shared docker helpers — source from repo scripts, do not execute directly.
DOCKER_IMAGE="${ANDROID_DEV_IMAGE:-xianii/android-dev}"

ensure_cache_dirs() {
    mkdir -p "$HOME/.gradle" "$HOME/.android" "$HOME/.adb"
}

# Usage: docker_run [--usb] [--project DIR] -- <command...>
docker_run() {
    local usb=0
    local project=""
    while [ $# -gt 0 ]; do
        case "$1" in
            --usb) usb=1; shift ;;
            --project)
                project="$2"
                shift 2
                ;;
            --) shift; break ;;
            *) break ;;
        esac
    done

    ensure_cache_dirs

    local -a args=(
        docker run --rm
        -v "$HOME/.gradle:/root/.gradle"
        -v "$HOME/.android:/root/.android"
        -v "$HOME/.adb:/root/.adb"
    )
    if [ -n "$project" ]; then
        args+=(-v "$(realpath "$project"):/workspace" -w /workspace)
    fi
    if [ "$usb" -eq 1 ]; then
        args+=(--device=/dev/bus/usb)
    fi
    args+=("$DOCKER_IMAGE" "$@")
    "${args[@]}"
}

ADB_INIT='
ensure_adb_key() {
    if [ ! -s /root/.adb/adbkey ]; then
        adb keygen /root/.adb/adbkey
        chmod 600 /root/.adb/adbkey
        echo "==> New adb key in ~/.adb — authorize once on device (Always allow)."
    fi
    adb start-server >/dev/null 2>&1
}
'
