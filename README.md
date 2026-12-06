# Pomoflow

Windows ve Android için **Flowtime (Flowmodoro)** öncelikli, Pomodoro destekli, sakin ve reklamsız odak uygulaması.

## Özellikler (Faz 1 — Çekirdek MVP)
- **Flowtime Modu:** Yukarı sayan akış kronometresi, akışı bölmeyen `25 / 50 / 90 dk` sessiz eşik cetveli ve otomatik mola hesabı (`%20 oran` veya `Zoe Read-Bivens` tablosu).
- **Pomodoro Modu:** `25/5`, `50/10`, `90/20` önayarları, 4 döngüde bir uzun mola (`15–30 dk`), iç/dış kesinti kaydı ve dış kesintide seansı iptal (`void`) seçeneği.
- **Mola & Seans Notu:** Mola ekranında `-2/+2 dk` ayar, *"Bu X dakikada ne yaptın?"* otomatik kaydedilen kısa not alanı ve seans öncesi etiket seçimi (`Mitoloji`, `Areas`, `Okuma`, `Genel` + özelleştirilebilir).
- **Haftalık Özet:** Hafta seçici, 3 sakin özet metriği (`Toplam Süre`, `Seans`, `Ort. Akış`), Pzt–Paz İsviçre çubuk grafiği, gün gün kronolojik kayıt, haftalık değerlendirme notu ve **CSV / Markdown** dışa aktarma.
- **Tasarım Dili:** Braun / İsviçre Kronometresi + Libadwaita sadeliği — Sıcak Kâğıt (açık) ve Saf Kömür (koyu) temaları, zorunlu `tabular-nums`, gradyansız 1px sınırlar.
- **Offline-First SQLite (Drift):** Tüm kayıtlar yerel cihazda saklanır; Türkçe (`l10n`) arayüz.

## Geliştirme Komutları
```powershell
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
dart analyze
flutter test
flutter build windows --debug
flutter build apk --debug
```

## Yol Haritası
- **Faz 1 (Tamamlandı):** Çekirdek MVP (Windows + Android, yerel Drift SQLite).
- **Faz 2:** `XChaCha20-Poly1305` sıfır-bilgi E2EE + Firebase Spark REST senkronizasyon + QR/kurtarma kodu eşleştirme.
- **Faz 3:** Windows sistem tepsisi + Android arka plan ön plan servisi/bildirimleri.
