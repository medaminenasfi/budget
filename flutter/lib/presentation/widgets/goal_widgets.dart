import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../data/local/database.dart';
import '../../data/repositories/budget_repository.dart';
import '../../logic/budget_providers.dart';
import 'common_widgets.dart';
import 'ui_kit.dart';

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
    final isPurchase = onPurchasedChanged != null;
    final palette = context.palette;
    final accent = isPurchase ? AppColors.special : AppColors.savings;
    final doneColor = palette.success;
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      onTap: onEdit,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.md, AppSpacing.xs, AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryIcon(
                icon: done
                    ? Icons.check_rounded
                    : isPurchase
                        ? Icons.shopping_bag_outlined
                        : Icons.savings_outlined,
                color: done ? doneColor : accent,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: context.text.titleSmall?.copyWith(
                        decoration: item.isPurchased && isPurchase
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      foreign
                          ? '${formatMinor(item.amountMinor, item.currency)} ≈ '
                              '${formatAmount(item.convertedAmountMinor, display)}'
                          : formatMinor(item.amountMinor, item.currency),
                      style: context.text.bodySmall
                          ?.copyWith(fontFeatures: AppTypography.tabular),
                    ),
                  ],
                ),
              ),
              if (item.receiptPhotoPath != null)
                IconButton(
                  tooltip: l10n.viewReceipt,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => showReceipt(context, item.receiptPhotoPath!),
                  icon: Icon(Icons.receipt_long_outlined,
                      size: 20, color: palette.textSecondary),
                ),
              IconButton(
                tooltip: l10n.history,
                visualDensity: VisualDensity.compact,
                onPressed: () => showContributionHistory(context, item),
                icon: Icon(Icons.history_rounded,
                    size: 20, color: palette.textSecondary),
              ),
              if (isPurchase)
                Tooltip(
                  message: l10n.purchased,
                  child: Checkbox(
                    value: item.isPurchased,
                    onChanged: (value) => onPurchasedChanged!(value ?? false),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
            child: AnimatedProgressBar(
              value: progress,
              height: 6,
              color: done ? doneColor : accent,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Text(
                  item.isPurchased && isPurchase
                      ? l10n.purchased
                      : done
                          ? l10n.completedAmount(
                              formatMinor(item.amountMinor, item.currency))
                          : l10n.savedRemaining(
                              formatMinor(saved, item.currency),
                              formatMinor(remaining, item.currency),
                            ),
                  style: context.text.bodySmall?.copyWith(
                    color: done ? doneColor : null,
                    fontWeight: done ? FontWeight.w700 : null,
                  ),
                ),
              ),
              if (!done)
                TextButton.icon(
                  onPressed: onAddMoney,
                  style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l10n.addMoney),
                ),
            ],
          ),
        ],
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
  bool showErrors = false;
  final amountController = TextEditingController();

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final amount =
        parseCurrencyMinor(amountController.text, widget.item.currency);
    if (amount == null || amount <= 0) {
      setState(() => showErrors = true);
      return;
    }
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
            decoration: InputDecoration(
              labelText: l10n.amountIn(item.currency),
              errorText: amountFieldError(
                  context, showErrors, amountController.text, item.currency),
            ),
            onChanged: (_) {
              if (showErrors) setState(() {});
            },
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
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page, 0, AppSpacing.page, AppSpacing.xs),
                child: Text(
                  '${l10n.history} · ${item.title}',
                  style: context.text.titleLarge,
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
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.page),
                              leading: CategoryIcon(
                                size: 40,
                                color: context.palette.success,
                                icon: entry.recurringRuleId != null
                                    ? Icons.repeat_rounded
                                    : Icons.add_rounded,
                              ),
                              title: Text(
                                  '+${formatMinor(entry.amountMinor, item.currency)}',
                                  style: context.text.titleSmall?.copyWith(
                                      fontFeatures: AppTypography.tabular)),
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
