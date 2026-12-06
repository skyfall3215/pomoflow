<p align="center">
  <img src="assets/logo.png" alt="Pomoflow Logo" width="128" height="128" />
</p>

<h1 align="center">Pomoflow</h1>

<p align="center">
  <strong>Windows ve Android için Flowtime öncelikli, Pomodoro destekli, sıfır-bilgi (E2EE) şifreli odak kronometresi.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.47%2B-181816?style=flat-square" alt="Flutter" />
  <img src="https://img.shields.io/badge/Platform-Windows%20%7C%20Android-D95D39?style=flat-square" alt="Platforms" />
  <img src="https://img.shields.io/badge/E2EE-XChaCha20--Poly1305-3D7A5A?style=flat-square" alt="E2EE" />
  <img src="https://img.shields.io/badge/License-MIT-6A6860?style=flat-square" alt="License" />
</p>

---

## Neden Pomoflow?

Piyasada çok sayıda Pomodoro uygulaması var; ancak **Flowtime (Flowmodoro)** yaklaşımını merkeze alan, reklamsız, Windows ve Android'de tek deneyimde çalışan ve verilerinizi buluta düz metin olarak yüklemeyen sade bir masaüstü + mobil odak uygulaması neredeyse yok.

Pomoflow, [Diego-Ivan/Flowtime](https://github.com/Diego-Ivan/Flowtime) uygulamasının sakinliğinden ve **Braun / İsviçre kronometresi** tasarım dilinden ilham alır: gradyan yok, neon yok, oyunlaştırma gürültüsü yok — yalnızca akış, mola ve haftalık *"ne yaptım?"* kaydı.

---

## Özellikler

### Odak Motoru (Flowtime + Pomodoro)
- **Flowtime Modu (Varsayılan):** Yukarı sayan akış kronometresi. Zaman körlüğünü önlemek için `25 / 50 / 90 dk` eşik çentikleri sessizce dolar — akışı bölen agresif alarm çalmaz. Durdurduğunuzda otomatik mola önerir:
  - **%20 Oran Formülü** (varsayılan: her 5 dk odak → 1 dk mola)
  - **Zoe Read-Bivens Tablosu** (`≤25→5`, `25–50→8`, `50–90→10`, `>90→15 dk`)
- **Pomodoro Modu:** `25/5`, `50/10`, `90/20` önayarları, 4 döngüde bir uzun mola (`15–30 dk`), iç/dış kesinti sayacı ve dış kesintide bölünmezlik ilkesine uygun **Seansı iptal et (Void)** seçeneği.
- **Kaymasız Duvar Saati Hesabı:** Tüm süreler UTC duvar saati farkıyla hesaplanır; uyku modu veya arka planda bekleme sayaçta kayma yaratmaz.

### Sürtünmesiz Seans Notu & Haftalık Özet
- Seans öncesi isteğe bağlı etiket seçimi (`Mitoloji`, `Areas`, `Okuma`, `Genel` + Ayarlar'dan özel etiket yönetimi).
- Seans bittiğinde mola ekranında tek sakin alan: **"Bu X dakikada ne yaptın?"** (otomatik yerel SQLite kaydı) ve `-2/+2 dk` mola ayarı.
- **Haftalık Sekme:** ISO hafta seçici, 3 sakin metrik (`Toplam Süre`, `Seans`, `Ort. Akış`), Pzt–Paz İsviçre çubuk grafiği (güne tıklayarak filtreleme), gün gün kronolojik seans listesi, haftalık değerlendirme notu ve **CSV / Markdown** dışa aktarma.

### Zero-Knowledge E2EE Senkronizasyon (Firebase Spark)
- **Offline-First:** Yerel SQLite (`Drift`) tek gerçek kaynaktır; internet veya Firebase olmadan %100 çalışır.
- **Uçtan Uca Şifreleme:** `XChaCha20-Poly1305` (AEAD) — 256-bit rastgele `vaultKey`, her şifrelemede taze 192-bit CSPRNG `nonce` ve çapraz belge takasını engelleyen `vaultId:entryId` AAD doğrulaması.
- **Sıfır Bilgi (Zero-Knowledge):** Firestore'daki `/vaults/{vaultId}/entries/{entryId}` belgeleri yalnızca `{ ciphertext, nonce, updatedAt, deleted, schemaVersion }` içerir. Etiketler, notlar, süreler ve kayıt türleri Google/Firebase tarafından okunamaz.
- **Eşleştirme:** Anahtarlar Android Keystore / Windows Credential Manager içinde saklanır. İkinci cihaz **QR kod** veya 2 bayt SHA-256 sağlama toplamlı **80 karakterli Base32 kurtarma kodu** ile eşleştirilir. Çakışmalar UTC `updatedAt` (LWW) ve `deleted: true` tombstone ile çözülür.

### Platform Entegrasyonları
- **Windows:** Sistem tepsisi (`tray_manager` + `window_manager`), canlı sayaç ipucu, sağ tık hızlı menüsü ve *"Kapatınca sistem tepsisine küçült"* seçeneği.
- **Android:** Arka planda kesintisiz çalışan sessiz ön plan servisi (`flutter_foreground_task`), bildirim üzerinden `Bitir` / `Molayı atla` eylemleri ve yalnızca Pomodoro / mola bitiminde sakin bildirim (`flutter_local_notifications`).

---

## Görsel Tasarım Sistemi (Anti-AI-Slop)

| Token | Sıcak Kâğıt (Açık) | Saf Kömür (Koyu) | Kullanım |
|---|---|---|---|
| `bg` | `#F6F5F1` | `#141413` | Ana tuval |
| `surface` | `#FFFFFF` | `#1C1C1A` | Kart ve giriş yüzeyleri |
| `surface2` | `#EDEBE4` | `#242421` | İkincil segmentler |
| `border` | `#DCD9CF` | `#2E2E2A` | Keskin `1px` sınırlar |
| `text` | `#181816` | `#F2F0EB` | Ana metin |
| `muted` | `#6A6860` | `#8E8C84` | İkincil metin |
| `focus` | `#D95D39` | `#E26B48` | Odak vurgusu |
| `break` | `#3D7A5A` | `#519872` | Mola vurgusu |

Tüm sayaç, süre ve metrik göstergelerinde zorunlu `tabular-nums` kullanılır.

---

## Kurulum ve Geliştirme

### Gereksinimler
- Flutter `3.47+` / Dart `3.13+`
- Windows derlemesi için Visual Studio C++ Desktop workload
- Android derlemesi için Android SDK + JDK 17+

### Yerel Çalıştırma (Çevrimdışı)
```powershell
git clone https://github.com/skyfall3215/pomoflow.git
cd pomoflow
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs

# Windows
flutter run -d windows

# Android
flutter run -d android
```

### Testler ve Statik Analiz
```powershell
dart analyze
flutter test
```

### Release Derlemeleri
```powershell
# Windows Release
flutter build windows --release

# Android Release APK
flutter build apk --release
```

---

## Firebase Spark E2EE Senkronizasyonu Bağlama (Opsiyonel)

1. [Firebase Console](https://console.firebase.google.com/) üzerinde ücretsiz **Spark** planında bir proje oluşturun.
2. **Authentication → Sign-in method** altından **Anonymous** sağlayıcısını etkinleştirin.
3. **Cloud Firestore** veritabanını oluşturun ve bu depodaki [`firestore.rules`](firestore.rules) dosyasını **Rules** sekmesine yapıştırıp yayınlayın.
4. Uygulamayı proje kimliğiniz ve Web API anahtarınızla derleyin:

```powershell
flutter build windows --release `
  --dart-define=FIREBASE_PROJECT_ID=PROJE_ID `
  --dart-define=FIREBASE_API_KEY=WEB_API_KEY
```

---

## Mimari Özet

```text
lib/
├── core/         # Braun tema token'ları, UTC saat soyutlaması, ISO hafta & süre biçimleme
├── data/
│   ├── db/       # Drift (SQLite) şeması ve LWW/tombstone birleştirme sorguları
│   ├── crypto/   # XChaCha20-Poly1305 AEAD, Base32 kurtarma kodu, güvenli depo
│   └── sync/     # Saf Dart Firebase Auth & Firestore REST istemcileri, SyncEngine
├── features/
│   ├── timer/    # Flowtime/Pomodoro motoru, sessiz eşik cetveli, mola + not ekranı
│   ├── weekly/   # Haftalık özet, Pzt-Paz İsviçre grafiği, CSV/Markdown dışa aktarma
│   ├── settings/ # Tema, formül, etiketler, QR / kurtarma kodu eşleştirme
│   └── shell/    # Masaüstü üst çubuk / mobil alt çubuk uyarlanabilir kabuk
├── l10n/         # Türkçe (tr) şablon ARB (İngilizce eklemeye hazır)
└── platform/     # Windows sistem tepsisi & Android ön plan servisi köprüleri
```

---

## Lisans

Bu proje [LICENSE](LICENSE) dosyasında belirtilen lisans koşulları altında sunulmaktadır.
