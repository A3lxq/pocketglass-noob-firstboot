# ---- Stage 1: shared Android build toolchain (identical across every Pocketglass box,
# so Docker's layer cache reuses this stage locally without a hand-maintained base image). ----
FROM eclipse-temurin:17-jdk-jammy AS apkbuilder
ENV ANDROID_SDK_ROOT=/opt/android-sdk
ENV PATH=$PATH:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$ANDROID_SDK_ROOT/platform-tools
RUN apt-get update && apt-get install -y --no-install-recommends unzip curl zip && rm -rf /var/lib/apt/lists/*
RUN mkdir -p $ANDROID_SDK_ROOT/cmdline-tools && \
    curl -sSL -o /tmp/cmdline-tools.zip https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip && \
    unzip -q /tmp/cmdline-tools.zip -d $ANDROID_SDK_ROOT/cmdline-tools && \
    mv $ANDROID_SDK_ROOT/cmdline-tools/cmdline-tools $ANDROID_SDK_ROOT/cmdline-tools/latest && \
    rm /tmp/cmdline-tools.zip
RUN yes | sdkmanager --licenses >/dev/null 2>&1 || true && \
    sdkmanager --install "platforms;android-34" "build-tools;34.0.0" >/tmp/sdkmanager.log 2>&1
ENV BUILD_TOOLS=$ANDROID_SDK_ROOT/build-tools/34.0.0
ENV ANDROID_JAR=$ANDROID_SDK_ROOT/platforms/android-34/android.jar
RUN keytool -genkeypair -v -keystore /opt/debug.keystore -storepass android -alias androiddebugkey \
    -keypass android -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Pocketglass Debug, OU=CTF, O=Pocketglass, L=NA, S=NA, C=US"

# ---- Stage 2: build THIS box's specific APK from its own app/ sources. ----
FROM apkbuilder AS appbuild
WORKDIR /build
COPY docker/app/ /build/app/
RUN mkdir -p gen compiled classes out && \
    $BUILD_TOOLS/aapt2 compile --dir app/res -o compiled.zip && \
    $BUILD_TOOLS/aapt2 link -o base_unsigned.apk -I $ANDROID_JAR --manifest app/AndroidManifest.xml --java gen compiled.zip && \
    (find gen -name "*.java"; find app/src -name "*.java") > sources.txt && \
    javac -cp $ANDROID_JAR -d classes @sources.txt && \
    $BUILD_TOOLS/d8 --output out --lib $ANDROID_JAR $(find classes -name "*.class") && \
    cp base_unsigned.apk out/app_unsigned.apk && \
    (cd out && zip -j app_unsigned.apk classes.dex) && \
    $BUILD_TOOLS/apksigner sign --ks /opt/debug.keystore --ks-pass pass:android --key-pass pass:android \
        --out /build/driftwoodpay.apk out/app_unsigned.apk

# ---- Stage 3: slim runtime image -- just the backend + the built APK, no Android SDK. ----
FROM debian:12-slim
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends python3 python3-pip && \
    pip3 install --break-system-packages --no-cache-dir flask && \
    rm -rf /var/lib/apt/lists/*
COPY --from=appbuild /build/driftwoodpay.apk /opt/driftwoodpay.apk
COPY docker/generate_flags.py /opt/generate_flags.py
COPY docker/app.py /opt/app.py
EXPOSE 5000
ENV PYTHONUNBUFFERED=1
CMD ["python3", "/opt/app.py"]
