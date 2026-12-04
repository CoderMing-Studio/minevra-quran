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
- **Durum:** Kod ve testler hazır; Termux üzerinden push edilip CI ile doğrulanması bekleniyor.
- **Tamamlananlar:**
  - **FTS5 Tam Metin Arama Motoru (`SearchEngine`):** `Isolate.run` içinde çalışarak Arapça (`ayahs_fts`), meal (`verses_fts`) ve tefsir (`blocks_fts`) paketlerinde `TextNormalizer` kurallarıyla (hareke/hemze ve Türkçe İ/ı/â duyarsız) sayfalanmış arama yapar.
  - **Kapsam Filtreleri ve Gruplama (`SearchScreen`, `SearchController`):** Kaynak türü (Kur'an / Meal / Tefsir), belirli sure, Mekkî/Medenî filtreleri ve Düz liste / Sureye göre / Kaynağa göre gruplama eklendi.
  - **Vurgulanmış Eşleşme Parçaları (`HighlightedSnippet`):** Normalize-duyarlı eşleşme vurgulaması ile gösterilen metni bozmadan eşleşen kelimeler vurgulanır.
  - **Doğrudan Ayet / Sure Gidişi (`SearchEngine.resolveDirectJumps`):** `"2:255"`, `"2 255"`, sure numarası ve sure adı eşleşmelerinde anlık geçiş kartı çıkar.
  - **Son Aramalar ve Kayıtlı Aramalar (`SearchRepository`):** `user.db` içindeki `recent_searches` ve `saved_searches` tabloları tam bağlandı.
  - **Konu Fihristi (`TopicsIndexView`, `PackReader`):** Kurulu `topics` paketlerinde `parent_id` hiyerarşisi, ekmek kırıntısı (breadcrumb) gezinmesi, konu FTS5 araması ve ilgili ayet aralıklarına tek dokunuşla geçiş eklendi.
  - **Testler (`test/search_and_topics_test.dart`):** Normalizasyon uyumu, kapsam filtreleri, sayfalama, 1.000+ ayetlik sentetik pakette `Isolate.run` hız testi, son/kayıtlı aramalar, hiyerarşik konu fihristi ve `SearchScreen` widget testi eklendi.
