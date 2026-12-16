import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../data/local/database.dart';
import '../../data/repositories/budget_repository.dart';
import '../../logic/budget_providers.dart';
import 'common_widgets.dart';

/// Card for a savings goal or a special purchase: progress, add money,
/// history, and (for purchases) the purchased toggle.
class FundingItemCard extends ConsumerWidget {
  const FundingItemCard({
    required this.item,
    required this.onAddMoney,
    required this.onEdit,
    this.onPurchasedChanged,
    super.key,
  });

  final BudgetTransaction item;
  final VoidCallback onAddMoney;
  final VoidCallback onEdit;

  /// Only for special purchases (spec §6 — purchased toggle).
  final ValueChanged<bool>? onPurchasedChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final saved = fundedAmount(
      item.notes,
      targetMinor: item.amountMinor,
      completed: item.isPurchased,
    );
    final remaining = item.amountMinor - saved;
    final progress = item.amountMinor == 0
        ? 0.0
        : (saved / item.amountMinor).clamp(0.0, 1.0);
    final done = item.isPurchased || remaining <= 0;
    final display = ref.watch(appCurrencyProvider);
    final foreign = item.currency != display;
    return Card(
      elevation: 0,
      color: surfaceCardColor(context),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (onPurchasedChanged != null)
                  Checkbox(
                    value: item.isPurchased,
                    onChanged: (value) => onPurchasedChanged!(value ?? false),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          decoration:
                              item.isPurchased && onPurchasedChanged != null
                                  ? TextDecoration.lineThrough
                                  : null,
                        ),
                      ),
                      Text(
                        foreign
                            ? '${formatMinor(item.amountMinor, item.currency)} ≈ '
                                '${formatAmount(item.convertedAmountMinor, display)}'
                            : formatMinor(item.amountMinor, item.currency),
                        style: TextStyle(
                            color: subtleTextColor(context), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (item.receiptPhotoPath != null)
                  IconButton(
                    tooltip: l10n.viewReceipt,
                    onPressed: () => showReceipt(context, item.receiptPhotoPath!),
                    icon: const Icon(Icons.receipt_long, size: 20),
                  ),
                IconButton(
                  tooltip: l10n.history,
                  onPressed: () => showContributionHistory(context, item),
                  icon: const Icon(Icons.history, size: 20),
                ),
                IconButton(
                  tooltip: l10n.edit,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: LinearProgressIndicator(value: progress),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.isPurchased && onPurchasedChanged != null
                        ? l10n.purchased
                        : done
                            ? l10n.completedAmount(
                                formatMinor(item.amountMinor, item.currency))
                            : l10n.savedRemaining(
                                formatMinor(saved, item.currency),
                                formatMinor(remaining, item.currency),
                              ),
                    style: TextStyle(
                      color:
                          done ? Colors.green.shade700 : subtleTextColor(context),
                    ),
                  ),
                ),
                if (!done)
                  TextButton.icon(
                    onPressed: onAddMoney,
                    icon: const Icon(Icons.add),
                    label: Text(l10n.addMoney),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Add money to a goal, in the goal's own currency.
class ContributeDialog extends StatefulWidget {
  const ContributeDialog({
    required this.item,
    required this.onSave,
    super.key,
  });

  final BudgetTransaction item;
  final Future<void> Function(int addMinor) onSave;

  @override
  State<ContributeDialog> createState() => _ContributeDialogState();
}

class _ContributeDialogState extends State<ContributeDialog> {
  final amountController = TextEditingController();

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final amount =
        parseCurrencyMinor(amountController.text, widget.item.currency);
    if (amount == null || amount <= 0) return;
    await widget.onSave(amount);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = widget.item;
    final saved = fundedAmount(
      item.notes,
      targetMinor: item.amountMinor,
      completed: item.isPurchased,
    );
    final remaining = (item.amountMinor - saved).clamp(0, item.amountMinor);
    return AlertDialog(
      title: Text(l10n.addMoneyTo(item.title)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.targetSavedRemaining(
            formatMinor(item.amountMinor, item.currency),
            formatMinor(saved, item.currency),
            formatMinor(remaining.toInt(), item.currency),
          )),
          const SizedBox(height: 12),
          TextField(
            controller: amountController,
            decoration: InputDecoration(labelText: l10n.amountIn(item.currency)),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: save, child: Text(l10n.add)),
      ],
    );
  }
}

/// The saving log of a goal (spec §6 — saving transaction log).
Future<void> showContributionHistory(
    BuildContext context, BudgetTransaction item) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      builder: (context, controller) => Consumer(
        builder: (context, ref, _) {
          final l10n = context.l10n;
          final log = ref.watch(contributionsProvider(item.id));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(
                  '${l10n.history} · ${item.title}',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              Expanded(
                child: log.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => LoadError(error),
                  data: (entries) => entries.isEmpty
                      ? EmptyMessage(l10n.noContributions)
                      : ListView.builder(
                          controller: controller,
                          itemCount: entries.length,
                          itemBuilder: (context, index) {
                            final entry = entries[index];
                            return ListTile(
                              leading: Icon(entry.recurringRuleId != null
                                  ? Icons.repeat
                                  : Icons.add_circle_outline),
                              title: Text(
                                  formatMinor(entry.amountMinor, item.currency)),
                              subtitle: Text(entry.recurringRuleId != null
                                  ? '${shortDate(entry.date)} · ${l10n.autoSaveTag}'
                                  : shortDate(entry.date)),
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
