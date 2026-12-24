"""v1.0.1 denemesi: Kitaplık menüsü, adım adım yer seçme, taşıma, çıkışta
saklanan eski haller, geçmişi temizleme, Not yazı boyutu ve geliştirici adı.
"""

import sys

from cihaz import *

APK = sys.argv[1]


def kurulum():
    kur(APK)
    koyu(True)
    ac()
    bul("Bugün", sure=40)


def klasor(ad):
    dokun("Kitaplık menüsü")
    dokun("Klasör ekle")
    yaz(ad)
    print("Kutuda:", kutudaki())
    enter()
    time.sleep(1)
    bul(ad, tam=False)


def menu():
    dokun("Kitaplık")
    klasor("Fizik")
    klasor("Kimya")
    dokun("Kitaplık menüsü")
    for ad in ("Klasör ekle", "Seç", "Son değişen", "Ad", "Tür", "Liste", "Kutular"):
        bul(ad)
    cek("01_menu")
    x1, _, x2, _ = bul("Kutular").kutu
    assert x2 - x1 < boyut()[0] * 0.75, "Menü ekran boyunca uzuyor"
    # Tek dokunuş işini yapar, menü kapanır.
    dokun("Kutular")
    yok("Son değişen")
    dokun("Kitaplık menüsü")
    dokun("Liste")
    yok("Son değişen")


def icinden_ekle():
    """Açık klasörde başlar; içinde klasör açılıp oraya eklenir."""
    dokun("Fizik", tam=False)
    klasor("Elektrik")
    ekle("Not")
    bul("Açık yer: Fizik")
    cek("02_nereye")
    dokun("Elektrik, ", tam=False)
    bul("Açık yer: Elektrik")
    dokun("Yeni klasör")
    yaz("Devreler")
    enter()
    time.sleep(1.5)
    bul("Açık yer: Devreler")
    cek("03_yol")
    # Geri tuşu bir kat çıkar.
    geri()
    bul("Açık yer: Elektrik")
    dokun("Fizik yerine dön")
    bul("Açık yer: Fizik")
    dokun("Elektrik, ", tam=False)
    dokun("Buraya ekle", bekle=2)
    yaz("Ohm")
    enter()
    yaz("ilk hal")
    time.sleep(1)
    dokun("Geri")
    time.sleep(1)


def ustten_basla():
    """Ana sayfadan en üstte başlar; geri tuşu Ekle menüsüne döner."""
    dokun("Ana sayfa")
    ekle("Not")
    bul("Açık yer: Kişisel")
    geri()
    bul("Etkinlik")
    geri()
    yok("Etkinlik")


def gecmis():
    """Çıkışta saklanan hal, on dakika beklemeden geçmişte görünür."""
    dokun("Ohm", tam=False, bekle=2)
    x = bul("ilk hal", tam=False)
    nokta(x.orta[0], x.orta[1], bekle=1.5)
    yaz(" ikinci")
    time.sleep(1)
    dokun("Geri")
    time.sleep(1)
    dokun("Ohm", tam=False, bekle=2)
    x = bul("ikinci", tam=False)
    nokta(x.orta[0], x.orta[1], bekle=1.5)
    yaz(" sonuncu")
    time.sleep(1)
    geri()
    dokun("Menü")
    dokun("Sürüm geçmişi", bekle=2)
    satirlar = [d for d in agac() if d.hepsi.startswith("Bugün, ")]
    print([d.hepsi for d in satirlar])
    # İki çıkışın hali; yazmaya başlarkenki yalnız başlıklı hal de olabilir.
    adet = len(satirlar)
    assert adet in (2, 3), "Çıkışta saklanan haller yok"
    cek("04_gecmis")
    nokta(*satirlar[1].orta, bekle=2)
    bul("Bu hale dön")
    bul("ilk hal", tam=False)
    yok("ikinci", tam=False)
    cek("05_eski_hal")
    dokun("Geri", bekle=1.5)
    # Birini silmek için basılı tutulur.
    x, y = satirlar[1].orta
    kabuk(f"input swipe {x} {y} {x} {y} 900")
    time.sleep(1)
    bul("Bu eski hal silinsin mi?")
    dokun("Sil", bekle=1.5)
    assert len([d for d in agac() if d.hepsi.startswith("Bugün, ")]) == adet - 1
    dokun("Geçmişi temizle")
    cek("06_temizle")
    dokun("Temizle", bekle=1.5)
    bul("Henüz eski hali yok", tam=False)
    yok("Geçmişi temizle")
    dokun("Geri", bekle=1.5)
    bul("sonuncu", tam=False)
    dokun("Geri", bekle=1.5)


def tasi():
    dokun("Kitaplık")
    dokun("Ana sayfa")
    dokun("Ohm", tam=False, bekle=2)
    dokun("Menü")
    dokun("Taşı")
    bul("Açık yer: Elektrik")
    cek("07_tasi")
    dokun("Kişisel yerine dön")
    dokun("Kimya, ", tam=False)
    dokun("Buraya taşı", bekle=2)
    bul("Kişisel › Kimya", tam=False)
    dokun("Geri", bekle=1.5)


def ayarlar():
    dokun("Menü")
    dokun("Ayarlar", bekle=1.5)
    bul("Not yazı boyutu", tam=False)
    cek("08_ayarlar")
    for _ in range(8):
        if var("Lisanslar", tam=False):
            break
        e, b = boyut()
        kaydir(e / 2, b * 0.75, e / 2, b * 0.3)
    bul("1.0.1", tam=False)
    dokun("Lisanslar", tam=False, bekle=2)
    # Ad, uzun listenin en altında yazar.
    e, b = boyut()
    for _ in range(12):
        for _ in range(6):
            kaydir(e / 2, b * 0.85, e / 2, b * 0.1, 90, 0.05)
        time.sleep(1.5)
        if var("Zencros", tam=False):
            break
    bul("Zencros", tam=False)
    assert not var("Zencros Labs", tam=False)
    cek("09_lisanslar")
    geri()
    geri()


def kapat_ac():
    oldur()
    koyu(False)
    ac()
    dokun("Kitaplık")
    dokun("Kitaplık menüsü")
    cek("10_acik_menu")
    geri()
    dokun("Kimya", tam=False)
    bul("Ohm", tam=False)
    ekle("Not")
    bul("Açık yer: Kimya")
    cek("11_acik_nereye")
    dokun("Kişisel yerine dön")
    cek("12_acik_ust")


calistir(
    [
        ("Kurulum", kurulum),
        ("Kitaplık menüsü", menu),
        ("Klasörün içinden ekleme", icinden_ekle),
        ("Ana sayfadan ekleme", ustten_basla),
        ("Sürüm geçmişi", gecmis),
        ("Taşıma", tasi),
        ("Ayarlar", ayarlar),
        ("Kapatıp açma, açık tema", kapat_ac),
    ]
)
