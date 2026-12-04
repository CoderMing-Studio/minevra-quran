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
- **Durum:** Kod ve testler hazır; Termux üzerinden push edilip CI ile doğrulanması bekleniyor.
- **Tamamlananlar:**
  - **`words` Paketi ve Satır Altı Katman (`PackReader`, `VerseStreamView`):** `words` paketi kuruluysa ayet altında kelime kelime anlam çipleri ve açılıp kapanabilen latinize okunuş (transkripsiyon) katmanı gösterilir; paket yoksa özellik tamamen gizlenir.
  - **Kelime Analiz Paneli (`WordAnalysisSheet`):** Kelimeye dokununca kök, tür, lemma, bağlama göre anlam, fiil çekimi, zamir/ek, sarf-nahiv ve irab alanları yalnızca pakette doluysa gösterilir (boş kutu yok).
  - **Kök (Cezir) Geçişleri (`RootOccurrencesSheet`):** Köke dokununca Kur'an genelindeki tüm geçişler türev/lemma bazında gruplanarak listelenir ve tek dokunuşla ilgili ayete gidilir.
  - **Tecvid Renklendirme (`TajweedPalette`, `TajweedText`, `TajweedLegendSheet`):** `tajweed` paketi kuruluysa kural aralıklarına göre açık/koyu tema uyumlu renklendirme ve renk açıklaması paneli sunulur; paket yoksa seçenek gizlenir.
  - **Arama Entegrasyonu (`SearchEngine`, `SearchScreen`):** `words` paketi kuruluysa kök (cezir) ve kelime/anlam araması `Isolate.run` arama motoruna entegre edildi.
  - **Testler (`test/words_root_and_tajweed_test.dart`):** Kelime analizi (yalnızca dolu alanların gösterimi), kök geçişleri gruplaması, tecvid renklendirme ve kök araması testleri eklendi.
