"""PDF okuma hali, sayfa numaralı tutamak ve sayfa kilidi.

Telefonda da tablette de çalışır; bütün yerler kâğıdın ekrandaki yerine göredir.
"""

import sys

from cihaz import *
from dene_v007 import dosya_sec, pdf

APK = sys.argv[1]
SAYFA = 40


def kagit():
    """Kâğıdın ekrandaki yeri: verilen oranı ekran noktasına çevirir."""
    x0, y0, x1, y1 = bul("Çizim kâğıdı").kutu
    return lambda x, y: (int(x0 + (x1 - x0) * x), int(y0 + (y1 - y0) * y))


def it(k, y1, y2, ms=600, x=.5, bekle=2.5):
    """Bir parmakla kâğıdın üstünde yukarı ya da aşağı kaydırır."""
    kaydir(*k(x, y1), *k(x, y2), ms=ms, bekle=bekle)


def resim(k):
    """Kâğıdın ortasındaki noktalar; kaydırınca değişir."""
    b = adb("exec-out", "screencap", ikili=True)
    en, boy = (int.from_bytes(b[i:i + 4], "little") for i in (0, 4))
    n = b[-en * boy * 4:]
    (x0, y0), (x1, y1) = k(.2, .25), k(.8, .8)
    return b"".join(n[(y * en + x0) * 4:(y * en + x1) * 4] for y in range(y0, y1, 7))


def degisti(k, once, neden):
    """Yavaş emülatörde görüntü geç gelir; değişene kadar bakılır."""
    son = time.time() + 15
    while resim(k) == once:
        assert time.time() < son, neden
        time.sleep(1)


def cizgi():
    """Kaydedilmiş çizimlerin toplam boyu; hiç çizilmediyse sıfır."""
    return veriyle(lambda c: c.execute(
        "SELECT coalesce(sum(length(veri)), 0) FROM kagitlar").fetchone()[0], yalniz_oku=True)


def seritte(metin, bekle=.9):
    """Telefonda araç şeridi sığmaz; aranan düğme görünene kadar kaydırılır."""
    for yon in (1, -1):
        for _ in range(3):
            if var(metin):
                return dokun(metin, bekle=bekle)
            y = bul("Silgi").orta[1]
            en = boyut_simdi()
            kaydir(en * (.8 if yon > 0 else .2), y, en * (.2 if yon > 0 else .8), y, ms=300, bekle=.8)
    raise AssertionError(f"Şeritte yok: {metin}")


def boyut_simdi():
    """Ekranın şimdiki genişliği; tablet dönünce değişir."""
    return max(d.kutu[2] for d in agac())


def sayfa_no():
    """Sağ üstteki sayfa sayısı: "40 sayfadan 3." """
    m = re.search(rf"{SAYFA} sayfadan (\d+)", bul(f"{SAYFA} sayfadan", tam=False).hepsi)
    return int(m[1])


def ac_pdf():
    ac()
    bul("Bugün", sure=60)
    # Tam ad aranır; yoksa "Kitaplık" da uyar.
    dokun("kitap", bekle=4)


def kurulum():
    kur(APK)
    koyu(True)
    pdf("/tmp/kitap.pdf", SAYFA)
    adb("push", "/tmp/kitap.pdf", "/sdcard/Download/kitap.pdf")
    kabuk("content call --uri content://media/external/file --method scan_volume --arg external_primary", sessiz=True)
    ac()
    bul("Bugün", sure=60)
    ekle("PDF")
    dokun("Buraya ekle", bekle=2)
    dosya_sec("kitap.pdf")
    bul("Çizim kâğıdı", sure=30)
    time.sleep(3)
    cek("01_okuma")


def okuma():
    k = kagit()
    once = resim(k)
    it(k, .6, .3)
    degisti(k, once, "Okuma halinde sayfa kaymadı")
    for _ in range(4):
        it(k, .7, .25, ms=90, bekle=.25)
    cek("02_akarken")
    time.sleep(2.5)
    cek("03_kaydi")
    print("Kaydırınca sayfa:", sayfa_no())
    assert sayfa_no() > 1


