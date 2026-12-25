# Bu uygulamadan yeni bir uygulama çıkarmak

NoteClub, başka uygulamalara temel olsun diye de hazırlandı. Bu sayfa kodu kopyalayıp yeni ad ve kimlikle çalışır hale getirmeyi anlatır.

## 1. Kopyala

GitHub'da boş bir depo aç, bu deponun dosyalarını içine koy. Bütün kaynak `main` dalında durur.

## 2. Adı ve kimliği değiştir

Depo klasöründe tek komut:

```
python3 araclar/catalla.py --ad "Defterim" --kimlik com.ornek.defterim --gelistirici "Örnek" --site "ornek.com/defterim" --surum 1.0.0
```

Komut şu yerleri değiştirir:

- **`lib/kimlik.dart`:** ad, sürüm, geliştirici, web sitesi, telif yılı ve açılışta görünen sekme.
- **`android/kimlik.properties`:** telefondaki ad, uygulama kimliği ve imzanın parmak izi.
- **`pubspec.yaml`:** sürüm.
- **Kotlin dosyaları:** paket adı ve klasörü.
- **`README.md` ve ilk sürüm notu.**

Sonunda eski addan kalan yerleri listeler. Ad çevirilerde geçmez; oralarda `{uygulama}` yazar ve yerine ad konur.

**Kimlik bir kez seçilir.** Telefon uygulamayı kimliğinden tanır. Yayımladıktan sonra değiştirirsen yeni bir uygulama sayılır ve eskisinin üstüne kurulmaz.

## 3. Görünüm

- **Simge:** `android/app/src/main/res/` altındaki `mipmap-*` ve `drawable*` klasörleri. Dosya adları aynı kalsın.
- **Renkler:** `lib/ortak/renkler.dart`. Koyu ve açık tema ile sekiz vurgu rengi burada.
- **Köşe, boşluk, yazı boyu:** `lib/ortak/tema.dart` ve `lib/ortak/duzen.dart`.
- **Yazı tipi:** `assets/fonts/` ve `pubspec.yaml`.
- **Diller:** her dil `lib/dil/metinler/` altında bir dosyadır. Dil çıkarmak için `lib/dil/dil.dart` içindeki satırını ve dosyasını sil.
- **Örnek notlar:** metinleri `assets/ornek/` altında.

## 4. İmza anahtarı

Her uygulama kendi anahtarıyla imzalanır. Anahtar ve şifreler depoya hiçbir zaman girmez. GitHub'da **Settings › Secrets and variables › Actions** bölümüne şu dört gizli değer eklenir:

- `NOTECLUB_KEYSTORE_BASE64`: anahtar dosyasının base64 hali
- `NOTECLUB_KEYSTORE_PASSWORD`: anahtar dosyasının şifresi
- `NOTECLUB_KEY_ALIAS`: anahtarın adı
- `NOTECLUB_KEY_PASSWORD`: anahtarın şifresi

Adları ortak kalsın; iş akışı bu adlarla arar. Anahtarı ve şifresini ayrıca güvenli bir yerde sakla. Kaybolursa uygulamanın üstüne güncelleme çıkarılamaz.

Dört değeri ekledikten sonra "İmza anahtarını dene" iş akışını başlat. Eksik ya da yanlış olanın yalnız adını söyler, hiçbir değeri kayda yazmaz.

İlk yayından sonra imzanın parmak izini `android/kimlik.properties` içindeki `imza=` satırına yaz (iş akışı onu kayda basar, gizli değildir). O günden sonra yanlış anahtarla imzalanan sürüm yayımlanmaz.

## 5. Dene ve yayımla

```
flutter pub get
flutter analyze
flutter test --exclude-tags ekran
```

- **Testler** iş akışı her gönderimde bunları çalıştırır.
- **Emülatörde dene** iş akışı elle başlatılır ve `araclar/dene_*.py` betiklerinden birini gerçek bir Android'de yürütür.
- **Yayınla** iş akışı elle, sürüm adıyla başlatılır (örnek: `v1.0.0`). APK'yı imzalar, emülatörde dener, hepsi geçerse Releases bölümüne koyar. Sürümün notu `surum_notlari/` altında hazır olmalı.

