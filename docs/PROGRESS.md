# İlerleme Kaydı

## ADIM 0 — İskelet, CI/CD ve imza altyapısı
- **Durum:** Tamamlandı ve CI yeşil doğrulandı (`applicationId: com.coderming.minevraquran`, paket adı: `minevraquran`).

## ADIM 1 — Tasarım sistemi ve uygulama kabuğu
- **Durum:** Tamamlandı (`AppColors`, `AppTypography`, `AppMotion`, ortak bileşenler, 5 sekmeli `go_router` kabuğu, TR/EN/AR ARB + RTL, Ayarlar ekranı).

## ADIM 2 — Veri katmanı: user.db, paket formatı, normalizasyon
- **Durum:** Kod, şema, belgeler, uydurma test paketleri ve birim testleri hazır; Termux üzerinden push edilip CI ile doğrulanması bekleniyor.
- **Tamamlananlar:**
  - `lib/data/user_db/migrations/001_init.sql` ile tüm kullanıcı tabloları ve indeksleri oluşturuldu.
  - `UserDbMigrator` (`PRAGMA user_version`, otomatik `user.db.bak-<eskiSürüm>` yedeği, hata anında geri yükleme) ve `UserDatabase` / `UserSettingsRepository` eklendi; `appSettingsProvider` gerçek `user.db`'ye bağlandı.
  - `docs/PACK_SPEC.md` (8 paket türü, ortak `meta`, FTS5, `text_sha256`, çapraz referans/dipnot işaretlemesi) ve `docs/NORMALIZATION.md` yazıldı.
  - `lib/core/utils/normalize.dart` (Arapça + Türkçe sıkı/gevşek) ve `test/fixtures/normalize_cases.json` golden test vektörleri eklendi.
  - `PackRegistry` ve salt-okunur `PackReader` (`quran`, `translation`, `tafsir` sorguları + aralık bazlı tefsir + FTS5 + desteklenmeyen şema koruması) yazıldı.
  - `test/fixtures/packs/` altında 1.4-B'ye uygun uydurma SQLite paketleri (`test_quran.sqlite`, `test_translation_tr.sqlite`, `test_tafsir_tr.sqlite`) ve migration/normalizasyon/paket testleri eklendi.
