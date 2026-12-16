import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/notification_service.dart';
import '../data/local/database.dart';
import '../data/models/default_categories.dart';
import '../data/repositories/backup_repository.dart';
import '../data/repositories/budget_repository.dart';
import '../data/repositories/report_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../l10n/generated/app_localizations.dart';

// ---------------------------------------------------------------------------
// Core infrastructure
// ---------------------------------------------------------------------------

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  return BudgetRepository(ref.watch(databaseProvider));
});

final backupRepositoryProvider = Provider<BackupRepository>((ref) {
  return BackupRepository(ref.watch(databaseProvider));
});

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepository(ref.watch(databaseProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(databaseProvider));
});

final localAuthRepositoryProvider = Provider<LocalAuthRepository>((ref) {
  return LocalAuthRepository(
    ref.watch(databaseProvider),
    ref.watch(settingsRepositoryProvider),
  );
});

final googleAuthRepositoryProvider = Provider<GoogleAuthRepository>((ref) {
  return GoogleAuthRepository(
    ref.watch(databaseProvider),
    ref.watch(settingsRepositoryProvider),
  );
});

final biometricRepositoryProvider = Provider<BiometricRepository>((ref) {
  return BiometricRepository();
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

// ---------------------------------------------------------------------------
// Auth & Session
// ---------------------------------------------------------------------------

/// Holds the currently authenticated user profile. Null means not logged in.
final currentUserProvider = StateProvider<UserProfile?>((ref) => null);

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(currentUserProvider) != null;
});

final biometricAvailableProvider = FutureProvider<bool>((ref) async {
  return ref.watch(biometricRepositoryProvider).isAvailable();
});

class BiometricEnabledNotifier extends StateNotifier<bool> {
  BiometricEnabledNotifier(this._settings) : super(false) {
    _load();
  }

  final SettingsRepository _settings;

  Future<void> _load() async {
    state = await _settings.isBiometricEnabled();
  }

  Future<void> setEnabled(bool enabled) async {
    await _settings.setBiometricEnabled(enabled);
    state = enabled;
  }
}

final biometricEnabledProvider =
    StateNotifierProvider<BiometricEnabledNotifier, bool>((ref) {
  return BiometricEnabledNotifier(ref.watch(settingsRepositoryProvider));
});

// ---------------------------------------------------------------------------
// App lock (Phase 6 — PIN / biometric lock)
// ---------------------------------------------------------------------------

class PinEnabledNotifier extends StateNotifier<bool> {
  PinEnabledNotifier(this._settings) : super(false) {
    _load();
  }

  final SettingsRepository _settings;

  Future<void> _load() async {
    state = await _settings.hasPin();
  }

  Future<void> setPin(String pin) async {
    await _settings.setPin(pin);
    state = true;
  }

  Future<void> clearPin() async {
    await _settings.clearPin();
    state = false;
  }
}

final pinEnabledProvider =
    StateNotifierProvider<PinEnabledNotifier, bool>((ref) {
  return PinEnabledNotifier(ref.watch(settingsRepositoryProvider));
});

/// True while the lock screen must cover the app.
final appLockedProvider = StateProvider<bool>((ref) => false);

/// Whether a lock (PIN or biometric) is configured.
Future<bool> isAppLockConfigured(SettingsRepository settings) async {
  return await settings.hasPin() || await settings.isBiometricEnabled();
}

// ---------------------------------------------------------------------------
// Currency — global setting that drives all formatAmount() calls
// ---------------------------------------------------------------------------

/// Holds the active display currency (e.g. "TND", "EUR").
class _CurrencyNotifier extends StateNotifier<String> {
  _CurrencyNotifier() : super('TND') {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getString('app_currency') ?? 'TND';
  }

  Future<void> setCurrency(String currency) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_currency', currency);
    state = currency;
  }
}

final appCurrencyProvider =
    StateNotifierProvider<_CurrencyNotifier, String>((ref) {
  return _CurrencyNotifier();
});

/// Latest "1 currency = X TND" rates, used to show TND totals in the display
/// currency. Kept as a plain cache so formatting stays synchronous.
final Map<String, double> _displayRates = {};

void updateDisplayRates(Iterable<ExchangeRate> rates) {
  _displayRates
    ..clear()
    ..addEntries(rates.map((rate) => MapEntry(rate.targetCurrency, rate.rate)));
}

/// Whether a rate is stored for [currency] (TND never needs one).
bool hasRateFor(String currency) =>
    currency == 'TND' || _displayRates.containsKey(currency);

