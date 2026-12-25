"""v1.0.3 denemesi: Hakkında sayfası, yazdırma (Android'in "PDF olarak kaydet"
yazıcısıyla) ve sonradan eklenen on dil. Sağdan sola yazılan dillerde ekranın
yönüne de bakılır.
"""

import sys

from cihaz import *
from dene_v007 import dosya_sec, pdf

APK = sys.argv[1]
YENI = ("ru", "zh", "ja", "ko", "hi", "ar", "bn", "ur", "th", "fil")
YAZI = "ornek metin yazisi"


def metinler(kod):
    s = (KOK / f"lib/dil/metinler/{kod}.dart").read_text(encoding="utf-8")
    p = r"'((?:[^'\\]|\\.)*)'"
    return {
        a.replace("\\'", "'"): b.replace("\\'", "'").replace("{uygulama}", AD)
        for a, b in re.findall(rf"^  {p}:\s*{p},$", s, re.M)
    }


def kurulum():
    kur(APK)
    koyu(True)
    ac()
    bul("Bugün", sure=60)


def hakkinda():
    dokun("Ana sayfa") if var("Ana sayfa") else None
    dokun("Menü")
    dokun("Ayarlar", bekle=1.5)
    hakkinda_ac()
    cek("01_hakkinda")
    for x in ("Uygulama adı", "Geliştirici", "Sürüm", "Gizlilik", "Lisanslar"):
        bul(x, tam=False)
    s = re.search(r"^version: ([\d.]+)", (KOK / "pubspec.yaml").read_text(), re.M)[1]
    bul(s, tam=False)
    dokun("Gizlilik", tam=False, bekle=1.5)
    bul("internete bağlanmaz", tam=False)
    cek("02_gizlilik")
    geri(1.2)
    dokun("Lisanslar", tam=False, bekle=2)
    bul("Inter", tam=False)
    cek("03_lisanslar")
    geri(1.2)
    bul("Hakkında")
    geri(1.2)
    bul("Ayarlar")
    geri(1.2)
    # Uygulamanın internet izni yok.
    izin = kabuk(f"dumpsys package {PAKET}")
    if "DEBUGGABLE" not in izin:
        assert "android.permission.INTERNET" not in izin, "İnternet izni var"


def _yazici_ac():
    """Android'in yazdırma ekranı gelene kadar bekler, PDF yazıcısını seçer."""
    son = time.time() + 45
    while time.time() < son:
        if var("Paper size:") or var("Save as PDF", tam=False):
            break
        time.sleep(1)
    time.sleep(2)
    for _ in range(4):
        # Yazıcı listesi emülatörde geç dolabiliyor.
        if var("Save as PDF", tam=False) and not var("Select a printer"):
            return
        if var("Select a printer"):
            dokun("Select a printer", bekle=2)
        if var("Save as PDF", tam=False):
            dokun("Save as PDF", tam=False, bekle=2.5)
        else:
            cek("yazici_listesi")
            geri(2)
    bul("Save as PDF", tam=False)


def _kaydet(ad, kagit=None, resim=None):
    """Açılan yazdırma ekranından PDF olarak kaydeder, dosyayı geri verir."""
    _yazici_ac()
    if kagit:
        for x in ("Expand handle", "Paper size:", "Letter"):
            if var(x, tam=False):
                dokun(x, tam=False, bekle=1.2)
                if var("Orientation", tam=False):
                    break
        cek(f"{resim or ad}_secenekler")
        # Kâğıt boyunun açılır kutusu.
        d = [x for x in agac() if "Letter" in x.hepsi]
        nokta(*d[-1].orta, bekle=1.5)
        # Uzun liste: aranan boy görünene kadar kaydırılır.
        for _ in range(8):
            if var(kagit):
                break
            l = [x for x in agac() if x.hepsi and x.hepsi != "Letter"]
            a, b = l[-2].orta, l[1].orta
            kaydir(*a, *b, ms=700)
        dokun(kagit, bekle=4)
    cek(f"{resim or ad}_onizleme")
    for x in ("Save to PDF", "Save as PDF button", "Print"):
        if var(x):
            dokun(x, bekle=3)
            break
    else:
        raise AssertionError([x.hepsi for x in agac() if x.hepsi])
    hedef = f"{ad}.pdf"
    kabuk(f"rm -f '/sdcard/Download/{hedef}' '/sdcard/Documents/{hedef}'", sessiz=True)
    for x in ("SAVE", "Save"):
        if var(x):
            dokun(x, bekle=3)
            break
    else:
        cek(f"{resim or ad}_kaydet_yok")
        raise AssertionError([x.hepsi for x in agac() if x.hepsi])
    son = time.time() + 25
    while True:
        l = [x for x in kabuk("find /sdcard/Download /sdcard/Documents -name '*.pdf' -mmin -2 -size +0", sessiz=True).split("\n") if x.strip()]
        l = [x for x in l if x.endswith(f"/{hedef}")]
        if l:
            break
        assert time.time() < son, f"PDF kaydedilmedi: {hedef}"
        time.sleep(1)
    time.sleep(1.5)
    yer = CIKTI / f"{resim or ad}.pdf"
    adb("pull", l[0], str(yer))
    kabuk(f"rm -f '{l[0]}'")
    b = yer.read_bytes()
    assert b.startswith(b"%PDF"), b[:20]
    print(f"{hedef}: {len(b)} bayt, sayfa kutuları", re.findall(rb"/MediaBox\s*\[([^\]]*)\]", b)[:3])
    return b


