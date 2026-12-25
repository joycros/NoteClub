"""Uygulamanın adını, kimliğini, geliştiricisini ve sitesini değiştirir.

Kullanım (depo kökünde):
  python3 araclar/catalla.py --ad "Defterim" --kimlik com.ornek.defterim \\
      --gelistirici "Örnek" --site "ornek.com/defterim" --surum 1.0.0

Yapılacakların anlatımı CATALLAMA.md'de. Betik değiştirdiği dosyaları yazar ve
eski addan kalan yer varsa sonunda gösterir. İmza anahtarına dokunmaz.
"""

import argparse
import re
import subprocess
import sys
from pathlib import Path

KOK = Path(__file__).resolve().parent.parent
KOTLIN = KOK / "android/app/src/main/kotlin"
degisen = []


def oku(p):
    return (KOK / p).read_text(encoding="utf-8")


def yaz(p, s):
    p = KOK / p
    if not p.exists() or p.read_text(encoding="utf-8") != s:
        p.write_text(s, encoding="utf-8")
        degisen.append(str(p.relative_to(KOK)))


def dart_sabiti(s, ad, deger):
    if isinstance(deger, str):
        deger = "'" + deger.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$") + "'"
    yeni, n = re.subn(rf"^const {ad} = .*;$", lambda _: f"const {ad} = {deger};", s, flags=re.M)
    assert n == 1, f"lib/kimlik.dart içinde {ad} bulunamadı"
    return yeni


def ozellik(ad):
    m = re.search(rf"^{ad}=(.*)$", oku("android/kimlik.properties"), re.M)
    assert m, f"android/kimlik.properties içinde {ad} yok"
    return m[1].strip()


def kod_paketi():
    return re.search(r'namespace = "([^"]+)"', oku("android/app/build.gradle.kts"))[1]


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--ad", required=True, help="telefonda görünen ad")
    a.add_argument("--kimlik", required=True, help="paket adı, örnek: com.ornek.defterim")
    a.add_argument("--gelistirici", required=True)
    a.add_argument("--site", default="", help="başında https olmadan; boşsa Hakkında'da görünmez")
    a.add_argument("--surum", default="1.0.0")
    a.add_argument("--derleme", type=int, default=1, help="her yayında bir artan sayı")
    a.add_argument("--imza", default="", help="yeni anahtarın SHA-256 parmak izi; bilinmiyorsa boş")
    a.add_argument("--yil", type=int, default=0, help="telif yılı")
    s = a.parse_args()
    if not re.fullmatch(r"[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+", s.kimlik):
        sys.exit("Kimlik küçük harf, rakam ve noktadan oluşmalı: com.ornek.defterim")
    if not re.fullmatch(r"\d+\.\d+\.\d+", s.surum):
        sys.exit("Sürüm 1.0.0 biçiminde olmalı")
    if "://" in s.site:
        sys.exit("Siteyi başında https:// olmadan yaz")
    if "\n" in s.ad or not s.ad.strip():
        sys.exit("Ad boş olamaz")

    d = oku("lib/kimlik.dart")
    eski_ad = re.search(r"^const uygulamaAdi = '(.*)';$", d, re.M)[1]
    eski_gel = re.search(r"^const gelistirici = '(.*)';$", d, re.M)[1]
    eski_site = re.search(r"^const webSitesi = '(.*)';$", d, re.M)[1]
    eski_kimlik, eski_kod = ozellik("kimlik"), kod_paketi()

    d = dart_sabiti(d, "uygulamaAdi", s.ad)
    d = dart_sabiti(d, "gelistirici", s.gelistirici)
    d = dart_sabiti(d, "webSitesi", s.site)
    d = dart_sabiti(d, "uygulamaSurumu", s.surum)
    if s.yil:
        d = dart_sabiti(d, "telifYili", s.yil)
    yaz("lib/kimlik.dart", d)

    k = oku("android/kimlik.properties")
    for ad, deger in (("ad", s.ad), ("kimlik", s.kimlik), ("imza", s.imza.upper())):
        k = re.sub(rf"^{ad}=.*$", lambda _: f"{ad}={deger}", k, flags=re.M)
    yaz("android/kimlik.properties", k)

    yaz(
        "pubspec.yaml",
        re.sub(r"^version: .*$", f"version: {s.surum}+{s.derleme}", oku("pubspec.yaml"), flags=re.M),
    )

    # Kotlin dosyalarının paketi ve klasörü de yeni kimlikle aynı olur.
    if s.kimlik != eski_kod:
        eski_yer, yeni_yer = KOTLIN / eski_kod.replace(".", "/"), KOTLIN / s.kimlik.replace(".", "/")
        yeni_yer.mkdir(parents=True, exist_ok=True)
        for f in sorted(eski_yer.glob("*.kt")):
            yeni = yeni_yer / f.name
            yeni.write_text(f.read_text(encoding="utf-8").replace(eski_kod, s.kimlik), encoding="utf-8")
            f.unlink()
            degisen.append(str(yeni.relative_to(KOK)))
        ust = eski_yer
        while ust != KOTLIN and not any(ust.iterdir()):
            ust.rmdir()
            ust = ust.parent
        for p in ("android/app/build.gradle.kts", "android/app/src/main/AndroidManifest.xml"):
            yaz(p, oku(p).replace(eski_kod, s.kimlik))

    # Belgelerde ad, kimlik, geliştirici ve site.
    for p in ("README.md", "CATALLAMA.md"):
        m = oku(p)
        for eski, yeni in ((eski_kimlik, s.kimlik), (eski_site, s.site), (eski_ad, s.ad), (eski_gel, s.gelistirici)):
            if eski:
                m = m.replace(eski, yeni)
        yaz(p, m)
    not_ = f"surum_notlari/v{s.surum}.md"
    if not (KOK / not_).exists():
        yaz(not_, f"{s.ad} {s.surum}: ilk sürüm.\n")

    print("Değişen dosyalar:")
    for p in degisen:
        print("  " + p)

    aranan = [x for x in {eski_ad, eski_kimlik, eski_gel, eski_site} if x and x not in (s.ad, s.kimlik, s.gelistirici, s.site)]
    if aranan:
        c = subprocess.run(
            ["git", "grep", "-nIiF", *[y for x in aranan for y in ("-e", x)], "--", ".", ":!surum_notlari/v[!%s]*" % s.surum],
            cwd=KOK, capture_output=True, text=True,
        ).stdout.splitlines()
        if c:
            print("\nEski ad ya da geliştirici şuralarda geçiyor; gerekiyorsa elle düzelt:")
            for x in c[:60]:
                print("  " + x[:150])
    print("\nŞimdi: flutter pub get, flutter analyze, flutter test --exclude-tags ekran")


if __name__ == "__main__":
    main()
