import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/file_export.dart';
import '../../../core/l10n.dart';
import '../../../core/persist_avatar_web.dart'
    if (dart.library.io) '../../../core/persist_avatar_io.dart';
import '../../../core/user_avatar.dart';
import '../../../data/local/database.dart';
import '../../../data/models/default_categories.dart';
import '../../../data/repositories/backup_repository.dart';
import '../../../data/repositories/report_repository.dart';
import '../../../logic/budget_providers.dart';
import '../../widgets/ui_kit.dart';
import '../auth/auth_screens.dart';
import 'exchange_rates_screen.dart';
import 'recurring_rules_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  bool _editingProfile = false;
  String _region = kRegions.first;
  bool _savingProfile = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    final user = ref.read(currentUserProvider);
    if (user != null) {
      _nameCtrl.text = user.name;
      _emailCtrl.text = user.email;
      _region = user.region;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  bool _busy = false;

  Future<void> _runBusy(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backup() => _runBusy(() async {
        final l10n = context.l10n;
        try {
          final json = await ref.read(backupRepositoryProvider).exportJson();
          final now = DateTime.now();
          final stamp = '${now.year}-${now.month.toString().padLeft(2, '0')}-'
              '${now.day.toString().padLeft(2, '0')}';
          final saved = await exportFile(
            fileName: 'smart_budget_backup_$stamp.json',
            bytes: Uint8List.fromList(utf8.encode(json)),
            mimeType: 'application/json',
          );
          if (saved && mounted) _snack(l10n.backupSaved);
        } catch (e) {
          if (mounted) _snack(l10n.exportFailed('$e'));
        }
      });

  Future<bool> _confirm(String title, String body, String action) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(action)),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _toggleDemoMode(bool enabled) async {
    final l10n = context.l10n;
    final confirmed = enabled
        ? await _confirm(l10n.demoEnterTitle, l10n.demoEnterBody, l10n.turnOn)
        : await _confirm(l10n.demoExitTitle, l10n.demoExitBody, l10n.turnOff);
    if (!confirmed || !mounted) return;
    await _runBusy(() => setDemoMode(ref, enabled));
  }

  Future<void> _resetDemoData() async {
    final l10n = context.l10n;
    if (!await _confirm(
        l10n.resetDemoData, l10n.resetDemoConfirm, l10n.reset)) {
      return;
    }
    if (!mounted) return;
    await _runBusy(() async {
      await ref
          .read(demoDataServiceProvider)
          .reset(profileId: ref.read(currentUserProvider)?.id);
      if (!mounted) return;
      invalidateMoneyProviders(ref);
      ref.invalidate(exchangeRatesProvider);
      ref.read(currentUserProvider.notifier).state =
          await ref.read(settingsRepositoryProvider).getProfile();
      _snack(l10n.demoDataRestored);
    });
  }

  Future<void> _restore() async {
    final l10n = context.l10n;
    final source = await pickJsonFile();
    if (source == null || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.restoreConfirmTitle),
        content: Text(l10n.restoreConfirmBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.restoreAction)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runBusy(() async {
      try {
        final count =
            await ref.read(backupRepositoryProvider).restoreJson(source);
        if (!mounted) return;
        invalidateMoneyProviders(ref);
        ref.invalidate(exchangeRatesProvider);
        _snack(l10n.restoreDone(count));
      } catch (e) {
        if (!mounted) return;
        final message = e is BackupFormatException ? e.message : '$e';
        _snack(l10n.restoreFailed(message));
      }
    });
  }

  Future<void> _exportReport() async {
    final l10n = context.l10n;
    String? category;
    var period = 'month';
    var format = ReportFormat.pdf;
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(l10n.exportReport),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String?>(
                initialValue: category,
                decoration: InputDecoration(labelText: l10n.reportCovers),
                items: [
                  DropdownMenuItem(
                      value: null, child: Text(l10n.allCategories)),
                  for (final type in const [
                    'monthly',
                    'special',
                    'travel',
                    'savings',
                  ])
                    DropdownMenuItem(
                        value: type, child: Text(categoryLabel(l10n, type))),
                ],
                onChanged: (v) => setDialog(() => category = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: period,
                decoration: InputDecoration(labelText: l10n.reportPeriod),
                items: [
                  DropdownMenuItem(
                      value: 'month', child: Text(l10n.periodThisMonth)),
                  DropdownMenuItem(
                      value: 'year', child: Text(l10n.periodThisYear)),
                  DropdownMenuItem(
                      value: 'all', child: Text(l10n.periodAllTime)),
                ],
                onChanged: (v) => setDialog(() => period = v ?? 'month'),
              ),
              const SizedBox(height: 12),
              SegmentedButton<ReportFormat>(
                segments: const [
                  ButtonSegment(value: ReportFormat.pdf, label: Text('PDF')),
                  ButtonSegment(value: ReportFormat.csv, label: Text('CSV')),
                ],
                selected: {format},
                onSelectionChanged: (s) => setDialog(() => format = s.first),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.cancel)),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.exportAction)),
          ],
        ),
      ),
    );
    if (go != true || !mounted) return;
    final now = DateTime.now();
    final scope = ReportScope(
      categoryType: category,
      from: switch (period) {
        'month' => DateTime(now.year, now.month),
        'year' => DateTime(now.year),
        _ => null,
      },
      to: switch (period) {
        'month' => DateTime(now.year, now.month + 1),
        'year' => DateTime(now.year + 1),
        _ => null,
      },
    );
    await _runBusy(() async {
      try {
        final file =
            await ref.read(reportRepositoryProvider).build(scope, format);
        final saved = await exportFile(
            fileName: file.fileName,
            bytes: file.bytes,
            mimeType: file.mimeType);
        if (saved && mounted) _snack(l10n.reportExported);
      } catch (e) {
        if (mounted) _snack(l10n.exportFailed('$e'));
      }
    });
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveProfile() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _savingProfile = true);
    await ref.read(settingsRepositoryProvider).updateProfile(
          id: user.id,
          name: _nameCtrl.text.trim(),
          region: _region,
          currency: ref.read(appCurrencyProvider),
        );
    final updated =
        await ref.read(settingsRepositoryProvider).getProfileById(user.id);
    if (!mounted) return;
    ref.read(currentUserProvider.notifier).state = updated;
    setState(() {
      _editingProfile = false;
      _savingProfile = false;
    });
    _snack(context.l10n.profileUpdated);
  }

  Future<void> _logout() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.signOut),
        content: Text(l10n.signOutConfirm),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.signOut)),
        ],
      ),
    );
    if (confirmed != true) return;

    if (ref.read(demoModeProvider)) await setDemoMode(ref, false);
    await ref.read(googleAuthRepositoryProvider).signOut();
    await ref.read(localAuthRepositoryProvider).logout();
    ref.read(currentUserProvider.notifier).state = null;
    ref.read(appTabProvider.notifier).state = AppTab.home;
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _pickAvatar() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );
    if (picked == null) return;
    final stored = await persistAvatar(picked.path, user.id);
    await ref
        .read(settingsRepositoryProvider)
        .updateAvatarPath(user.id, stored);
    final updated =
        await ref.read(settingsRepositoryProvider).getProfileById(user.id);
    if (!mounted) return;
    ref.read(currentUserProvider.notifier).state = updated;
  }

  Future<void> _changePassword() async {
    final l10n = context.l10n;
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    if (user.isGoogleAccount) {
      _snack(l10n.googleNoPassword);
      return;
    }
    final currentCtrl = TextEditingController();
    final nextCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.changePassword),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentCtrl,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.currentPassword),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nextCtrl,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.newPassword),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.save)),
        ],
      ),
    );
    final current = currentCtrl.text;
    final next = nextCtrl.text;
    currentCtrl.dispose();
    nextCtrl.dispose();
    if (ok != true) return;
    final error = await ref.read(localAuthRepositoryProvider).changePassword(
          userId: user.id,
          currentPassword: current,
          newPassword: next,
        );
    if (!mounted) return;
    _snack(error == null
        ? l10n.passwordUpdated
        : changePasswordErrorMessage(l10n, error));
  }

  /// Asks for a new PIN twice. Returns it, or null when cancelled/mismatched.
  Future<String?> _askNewPin() async {
    final l10n = context.l10n;
    final first = await _promptPin(l10n.enterNewPin);
    if (first == null || !mounted) return null;
    if (first.length < 4 || first.length > 6) {
      _snack(l10n.pinTooShort);
      return null;
    }
    final second = await _promptPin(l10n.confirmPin);
    if (second == null || !mounted) return null;
    if (first != second) {
      _snack(l10n.pinsDontMatch);
      return null;
    }
    return first;
  }

  Future<String?> _promptPin(String title) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          maxLength: 6,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(dialogContext.l10n.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, controller.text),
              child: Text(dialogContext.l10n.continueLabel)),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  Future<void> _setPin() async {
    final pin = await _askNewPin();
    if (pin == null) return;
    await ref.read(pinEnabledProvider.notifier).setPin(pin);
    if (mounted) _snack(context.l10n.pinSet);
  }

  Future<void> _removePin() async {
    final l10n = context.l10n;
    final current = await _promptPin(l10n.enterPin);
    if (current == null || !mounted) return;
    if (!await ref.read(settingsRepositoryProvider).verifyPin(current)) {
      if (mounted) _snack(l10n.wrongPin);
      return;
    }
    await ref.read(pinEnabledProvider.notifier).clearPin();
    if (mounted) _snack(l10n.pinRemoved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final user = ref.watch(currentUserProvider);
    final demoMode = ref.watch(demoModeProvider);
    final currency = ref.watch(appCurrencyProvider);
    final biometricAsync = ref.watch(biometricAvailableProvider);
    final biometricEnabled = ref.watch(biometricEnabledProvider);
    final pinEnabled = ref.watch(pinEnabledProvider);
    final localeCode = ref.watch(appLocaleProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    final notificationsEnabled = ref.watch(notificationsEnabledProvider);
    final threshold = ref.watch(alertThresholdProvider);
    ref.watch(exchangeRatesProvider); // keeps hasRateFor() current

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settings),
        // Shown as a tab, so no back arrow.
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.page, 0, AppSpacing.page, AppSpacing.xxl),
        children: [
          _ProfileHeader(
            user: user,
            onPickAvatar: _pickAvatar,
            onEdit: () => setState(() => _editingProfile = !_editingProfile),
          ),
          AnimatedSize(
            duration: AppMotion.medium,
            curve: AppMotion.curve,
            alignment: Alignment.topCenter,
            child: _editingProfile
                ? Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: AppCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: _buildProfileEditForm(),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),

          // Preferences: theme, language, currency.
          _SettingsGroup(
            title: l10n.preferences,
            children: [
              _SettingsTile(
                icon: Icons.dark_mode_outlined,
                color: AppColors.accent,
                title: l10n.appearance,
                below: _Choice<ThemeMode>(
                  value: themeMode,
                  options: [
                    (
                      ThemeMode.light,
                      l10n.themeLight,
                      Icons.light_mode_outlined
                    ),
                    (ThemeMode.dark, l10n.themeDark, Icons.dark_mode_outlined),
                    (
                      ThemeMode.system,
                      l10n.themeSystem,
                      Icons.phone_android_outlined
                    ),
                  ],
                  onChanged: (mode) =>
                      ref.read(appThemeModeProvider.notifier).setMode(mode),
                ),
              ),
              _SettingsTile(
                icon: Icons.translate_rounded,
                color: AppColors.info,
                title: l10n.language,
                below: _Choice<String>(
                  value: localeCode,
                  options: const [
                    ('en', 'English', null),
                    ('fr', 'Français', null),
                    ('ar', 'العربية', null),
                  ],
                  onChanged: (code) =>
                      ref.read(appLocaleProvider.notifier).setLocale(code),
                ),
              ),
              _SettingsTile(
                icon: Icons.payments_outlined,
                color: AppColors.success,
                title: l10n.displayCurrency,
                subtitle: hasRateFor(currency)
                    ? l10n.currencyChangedNote
                    : l10n.noRateForDisplay(currency),
                subtitleColor: hasRateFor(currency) ? null : palette.warning,
                trailing: _ValuePill(currency),
                onTap: () => _pickCurrency(currency),
              ),
              _SettingsTile(
                icon: Icons.currency_exchange_rounded,
                color: AppColors.travel,
                title: l10n.exchangeRates,
                subtitle: l10n.exchangeRatesSubtitle,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const ExchangeRatesScreen())),
              ),
            ],
          ),

          // Alerts & automation.
          _SettingsGroup(
            title: l10n.more,
            children: [
              _SettingsTile(
                icon: Icons.notifications_none_rounded,
                color: AppColors.warning,
                title: l10n.budgetAlertNotifications,
                subtitle: l10n.budgetAlertNotificationsSubtitle(threshold),
                trailing: Switch(
                  value: notificationsEnabled,
                  onChanged: (value) async {
                    if (value) {
                      final granted = await ref
                          .read(notificationServiceProvider)
                          .requestPermission();
                      if (!granted) {
                        if (mounted) _snack(l10n.notificationPermissionDenied);
                        return;
                      }
                    }
                    await ref
                        .read(notificationsEnabledProvider.notifier)
                        .setEnabled(value);
                  },
                ),
                below: Row(
                  children: [
                    Text(l10n.alertThreshold, style: context.text.bodySmall),
                    Expanded(
                      child: Slider(
                        value: threshold.toDouble(),
                        min: 50,
                        max: 95,
                        divisions: 9,
                        label: '$threshold%',
                        onChanged: notificationsEnabled
                            ? (value) => ref
                                .read(alertThresholdProvider.notifier)
                                .setThreshold(value.round())
                            : null,
                      ),
                    ),
                    _ValuePill('$threshold%'),
                  ],
                ),
              ),
              _SettingsTile(
                icon: Icons.event_repeat_rounded,
                color: AppColors.primary,
                title: l10n.recurringExpenses,
                subtitle: l10n.recurringExpensesSubtitle,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const RecurringRulesScreen())),
              ),
            ],
          ),

          // Security.
          _SettingsGroup(
            title: l10n.security,
            footer: l10n.lockNote,
            children: [
              _SettingsTile(
                icon: Icons.pin_outlined,
                color: AppColors.special,
                title: l10n.appPin,
                subtitle: pinEnabled ? l10n.appPinOn : l10n.appPinOff,
                trailing: Switch(
                  value: pinEnabled,
                  onChanged: (on) => on ? _setPin() : _removePin(),
                ),
              ),
              if (pinEnabled)
                _SettingsTile(
                  icon: Icons.password_rounded,
                  color: AppColors.special,
                  title: l10n.changePin,
                  onTap: _setPin,
                ),
              biometricAsync.when(
                data: (available) => _SettingsTile(
                  icon: Icons.fingerprint_rounded,
                  color: AppColors.success,
                  title: l10n.biometricLogin,
                  subtitle: !available
                      ? l10n.biometricNotAvailable
                      : biometricEnabled
                          ? l10n.biometricEnabledSubtitle
                          : l10n.biometricSetupSubtitle,
                  trailing: !available
                      ? null
                      : Switch(
                          value: biometricEnabled,
                          onChanged: (value) async {
                            if (value) {
                              final result = await ref
                                  .read(biometricRepositoryProvider)
                                  .authenticate(
                                      localizedReason: l10n.authReason);
                              if (result.isAuthenticated) {
                                await ref
                                    .read(biometricEnabledProvider.notifier)
                                    .setEnabled(true);
                              } else if (mounted) {
                                _snack(biometricFailureMessage(
                                    l10n, result.failure));
                              }
                            } else {
                              await ref
                                  .read(biometricEnabledProvider.notifier)
                                  .setEnabled(false);
                            }
                          },
                        ),
                  showChevron: false,
                ),
                loading: () => _SettingsTile(
                  icon: Icons.fingerprint_rounded,
                  color: AppColors.success,
                  title: l10n.biometricLogin,
                  trailing: const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                ),
                error: (_, __) => const SizedBox.shrink(),
              ),
              if (user != null && !user.isGoogleAccount)
                _SettingsTile(
                  icon: Icons.lock_reset_rounded,
                  color: AppColors.info,
                  title: l10n.changePassword,
                  onTap: _changePassword,
                ),
            ],
          ),

          // Data portability.
          _SettingsGroup(
            title: l10n.dataSection,
            children: [
              _SettingsTile(
                icon: Icons.cloud_upload_outlined,
                color: AppColors.primary,
                title: l10n.backupData,
                subtitle: l10n.backupDataSubtitle,
                onTap: _busy ? null : _backup,
              ),
              _SettingsTile(
                icon: Icons.settings_backup_restore_rounded,
                color: AppColors.accent,
                title: l10n.restoreData,
                subtitle: l10n.restoreDataSubtitle,
                onTap: _busy ? null : _restore,
              ),
              _SettingsTile(
                icon: Icons.description_outlined,
                color: AppColors.travel,
                title: l10n.exportReport,
                subtitle: l10n.exportReportSubtitle,
                onTap: _busy ? null : _exportReport,
              ),
            ],
          ),

          // Demo data (a separate database; the user's data is untouched).
          _SettingsGroup(
            title: l10n.demoSection,
            children: [
              _SettingsTile(
                icon: Icons.auto_awesome_outlined,
                color: AppColors.accent,
                title: l10n.demoMode,
                subtitle: l10n.demoModeSubtitle,
                trailing: Switch(
                  key: const ValueKey('demo-mode-switch'),
                  value: demoMode,
                  onChanged: _busy ? null : _toggleDemoMode,
                ),
                showChevron: false,
              ),
              if (demoMode)
                _SettingsTile(
                  icon: Icons.restart_alt_rounded,
                  color: AppColors.warning,
                  title: l10n.resetDemoData,
                  subtitle: l10n.resetDemoDataSubtitle,
                  onTap: _busy ? null : _resetDemoData,
                ),
            ],
          ),

          // About.
          _SettingsGroup(
            title: l10n.about,
            children: [
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                color: palette.textSecondary,
                title: l10n.appTitle,
                trailing: _ValuePill(l10n.version('2.0.0')),
              ),
              _SettingsTile(
                icon: Icons.verified_user_outlined,
                color: AppColors.success,
                title: l10n.dataStorage,
                subtitle: l10n.dataStorageSubtitle,
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: palette.error.withAlpha(24),
                foregroundColor: palette.error,
              ),
              onPressed: _logout,
              icon: const Icon(Icons.logout_rounded),
              label: Text(l10n.signOut),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickCurrency(String current) async {
    final l10n = context.l10n;
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page, 0, AppSpacing.page, AppSpacing.sm),
              child: Text(l10n.chooseCurrency,
                  style: sheetContext.text.titleLarge),
            ),
            for (final code in kSupportedCurrencies)
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.page),
                leading: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sheetContext.palette.primarySoft,
                    borderRadius: AppRadius.small,
                  ),
                  child: Text(currencySymbol(code),
                      style: sheetContext.text.titleSmall
                          ?.copyWith(color: sheetContext.colors.primary)),
                ),
                title: Text(code),
                trailing: code == current
                    ? Icon(Icons.check_circle_rounded,
                        color: sheetContext.colors.primary)
                    : null,
                onTap: () => Navigator.pop(sheetContext, code),
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
    if (selected == null || selected == current) return;
    await ref.read(appCurrencyProvider.notifier).setCurrency(selected);
    if (mounted) _snack(l10n.currencyChangedTo(selected));
  }

  Widget _buildProfileEditForm() {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: l10n.name,
            prefixIcon: const Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _emailCtrl,
          enabled: false,
          decoration: InputDecoration(
            labelText: l10n.emailCannotChange,
            prefixIcon: const Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _region,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.region,
            prefixIcon: const Icon(Icons.public_outlined),
          ),
          items: kRegions
              .map((r) => DropdownMenuItem(value: r, child: Text(r)))
              .toList(),
          onChanged: (v) => setState(() => _region = v ?? _region),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _editingProfile = false),
                child: Text(l10n.cancel),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _savingProfile ? null : _saveProfile,
                child: _savingProfile
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l10n.save),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Settings building blocks
// ---------------------------------------------------------------------------

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.user,
    required this.onPickAvatar,
    required this.onEdit,
  });

  final UserProfile? user;
  final VoidCallback onPickAvatar;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final soft = Colors.white.withAlpha(200);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: dark ? AppColors.heroGradientDark : AppColors.heroGradient,
        borderRadius: AppRadius.extraLarge,
        boxShadow: AppShadows.raised(Theme.of(context).brightness),
      ),
      child: user == null
          ? Text(l10n.notLoggedIn,
              style: context.text.titleMedium?.copyWith(color: Colors.white))
          : Row(
              children: [
                GestureDetector(
                  onTap: onPickAvatar,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withAlpha(60),
                        ),
                        child: UserAvatar(
                          name: user!.name,
                          path: user!.avatarPath,
                          radius: 32,
                        ),
                      ),
                      PositionedDirectional(
                        end: -2,
                        bottom: -2,
                        child: Tooltip(
                          message: l10n.changePhoto,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.photo_camera_rounded,
                                size: 14, color: AppColors.primary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user!.name,
                          style: context.text.titleLarge
                              ?.copyWith(color: Colors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(user!.email,
                          style: context.text.bodySmall?.copyWith(color: soft),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _HeroChip(icon: Icons.public, label: user!.region),
                          if (user!.isGoogleAccount)
                            _HeroChip(
                                icon: Icons.verified_rounded,
                                label: l10n.googleAccount),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  tooltip: l10n.editProfile,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withAlpha(45),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
              ],
            ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(40),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(label,
              style: context.text.labelSmall
                  ?.copyWith(color: Colors.white, letterSpacing: 0)),
        ],
      ),
    );
  }
}

