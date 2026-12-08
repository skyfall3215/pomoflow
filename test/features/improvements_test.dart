import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pomoflow/app.dart';
import 'package:pomoflow/core/clock/clock.dart';
import 'package:pomoflow/core/theme/pomoflow_tokens.dart';
import 'package:pomoflow/data/db/app_database.dart';
import 'package:pomoflow/data/providers.dart';
import 'package:pomoflow/data/settings/app_settings.dart';
import 'package:pomoflow/data/settings/settings_repository.dart';
import 'package:pomoflow/data/sync/synced_device.dart';
import 'package:pomoflow/features/timer/domain/timer_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedClock extends Clock {
  _FixedClock(this._nowUtc);
  final DateTime _nowUtc;

  @override
  DateTime nowUtc() => _nowUtc;

  @override
  DateTime nowLocal() => _nowUtc.toLocal();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr');
  });

  testWidgets('Main-screen tag manager: add, rename, select, delete, and none in Settings',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final clock = _FixedClock(DateTime.utc(2026, 12, 8, 12, 0, 0));
    addTearDown(db.close);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PomoflowApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open Tag Manager from FocusScreen
    expect(find.byKey(const Key('manage_tags_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('manage_tags_button')));
    await tester.pumpAndSettle();

    // Add new tag
    await tester.enterText(
      find.byKey(const Key('tag_manager_input')),
      'Kodlama',
    );
    await tester.tap(find.byKey(const Key('tag_manager_add_button')));
    await tester.pumpAndSettle();

    final createdTag = (await db.getActiveTags())
        .firstWhere((t) => t.name == 'Kodlama');

    // Rename the tag
    await tester.tap(find.byKey(Key('tag_edit_${createdTag.id}')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(Key('tag_edit_input_${createdTag.id}')),
      'Derin Odak',
    );
    await tester.tap(find.byKey(Key('tag_edit_save_${createdTag.id}')));
    await tester.pumpAndSettle();

    expect(find.text('Derin Odak'), findsWidgets);

    // Close dialog
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();

    // Select the renamed tag on the main screen
    await tester.tap(find.text('Derin Odak'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).selectedTagId, createdTag.id);
    expect(container.read(timerControllerProvider).tagId, createdTag.id);

    // Re-open manager and delete the selected tag
    await tester.tap(find.byKey(const Key('manage_tags_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('tag_delete_${createdTag.id}')));
    await tester.pumpAndSettle();

    // Confirm deletion
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();

    expect(container.read(settingsProvider).selectedTagId, isNull);
    expect(container.read(timerControllerProvider).tagId, isNull);

    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();

    expect(find.text('Derin Odak'), findsNothing);

    // Verify Settings screen does not have the old Etiketler section
    await tester.tap(find.byKey(const Key('nav_tab_2')));
    await tester.pumpAndSettle();
    expect(find.text('ETİKETLER'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  test('Legacy theme migration, family tokens, and contrast-safe helpers',
      () async {
    // Legacy v1: theme_mode only
    SharedPreferences.setMockInitialValues({'settings.theme_mode': 'dark'});
    var prefs = await SharedPreferences.getInstance();
    var loaded = SettingsRepository(prefs).load();
    expect(loaded.themeFamily, AppThemeFamily.defaultTheme);
    expect(loaded.themeMode, ThemeMode.dark);
    expect(loaded.themePreset, AppThemePreset.pureCharcoal);

    // Legacy v2: theme_preset only (Dracula, Catppuccin Mocha/Latte, Nord, Gruvbox, Tokyo Night, System)
    for (final (legacyKey, expectedFamily, expectedMode) in [
      ('dracula', AppThemeFamily.dracula, ThemeMode.dark),
      ('catppuccin_mocha', AppThemeFamily.catppuccin, ThemeMode.dark),
      ('catppuccin_latte', AppThemeFamily.catppuccin, ThemeMode.light),
      ('nord', AppThemeFamily.nord, ThemeMode.dark),
      ('gruvbox_dark', AppThemeFamily.gruvbox, ThemeMode.dark),
      ('tokyo_night', AppThemeFamily.tokyoNight, ThemeMode.dark),
      ('warm_paper', AppThemeFamily.defaultTheme, ThemeMode.light),
      ('pure_charcoal', AppThemeFamily.defaultTheme, ThemeMode.dark),
      ('system', AppThemeFamily.defaultTheme, ThemeMode.system),
    ]) {
      SharedPreferences.setMockInitialValues({
        'settings.theme_preset': legacyKey,
      });
      prefs = await SharedPreferences.getInstance();
      loaded = SettingsRepository(prefs).load();
      expect(loaded.themeFamily, expectedFamily, reason: 'legacy $legacyKey');
      expect(loaded.themeMode, expectedMode, reason: 'legacy $legacyKey');
    }

    // Round-trip persistence of non-default family in ThemeMode.system
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final repo = SettingsRepository(prefs);
    await repo.save(
      const AppSettings(
        themeFamily: AppThemeFamily.dracula,
        themeMode: ThemeMode.system,
      ),
    );
    loaded = repo.load();
    expect(loaded.themeFamily, AppThemeFamily.dracula);
    expect(loaded.themeMode, ThemeMode.system);
    expect(loaded.effectivePreset(Brightness.light), AppThemePreset.draculaLight);
    expect(loaded.effectivePreset(Brightness.dark), AppThemePreset.dracula);

    // Every theme family has distinct light and dark tokens with proper brightness
    for (final family in AppThemeFamily.values) {
      final (lightTokens, darkTokens) = PomoflowTokens.resolveFamily(family);
      final (resolvedLight, lightBrightness) =
          PomoflowTokens.resolvePreset(family.lightPreset);
      final (resolvedDark, darkBrightness) =
          PomoflowTokens.resolvePreset(family.darkPreset);
      expect(resolvedLight, same(lightTokens));
      expect(resolvedDark, same(darkTokens));
      expect(lightBrightness, Brightness.light);
      expect(darkBrightness, Brightness.dark);
      expect(lightTokens.bg, isNot(darkTokens.bg));
    }

    // Catppuccin Latte colors must remain completely untouched
    expect(PomoflowTokens.catppuccinLatte.bg, const Color(0xFFEFF1F5));
    expect(PomoflowTokens.catppuccinLatte.surface, const Color(0xFFFFFFFF));
    expect(PomoflowTokens.catppuccinLatte.surface2, const Color(0xFFE6E9EF));
    expect(PomoflowTokens.catppuccinLatte.border, const Color(0xFFCCD0DA));
    expect(PomoflowTokens.catppuccinLatte.text, const Color(0xFF4C4F69));
    expect(PomoflowTokens.catppuccinLatte.muted, const Color(0xFF6C6F85));
    expect(PomoflowTokens.catppuccinLatte.focus, const Color(0xFFFE640B));
    expect(PomoflowTokens.catppuccinLatte.breakAccent, const Color(0xFF40A02B));
    expect(PomoflowTokens.catppuccinLatte.danger, const Color(0xFFD20F39));

    // Pastel Catppuccin Mocha accents require dark foreground text for readability
    expect(
      PomoflowTokens.catppuccinMocha.onColor(PomoflowTokens.catppuccinMocha.focus),
      const Color(0xFF141413),
    );
    expect(
      PomoflowTokens.catppuccinMocha
          .onColor(PomoflowTokens.catppuccinMocha.breakAccent),
      const Color(0xFF141413),
    );
    // Darker accents require white foreground text
    expect(
      PomoflowTokens.light.onColor(PomoflowTokens.light.focus),
      const Color(0xFFFFFFFF),
    );

    // WCAG contrast checks for all new light palettes
    double contrastRatio(Color a, Color b) {
      final la = a.computeLuminance();
      final lb = b.computeLuminance();
      final lighter = la > lb ? la : lb;
      final darker = la > lb ? lb : la;
      return (lighter + 0.05) / (darker + 0.05);
    }

    for (final tokens in [
      PomoflowTokens.draculaLight,
      PomoflowTokens.nordLight,
      PomoflowTokens.gruvboxLight,
      PomoflowTokens.tokyoNightLight,
    ]) {
      expect(contrastRatio(tokens.text, tokens.bg), greaterThanOrEqualTo(7.0));
      expect(
        contrastRatio(tokens.text, tokens.surface),
        greaterThanOrEqualTo(7.0),
      );
      expect(contrastRatio(tokens.muted, tokens.bg), greaterThanOrEqualTo(4.5));
      expect(
        contrastRatio(tokens.onColor(tokens.focus), tokens.focus),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrastRatio(tokens.onColor(tokens.breakAccent), tokens.breakAccent),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrastRatio(tokens.onColor(tokens.danger), tokens.danger),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  testWidgets(
      'Theme preset selection and Light/Dark/System switching preserve theme family',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appDatabaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PomoflowApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav_tab_2')));
    await tester.pumpAndSettle();

    // Open dedicated ThemePickerScreen
    await tester.tap(find.byKey(const Key('open_theme_picker_button')));
    await tester.pumpAndSettle();

    // Select Dracula (Dark)
    final draculaCard = find.byKey(const Key('theme_preset_dracula'));
    await tester.scrollUntilVisible(
      draculaCard,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(draculaCard);
    await tester.pumpAndSettle();

    var matApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(matApp.themeMode, ThemeMode.dark);
    expect(matApp.theme?.scaffoldBackgroundColor, PomoflowTokens.draculaLight.bg);
    expect(matApp.darkTheme?.scaffoldBackgroundColor, PomoflowTokens.dracula.bg);
    expect(
      SettingsRepository(prefs).load().themeFamily,
      AppThemeFamily.dracula,
    );
    expect(SettingsRepository(prefs).load().themePreset, AppThemePreset.dracula);

    // Pop back to SettingsScreen and switch Light <-> Dark <-> System while on Dracula
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    final quickSegment = find.byKey(const Key('quick_theme_mode_segment'));
    expect(quickSegment, findsOneWidget);

    // Tap Açık -> MUST stay on Dracula (Dracula Light), NOT reset to Default!
    await tester.tap(
      find.descendant(of: quickSegment, matching: find.text('Açık')),
    );
    await tester.pumpAndSettle();
    matApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(matApp.themeMode, ThemeMode.light);
    expect(matApp.theme?.scaffoldBackgroundColor, PomoflowTokens.draculaLight.bg);
    expect(
      SettingsRepository(prefs).load().themeFamily,
      AppThemeFamily.dracula,
    );
    expect(
      SettingsRepository(prefs).load().themePreset,
      AppThemePreset.draculaLight,
    );

    // Tap Koyu -> MUST stay on Dracula (Dark), NOT reset to Pure Charcoal!
    await tester.tap(
      find.descendant(of: quickSegment, matching: find.text('Koyu')),
    );
    await tester.pumpAndSettle();
    matApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(matApp.themeMode, ThemeMode.dark);
    expect(matApp.darkTheme?.scaffoldBackgroundColor, PomoflowTokens.dracula.bg);
    expect(
      SettingsRepository(prefs).load().themeFamily,
      AppThemeFamily.dracula,
    );
    expect(SettingsRepository(prefs).load().themePreset, AppThemePreset.dracula);

    // Tap Sistem -> MUST stay on Dracula with Light=draculaLight, Dark=dracula!
    await tester.tap(
      find.descendant(of: quickSegment, matching: find.text('Sistem')),
    );
    await tester.pumpAndSettle();
    matApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(matApp.themeMode, ThemeMode.system);
    expect(matApp.theme?.scaffoldBackgroundColor, PomoflowTokens.draculaLight.bg);
    expect(matApp.darkTheme?.scaffoldBackgroundColor, PomoflowTokens.dracula.bg);
    expect(
      SettingsRepository(prefs).load().themeFamily,
      AppThemeFamily.dracula,
    );
    expect(SettingsRepository(prefs).load().themeMode, ThemeMode.system);

    // Re-open picker and test Catppuccin Mocha -> Açık -> Catppuccin Latte -> Koyu -> Mocha
    await tester.tap(find.byKey(const Key('open_theme_picker_button')));
    await tester.pumpAndSettle();

    final mochaCard = find.byKey(const Key('theme_preset_catppuccin_mocha'));
    await tester.scrollUntilVisible(
      mochaCard,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(mochaCard);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(of: quickSegment, matching: find.text('Açık')),
    );
    await tester.pumpAndSettle();
    expect(
      SettingsRepository(prefs).load().themeFamily,
      AppThemeFamily.catppuccin,
    );
    expect(
      SettingsRepository(prefs).load().themePreset,
      AppThemePreset.catppuccinLatte,
    );

    await tester.tap(
      find.descendant(of: quickSegment, matching: find.text('Koyu')),
    );
    await tester.pumpAndSettle();
    expect(
      SettingsRepository(prefs).load().themeFamily,
      AppThemeFamily.catppuccin,
    );
    expect(
      SettingsRepository(prefs).load().themePreset,
      AppThemePreset.catppuccinMocha,
    );

    // Verify all remaining families preserve family across Light/Dark/System
    final settingsCtrl = container.read(settingsProvider.notifier);
    for (final family in AppThemeFamily.values) {
      await settingsCtrl.setThemePreset(family.darkPreset);
      await tester.pumpAndSettle();

      await settingsCtrl.setThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).themeFamily, family);
      expect(container.read(settingsProvider).themePreset, family.lightPreset);

      await settingsCtrl.setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).themeFamily, family);
      expect(container.read(settingsProvider).themePreset, family.darkPreset);

      await settingsCtrl.setThemeMode(ThemeMode.system);
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).themeFamily, family);
      expect(container.read(settingsProvider).themeMode, ThemeMode.system);
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets(
      'SyncSection shows random local device name, randomizes, renames, and removes remote device',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final clock = _FixedClock(DateTime.utc(2026, 12, 8, 12, 0, 0));
    addTearDown(db.close);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PomoflowApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav_tab_2')));
    await tester.pumpAndSettle();

    final localTile = find.byKey(const Key('local_device_tile'));
    await tester.scrollUntilVisible(
      localTile,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(localTile, findsOneWidget);

    final initialName = container.read(deviceRegistryProvider).localDevice.name;
    expect(initialName.split(' ').length, 2);
    expect(
      find.descendant(of: localTile, matching: find.text(initialName)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: localTile, matching: find.text('Bu cihaz')),
      findsOneWidget,
    );

    // Randomize local device name
    final randomizeBtn = find.byKey(const Key('randomize_device_name_button'));
    await tester.ensureVisible(randomizeBtn);
    await tester.tap(randomizeBtn);
    await tester.pumpAndSettle();

    final randomizedName =
        container.read(deviceRegistryProvider).localDevice.name;
    expect(randomizedName, isNot(initialName));
    expect(randomizedName.split(' ').length, 2);
    expect(
      find.descendant(of: localTile, matching: find.text(randomizedName)),
      findsOneWidget,
    );

    // Rename local device via dialog
    final renameBtn = find.byKey(const Key('rename_device_button'));
    await tester.tap(renameBtn);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('rename_device_input')),
      'Ofis Dizüstü',
    );
    await tester.tap(find.byKey(const Key('rename_device_save_button')));
    await tester.pumpAndSettle();

    expect(
      container.read(deviceRegistryProvider).localDevice.name,
      'Ofis Dizüstü',
    );
    expect(
      find.descendant(of: localTile, matching: find.text('Ofis Dizüstü')),
      findsOneWidget,
    );

    // Remote device appears and can be removed after confirmation
    await container.read(deviceRegistryProvider.notifier).mergeRemoteDevice(
          SyncedDevice(
            id: 'remote-phone-1',
            name: 'Kızıl Tilki',
            platform: 'android',
            lastSeenAtMs: DateTime.utc(2026, 12, 8, 11, 45).millisecondsSinceEpoch,
            updatedAtMs: DateTime.utc(2026, 12, 8, 11, 45).millisecondsSinceEpoch,
          ),
        );
    await tester.pumpAndSettle();

    expect(find.text('Kızıl Tilki'), findsOneWidget);
    final removeBtn = find.byKey(const Key('remove_device_remote-phone-1'));
    await tester.scrollUntilVisible(
      removeBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(removeBtn);
    await tester.tap(removeBtn);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();

    expect(find.text('Kızıl Tilki'), findsNothing);
    expect(container.read(deviceRegistryProvider).remoteDevices, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  test('In-app Firebase config updates firebaseConfigProvider and clears cleanly',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(firebaseConfigProvider).isConfigured, isFalse);

    await container.read(settingsProvider.notifier).setFirebaseConfig(
          projectId: 'pomoflow-demo',
          apiKey: 'AIzaDemoKey123',
        );

    final active = container.read(firebaseConfigProvider);
    expect(active.isConfigured, isTrue);
    expect(active.projectId, 'pomoflow-demo');
    expect(active.apiKey, 'AIzaDemoKey123');
    expect(SettingsRepository(prefs).load().firebaseProjectId, 'pomoflow-demo');

    await container.read(settingsProvider.notifier).setFirebaseConfig(
          projectId: null,
          apiKey: null,
        );
    expect(container.read(firebaseConfigProvider).isConfigured, isFalse);
  });
}
