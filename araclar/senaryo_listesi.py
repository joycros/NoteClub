"""Test sonuçlarından SENARYOLAR.md içindeki listeyi yazar.

flutter test --file-reporter json:sonuc.json test/senaryo
python3 araclar/senaryo_listesi.py sonuc.json
"""

import json
import re
import sys

BASLIK = {
    "kitaplik": "Kitaplık, klasör, arama, çalışma alanı",
    "yer": "Nereye eklensin, taşıma ve Kitaplık menüsü",
    "not": "Notlar",
    "gecmis": "Sürüm geçmişi",
    "cizim": "Çizim",
    "gorev": "Görev, takvim, hatırlatma",
    "medya": "Ses, resim, PDF",
    "kilit_yedek": "Kilit ve yedek",
    "tablet": "Tablet",
    "ayar": "Ayarlar, büyük yazı, ekran okuyucu",
    "parca": "Aç kapa, bilgi kutusu, tablo, + menüsü",
    "not_cizimi": "Not içindeki çizimler ve yeni aç kapa",
    "arac": "Çizim araçları",
    "kalem": "Altı kalemin kendi izi",
    "gezinme": "Seçimsiz açılış, Gezinme ve yeni çizim şeridi",
    "okuma": "PDF okuma hali, akıcı kaydırma, sayfa tutamağı ve sayfa kilidi",
    "onay": "Silme onayı ve başlık",
    "cam": "Buzlu cam",
    "dil": "Diller",
    "ornek": "Örnek notlar",
    "yazdir": "Yazdırma",
    "hakkinda": "Hakkında ve gizlilik",
    "yon": "Sağdan sola yazılan diller",
    "ileri": "Daha yeni sürümlerle uyum",
    "parmak": "Rastgele dokunan parmak",
    "gunluk": "Günlük hayattan uzun denemeler",
}
ILK, SON = "<!-- liste -->", "<!-- /liste -->"


def main(yol):
    dosyalar, testler, sonuc = {}, {}, {}
    for satir in open(yol):
        try:
            o = json.loads(satir)
        except ValueError:
            continue
        if not isinstance(o, dict):
            continue
        if o.get("type") == "suite":
            dosyalar[o["suite"]["id"]] = o["suite"]["path"]
        elif o.get("type") == "testStart":
            testler[o["test"]["id"]] = o["test"]
        elif o.get("type") == "testDone":
            sonuc[o["testID"]] = o["result"]
    bolum = {k: [] for k in BASLIK}
    for i, t in testler.items():
        m = re.search(r"\[([^\]]+)\] (.*) => (.*)$", t["name"], re.S)
        d = re.search(r"senaryo/([a-z_]+?)\d*_senaryo_test", dosyalar.get(t["suiteID"], ""))
        if m and d:
            temiz = [x.replace("|", "/").replace("\n", " ") for x in m.groups()]
            bolum[d[1]].append((*temiz, sonuc.get(i) == "success"))
    hepsi = [x for l in bolum.values() for x in l]
    gecen = sum(x[3] for x in hepsi)
    no = [x[0] for x in hepsi]
    assert len(set(no)) == len(no), f"Aynı numara: {[n for n in no if no.count(n) > 1]}"
    y = [ILK, "", f"**{len(hepsi)} senaryo, {gecen} geçti, {len(hepsi) - gecen} kaldı.**"]
    for k, l in bolum.items():
        if not l:
            continue
        y += ["", f"## {BASLIK[k]} ({len(l)})", "", "| No | Yapılan | Beklenen | Sonuç |", "|---|---|---|---|"]
        y += [f"| {n} | {a} | {b} | {'geçti' if g else '**kaldı**'} |" for n, a, b, g in l]
    y += ["", SON]
    metin = open("SENARYOLAR.md").read()
    a, b = metin.index(ILK), metin.index(SON) + len(SON)
    open("SENARYOLAR.md", "w").write(metin[:a] + "\n".join(y) + metin[b:])
    print(len(hepsi), "senaryo,", gecen, "geçti")


main(sys.argv[1])
