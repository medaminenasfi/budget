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
                    'debt'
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

    await ref.read(googleAuthRepositoryProvider).signOut();
    await ref.read(localAuthRepositoryProvider).logout();
    ref.read(currentUserProvider.notifier).state = null;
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
    await ref.read(settingsRepositoryProvider).updateAvatarPath(user.id, stored);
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
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);
    final currency = ref.watch(appCurrencyProvider);
    final biometricAsync = ref.watch(biometricAvailableProvider);
    final biometricEnabled = ref.watch(biometricEnabledProvider);
    final pinEnabled = ref.watch(pinEnabledProvider);
    final localeCode = ref.watch(appLocaleProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    final notificationsEnabled = ref.watch(notificationsEnabledProvider);
    final threshold = ref.watch(alertThresholdProvider);
    ref.watch(exchangeRatesProvider); // keeps hasRateFor() current

    Widget card(Widget child) => Card(
          elevation: 0,
          color: surfaceCardColor(context),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: child,
        );
    const divider = Divider(height: 1, indent: 16, endIndent: 16);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _sectionHeader(context, l10n.profile, Icons.person_outline),
          card(Padding(
            padding: const EdgeInsets.all(20),
            child: _editingProfile
                ? _buildProfileEditForm()
                : _buildProfileView(user),
          )),

          // Appearance (Phase 6 — dark mode)
          _sectionHeader(context, l10n.appearance, Icons.dark_mode_outlined),
          card(Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: DropdownButtonFormField<ThemeMode>(
              initialValue: themeMode,
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.brightness_6_outlined)),
              items: [
                DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text(l10n.themeSystemDefault)),
                DropdownMenuItem(
                    value: ThemeMode.light, child: Text(l10n.themeLight)),
                DropdownMenuItem(
                    value: ThemeMode.dark, child: Text(l10n.themeDark)),
              ],
              onChanged: (mode) async {
                if (mode == null) return;
                await ref.read(appThemeModeProvider.notifier).setMode(mode);
              },
            ),
          )),

          // Currency (spec §5)
          _sectionHeader(context, l10n.currency, Icons.currency_exchange),
          card(Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: currency,
                      decoration: InputDecoration(
                        labelText: l10n.displayCurrency,
                        prefixIcon: const Icon(Icons.attach_money_outlined),
                      ),
                      items: [
                        for (final code in kSupportedCurrencies)
                          DropdownMenuItem(value: code, child: Text(code)),
                      ],
                      onChanged: (value) async {
                        if (value == null) return;
                        await ref
                            .read(appCurrencyProvider.notifier)
                            .setCurrency(value);
                        if (!mounted) return;
                        _snack(l10n.currencyChangedTo(value));
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      hasRateFor(currency)
                          ? l10n.currencyChangedNote
                          : l10n.noRateForDisplay(currency),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: hasRateFor(currency)
                            ? subtleTextColor(context)
                            : Colors.orange.shade800,
                      ),
                    ),
                  ],
                ),
              ),
              divider,
              ListTile(
                leading: const Icon(Icons.price_change_outlined),
                title: Text(l10n.exchangeRates),
                subtitle: Text(l10n.exchangeRatesSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const ExchangeRatesScreen())),
              ),
            ],
          )),

          // Language (Phase 6 — AR / FR / EN)
          _sectionHeader(context, l10n.language, Icons.language),
          card(Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: DropdownButtonFormField<String>(
              initialValue: localeCode,
              decoration:
                  const InputDecoration(prefixIcon: Icon(Icons.translate)),
              items: [
                DropdownMenuItem(value: 'en', child: Text(l10n.languageEnglish)),
                DropdownMenuItem(value: 'fr', child: Text(l10n.languageFrench)),
                DropdownMenuItem(value: 'ar', child: Text(l10n.languageArabic)),
              ],
              onChanged: (value) async {
                if (value == null) return;
                await ref.read(appLocaleProvider.notifier).setLocale(value);
              },
            ),
          )),

          // Notifications & automation (Phase 5)
          _sectionHeader(context, l10n.more, Icons.tune),
          card(Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.notifications_outlined),
                title: Text(l10n.budgetAlertNotifications),
                subtitle:
                    Text(l10n.budgetAlertNotificationsSubtitle(threshold)),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    Text(l10n.alertThreshold),
                    Expanded(
                      child: Slider(
                        value: threshold.toDouble(),
                        min: 50,
                        max: 95,
                        divisions: 9,
                        label: '$threshold%',
                        onChanged: (value) => ref
                            .read(alertThresholdProvider.notifier)
                            .setThreshold(value.round()),
                      ),
                    ),
                    Text('$threshold%',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              divider,
              ListTile(
                leading: const Icon(Icons.repeat),
                title: Text(l10n.recurringExpenses),
                subtitle: Text(l10n.recurringExpensesSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const RecurringRulesScreen())),
              ),
              divider,
              ListTile(
                leading: const Icon(Icons.lock_reset),
                title: Text(l10n.changePassword),
                onTap: _changePassword,
              ),
            ],
          )),

          // Security (Phase 6 — PIN / biometric lock)
          _sectionHeader(context, l10n.security, Icons.shield_outlined),
          card(Column(
            children: [
              SwitchListTile(
                secondary: Icon(Icons.pin_outlined,
                    color: pinEnabled ? theme.colorScheme.primary : null),
                title: Text(l10n.appPin),
                subtitle: Text(pinEnabled ? l10n.appPinOn : l10n.appPinOff),
                value: pinEnabled,
                onChanged: (on) => on ? _setPin() : _removePin(),
              ),
              if (pinEnabled)
                ListTile(
                  leading: const SizedBox(width: 24),
                  title: Text(l10n.changePin),
                  onTap: _setPin,
                ),
              divider,
              biometricAsync.when(
                data: (available) {
                  if (!available) {
                    return ListTile(
                      leading: Icon(Icons.fingerprint,
                          color: subtleTextColor(context)),
                      title: Text(l10n.biometricLogin),
                      subtitle: Text(l10n.biometricNotAvailable),
                    );
                  }
                  return SwitchListTile(
                    secondary: Icon(Icons.fingerprint,
                        color: biometricEnabled
                            ? theme.colorScheme.primary
                            : subtleTextColor(context)),
                    title: Text(l10n.biometricLogin),
                    subtitle: Text(biometricEnabled
                        ? l10n.biometricEnabledSubtitle
                        : l10n.biometricSetupSubtitle),
                    value: biometricEnabled,
                    onChanged: (value) async {
                      if (value) {
                        final result = await ref
                            .read(biometricRepositoryProvider)
                            .authenticate(localizedReason: l10n.authReason);
                        if (result.isAuthenticated) {
                          await ref
                              .read(biometricEnabledProvider.notifier)
                              .setEnabled(true);
                        } else if (mounted) {
                          _snack(
                              biometricFailureMessage(l10n, result.failure));
                        }
                      } else {
                        await ref
                            .read(biometricEnabledProvider.notifier)
                            .setEnabled(false);
                      }
                    },
                  );
                },
                loading: () => ListTile(
                  leading: const Icon(Icons.fingerprint),
                  title: Text(l10n.biometricLogin),
                  trailing: const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                ),
                error: (_, __) => const SizedBox.shrink(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Text(l10n.lockNote,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: subtleTextColor(context))),
              ),
              divider,
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: Text(l10n.signOut,
                    style: const TextStyle(color: Colors.redAccent)),
                onTap: _logout,
              ),
            ],
          )),

          // Data portability (Phase 7)
          _sectionHeader(context, l10n.dataSection, Icons.backup_outlined),
          card(Column(
            children: [
              ListTile(
                leading: const Icon(Icons.upload_file),
                title: Text(l10n.backupData),
                subtitle: Text(l10n.backupDataSubtitle),
                onTap: _busy ? null : _backup,
              ),
              divider,
              ListTile(
                leading: const Icon(Icons.restore),
                title: Text(l10n.restoreData),
                subtitle: Text(l10n.restoreDataSubtitle),
                onTap: _busy ? null : _restore,
              ),
              divider,
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(l10n.exportReport),
                subtitle: Text(l10n.exportReportSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _busy ? null : _exportReport,
              ),
            ],
          )),

          // About
          _sectionHeader(context, l10n.about, Icons.info_outline),
          card(Column(
            children: [
              ListTile(
                leading: const Icon(Icons.savings_outlined),
                title: Text(l10n.appTitle),
                subtitle: Text(l10n.version('2.0.0')),
              ),
              divider,
              ListTile(
                leading: const Icon(Icons.storage_outlined),
                title: Text(l10n.dataStorage),
                subtitle: Text(l10n.dataStorageSubtitle),
                trailing: Icon(Icons.check_circle_outline,
                    color: Colors.green.shade600),
              ),
            ],
          )),
        ],
      ),
    );
  }

  Widget _buildProfileView(UserProfile? user) {
    final l10n = context.l10n;
    if (user == null) return Center(child: Text(l10n.notLoggedIn));
    return Column(
      children: [
        Row(
          children: [
            InkWell(
              onTap: _pickAvatar,
              child: UserAvatar(
                name: user.name,
                path: user.avatarPath,
                radius: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(user.email,
                      style: TextStyle(color: subtleTextColor(context))),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.public,
                          size: 14, color: subtleTextColor(context)),
                      const SizedBox(width: 4),
                      Text(user.region,
                          style: TextStyle(
                              color: subtleTextColor(context), fontSize: 13)),
                    ],
                  ),
                  if (user.isGoogleAccount) ...[
                    const SizedBox(height: 4),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(l10n.googleAccount),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: _pickAvatar,
              icon: const Icon(Icons.photo_camera_outlined, size: 18),
              label: Text(l10n.changePhoto),
            ),
            OutlinedButton.icon(
              onPressed: () => setState(() => _editingProfile = true),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(l10n.editProfile),
            ),
          ],
        ),
      ],
    );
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

  Widget _sectionHeader(BuildContext context, String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: subtleTextColor(context)),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              // Spacing would break Arabic letter joining.
              letterSpacing:
                  Directionality.of(context) == TextDirection.rtl ? 0 : 1.2,
              color: subtleTextColor(context),
            ),
          ),
        ],
      ),
    );
  }
}
