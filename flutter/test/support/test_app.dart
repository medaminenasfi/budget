// Shared harness for widget and journey tests: the real app shell on an
// isolated in-memory database, with platform plugins stubbed.
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_budget_manager/core/l10n.dart';
import 'package:smart_budget_manager/data/local/database.dart';
import 'package:smart_budget_manager/logic/budget_providers.dart';
import 'package:smart_budget_manager/presentation/shell/main_shell.dart';
import 'package:smart_budget_manager/presentation/widgets/ui_kit.dart';

const testUserId = 1;

/// Stubs the plugins the app touches (secure storage, biometrics,
/// notifications) so widget tests run without a device. Returns the fake
/// secure storage; by default it holds a session for [testUserId].
Map<String, String> stubPlugins({
  Map<String, String>? secureStorage,
  Map<String, Object> prefs = const {},
}) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  SharedPreferences.setMockInitialValues(prefs);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final secure =
      secureStorage ?? <String, String>{'session_user_id': '$testUserId'};
  messenger.setMockMethodCallHandler(
    const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
    (call) async {
      final args = (call.arguments as Map?) ?? {};
      final key = args['key'] as String?;
      switch (call.method) {
        case 'read':
          return secure[key];
        case 'write':
          secure[key!] = args['value'] as String;
          return null;
        case 'delete':
          secure.remove(key);
          return null;
        case 'containsKey':
          return secure.containsKey(key);
        case 'readAll':
          return secure;
        default:
          return null;
      }
    },
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/local_auth'),
    (call) async =>
        call.method == 'getAvailableBiometrics' ? <String>[] : false,
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('dexterous.com/flutter/local_notifications'),
    (call) async => null,
  );
  return secure;
}

bool _fontsLoaded = false;

/// Loads the real Manrope and Material Icons fonts so layouts (and
/// overflows) match the device instead of the square test font.
Future<void> loadAppFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  // On a real device the bundled fonts are already available.
  if (!File('assets/fonts/Manrope-400.ttf').existsSync()) return;
  final manrope = FontLoader('Manrope');
  for (final weight in [400, 500, 600, 700, 800]) {
    final bytes = File('assets/fonts/Manrope-$weight.ttf').readAsBytesSync();
    manrope.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await manrope.load();
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons = File('$root/bin/cache/artifacts/material_fonts/'
        'materialicons-regular.otf');
    if (icons.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
      await loader.load();
    }
  }
}

/// The user's (real) database and the separate demo database, in memory.
class TestDatabases {
  TestDatabases()
      : real = AppDatabase(NativeDatabase.memory()),
        demo = AppDatabase.demo(NativeDatabase.memory());

  final AppDatabase real;
  final AppDatabase demo;

  Future<UserProfile> createUser() async {
    await real.seedCategories();
    await real.into(real.userProfiles).insert(
          UserProfilesCompanion.insert(
            name: 'Lina Haddad',
            email: 'lina.test@example.com',
            createdAt: DateTime(2026, 1, 1),
          ),
        );
    return (real.select(real.userProfiles)).getSingle();
  }

  Future<void> close() async {
    await real.close();
    await demo.close();
  }
}

/// Sets a logical screen size for the test (e.g. 390×844).
void setScreen(WidgetTester tester, Size logical, {double ratio = 3}) {
  // On a device (integration tests) the real screen size is used.
  if (tester.binding is! AutomatedTestWidgetsFlutterBinding) return;
  tester.view.devicePixelRatio = ratio;
  tester.view.physicalSize = logical * ratio;
  addTearDown(tester.view.reset);
}

/// Pumps the real [MainShell] with the given databases.
Future<void> pumpShell(
  WidgetTester tester,
  TestDatabases dbs,
  UserProfile user, {
  bool demoMode = false,
  ThemeMode themeMode = ThemeMode.light,
  List<Override> overrides = const [],
  Widget home = const MainShell(),
  String locale = 'en',
}) async {
  await tester.runAsync(loadAppFonts);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        demoModeProvider.overrideWith((ref) => demoMode),
        databaseProvider.overrideWith(
            (ref) => ref.watch(demoModeProvider) ? dbs.demo : dbs.real),
        currentUserProvider.overrideWith((ref) => user),
        ...overrides,
      ],
      child: Consumer(
        builder: (context, ref, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: themeMode,
          // Same tablet frame as the real app (main.dart).
          builder: (context, child) => ResponsiveFrame(child: child!),
          home: home,
        ),
      ),
    ),
  );
  await settle(tester);
}

/// Lets database futures and animations finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

/// Pumps until [finder] matches, for steps that wait on real work (password
/// hashing, database I/O) that may be slow on a device. Fails after
/// [timeout] instead of hanging.
Future<void> waitFor(WidgetTester tester, Finder finder,
    {Duration timeout = const Duration(seconds: 20)}) async {
  final end = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      final texts = find
          .byType(Text)
          .evaluate()
          .map((e) => (e.widget as Text).data)
          .whereType<String>()
          .join(' | ');
      final screens = find
          .byWidgetPredicate((w) => w.runtimeType.toString().endsWith('Screen') ||
              w is MainShell ||
              w is CircularProgressIndicator ||
              w is ErrorWidget)
          .evaluate()
          .map((e) => e.widget.runtimeType)
          .toSet();
      throw TestFailure('Timed out after $timeout waiting for $finder. '
          'On screen: $texts; widgets: $screens; '
          'exception: ${tester.takeException()}');
    }
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await settle(tester);
}

/// Taps the bottom-navigation destination labelled [label].
Future<void> openTab(WidgetTester tester, String label) async {
  final inNav = find.descendant(
    of: find.byType(AppBottomNavigation),
    matching: find.text(label),
  );
  if (inNav.evaluate().isNotEmpty) {
    await tester.tap(inNav);
  } else {
    // Compact layout shows unselected destinations as icons with tooltips.
    await tester.tap(find.descendant(
        of: find.byType(AppBottomNavigation), matching: find.byTooltip(label)));
  }
  await settle(tester);
}

/// Enters [text] into the text field labelled [label].
Future<void> enterField(WidgetTester tester, String label, String text) async {
  await tester.enterText(find.widgetWithText(TextField, label), text);
  await tester.pump();
}
