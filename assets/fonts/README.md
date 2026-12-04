# Offline Fonts

Place the following open-source `.ttf` font files in this directory, then uncomment the `fonts:` section in `pubspec.yaml`:

- `AmiriQuran-Regular.ttf` (Arabic Mushaf / Quran text)
- `NotoNaskhArabic-Regular.ttf` (Arabic UI & alternative reading)
- `Literata-Regular.ttf`, `Literata-SemiBold.ttf` (Latin headings, translations, tafsir)
- `Inter-Regular.ttf`, `Inter-Medium.ttf`, `Inter-SemiBold.ttf` (UI controls and labels)

Until the `.ttf` binaries are bundled, Flutter safely falls back to system fonts while keeping all `fontFamily` tokens active in `AppTypography`.
