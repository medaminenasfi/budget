import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/l10n.dart';
import '../../core/receipt_storage_web.dart'
    if (dart.library.io) '../../core/receipt_storage_io.dart';
import '../../data/models/default_categories.dart';
import '../../data/repositories/budget_repository.dart';
import '../../logic/budget_providers.dart';
import 'ui_kit.dart';

/// Currency picker used on every add form (spec §5).
class CurrencyDropdown extends StatelessWidget {
  const CurrencyDropdown({
    required this.value,
    required this.onChanged,
    this.currencies = kSupportedCurrencies,
    super.key,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final List<String> currencies;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      key: ValueKey('currency-$value'),
      initialValue: value,
      decoration: InputDecoration(labelText: context.l10n.currency),
      items: [
        for (final currency in [
          ...currencies,
          // An older entry in a currency no longer offered stays editable.
          if (!currencies.contains(value)) value,
        ])
          DropdownMenuItem(value: currency, child: Text(currency)),
      ],
      onChanged: (selected) {
        if (selected != null) onChanged(selected);
      },
    );
  }
}

/// Error text for a required field, shown once the user tried to save.
String? requiredFieldError(BuildContext context, bool show, String value) =>
    show && value.trim().isEmpty ? context.l10n.fieldRequired : null;

/// Error text for an amount field, shown once the user tried to save.
String? amountFieldError(
    BuildContext context, bool show, String value, String currency) {
  if (!show) return null;
  final minor = parseCurrencyMinor(value, currency);
  return minor == null || minor <= 0 ? context.l10n.enterValidAmount : null;
}

/// Small converted preview under an amount input (spec §5), with a warning
/// when no exchange rate has been set for the entry currency.
class ConvertedPreview extends ConsumerWidget {
  const ConvertedPreview({
    required this.amountText,
    required this.currency,
    required this.rate,
    super.key,
  });

  final String amountText;
  final String currency;
  final double rate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final display = ref.watch(appCurrencyProvider);
    final minor = parseCurrencyMinor(amountText, currency) ?? 0;
    final tnd = convertToTndMinor(minor, currency, rate);
    final style = context.text.bodySmall!;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (currency != display)
            Text(l10n.convertedPreview(formatAmount(tnd, display)),
                style: style),
          if (!hasRateFor(currency))
            Text(
              l10n.noRateWarning(currency),
              style: style.copyWith(color: context.palette.warning),
            ),
        ],
      ),
    );
  }
}

/// Attach / view / remove a receipt photo (spec §7 — receipt photos).
class ReceiptPicker extends StatelessWidget {
  const ReceiptPicker({required this.path, required this.onChanged, super.key});

  final String? path;
  final ValueChanged<String?> onChanged;

  Future<void> _pick(BuildContext context) async {
    final l10n = context.l10n;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.takePhoto),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.chooseFromGallery),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final file = await ImagePicker().pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 2000,
    );
    if (file == null) return;
    final stored = await persistReceipt(file.path);
    onChanged(stored);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (path == null) {
      return OutlinedButton.icon(
        onPressed: () => _pick(context),
        icon: const Icon(Icons.receipt_long),
        label: Text(l10n.attachReceipt),
      );
    }
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: () => showReceipt(context, path!),
          icon: const Icon(Icons.receipt_long),
          label: Text(l10n.viewReceipt),
        ),
        IconButton(
          tooltip: l10n.removeReceipt,
          onPressed: () => onChanged(null),
          icon: const Icon(Icons.close),
        ),
      ],
    );
  }
}

Future<void> showReceipt(BuildContext context, String path) {
  final image = receiptImage(path);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(dialogContext.l10n.receipt,
                style: dialogContext.text.titleMedium),
          ),
          Flexible(
            child: image == null
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(dialogContext.l10n.receiptMissing),
                  )
                : InteractiveViewer(child: Image(image: image)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(dialogContext.l10n.close),
          ),
        ],
      ),
    ),
  );
}

/// A date button for forms.
class DateButton extends StatelessWidget {
  const DateButton({
    required this.label,
    required this.date,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    super.key,
  });

