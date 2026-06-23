# Shared docker helpers — source from repo scripts, do not execute directly.
DOCKER_IMAGE="${ANDROID_DEV_IMAGE:-xianii/android-dev}"

plugdev_gid() {
    getent group plugdev 2>/dev/null | cut -d: -f3 || true
}

ensure_cache_dirs() {
    mkdir -p "$HOME/.gradle" "$HOME/.android" "$HOME/.adb"
}

warn_adb_key_permissions() {
    if [ -e "$HOME/.adb/adbkey" ] && [ ! -r "$HOME/.adb/adbkey" ]; then
        echo "Warning: ~/.adb/adbkey is not readable (often root-owned from an old container run)." >&2
        echo "Fix: sudo chown -R \"$(id -un):$(id -gn)\" \"$HOME/.adb\"" >&2
        echo "Then remove the key and re-run ./adb.sh devices to regenerate." >&2
    fi
}

container_home() {
    if [ -n "${DOCKER_RUN_USER:-}" ]; then
        echo "/home/android-dev"
    else
        echo "/root"
    fi
}

# Usage: docker_run [--interactive] [--usb] [--user] [--project DIR] [--] <command...>
docker_run() {
    local usb=0 interactive=0
    local project=""
    DOCKER_RUN_USER=""

    while [ $# -gt 0 ]; do
        case "$1" in
            --interactive) interactive=1; shift ;;
            --usb) usb=1; shift ;;
            --user) DOCKER_RUN_USER=1; shift ;;
            --project)
                project="$2"
                shift 2
                ;;
            --) shift; break ;;
            *) break ;;
        esac
    done

    ensure_cache_dirs

    local home
    home="$(container_home)"

    local -a args=(docker run --rm)
    if [ "$interactive" -eq 1 ]; then
        args+=(-it --init)
    fi
    if [ -n "$DOCKER_RUN_USER" ]; then
        args+=(--user "$(id -u):$(id -g)" -e "HOME=$home")
    fi

    args+=(
        -v "$HOME/.gradle:$home/.gradle"
        -v "$HOME/.android:$home/.android"
        -e "GRADLE_USER_HOME=$home/.gradle"
        -e "ANDROID_SDK_HOME=$home/.android"
    )
    if [ "$usb" -eq 1 ] || [ -n "$DOCKER_RUN_USER" ]; then
        args+=(-v "$HOME/.adb:$home/.adb")
    fi
    if [ -n "$project" ]; then
        args+=(-v "$(realpath "$project"):/workspace" -w /workspace)
    fi
    if [ "$usb" -eq 1 ]; then
        args+=(--device=/dev/bus/usb)
        local plugdev
        plugdev="$(plugdev_gid)"
        if [ -n "$plugdev" ]; then
            args+=(--group-add "$plugdev")
        fi
    fi
    args+=("$DOCKER_IMAGE" "$@")
    "${args[@]}"
}

ADB_INIT='
ensure_adb_key() {
    mkdir -p "$HOME/.adb"
    chmod 700 "$HOME/.adb"
    if [ ! -s "$HOME/.adb/adbkey" ]; then
        adb keygen "$HOME/.adb/adbkey"
        chmod 600 "$HOME/.adb/adbkey"
        echo "==> New adb key in ~/.adb — authorize once on device (Always allow)."
    fi
    adb start-server >/dev/null 2>&1
}
'
