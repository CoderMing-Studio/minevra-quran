# Güncelleme Güvenliği ve Veri Koruma Politikası

Bu belge, uygulama sürümleri güncellenirken kullanıcı verisinin **hiçbir koşulda silinmemesi** için uyulması zorunlu kuralları tanımlar.

## 1. Uygulama Kimliği (`applicationId`)
- `android/app/build.gradle.kts` ve `lib/core/app_info.dart` içindeki `applicationId` (`com.coderming.minevraquran`), ilk imzalı sürümden sonra **asla değiştirilmez**.
- Kimlik değişimi Android tarafından farklı bir uygulama olarak algılanır; kullanıcı güncelleme yapamaz ve mevcut veriye erişemez.

## 2. İmzalama ve Keystore Güvenliği
- Tüm dağıtım APK'ları **her zaman aynı sabit release keystore** ile imzalanır.
- Debug imzalı APK hiçbir zaman son kullanıcıya dağıtılmaz.
- `android/app/build.gradle.kts`, `android/key.properties` bulunmadığında release derlemesini hata vererek durdurur; sessizce debug imzasına düşmez.
- Keystore dosyası (`*.jks`, `*.keystore`) ve `android/key.properties` Git deposuna **asla** commit edilmez.
- CI ortamında imzalama yalnızca GitHub Secrets üzerinden yapılır:
  - `KEYSTORE_BASE64`
  - `KEYSTORE_PASSWORD`
  - `KEY_ALIAS`
  - `KEY_PASSWORD`

### Keystore Yedekleme Uyarısı (KRİTİK)
Keystore kaybedilirse mevcut kurulumların üzerine güncelleme yapılamaz.
1. Keystore oluşturulduktan hemen sonra en az iki bağımsız çevrimdışı ortamda (şifreli USB/harici disk + güvenli parola yöneticisi) yedeklenmelidir.
2. Parolalar ve `keyAlias` bilgisi keystore yedeğinden ayrı, güvenli bir parola yöneticisinde saklanmalıdır.
3. GitHub Secrets yalnızca dağıtım içindir; tek yedek olarak kabul edilmez.

## 3. Sürüm Numaralandırma (`versionCode` ve `versionName`)
- `versionCode` her sürümde kesin olarak artmalıdır.
- CI release akışı `versionCode` değerini `github.run_number + 1000` (ofset: `AppInfo.versionCodeOffset`) olarak üretir. Ofset hiçbir zaman düşürülmez.
- `versionName` Git etiketinden türetilir (`v1.2.0` -> `1.2.0`).

## 4. Kullanıcı Veritabanı (`user.db`) ve Migration Kuralları
- Tüm kullanıcı verileri (notlar, etiketler, yer imleri, ilerleme) ve tüm uygulama ayarları tek kaynak olarak `user.db` içinde tutulur. `SharedPreferences` kullanılmaz.
- Şema sürümü `PRAGMA user_version` ile yönetilir.
- Yalnızca artımlı, numaralı SQL migration dosyaları (`001_init.sql`, `002_...sql`) kullanılır.
- `deleteDatabase` veya "şema uyumsuzsa veritabanını silip yeniden oluştur" mantığı **kesinlikle yasaktır**.
- Her migration çalışmadan önce `user.db` dosyasının yedeği alınır: `user.db.bak-<eskiSürüm>`.
- Migration sırasında hata oluşursa uygulama otomatik olarak `user.db.bak-<eskiSürüm>` yedeğine döner ve hatayı kullanıcıya açıkça bildirir.

## 5. İçerik Paketlerinin Ayrımı (`packs/`)
- İndirilen içerik paketleri kullanıcı verisinden ayrı olarak `packs/<id>/<sürüm>.sqlite` yapısında saklanır.
- Uygulama güncellemeleri `packs/` klasörüne dokunmaz ve mevcut paketleri silmez.
- Bir paketin `schema_version` değeri mevcut uygulama sürümü tarafından desteklenmiyorsa paket silinmez; kullanıcıya uygulamayı güncellemesi gerektiğini belirten bir uyarı gösterilir.
- Android yedekleme kuralları (`data_extraction_rules.xml` ve `backup_rules.xml`) yalnızca `user.db` dosyasını kapsar; `packs/` klasörü yedeklemenin dışında tutulur.
