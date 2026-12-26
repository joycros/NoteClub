/// Uygulamanın kimliği. Çatallarken değişecek her şey burada ve
/// `android/kimlik.properties` dosyasında durur; ikisinin uyuştuğunu
/// `test/kimlik_test.dart` denetler. Nasıl yapılacağı CATALLAMA.md'de.
library;

import 'ana/sekme.dart';

/// Ekranda, bildirimlerde ve paylaşılan dosyalarda görünen ad; çevrilmez.
/// Çevirilerin içindeki {uygulama} yerine de bu yazılır.
const uygulamaAdi = 'NoteClub';

/// pubspec.yaml'daki sürümle aynı olmalı.
const uygulamaSurumu = '1.0.6';

const gelistirici = 'Zencros';

/// Hakkında sayfasında düz yazı olarak görünür. Boşsa satırı görünmez.
const webSitesi = 'zencros.com/noteclub';

/// Hakkında sayfasının altındaki "© yıl geliştirici".
const telifYili = 2026;

/// Uygulama açılınca görünen sekme.
const acilisSekmesi = Sekme.ana;
