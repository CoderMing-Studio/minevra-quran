# İlerleme Kaydı

## ADIM 0 — İskelet, CI/CD ve imza altyapısı
- **Durum:** Tamamlandı ve CI yeşil doğrulandı (`applicationId: com.coderming.minevraquran`, paket adı: `minevraquran`).

## ADIM 1 — Tasarım sistemi ve uygulama kabuğu
- **Durum:** Tamamlandı (`AppColors`, `AppTypography`, `AppMotion`, ortak bileşenler, 5 sekmeli `go_router` kabuğu, TR/EN/AR ARB + RTL, Ayarlar ekranı).

## ADIM 2 — Veri katmanı: user.db, paket formatı, normalizasyon
- **Durum:** Tamamlandı (`001_init.sql`, `UserDbMigrator`, `PACK_SPEC.md`, `NORMALIZATION.md`, `TextNormalizer`, `PackRegistry`/`PackReader` ve testler).

## ADIM 3 — Veri reposu ve paket üretim hattı (`minevra-quran-data`)
- **Durum:** `minevra-quran-data` repo iskeleti (`tools/build_packs.py`, `tools/validate.py`, `tools/normalize.py`, uydurma JSONL fixture'lar, `LICENSES.md`, `README.md`, `validate.yml`, `release-data.yml`) ve `minevra-quran` tarafında üretilen paketleri doğrulayan `test/quran_data_pipeline_test.dart` hazırlandı; Termux üzerinden iki repoya push edilip CI ile doğrulanması bekleniyor.
