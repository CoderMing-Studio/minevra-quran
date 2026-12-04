# Metin Normalizasyon Kuralları (`NORMALIZATION.md`)

Normalizasyon **yalnızca arama indeksi (`*_norm` sütunları) ve arama sorguları** için uygulanır. Gösterilen Kur'an, meal, tefsir veya hadis metni hiçbir koşulda değiştirilmez.

Bu kurallar hem uygulamada (`lib/core/utils/normalize.dart`) hem de `minevra-quran-data` paket üreticisinde birebir aynı şekilde uygulanır. Uyumluluk `test/fixtures/normalize_cases.json` golden test vektörleriyle doğrulanır.

## 1. Arapça Normalizasyonu (`normalizeArabic`)

Sırasıyla şu adımlar uygulanır:
1. **Kaldırılan karakterler:**
   - Tatvil (`U+0640`, `ـ`)
   - Harekeler ve Arapça işaretler: `U+0610–U+061A`, `U+064B–U+065F`, `U+0670` (hançer elifi)
   - Kur'an durak/tilavet işaretleri: `U+06D6–U+06ED`, `U+08D3–U+08FF`
2. **Harf birleştirme:**
   - `أ` (`U+0623`), `إ` (`U+0625`), `آ` (`U+0622`), `ٱ` (`U+0671`) → `ا` (`U+0627`)
   - `ى` (`U+0649`) → `ي` (`U+064A`)
   - `ؤ` (`U+0624`) → `و` (`U+0648`)
   - `ئ` (`U+0626`) → `ي` (`U+064A`)
3. **Boşluk temizliği:** Ardışık boşluklar tek boşluğa indirilir ve baş/son boşluklar kırpılır.

## 2. Türkçe Normalizasyonu (`normalizeTurkish`)

İki seviye desteklenir: **Sıkı (`loose: false`)** ve **Gevşek (`loose: true`)**.

### Sıkı seviye (`loose: false`)
1. **Türkçe küçük harf dönüşümü (önce yapılır):**
   - `I\u0307` → `i`, `İ` → `i`, `I` → `ı`
   - Ardından standart küçük harfe çevirme ve artık `U+0307` (birleştirici nokta) temizliği
2. **Şapka katlama:** `â` → `a`, `î` → `i`, `û` → `u`
3. **Boşluk temizliği:** Ardışık boşluklar tek boşluğa indirilir ve kırpılır.

### Gevşek seviye (`loose: true`)
Sıkı seviye adımlarına ek olarak Türkçe harfler ASCII karşılıklarına katlanır:
- `ç` → `c`, `ğ` → `g`, `ı` → `i`, `ö` → `o`, `ş` → `s`, `ü` → `u`

> Paketlerdeki Türkçe `text_norm` sütunları arama toleransı için gevşek seviyede üretilir; sorgu zamanı aynı seviye uygulanır.

## 3. Diğer Diller
Standart küçük harfe çevirme + boşluk daraltma/kırpma uygulanır.
