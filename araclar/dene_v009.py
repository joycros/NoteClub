"""v0.0.9 denemesi: ayarlar, uygulama kilidi, sayfa kilidi, yedek ve geri yükleme."""

import re
import sys

from cihaz import *
from dene_v007 import dosya_sec

APK = sys.argv[1]


def sifre(s):
    # Yavaş makinede önceki denemeden rakam kalmış olabilir.
    for _ in range(6):
        if not any(re.search(r"^[1-9] hane girildi", x) for d in agac() for x in d.hepsi.split("\n")):
            break
        dokun("Son haneyi sil", bekle=0.2)
    for h in s:
        dokun(h, bekle=0.15)
    time.sleep(1)


def not_yaz(ad, satir):
    dokun("Ekle")
    dokun("Not")
    dokun("Buraya ekle", bekle=2)
    yaz(ad)
    enter()
    yaz(satir)
    geri()
    if not var("Ekle"):
        geri()
    if not var("Kitaplık"):
        geri()


def ayarlar():
    dokun("Ana sayfa") if var("Ana sayfa") else None
    dokun("Menü")
    dokun("Ayarlar", bekle=1.5)


def anahtar(ad):
    """Aynı adlı yazı ile tuştan sağdakine, yani tuşa dokunur."""
    d = max((d for d in agac() if ad in d.hepsi.split("\n")), key=lambda d: d.orta[0])
    nokta(*d.orta, bekle=1.2)


def kurulum():
    kur(APK)
    koyu(True)
    ac()
    bul("Bugün", sure=40)
    not_yaz("Gunluk", "gizli cumle")
    not_yaz("Alisveris", "sut ekmek")


def ayar_gorunum():
    ayarlar()
    cek("01_ayarlar")
    dokun("Büyük yazı")
    dokun("Klasör renkleri", tam=False)
    dokun("Rastgele")
    cek("02_renkler")
    geri()
    geri()
    dokun("Alisveris", tam=False, bekle=2)
    cek("03_buyuk_yazi")
    geri()


def kilit_kur():
    # Telefonun ekran kilidi yokken uyarır.
    ayarlar()
    dokun("Uygulama kilidi", tam=False)
    anahtar("Kilidi kullan")
    bul("Telefonunda ekran kilidi yok")
    cek("04_uyari")
    dokun("Vazgeç")
    kabuk("locksettings set-pin 1111")
    anahtar("Kilidi kullan")
    bul("Yeni şifre")
    sifre("2580")
    bul("Şifreyi yeniden gir")
    sifre("2580")
    bul("Önizlemeyi gizle")
    cek("05_kilit_ayari")
    dokun("Hemen")
    geri()
    geri()


def kilit():
    kabuk("input keyevent 3")
    time.sleep(2)
    kabuk("input keyevent 187")
    time.sleep(3)
    cek("06_son_uygulamalar")
    ac()
    bul("Şifreni gir")
    cek("07_kilit")
    assert not var("Alisveris", tam=False), "Kilitliyken not görünüyor"
    sifre("1111")
    bul("Şifre yanlış")
    sifre("2580")
    bul("Bugün", tam=False)
    # Tamamen kapanıp açılınca da sorar.
    oldur()
    ac()
    bul("Şifreni gir", sure=30)
    for _ in range(5):
        sifre("0000")
    bul("saniye bekle", tam=False)
    cek("08_bekle")
    dokun("2", bekle=0.2)
    dokun("5", bekle=0.2)
    assert var("0 hane girildi", tam=False), "Beklerken rakam yazıldı"
    time.sleep(31)
    sifre("2580")
    bul("Bugün", tam=False)


def disaridan():
    """Uygulamanın kendi açtığı galeriden dönünce kilit sorulmaz."""
    dokun("Ekle")
    dokun("Resim")
    dokun("Buraya ekle", bekle=4)
    son = time.time() + 20
    while f"{PAKET}/" in kabuk("dumpsys activity activities | grep -i resumedactivity | head -1"):
        assert time.time() < son, "Galeri açılmadı"
        time.sleep(1)
    cek("09_galeri")
    time.sleep(3)
    geri(2)
    assert not var("Şifreni gir"), "Galeriden dönünce kilitledi"
    if not var("Ekle"):
        geri(1.5)


def unuttum():
    kabuk("input keyevent 3")
    # Android, uygulamayı ancak yeni ekran oturunca arka plana alır.
    time.sleep(4)
    ac()
    dokun("Şifremi unuttum", bekle=3)
    cek("10_telefon_kilidi")
    kabuk("input text 1111")
    kabuk("input keyevent 66")
    time.sleep(3)
    bul("Yeni şifre")
    dokun("6 haneli yap")
    sifre("135790")
    sifre("135790")
    bul("Bugün", tam=False)


