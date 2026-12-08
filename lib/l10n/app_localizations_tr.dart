// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Pomoflow';

  @override
  String get navFocus => 'Odak';

  @override
  String get navWeekly => 'Haftalık';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get modeFlowtime => 'Flowtime';

  @override
  String get modePomodoro => 'Pomodoro';

  @override
  String get phaseFocus => 'Odak';

  @override
  String get phaseBreak => 'Mola';

  @override
  String get phaseLongBreak => 'Uzun Mola';

  @override
  String get actionStart => 'Başlat';

  @override
  String get actionStop => 'Bitir';

  @override
  String get actionPause => 'Duraklat';

  @override
  String get actionResume => 'Devam Et';

  @override
  String get actionSkipBreak => 'Molayı atla';

  @override
  String get actionEndBreak => 'Molayı bitir';

  @override
  String get actionStartNext => 'Yeni seans';

  @override
  String get actionCancel => 'Vazgeç';

  @override
  String get actionSave => 'Kaydet';

  @override
  String get actionDone => 'Tamam';

  @override
  String get actionDelete => 'Sil';

  @override
  String get actionEdit => 'Düzenle';

  @override
  String get actionAdd => 'Ekle';

  @override
  String get tagNone => 'Etiketsiz';

  @override
  String get tagSelectLabel => 'Etiket';

  @override
  String get tagAddHint => 'Yeni etiket adı...';

  @override
  String get tagManageAction => 'Yönet';

  @override
  String get tagManageTitle => 'Etiketleri yönet';

  @override
  String get tagEmptyHint =>
      'Henüz etiket yok. Yukarıdan yeni bir etiket ekleyin.';

  @override
  String get tagRenameHint => 'Etiket adı...';

  @override
  String get tagDeleteConfirmTitle => 'Etiketi sil';

  @override
  String get tagDeleteConfirmBody =>
      'Bu etiket kaldırılacak; geçmiş seanslarınız korunacaktır.';

  @override
  String get flowtimeThresholdsLabel => 'Sessiz eşikler';

  @override
  String flowtimeThresholdMinutes(int minutes) {
    return '$minutes dk';
  }

  @override
  String flowtimeBreakSuggestion(int minutes) {
    return 'Önerilen mola: $minutes dk';
  }

  @override
  String get breakAdjustMinus => '-2 dk';

  @override
  String get breakAdjustPlus => '+2 dk';

  @override
  String pomodoroCycleLabel(int current, int total) {
    return 'Döngü $current / $total';
  }

  @override
  String get interruptionInternal => 'İç kesinti';

  @override
  String get interruptionExternal => 'Dış kesinti';

  @override
  String interruptionCount(int count) {
    return '$count kesinti';
  }

  @override
  String get voidSessionAction => 'Seansı iptal et';

  @override
  String get voidSessionDialogTitle => 'Dış kesinti — seansı iptal et?';

  @override
  String get voidSessionDialogBody =>
      'Pomodoro bölünmezlik ilkesine göre kesilen seans iptal olarak işaretlenir ve tamamlanan odak süresine eklenmez.';

  @override
  String get voidSessionConfirm => 'İptal olarak işaretle';

  @override
  String get voidSessionKeepGoing => 'Devam et';

  @override
  String breakReflectionPrompt(int minutes) {
    return 'Bu $minutes dakikada ne yaptın?';
  }

  @override
  String get breakReflectionHint =>
      'Kısa bir not bırak (opsiyonel, 1–2 cümle)...';

  @override
  String get breakReflectionSaved => 'Not kaydedildi';

  @override
  String get sessionTooShortNotice => '1 dakikadan kısa seans kaydedilmedi.';

  @override
  String get weeklyThisWeek => 'Bu hafta';

  @override
  String get weeklyPreviousWeek => 'Önceki hafta';

  @override
  String get weeklyNextWeek => 'Sonraki hafta';

  @override
  String get weeklyMetricTotalTime => 'Toplam Süre';

  @override
  String get weeklyMetricSessions => 'Seans';

  @override
  String get weeklyMetricAvgFlow => 'Ort. Akış';

  @override
  String get weeklyChartTitle => 'Günlük Dağılım';

  @override
  String get weeklyFilterClear => 'Filtreyi kaldır';

  @override
  String get weeklyEmptyTitle => 'Bu haftada henüz kayıt yok';

  @override
  String get weeklyEmptySubtitle =>
      'İlk odak seansını tamamladığında özet ve notların burada görünecek.';

  @override
  String get weeklyReflectionTitle => 'Haftalık değerlendirme';

  @override
  String get weeklyReflectionHint =>
      'Bu hafta nasıl geçti, gelecek hafta neyi değiştireceksin?';

  @override
  String get weeklyExportTooltip => 'Dışa aktar';

  @override
  String get weeklyExportCsv => 'CSV olarak dışa aktar';

  @override
  String get weeklyExportMarkdown => 'Markdown olarak dışa aktar';

  @override
  String weeklyExportSuccess(String path) {
    return 'Dışa aktarıldı: $path';
  }

  @override
  String get weeklyExportError => 'Dışa aktarma başarısız oldu.';

  @override
  String get sessionEditTitle => 'Seansı düzenle';

  @override
  String get sessionNoteLabel => 'Not';

  @override
  String get sessionVoidedBadge => 'İptal';

  @override
  String get sessionDeleteConfirmTitle => 'Seansı sil';

  @override
  String get sessionDeleteConfirmBody =>
      'Bu odak kaydı haftalık özetten kaldırılacak.';

  @override
  String get settingsSectionAppearance => 'Görünüm';

  @override
  String get settingsThemeLabel => 'Tema';

  @override
  String get settingsThemeSystem => 'Sistem';

  @override
  String get settingsThemeLight => 'Sıcak Kâğıt';

  @override
  String get settingsThemeDark => 'Saf Kömür';

  @override
  String get settingsThemeDraculaLight => 'Dracula Light';

  @override
  String get settingsThemeDracula => 'Dracula';

  @override
  String get settingsThemeCatppuccinMocha => 'Catppuccin Mocha';

  @override
  String get settingsThemeCatppuccinLatte => 'Catppuccin Latte';

  @override
  String get settingsThemeNordLight => 'Nord Light';

  @override
  String get settingsThemeNord => 'Nord';

  @override
  String get settingsThemeGruvboxLight => 'Gruvbox Light';

  @override
  String get settingsThemeGruvboxDark => 'Gruvbox Dark';

  @override
  String get settingsThemeTokyoNightLight => 'Tokyo Night Day';

  @override
  String get settingsThemeTokyoNight => 'Tokyo Night';

  @override
  String get settingsThemeFamilyDefault => 'Varsayılan';

  @override
  String get settingsThemeFamilyCatppuccin => 'Catppuccin';

  @override
  String get settingsThemeFamilyDracula => 'Dracula';

  @override
  String get settingsThemeFamilyNord => 'Nord';

  @override
  String get settingsThemeFamilyGruvbox => 'Gruvbox';

  @override
  String get settingsThemeFamilyTokyoNight => 'Tokyo Night';

  @override
  String settingsThemeSystemSummary(String family) {
    return '$family · Sistem';
  }

  @override
  String get settingsThemeModeLabel => 'Tema modu';

  @override
  String get settingsThemeTypeAuto => 'Otomatik';

  @override
  String get settingsThemeTypeLight => 'Açık';

  @override
  String get settingsThemeTypeDark => 'Koyu';

  @override
  String get settingsThemeChangeAction => 'Tema değiştir';

  @override
  String get settingsThemePickerTitle => 'Tema seç';

  @override
  String get settingsThemeModeLight => 'Açık';

  @override
  String get settingsThemeModeDark => 'Koyu';

  @override
  String get settingsAmoledModeLabel => 'AMOLED modu';

  @override
  String get settingsAmoledModeDesc =>
      'Saf siyah arka plan ve yanma korumalı kayan saat.';

  @override
  String get amoledToggleTooltip => 'AMOLED modu';

  @override
  String get amoledExitAction => 'AMOLED modundan çık';

  @override
  String get settingsSectionFlowtime => 'Flowtime';

  @override
  String get settingsBreakFormulaLabel => 'Mola hesabı';

  @override
  String get settingsBreakFormulaRatio20 => '%20 oran (her 5 dk → 1 dk)';

  @override
  String get settingsBreakFormulaReadBivens => 'Zoe Read-Bivens tablosu';

  @override
  String get settingsBreakFormulaReadBivensDesc =>
      '≤25→5, 25–50→8, 50–90→10, >90→15 dk';

  @override
  String get settingsSectionPomodoro => 'Pomodoro';

  @override
  String get settingsPomodoroPresetLabel => 'Süre önayarı';

  @override
  String get settingsPomodoroCustom => 'Özel';

  @override
  String get settingsPomodoroFocusMinutesLabel => 'Odak süresi (dk)';

  @override
  String get settingsPomodoroShortBreakMinutesLabel => 'Kısa mola (dk)';

  @override
  String get pomodoroCustomDialogTitle => 'Pomodoro süresini ayarla';

  @override
  String get settingsPomodoroLongBreakLabel => 'Uzun mola (4 döngüde bir)';

  @override
  String settingsMinutesUnit(int minutes) {
    return '$minutes dk';
  }

  @override
  String get settingsSectionSound => 'Ses';

  @override
  String get settingsAlarmSoundLabel => 'Alarm sesi';

  @override
  String get settingsAlarmSoundDesc =>
      'Pomodoro veya mola bittiğinde yumuşak zil sesi çalar.';

  @override
  String get settingsAlarmSoundTestAction => 'Sesi test et';

  @override
  String get settingsSectionTags => 'Etiketler';

  @override
  String get settingsSectionSync => 'Senkronizasyon (E2EE)';

  @override
  String get settingsSyncPhase2Note =>
      'Uçtan uca şifreli (XChaCha20-Poly1305) cihaz eşleştirme etkin.';

  @override
  String get syncStatusIdle => 'Hazır';

  @override
  String get syncStatusNotConfigured => 'Firebase yapılandırılmadı';

  @override
  String get syncStatusSyncing => 'Eşitleniyor...';

  @override
  String syncStatusSuccess(String time) {
    return 'Son eşitleme: $time';
  }

  @override
  String syncStatusError(String message) {
    return 'Eşitleme hatası: $message';
  }

  @override
  String get syncNowAction => 'Şimdi eşitle';

  @override
  String get syncShowDeviceAction => 'Bu cihazı göster (QR / Kod)';

  @override
  String get syncPairDeviceAction => 'Başka cihazı bağla';

  @override
  String get syncScanQrAction => 'QR kod tara';

  @override
  String get syncRecoveryCodeLabel => 'Kurtarma kodu';

  @override
  String get syncRecoveryCodeHint => 'XXXX-XXXX-XXXX-...';

  @override
  String get syncCopyCodeAction => 'Kodu kopyala';

  @override
  String get syncCodeCopied => 'Kurtarma kodu panoya kopyalandı.';

  @override
  String get syncSecurityWarning =>
      'Bu QR ve kurtarma kodu tüm şifreli verilerinizi çözer. Ekran görüntüsü almayın ve kimseyle paylaşmayın.';

  @override
  String get syncPairConfirmAction => 'Bağla ve eşitle';

  @override
  String get syncInvalidCode => 'Geçersiz kurtarma kodu veya QR verisi.';

  @override
  String get syncPairedSuccess =>
      'Cihaz eşleştirildi; veriler birleştiriliyor.';

  @override
  String get syncFirebaseConfigHint =>
      'Senkronizasyonu etkinleştirmek için aşağıdan Firebase Project ID ve Web API Key girin (--dart-define ile de derlenebilir).';

  @override
  String get syncConfigureFirebaseAction => 'Firebase yapılandır';

  @override
  String get syncEditFirebaseAction => 'Firebase ayarları';

  @override
  String get syncFirebaseDialogTitle => 'Firebase Spark Yapılandırması';

  @override
  String get syncFirebaseProjectIdLabel => 'Project ID';

  @override
  String get syncFirebaseProjectIdHint => 'ör. pomoflow-12345';

  @override
  String get syncFirebaseApiKeyLabel => 'Web API Key';

  @override
  String get syncFirebaseApiKeyHint => 'ör. AIzaSy...';

  @override
  String get syncFirebaseDialogGuide =>
      'Firebase Console\'da Anonymous Auth\'u açın, Cloud Firestore oluşturun ve depodaki firestore.rules kurallarını yayınlayın.';

  @override
  String get syncFirebaseFieldsRequired =>
      'Project ID ve Web API Key boş bırakılamaz.';

  @override
  String get syncFirebaseSaveAndTest => 'Kaydet ve bağlan';

  @override
  String get syncFirebaseClearAction => 'Bağlantıyı kaldır';

  @override
  String get syncFirebaseSavedNotice =>
      'Firebase yapılandırması kaydedildi; bağlantı test ediliyor.';

  @override
  String get syncFirebaseClearedNotice => 'Firebase yapılandırması kaldırıldı.';

  @override
  String get syncFirebaseEnvBadge =>
      'Derleme yapılandırması (--dart-define) aktif';

  @override
  String get syncConnectedDevicesTitle => 'Bağlı cihazlar';

  @override
  String get syncThisDeviceBadge => 'Bu cihaz';

  @override
  String get syncConnectedDevicesEmpty =>
      'Başka bir cihazı eşleştirdiğinizde burada rastgele adıyla görünecek.';

  @override
  String get syncDeviceRenameTitle => 'Cihaz adını düzenle';

  @override
  String get syncDeviceRenameHint => 'Cihaz adı...';

  @override
  String get syncDeviceRandomizeTooltip => 'Rastgele isim üret';

  @override
  String get syncDeviceRemoveConfirmTitle => 'Cihazı listeden kaldır';

  @override
  String get syncDeviceRemoveConfirmBody =>
      'Bu cihaz bağlı cihazlar listesinden kaldırılacak. Tekrar eşitlenirse yeniden görünebilir.';

  @override
  String syncDeviceLastSeen(String time) {
    return 'Son görülme: $time';
  }

  @override
  String get syncDevicePlatformWindows => 'Windows';

  @override
  String get syncDevicePlatformAndroid => 'Android';

  @override
  String get syncDevicePlatformOther => 'Diğer';

  @override
  String get settingsSectionDesktop => 'Masaüstü';

  @override
  String get settingsCloseToTrayLabel => 'Kapatınca sistem tepsisine küçült';

  @override
  String get settingsCloseToTrayDesc =>
      'Pencere kapatıldığında sayaç arka planda çalışmaya devam eder.';

  @override
  String get trayShowHide => 'Göster / Gizle';

  @override
  String get trayStartFlowtime => 'Flowtime başlat';

  @override
  String get trayStopAndBreak => 'Bitir ve molaya geç';

  @override
  String get trayQuit => 'Çıkış';

  @override
  String notifFocusRunning(String mode) {
    return '$mode devam ediyor';
  }

  @override
  String get notifBreakRunning => 'Mola devam ediyor';

  @override
  String get notifPomodoroDoneTitle => 'Pomodoro tamamlandı';

  @override
  String get notifPomodoroDoneBody =>
      'Mola başladı — bu seansta ne yaptığını not edebilirsin.';

  @override
  String get notifBreakDoneTitle => 'Mola bitti';

  @override
  String get notifBreakDoneBody => 'Yeni bir odak seansına hazırsın.';

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours sa $minutes dk';
  }

  @override
  String durationMinutesOnly(int minutes) {
    return '$minutes dk';
  }

  @override
  String get weekdayMonShort => 'Pzt';

  @override
  String get weekdayTueShort => 'Sal';

  @override
  String get weekdayWedShort => 'Çar';

  @override
  String get weekdayThuShort => 'Per';

  @override
  String get weekdayFriShort => 'Cum';

  @override
  String get weekdaySatShort => 'Cmt';

  @override
  String get weekdaySunShort => 'Paz';
}
