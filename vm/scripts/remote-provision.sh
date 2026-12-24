#!/usr/bin/env bash
# remote-provision.sh -- runs INSIDE the guest (invoked by provision.sh
# over SSH as ctfbuilder, with sudo). Native build: installs the same
# Android SDK toolchain the Docker build's apkbuilder stage uses (no
# Docker anywhere here), rebuilds the identical signed APK from the
# scp'd app/ sources, and runs the identical Flask backend as a
# systemd service instead of a container process. Idempotent.
#
# Flags are STATIC (same convention as every other VM on this
# platform): CTF_SECRET is set to the fixed RELEASE_SECRET at
# provisioning time via the systemd unit's environment, not read from
# a per-deployment env var like the Docker build.
set -euo pipefail

: "${RELEASE_SECRET:?RELEASE_SECRET must be passed in (never hardcode it here -- this script is public)}"

echo "[*] Installing Android SDK build toolchain..."
export ANDROID_SDK_ROOT=/opt/android-sdk
sudo mkdir -p "$ANDROID_SDK_ROOT/cmdline-tools"
if [ ! -d "$ANDROID_SDK_ROOT/cmdline-tools/latest" ]; then
  curl -sSL --http1.1 --retry 3 -o /tmp/cmdline-tools.zip https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
  sudo unzip -q /tmp/cmdline-tools.zip -d "$ANDROID_SDK_ROOT/cmdline-tools"
  sudo mv "$ANDROID_SDK_ROOT/cmdline-tools/cmdline-tools" "$ANDROID_SDK_ROOT/cmdline-tools/latest"
  rm /tmp/cmdline-tools.zip
fi
export PATH="$PATH:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin"
yes | sudo "$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager" --licenses >/dev/null 2>&1 || true
sudo "$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$ANDROID_SDK_ROOT" \
  --install "platforms;android-34" "build-tools;34.0.0" >/tmp/sdkmanager.log 2>&1
BUILD_TOOLS="$ANDROID_SDK_ROOT/build-tools/34.0.0"
ANDROID_JAR="$ANDROID_SDK_ROOT/platforms/android-34/android.jar"

if [ ! -f /opt/debug.keystore ]; then
  sudo keytool -genkeypair -v -keystore /opt/debug.keystore -storepass android -alias androiddebugkey \
    -keypass android -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Pocketglass Debug, OU=CTF, O=Pocketglass, L=NA, S=NA, C=US" 2>&1 | tail -3
fi

echo "[*] Building the app APK natively..."
rm -rf /tmp/apkbuild && mkdir -p /tmp/apkbuild
cp -r /tmp/app /tmp/apkbuild/app
cd /tmp/apkbuild
mkdir -p gen compiled classes out
"$BUILD_TOOLS/aapt2" compile --dir app/res -o compiled.zip
"$BUILD_TOOLS/aapt2" link -o base_unsigned.apk -I "$ANDROID_JAR" --manifest app/AndroidManifest.xml --java gen compiled.zip
(find gen -name "*.java"; find app/src -name "*.java") > sources.txt
javac -cp "$ANDROID_JAR" -d classes @sources.txt
"$BUILD_TOOLS/d8" --output out --lib "$ANDROID_JAR" $(find classes -name "*.class")
cp base_unsigned.apk out/app_unsigned.apk
(cd out && zip -j app_unsigned.apk classes.dex)
if [ -d app/lib ]; then (cd app && zip -r /tmp/apkbuild/out/app_unsigned.apk lib); fi
"$BUILD_TOOLS/apksigner" sign --ks /opt/debug.keystore --ks-pass pass:android --key-pass pass:android \
  --out /tmp/apkbuild/app-signed.apk out/app_unsigned.apk
sudo mkdir -p /opt
sudo cp /tmp/apkbuild/app-signed.apk /opt/driftwoodpay.apk

echo "[*] Installing backend..."
sudo cp /tmp/app.py /opt/app.py
sudo cp /tmp/generate_flags.py /opt/generate_flags.py
if [ -d /tmp/sandbox ]; then sudo cp -r /tmp/sandbox /opt/sandbox; fi

sudo tee /etc/systemd/system/pocketglass.service >/dev/null <<SERVICEEOF
[Unit]
Description=Pocketglass backend
After=network.target

[Service]
Environment=CTF_SECRET=$RELEASE_SECRET
WorkingDirectory=/opt
ExecStart=/usr/bin/python3 /opt/app.py
Restart=always
User=root

[Install]
WantedBy=multi-user.target
SERVICEEOF

sudo systemctl daemon-reload
sudo systemctl enable pocketglass.service
sudo systemctl restart pocketglass.service
sleep 2
sudo systemctl is-active pocketglass.service

echo "Done."
