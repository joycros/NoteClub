"""v0.0.8 denemesi: tablette yatay ve dikey düzen, yan yana sayfalar, döndürme."""

import sys

from cihaz import *

APK = sys.argv[1]


def dondur(dikey):
    kabuk("settings put system accelerometer_rotation 0")
    kabuk(f"settings put system user_rotation {1 if dikey else 0}")
    time.sleep(2.5)


def ekran():
    """Uygulamanın şu anki genişliği ve yüksekliği."""
    k = max((d.kutu for d in agac()), key=lambda k: (k[2] - k[0]) * (k[3] - k[1]))
    return k[2], k[3]


def yandan(metin, sag=True, bekle=1.2):
    """Aynı addan birden çok varsa en sağdakine ya da en soldakine dokunur."""
    son = time.time() + 15
    while True:
        l = [d for d in agac() if metin == d.hepsi or metin in d.hepsi.split("\n")]
        if l:
            d = (max if sag else min)(l, key=lambda d: d.orta[0])
            return nokta(*d.orta, bekle=bekle)
        assert time.time() < son, f"Ekranda yok: {metin}"
        time.sleep(0.5)


def kurulum():
    kur(APK)
    koyu(True)
    dondur(False)
    ac()
    bul("Bugün", sure=60)
    en, boy = ekran()
    assert en > boy, f"Tablet yatay açılmalıydı: {en}x{boy}"
    cek("01_ana")


def not_yaz(ad, satir):
    dokun("Ekle")
    dokun("Not")
    dokun("Buraya ekle", bekle=2.5)
    yaz(ad)
    cek(f"02_{ad[:5]}_yazildi")
    # Yavaş emülatörde sistemin kendi penceresi yazmayı bölebiliyor.
    assert (kutudaki() or "").strip() == ad, f"Başlıkta {kutudaki()!r}, ekranda: {[d.hepsi for d in agac() if d.hepsi]}"
    enter()
    yaz(satir)
    geri()
    if klavye_acik():
        geri()


def yatay():
    dokun("Kitaplık")
    bul("Açık sayfa yok", tam=False)
    cek("02_kitaplik")
    not_yaz("Kirchhoff yasalari", "Akimlarin toplami sifirdir")
    cek("03_not")
    # Not listenin yanında durur, ikisi birden görünür.
    en, _ = ekran()
    bul("Tümü")
    dokun("Ana sayfa")
    dokun("Ekle")
    dokun("Çizim")
    dokun("Buraya ekle", bekle=2)
    en, boy = ekran()
    kaydir(en * 0.3, boy * 0.4, en * 0.7, boy * 0.5, 500)
    kaydir(en * 0.7, boy * 0.5, en * 0.4, boy * 0.7, 500)
    cek("04_cizim")
    dokun("Kalem")
    cek("05_kalem")
    dokun("Kapat")
    dokun("Geri", bekle=1.5)


def yan_yana():
    dokun("Kitaplık")
    if var("Açık sayfa yok", tam=False):
        dokun("Kirchhoff yasalari", tam=False, bekle=2)
    yandan("Menü")
    cek("06_menu")
    dokun("Yan yana aç", bekle=1.5)
    cek("07_sec")
    yandan("Adsız çizim", bekle=3) if var("Adsız çizim") else dokun("Adsız çizim", tam=False, bekle=3)
    cek("08_yan_yana")
    en, boy = ekran()
    kaydir(en * 0.1, boy * 0.4, en * 0.4, boy * 0.45, 500)
    kaydir(en / 2, boy * 0.5, en * 0.65, boy * 0.5, 600)
    cek("09_genis")
    dondur(True)
    cek("10_dikey_ikili")
    dondur(False)
    geri(1.5)
    geri(1.5)
    bul("Ana sayfa")


def dikey():
    dokun("Ana sayfa")
    dondur(True)
    cek("11_dikey_ana")
    for ad in ("Kitaplık", "Görevler", "Takvim"):
        dokun(ad)
        cek(f"12_dikey_{ {'Kitaplık': 1, 'Görevler': 2, 'Takvim': 3}[ad]}")
    dokun("Kitaplık")
    dokun("Kirchhoff yasalari", tam=False, bekle=2)
    dokun("Ekle")
    cek("13_dikey_not")
    dokun("Paneli kapat") if var("Paneli kapat") else geri()
    # Açık sayfa yataya dönünce listenin yanına geçer.
    dondur(False)
    bul("Tümü")
    cek("14_dondu")
    dondur(True)
    geri(1.5)
    bul("Ekle")
    dokun("Adsız çizim", tam=False, bekle=2.5)
    # Var olan çizim araçsız açılır: ilki seçer, ikincisi kutuyu açar.
    dokun("Kalem")
    dokun("Kalem")
    cek("15_dikey_cizim")
    dokun("Kapat")
    dokun("Geri")


def takvim():
    dondur(False)
    dokun("Takvim")
    dokun("Ekle")
    dokun("Görev")
    yaz("Rapor")
    dokun("Ekle", bekle=1.5)
    cek("16_takvim")
    dokun("Hafta")
    cek("17_hafta")
    dokun("Görevler")
    cek("18_gorevler")


def acik_tema():
    koyu(False)
    dokun("Ana sayfa")
    cek("19_acik_ana")
    dokun("Kitaplık")
    cek("20_acik_kitaplik")
    dokun("Menü")
    dokun("Ayarlar", bekle=1.5)
    cek("21_ayarlar")
    geri()


def kapat_ac():
    oldur()
    ac()
    bul("Kirchhoff yasalari", tam=False, sure=30)
    dondur(True)
    dondur(False)
    bul("Kirchhoff yasalari", tam=False)


calistir([
    ("Kurulum", kurulum),
    ("Yatay düzen", yatay),
    ("Yan yana sayfalar", yan_yana),
    ("Dikey düzen", dikey),
    ("Takvim ve görevler", takvim),
    ("Açık tema", acik_tema),
    ("Kapat aç", kapat_ac),
])
