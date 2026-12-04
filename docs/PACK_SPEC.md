# Paket Formatı Şartnamesi (`PACK_SPEC.md`)

Bu belge, `minevra-quran-data` deposunda üretilip GitHub Releases üzerinden dağıtılan ve uygulama tarafından salt-okunur (`OpenMode.readOnly`) açılan SQLite içerik paketlerinin kesin şemasını tanımlar. Başka bir geliştirici veya AI bu belgeyi okuyarak doğrudan geçerli paket üretebilir.

## 1. Dağıtım, Dosya Adı ve Bütünlük

- Her kaynak tek bir SQLite dosyası olarak üretilir, FTS5 indeksleri paket üretimi sırasında doldurulur, ardından `gzip` ile sıkıştırılır: `<pack_id>-<version>.sqlite.gz`.
- Uygulama indirilen `.sqlite.gz` dosyasının `sha256` özetini doğrular, açar ve `packs/<pack_id>/<version>.sqlite` yoluna yerleştirir.
- **Desteklenen şema sürümü:** `schema_version = 1`.
- Uygulama desteklemediği daha yüksek bir `schema_version` görürse paketi **silmez**, kullanıcıya uygulamayı güncellemesi gerektiğini bildirir.
- Bilinmeyen `type` değerleri uygulamayı çökertmez (`PackType.unknown` olarak ele alınır).

### `catalog.json` Kaydı (Özet)
```json
{
  "catalog_version": 1,
  "updated_at": "2026-12-04T00:00:00Z",
  "packs": [
    {
      "id": "quran-uthmani-ar",
      "type": "quran",
      "lang": "ar",
      "title": "Kur'an-ı Kerim (Osmanî)",
      "author": "...",
      "version": "1.0.0",
      "schema_version": 1,
      "size_bytes": 2450000,
      "compressed_size": 780000,
      "sha256": "<compressed_gz_sha256>",
      "text_sha256": "<canonical_text_sha256_only_for_quran>",
      "license": "CC-BY-4.0",
      "source": "https://...",
      "url": "https://github.com/.../releases/download/.../quran-uthmani-ar-1.0.0.sqlite.gz"
    }
  ]
}
```

### `text_sha256` Hesabı (Yalnızca `quran` Paketleri)
`ayahs` tablosu `ORDER BY sura ASC, ayah ASC` sırasıyla gezilir; her satır için UTF-8 olarak `"{sura}:{ayah}|{text_uthmani}\n"` biçimi art arda SHA-256 özetine beslenir.

## 2. Metin İçi İşaretleme

Gösterilen metin hiçbir zaman bozulmaz; aşağıdaki belirteçler yalnızca zengin gösterim için ayrıştırılır:
- **Çapraz referans:** `[[2:255]]` veya aralık `[[2:255-257]]`
- **Dipnot:** `{{fn:ID}}` (ilgili paketteki `footnotes.id` alanına bağlanır)

## 3. Ortak `meta` Tablosu (Tüm Paketlerde Zorunlu)

```sql
CREATE TABLE meta (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
```

Zorunlu anahtarlar:
| Anahtar | Açıklama |
|---|---|
| `pack_id` | Benzersiz paket kimliği (örn. `tr-diyanet-meal`) |
| `type` | `quran`, `translation`, `tafsir`, `words`, `tajweed`, `topics`, `hadith`, `reference` |
| `lang` | ISO-639-1 dil kodu (`ar`, `tr`, `en`, ...) |
| `title` | Kullanıcıya gösterilecek başlık |
| `author` | Müellif / kurum (yoksa boş dize) |
| `version` | SemVer (`1.0.0`) |
| `schema_version` | Tamsayı dizesi (`1`) |
| `license` | SPDX veya açık lisans adı (`Hakkında -> Kaynaklar` ekranında gösterilir) |
| `source` | Doğrulanmış kaynak URL veya künye |
| `text_sha256` | Yalnızca `quran` paketinde zorunlu |

## 4. Paket Türlerine Göre Tablo Şemaları

> **Normalizasyon Kuralı:** Tüm `*_norm` sütunları `docs/NORMALIZATION.md` kurallarına göre üretilir ve `test/fixtures/normalize_cases.json` vektörleriyle uyumlu olmalıdır. FTS5 tablolarında `tokenize='unicode61 remove_diacritics 0'` kullanılır.

### 4.1 `quran` (Arapça metin + sure/sayfa/cüz/hizb yapısı)
Sure, sayfa, cüz ve secde bilgileri koda gömülmez; tamamen bu tablolardan okunur.

```sql
CREATE TABLE suras (
  sura INTEGER PRIMARY KEY,
  name_ar TEXT NOT NULL,
  name_tr TEXT NOT NULL,
  name_en TEXT NOT NULL,
  name_translit TEXT NOT NULL,
  ayah_count INTEGER NOT NULL,
  revelation_place TEXT NOT NULL, -- 'meccan' | 'medinan'
  revelation_order INTEGER NOT NULL,
  bismillah_pre INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE ayahs (
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  text_uthmani TEXT NOT NULL,
  text_simple TEXT NOT NULL,
  text_norm TEXT NOT NULL,
  page INTEGER NOT NULL,
  juz INTEGER NOT NULL,
  hizb_quarter INTEGER NOT NULL,
  sajda TEXT, -- NULL | 'recommended' | 'obligatory'
  PRIMARY KEY (sura, ayah)
);

CREATE INDEX idx_ayahs_page ON ayahs(page, sura, ayah);
CREATE INDEX idx_ayahs_juz ON ayahs(juz, sura, ayah);

CREATE VIRTUAL TABLE ayahs_fts USING fts5(
  text_norm,
  content='ayahs',
  content_rowid='rowid',
  tokenize='unicode61 remove_diacritics 0'
);
```

