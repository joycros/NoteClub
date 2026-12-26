"""Klavye geri tuşuyla inerken yazıya yeniden dokunulur; klavye geri gelmelidir.

Aynı deneme önce v1.0.3 ile yapılır ve yalnız sayılır, sonra yeni sürümle
yapılır; yenisinde hiç takılmamalıdır.
"""

import sys
import urllib.request
from datetime import datetime, timezone

import dene_panel
from cihaz import *
from dene_panel import kurulum, notu_ac

YENI = sys.argv[1]
ESKI = "/tmp/onceki.apk"
ARALIK = [0, .05, .1, .15, .2, .25, .3, .4, .5, .7]


def bekle_klavye(acik, sure):
    son = time.time() + sure
    while klavye_acik() != acik:
        if time.time() > son:
            return False
        time.sleep(.2)
    return True


def geri_tusu_gecikmesi(dokunus):
    """Telefonun geri tuşunu işlediği an, dokunuştan kaç saniye sonradır.

    Yavaş emülatörde klavye uygulaması tuşu geç işler: sıra "önce dokunuş,
    sonra geri tuşu" olur ve klavyenin kapanması doğrudur. O deneme sayılmaz.
    Zaman okunamazsa sıfır döner, takılma sayılır."""
    c = kabuk("dumpsys input_method", sessiz=True)
    print("\n".join(x for x in c.splitlines() if re.search(r"SoftInputShowHide #|time=.*timestamp|reason=(SHOW|HIDE)_SOFT", x))[-1800:], flush=True)
    l = re.findall(r"time=(\d+-\d+-\d+ [\d:.]+).*?\n\s*reason=(\w+)", c)
    l = [z for z, neden in l if neden == "HIDE_SOFT_INPUT_BY_BACK_KEY"]
    if not l:
        return 0
    an = datetime.strptime(l[-1], "%Y-%m-%d %H:%M:%S.%f").replace(tzinfo=timezone.utc)
    return an.timestamp() - dokunus


def say(ad, kez=1):
    """Takılan deneme sayısı: dokunuştan sonra klavyenin gelmediği."""
    notu_ac()
    takilan = []
    yazi = bul("ikinci satir", tam=False)
    x, y = yazi.orta
    # Yazının başı. Tablette notun solunda liste durur, oraya taşmamalı.
    bas = yazi.kutu[0] + 6
    for baska in (False, True):
        # Aynı yere dokunmak ya da imleci başka yere koymak ayrı yoldan gider.
        x2 = x if not baska else bas
        for s in ARALIK * kez:
            for tekrar in range(4):
                for _ in range(4):
                    nokta(x, y, bekle=.3)
                    if bekle_klavye(True, 6):
                        break
                assert klavye_acik(), f"{ad}: klavye hiç açılmadı"
                time.sleep(1.5)
                c = kabuk(f"input keyevent 4; sleep {s}; date +%s.%N; input tap {x2} {y}")
                dokunus = float(re.search(r"\d{9,}\.\d+", c)[0])
                time.sleep(4)
                geldi = bekle_klavye(True, 4)
                time.sleep(1)
                geldi = geldi and klavye_acik()
                yer = f"{ad}, {'başka' if baska else 'aynı'} yer, {s} sn"
                if geldi:
                    print(f"{yer}: geldi", flush=True)
                    break
                gec = geri_tusu_gecikmesi(dokunus)
                time.sleep(2)
                if gec > .8 and tekrar < 3:
                    print(f"{yer}: geri tuşu dokunuştan {gec:.2f} sn sonra işlendi, sayılmaz", flush=True)
                    continue
                print(f"{yer}: TAKILDI (geri tuşu {gec:+.2f} sn)", flush=True)
                takilan.append((baska, s))
                cek(f"{ad}_takildi_{len(takilan)}")
                break
    # Geri tuşundan sonra dokunulmazsa klavye kapalı kalır.
    nokta(x, y, bekle=3)
    geri(5)
    assert not klavye_acik(), f"{ad}: klavye kendiliğinden geldi"
    cek(f"{ad}_kapali")
    print(f"Yazı {yazi.kutu}, dokunulan yerler {x} ve {bas}", flush=True)
    print(f"{ad}: {len(ARALIK) * 2 * kez} denemede {len(takilan)} kez takıldı {takilan}", flush=True)
    return takilan


def onceki():
    urllib.request.urlretrieve(
        "https://github.com/joycros/Noteclub/releases/download/v1.0.3/NoteClub-v1.0.3.apk", ESKI)
    dene_panel.APK = ESKI
    kurulum()
    say("v1.0.3")


def yeni():
    dene_panel.APK = YENI
    kurulum()
    assert not say("yeni", kez=3), "Klavye inerken dokununca geri gelmedi"


if __name__ == "__main__":
    calistir([("Önceki sürümde sayılır", onceki), ("Yeni sürümde takılmaz", yeni)])