double displayRateFor(String currency) =>
    currency == 'TND' ? 1 : (_displayRates[currency] ?? 1);

final exchangeRatesProvider =
    FutureProvider.autoDispose<List<ExchangeRate>>((ref) async {
  final rates = await ref.watch(budgetRepositoryProvider).exchangeRates();
  updateDisplayRates(rates);
  return rates;
});

// ---------------------------------------------------------------------------
// Language & theme
// ---------------------------------------------------------------------------

class _LocaleNotifier extends StateNotifier<String> {
  _LocaleNotifier() : super('en') {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getString('app_locale') ?? 'en';
  }

  Future<void> setLocale(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_locale', code);
    state = code;
  }
}

final appLocaleProvider =
    StateNotifierProvider<_LocaleNotifier, String>((ref) {
  return _LocaleNotifier();
});

class _ThemeModeNotifier extends StateNotifier<ThemeMode> {
  _ThemeModeNotifier() : super(ThemeMode.system) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = _decode(prefs.getString('app_theme_mode'));
  }

  Future<void> setMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_theme_mode', _encode(mode));
    state = mode;
  }

  static ThemeMode _decode(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static String _encode(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      default:
        return 'system';
    }
  }
}

final appThemeModeProvider =
    StateNotifierProvider<_ThemeModeNotifier, ThemeMode>((ref) {
  return _ThemeModeNotifier();
});

// ---------------------------------------------------------------------------
// Budget alert notifications (Phase 5)
// ---------------------------------------------------------------------------

const _kNotificationsEnabledKey = 'budget_alert_notifications';
const _kAlertThresholdKey = 'budget_alert_threshold';
const _kAlertLevelPrefix = 'budget_alert_level:';

Future<bool> areNotificationsEnabled() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(_kNotificationsEnabledKey) ?? false;
}

Future<void> setNotificationsEnabled(bool enabled) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(_kNotificationsEnabledKey, enabled);
}

class _NotificationsEnabledNotifier extends StateNotifier<bool> {
  _NotificationsEnabledNotifier() : super(false) {
    _load();
  }

  Future<void> _load() async {
    state = await areNotificationsEnabled();
  }

  Future<void> setEnabled(bool enabled) async {
    await setNotificationsEnabled(enabled);
    state = enabled;
  }
}

final notificationsEnabledProvider =
    StateNotifierProvider<_NotificationsEnabledNotifier, bool>((ref) {
  return _NotificationsEnabledNotifier();
});

/// Warning threshold (percent of budget) for alerts; 100% always alerts too.
class _AlertThresholdNotifier extends StateNotifier<int> {
  _AlertThresholdNotifier() : super(80) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getInt(_kAlertThresholdKey) ?? 80;
  }

  Future<void> setThreshold(int percent) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kAlertThresholdKey, percent);
    state = percent;
  }
}

final alertThresholdProvider =
    StateNotifierProvider<_AlertThresholdNotifier, int>((ref) {
  return _AlertThresholdNotifier();
});

/// The highest threshold [percent] has reached: 0, [warnPercent] or 100.
int alertLevel(int percent, int warnPercent) {
  if (percent >= 100) return 100;
  if (percent >= warnPercent) return warnPercent;
  return 0;
}

/// Picks the alerts whose level rose above what was already notified, and
/// returns the levels to remember. Budgets that dropped below the warning
/// threshold are reset so a later crossing notifies again.
({List<BudgetAlert> toNotify, Map<String, int> levels}) newlyCrossedAlerts({
  required List<BudgetAlert> alerts,
  required Map<String, int> notifiedLevels,
  required int warnPercent,
}) {
  final toNotify = <BudgetAlert>[];
  final levels = <String, int>{
    for (final key in notifiedLevels.keys) key: 0,
  };
  for (final alert in alerts) {
    final level = alertLevel(alert.percentUsed, warnPercent);
    levels[alert.key] = level;
    if (level > (notifiedLevels[alert.key] ?? 0)) toNotify.add(alert);
  }
  return (toNotify: toNotify, levels: levels);
}

// ---------------------------------------------------------------------------
// Month selector — drives all monthly expense queries
// ---------------------------------------------------------------------------

final selectedMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
});

// ---------------------------------------------------------------------------
// Dashboard & budget alerts (always the current real month)
// ---------------------------------------------------------------------------

/// Loads the dashboard. Doubles as the app-open check that applies due
/// recurring rules (spec §7).
final dashboardProvider =
    FutureProvider.autoDispose<List<CategorySummary>>((ref) async {
  final repository = ref.watch(budgetRepositoryProvider);
  final database = ref.watch(databaseProvider);
  await database.seedCategories();
  updateDisplayRates(await repository.exchangeRates());
  await repository.processDueRecurringRules(DateTime.now());
  return repository.dashboardSummaries(DateTime.now());
});

