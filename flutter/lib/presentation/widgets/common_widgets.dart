import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/l10n.dart';
import '../../core/receipt_storage_web.dart'
    if (dart.library.io) '../../core/receipt_storage_io.dart';
import '../../data/models/default_categories.dart';
import '../../data/repositories/budget_repository.dart';
import '../../logic/budget_providers.dart';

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
        for (final currency in currencies)
          DropdownMenuItem(value: currency, child: Text(currency)),
      ],
      onChanged: (selected) {
        if (selected != null) onChanged(selected);
      },
    );
  }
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
    final style = TextStyle(color: subtleTextColor(context), fontSize: 13);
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
              style: style.copyWith(color: Colors.orange.shade800),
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
            padding: const EdgeInsets.all(12),
            child: Text(dialogContext.l10n.receipt,
                style: const TextStyle(fontWeight: FontWeight.w700)),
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
    return OutlinedButton.icon(
      onPressed: () async {
        final selected = await showDatePicker(
          context: context,
          firstDate: firstDate ?? DateTime(2020),
          lastDate: lastDate ?? DateTime(2100),
          initialDate: date,
        );
        if (selected != null) onChanged(selected);
      },
      icon: const Icon(Icons.event, size: 18),
      label: Text('$label: ${shortDate(date)}'),
    );
  }
}

/// Swipe-to-delete background that follows the reading direction.
Widget deleteBackground() {
  return Container(
    color: Colors.red.shade100,
    alignment: AlignmentDirectional.centerEnd,
    padding: const EdgeInsetsDirectional.only(end: 20),
    child: const Icon(Icons.delete_outline, color: Colors.black87),
  );
}

/// Budget / spent / remaining card shared by the category screens.
class SummaryMetricsCard extends ConsumerWidget {
  const SummaryMetricsCard({
    required this.summary,
    this.budgetLabel,
    this.spentLabel,
    super.key,
  });

  final CategorySummary summary;
  final String? budgetLabel;
  final String? spentLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final currency = ref.watch(appCurrencyProvider);
    String value(int? amount) =>
        amount == null ? l10n.notSet : formatAmount(amount, currency);
    return Card(
      elevation: 0,
      color: surfaceCardColor(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            _metric(context, budgetLabel ?? l10n.budget,
                value(summary.budgetMinor)),
            _metric(context, spentLabel ?? l10n.spent,
                value(summary.spentMinor)),
            _metric(
              context,
              l10n.remaining,
              summary.budgetMinor == null
                  ? l10n.notSet
                  : formatAmount(summary.remainingMinor, currency),
              color: summary.budgetMinor != null && summary.remainingMinor < 0
                  ? Colors.red.shade700
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(BuildContext context, String label, String value,
      {Color? color}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: subtleTextColor(context))),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
                fontWeight: FontWeight.w700, fontSize: 15, color: color),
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
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(context.l10n.couldNotLoad('$error'),
            textAlign: TextAlign.center),
      ),
    );
  }
}

/// Empty-list message.
class EmptyMessage extends StatelessWidget {
  const EmptyMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Center(
        child: Text(message,
            textAlign: TextAlign.center,
            style: TextStyle(color: subtleTextColor(context))),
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
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        if (currency != display)
          Text(
            formatMinor(amountMinor, currency),
            style: TextStyle(color: subtleTextColor(context), fontSize: 11),
          ),
      ],
    );
  }
}
