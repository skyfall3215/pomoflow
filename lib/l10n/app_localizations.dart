import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('tr')];

  /// No description provided for @appTitle.
  ///
  /// In tr, this message translates to:
  /// **'Pomoflow'**
  String get appTitle;

  /// No description provided for @navFocus.
  ///
  /// In tr, this message translates to:
  /// **'Odak'**
  String get navFocus;

  /// No description provided for @navWeekly.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık'**
  String get navWeekly;

  /// No description provided for @navSettings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get navSettings;

  /// No description provided for @modeFlowtime.
  ///
  /// In tr, this message translates to:
  /// **'Flowtime'**
  String get modeFlowtime;

  /// No description provided for @modePomodoro.
  ///
  /// In tr, this message translates to:
  /// **'Pomodoro'**
  String get modePomodoro;

  /// No description provided for @phaseFocus.
  ///
  /// In tr, this message translates to:
  /// **'Odak'**
  String get phaseFocus;

  /// No description provided for @phaseBreak.
  ///
  /// In tr, this message translates to:
  /// **'Mola'**
  String get phaseBreak;

  /// No description provided for @phaseLongBreak.
  ///
  /// In tr, this message translates to:
  /// **'Uzun Mola'**
  String get phaseLongBreak;

  /// No description provided for @actionStart.
  ///
  /// In tr, this message translates to:
  /// **'Başlat'**
  String get actionStart;

  /// No description provided for @actionStop.
  ///
  /// In tr, this message translates to:
  /// **'Bitir'**
  String get actionStop;

  /// No description provided for @actionPause.
  ///
  /// In tr, this message translates to:
  /// **'Duraklat'**
  String get actionPause;

  /// No description provided for @actionResume.
  ///
  /// In tr, this message translates to:
  /// **'Devam Et'**
  String get actionResume;

  /// No description provided for @actionSkipBreak.
  ///
  /// In tr, this message translates to:
  /// **'Molayı atla'**
  String get actionSkipBreak;

  /// No description provided for @actionEndBreak.
  ///
  /// In tr, this message translates to:
  /// **'Molayı bitir'**
  String get actionEndBreak;

  /// No description provided for @actionStartNext.
  ///
  /// In tr, this message translates to:
  /// **'Yeni seans'**
  String get actionStartNext;

  /// No description provided for @actionCancel.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get actionCancel;

  /// No description provided for @actionSave.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get actionSave;

  /// No description provided for @actionDone.
  ///
  /// In tr, this message translates to:
  /// **'Tamam'**
  String get actionDone;

  /// No description provided for @actionDelete.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get actionDelete;

  /// No description provided for @actionEdit.
  ///
  /// In tr, this message translates to:
  /// **'Düzenle'**
  String get actionEdit;

  /// No description provided for @actionAdd.
  ///
  /// In tr, this message translates to:
  /// **'Ekle'**
  String get actionAdd;

  /// No description provided for @tagNone.
  ///
  /// In tr, this message translates to:
  /// **'Etiketsiz'**
  String get tagNone;

  /// No description provided for @tagSelectLabel.
  ///
  /// In tr, this message translates to:
  /// **'Etiket'**
  String get tagSelectLabel;

  /// No description provided for @tagAddHint.
  ///
  /// In tr, this message translates to:
  /// **'Yeni etiket adı...'**
  String get tagAddHint;

  /// No description provided for @tagManageAction.
  ///
  /// In tr, this message translates to:
  /// **'Yönet'**
  String get tagManageAction;

  /// No description provided for @tagManageTitle.
  ///
  /// In tr, this message translates to:
  /// **'Etiketleri yönet'**
  String get tagManageTitle;

  /// No description provided for @tagEmptyHint.
  ///
  /// In tr, this message translates to:
  /// **'Henüz etiket yok. Yukarıdan yeni bir etiket ekleyin.'**
  String get tagEmptyHint;

  /// No description provided for @tagRenameHint.
  ///
  /// In tr, this message translates to:
  /// **'Etiket adı...'**
  String get tagRenameHint;

  /// No description provided for @tagDeleteConfirmTitle.
  ///
  /// In tr, this message translates to:
  /// **'Etiketi sil'**
  String get tagDeleteConfirmTitle;

  /// No description provided for @tagDeleteConfirmBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu etiket kaldırılacak; geçmiş seanslarınız korunacaktır.'**
  String get tagDeleteConfirmBody;

  /// No description provided for @flowtimeThresholdsLabel.
  ///
  /// In tr, this message translates to:
  /// **'Sessiz eşikler'**
  String get flowtimeThresholdsLabel;

  /// No description provided for @flowtimeThresholdMinutes.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk'**
  String flowtimeThresholdMinutes(int minutes);

  /// No description provided for @flowtimeBreakSuggestion.
  ///
  /// In tr, this message translates to:
  /// **'Önerilen mola: {minutes} dk'**
  String flowtimeBreakSuggestion(int minutes);

  /// No description provided for @breakAdjustMinus.
  ///
  /// In tr, this message translates to:
  /// **'-2 dk'**
  String get breakAdjustMinus;

  /// No description provided for @breakAdjustPlus.
  ///
  /// In tr, this message translates to:
  /// **'+2 dk'**
  String get breakAdjustPlus;

  /// No description provided for @pomodoroCycleLabel.
  ///
  /// In tr, this message translates to:
  /// **'Döngü {current} / {total}'**
  String pomodoroCycleLabel(int current, int total);

  /// No description provided for @interruptionInternal.
  ///
  /// In tr, this message translates to:
  /// **'İç kesinti'**
  String get interruptionInternal;

  /// No description provided for @interruptionExternal.
  ///
  /// In tr, this message translates to:
  /// **'Dış kesinti'**
  String get interruptionExternal;

  /// No description provided for @interruptionCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} kesinti'**
  String interruptionCount(int count);

  /// No description provided for @voidSessionAction.
  ///
  /// In tr, this message translates to:
  /// **'Seansı iptal et'**
  String get voidSessionAction;

  /// No description provided for @voidSessionDialogTitle.
  ///
  /// In tr, this message translates to:
  /// **'Dış kesinti — seansı iptal et?'**
  String get voidSessionDialogTitle;

  /// No description provided for @voidSessionDialogBody.
  ///
  /// In tr, this message translates to:
  /// **'Pomodoro bölünmezlik ilkesine göre kesilen seans iptal olarak işaretlenir ve tamamlanan odak süresine eklenmez.'**
  String get voidSessionDialogBody;

  /// No description provided for @voidSessionConfirm.
  ///
  /// In tr, this message translates to:
  /// **'İptal olarak işaretle'**
  String get voidSessionConfirm;

  /// No description provided for @voidSessionKeepGoing.
  ///
  /// In tr, this message translates to:
  /// **'Devam et'**
  String get voidSessionKeepGoing;

  /// No description provided for @breakReflectionPrompt.
  ///
  /// In tr, this message translates to:
  /// **'Bu {minutes} dakikada ne yaptın?'**
  String breakReflectionPrompt(int minutes);

  /// No description provided for @breakReflectionHint.
  ///
  /// In tr, this message translates to:
  /// **'Kısa bir not bırak (opsiyonel, 1–2 cümle)...'**
  String get breakReflectionHint;

  /// No description provided for @breakReflectionSaved.
  ///
  /// In tr, this message translates to:
  /// **'Not kaydedildi'**
  String get breakReflectionSaved;

  /// No description provided for @sessionTooShortNotice.
  ///
  /// In tr, this message translates to:
  /// **'1 dakikadan kısa seans kaydedilmedi.'**
  String get sessionTooShortNotice;

  /// No description provided for @weeklyThisWeek.
  ///
  /// In tr, this message translates to:
  /// **'Bu hafta'**
  String get weeklyThisWeek;

  /// No description provided for @weeklyPreviousWeek.
  ///
  /// In tr, this message translates to:
  /// **'Önceki hafta'**
  String get weeklyPreviousWeek;

  /// No description provided for @weeklyNextWeek.
  ///
  /// In tr, this message translates to:
  /// **'Sonraki hafta'**
  String get weeklyNextWeek;

  /// No description provided for @weeklyMetricTotalTime.
  ///
  /// In tr, this message translates to:
  /// **'Toplam Süre'**
  String get weeklyMetricTotalTime;

  /// No description provided for @weeklyMetricSessions.
  ///
  /// In tr, this message translates to:
  /// **'Seans'**
  String get weeklyMetricSessions;

  /// No description provided for @weeklyMetricAvgFlow.
  ///
  /// In tr, this message translates to:
  /// **'Ort. Akış'**
  String get weeklyMetricAvgFlow;

  /// No description provided for @weeklyChartTitle.
  ///
  /// In tr, this message translates to:
  /// **'Günlük Dağılım'**
  String get weeklyChartTitle;

  /// No description provided for @weeklyFilterClear.
  ///
  /// In tr, this message translates to:
  /// **'Filtreyi kaldır'**
  String get weeklyFilterClear;

  /// No description provided for @weeklyEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bu haftada henüz kayıt yok'**
  String get weeklyEmptyTitle;

  /// No description provided for @weeklyEmptySubtitle.
  ///
  /// In tr, this message translates to:
  /// **'İlk odak seansını tamamladığında özet ve notların burada görünecek.'**
  String get weeklyEmptySubtitle;

  /// No description provided for @weeklyReflectionTitle.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık değerlendirme'**
  String get weeklyReflectionTitle;

  /// No description provided for @weeklyReflectionHint.
  ///
  /// In tr, this message translates to:
  /// **'Bu hafta nasıl geçti, gelecek hafta neyi değiştireceksin?'**
  String get weeklyReflectionHint;

  /// No description provided for @weeklyExportTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Dışa aktar'**
  String get weeklyExportTooltip;

  /// No description provided for @weeklyExportCsv.
  ///
  /// In tr, this message translates to:
  /// **'CSV olarak dışa aktar'**
  String get weeklyExportCsv;

  /// No description provided for @weeklyExportMarkdown.
  ///
  /// In tr, this message translates to:
  /// **'Markdown olarak dışa aktar'**
  String get weeklyExportMarkdown;

  /// No description provided for @weeklyExportSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Dışa aktarıldı: {path}'**
  String weeklyExportSuccess(String path);

  /// No description provided for @weeklyExportError.
  ///
  /// In tr, this message translates to:
  /// **'Dışa aktarma başarısız oldu.'**
  String get weeklyExportError;

  /// No description provided for @sessionEditTitle.
  ///
  /// In tr, this message translates to:
  /// **'Seansı düzenle'**
  String get sessionEditTitle;

  /// No description provided for @sessionNoteLabel.
  ///
  /// In tr, this message translates to:
  /// **'Not'**
  String get sessionNoteLabel;

  /// No description provided for @sessionVoidedBadge.
  ///
  /// In tr, this message translates to:
  /// **'İptal'**
  String get sessionVoidedBadge;

  /// No description provided for @sessionDeleteConfirmTitle.
  ///
  /// In tr, this message translates to:
  /// **'Seansı sil'**
  String get sessionDeleteConfirmTitle;

  /// No description provided for @sessionDeleteConfirmBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu odak kaydı haftalık özetten kaldırılacak.'**
  String get sessionDeleteConfirmBody;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In tr, this message translates to:
  /// **'Görünüm'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsThemeLabel.
  ///
  /// In tr, this message translates to:
  /// **'Tema'**
  String get settingsThemeLabel;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In tr, this message translates to:
  /// **'Sıcak Kâğıt'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In tr, this message translates to:
  /// **'Saf Kömür'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeDraculaLight.
  ///
  /// In tr, this message translates to:
  /// **'Dracula Light'**
  String get settingsThemeDraculaLight;

  /// No description provided for @settingsThemeDracula.
  ///
  /// In tr, this message translates to:
  /// **'Dracula'**
  String get settingsThemeDracula;

  /// No description provided for @settingsThemeCatppuccinMocha.
  ///
  /// In tr, this message translates to:
  /// **'Catppuccin Mocha'**
  String get settingsThemeCatppuccinMocha;

  /// No description provided for @settingsThemeCatppuccinLatte.
  ///
  /// In tr, this message translates to:
  /// **'Catppuccin Latte'**
  String get settingsThemeCatppuccinLatte;

  /// No description provided for @settingsThemeNordLight.
  ///
  /// In tr, this message translates to:
  /// **'Nord Light'**
  String get settingsThemeNordLight;

  /// No description provided for @settingsThemeNord.
  ///
  /// In tr, this message translates to:
  /// **'Nord'**
  String get settingsThemeNord;

  /// No description provided for @settingsThemeGruvboxLight.
  ///
  /// In tr, this message translates to:
  /// **'Gruvbox Light'**
  String get settingsThemeGruvboxLight;

  /// No description provided for @settingsThemeGruvboxDark.
  ///
  /// In tr, this message translates to:
  /// **'Gruvbox Dark'**
  String get settingsThemeGruvboxDark;

  /// No description provided for @settingsThemeTokyoNightLight.
  ///
  /// In tr, this message translates to:
  /// **'Tokyo Night Day'**
  String get settingsThemeTokyoNightLight;

  /// No description provided for @settingsThemeTokyoNight.
  ///
  /// In tr, this message translates to:
  /// **'Tokyo Night'**
  String get settingsThemeTokyoNight;

  /// No description provided for @settingsThemeFamilyDefault.
  ///
  /// In tr, this message translates to:
  /// **'Varsayılan'**
  String get settingsThemeFamilyDefault;

  /// No description provided for @settingsThemeFamilyCatppuccin.
  ///
  /// In tr, this message translates to:
  /// **'Catppuccin'**
  String get settingsThemeFamilyCatppuccin;

  /// No description provided for @settingsThemeFamilyDracula.
  ///
  /// In tr, this message translates to:
  /// **'Dracula'**
  String get settingsThemeFamilyDracula;

  /// No description provided for @settingsThemeFamilyNord.
  ///
  /// In tr, this message translates to:
  /// **'Nord'**
  String get settingsThemeFamilyNord;

  /// No description provided for @settingsThemeFamilyGruvbox.
  ///
  /// In tr, this message translates to:
  /// **'Gruvbox'**
  String get settingsThemeFamilyGruvbox;

  /// No description provided for @settingsThemeFamilyTokyoNight.
  ///
  /// In tr, this message translates to:
  /// **'Tokyo Night'**
  String get settingsThemeFamilyTokyoNight;

  /// No description provided for @settingsThemeSystemSummary.
  ///
  /// In tr, this message translates to:
  /// **'{family} · Sistem'**
  String settingsThemeSystemSummary(String family);

  /// No description provided for @settingsThemeModeLabel.
  ///
  /// In tr, this message translates to:
  /// **'Tema modu'**
  String get settingsThemeModeLabel;

  /// No description provided for @settingsThemeTypeAuto.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik'**
  String get settingsThemeTypeAuto;

  /// No description provided for @settingsThemeTypeLight.
  ///
  /// In tr, this message translates to:
  /// **'Açık'**
  String get settingsThemeTypeLight;

  /// No description provided for @settingsThemeTypeDark.
  ///
  /// In tr, this message translates to:
  /// **'Koyu'**
  String get settingsThemeTypeDark;

  /// No description provided for @settingsThemeChangeAction.
  ///
  /// In tr, this message translates to:
  /// **'Tema değiştir'**
  String get settingsThemeChangeAction;

  /// No description provided for @settingsThemePickerTitle.
  ///
  /// In tr, this message translates to:
  /// **'Tema seç'**
  String get settingsThemePickerTitle;

  /// No description provided for @settingsThemeModeLight.
  ///
  /// In tr, this message translates to:
  /// **'Açık'**
  String get settingsThemeModeLight;

  /// No description provided for @settingsThemeModeDark.
  ///
  /// In tr, this message translates to:
  /// **'Koyu'**
  String get settingsThemeModeDark;

  /// No description provided for @settingsAmoledModeLabel.
  ///
  /// In tr, this message translates to:
  /// **'AMOLED modu'**
  String get settingsAmoledModeLabel;

  /// No description provided for @settingsAmoledModeDesc.
  ///
  /// In tr, this message translates to:
  /// **'Saf siyah arka plan ve yanma korumalı kayan saat.'**
  String get settingsAmoledModeDesc;

  /// No description provided for @amoledToggleTooltip.
  ///
  /// In tr, this message translates to:
  /// **'AMOLED modu'**
  String get amoledToggleTooltip;

  /// No description provided for @amoledExitAction.
  ///
  /// In tr, this message translates to:
  /// **'AMOLED modundan çık'**
  String get amoledExitAction;

  /// No description provided for @settingsSectionFlowtime.
  ///
  /// In tr, this message translates to:
  /// **'Flowtime'**
  String get settingsSectionFlowtime;

  /// No description provided for @settingsBreakFormulaLabel.
  ///
  /// In tr, this message translates to:
  /// **'Mola hesabı'**
  String get settingsBreakFormulaLabel;

  /// No description provided for @settingsBreakFormulaRatio20.
  ///
  /// In tr, this message translates to:
  /// **'%20 oran (her 5 dk → 1 dk)'**
  String get settingsBreakFormulaRatio20;

  /// No description provided for @settingsBreakFormulaReadBivens.
  ///
  /// In tr, this message translates to:
  /// **'Zoe Read-Bivens tablosu'**
  String get settingsBreakFormulaReadBivens;

  /// No description provided for @settingsBreakFormulaReadBivensDesc.
  ///
  /// In tr, this message translates to:
  /// **'≤25→5, 25–50→8, 50–90→10, >90→15 dk'**
  String get settingsBreakFormulaReadBivensDesc;

  /// No description provided for @settingsSectionPomodoro.
  ///
  /// In tr, this message translates to:
  /// **'Pomodoro'**
  String get settingsSectionPomodoro;

  /// No description provided for @settingsPomodoroPresetLabel.
  ///
  /// In tr, this message translates to:
  /// **'Süre önayarı'**
  String get settingsPomodoroPresetLabel;

  /// No description provided for @settingsPomodoroCustom.
  ///
  /// In tr, this message translates to:
  /// **'Özel'**
  String get settingsPomodoroCustom;

  /// No description provided for @settingsPomodoroFocusMinutesLabel.
  ///
  /// In tr, this message translates to:
  /// **'Odak süresi (dk)'**
  String get settingsPomodoroFocusMinutesLabel;

  /// No description provided for @settingsPomodoroShortBreakMinutesLabel.
  ///
  /// In tr, this message translates to:
  /// **'Kısa mola (dk)'**
  String get settingsPomodoroShortBreakMinutesLabel;

  /// No description provided for @pomodoroCustomDialogTitle.
  ///
  /// In tr, this message translates to:
  /// **'Pomodoro süresini ayarla'**
  String get pomodoroCustomDialogTitle;

  /// No description provided for @settingsPomodoroLongBreakLabel.
  ///
  /// In tr, this message translates to:
  /// **'Uzun mola (4 döngüde bir)'**
  String get settingsPomodoroLongBreakLabel;

  /// No description provided for @settingsMinutesUnit.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk'**
  String settingsMinutesUnit(int minutes);

  /// No description provided for @settingsSectionSound.
  ///
  /// In tr, this message translates to:
  /// **'Ses'**
  String get settingsSectionSound;

  /// No description provided for @settingsAlarmSoundLabel.
  ///
  /// In tr, this message translates to:
  /// **'Alarm sesi'**
  String get settingsAlarmSoundLabel;

  /// No description provided for @settingsAlarmSoundDesc.
  ///
  /// In tr, this message translates to:
  /// **'Pomodoro veya mola bittiğinde yumuşak zil sesi çalar.'**
  String get settingsAlarmSoundDesc;

  /// No description provided for @settingsAlarmSoundTestAction.
  ///
  /// In tr, this message translates to:
  /// **'Sesi test et'**
  String get settingsAlarmSoundTestAction;

  /// No description provided for @settingsSectionTags.
  ///
  /// In tr, this message translates to:
  /// **'Etiketler'**
  String get settingsSectionTags;

  /// No description provided for @settingsSectionSync.
  ///
  /// In tr, this message translates to:
  /// **'Senkronizasyon (E2EE)'**
  String get settingsSectionSync;

  /// No description provided for @settingsSyncPhase2Note.
  ///
  /// In tr, this message translates to:
  /// **'Uçtan uca şifreli (XChaCha20-Poly1305) cihaz eşleştirme etkin.'**
  String get settingsSyncPhase2Note;

  /// No description provided for @syncStatusIdle.
  ///
  /// In tr, this message translates to:
  /// **'Hazır'**
  String get syncStatusIdle;

  /// No description provided for @syncStatusNotConfigured.
  ///
  /// In tr, this message translates to:
  /// **'Firebase yapılandırılmadı'**
  String get syncStatusNotConfigured;

  /// No description provided for @syncStatusSyncing.
  ///
  /// In tr, this message translates to:
  /// **'Eşitleniyor...'**
  String get syncStatusSyncing;

  /// No description provided for @syncStatusSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Son eşitleme: {time}'**
  String syncStatusSuccess(String time);

  /// No description provided for @syncStatusError.
  ///
  /// In tr, this message translates to:
  /// **'Eşitleme hatası: {message}'**
  String syncStatusError(String message);

  /// No description provided for @syncNowAction.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi eşitle'**
  String get syncNowAction;

  /// No description provided for @syncShowDeviceAction.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihazı göster (QR / Kod)'**
  String get syncShowDeviceAction;

  /// No description provided for @syncPairDeviceAction.
  ///
  /// In tr, this message translates to:
  /// **'Başka cihazı bağla'**
  String get syncPairDeviceAction;

  /// No description provided for @syncScanQrAction.
  ///
  /// In tr, this message translates to:
  /// **'QR kod tara'**
  String get syncScanQrAction;

  /// No description provided for @syncRecoveryCodeLabel.
  ///
  /// In tr, this message translates to:
  /// **'Kurtarma kodu'**
  String get syncRecoveryCodeLabel;

  /// No description provided for @syncRecoveryCodeHint.
  ///
  /// In tr, this message translates to:
  /// **'XXXX-XXXX-XXXX-...'**
  String get syncRecoveryCodeHint;

  /// No description provided for @syncCopyCodeAction.
  ///
  /// In tr, this message translates to:
  /// **'Kodu kopyala'**
  String get syncCopyCodeAction;

  /// No description provided for @syncCodeCopied.
  ///
  /// In tr, this message translates to:
  /// **'Kurtarma kodu panoya kopyalandı.'**
  String get syncCodeCopied;

  /// No description provided for @syncSecurityWarning.
  ///
  /// In tr, this message translates to:
  /// **'Bu QR ve kurtarma kodu tüm şifreli verilerinizi çözer. Ekran görüntüsü almayın ve kimseyle paylaşmayın.'**
  String get syncSecurityWarning;

  /// No description provided for @syncPairConfirmAction.
  ///
  /// In tr, this message translates to:
  /// **'Bağla ve eşitle'**
  String get syncPairConfirmAction;

  /// No description provided for @syncInvalidCode.
  ///
  /// In tr, this message translates to:
  /// **'Geçersiz kurtarma kodu veya QR verisi.'**
  String get syncInvalidCode;

  /// No description provided for @syncPairedSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz eşleştirildi; veriler birleştiriliyor.'**
  String get syncPairedSuccess;

  /// No description provided for @syncFirebaseConfigHint.
  ///
  /// In tr, this message translates to:
  /// **'Senkronizasyonu etkinleştirmek için aşağıdan Firebase Project ID ve Web API Key girin (--dart-define ile de derlenebilir).'**
  String get syncFirebaseConfigHint;

  /// No description provided for @syncConfigureFirebaseAction.
  ///
  /// In tr, this message translates to:
  /// **'Firebase yapılandır'**
  String get syncConfigureFirebaseAction;

  /// No description provided for @syncEditFirebaseAction.
  ///
  /// In tr, this message translates to:
  /// **'Firebase ayarları'**
  String get syncEditFirebaseAction;

  /// No description provided for @syncFirebaseDialogTitle.
  ///
  /// In tr, this message translates to:
  /// **'Firebase Spark Yapılandırması'**
  String get syncFirebaseDialogTitle;

  /// No description provided for @syncFirebaseProjectIdLabel.
  ///
  /// In tr, this message translates to:
  /// **'Project ID'**
  String get syncFirebaseProjectIdLabel;

  /// No description provided for @syncFirebaseProjectIdHint.
  ///
  /// In tr, this message translates to:
  /// **'ör. pomoflow-12345'**
  String get syncFirebaseProjectIdHint;

  /// No description provided for @syncFirebaseApiKeyLabel.
  ///
  /// In tr, this message translates to:
  /// **'Web API Key'**
  String get syncFirebaseApiKeyLabel;

  /// No description provided for @syncFirebaseApiKeyHint.
  ///
  /// In tr, this message translates to:
  /// **'ör. AIzaSy...'**
  String get syncFirebaseApiKeyHint;

  /// No description provided for @syncFirebaseDialogGuide.
  ///
  /// In tr, this message translates to:
  /// **'Firebase Console\'da Anonymous Auth\'u açın, Cloud Firestore oluşturun ve depodaki firestore.rules kurallarını yayınlayın.'**
  String get syncFirebaseDialogGuide;

  /// No description provided for @syncFirebaseFieldsRequired.
  ///
  /// In tr, this message translates to:
  /// **'Project ID ve Web API Key boş bırakılamaz.'**
  String get syncFirebaseFieldsRequired;

  /// No description provided for @syncFirebaseSaveAndTest.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet ve bağlan'**
  String get syncFirebaseSaveAndTest;

  /// No description provided for @syncFirebaseClearAction.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantıyı kaldır'**
  String get syncFirebaseClearAction;

  /// No description provided for @syncFirebaseSavedNotice.
  ///
  /// In tr, this message translates to:
  /// **'Firebase yapılandırması kaydedildi; bağlantı test ediliyor.'**
  String get syncFirebaseSavedNotice;

  /// No description provided for @syncFirebaseClearedNotice.
  ///
  /// In tr, this message translates to:
  /// **'Firebase yapılandırması kaldırıldı.'**
  String get syncFirebaseClearedNotice;

  /// No description provided for @syncFirebaseEnvBadge.
  ///
  /// In tr, this message translates to:
  /// **'Derleme yapılandırması (--dart-define) aktif'**
  String get syncFirebaseEnvBadge;

  /// No description provided for @syncConnectedDevicesTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı cihazlar'**
  String get syncConnectedDevicesTitle;

  /// No description provided for @syncThisDeviceBadge.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihaz'**
  String get syncThisDeviceBadge;

  /// No description provided for @syncConnectedDevicesEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Başka bir cihazı eşleştirdiğinizde burada rastgele adıyla görünecek.'**
  String get syncConnectedDevicesEmpty;

  /// No description provided for @syncDeviceRenameTitle.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz adını düzenle'**
  String get syncDeviceRenameTitle;

  /// No description provided for @syncDeviceRenameHint.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz adı...'**
  String get syncDeviceRenameHint;

  /// No description provided for @syncDeviceRandomizeTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Rastgele isim üret'**
  String get syncDeviceRandomizeTooltip;

  /// No description provided for @syncDeviceRemoveConfirmTitle.
  ///
  /// In tr, this message translates to:
  /// **'Cihazı listeden kaldır'**
  String get syncDeviceRemoveConfirmTitle;

  /// No description provided for @syncDeviceRemoveConfirmBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihaz bağlı cihazlar listesinden kaldırılacak. Tekrar eşitlenirse yeniden görünebilir.'**
  String get syncDeviceRemoveConfirmBody;

  /// No description provided for @syncDeviceLastSeen.
  ///
  /// In tr, this message translates to:
  /// **'Son görülme: {time}'**
  String syncDeviceLastSeen(String time);

  /// No description provided for @syncDevicePlatformWindows.
  ///
  /// In tr, this message translates to:
  /// **'Windows'**
  String get syncDevicePlatformWindows;

  /// No description provided for @syncDevicePlatformAndroid.
  ///
  /// In tr, this message translates to:
  /// **'Android'**
  String get syncDevicePlatformAndroid;

  /// No description provided for @syncDevicePlatformOther.
  ///
  /// In tr, this message translates to:
  /// **'Diğer'**
  String get syncDevicePlatformOther;

  /// No description provided for @settingsSectionDesktop.
  ///
  /// In tr, this message translates to:
  /// **'Masaüstü'**
  String get settingsSectionDesktop;

  /// No description provided for @settingsCloseToTrayLabel.
  ///
  /// In tr, this message translates to:
  /// **'Kapatınca sistem tepsisine küçült'**
  String get settingsCloseToTrayLabel;

  /// No description provided for @settingsCloseToTrayDesc.
  ///
  /// In tr, this message translates to:
  /// **'Pencere kapatıldığında sayaç arka planda çalışmaya devam eder.'**
  String get settingsCloseToTrayDesc;

  /// No description provided for @trayShowHide.
  ///
  /// In tr, this message translates to:
  /// **'Göster / Gizle'**
  String get trayShowHide;

  /// No description provided for @trayStartFlowtime.
  ///
  /// In tr, this message translates to:
  /// **'Flowtime başlat'**
  String get trayStartFlowtime;

  /// No description provided for @trayStopAndBreak.
  ///
  /// In tr, this message translates to:
  /// **'Bitir ve molaya geç'**
  String get trayStopAndBreak;

  /// No description provided for @trayQuit.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış'**
  String get trayQuit;

  /// No description provided for @notifFocusRunning.
  ///
  /// In tr, this message translates to:
  /// **'{mode} devam ediyor'**
  String notifFocusRunning(String mode);

  /// No description provided for @notifBreakRunning.
  ///
  /// In tr, this message translates to:
  /// **'Mola devam ediyor'**
  String get notifBreakRunning;

  /// No description provided for @notifPomodoroDoneTitle.
  ///
  /// In tr, this message translates to:
  /// **'Pomodoro tamamlandı'**
  String get notifPomodoroDoneTitle;

  /// No description provided for @notifPomodoroDoneBody.
  ///
  /// In tr, this message translates to:
  /// **'Mola başladı — bu seansta ne yaptığını not edebilirsin.'**
  String get notifPomodoroDoneBody;

  /// No description provided for @notifBreakDoneTitle.
  ///
  /// In tr, this message translates to:
  /// **'Mola bitti'**
  String get notifBreakDoneTitle;

  /// No description provided for @notifBreakDoneBody.
  ///
  /// In tr, this message translates to:
  /// **'Yeni bir odak seansına hazırsın.'**
  String get notifBreakDoneBody;

  /// No description provided for @durationHoursMinutes.
  ///
  /// In tr, this message translates to:
  /// **'{hours} sa {minutes} dk'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @durationMinutesOnly.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk'**
  String durationMinutesOnly(int minutes);

  /// No description provided for @weekdayMonShort.
  ///
  /// In tr, this message translates to:
  /// **'Pzt'**
  String get weekdayMonShort;

  /// No description provided for @weekdayTueShort.
  ///
  /// In tr, this message translates to:
  /// **'Sal'**
  String get weekdayTueShort;

  /// No description provided for @weekdayWedShort.
  ///
  /// In tr, this message translates to:
  /// **'Çar'**
  String get weekdayWedShort;

  /// No description provided for @weekdayThuShort.
  ///
  /// In tr, this message translates to:
  /// **'Per'**
  String get weekdayThuShort;

  /// No description provided for @weekdayFriShort.
  ///
  /// In tr, this message translates to:
  /// **'Cum'**
  String get weekdayFriShort;

  /// No description provided for @weekdaySatShort.
  ///
  /// In tr, this message translates to:
  /// **'Cmt'**
  String get weekdaySatShort;

  /// No description provided for @weekdaySunShort.
  ///
  /// In tr, this message translates to:
  /// **'Paz'**
  String get weekdaySunShort;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
