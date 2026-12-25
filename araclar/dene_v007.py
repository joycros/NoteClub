"""v0.0.7 denemesi: ses kaydı, telefondaki ses, resim, PDF ve belge tarama."""

import struct
import sys
import wave

from cihaz import *
from dene_v004 import png

APK = sys.argv[1]


def pdf(yol, sayfa=3):
    """Yazılı, çok sayfalı küçük bir PDF."""
    n = []
    n.append(b"<< /Type /Catalog /Pages 2 0 R >>")
    cocuk = " ".join(f"{4 + 2 * i} 0 R" for i in range(sayfa))
    n.append(f"<< /Type /Pages /Kids [{cocuk}] /Count {sayfa} >>".encode())
    n.append(b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>")
    for i in range(sayfa):
        n.append(
            b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] "
            b"/Resources << /Font << /F1 3 0 R >> >> /Contents %d 0 R >>" % (5 + 2 * i)
        )
        s = f"BT /F1 40 Tf 60 720 Td (Ohm yasasi {i + 1}) Tj ET 2 w 60 500 300 150 re S".encode()
        n.append(b"<< /Length %d >>\nstream\n%s\nendstream" % (len(s), s))
    c, yer = b"%PDF-1.4\n", []
    for i, x in enumerate(n):
        yer.append(len(c))
        c += b"%d 0 obj\n%s\nendobj\n" % (i + 1, x)
    x = len(c)
    c += b"xref\n0 %d\n0000000000 65535 f \n" % (len(n) + 1)
    c += b"".join(b"%010d 00000 n \n" % y for y in yer)
    c += b"trailer << /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF" % (len(n) + 1, x)
    open(yol, "wb").write(c)


