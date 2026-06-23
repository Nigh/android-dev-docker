# syntax=docker/dockerfile:1
FROM eclipse-temurin:21-jdk

ARG CMDLINE_TOOLS_BUILD=11076708
ARG ANDROID_PLATFORM=android-35
ARG BUILD_TOOLS_VERSION=35.0.0
ARG PLATFORM_TOOLS_VERSION=37.0.0

ENV ANDROID_HOME=/opt/android-sdk
ENV ANDROID_SDK_ROOT=$ANDROID_HOME
ENV PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update && \
    apt-get install -y --no-install-recommends wget unzip && \
    rm -rf /var/lib/apt/lists/*

RUN --mount=type=cache,target=/tmp/dl \
    mkdir -p $ANDROID_HOME/cmdline-tools && \
    wget -q "https://dl.google.com/android/repository/commandlinetools-linux-${CMDLINE_TOOLS_BUILD}_latest.zip" \
        -O /tmp/dl/cmdline-tools.zip && \
    unzip -q /tmp/dl/cmdline-tools.zip -d $ANDROID_HOME/cmdline-tools && \
    mv $ANDROID_HOME/cmdline-tools/cmdline-tools $ANDROID_HOME/cmdline-tools/latest

RUN set -eux; \
    yes | sdkmanager --licenses; \
    sdkmanager --install \
        "platforms;${ANDROID_PLATFORM}" \
        "build-tools;${BUILD_TOOLS_VERSION}" \
        "platform-tools"; \
    sdkmanager --list_installed | grep -q "platform-tools.*${PLATFORM_TOOLS_VERSION}"

RUN apt-get purge -y --auto-remove wget unzip && \
    rm -rf /var/lib/apt/lists/*

# adb USB: libusb stack + non-root HOME for --user $(id -u):$(id -g) runs
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update && \
    apt-get install -y --no-install-recommends libusb-1.0-0 usbutils && \
    rm -rf /var/lib/apt/lists/*

RUN groupadd -g 46 plugdev || true; \
    useradd -m -d /home/android-dev -s /bin/bash android-dev || true; \
    mkdir -p /home/android-dev/.adb && chmod 755 /home/android-dev

WORKDIR /workspace

CMD ["bash"]