/// Budgets above the warning threshold. Every save invalidates
/// [dashboardProvider], so this recomputes after each new transaction and
/// notifies only when a threshold is newly crossed (spec §7).
final budgetAlertsProvider =
    FutureProvider.autoDispose<List<BudgetAlert>>((ref) async {
  await ref.watch(dashboardProvider.future);
  final warnPercent = ref.watch(alertThresholdProvider);
  final alerts = await ref
      .watch(budgetRepositoryProvider)
      .budgetAlerts(DateTime.now(), warnPercent: warnPercent);
  unawaited(_notifyCrossedThresholds(ref, alerts, warnPercent));
  return alerts;
});

Future<void> _notifyCrossedThresholds(
  Ref ref,
  List<BudgetAlert> alerts,
  int warnPercent,
) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final notified = <String, int>{
      for (final key in prefs.getKeys())
        if (key.startsWith(_kAlertLevelPrefix))
          key.substring(_kAlertLevelPrefix.length): prefs.getInt(key) ?? 0,
    };
    final result = newlyCrossedAlerts(
      alerts: alerts,
      notifiedLevels: notified,
      warnPercent: warnPercent,
    );
    for (final entry in result.levels.entries) {
      if (entry.value == 0) {
        await prefs.remove('$_kAlertLevelPrefix${entry.key}');
      } else {
        await prefs.setInt('$_kAlertLevelPrefix${entry.key}', entry.value);
      }
    }
    if (result.toNotify.isEmpty || !await areNotificationsEnabled()) return;
    final l10n = lookupAppLocalizations(
        Locale(prefs.getString('app_locale') ?? 'en'));
    await ref.read(notificationServiceProvider).showBudgetAlerts(
          title: l10n.budgetAlerts,
          lines: [
            for (final alert in result.toNotify) budgetAlertLine(l10n, alert),
          ],
        );
  } catch (_) {
    // Notifications are best-effort; never break the dashboard.
  }
}

/// "Monthly Expenses: 85% used" / "Trip to Paris: 102% used".
String budgetAlertLine(AppLocalizations l10n, BudgetAlert alert) {
  final name = alert.isMonthly
      ? l10n.monthlyExpenses
      : l10n.tripNamed(alert.tripName!);
  return '$name: ${l10n.percentUsed(alert.percentUsed)}';
}

// ---------------------------------------------------------------------------
// Monthly expenses (driven by selectedMonthProvider)
// ---------------------------------------------------------------------------

final monthlySummaryProvider =
    FutureProvider.autoDispose<CategorySummary>((ref) async {
  final selectedMonth = ref.watch(selectedMonthProvider);
  final database = ref.watch(databaseProvider);
  final repository = ref.watch(budgetRepositoryProvider);
  await database.seedCategories();

  final categories = await (database.select(database.categories)
        ..where((c) => c.type.equals('monthly'))
        ..limit(1))
      .get();
  if (categories.isEmpty) throw StateError('Monthly category not found');

  final expenses = await repository.monthlyExpenses(selectedMonth);
  return CategorySummary(
    category: categories.first,
    budgetMinor: await repository.monthlyBudget(selectedMonth),
    spentMinor:
        expenses.fold<int>(0, (total, t) => total + t.convertedAmountMinor),
  );
});

final monthlyExpensesProvider =
    FutureProvider.autoDispose<List<BudgetTransaction>>((ref) async {
  final repository = ref.watch(budgetRepositoryProvider);
  final database = ref.watch(databaseProvider);
  final selectedMonth = ref.watch(selectedMonthProvider);
  await database.seedCategories();
  return repository.monthlyExpenses(selectedMonth);
});

// ---------------------------------------------------------------------------
// Filter state
// ---------------------------------------------------------------------------

final filterVisibleProvider = StateProvider.autoDispose<bool>((ref) => false);
final monthlySearchProvider = StateProvider.autoDispose<String>((ref) => '');
final monthlyCategoryProvider =
    StateProvider.autoDispose<String?>((ref) => null);
final monthlyCurrencyFilterProvider =
    StateProvider.autoDispose<String?>((ref) => null);

/// Amount range bounds in TND millimes (entered in the display currency).
final monthlyMinAmountProvider = StateProvider.autoDispose<int?>((ref) => null);
final monthlyMaxAmountProvider = StateProvider.autoDispose<int?>((ref) => null);
final monthlyDateRangeProvider =
    StateProvider.autoDispose<DateTimeRange?>((ref) => null);

