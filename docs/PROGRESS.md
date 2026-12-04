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
- **Durum:** Kod ve testler hazır; Termux üzerinden push edilip CI ile doğrulanması bekleniyor.
- **Tamamlananlar:**
  - **Hadis ve Kaynak Veri Katmanı (`pack_models.dart`, `pack_reader.dart`):** `docs/PACK_SPEC.md` şemasına uyumlu `HadithCollectionRecord`, `HadithRecord`, `AyahLinkRecord`, `ReferenceCategory`, `ReferenceEntryRecord`, `ReferenceTermTarget` modelleri ve salt-okunur `PackReader` sorguları (`getHadithsBySura`, `getHadithsByAyah`, `getReferenceEntries`, `getReferenceTermTargets`, FTS5 aramaları) eklendi. Sıhhat derecesi (`grade`) yalnızca pakette varsa gösterilir.
  - **Ayet Ekranında İlişkili Hadisler (`HadithAyahCard`, `ReaderState`, `VerseStreamView`):** Yüklü `hadith` paketi varsa aktif sure için ayetle ilişkili hadisler tek sorguda yüklenir ve ilgili ayetin altında açılır/kapanır kart olarak gösterilir.
  - **Meal / Tefsir İçi Kavram ve Şahsiyet Önizlemesi (`ReferenceTermMatcher`, `RichMarkupText`, `TafsirAccordionCard`, `showReferenceEntrySheet`):** Yüklü `reference` paketi varsa meal ve tefsir metinlerinde geçen kavram/şahsiyet adları metni değiştirmeden tıklanabilir olur; dokununca Markdown içerik, kaynak ve ilgili ayet bağlantıları açılır.
  - **İslami Kaynaklar Ekranı (`ReferenceState`, `ReferenceScreen`, `/reference`):** Kategori (`Kavram`, `Şahsiyet`, `Kıssa`, `Yer`, `Kronoloji`), koleksiyon ve anlık filtreleme ile göz atma eklendi. `TodayScreen` ve `MeScreen` üzerindeki erişim kartları yalnızca ilgili paket yüklüyse görünür.
  - **Arama Entegrasyonu (`SearchEngine`, `SearchState`, `SearchScreen`):** `Isolate.run` içinde `hadiths_fts` ve `entries_fts` araması, yalnızca paket yüklüyse görünen `Hadis`/`Kaynak` filtre çipleri ve sonuçtan doğrudan detay önizlemesi eklendi.
  - **Testler (`test/hadith_and_reference_test.dart`):** Paket yokken hiçbir hadis/kaynak öğesinin görünmediği, sentetik `hadith`/`reference` paketleriyle FTS5 araması, sıhhat derecesi kuralı, ayet hadis kartı ve `ReferenceScreen` davranışı doğrulandı.
