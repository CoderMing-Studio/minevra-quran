# İlerleme Kaydı

## ADIM 0 — İskelet, CI/CD ve imza altyapısı
- **Durum:** Tamamlandı ve CI yeşil doğrulandı (`applicationId: com.coderming.minevraquran`, paket adı: `minevraquran`).

## ADIM 1 — Tasarım sistemi ve uygulama kabuğu
- **Durum:** Tamamlandı (`AppColors`, `AppTypography`, `AppMotion`, ortak bileşenler, 5 sekmeli `go_router` kabuğu, TR/EN/AR ARB + RTL, Ayarlar ekranı).

## ADIM 2 — Veri katmanı: user.db, paket formatı, normalizasyon
- **Durum:** Tamamlandı (`001_init.sql`, `UserDbMigrator`, `PACK_SPEC.md`, `NORMALIZATION.md`, `TextNormalizer`, `PackRegistry`/`PackReader` ve testler).

## ADIM 3 — Veri reposu ve paket üretim hattı (`minevra-quran-data`)
- **Durum:** Tamamlandı (`minevra-quran-data` üretim hattı, doğrulayıcılar, GitHub Actions iş akışları ve `test/quran_data_pipeline_test.dart`).

## ADIM 4 — Katalog, indirme yöneticisi, kütüphane ve ilk kurulum
- **Durum:** Kod ve testler hazır; Termux üzerinden push edilip CI ile doğrulanması bekleniyor.
- **Tamamlananlar:**
  - `CatalogClient` (varsayılan + özel katalog URL'leri, `user.db` tabanlı önbellek ve çevrimdışı geri dönüş) eklendi.
  - `PackDownloadManager` & `PackInstallerWorker` (HTTP `Range` ile devam, duraklat/sürdür/iptal, `Isolate.run` içinde SHA-256 + gzip açma + SQLite/meta/`text_sha256` doğrulama, atomik kurulum, bozuk indirme reddi, BYOD `.sqlite`/`.sqlite.gz` içe aktarma ve paket silme) yazıldı.
  - `SemVer` sürüm karşılaştırma ve "Güncelleme var" göstergesi eklendi.
  - Kütüphane ekranı (arama kutusu, sayaçlı tür/kurulu filtre çipleri, dil çipleri, indirme kontrolleri, Depolama paneli, Kaynak ekle/BYOD paneli) ve İlk Kurulum Sihirbazı (`OnboardingScreen`) eklendi.
  - `user.db` içindeki `installed_packs` ve `settings` (tema, dil, hareketi azalt, ilk kurulum, katalog önbelleği) uçtan uca bağlandı.
  - HTTP Range kesinti/devam, bozuk SHA-256 reddi, BYOD içe aktarma/silme, yeniden başlatma kalıcılığı ve ilk kurulum testleri eklendi.
