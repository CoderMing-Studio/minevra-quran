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
- **Durum:** Kod ve testler hazır; Termux üzerinden push edilip CI ile doğrulanması bekleniyor.
- **Tamamlananlar:**
  - **Artımlı Migration (`003_memorization.sql`):** Mevcut `v1`/`v2` kullanıcı verilerini koruyarak `memorization` tablosuna Leitner kutu (`box`), hedef/tamamlanan tekrar (`target_repetitions`, `completed_repetitions`) sütunları ve günlük takip için `memorization_daily` tablosu eklendi (`PRAGMA user_version = 3`).
  - **Leitner Aralıklı Tekrar Motoru (`MemorizationRepository`, `LeitnerScheduler`):** 5 kutulu (1, 3, 7, 14, 30 gün) deterministik tekrar zamanlaması, `Tekrar / Zor / İyi / Kolay` değerlendirmeleri, ayet aralığı ekleme, sessiz tekrar sayacı, ezberlendi işaretleme ve günlük ezber hedefi (`settings` tablosu) eklendi.
  - **Sessiz Ayet ve Kelime Kelime Ezber (`MemorizationMasker`, `MemorizeState`, `MemorizeScreen`):** Arapça metni değiştirmeden `Görünür / Kısmi / İlk Kelime / Gizli` maskeleme, dokununca ipucu açma, meal ipucu, yüklü `words` paketi varsa `Arapça ↔ Anlam` kelime kelime ezber modu, Ezberlenecekler kuyruğu ve Ezberlenenler kutu özeti eklendi.
  - **Uygulama Entegrasyonu:** `/memorize` rotası (`app_router.dart`), Bugün ekranında günlük ezber hedefi/ilerleme kartı (`TodayScreen`), Ben ekranında hızlı erişim kartı (`MeScreen`) ve TR/EN/AR 48 yeni ARB anahtarı (toplam 294 anahtar) eklendi.
  - **Testler (`test/memorization_test.dart`, `test/user_db_migration_test.dart`):** Leitner zamanlama kuralları, metin maskeleme, kapanıp açılmada DB kalıcılığı, ayet + kelime kelime widget akışı, Bugün kartı ve `v1 → v3` migration + bozuk `v4` geri alma testleri eklendi.