def ses(yol, sn=20):
    with wave.open(yol, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(8000)
        w.writeframes(b"".join(struct.pack("<h", 9000 if (i // 20) % 2 else -9000) for i in range(8000 * sn)))


def kurulum():
    kur(APK)
    koyu(True)
    png("/tmp/bir.png")
    png("/tmp/iki.png", 400, 600)
    pdf("/tmp/ohm.pdf")
    open("/tmp/bozuk.pdf", "wb").write(b"%PDF-1.4 bozuk dosya")
    ses("/tmp/kimya.wav")
    for f, k in (("bir.png", "Pictures"), ("iki.png", "Pictures"), ("ohm.pdf", "Download"),
                 ("bozuk.pdf", "Download"), ("kimya.wav", "Music")):
        kabuk(f"mkdir -p /sdcard/{k}")
        adb("push", f"/tmp/{f}", f"/sdcard/{k}/{f}")
        kabuk(f"am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/{k}/{f}", sessiz=True)
    kabuk("content call --uri content://media/external/file --method scan_volume --arg external_primary", sessiz=True)
    ac()
    bul("Bugün", sure=40)


def ekle(tur):
    dokun("Ekle")
    dokun(tur)
    dokun("Buraya ekle")


# Android 10'dan önce izin penceresinde yalnız "Allow" ve "Deny" vardır.
ESKI = ("Allow", "ALLOW") if int(kabuk("getprop ro.build.version.sdk")) < 30 else ()


def izin(*adlar):
    """Android'in izin penceresinde verilen düğmelerden ilk bulduğuna basar."""
    son, basildi = time.time() + 60, 0
    while time.time() < son:
        okundu = time.time()
        d = next((d for d in agac() if d.hepsi in adlar), None)
        if d and basildi and okundu < basildi + 5:
            # Kapanmakta olan pencere yavaş makinede bir süre daha okunur; ikinci
            # dokunuş alttaki kutuyu kapatırdı.
            pass
        elif d:
            # Android, yeni açılan pencereye gelen ilk dokunuşu yok sayabiliyor.
            nokta(*d.orta, bekle=1.5)
            basildi = time.time()
        elif basildi:
            return
        time.sleep(0.4)
    raise AssertionError(f"İzin penceresi yok: {adlar}")


def ana():
    ana_ekrana("Bugün", "Ekle")


def kayit():
    ekle("Ses")
    cek("01_ses_ekle")
    dokun("Kayda başla")
    izin("While using the app", "WHILE USING THE APP", *ESKI)
    bul("Kaydediliyor", sure=15)
    # Bildirim izni sorulursa verilir; sorulmazsa sürer.
    time.sleep(3)
    cek("02_kayit")
    print(kabuk(f"dumpsys activity services {PAKET} | grep -iE 'KayitServisi|isForeground' | head -4"))
    assert "isForeground=true" in kabuk(f"dumpsys activity services {PAKET}"), "Kayıt servisi yok"
    kabuk("input keyevent 26")
    time.sleep(8)
    kabuk("input keyevent 224")
    kabuk("wm dismiss-keyguard")
    time.sleep(2)
    l = [d.hepsi for d in agac()]
    print("Ekran kapanıp açılınca:", l)
    bul("Kaydediliyor")
    kutu()
    yaz("ekran kapali kaldi")
    dokun("Notu ekle")
    if klavye_acik():
        geri()
    dokun("Bu anı işaretle")
    dokun("Kaydı bitir")
    bul("Dinle", sure=20)
    cek("03_bitti")
    dokun("Dinle")
    time.sleep(3)
    cek("04_dinle")
    bul("Durdur", sure=4) if var("Durdur") else print("Durdur görünmedi:", [d.hepsi for d in agac()])
    dokun("ekran kapali kaldi", tam=False)
    time.sleep(1)
    ana()


def yarim():
    """Kayıt sürerken uygulama zorla kapatılırsa ses kurtarılır."""
    ekle("Ses")
    dokun("Kayda başla")
    bul("Kaydediliyor", sure=15)
    time.sleep(6)
    dokun("Geri")
    bul("Ses kaydı sürüyor", tam=False)
    cek("05_hap")
    oldur()
    ac()
    bul("Bugün", sure=30)
    time.sleep(4)
    dokun("Kitaplık")
    time.sleep(1)
    cek("06_kurtarildi")
    l = [d for d in agac() if d.hepsi.startswith("Ses kaydı,")]
    assert len(l) == 2, [d.hepsi for d in l]
    nokta(*l[0].orta, bekle=2)
    bul("Dinle")
    cek("07_kurtarilan")
    assert "0:00\n0:00" not in "\n".join(d.hepsi for d in agac()), "Kurtarılan ses boş"
    ana()


def telefondaki():
    ekle("Ses")
    dokun("Telefondaki sesleri göster")
    izin("Allow", "ALLOW")
    bul("kimya", tam=False)
    cek("08_telefondaki")
    dokun("kimya, dinle", tam=False)
    time.sleep(2)
    cek("09_onizleme")
    dokun("kimya, 0:20, ekle", tam=False)
    bul("Notlar", sure=15)
    cek("10_eklendi")
    ana()


def resim():
    ekle("Resim")
    time.sleep(3)
    cek("11_secici")
    l = [d for d in agac() if d.hepsi.startswith(("Photo taken", "Image taken", "Media taken")) or "taken on" in d.hepsi]
    if l:
        assert len(l) >= 2, [d.hepsi for d in agac() if d.hepsi]
        for d in l[:2]:
            nokta(*d.orta)
    else:
        # Eski Android'de dosya seçici çıkar: basılı tutunca çoklu seçilir.
        basili("bir.png")
        dokun("iki.png")
    cek("12_secildi")
    d = [x for x in agac() if x.hepsi.startswith(("Add", "Open", "OPEN", "Select", "SELECT"))] or [
        x for x in agac() if x.hepsi.startswith("Done")]
    assert d, [x.hepsi for x in agac() if x.hepsi]
    nokta(*d[0].orta, bekle=3)
    bul("Resim ekle", sure=15)
    cek("13_resimler")
    basili("Resim 1")
    cek("14_resim_menusu")
    geri()
    dokun("Resim 1")
    time.sleep(1.5)
    cek("15_buyuk")
    geri()
    ana()


def dosya_sec(ad, bekle=2):
    time.sleep(2.5)
    cek(f"16_dosya_{ad[:3]}")
    if not var(ad):
        # Son kullanılanlarda yoksa İndirilenler'e girilir.
        dokun("Show roots")
        dokun("Downloads")
        time.sleep(1.5)
    dokun(ad, bekle=bekle)
    # Çoklu seçicide tek dokunuş seçebilir; o zaman "Select" çıkar.
    l = agac()
    for d in l:
        if d.hepsi in ("Select", "SELECT", "Open", "OPEN"):
            nokta(*d.orta, bekle=bekle)
            return []
    return l


def pdfler():
    ekle("PDF")
    l = dosya_sec("bozuk.pdf", bekle=0)
    # Bildirim birkaç saniye durur; belirene kadar bakılır.
    son = time.time() + 12
    while not any("açılamadı" in d.hepsi for d in l):
        assert time.time() < son, [d.hepsi for d in l]
        l = agac()
    cek("17_bozuk")
    ana()
    time.sleep(3)
    ekle("PDF")
    dosya_sec("ohm.pdf")
    bul("Çizim kâğıdı", sure=20)
    time.sleep(3)
    cek("18_pdf")
    en, boy = boyut()
    # Okuma halinde parmak çizmez; kalem seçilince çizer.
    dokun("Kalem")
    kaydir(en * .2, boy * .45, en * .8, boy * .55, ms=500)
    dokun("Menü")
    dokun("Parmakla çiz", tam=False)
    kaydir(en * .2, boy * .45, en * .8, boy * .55, ms=500)
    time.sleep(1)
    cek("19_cizildi")
    dokun("Menü")
    dokun("Paylaş")
    cek("20_paylas")
    dokun("Özgün PDF")
    time.sleep(3)
    cek("21_paylasim")
    ana()


def tara():
    ekle("Tara")
    izin("While using the app", "WHILE USING THE APP", *ESKI)
    bul("Çek", sure=20)
    time.sleep(6)
    cek("22_tara")
    print("Tarama ekranı:", [d.hepsi for d in agac()])
    dokun("Çek", bekle=4)
    try:
        bul("Kullan", sure=16)
    except AssertionError:
        # Eski emülatörün kamerası netlemede takılabiliyor; uygulama kamerayı
        # hızlı kipte yeniden açar, ikinci dokunuş çeker.
        print("İlk çekim takıldı")
        dokun("Çek", bekle=4)
        bul("Kullan", sure=20)
    time.sleep(3)
    cek("23_kose")
    dokun("Kullan", bekle=3)
    bul("Bitti, 1 sayfa", sure=20)
    cek("24_bir_sayfa")
    dokun("Çek", bekle=4)
    time.sleep(3)
    dokun("Siyah beyaz")
    dokun("Kullan", bekle=3)
    dokun("Bitti, 2 sayfa", bekle=3)
    bul("Çizim kâğıdı", sure=20)
    time.sleep(3)
    cek("25_tarama_pdf")
    ana()
    dokun("Kitaplık")
    time.sleep(1)
    cek("26_kitaplik")


if __name__ == "__main__":
    calistir(
        [
            ("Kurulum", kurulum),
            ("Ses kaydı", kayit),
            ("Yarım kalan kayıt", yarim),
            ("Telefondaki ses", telefondaki),
            ("Resim", resim),
            ("PDF", pdfler),
            ("Tarama", tara),
        ]
    )
