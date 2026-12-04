# Gizlilik ve Bağımlılık Denetimi

## 1. Android İzin Denetimi (`android/app/src/main/AndroidManifest.xml`)
- **İstenen tek izin:** `android.permission.INTERNET` (yalnızca kullanıcı eylemiyle katalog yenileme, içerik paketi indirme ve isteğe bağlı manuel sürüm denetimi için).
- Konum, kamera, mikrofon, rehber, depolama erişimi, bildirim veya arka plan servis izni **yoktur**.

## 2. Bağımlılık Denetimi (`pubspec.yaml`)
Doğrudan bağımlılıkların tamamı incelenmiştir:
- `flutter_riverpod`, `go_router`, `intl`, `flutter_localizations`: yerel durum, yönlendirme ve yerelleştirme.
- `sqlite3`, `sqlite3_flutter_libs`, `path`, `path_provider`: yerel SQLite veritabanı (`user.db` ve çevrimdışı içerik paketleri).
- `dio`: yalnızca kullanıcı eylemiyle çağrılan HTTP istemcisi (Range destekli paket indirme, katalog ve isteğe bağlı güncelleme kontrolü).
- `crypto`: yerel SHA-256 doğrulama.
- `file_picker`, `share_plus`: yerel dosya içe aktarma (BYOD / yedek geri yükleme) ve dışa aktarma/paylaşım.
- `wakelock_plus`: okuma sırasında ekranı açık tutma tercihi.
- **Analitik, crash raporlama, reklam, telemetri veya üçüncü taraf izleme SDK'sı yoktur.**

## 3. Ağ Erişimi Envanteri
Uygulama ilk açılışta veya arka planda kendiliğinden ağ isteği yapmaz. Ağ çağrısı yalnızca şu açık kullanıcı eylemleriyle gerçekleşir:
1. Kütüphane ekranında `Kataloğu yenile` veya paket indirme.
2. İlk Kurulum (Onboarding) ekranında kullanıcının seçtiği başlangıç paketlerini indirmesi.
3. Ayarlar ekranında varsayılan olarak **kapalı** gelen `Uygulama güncelleme denetimi` açılıp kullanıcı `Güncellemeleri denetle` butonuna bastığında GitHub Releases `latest` API sorgusu.

## 4. Kullanıcı Verisi Sahipliği
- Tüm ayarlar, notlar, etiketler, vurgular, yer imleri, koleksiyonlar, okuma ilerlemesi ve ezber kayıtları yalnızca cihazdaki `user.db` içinde saklanır (`SharedPreferences` kullanılmaz).
- Kullanıcı dilediğinde tüm verisini tek JSON dosyasında yedekleyip başka bir cihaza veya temiz kuruluma geri yükleyebilir.