/// A titled card of settings rows separated by hairlines.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup(
      {required this.title, required this.children, this.footer});

  final String title;
  final List<Widget> children;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
              4, AppSpacing.xl, 4, AppSpacing.xs),
          child: Text(title, style: context.text.titleSmall),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(indent: 68, endIndent: AppSpacing.md),
                children[i],
              ],
            ],
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, AppSpacing.xs, 4, 0),
            child: Text(footer!, style: context.text.bodySmall),
          ),
      ],
    );
  }
}

/// One settings row: tinted icon, title, optional subtitle, trailing control
/// and an optional control underneath (segmented choices, slider).
class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.trailing,
    this.below,
    this.onTap,
    this.showChevron = true,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget? trailing;
  final Widget? below;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        child: Column(
          children: [
            Row(
              children: [
                CategoryIcon(icon: icon, color: color, size: 38),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.text.titleSmall),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(subtitle!,
                            style: context.text.bodySmall
                                ?.copyWith(color: subtitleColor)),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  trailing!,
                ],
                if (onTap != null && showChevron && trailing is! Switch)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4),
                    child: Icon(Icons.chevron_right_rounded,
                        color: palette.textMuted),
                  ),
              ],
            ),
            if (below != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 50),
                child: below!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Compact pill showing the current value of a row.
class _ValuePill extends StatelessWidget {
  const _ValuePill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: context.palette.primarySoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: context.text.labelMedium
              ?.copyWith(color: context.colors.primary)),
    );
  }
}

/// Segmented choice with a filled selected option.
class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<(T, String, IconData?)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: AppRadius.medium,
      ),
      child: Row(
        children: [
          for (final (option, label, icon) in options)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(option),
                child: AnimatedContainer(
                  duration: AppMotion.fast,
                  height: 38,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: option == value
                        ? context.colors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon,
                            size: 16,
                            color: option == value
                                ? context.colors.onPrimary
                                : palette.textSecondary),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelMedium?.copyWith(
                            color: option == value
                                ? context.colors.onPrimary
                                : palette.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
