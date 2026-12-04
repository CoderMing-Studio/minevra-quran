# Performans Denetimi ve Optimizasyon Raporu

## 1. Uzun Sure (Bakara — 286 Ayet) ve Hacimli Tefsir Senaryosu
- **Tembel Liste Yükleme:** `VerseStreamView` (`CustomScrollView` + `SliverList.builder`) ve `TafsirFullReaderScreen` (`ListView.builder`) yalnızca görünür penceredeki ayet ve paragrafları oluşturur; 286 ayetlik Bakara suresi veya çok paragraflı tefsir blokları tek seferde ağaçlaştırılmaz.
- **Sure Bazlı Tek Sorgu Önbellekleme:** `ReaderController` sure değiştiğinde Arapça ayetler, seçili mealler, tefsir aralıkları, kelime analizi (`words`), tecvid aralıkları (`tajweed`) ve ilişkili hadisleri (`hadith_ayahs`) her ayet için ayrı SQLite sorgusu atmak yerine sure başına tek sorguda haritalara (`Map<int, ...>`) yükler.
- **Konum Korumalı Mushaf Geçişi:** `MushafPageView` RTL `PageView.builder` kullanır ve yalnızca aktif sayfa ile komşu sayfaları hazır tutar.

## 2. Yeniden Oluşturma (Rebuild) ve Boyama (Repaint) İzolasyonu
- **`RepaintBoundary` Yerleşimi:**
  - `TodayScreen` içindeki `_DailyAyahCard` (gradyan + Arapça + meal kartı).
  - `QuoteCardSheet` içindeki PNG paylaşım kartı.
  - `VerseStreamView` içindeki ayet kartları (kaydırma sırasında seçili ayet vurgusu veya kart etkileşimlerinde komşu ayetlerin yeniden boyanmasını sınırlar).
- **Seçici State İzleme (`ref.watch(...select(...))`):** `SearchScreen` içinde `suras`, `hasWordsPack`, `hasHadithPacks`, `hasReferencePacks` gibi alanlar `readerProvider.select(...)` ile dinlenir; okuyucudaki kaydırma veya yer imi güncellemeleri arama ekranını gereksiz yere yeniden çizmez.
- **Hareket ve Erişilebilirlik:** `AppMotion.effective(context, ...)` hem sistemin `MediaQuery.disableAnimations` ayarını hem uygulama içi `Hareketi azalt` tercihini uygular.

## 3. Arka Plan İzolasyonu (`Isolate.run`) ve Bellek Yönetimi
- **Tam Metin Arama (FTS5):** `SearchEngine.searchInIsolate` tüm SQLite FTS5 sorgularını (`ayahs_fts`, `verses_fts`, `blocks_fts`, `words_fts`, `hadiths_fts`, `entries_fts`) ayrı bir isolate'ta çalıştırır ve bağlantıları `finally` bloğunda kapatır.
- **Paket Kurulumu:** `PackInstallerWorker` SHA-256 doğrulama, gzip açma ve `text_sha256` bütünlük kontrolünü `Isolate.run` içinde yürütür.
- **Yarım İndirme Temizliği:** `PackDownloadManager.cleanupStalePartialDownloads()` aktif olmayan eski `.part` ve `.installing.sqlite` geçici dosyalarını silerek depolama şişmesini önler.
- **Tek Bağlantı Havuzu:** `PackRegistry` açık salt-okunur `PackReader` bağlantılarını paket kimliğine göre önbellekler ve paket güncellendiğinde/silindiğinde `dispose()` ile kapatır.