/// Applies the search box and every filter (spec §7: date range, category,
/// amount range, currency).
List<BudgetTransaction> filterTransactions(
  List<BudgetTransaction> items, {
  String query = '',
  String? subcategory,
  String? currency,
  int? minTndMinor,
  int? maxTndMinor,
  DateTimeRange? dateRange,
}) {
  final needle = query.trim().toLowerCase();
  return items
      .where(
        (item) =>
            (needle.isEmpty ||
                item.title.toLowerCase().contains(needle) ||
                (item.subcategory?.toLowerCase().contains(needle) ?? false)) &&
            (subcategory == null || item.subcategory == subcategory) &&
            (currency == null || item.currency == currency) &&
            (minTndMinor == null || item.convertedAmountMinor >= minTndMinor) &&
            (maxTndMinor == null || item.convertedAmountMinor <= maxTndMinor) &&
            (dateRange == null ||
                (!item.date.isBefore(dateRange.start) &&
                    item.date
                        .isBefore(dateRange.end.add(const Duration(days: 1))))),
      )
      .toList();
}

final filteredMonthlyExpensesProvider =
    FutureProvider.autoDispose<List<BudgetTransaction>>((ref) async {
  final items = await ref.watch(monthlyExpensesProvider.future);
  return filterTransactions(
    items,
    query: ref.watch(monthlySearchProvider),
    subcategory: ref.watch(monthlyCategoryProvider),
    currency: ref.watch(monthlyCurrencyFilterProvider),
    minTndMinor: ref.watch(monthlyMinAmountProvider),
    maxTndMinor: ref.watch(monthlyMaxAmountProvider),
    dateRange: ref.watch(monthlyDateRangeProvider),
  );
});

// ---------------------------------------------------------------------------
// Special, travel, savings, debts
// ---------------------------------------------------------------------------

final specialPurchasesProvider =
    FutureProvider.autoDispose<List<BudgetTransaction>>((ref) async {
  final repository = ref.watch(budgetRepositoryProvider);
  final database = ref.watch(databaseProvider);
  await database.seedCategories();
  return repository.specialPurchases();
});
final specialSearchProvider = StateProvider.autoDispose<String>((ref) => '');

final specialSummaryProvider =
    FutureProvider.autoDispose<CategorySummary>((ref) async {
  final summaries = await ref.watch(dashboardProvider.future);
  return summaries.firstWhere((summary) => summary.category.type == 'special');
});

final tripsProvider =
    FutureProvider.autoDispose<List<TripProgress>>((ref) async {
  final repository = ref.watch(budgetRepositoryProvider);
  final database = ref.watch(databaseProvider);
  await database.seedCategories();
  return repository.tripsWithProgress();
});

final travelExpensesProvider = FutureProvider.autoDispose
    .family<List<BudgetTransaction>, int>((ref, tripId) async {
  final repository = ref.watch(budgetRepositoryProvider);
  return repository.travelExpenses(tripId);
});
final travelSearchProvider =
    StateProvider.autoDispose.family<String, int>((ref, tripId) => '');

final tripBudgetProvider =
    FutureProvider.autoDispose.family<Budget, int>((ref, budgetId) async {
  final database = ref.watch(databaseProvider);
  final rows = await (database.select(database.budgets)
        ..where((budget) => budget.id.equals(budgetId))
        ..limit(1))
      .get();
  if (rows.isEmpty) throw StateError('Trip budget not found');
  return rows.first;
});

final savingsSummaryProvider =
    FutureProvider.autoDispose<CategorySummary>((ref) async {
  final repository = ref.watch(budgetRepositoryProvider);
  final database = ref.watch(databaseProvider);
  await database.seedCategories();
  return repository.savingsSummary();
});

final savingsRecordsProvider =
    FutureProvider.autoDispose<List<BudgetTransaction>>((ref) async {
  final repository = ref.watch(budgetRepositoryProvider);
  await ref.watch(databaseProvider).seedCategories();
  return repository.savingsRecords();
});
final savingsSearchProvider = StateProvider.autoDispose<String>((ref) => '');

/// Saving log of a goal or special purchase.
final contributionsProvider = FutureProvider.autoDispose
    .family<List<Contribution>, int>((ref, goalId) async {
  return ref.watch(budgetRepositoryProvider).contributions(goalId);
});

