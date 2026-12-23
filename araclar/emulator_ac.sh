#!/usr/bin/env bash
# GitHub makinesinde Android emülatörünü kurup açar.
set -euo pipefail
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm4all.rules >/dev/null
sudo udevadm control --reload-rules && sudo udevadm trigger --name-match=kvm
export PATH="$ANDROID_HOME/platform-tools:$PATH"
echo "$ANDROID_HOME/platform-tools" >> "$GITHUB_PATH"
SDK="$ANDROID_HOME/cmdline-tools/latest/bin"
GORUNTU="system-images;android-${API};google_apis;x86_64"
(yes || true) 2>/dev/null | "$SDK/sdkmanager" --licenses >/dev/null 2>&1 || true
"$SDK/sdkmanager" --install "emulator" "platform-tools" "$GORUNTU" >/dev/null
echo no | "$SDK/avdmanager" create avd -f -n deneme -k "$GORUNTU" -d "$PROFIL" >/dev/null
CFG="$HOME/.android/avd/deneme.avd/config.ini"
[ -f "$CFG" ] || CFG="$HOME/.config/.android/avd/deneme.avd/config.ini"
{ echo "hw.ramSize=4096"; echo "disk.dataPartition.size=6G"; echo "hw.keyboard=no"; } >> "$CFG"
nohup "$ANDROID_HOME/emulator/emulator" -avd deneme -no-window -gpu swiftshader_indirect \
  -no-snapshot -noaudio -no-boot-anim -camera-back virtualscene -cores 4 > emulator.log 2>&1 &
timeout 300 adb wait-for-device
timeout 300 adb shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 1; done'
adb shell settings put global window_animation_scale 0
adb shell settings put global transition_animation_scale 0
adb shell settings put secure show_ime_with_hard_keyboard 1
adb shell settings put system screen_off_timeout 1800000
adb shell input keyevent 82
sleep 8
adb shell wm size
