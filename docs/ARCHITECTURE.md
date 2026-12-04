# Mimari Genel Bakış

## 1. Temel İlkeler
- **Sunucusuz ve çevrimdışı öncelikli:** İçerik uygulama içine gömülmez; kullanıcı GitHub Releases üzerinde barındırılan doğrulanmış SQLite paketlerini indirir.
- **Yalnızca cihazda kullanıcı verisi:** Hesap, reklam, analitik veya üçüncü taraf izleme yoktur.
- **Yalnızca `INTERNET` izni:** Ağ erişimi yalnızca kullanıcı eylemiyle (katalog yenileme / paket indirme) veya açık bir ayarla gerçekleşir.
- **Platformdan bağımsız çekirdek:** İlk hedef Android (`minSdk 24`) olsa da iş mantığı ileride iOS eklenebilecek biçimde platformdan soyutlanır.

## 2. Teknoloji Kararları
- **Framework:** Flutter (stable) + Dart 3
- **Durum Yönetimi:** `flutter_riverpod` (sonraki adımlarda eklenecek)
- **Yönlendirme:** `go_router` (sonraki adımlarda eklenecek)
- **Veritabanı:** `sqlite3` + `sqlite3_flutter_libs` (FTS5 dahil; kod üretimi yok, elle yazılmış SQL ve numaralı migration'lar)
- **Eşzamanlılık:** Hafif okumalar ana isolate'ta; FTS, indeksleme, paket açma ve toplu işlemler `Isolate.run` içinde.

## 3. Depolama Yerleşimi (Android)
Uygulama verileri `getApplicationSupportDirectory()` (`Context.getFilesDir()`, Android yedeklemede `domain="file"`) altında iki ayrı alanda tutulur:
- `user.db` — Kullanıcı notları, yer imleri, etiketler, okuma ilerlemesi ve tüm ayarlar (Android yedeklemeye dahildir).
- `packs/<id>/<sürüm>.sqlite` — Salt okunur içerik paketleri (Android yedeklemeden hariçtir).

## 4. Klasör Yapısı
```text
lib/
  core/        app_info, theme, motion, l10n, utils, router
  data/        user_db (migrations/), packs, catalog, download
  features/    today, reader, library, search, study, memorize, reference, settings, onboarding
  shared/      widgets
docs/          PROGRESS.md, ARCHITECTURE.md, UPDATE_POLICY.md, (sonraki adımlarda: PACK_SPEC.md, NORMALIZATION.md)
test/
.github/workflows/  ci.yml, release.yml
```

## 5. Kapsam ve Genişletilebilirlik
- İlk sürümde sesli Kur'an ve yapay zekâ özellikleri kapsam dışıdır.
- Paket türleri (`PackType`) ileride yeni türler eklenebilecek şekilde genişletilebilir tasarlanacaktır.