def tutamak():
    k = kagit()
    yogun = int(re.findall(r"\d+", kabuk("wm density"))[-1]) / 160
    x = int(k(1, 0)[0] - 45 * yogun)
    ust, alt = k(0, 0)[1], k(0, .97)[1]
    # Tutamak bir buçuk saniyede gizlenir; kaydırma ile çekme tek komutta
    # gider. Yeri kaydırılan orandadır, yukarıdan aşağı aranır.
    for i in range(16):
        y = int(ust + (75 + i * 22) * yogun)
        adim = [y + 40, (y + alt) // 2, alt - 30, alt]
        a, b = k(.5, .5), k(.5, .47)
        kabuk("; ".join(
            [f"input swipe {a[0]} {a[1]} {b[0]} {b[1]} 200", f"input motionevent DOWN {x} {y}"]
            + [f"input motionevent MOVE {x} {v}" for v in adim]
        ))
        time.sleep(1)
        n = sayfa_no()
        cek("04_tutamak")
        kabuk(f"input motionevent UP {x} {alt}")
        print(f"{i}. yer, sayfa {n}", flush=True)
        if n == SAYFA:
            break
    else:
        raise AssertionError("Tutamakla son sayfaya gidilemedi")
    time.sleep(2.5)
    cek("05_tutamak_gizli")


def kilit():
    k = kagit()
    it(k, .3, .6, ms=300, bekle=2.5)
    seritte("Sayfayı kilitle", bekle=.6)
    cek("06_kilitli")
    time.sleep(2.5)
    bul("Sayfanın kilidini aç")
    n, once = sayfa_no(), resim(k)
    # Kenarda çizer; ortadaki görüntü yerinde kalır.
    it(k, .3, .55, x=.08, ms=500, bekle=1)
    assert resim(k) == once, "Kilitliyken sayfa oynadı"
    kaydir(*k(.3, .35), *k(.7, .45), ms=500, bekle=1)
    degisti(k, once, "Kilitliyken parmak çizmedi")
    assert sayfa_no() == n
    cek("07_kilitliyken_cizildi")
    dokun("Sayfanın kilidini aç", bekle=2.5)
    once = resim(k)
    it(k, .35, .6)
    degisti(k, once, "Kilit açılınca sayfa kaymadı")
    dokun("Geri", bekle=2)
    assert cizgi() > 0, "Kilitliyken çizilen kaydedilmedi"


def yeniden():
    """Yeniden açılınca kilitsiz, okuma halindedir; düğmesiyle okumaya dönülür."""
    n = cizgi()
    ac_pdf()
    k = kagit()
    it(k, .6, .4, ms=500, bekle=1.5)
    seritte("Kalem", bekle=1.2)
    cek("08_kalem")
    seritte("Okuma hali", bekle=2.5)
    it(k, .6, .4, ms=500, bekle=1.5)
    cek("09_okumaya_dondu")
    dokun("Geri", bekle=2)
    assert cizgi() == n, "Okurken çizgi çıktı"
    ac_pdf()
    k = kagit()
    seritte("Kalem", bekle=1.2)
    kaydir(*k(.3, .5), *k(.7, .6), ms=500, bekle=1.5)
    dokun("Geri", bekle=2)
    assert cizgi() > n, "Kalem seçilince çizilmedi"


def don():
    """Okurken ekran çevrilir; düğmeler yerinde, sayfa yine kayar."""
    ac_pdf()
    for yon in (1, 0):
        kabuk(f"settings put system accelerometer_rotation 0; settings put system user_rotation {yon}")
        time.sleep(4)
        k = kagit()
        once = resim(k)
        it(k, .7, .3)
        degisti(k, once, "Çevrilince sayfa kaymadı")
        bul("Okuma hali")
        cek(f"10_yon_{yon}")
    dokun("Geri", bekle=1.5)


if __name__ == "__main__":
    calistir([
        ("Kurulum", kurulum),
        ("Okuma hali", okuma),
        ("Tutamak", tutamak),
        ("Sayfa kilidi", kilit),
        ("Yeniden açma", yeniden),
        ("Döndürme", don),
    ])