def _not_ac(baslik, satirlar):
    ekle("Not")
    dokun("Buraya ekle", bekle=2)
    yaz(baslik)
    for s in satirlar:
        enter()
        yaz(s)
    time.sleep(1)
    if klavye_acik():
        geri(1.2)


def not_yazdir():
    _not_ac("Baski", [YAZI, "ikinci satir"])
    dokun("Menü", bekle=1.2)
    cek("04_not_menusu")
    dokun("Yazdır", tam=False, bekle=3)
    b = _kaydet("Baski", kagit="ISO A4", resim="05_not")
    # Kâğıt yazdırma ekranında değişince sayfa yeni boya göre kurulur.
    kutular = [[float(x) for x in m.split()] for m in re.findall(rb"/MediaBox\s*\[([^\]]*)\]", b)]
    assert any(abs(k[2] - 595) < 3 and abs(k[3] - 842) < 3 for k in kutular), f"A4 değil: {kutular}"
    bul("Baski", tam=False, sure=20)
    cek("06_donus")
    # Yazdırma ekranından vazgeçmek de sorunsuz olmalı.
    dokun("Menü", bekle=1.2)
    dokun("Yazdır", tam=False, bekle=3)
    bul("Paper size:", sure=40)
    for _ in range(3):
        geri(1.5)
        if var("Menü"):
            break
    bul("Baski", tam=False)
    dokun("Geri", bekle=1.5)


def cizim_yazdir():
    ekle("Çizim")
    dokun("Buraya ekle", bekle=2.5)
    en, boy = boyut()
    if not var("Fosforlu"):
        dokun("Kapat")
    kaydir(en * .2, boy * .4, en * .8, boy * .5, ms=600)
    dokun("Menü", bekle=1.2)
    dokun("Yazdır", tam=False, bekle=2)
    if var("Kâğıt desenini de yazdır", tam=False):
        cek("07_desen_sorusu")
        dokun("Yazdır", bekle=3)
    else:
        cek("07_desensiz")
    bul("Paper size:", sure=40)
    time.sleep(3)
    ad = [d.hepsi for d in agac() if d.hepsi]
    print(ad)
    cek("08_cizim_onizleme")
    for _ in range(3):
        geri(1.5)
        if var("Menü"):
            break
    dokun("Geri", bekle=1.5)


def pdf_yazdir():
    pdf("/tmp/ohm.pdf")
    adb("push", "/tmp/ohm.pdf", "/sdcard/Download/ohm.pdf")
    kabuk("content call --uri content://media --method scan_volume --arg external_primary", sessiz=True)
    ekle("PDF")
    dokun("Buraya ekle", bekle=2)
    dosya_sec("ohm.pdf")
    bul("Çizim kâğıdı", sure=20)
    time.sleep(2)
    dokun("Menü", bekle=1.2)
    dokun("Yazdır", tam=False, bekle=3)
    b = _kaydet("ohm", resim="09_pdf")
    assert len(re.findall(rb"/Type\s*/Page\b", b)) == 3 or b"/Count 3" in b, "Üç sayfa olmalıydı"
    for _ in range(3):
        if var("Ana sayfa"):
            break
        geri(1.5)


def diller():
    kabuk("rm -f /sdcard/Download/ohm.pdf")
    onceki = YAZI
    en, boy = boyut()
    for kod in YENI:
        m = metinler(kod)
        t = lambda x: m[x]
        yeni = f"{t('Yazmaya başla')} {t('Notların yalnız bu telefonda durur')}"

        def f(c):
            c.execute("UPDATE ayarlar SET deger = ? WHERE anahtar = 'dil'", (kod,))
            c.execute("UPDATE sayfalar SET icerik = replace(icerik, ?, ?), ozet = replace(ozet, ?, ?)", (onceki, yeni, onceki, yeni))

        veriyle(f)
        onceki = yeni
        ac()
        bul(t("Bugün"), sure=50)
        sag = kod in ("ar", "ur")
        if sag:
            menu, orta = bul(t("Menü")), en / 2
            assert menu.orta[0] > orta, "Menü düğmesi sağda olmalıydı"
        cek(f"dil_{kod}_1_ana")
        dokun(t("Kitaplık"), bekle=1.5)
        cek(f"dil_{kod}_2_kitaplik")
        dokun("Baski", tam=False, bekle=2.5)
        bul(yeni, tam=False)
        cek(f"dil_{kod}_3_not")
        dokun(t("Menü"), bekle=1.2)
        cek(f"dil_{kod}_4_menu")
        if kod in ("ar", "ja", "hi"):
            dokun(t("Yazdır"), tam=False, bekle=3)
            _kaydet("Baski", resim=f"dil_{kod}_5_baski")
        else:
            geri(1.2)
        for _ in range(3):
            if var(t("Ana sayfa")):
                break
            geri(1.3)
        dokun(t("Takvim"), bekle=1.5)
        cek(f"dil_{kod}_6_takvim")
        dokun(t("Ana sayfa"), bekle=1.2)
        dokun(t("Menü"))
        dokun(t("Ayarlar"), bekle=1.5)
        cek(f"dil_{kod}_7_ayarlar")
        geri(1.2)
        hata_var_mi()


calistir([
    ("Kurulum", kurulum),
    ("Hakkında sayfası", hakkinda),
    ("Not yazdırma", not_yazdir),
    ("Çizim yazdırma", cizim_yazdir),
    ("PDF yazdırma", pdf_yazdir),
    ("On yeni dil", diller),
])
