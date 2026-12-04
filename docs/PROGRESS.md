# İlerleme Kaydı

## ADIM 0 — İskelet, CI/CD ve imza altyapısı
- **Durum:** Tamamlandı ve CI yeşil doğrulandı (`applicationId: com.coderming.minevraquran`, paket adı: `minevraquran`).

## ADIM 1 — Tasarım sistemi ve uygulama kabuğu
- **Durum:** Kod ve testler hazır; Termux üzerinden push edilip CI ile doğrulanması bekleniyor.
- **Tamamlananlar:**
  - `AppColors` (`ThemeExtension`) ile 4 tema (Kâğıt, Koyu, AMOLED, Sepya) + Sistem seçeneği ve `AppTypography` (Arapça, meal, tefsir, arayüz, `#etiket` stilleri) eklendi.
  - `AppMotion` süre/eğri token'ları ve `fadeThroughPage` geçişi oluşturuldu; `MediaQuery.disableAnimations` ve "Hareketi azalt" ayarı bağlandı.
  - Ortak bileşenler (`AppCard`, `TagPill`, `FilterCountChip`, `PrimaryPillButton`, `FloatingActionPill`, `AppBottomSheet`, `AppSkeleton`, `EmptyStateView`, `ErrorStateView`) yazıldı.
  - `go_router` (`StatefulShellRoute.indexedStack`) ile 5 sekmeli alt gezinme kabuğu (Bugün · Kur'an · Ara · Kütüphane · Ben) ve yer tutucu ekranlar eklendi.
  - TR, EN, AR ARB yerelleştirme dosyaları (`l10n.yaml`, tam AR RTL desteği) eklendi.
  - Riverpod ile geçici bellekte çalışan Ayarlar ekranı (tema, dil, hareketi azalt) eklendi.
  - Kabuk, tema, RTL ve ortak bileşen widget testleri (`test/widget_test.dart`, `test/shared_widgets_test.dart`) eklendi.
