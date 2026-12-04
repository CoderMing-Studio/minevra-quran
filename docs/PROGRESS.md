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
- **Durum:** Kod ve testler hazır; Termux üzerinden push edilip CI ile doğrulanması bekleniyor.
- **Tamamlananlar:**
  - **Paralel kaynak gösterimi ve sürükle-bırak sıralama (`SourceManagerSheet` + `PackRegistry.updateSortOrders`):** Birden fazla meal ve tefsir aynı ayetin altında kullanıcı sırasına göre gösterilir; sıralama `user.db`'de kalıcı saklanır ve varsayılan meal seçilebilir.
  - **Akordeon tefsir kartları ve tam ekran okuyucu (`TafsirAccordionCard` + `TafsirFullReaderScreen`):** Kısa mealler açık, tefsirler aralık etiketiyle (`2:1–5 için açıklama`) akordeon kart olarak sunulur; hacimli tefsirler tam ekran ekranda paragraf bazlı `ListView.builder` ile tembel kaydırılır ve tek dokunuşla ilgili ayete dönülür.
  - **Karşılaştırma modu (`AyahCompareSheet`):** Seçili ayet için kurulu tüm mealler mütercim, sürüm ve lisans bilgileriyle alt alta gösterilir.
  - **Dipnot ve çapraz referans önizleme (`InlineMarkupParser` + `RichMarkupText`):** `{{fn:ID}}` ve `[[s:a]]` / `[[s:a-b]]` işaretleri tıklanabilir hap rozetlere dönüşür; sayfadan ayrılmadan alt panelde önizlenir ve çapraz referanstan tek dokunuşla ilgili ayete gidilebilir.
  - **Sure bilgi kartı (`SuraInfoSheet`):** Mekkî/Medenî, ayet sayısı, nüzul sırası ve paket sağlıyorsa ana temalar / sebeb-i nüzul / özet bilgileri dinamik okunur.
  - **Testler (`test/multi_source_and_tafsir_test.dart`):** 3 meal + 2 hacimli tefsir paralel gösterimi, aralık eşleştirme (`start_ayah–end_ayah`), sürükle-bırak sıralama kalıcılığı, karşılaştırma modu, dipnot/çapraz referans ayrıştırma ve önizleme testleri eklendi.
