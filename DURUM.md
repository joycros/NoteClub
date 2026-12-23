# Durum

İşin nerede kaldığını buradan izle. Sıradaki oturum yalnız bu dosyayı okuyup devam edebilmeli.

## Şu an
- **v0.0.1:** kodu `main` dalında. Emülatörde deneniyor, sonra "Yayınla" ile çıkacak.
- **v0.0.2:** kodu `surum-0.0.2` dalında, testleri geçti. v0.0.1'den sonra `main`e alınıp çıkacak.
- **v0.0.3:** `surum-0.0.3` dalında, testleri geçti. Emülatör denemesi sırada.
- **Sıradaki adım:** `gh api` ile son "Dene" çalışmalarına bak, düzelt, sürümleri sırayla çıkar, v0.0.4'e geç.

## Tarif
- Geçerli tarif: kullanıcının 24 Aralık 01:05 tarihli "Noteclub is tarifi.md" dosyası, "Noteclub degisiklikler v2.zip" içinde (proje klasöründe `/mnt/project-files/noteclub/`). Öncekilerin yerine geçer. İlk paketin ("Noteclub Duet paketi v4.zip") resimleri ve örnek sayfaları hâlâ geçerli; çelişirse tarif kazanır. Tarif ve resimler depoya konmaz.
- "Noteclub simgeler tasarimi" resmindeki alt menüde eski kitap simgesi kalmış; doğrusu klasör.

## Kullanıcının sonradan istedikleri
- [x] v0.0.2: çalışma alanını yeniden adlandırma, simge ve renk değiştirme, silme. Silmeden önce sayfa sayısı söylenir, son alan silinemez.
- [x] İki ayrı çöp kutusu: silinen alanlar çalışma alanları menüsünde (v0.0.2), her alanın kendi sayfa ve klasör çöpü sol menüde (v0.0.3).
- [x] v0.0.3: klasör rengi seçme (8 renk). Kural tek yerde: `Depo.yeniKlasorRengi`.
  - En üstteki yeni klasör: renkler alan içinde sırayla gelir. Alt klasör üstünün rengini alır.
  - Elle seçilen renk kalır; seçilmeyen üstüyle birlikte değişir, taşınınca yeni üstüne uyar, en üste çıkınca rengini korur.
  - Basılı tut, Diğer: "Klasörü düzenle" ve alt klasörde "Üst klasörün rengini kullan".
- [ ] v0.0.9: Ayarlar, Görünüm grubuna "Klasör renkleri" satırı ve sayfası. Yeni klasör: Sırayla (varsayılan), Rastgele, Hep aynı renk. Alt klasör: Üst klasörün rengi (varsayılan) ya da Kendi rengi. Yalnız sonradan açılan klasörleri etkiler.
- [ ] Her özellikte olumsuz ve hata durumları önceden düşünülür, yazılır, denenir (aşağıda "Hata durumları").
- [ ] v0.0.9'dan sonra yüzlerce kurgusal senaryo: çoğu kısa ve otomatik, uzunları emülatörde adım adım. Liste `SENARYOLAR.md`. Otomatikler her sürümde eklenir ve her yayından önce hepsi çalışır.
- Kullanıcı bazı önemli kararları verme yetkisini bana bıraktı (24 Aralık).

## Sürümler
| Sürüm | Durum |
|---|---|
| v0.0.1 | yazıldı, emülatörde |
| v0.0.2 | yazıldı, sırada |
| v0.0.3 | yazıldı, sırada |
| v0.0.4 – v1.0.0 | başlanmadı |

## Hata durumları
| Durum | Ne olur | Test |
|---|---|---|
| Telefon doluyken yazmak | Yazı bellekte durur, "Kaydedilemedi" denir, 4 saniyede bir yeniden denenir, kaydedilmeden çıkılırken sorulur | `not_test` |
| Kayıt dosyası açılamaz | Hiçbir şey silinmez, "Yeniden dene" ekranı gelir | elle |
| Yazarken uygulama kapanır | Son yarım saniyeye kadar yazılan durur; uygulama arkaya geçerken hemen kaydedilir | emülatör |
| Klasörü kendi içine taşımak | Listede görünmez, istense de yapılmaz | `kitaplik_test` |
| Çöpten dönen öğenin eski yeri de çöpte | Aynı alanda kitaplığın en üstüne döner | `kitaplik_test` |
| Kalıcı silinen klasörün içinden önceden ayrıca silinmiş sayfa | Çöpte kalır | `kitaplik_test` |
| Açık alan ya da açık klasör silinir | Başka alana ya da kitaplığa geçilir | `alan_test`, `kitaplik_test` |
| Aynı, çok uzun, emojili ad; boş ad | İlk üçü olur, boş ad kaydedilmez | `kitaplik_test` |
| Çift dokunuş | Tek klasör, tek kopya, tek not | `kitaplik_test` |
| 300 klasör, 30 kat, 4000 sayfa | Liste ve arama hızlı kalır | `kitaplik_test` |
| Eski sürümden geçiş | Her veri adımı ayrı denenir; yayından önce eski APK'nın üstüne kurulur | `gecis_test`, "Yayınla" |

## Önemli kararlar
- **Flutter 3.41.9:** `appflowy_editor` 6.2.0 daha yeni Flutter ile (3.44 ve sonrası) derlenmiyor.
- **`image` 4.11.0'ın altında:** 4.11.0 bu bağımlılık takımıyla derlenmiyor.
- **Kayıt:** SQLite (`sqflite`). Geçişler `lib/veri/veritabani.dart` içinde numaralı adımlar; eski adım değiştirilmez, yenisi eklenir.
- **AppFlowy lisansı:** MPL-2.0 seçeneği, paket değiştirilmeden kullanılıyor.
- **Sürüm çıkarma:** Çalışma ortamı git etiketi gönderemiyor; "Yayınla" elle başlatılır, etiketi kendisi oluşturur.
- **İlk alanın adı:** "Kişisel", kullanıcı değiştirebilir.
- **Süzgeçler:** Tümü dışındakiler alt klasörlerin sayfalarını da gösterir.
- **Arama:** yalnız açık çalışma alanında.
- **Görevler:** bütün çalışma alanlarında ortak (v0.0.6).
- **Telefon yalnız dikey, tablet iki yön:** sınır 600 dp.

## Tasarımı bende olan ekranlar
Nereye eklensin ve nereye taşınsın, alan düzenleme, silinen alanlar, yeni klasör, Kutular görünümü, çöp kutusu, arama.

## Nasıl çalışılır
- Yerelde Android SDK yok. `flutter analyze` ve `flutter test` yerelde, APK ve emülatör GitHub Actions'ta.
- "Dene": `araclar/dene_*.py` dosyasını emülatörde çalıştırır, ekranları iş kaydına `@@EKRAN` satırlarıyla yazar.
- "Yayınla": imzalı APK, imza denetimi, önceki sürümün üstüne kurma denemesi, sonra ön sürüm olarak Releases.
- `test/ekran/`: ekran görüntüsü üretir, `flutter test --update-goldens test/ekran`, çıktı `test/ekran/cikti/` (depoya girmez).

## Bilinen hatalar
Yok.

## Test edilemeyenler
Gerçek telefonda deneme yapılamıyor; emülatör kullanılıyor.