## 6. Bir bölümü çıkarmak

Her bölüm `lib/` altında kendi klasöründedir. Klasörü silince derleyici ona dokunan yerleri gösterir; aşağıda nerelere bakılacağı var.

| Bölüm | Klasör | Dokunduğu yerler | Yalnız onun kullandığı |
| --- | --- | --- | --- |
| Belge tarama | `lib/tara` | `ana/ekle_menusu`, `notlar/not_sayfasi` | CameraX, `KameraKanali.kt`, kamera izni |
| PDF açma | `lib/pdf` | `ana/ekle_menusu`, `tara/tarama`, `cizim/cizim_belgesi`, `cizim/cizim_boyaci` | `PdfKanali.kt` |
| Ses kaydı | `lib/ses` | `main`, `ana/kabuk`, `ana/ekle_menusu`, `kitaplik/sayfa_ac`, `yedek/geri_yukle` | `SesKanali.kt`, `SesKaydi.kt`, mikrofon izni |
| Resim sayfası | `lib/resim` | `ana/ekle_menusu`, `kitaplik/sayfa_kutusu`, `kitaplik/sayfa_ac` | |
| Görevler | `lib/gorevler` | `uygulama`, `ana/kabuk`, `ana/ekle_menusu`, `ana/bugun_bolumu`, `takvim` | `Hatirlatmalar.kt`, bildirim ve alarm izinleri |
| Takvim | `lib/takvim` | `ana/kabuk`, `gorevler/gun_sec` | |
| Kilit | `lib/kilit` | sayfa açan ve listeleyen yerlerin çoğu | `KilitKanali.kt`, parmak izi izni |
| Örnek notlar | `lib/ornek` | `main`, `ayarlar/ayarlar_sayfasi` | `assets/ornek` |
| Yedekleme | `lib/yedek` | `main`, `ayarlar/ayarlar_sayfasi` | `Yedek.kt`, `YedekKanali.kt` |
| Yazdırma | `lib/ortak/yazdir.dart` | not ve çizim menüleri, `cizim_paylas`, `not_paylas` | `YazdirKanali.kt` |
| Çizim | `lib/cizim` | `kitaplik`, `ornek`, `pdf`, `notlar/not_pdf` | en zoru; PDF ve tarama da buna dayanır |

Kolay sıra: tarama, PDF, ses, resim, takvim, görevler, kilit, çizim. Veritabanındaki tablolar durabilir; boş kalmaları zarar vermez.

## 7. Bilmen gerekenler

- **Yedekler taşınabilir.** Yedek dosyasının içindeki `"uygulama":"Noteclub"` işareti bilerek değişmez. Böylece bu uygulamanın yedeği çatalda da açılır. Ayrı kalsın istersen `Yedek.kt` içindeki işareti değiştir.
- **Dart paketinin adı `noteclub`.** Yalnız kodun içinde geçer, kullanıcı görmez. Değiştirmek gerekmez.
- **Uygulama internetsizdir.** Yayın sürümünde internet izni yoktur; ağ isteyen bir özellik eklenirse izin de eklenmeli ve Gizlilik sayfasının metni düzeltilmelidir (`lib/ayarlar/hakkinda.dart`).

## 8. Yanında taşınacak lisanslar

© Zencros, tüm hakları saklıdır. Kullanılan parçaların lisansları uygulamanın içinde **Ayarlar › NoteClub hakkında › Lisanslar** sayfasında durur ve çatalda da durmalıdır:

- **Inter ve Baloo 2 yazı tipleri:** SIL Open Font License 1.1
- **Flutter ve paketleri:** BSD, MIT, Apache 2.0
- **appflowy_editor:** MPL 2.0 ve AGPL ikili lisanslıdır; burada MPL 2.0 ile kullanılır. Bu paketin kendi dosyalarında değişiklik yaparsan o dosyaları paylaşman gerekir.
- **CameraX:** Apache 2.0

Yeni paket eklerken GPL ve AGPL lisanslılardan kaçın.
