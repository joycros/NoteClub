"""Emülatördeki uygulamayı dışarıdan, gerçek kullanıcı gibi dener.

Ekrandaki yazılar erişilebilirlik ağacından okunur, dokunuşlar adb ile yapılır.
"""

import os
import re
import sqlite3
import subprocess
import time
import xml.etree.ElementTree as ET
from pathlib import Path

KOK = Path(__file__).resolve().parent.parent
KIMLIK = dict(
    s.split("=", 1)
    for s in (KOK / "android/kimlik.properties").read_text(encoding="utf-8").splitlines()
    if "=" in s and not s.startswith("#")
)
PAKET = KIMLIK["kimlik"]
AD = KIMLIK["ad"]
# Kotlin sınıflarının paketi; uygulama kimliğinden farklı olabilir.
KOD = re.search(r'namespace = "([^"]+)"', (KOK / "android/app/build.gradle.kts").read_text())[1]
GELISTIRICI = re.search(r"^const gelistirici = '(.*)';", (KOK / "lib/kimlik.dart").read_text(encoding="utf-8"), re.M)[1]
# Yedeklerin konduğu klasör.
BELGELER = f"/sdcard/Documents/{AD}"
CIKTI = Path(os.environ.get("CIKTI", "cikti"))
CIKTI.mkdir(exist_ok=True)


def adb(*a, ikili=False, sessiz=False, sure=90):
    s = subprocess.run(["adb", *a], capture_output=True, timeout=sure)
    if s.returncode and not sessiz:
        raise RuntimeError(f"adb {' '.join(a)}: {s.stderr.decode(errors='replace')[:400]}")
    return s.stdout if ikili else s.stdout.decode(errors="replace")


def kabuk(komut, **k):
    return adb("shell", komut, **k)


