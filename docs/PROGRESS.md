# İlerleme Kaydı

## ADIM 0 — İskelet, CI/CD ve imza altyapısı
- **Durum:** Kod ve yapılandırma dosyaları hazır (`applicationId: com.coderming.minevraquran`, paket adı: `minevraquran`); Android Gradle wrapper + `pubspec.lock` üretimi ve ilk CI koşusu bekleniyor.
- **Tamamlananlar:**
  - 1.7 klasör yapısı ve `lib/core/app_info.dart` sabitleri (`com.coderming.minevraquran`) tanımlandı.
  - `pubspec.yaml` (`name: minevraquran`) ve sıkı `analysis_options.yaml` yapılandırıldı.
  - "Merhaba" başlangıç ekranı (`lib/main.dart`) ve widget testi (`test/widget_test.dart`) eklendi.
  - Android tarafında yalnızca `INTERNET` izni, `user.db` odaklı `data_extraction_rules.xml` + `backup_rules.xml`, R8/shrink ve sessiz debug fallback'i engelleyen `build.gradle.kts` imzalama kontrolü kuruldu.
  - `.github/workflows/ci.yml` ve `.github/workflows/release.yml` oluşturuldu.
  - `.gitignore`, `docs/UPDATE_POLICY.md`, `docs/ARCHITECTURE.md` ve `docs/PROGRESS.md` yazıldı.
- **Doğrulama durumu:** İlk commit sonrası CI ile doğrulanacak.
