#!/usr/bin/env bash
# apk_adi.sh v1.2.3 : uygulamanın adıyla APK dosya adı.
# GitHub harf, rakam ve tire dışını değiştirdiği için ad ona göre sadeleşir.
ad=$(sed -n 's/^ad=//p' "$(dirname "$0")/../android/kimlik.properties" |
  sed 's/ı/i/g;s/İ/I/g;s/ğ/g/g;s/Ğ/G/g;s/ü/u/g;s/Ü/U/g;s/ş/s/g;s/Ş/S/g;s/ö/o/g;s/Ö/O/g;s/ç/c/g;s/Ç/C/g' |
  LC_ALL=C sed 's/[^A-Za-z0-9._-]\{1,\}/-/g;s/^-*//;s/-*$//')
echo "${ad:-uygulama}-$1.apk"
