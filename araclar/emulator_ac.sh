#!/usr/bin/env bash
# GitHub makinesinde Android emülatörünü kurup açar.
set -euo pipefail
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm4all.rules >/dev/null
sudo udevadm control --reload-rules && sudo udevadm trigger --name-match=kvm
sudo chmod 666 /dev/kvm
# Gizli depoda GitHub'ın makinesi daha küçüktür: bu denemede kullanılmayan
# hazır araçlar silinir, yoksa Android görüntüsü diske sığmıyor.
if [ -n "${GITHUB_ACTIONS:-}" ]; then
  sudo rm -rf /usr/share/dotnet /usr/local/.ghcup /opt/hostedtoolcache/CodeQL /usr/share/swift
fi
df -h / | tail -1
mkdir -p cikti
# avdmanager ile emulator aynı klasöre baksın.
export ANDROID_AVD_HOME="$HOME/avd"
mkdir -p "$ANDROID_AVD_HOME"
export PATH="$ANDROID_HOME/platform-tools:$PATH"
echo "$ANDROID_HOME/platform-tools" >> "$GITHUB_PATH"
SDK="$ANDROID_HOME/cmdline-tools/latest/bin"
# Eski Android'lerde Google klavyesi ekranın üstüne tanıtım kutusu açıyor;
# onlarda sade klavyeli görüntü kullanılır.
TUR=google_apis
[ "$API" -lt 30 ] && TUR=default
GORUNTU="system-images;android-${API};${TUR};x86_64"
(yes || true) 2>/dev/null | "$SDK/sdkmanager" --licenses >/dev/null 2>&1 || true
"$SDK/sdkmanager" --install "emulator" "platform-tools" "$GORUNTU" >/dev/null
echo no | "$SDK/avdmanager" create avd -f -n deneme -k "$GORUNTU" -d "$PROFIL" >/dev/null
CFG="$ANDROID_AVD_HOME/deneme.avd/config.ini"
{ echo "hw.ramSize=4096"; echo "disk.dataPartition.size=4G"; echo "hw.keyboard=no"; } >> "$CFG"
# swiftshader_indirect ile emülatörün kendisi çizim kutularında çöküyor;
# swangle ve Skia ile aynı ekranlar sorunsuz.
# Android 7 ise yalnız eski çizici ile ve kamerasız açılıyor.
CIZIM=swangle_indirect; KAMERA=virtualscene; CEKIRDEK=$(nproc)
[ "$CEKIRDEK" -gt 4 ] && CEKIRDEK=4
# Eski Android'de sanal oda kamerası fotoğraf çekemiyor.
[ "$API" -lt 30 ] && KAMERA=emulated
[ "$API" -lt 26 ] && { CIZIM=swiftshader_indirect; KAMERA=none; CEKIRDEK=2; }
nohup "$ANDROID_HOME/emulator/emulator" -avd deneme -no-window -gpu "$CIZIM" \
  -no-snapshot -noaudio -no-boot-anim -camera-back "$KAMERA" -cores "$CEKIRDEK" > cikti/emulator.log 2>&1 &
E=$!
acildi=
for _ in $(seq 45); do
  kill -0 "$E" 2>/dev/null || { echo "Emülatör kapandı"; break; }
  if [ "$(timeout 10 adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; then acildi=1; break; fi
  sleep 3
done
if [ -z "$acildi" ]; then
  timeout 20 adb logcat -d 2>/dev/null | grep -E "FATAL|crash|E/|F/" | tail -40 | cut -c1-200 || true
  tail -60 cikti/emulator.log; adb devices; exit 1; fi
adb shell settings put global window_animation_scale 0
adb shell settings put global transition_animation_scale 0
adb shell settings put secure show_ime_with_hard_keyboard 1
adb shell settings put system screen_off_timeout 1800000
# Yavaş makinede başka uygulamaların "yanıt vermiyor" pencereleri araya girmesin.
adb shell settings put global hide_error_dialogs 1
adb shell input keyevent 82
timeout 120 adb shell am wait-for-broadcast-idle >/dev/null 2>&1 || true
for _ in $(seq 24); do
  # Bazı Android sürümleri bu dosyayı okutmaz; o zaman yalnız beklenir.
  Y=$(adb shell cat /proc/loadavg 2>/dev/null | cut -d. -f1 || true)
  case "$Y" in ''|*[!0-9]*) sleep 40; break;; esac
  [ "${Y:-9}" -lt 4 ] && break
  sleep 5
done
# Küçük makinede ekran, aynı düzende kalarak daha az noktayla çizilir; yoksa
# ağır ekranlarda düğme adları denemeye yetişmiyor.
if [ "$(nproc)" -lt 4 ]; then
  case "$PROFIL" in
    pixel_tablet) adb shell "wm size 1280x800; wm density 160" ;;
    pixel_6) adb shell "wm size 720x1600; wm density 280" ;;
  esac
  sleep 5
fi
adb shell cat /proc/loadavg || true
adb shell wm size