  final String label;
  final DateTime date;
  final ValueChanged<DateTime> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surfaceAlt,
      borderRadius: AppRadius.medium,
      child: InkWell(
        borderRadius: AppRadius.medium,
        onTap: () async {
          final selected = await showDatePicker(
            context: context,
            firstDate: firstDate ?? DateTime(2020),
            lastDate: lastDate ?? DateTime(2100),
            initialDate: date,
          );
          if (selected != null) onChanged(selected);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.event_outlined,
                  size: 20, color: palette.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: context.text.labelMedium),
                    const SizedBox(height: 2),
                    Text(shortDate(date), style: context.text.bodyLarge),
                  ],
                ),
              ),
              Icon(Icons.expand_more_rounded, color: palette.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Swipe-to-delete background that follows the reading direction.
Widget deleteBackground() {
  return Builder(
    builder: (context) => Container(
      decoration: BoxDecoration(
        color: context.palette.error.withAlpha(36),
        borderRadius: AppRadius.large,
      ),
      alignment: AlignmentDirectional.centerEnd,
      padding: const EdgeInsetsDirectional.only(end: 24),
      child: Icon(Icons.delete_outline_rounded, color: context.palette.error),
    ),
  );
}

/// Budget / spent / remaining summary shared by the category screens:
/// the spent amount leads, with an animated progress bar against budget.
class SummaryMetricsCard extends ConsumerWidget {
  const SummaryMetricsCard({
    required this.summary,
    this.budgetLabel,
    this.spentLabel,
    this.isGoal = false,
    super.key,
  });

  final CategorySummary summary;
  final String? budgetLabel;
  final String? spentLabel;

  /// Goals (savings, purchases) treat going past the target as success.
  final bool isGoal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final currency = ref.watch(appCurrencyProvider);
    final palette = context.palette;
    final budget = summary.budgetMinor;
    final hasBudget = budget != null && budget > 0;
    final ratio = hasBudget ? summary.spentMinor / budget : 0.0;
    final over = hasBudget && summary.remainingMinor < 0 && !isGoal;
    final accent = AppColors.forCategory(summary.category.type);
    final barColor = over
        ? palette.error
        : isGoal && ratio >= 1
            ? palette.success
            : accent;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(spentLabel ?? l10n.spent,
                        style: context.text.labelMedium),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        formatAmount(summary.spentMinor, currency, whole: true),
                        style: context.text.headlineMedium
                            ?.copyWith(fontFeatures: AppTypography.tabular),
                      ),
                    ),
                  ],
                ),
              ),
              if (hasBudget)
                StatusPill(
                  label: '${(ratio * 100).round()}%',
                  color: barColor,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AnimatedProgressBar(value: ratio, color: barColor),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: MetricColumn(
                  label: budgetLabel ?? l10n.budget,
                  value:
                      hasBudget
                      ? formatAmount(budget, currency, whole: true)
                      : l10n.notSet,
                ),
              ),
              Container(width: 1, height: 32, color: palette.border),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: MetricColumn(
                  label: l10n.remaining,
                  value: budget == null
                      ? l10n.notSet
                      : formatAmount(summary.remainingMinor, currency,
                          whole: true),
                  valueColor: over ? palette.error : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Centered error message for failed loads.
class LoadError extends StatelessWidget {
  const LoadError(this.error, {super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: EmptyState(
        icon: Icons.error_outline_rounded,
        message: context.l10n.couldNotLoad('$error'),
      ),
    );
  }
}

/// Empty-list message.
class EmptyMessage extends StatelessWidget {
  const EmptyMessage(this.message,
      {this.icon = Icons.inbox_outlined,
      this.actionLabel,
      this.onAction,
      super.key});

  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: EmptyState(
        message: message,
        icon: icon,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
  }
}

/// Amount line for a transaction: the converted display amount, plus the
/// original amount when it was entered in another currency.
class TransactionAmount extends ConsumerWidget {
  const TransactionAmount({
    required this.amountMinor,
    required this.currency,
    required this.convertedMinor,
    super.key,
  });

  final int amountMinor;
  final String currency;
  final int convertedMinor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final display = ref.watch(appCurrencyProvider);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          currency == display
              ? formatMinor(amountMinor, currency)
              : formatAmount(convertedMinor, display),
          style: context.text.titleSmall
              ?.copyWith(fontFeatures: AppTypography.tabular),
        ),
        if (currency != display)
          Text(
            formatMinor(amountMinor, currency),
            style: context.text.labelSmall
                ?.copyWith(fontFeatures: AppTypography.tabular),
          ),
      ],
    );
  }
}