def sayfa_kilidi():
    dokun("Kitaplık")
    basili("Gunluk", tam=False)
    dokun("Diğer")
    dokun("Kilitle", bekle=1.5)
    cek("11_kilitli_sayfa")
    dokun("Gunluk", tam=False)
    bul("Şifreni gir")
    geri()
    assert var("Ekle"), "Vazgeçince Kitaplık'a dönmeliydi"
    dokun("Ara")
    yaz("gizli")
    bul("bulunamadı", tam=False)
    geri()
    if var("Temizle"):
        geri()
    dokun("Ana sayfa")
    assert not var("Gunluk", tam=False), "Kilitli sayfa ana sayfada"
    dokun("Kitaplık")
    dokun("Gunluk", tam=False)
    sifre("135790")
    bul("gizli cumle", tam=False)
    geri(1.5)


def yedek():
    ayarlar()
    dokun("Şimdi yedekle", tam=False)
    bul("şifresi yoktur", tam=False)
    cek("12_yedek_uyari")
    dokun("Yedekle", bekle=3)
    # Android 9 ve altı Belgeler'e yazmak için izin ister.
    if var("ALLOW"):
        dokun("ALLOW", bekle=3)
    bul("Belgeler", tam=False)
    cek("13_yedeklendi")
    l = kabuk(f"ls -l '{BELGELER}'").strip()
    print(l)
    assert ".zip" in l, "Yedek dosyası yok"
    # Gece yedeği, zamanı gelmiş gibi çalıştırılır.
    print(kabuk(f"cmd jobscheduler run -f {PAKET} 4401", sessiz=True))
    time.sleep(6)
    print(kabuk(f"dumpsys jobscheduler | grep -A4 'JOB.*{PAKET}/{KOD}.GeceYedegi' | head -12", sessiz=True))
    dokun("Yedekten geri yükle", bekle=2)
    cek("14_yedekler")
    bul("KB", tam=False)
    geri()
    geri()


def geri_yukle():
    not_yaz("Sonradan", "yedekte yok")
    dokun("Kitaplık")
    bul("Sonradan", tam=False)
    ayarlar()
    dokun("Yedekten geri yükle", bekle=2)
    dokun("Dosyadan seç", tam=False, bekle=2)
    cek("15_dosya")
    ad = kabuk(f"ls '{BELGELER}'").strip().splitlines()[0]
    # Seçici doğrudan yedeklerin klasöründe açılır.
    bul(ad, tam=False, sure=10)
    dosya_sec(ad)
    bul("Bu yedeğe dönülsün mü?", sure=30)
    cek("16_onay")
    dokun("Geri yükle", bekle=6)
    # Kayıtlar yenilendiği için uygulama kilitli açılır.
    if var("Şifreni gir", tam=False):
        sifre("135790")
    bul("Bugün", tam=False, sure=30)
    cek("17_geri_yuklendi")
    dokun("Kitaplık")
    bul("Gunluk", tam=False)
    assert not var("Sonradan", tam=False), "Yedekte olmayan not duruyor"
    # Kilit bu telefonda kaldı.
    oldur()
    ac()
    bul("Şifreni gir", sure=30)
    sifre("135790")
    dokun("Kitaplık")
    dokun("Gunluk", tam=False)
    sifre("135790")
    bul("gizli cumle", tam=False)
    geri()


def bozuk_yedek():
    kabuk(f"head -c 700 '{BELGELER}'/*.zip > '{BELGELER}/yarim.zip'")
    kabuk("content call --uri content://media/external/file --method scan_volume --arg external_primary", sessiz=True)
    ayarlar()
    dokun("Yedekten geri yükle", bekle=2)
    dokun("Dosyadan seç", tam=False, bekle=2)
    # Bildirim birkaç saniye durur; dokunur dokunmaz bakılır.
    l, son = dosya_sec("yarim.zip", bekle=0), time.time() + 12
    while not any("bozuk" in d.hepsi for d in l):
        assert time.time() < son, f"Bozuk yedek söylenmedi: {[d.hepsi for d in l if d.hepsi]}"
        l = agac()
    cek("18_bozuk")
    geri()
    geri()
    dokun("Kitaplık")
    bul("Gunluk", tam=False)


def kapatma():
    ayarlar()
    dokun("Uygulama kilidi", tam=False)
    anahtar("Kilidi kullan")
    bul("Şifreni gir")
    sifre("135790")
    bul("Parmak izi veya şifre", tam=False)
    cek("19_kapali")
    geri()
    geri()
    kabuk("input keyevent 3")
    time.sleep(1)
    ac()
    assert not var("Şifreni gir"), "Kilit kapalıyken sordu"
    kabuk("locksettings clear --old 1111")


calistir([
    ("Kurulum", kurulum),
    ("Görünüm ayarları", ayar_gorunum),
    ("Kilit kurma", kilit_kur),
    ("Uygulama kilidi", kilit),
    ("Galeriden dönüş", disaridan),
    ("Şifremi unuttum", unuttum),
    ("Sayfa kilidi", sayfa_kilidi),
    ("Yedekleme", yedek),
    ("Geri yükleme", geri_yukle),
    ("Bozuk yedek", bozuk_yedek),
    ("Kilidi kapatma", kapatma),
])