final debtsProvider = FutureProvider.autoDispose<List<Debt>>((ref) async {
  final repository = ref.watch(budgetRepositoryProvider);
  final database = ref.watch(databaseProvider);
  await database.seedCategories();
  return repository.debts();
});

final settledDebtsProvider =
    FutureProvider.autoDispose<List<Debt>>((ref) async {
  final repository = ref.watch(budgetRepositoryProvider);
  return repository.debts(settled: true);
});

/// Home dashboard debt badge (spec §6): net position across all debts.
final debtTotalsProvider =
    FutureProvider.autoDispose<({int owe, int owed})>((ref) async {
  final debts = await ref.watch(debtsProvider.future);
  var owe = 0;
  var owed = 0;
  for (final debt in debts) {
    if (debt.settled) continue;
    if (debt.direction == 'i_owe') {
      owe += debt.convertedAmountMinor;
    } else {
      owed += debt.convertedAmountMinor;
    }
  }
  return (owe: owe, owed: owed);
});

/// Six-month trend data for the Home dashboard chart (Phase 3).
final sixMonthTrendProvider =
    FutureProvider.autoDispose<List<TrendPoint>>((ref) async {
  await ref.watch(dashboardProvider.future);
  return ref.watch(budgetRepositoryProvider).sixMonthTrend(DateTime.now());
});

final recurringRulesProvider =
    FutureProvider.autoDispose<List<RecurringRule>>((ref) async {
  final repository = ref.watch(budgetRepositoryProvider);
  final database = ref.watch(databaseProvider);
  await database.seedCategories();
  await repository.processDueRecurringRules(DateTime.now());
  return repository.recurringRules(activeOnly: false);
});

/// Refreshes everything that shows money after a change.
void invalidateMoneyProviders(WidgetRef ref) {
  ref.invalidate(dashboardProvider);
  ref.invalidate(monthlyExpensesProvider);
  ref.invalidate(monthlySummaryProvider);
  ref.invalidate(specialPurchasesProvider);
  ref.invalidate(tripsProvider);
  ref.invalidate(savingsSummaryProvider);
  ref.invalidate(savingsRecordsProvider);
  ref.invalidate(debtsProvider);
  ref.invalidate(settledDebtsProvider);
  ref.invalidate(recurringRulesProvider);
}

// ---------------------------------------------------------------------------
// Currency-aware formatting & parsing helpers
// ---------------------------------------------------------------------------

/// Formats a TND-millimes total in the display [currency], converting with
/// the stored rate (or [exchangeRate] when given).
String formatAmount(int minorTnd, String currency, {double? exchangeRate}) {
  if (currency == 'TND') {
    final sign = minorTnd < 0 ? '-' : '';
    final absolute = minorTnd.abs();
    return '$sign${(absolute / 1000).toStringAsFixed(3)} TND';
  }
  final rate = exchangeRate ?? displayRateFor(currency);
  final converted = minorTnd / 1000 / rate;
  final sign = converted < 0 ? '-' : '';
  return '$sign${converted.abs().toStringAsFixed(2)} ${currencySymbol(currency)}';
}

/// Formats an amount already in [currency]'s own minor units
/// (millimes for TND, cents otherwise) — e.g. an entry's original amount.
String formatMinor(int minor, String currency) {
  final sign = minor < 0 ? '-' : '';
  if (currency == 'TND') {
    return '$sign${(minor.abs() / 1000).toStringAsFixed(3)} TND';
  }
  return '$sign${(minor.abs() / 100).toStringAsFixed(2)} ${currencySymbol(currency)}';
}

/// Legacy alias — formats TND millis with TND symbol.
String formatTnd(int minorUnits) => formatAmount(minorUnits, 'TND');

String currencySymbol(String currency) =>
    kCurrencySymbols[currency] ?? currency;

/// Parses user input ("12,5") into [currency] minor units.
int? parseCurrencyMinor(String value, String currency) {
  final amount = double.tryParse(value.trim().replaceAll(',', '.'));
  if (amount == null) return null;
  return (amount * (currency == 'TND' ? 1000 : 100)).round();
}

/// Text for an amount field when editing an existing [minor] value.
String minorToInput(int minor, String currency) =>
    (minor / (currency == 'TND' ? 1000 : 100))
        .toStringAsFixed(currency == 'TND' ? 3 : 2);

int? parseTnd(String value) => parseCurrencyMinor(value, 'TND');

/// Muted text color that adapts to the current brightness (dark mode).
Color subtleTextColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? Colors.white70
      : Colors.black54;
}

/// Elevated surface color (cards, panels) that adapts to dark mode.
Color surfaceCardColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF232935)
      : Colors.white;
}