### 4.2 `translation` (Meal)
```sql
CREATE TABLE verses (
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  text TEXT NOT NULL,
  text_norm TEXT NOT NULL,
  PRIMARY KEY (sura, ayah)
);

CREATE TABLE footnotes (
  id TEXT PRIMARY KEY,
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  text TEXT NOT NULL
);

CREATE INDEX idx_footnotes_ref ON footnotes(sura, ayah);

CREATE VIRTUAL TABLE verses_fts USING fts5(
  text_norm,
  content='verses',
  content_rowid='rowid',
  tokenize='unicode61 remove_diacritics 0'
);
```

### 4.3 `tafsir` (Aralık Bazlı Tefsir Blokları)
Uygulama bir bloğu `(sura = ? AND start_ayah <= ? AND end_ayah >= ?)` koşuluyla aralıktaki her ayete otomatik bağlar.

```sql
CREATE TABLE blocks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  sura INTEGER NOT NULL,
  start_ayah INTEGER NOT NULL,
  end_ayah INTEGER NOT NULL,
  text TEXT NOT NULL,
  text_norm TEXT NOT NULL
);

CREATE INDEX idx_blocks_range ON blocks(sura, start_ayah, end_ayah);

CREATE VIRTUAL TABLE blocks_fts USING fts5(
  text_norm,
  content='blocks',
  content_rowid='rowid',
  tokenize='unicode61 remove_diacritics 0'
);
```

### 4.4 `words` (Kelime Kelime + Kök + Okunuş — sonraki adımlarda uygulanır)
```sql
CREATE TABLE words (
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  position INTEGER NOT NULL,
  text_ar TEXT NOT NULL,
  text_norm TEXT NOT NULL,
  transliteration TEXT,
  lemma TEXT,
  root TEXT,
  pos TEXT,
  gloss TEXT NOT NULL,
  gloss_norm TEXT NOT NULL,
  PRIMARY KEY (sura, ayah, position)
);

CREATE INDEX idx_words_root ON words(root);

CREATE VIRTUAL TABLE words_fts USING fts5(
  text_norm,
  gloss_norm,
  content='words',
  content_rowid='rowid',
  tokenize='unicode61 remove_diacritics 0'
);
```

### 4.5 `tajweed` (Tecvid Renk Aralıkları — sonraki adımlarda uygulanır)
```sql
CREATE TABLE spans (
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  start_offset INTEGER NOT NULL,
  end_offset INTEGER NOT NULL,
  rule TEXT NOT NULL, -- e.g. 'ghunnah', 'idgham', 'qalqalah', 'madd'
  PRIMARY KEY (sura, ayah, start_offset, end_offset, rule)
);
```

### 4.6 `topics` (Konu Fihristi — sonraki adımlarda uygulanır)
```sql
CREATE TABLE topics (
  id TEXT PRIMARY KEY,
  parent_id TEXT,
  title TEXT NOT NULL,
  title_norm TEXT NOT NULL,
  description TEXT
);

CREATE TABLE topic_ayahs (
  topic_id TEXT NOT NULL,
  sura INTEGER NOT NULL,
  start_ayah INTEGER NOT NULL,
  end_ayah INTEGER NOT NULL,
  PRIMARY KEY (topic_id, sura, start_ayah, end_ayah)
);

CREATE INDEX idx_topic_ayahs_ref ON topic_ayahs(sura, start_ayah, end_ayah);

CREATE VIRTUAL TABLE topics_fts USING fts5(
  title_norm,
  content='topics',
  content_rowid='rowid',
  tokenize='unicode61 remove_diacritics 0'
);
```

### 4.7 `hadith` (Hadis — sonraki adımlarda uygulanır)
```sql
CREATE TABLE collections (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  author TEXT
);

CREATE TABLE hadiths (
  id TEXT PRIMARY KEY,
  collection_id TEXT NOT NULL,
  book_no TEXT,
  hadith_no TEXT,
  grade TEXT,
  text_ar TEXT,
  text TEXT NOT NULL,
  text_norm TEXT NOT NULL
);

CREATE TABLE hadith_ayahs (
  hadith_id TEXT NOT NULL,
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  PRIMARY KEY (hadith_id, sura, ayah)
);

CREATE INDEX idx_hadith_ayahs_ref ON hadith_ayahs(sura, ayah);

CREATE VIRTUAL TABLE hadiths_fts USING fts5(
  text_norm,
  content='hadiths',
  content_rowid='rowid',
  tokenize='unicode61 remove_diacritics 0'
);
```

### 4.8 `reference` (Kavram Sözlüğü, Şahsiyetler, Yerler, Kronoloji — sonraki adımlarda uygulanır)
```sql
CREATE TABLE entries (
  id TEXT PRIMARY KEY,
  category TEXT NOT NULL, -- 'concept' | 'person' | 'place' | 'chronology'
  title TEXT NOT NULL,
  title_norm TEXT NOT NULL,
  summary TEXT,
  body_md TEXT NOT NULL,
  body_norm TEXT NOT NULL
);

CREATE TABLE entry_ayahs (
  entry_id TEXT NOT NULL,
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  PRIMARY KEY (entry_id, sura, ayah)
);

CREATE INDEX idx_entry_ayahs_ref ON entry_ayahs(sura, ayah);

CREATE VIRTUAL TABLE entries_fts USING fts5(
  title_norm,
  body_norm,
  content='entries',
  content_rowid='rowid',
  tokenize='unicode61 remove_diacritics 0'
);
```
