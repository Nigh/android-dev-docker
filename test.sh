#!/bin/bash
# 测试 Docker 镜像是否正常工作
set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

echo "=== 测试 Android 开发 Docker 镜像 ($DOCKER_IMAGE) ==="

docker run --rm "$DOCKER_IMAGE" bash -c '
set -euo pipefail
fail() { echo "FAIL: $*" >&2; exit 1; }

echo "1. Java"
java -version >/dev/null 2>&1 || fail "java missing"

echo "2. Android SDK"
sdkmanager --list_installed | grep -q "build-tools;35.0.0" || fail "build-tools 35.0.0 missing"
sdkmanager --list_installed | grep -q "platforms;android-35" || fail "platform android-35 missing"
sdkmanager --list_installed | grep -q "platform-tools.*37.0.0" || fail "platform-tools 37.0.0 missing"

echo "3. adb"
adb version | grep -q "Version 37.0.0" || fail "adb version mismatch"

echo "4. env"
[ "$ANDROID_HOME" = /opt/android-sdk ] || fail "ANDROID_HOME wrong"
[ "$ANDROID_SDK_ROOT" = /opt/android-sdk ] || fail "ANDROID_SDK_ROOT wrong"
echo "$PATH" | grep -q platform-tools || fail "PATH missing platform-tools"

echo "5. no global gradle (projects use ./gradlew)"
if command -v gradle >/dev/null 2>&1; then
    fail "unexpected global gradle installed"
fi

echo "6. USB deps"
dpkg -s libusb-1.0-0 >/dev/null 2>&1 || fail "libusb-1.0-0 missing"
command -v lsusb >/dev/null 2>&1 || fail "usbutils (lsusb) missing"

echo "7. non-root HOME for --user runs"
[ -d /home/android-dev ] || fail "/home/android-dev missing"
[ -d /home/android-dev/.adb ] || fail "/home/android-dev/.adb missing"

echo "ALL_OK"
'

ensure_cache_dirs
home="$(container_home)"
docker run --rm \
    -v "$HOME/.gradle:${home}/.gradle" \
    -v "$HOME/.android:${home}/.android" \
    -v "$HOME/.adb:${home}/.adb" \
    -e "GRADLE_USER_HOME=${home}/.gradle" \
    -e "ANDROID_SDK_HOME=${home}/.android" \
    "$DOCKER_IMAGE" bash -c '
set -euo pipefail
[ -d /root/.gradle ] && [ -d /root/.android ] && [ -d /root/.adb ] || { echo "FAIL: cache mounts missing"; exit 1; }
echo "8. volume mounts OK"
'

docker run --rm \
    --user "$(id -u):$(id -g)" \
    -e HOME=/home/android-dev \
    -v "$HOME/.adb:/home/android-dev/.adb" \
    "$DOCKER_IMAGE" bash -c '
set -euo pipefail
[ "$HOME" = /home/android-dev ] || { echo "FAIL: HOME wrong for --user run"; exit 1; }
[ -d "$HOME/.adb" ] || { echo "FAIL: adb mount target missing"; exit 1; }
echo "9. --user HOME OK"
'

echo ""
echo "=== 所有测试通过！ ==="
