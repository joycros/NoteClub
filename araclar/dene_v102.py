"""v1.0.2 denemesi: ilk kurulumda telefonun dili ve örnek notlar, dil değiştirme,
silme onayı, boşluğa dokununca klavye, yeni parçalar ve çizim araçları.
"""

import sys

from cihaz import *

APK = sys.argv[1]


def ilk_kurulum():
    """Emülatörün dili İngilizce: uygulama İngilizce ve örnekli açılmalı."""
    kur(APK, bos=False)
    yonetici()
    koyu(True)
    ac()
    bul("Today", sure=60)
    bul("Welcome", tam=False)
    cek("01_ingilizce_ana")
    dokun("Library", bekle=1.5)
    dokun("Samples", tam=False, bekle=1.5)
    cek("02_ornekler")
    assert len([d for d in agac() if d.hepsi]) > 5


def ornek_gez():
    en, boy = boyut()
    for ad, iz in (("Welcome", "stays"), ("Physics", "Formulas")):
        dokun(ad, tam=False, bekle=2.5)
        bul(iz, tam=False, sure=20)
        cek(f"03_{ad}")
        for i in range(3):
            kaydir(en / 2, boy * .8, en / 2, boy * .2)
            cek(f"03_{ad}_{i}")
        dokun("Back", bekle=1.5)
    kaydir(en / 2, boy * .7, en / 2, boy * .3)
    cek("04_liste_alti")
    dokun("Sample drawing", tam=False, bekle=3)
    cek("05_ornek_cizim")
    dokun("Back", bekle=1.5)


def dil():
    for _ in range(4):
        if var("Home") and var("Calendar"):
            break
        geri()
    dokun("Home")
    dokun("Menu")
    dokun("Settings", bekle=1.5)
    for _ in range(4):
        if var("Language", tam=False):
            break
        en, boy = boyut()
        kaydir(en / 2, boy * .7, en / 2, boy * .4)
    dokun("Language", tam=False, bekle=1.2)
    cek("06_dil")
    dokun("Türkçe", bekle=2)
    bul("Dil")
    cek("07_turkce")
    geri()
    bul("Ayarlar")
    geri()
    bul("Bugün", sure=20)
    oldur()
    ac()
    bul("Bugün", sure=40)


def ornek_sil():
    dokun("Kitaplık", bekle=1.5)
    basili("Samples", tam=False)
    dokun("Sil")
    bul("silinsin mi?", tam=False)
    cek("08_silme_onayi")
    dokun("Vazgeç")
    bul("Samples", tam=False)
    sil()
    time.sleep(1)
    dokun("Ana sayfa")
    dokun("Menü")
    dokun("Çöp kutusu")
    dokun("Çöp kutusunu boşalt")
    cek("09_cop")
    dokun("Boşalt", bekle=2)
    bul("Çöp kutusu boş")
    geri()
    for _ in range(2):
        oldur()
        ac()
        bul("Bugün", sure=40)
        assert not var("Welcome", tam=False), "Silinen örnekler geri geldi"
    veriyle(lambda c: c.execute("DELETE FROM gorevler"))
    ac()
    bul("Bugün", sure=40)


def klavye():
    """Yazmaya başla yazısının altındaki boşluğa dokunulur."""
    ekle("Not")
    dokun("Buraya ekle", bekle=2)
    yaz("Klavye")
    enter()
    en, boy = boyut()
    if klavye_acik():
        geri(1.5)
    for y in (.42, .55, .7, .8):
        nokta(en * .5, boy * y, bekle=.4)
        durum = []
        for _ in range(8):
            durum.append(klavye_acik())
            time.sleep(.25)
        print(f"Boşluk %{int(y * 100)}: klavye", durum)
        assert durum[-1] and durum[-2], "Klavye açık kalmadı"
        ilk = durum.index(True)
        assert all(durum[ilk:]), "Klavye açılıp kapandı"
        geri(1.2)
        assert not klavye_acik(), "Geri tuşu klavyeyi kapatmadı"
    nokta(en * .5, boy * .6, bekle=1.5)
    yaz("bosluktan yazildi")
    cek("10_klavye")


