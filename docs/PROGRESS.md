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
- **Durum:** Tamamlandı ve CI yeşil doğrulandı (18/18 test yeşil).

## ADIM 5 — Okuma çekirdeği ve "Bugün" ekranı
- **Durum:** Tamamlandı ve CI yeşil doğrulandı (22/22 test yeşil).

## ADIM 6 — Çoklu meal ve tefsir motoru
- **Durum:** Tamamlandı ve CI yeşil doğrulandı (25/25 test yeşil).

## ADIM 7 — Arama ve konu fihristi
- **Durum:** Tamamlandı ve CI yeşil doğrulandı.

## ADIM 8 — Kelime kelime analiz, kök ve Arapça öğrenme
- **Durum:** Tamamlandı ve CI yeşil doğrulandı (32/32 test yeşil).

## ADIM 9 — Kişisel çalışma alanı
- **Durum:** Tamamlandı ve CI yeşil doğrulandı (`002_study_workspace.sql`, Markdown notlar, çoklu `#etiket`, koleksiyonlar, ayet/pasaj vurguları, alıntı görsel kart paylaşımı, JSON/Markdown dışa aktarma, seri ve 7 günlük istatistik grafiği).

## ADIM 10 — Ezber ve tekrar (sessiz)
- **Durum:** Tamamlandı ve CI yeşil doğrulandı (`003_memorization.sql`, 5 kutulu Leitner zamanlayıcı, sessiz ayet/kelime ezber ekranı, günlük ezber hedefi ve Bugün kartı).

## ADIM 11 — Hadis ve İslami kaynaklar
- **Durum:** Tamamlandı ve CI yeşil doğrulandı (hadis/kaynak veri katmanı, ayet ilişkili hadis kartı, meal/tefsir içi kavram önizlemesi, `/reference` ekranı, FTS5 arama entegrasyonu).

## ADIM 12 — Yedekleme, güncelleme güvenliği, performans ve cila
- **Durum:** Kod, dokümantasyon ve testler hazır; Termux üzerinden push edilip CI ile doğrulanması bekleniyor.
- **Tamamlananlar:**
  - **Yedekle / Geri Yükle (`UserBackupService`, `SettingsScreen`):** Tüm `user.db` kullanıcı tabloları (notlar, etiketler, vurgular, pasaj vurguları, favoriler, yer imleri, koleksiyonlar, ilerleme, ezber, ayarlar) ve kurulu paket manifesti tek JSON/GZip dosyasında dışa aktarılır; `Birleştir (merge)` veya `Değiştir (replace)` modlarıyla geri yüklenir ve cihazda kurulu olmayan paketler için yeniden indirme önerisi sunulur.
  - **Güncelleme Dayanıklılığı:** `PackDownloadManager.cleanupStalePartialDownloads()` ile yarım kalmış `.part`/`.installing.sqlite` temizliği, `v1 → v3` şema yükseltme ve uyumsuz paket şema sürümü (`UnsupportedPackSchemaException`, dosya silinmeden) testleri eklendi.
  - **İsteğe Bağlı Güncelleme Denetimi (`AppUpdateChecker`):** Varsayılan olarak kapalı (`updateCheckEnabled = false`); yalnızca kullanıcı açıkça etkinleştirip butona bastığında GitHub Releases `latest` sürümünü kontrol eder ve APK bağlantısını sunar.
  - **Hakkında → Kaynaklar ve Lisanslar (`AboutScreen`, `/about`):** Uygulama sürümü, gizlilik özeti, kurulu tüm paketlerin lisans/kaynak bilgileri ve açık kaynak lisans sayfası eklendi.
  - **Uygulama İkonu ve Tema Uyumlu Açılış Ekranı:** Android adaptive icon (`ic_launcher_background.xml`, `ic_launcher_foreground.xml`, `mipmap-anydpi-v26/ic_launcher.xml`) ve açık/koyu tema uyumlu `launch_background.xml` oluşturuldu.
  - **Performans & Gizlilik Denetimleri:** `docs/PERFORMANCE.md` ve `docs/PRIVACY.md` yazıldı.
  - **Testler (`test/backup_and_resilience_test.dart`):** Tam yedekleme + temiz kurulum geri yükleme (`replace` & `merge`), eksik paket manifest önerisi, şema uyumsuzluğu dayanıklılığı, yarım kalmış indirme temizliği, `AppUpdateChecker` ve `AboutScreen`/`SettingsScreen` widget testleri eklendi.
