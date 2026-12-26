"""Uygulama art arda açılır; açılış ekranında kalırsa iş parçacıklarının yeri yazılır."""

import sys

from cihaz import *

APK = sys.argv[1]


def dene():
    yonetici()
    print(adb("install", "-r", APK, sure=300)[-80:])
    takildi = 0
    for i in range(25):
        oldur()
        t = time.time()
        kabuk(f"am start -W -n {PAKET}/{KOD}.MainActivity")
        ok = False
        while time.time() - t < 25:
            try:
                c = kabuk("uiautomator dump /sdcard/b.xml >/dev/null 2>&1; cat /sdcard/b.xml; rm -f /sdcard/b.xml", sessiz=True)
            except Exception as e:
                c = str(e)
            if "Bugün" in c or "Today" in c:
                ok = True
                break
        print(i, "açıldı" if ok else "TAKILDI", f"{time.time() - t:.0f} sn", flush=True)
        if not ok:
            takildi += 1
            pid = kabuk(f"pidof {PAKET}").strip()
            d = kabuk(f"debuggerd -b {pid}", sessiz=True)
            for p in d.split('\n\n'):
                if re.search(r'raster|\.ui"|flutter|" sysTid=' + pid, p):
                    print("\n".join(x[:170] for x in p.splitlines()[:16]), flush=True)
            cek(f"takildi_{i}")
            print(adb("logcat", "-d", "-t", "60", f"--pid={pid}")[-5000:], flush=True)
            time.sleep(30)
            c = kabuk("uiautomator dump /sdcard/b.xml >/dev/null 2>&1; cat /sdcard/b.xml", sessiz=True)
            print("30 sn sonra:", "açık" if "Bugün" in c or "Today" in c else "hâlâ takılı", flush=True)
            if takildi >= 3:
                break
    print("Takılan:", takildi)


if __name__ == "__main__":
    calistir([("Açılış", dene)])
