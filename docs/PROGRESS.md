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
- **Durum:** Kod ve testler hazır; Termux üzerinden push edilip CI ile doğrulanması bekleniyor.
- **Tamamlananlar:**
  - **Artımlı Migration (`002_study_workspace.sql`):** Mevcut `v1` verilerini koruyarak `notes` tablosuna tefsir bağlantısı (`source_pack_id`, `tafsir_block_id`), aralık bazlı `passage_highlights` ve `favorites` tabloları eklendi (`PRAGMA user_version = 2`).
  - **Markdown Notlar (`NoteEditorSheet`, `SimpleMarkdownView`):** Ayet veya tefsir bölümüne bağlı Markdown notları, canlı Düzenle/Önizle geçişiyle `user.db`'ye kaydedilir.
  - **Esnek Etiketler ve Koleksiyonlar (`AyahTagPickerSheet`, `StudyRepository`):** Klasör zorunluluğu olmadan çoklu `#etiket`, etikete göre filtreleme ve isteğe bağlı ayet koleksiyonları eklendi.
  - **Metin Vurgulama (`HighlightPickerSheet`, `HighlightPalette`):** Tema uyumlu renklerle hem ayet hem de meal/tefsir pasaj vurguları eklendi.
  - **İsimlendirilebilir Yer İmleri ve Favoriler:** Çoklu adlandırılmış yer imi ve favori yönetimi eklendi.
  - **Alıntı ve Görsel Kart Paylaşımı (`QuoteCardSheet`):** Temiz metin kopyalama/paylaşım ve seçilebilir temalı `RepaintBoundary` → PNG görsel kart paylaşımı eklendi.
  - **Dışa Aktarma:** Tüm notlar, vurgular, etiketli ayetler, yer imleri, favoriler ve koleksiyonlar yeniden okunabilir JSON veya Markdown olarak dışa aktarılır.
  - **İstatistikler, Seri (Streak) ve Grafik (`MeScreen`, `ReadingStatsBarChart`):** Günlük/7 günlük/30 günlük okunan ayet, sayfa/cüz özeti, seri (streak) ve özel çizim (`CustomPainter`) 7 günlük çubuk grafik eklendi.
  - **Testler (`test/study_workspace_test.dart`, `test/user_db_migration_test.dart`):** Kapanıp açılmada not/etiket/vurgu kalıcılığı, JSON/Markdown dışa aktarma doğruluğu, seri/istatistik hesabı ve `MeScreen` widget testleri eklendi.
