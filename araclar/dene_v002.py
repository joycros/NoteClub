"""v0.0.2 denemesi: iskelet, menüler, çalışma alanları ve çöpü, klasöre not."""

import sys

from cihaz import *

APK = sys.argv[1]


def kurulum():
    kur(APK)
    koyu(True)
    ac()
    bul("Bugün", sure=40)
    cek("01_bos_ana")


def sekmeler():
    for s in ("Kitaplık", "Görevler", "Takvim", "Ana sayfa"):
        dokun(s)
        cek(f"02_{s}")


def not_ekle():
    dokun("Ekle")
    cek("03_ekle")
    dokun("Not")
    cek("04_nereye")
    dokun("Yeni klasör")
    yaz("Fizik")
    cek("05_yeni_klasor")
    dokun("Ekle", bekle=2)
    # Klasör açılıp içine girilir; not oraya konur.
    dokun("Buraya ekle", bekle=2.5)
    yaz("Optik")
    enter()
    yaz("isik kirilir")
    cek("06_not")
    dokun("Geri")
    dokun("Geri") if var("Geri") else None
    bul("Optik")
    cek("07_ana_dolu")


def kitaplik():
    dokun("Kitaplık", bekle=1.5)
    dokun("Fizik", tam=False)
    bul("Optik")
    geri()
    bul("Kitaplık")
    geri()
    bul("Bugün")


def alanlar():
    dokun("Çalışma alanı: Kişisel")
    cek("08_alanlar")
    dokun("Yeni çalışma alanı")
    yaz("Okul")
    dokun("Simge: Mezuniyet")
    dokun("Renk: mavi")
    cek("09_yeni_alan")
    if klavye_acik():
        geri()
    dokun("Ekle")
    bul("Çalışma alanı: Okul")
    yok("Optik")
    dokun("Çalışma alanı: Okul")
    dokun("Okul alanını düzenle")
    dokun("Çalışma alanını sil")
    cek("10_sil_onay")
    dokun("Sil")
    bul("Çalışma alanı: Kişisel")
    bul("Optik")
    dokun("Çalışma alanı: Kişisel")
    dokun("Silinen çalışma alanları", tam=False)
    cek("11_alan_copu")
    dokun("Okul alanını geri getir")
    bul("Burası boş")
    dokun("Tamam")
    dokun("Çalışma alanı: Kişisel")
    dokun("Okul, 0 sayfa")
    bul("Çalışma alanı: Okul")


def kalici():
    oldur()
    ac()
    bul("Çalışma alanı: Okul", sure=30)
    dokun("Çalışma alanı: Okul")
    dokun("Kişisel, 1 sayfa")
    bul("Optik")


def ozellestir():
    dokun("Menü")
    cek("12_sol_menu")
    dokun("Ana sayfayı özelleştir")
    dokun("Kitaplık yukarı")
    cek("13_ozellestir")
    dokun("Tamam")
    cek("14_ozel_ana")


def tema_ve_ayarlar():
    dokun("Menü")
    dokun("Tema, Koyu")
    cek("15_acik_menu")
    dokun("Ayarlar")
    cek("16_ayarlar")
    dokun("Lisanslar", bekle=2.5)
    if not var("appflowy_editor"):
        print("UYARI: Lisanslar ilk dokunuşta açılmadı")
        cek("17_acilmadi")
        dokun("Lisanslar", bekle=2.5)
    bul("AppFlowy Editor", tam=False)
    cek("17_lisanslar")
    geri()
    geri()
    dokun("Ekle")
    cek("18_acik_ekle")
    geri()


if __name__ == "__main__":
    calistir(
        [
            ("Kurulum", kurulum),
            ("Sekmeler", sekmeler),
            ("Klasöre not ekleme", not_ekle),
            ("Kitaplıkta gezme", kitaplik),
            ("Çalışma alanları", alanlar),
            ("Kapatıp açma", kalici),
            ("Özelleştirme", ozellestir),
            ("Tema ve ayarlar", tema_ve_ayarlar),
        ]
    )