def parcalar():
    enter()
    dokun("Ekle", bekle=1.2)
    cek("11_arti_menusu")
    dokun("Aç kapa listesi", bekle=1.5)
    yaz("Alinacaklar")
    # v1.0.6'dan beri yeni liste kapalı gelir; okla açılıp içine yazılır.
    dokun("Aç", bekle=1.5)
    cek("12_ac_kapa_bos")
    dokun("İçi boş", tam=False, bekle=1.5)
    yaz("defter")
    enter()
    enter()
    dokun("Ekle", bekle=1.2)
    en, boy = boyut()
    kaydir(en / 2, boy * .85, en / 2, boy * .7)
    dokun("Bilgi kutusu", bekle=1.5)
    yaz("onemli bilgi")
    enter()
    enter()
    dokun("Ekle", bekle=1.2)
    dokun("Tablo", bekle=1.5)
    yaz("Konu")
    enter()
    yaz("Tarih")
    cek("13_parcalar")
    dokun("Tablo menüsü", bekle=1.2)
    cek("14_tablo_menusu")
    # Klavye açıkken ilk geri tuşu onu, ikincisi menüyü kapatır.
    for _ in range(3):
        if not var("Tabloyu sil"):
            break
        geri(1.2)
    if klavye_acik():
        geri(1.2)
    dokun("Geri", bekle=1.5)
    if not var("Ana sayfa"):
        geri(1.5)
    dokun("Ana sayfa") if var("Ana sayfa") else None
    oldur()
    ac()
    dokun("Klavye", tam=False, bekle=2.5)
    for x in ("bosluktan", "Alinacaklar", "defter", "onemli bilgi", "Konu"):
        bul(x, tam=False)
    cek("15_yeniden")
    geri(1.2)


def cizim():
    ekle("Çizim")
    dokun("Buraya ekle", bekle=2.5)
    en, boy = boyut()
    dokun("Kalem")
    cek("16_kalem_kutusu")
    dokun("Kaligrafi kalemi")
    dokun("Kapat")
    import math
    for k in range(3):
        kabuk("; ".join(
            f"input motionevent {'DOWN' if i == 0 else 'MOVE'} {int(en * (.2 + .6 * i / 14))} "
            f"{int(boy * (.4 + .08 * k + .03 * math.sin(i * .9)))}" for i in range(15))
            + f"; input motionevent UP {int(en * .8)} {int(boy * (.4 + .08 * k))}")
    time.sleep(1)
    cek("17_kaligrafi")
    dokun("Kalem")
    dokun("Kurşun kalem")
    cek("18_kursun")
    dokun("Kapat")
    kaydir(en * .2, boy * .62, en * .8, boy * .66, ms=600)
    dokun("Fosforlu")
    dokun("Fosforlu")
    cek("19_fosforlu")
    dokun("Kapat")
    kaydir(en * .2, boy * .64, en * .8, boy * .64, ms=600)
    cek("20_cizim")
    dokun("Geri", bekle=2)


def baslik():
    """Ayarlar kaydırılınca başlık saatin altına girmez; göz için resim."""
    for tema in (True, False):
        koyu(tema)
        ac()
        dokun("Ana sayfa") if var("Ana sayfa") else None
        dokun("Menü")
        dokun("Ayarlar", bekle=1.5)
        en, boy = boyut()
        kaydir(en / 2, boy * .7, en / 2, boy * .67, ms=500)
        kaydir(en / 2, boy * .7, en / 2, boy * .67, ms=500)
        cek(f"21_baslik_{'koyu' if tema else 'acik'}")
        geri()


calistir([
    ("İlk kurulum, İngilizce", ilk_kurulum),
    ("Örnek notlar", ornek_gez),
    ("Dil değiştirme", dil),
    ("Örnekleri silme", ornek_sil),
    ("Boşluğa dokunma ve klavye", klavye),
    ("Yeni parçalar", parcalar),
    ("Çizim araçları", cizim),
    ("Başlık ve saat", baslik),
])
