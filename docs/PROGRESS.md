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
- **Durum:** Kod ve testler hazır; Termux üzerinden push edilip CI ile doğrulanması bekleniyor.
- **Tamamlananlar:**
  - **Ayet akışı modu (`VerseStreamView`):** `CustomScrollView` + `SliverList.builder` + `RepaintBoundary` ile tembel yüklemeli sure listesi, sure başlığı, besmele (`meta['bismillah']` veya paketten dinamik), secde rozeti, ayet numaraları ve çoklu meal gösterimi eklendi.
  - **Mushaf modu (`MushafPageView`):** `ayahs.page` tabanlı sayfa sayfa RTL `PageView.builder` ve konum korumalı Ayet akışı ↔ Mushaf geçişi eklendi. *(Not: Birebir 15 satırlık Medine mushaf dizilimi bu sürüm kapsamı dışındadır.)*
  - **Arapça görünüm seçenekleri (`ArabicDisplayFormatter`):** Amiri Quran / Noto Naskh hat seçimi, paketin sunduğu imla sütunlarını (`PRAGMA table_info(ayahs)`) dinamik keşif, hareke ve durak/vakıf işaretlerini yalnızca görünüm katmanında aç/kapa desteği eklendi.
  - **Hızlı navigasyon (`QuickJumpSheet`):** Sure (Mushaf / nüzul sırası + arama), ayet (`2:255` veya ayet no), cüz, hizb ve sayfa atlaması eklendi.
  - **Odak (Zen) modu & Keep Screen On:** Zen modunda üst ve alt çubuk gizlenir; `wakelock_plus` servisi (`KeepScreenOnService`) Ayarlar ve Okuma Ayarları ile senkronize çalışır.
  - **Okuma takibi (`ReadingRepository`):** Kaldığın yeri otomatik kaydetme, birden fazla eşzamanlı hatim/okuma şeridi (`tracks`), günlük okuma hedefi (`stats_daily` + `settings`) ve yer imleri (`bookmarks`) bağlandı.
  - **Yüzen eylem çubuğu:** Ayete dokununca Kopyala, Paylaş (`share_plus`), Yer imi, Not (`AyahNoteActionHandler`) ve Etiket (`AyahTagActionHandler`) eylemleri açılır.
  - **Bugün ekranı (`TodayScreen` + `DailyAyahService`):** Selam satırı, tarihe göre deterministik günün ayeti kartı (`daily_picks` öncelikli), devam kartı, hatim şeridi ve son notlar önizlemesi eklendi.
  - **Testler (`test/reader_and_today_test.dart`):** 286 ayetlik uzun sentetik sure kaydırma testi, kapanıp açılmada konum kalıcılığı, mod geçişinde konum koruması, çoklu hatim şeridi, deterministik günün ayeti, hareke/durak filtresi ve Zen modu testleri eklendi.
