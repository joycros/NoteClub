# Durum

İşin nerede kaldığını buradan izle. Sıradaki oturum yalnız bu dosyayı okuyup devam edebilmeli.

## Şu an
- **Sürüm:** v0.0.1 hazırlanıyor. Henüz yayımlanmış sürüm yok.
- **Sıradaki adım:** v0.0.1'i GitHub Actions'ta derle, emülatörde dene, yayımla.

## Tarif
- Geçerli tarif: kullanıcının 24 Aralık 00:57 tarihli yeni "Noteclub is tarifi.md" dosyası (sohbete eklediği "Noteclub degisiklikler.zip"; proje klasöründe `/mnt/project-files/noteclub/`). İlk paketteki eski tarifin yerine geçer. İlk paketin resimleri hâlâ geçerli, çelişirse yeni tarif kazanır. Tarif ve tasarım resimleri depoya konmaz.
- Yeni tarifle değişenler: aç kapa tuşları beyaz/siyah (yeşil değil), simge değiştirme yok, geliştirici adı "Zencros Labs", Ayarlar/Lisanslar/Kilit için yeni resimler, v0.0.9 kilit ayrıntıları (tek sayfa ve klasör kilidi dahil).

## Kullanıcının sonradan istedikleri
- [ ] v0.0.2: çalışma alanını yeniden adlandırma, simgesini değiştirme, silme (24 Aralık). Silmeden önce içinde kaç sayfa olduğu söylenip onay istenir, son kalan alan silinemez.
- [ ] İki ayrı çöp kutusu (24 Aralık):
  - v0.0.2: silinen çalışma alanları kendi çöp kutusuna gider; bu kutu çalışma alanları menüsünde durur. Geri getirince alan; sayfaları, klasörleri ve kendi çöpüyle bütün döner.
  - v0.0.3: her çalışma alanının kendi çöp kutusu olur, yalnız o alandan silinen not ve klasörleri gösterir (sol menüdeki Çöp kutusu).
- Kullanıcı bazı önemli kararları verme yetkisini bana bıraktı (24 Aralık). Kararlar aşağıda nedenleriyle yazılır.

## Sürümler
| Sürüm | Durum |
|---|---|
| v0.0.1 – v1.0.0 | başlanmadı ya da sürüyor |

## Önemli kararlar
- **Flutter 3.41.9:** `appflowy_editor` 6.2.0 daha yeni Flutter ile derlenmiyor (3.44 ve sonrası). Paketi değiştirmemek için Flutter sabitlendi.
- **`image` 4.11.0'ın altında:** 4.11.0 bu bağımlılık takımıyla derlenmiyor.
- **Kayıt:** SQLite (`sqflite`). Geçişler `lib/veri/veritabani.dart` içinde numaralı adımlar; eski adım değiştirilmez, yenisi eklenir.
- **AppFlowy lisansı:** MPL-2.0 seçeneği, paket değiştirilmeden kullanılıyor.
- **Sürüm çıkarma:** Çalışma ortamı git etiketi gönderemiyor, bu yüzden "Yayınla" iş akışı elle başlatılıyor ve etiketi kendisi oluşturuyor.

## Nasıl çalışılır
- Yerelde Android SDK yok. `flutter analyze` ve `flutter test` yerelde, APK ve emülatör denemesi GitHub Actions'ta.
- `test/ekran/` testleri ekran görüntüsü üretir: `flutter test --update-goldens test/ekran`, çıktılar `test/ekran/cikti/` (depoya girmez).

## Bilinen hatalar
Yok.

## Test edilemeyenler
Gerçek telefonda deneme yapılamıyor; emülatör kullanılıyor.
