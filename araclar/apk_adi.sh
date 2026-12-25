#!/usr/bin/env bash
# apk_adi.sh v1.2.3 : uygulamanın adıyla APK dosya adı
ad=$(sed -n 's/^ad=//p' "$(dirname "$0")/../android/kimlik.properties" | tr -s ' /' '-')
echo "$ad-$1.apk"
