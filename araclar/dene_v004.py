"""v0.0.4 denemesi: + paneli, Aa, tablo, formül, resim, bağlantı, geçmiş, paylaşma."""

import struct
import sys
import zlib

from cihaz import *

APK = sys.argv[1]


def png(yol, en=600, boy=400):
    satir = b"".join(
        b"\0" + bytes(v for x in range(en) for v in (x * 255 // en, 120, y * 255 // boy)) for y in range(boy)
    )

    def parca(t, d):
        c = t + d
        return struct.pack(">I", len(d)) + c + struct.pack(">I", zlib.crc32(c))

    with open(yol, "wb") as f:
        f.write(
            b"\x89PNG\r\n\x1a\n"
            + parca(b"IHDR", struct.pack(">IIBBBBB", en, boy, 8, 2, 0, 0, 0))
            + parca(b"IDAT", zlib.compress(satir))
            + parca(b"IEND", b"")
        )


def kurulum():
    kur(APK)
    koyu(True)
    png("/tmp/deneme.png")
    adb("push", "/tmp/deneme.png", "/sdcard/Pictures/deneme.png")
    kabuk("am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Pictures/deneme.png")
    kabuk("content call --uri content://media/external/file --method scan_volume --arg external_primary", sessiz=True)
    ac()
    bul("Bugün", sure=40)


def yeni(ad):
    dokun("Ekle")
    dokun("Not")
    dokun("Kişisel kitaplığı")
    time.sleep(2)
    yaz(ad)
    enter()


def paneller():
    yeni("Hedef not")
    yaz("hedef yazi")
    dokun("Geri")
    time.sleep(1)
    yeni("Butun parcalar")
    yaz("ilk satir")
    dokun("Ekle")
    time.sleep(1)
    assert not klavye_acik(), "Panel açıkken klavye açık"
    cek("01_ekle_paneli")
    dokun("Yazı boyu")
    cek("02_aa_paneli")
    dokun("Orta")
    assert not klavye_acik(), "Aa panelinde klavye açıldı"
    dokun("Paneli kapat")
    time.sleep(1)
    assert klavye_acik(), "Panel kapanınca klavye gelmedi"
    enter()
    yaz("devam")
    cek("03_baslik")
    enter()


def tablo():
    dokun("Ekle")
    dokun("Tablo")
    time.sleep(1.5)
    assert klavye_acik()
    yaz("Volt")
    enter()
    yaz("V")
    enter()
    yaz("Amper")
    dokun("Satır ekle")
    yaz("Ohm")
    cek("04_tablo")
    for m in ("Volt", "Amper", "Ohm"):
        bul(m, tam=False)
    # Enter sağdaki hücreye, satır bitince alttakine geçer.
    volt, v, amper = bul("Volt"), bul("V"), bul("Amper")
    assert v.orta[0] > volt.orta[0] and amper.orta[1] > volt.orta[1], "Enter yanlış hücreye geçti"
    for _ in range(3):
        enter()
    for _ in range(4):
        enter()
    yaz("tablodan sonra")
    cek("05_tablo_alti")
    enter()


def formul():
    dokun("Ekle")
    dokun("Formül")
    time.sleep(1)
    yaz("V = I ")
    dokun("Ekle: √")
    yaz("R")
    time.sleep(0.5)
    cek("06_formul_penceresi")
    d = [x for x in agac() if x.hepsi == "Ekle"][-1]
    nokta(*d.orta, bekle=1.5)
    yok("Ekle: √", sure=20)
    time.sleep(1.5)
    cek("07_formul")
    assert not var("Tümünü seç"), "Pencereden dönünce baloncuk kendiliğinden açıldı"
    assert var("Bağlantı") or klavye_acik(), "Klavye geri gelmedi"


def resim():
    dokun("Resim")
    time.sleep(4)
    cek("08_resim_secici")
    en, boy = boyut()
    hedef, son = None, time.time() + 25
    while not hedef and time.time() < son:
        fotolar = [d for d in agac() if "Photo taken" in d.hepsi or "Photo" == d.hepsi[:5]]
        hedef = next((d for d in fotolar if d.kutu[3] - d.kutu[1] > 100), None)
        time.sleep(0.5)
    assert hedef, "Resim seçicide resim yok"
    nokta(*hedef.orta, bekle=1.5)
    for ad in ("Add (1)", "Add", "Done", "Done (1)"):
        if var(ad):
            dokun(ad)
            break
    time.sleep(3)
    cek("09_resim")
    bul("Resim")


def baglanti():
    en, boy = boyut()
    s = bul("Vurgu rengi")
    kaydir(en * 0.75, s.orta[1], en * 0.15, s.orta[1])
    dokun("Bağlantı")
    time.sleep(1)
    yaz("hedef")
    cek("10_baglanti")
    dokun("Hedef not", tam=False)
    time.sleep(1)
    cek("11_baglandi")
    dokun("Klavyeyi kapat")
    d = bul("Hedef not", tam=False)
    nokta(d.kutu[0] + 80, d.orta[1], bekle=2)
    bul("hedef yazi", tam=False)
    dokun("Geri")
    bul("tablodan sonra")


def menu():
    dokun("Menü")
    cek("12_menu")
    dokun("Simge ekle")
    dokun("Simge: Şimşek")
    dokun("Renk: Sarı")
    geri()
    dokun("Menü")
    dokun("Sabitle")
    dokun("Menü")
    dokun("Kopyala")
    dokun("Menü")
    dokun("Sürüm geçmişi", bekle=2)
    cek("13_gecmis")
    geri()
    dokun("Menü")
    dokun("Paylaş")
    dokun("PDF olarak", bekle=6)
    cek("14_paylasim")
    geri(2)
    if not var("Menü"):
        geri(2)
    bul("Menü")


def kapat_ac():
    oldur()
    koyu(False)
    ac()
    bul("Butun parcalar", tam=False, sure=30)
    cek("15_ana")
    dokun("Butun parcalar", tam=False, bekle=3)
    cek("16_acik_not")
    en, boy = boyut()
    kaydir(en / 2, boy * 0.75, en / 2, boy * 0.25)
    cek("17_acik_not_alt")
    bul("Volt", tam=False) if var("Volt", tam=False) else bul("tablodan sonra", tam=False)


if __name__ == "__main__":
    calistir(
        [
            ("Kurulum", kurulum),
            ("Paneller", paneller),
            ("Tablo", tablo),
            ("Formül", formul),
            ("Resim", resim),
            ("Bağlantı", baglanti),
            ("Menü ve paylaşma", menu),
            ("Kapatıp açma", kapat_ac),
        ]
    )
