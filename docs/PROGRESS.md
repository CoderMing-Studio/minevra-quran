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
- **Durum:** Tamamlandı ve CI yeşil doğrulandı (`UserBackupService` JSON/GZip birleştirme/değiştirme, `AppUpdateChecker`, `AboutScreen`, adaptive icon & açılış ekranı, `docs/PERFORMANCE.md`, `docs/PRIVACY.md` ve dayanıklılık testleri).

## ADIM 13 — Yayın ve Termux ile GitHub'a yükleme
- **Durum:** Tamamlandı (`docs/RELEASE.md` oluşturuldu; Termux üzerinden keystore üretimi, GitHub Secrets kurulumu ve ilk `v1.0.0` etiketinin itilmesi kullanıcı tarafından gerçekleştirilecek).
- **Tamamlananlar:**
  - `docs/RELEASE.md`: Termux kurulumu (`git`, `openjdk-17`, `gh`), `gh auth login`, tek seferlik release keystore oluşturma ve yedekleme uyarısı, 4 GitHub Secret (`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`) kurulumu, `.gitignore` doğrulaması, `CoderMing-Studio/minevra-quran` ve `CoderMing-Studio/minevra-quran-data` yayın akışları (`v*` ve `data-v*` etiketleri), sonraki güncelleme garantisi ve yayın öncesi kontrol listesi adım adım belgelendi.