class Dugum:
    def __init__(self, e):
        a = e.attrib
        self.yazi = a.get("text", "")
        self.etiket = a.get("content-desc", "")
        self.sinif = a.get("class", "")
        self.odakta = a.get("focused") == "true"
        self.secili = a.get("selected") == "true" or a.get("checked") == "true"
        x = list(map(int, re.findall(r"-?\d+", a.get("bounds", "[0,0][0,0]"))))
        self.kutu = x
        self.orta = ((x[0] + x[2]) // 2, (x[1] + x[3]) // 2)

    @property
    def hepsi(self):
        return f"{self.etiket}\n{self.yazi}".strip()


# Ekran ağacının geçici yeri; telefon doluyken bellekteki /dev kullanılır.
AGAC = ["/sdcard/a.xml"]

# Özel depoda deneme makinesi iki çekirdeklidir; ekranı okumak saniyeler sürer.
YAVAS = (os.cpu_count() or 1) < 4


def agac():
    bos = None
    for _ in range(12):
        y = AGAC[0]
        c = kabuk(f"uiautomator dump {y} >/dev/null 2>&1; cat {y}; rm -f {y}", sessiz=True)
        i = c.find("<?xml")
        if i >= 0:
            try:
                l = [Dugum(e) for e in ET.fromstring(c[i:].encode()).iter("node")]
            except ET.ParseError:
                l = []
            # Emülatörün kendi uygulamaları takılırsa pencereyi kapat;
            # bizimki takılırsa bırak, deneme bunu hata saysın.
            takilan = [d for d in l if "isn't responding" in d.hepsi]
            if takilan and AD not in takilan[0].hepsi:
                for d in l:
                    if d.hepsi == "Wait":
                        kabuk(f"input tap {d.orta[0]} {d.orta[1]}")
            elif any(d.hepsi for d in l):
                return l
            else:
                # Uygulama yazıları, ekran okunmaya başlayınca hazırlar; yavaş
                # makinede ilk okumaya yetişmeyebilir.
                bos = l or bos
        time.sleep(1)
    if bos:
        return bos
    raise RuntimeError("Ekran okunamadı")


def _uyan(ds, metin, tam):
    r = []
    for d in ds:
        parcalar = [p.strip() for p in d.hepsi.split("\n") if p.strip()]
        if metin in parcalar or d.hepsi == metin or (not tam and metin in d.hepsi):
            r.append(d)
    # En küçük kutu, en içteki parçadır.
    return sorted(r, key=lambda d: (d.kutu[2] - d.kutu[0]) * (d.kutu[3] - d.kutu[1]))


def bul(metin, tam=True, sure=40):
    son = time.time() + sure
    while True:
        r = _uyan(agac(), metin, tam)
        if r:
            return r[0]
        if time.time() > son:
            raise AssertionError(f"Ekranda yok: {metin!r}\nGörünen: {[d.hepsi for d in agac() if d.hepsi]}")
        time.sleep(0.6)


def var(metin, tam=True):
    return bool(_uyan(agac(), metin, tam))


def yok(metin, tam=True, sure=8):
    son = time.time() + sure
    while var(metin, tam):
        if time.time() > son:
            raise AssertionError(f"Hâlâ ekranda: {metin!r}")
        time.sleep(0.5)


def dokun(metin, tam=True, bekle=0.9):
    d = bul(metin, tam)
    if YAVAS:
        # Kutu açılırken okunan yer, dokunuş varana kadar kaymış olur.
        for _ in range(4):
            y = next(iter(_uyan(agac(), metin, tam)), None)
            if y is None or y.orta == d.orta:
                break
            d = y
    nokta(*d.orta, bekle=bekle)
    return d


def ana_ekrana(*izler):
    """Geri basa basa ana ekrana döner. Yavaş makinede ekran bir okumada eksik
    gelebilir: iki kez bakılmadan geri basılmaz, uygulamadan çıkılırsa dönülür."""
    for _ in range(8):
        for _ in range(3 if YAVAS else 2):
            ds = agac()
            if all(_uyan(ds, m, True) for m in izler):
                return
            time.sleep(0.5)
        if re.search("nexuslauncher|launcher3", kabuk("dumpsys activity activities | grep -m1 ResumedActivity", sessiz=True)):
            ac()
        else:  # paylaşma penceresi de (ChooserActivityLauncher) geri ile kapanır
            geri()
    raise AssertionError(f"Ana ekrana dönülemedi: {izler}")


def kutu(n=0, bekle=0.9):
    """Yazı kutusuna dokunur; içindeki silik ipucu ağaçta görünmez."""
    son = time.time() + 15
    while True:
        l = [d for d in agac() if d.sinif.endswith("EditText")]
        if len(l) > n:
            return nokta(*l[n].orta, bekle=bekle)
        assert time.time() < son, "Yazı kutusu yok"
        time.sleep(0.5)


def nokta(x, y, bekle=0.9):
    kabuk(f"input tap {int(x)} {int(y)}")
    time.sleep(bekle)


def basili(metin, tam=True, ms=750):
    x, y = bul(metin, tam).orta
    kabuk(f"input swipe {x} {y} {x} {y} {ms}")
    time.sleep(0.9)


def kaydir(x1, y1, x2, y2, ms=350, bekle=0.8):
    kabuk(f"input swipe {int(x1)} {int(y1)} {int(x2)} {int(y2)} {ms}")
    time.sleep(bekle)


def yaz(metin):
    """Yalnız ASCII; adb Türkçe harf gönderemez."""
    # Klavye açılırken gönderilen tuşlar emülatörde yolda kaybolabiliyor.
    son = time.time() + 6
    while not klavye_acik() and time.time() < son:
        time.sleep(0.3)
    time.sleep(0.4)
    for deneme in range(4):
        for i, k in enumerate(metin.split(" ")):
            if i:
                kabuk("input keyevent 62")
            # Klavye yeni açılmışken art arda gelen tuşlar yutuluyor; ilk
            # sözcük harf harf yazılır.
            for p in [k] if deneme == 0 and i else list(k):
                if p:
                    kabuk("input text '" + p.replace("'", "") + "'")
        time.sleep(0.8 + deneme)
        yanlis = _yanlis(metin)
        if yanlis is None:
            return
        print(f"Harfler karıştı ({yanlis!r}), yeniden yazılıyor: {metin}", flush=True)
        kabuk("input keycombination 113 29", sessiz=True)
        for _ in range(len(yanlis) + 2):
            kabuk("input keyevent 67", sessiz=True)


def _yanlis(metin):
    """Kutuda yazılmak istenenin bozuk hali varsa onu döndürür. Yavaş
    emülatörde harfler geç gelir; yazı durulana kadar beklenir."""
    onceki, bos, son = None, 0, time.time() + 12
    while True:
        y = kutudaki()
        if y is None and bos < 6:
            # Ekran ağacı klavye açılırken eksik gelebiliyor.
            bos += 1
            time.sleep(0.7)
            continue
        if y is None or metin.lower() in y.lower():
            return None
        if (y and y == onceki) or time.time() > son:
            break
        onceki = y
        time.sleep(1)
    if len(y) <= len(metin) + 2 and (not y or y[0].lower() == metin[0].lower()):
        return y
    return None


def tus(kod, bekle=0.8):
    kabuk(f"input keyevent {kod}")
    time.sleep(bekle)


def geri(bekle=0.9):
    tus(4, bekle)


def enter():
    tus(66, 0.5)


def ekle(tur, bekle=0.9):
    """+ menüsünden bir tür seçer. Emülatör dokunuşu yutarsa yeniden basar."""
    for _ in range(3):
        dokun("Ekle")
        if var(tur):
            return dokun(tur, bekle=bekle)
        print("+ düğmesine dokunuş yutuldu", flush=True)
    return dokun(tur, bekle=bekle)


def sil():
    """Sil düğmesi ve ardından gelen soru."""
    dokun("Sil")
    bul("silinsin mi?", tam=False)
    dokun("Sil")


def hakkinda_ac():
    """Ayarlar sayfasından Hakkında'yı açar."""
    e, b = boyut()
    for _ in range(8):
        if var(f"{AD} hakkında", tam=False):
            break
        kaydir(e / 2, b * 0.7, e / 2, b * 0.4)
    dokun(f"{AD} hakkında", tam=False, bekle=1.5)
    bul("Uygulama adı", tam=False)


def surum():
    """pubspec.yaml içindeki sürüm: 1.0.2"""
    m = re.search(r"^version: *([\d.]+)", (Path(__file__).parent.parent / "pubspec.yaml").read_text(), re.M)
    return m[1]


def kutudaki():
    """Odaktaki yazı kutusunun içi."""
    return next((d.yazi for d in agac() if d.odakta and d.sinif.endswith("EditText")), None)


def klavye_acik():
    return "mInputShown=true" in kabuk("dumpsys input_method | grep mInputShown", sessiz=True)


def cek(ad):
    (CIKTI / f"{ad}.png").write_bytes(adb("exec-out", "screencap", "-p", ikili=True))


def boyut():
    m = re.findall(r"(\d+)x(\d+)", kabuk("wm size"))[-1]
    return int(m[0]), int(m[1])


def ac(bekle=3.0):
    kabuk(f"am start -W -n {PAKET}/{KOD}.MainActivity")
    time.sleep(bekle)


def oldur():
    kabuk(f"am force-stop {PAKET}")
    time.sleep(0.8)


def kur(apk, ustune=False, bos=True):
    """Uygulamayı kurar. [bos]: örnek notlar kaldırılır, dil Türkçe yapılır;
    denemeler boş ve Türkçe uygulamayla başlar (emülatörün dili İngilizcedir)."""
    if not ustune:
        adb("uninstall", PAKET, sessiz=True)
    c = adb("install", *(["-r"] if ustune else []), str(apk), sure=300)
    assert "Success" in c, c
    if bos and not ustune:
        bosalt()


def veri_yolu():
    return kabuk(f"find /data/data/{PAKET} -name noteclub.db", sessiz=True).split()[:1]


def veriyle(f, yalniz_oku=False):
    """Uygulama kapalıyken veri dosyasını bilgisayara alır, [f] ile okur ya
    da değiştirir, yerine koyar. Emülatörde yönetici yetkisi ister."""
    oldur()
    yol = veri_yolu()[0]
    for ek in ("", "-wal", "-shm"):
        Path(f"/tmp/v.db{ek}").unlink(missing_ok=True)
        adb("pull", yol + ek, f"/tmp/v.db{ek}", sessiz=True)
    c = sqlite3.connect("/tmp/v.db")
    r = f(c)
    if yalniz_oku:
        c.close()
        return r
    c.commit()
    c.execute("PRAGMA wal_checkpoint(TRUNCATE)")
    c.close()
    sahip = kabuk(f"stat -c %u:%g {yol}").strip()
    kabuk(f"rm -f {yol}-wal {yol}-shm")
    adb("push", "/tmp/v.db", yol)
    kabuk(f"chown {sahip} {yol}; restorecon {yol}; chmod 660 {yol}")
    return r


def yonetici():
    adb("root", sessiz=True)
    time.sleep(2)
    adb("wait-for-device")


def turkce(c):
    c.execute("INSERT OR REPLACE INTO ayarlar (anahtar, deger, degisme) VALUES ('dil', 'tr', 0)")


def bosalt():
    yonetici()
    kabuk(f"am start -W -n {PAKET}/{KOD}.MainActivity")
    son = time.time() + 60
    while time.time() < son:
        time.sleep(2)
        # Örneklerin konması bitince ilk ekran çizilir.
        if veri_yolu() and any(var(x, tam=False) for x in ("Bugün", "Today", "Yeni not")):
            break
    time.sleep(1.5)

    def f(c):
        for t in ("gorevler", "sayfalar", "klasorler"):
            try:
                c.execute(f"DELETE FROM {t}")
            except sqlite3.OperationalError:
                pass  # Çok eski sürümde bu çizelge yoktur.
        try:
            c.execute("UPDATE alanlar SET ad = 'Kişisel'")
            turkce(c)
        except sqlite3.OperationalError as e:
            print("Eski veri düzeni:", e)

    veriyle(f)


def koyu(acik):
    kabuk(f"cmd uimode night {'yes' if acik else 'no'}")
    time.sleep(1.2)


def hata_var_mi():
    """Çökme, donma ya da yakalanmamış Flutter hatası varsa durdurur."""
    g = adb("logcat", "-d", "-v", "brief")
    kotu = [
        s
        for s in g.splitlines()
        if ("FATAL EXCEPTION" in s)
        or (f"ANR in {PAKET}" in s)
        # Çizim motoru eski Android'de "hata: başarılı" diye bir satır yazar; hata değildir.
        or ("E/flutter" in s and "EGL Error: Success" not in s)
        or ("Failed to handle message" in s)
        or ("Failed to handle method call" in s)
        or ("Fatal signal" in s and "noteclub" in s)
    ]
    (CIKTI / "logcat.txt").write_text(g[-400000:])
    assert not kotu, "Kayıtta hata var:\n" + "\n".join(kotu[:25])


def calistir(adimlar):
    adb("logcat", "-c", sessiz=True)
    for ad, f in adimlar:
        print(f"::group::{ad}", flush=True)
        t = time.time()
        try:
            f()
            hata_var_mi()
        except BaseException:
            try:
                cek(f"HATA_{f.__name__}")
                g = adb("logcat", "-d")
                (CIKTI / "logcat.txt").write_text(g[-400000:])
                # Kayıt dosyası GitHub'da kalmaz; uygulamanın neden gittiği buradan okunur.
                iz = re.compile(rf"ANR in|Input dispatching timed out|Killing \d+:{re.escape(PAKET)}|FATAL|Fatal signal|E/flutter|E flutter|DEBUG +: +#\d+ ")
                print("\n".join([x[:300] for x in g.splitlines() if iz.search(x)][-32:]))
            finally:
                print("::endgroup::")
                print(f"BAŞARISIZ: {ad}", flush=True)
            raise
        print("::endgroup::")
        print(f"TAMAM: {ad} ({time.time() - t:.0f} sn)", flush=True)
