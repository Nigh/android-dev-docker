# 基础镜像
FROM eclipse-temurin:21-jdk

# 环境变量
ENV ANDROID_HOME=/opt/android-sdk
ENV ANDROID_SDK_ROOT=$ANDROID_HOME
ENV PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools

# 安装依赖
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    wget \
    unzip \
    && rm -rf /var/lib/apt/lists/*

# 下载并安装 Android SDK cmdline-tools
RUN mkdir -p $ANDROID_HOME/cmdline-tools && \
    cd /tmp && \
    wget -q https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip -O cmdline-tools.zip && \
    unzip -q cmdline-tools.zip -d $ANDROID_HOME/cmdline-tools && \
    mv $ANDROID_HOME/cmdline-tools/cmdline-tools $ANDROID_HOME/cmdline-tools/latest && \
    rm cmdline-tools.zip

# 安装必需 SDK 组件
RUN yes | sdkmanager --licenses > /dev/null 2>&1 && \
    sdkmanager --install \
    "platforms;android-35" \
    "build-tools;35.0.0" \
    "platform-tools"

# 安装 Gradle 8.9
RUN cd /tmp && \
    wget -q https://services.gradle.org/distributions/gradle-8.9-bin.zip -O gradle.zip && \
    unzip -q gradle.zip -d /opt && \
    mv /opt/gradle-8.9 /opt/gradle && \
    rm gradle.zip && \
    ln -s /opt/gradle/bin/gradle /usr/local/bin/gradle

# 清理
RUN apt-get purge -y --auto-remove wget unzip && \
    rm -rf /var/lib/apt/lists/*

# 设置工作目录
WORKDIR /workspace

# 默认命令
CMD ["bash"]