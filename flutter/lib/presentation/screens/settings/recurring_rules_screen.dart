import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n.dart';
import '../../../data/local/database.dart';
import '../../../data/models/default_categories.dart';
import '../../../logic/budget_providers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/ui_kit.dart';

/// Recurring expenses and auto-save rules (spec §7 / Phase 5).
class RecurringRulesScreen extends ConsumerWidget {
  const RecurringRulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final rules = ref.watch(recurringRulesProvider);
    final goals = ref.watch(savingsRecordsProvider).valueOrNull ?? const [];
    final goalNames = {for (final goal in goals) goal.id: goal.title};
    return FabScrollScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.recurringExpenses),
          actions: [
            IconButton(
              tooltip: l10n.processDueRules,
              onPressed: () async {
                final applied = await ref
                    .read(budgetRepositoryProvider)
                    .processDueRecurringRules(DateTime.now());
                invalidateMoneyProviders(ref);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.appliedCount(applied))),
                  );
                }
              },
              icon: const Icon(Icons.sync),
            ),
          ],
        ),
        body: rules.when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => LoadError(error),
          data: (items) => ListView(
            padding: AppSpacing.pagePadding,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(l10n.recurringIntro, style: context.text.bodySmall),
              ),
              const SizedBox(height: AppSpacing.md),
              if (items.isEmpty)
                EmptyMessage(l10n.noRecurringRules,
                    icon: Icons.event_repeat_outlined)
              else
                ...items.map(
                  (rule) {
                    final isAutoSave = rule.savingsGoalId != null;
                    final target = isAutoSave
                        ? l10n
                            .autoSaveInto(goalNames[rule.savingsGoalId] ?? '—')
                        : subcategoryLabel(l10n, rule.subcategory);
                    return AppCard(
                      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: CategoryIcon(
                          color: isAutoSave
                              ? AppColors.savings
                              : AppColors.primary,
                          icon: isAutoSave
                              ? Icons.savings_outlined
                              : Icons.repeat_rounded,
                        ),
                        title: Text(rule.title,
                            style: context.text.titleSmall?.copyWith(
                                color: rule.active
                                    ? null
                                    : context.palette.textMuted)),
                        subtitle: Text(
                          '${formatMinor(rule.amountMinor, rule.currency)} · '
                          '${frequencyLabel(l10n, rule.frequency)} · $target\n'
                          '${rule.active ? l10n.nextDue(shortDate(rule.nextDueDate)) : l10n.rulePaused}',
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: rule.active,
                              onChanged: (on) async {
                                await ref
                                    .read(budgetRepositoryProvider)
                                    .setRecurringRuleActive(rule.id, on);
                                ref.invalidate(recurringRulesProvider);
                              },
                            ),
                            IconButton(
                              tooltip: l10n.delete,
                              onPressed: () async {
                                await ref
                                    .read(budgetRepositoryProvider)
                                    .deleteRecurringRule(rule.id);
                                ref.invalidate(recurringRulesProvider);
                              },
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
        floatingActionButton: AutoHideFab(
          child: FloatingActionButton(
            heroTag: 'fab-recurring',
            tooltip: l10n.addRecurring,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const AddRecurringRuleDialog(),
            ),
            child: const Icon(Icons.add),
          ),
        ),
      ),
    );
  }
}

enum RuleKind { expense, autoSave }

class AddRecurringRuleDialog extends ConsumerStatefulWidget {
  const AddRecurringRuleDialog(
      {this.initialKind = RuleKind.expense, super.key});

  final RuleKind initialKind;

  @override
  ConsumerState<AddRecurringRuleDialog> createState() =>
      _AddRecurringRuleDialogState();
}

class _AddRecurringRuleDialogState
    extends ConsumerState<AddRecurringRuleDialog> {
  bool showErrors = false;
  final titleController = TextEditingController();
  final amountController = TextEditingController();
  late RuleKind kind = widget.initialKind;
  String subcategory = 'Subscriptions';
  String frequency = 'monthly';
  late String currency = ref.read(appCurrencyProvider);
  double rate = 1;
  DateTime nextDueDate = DateTime.now();
  BudgetTransaction? goal;

  @override
  void initState() {
    super.initState();
    _loadRate();
  }

  Future<void> _loadRate() async {
    final loadedRate =
        await ref.read(budgetRepositoryProvider).exchangeRate(currency);
    if (mounted) setState(() => rate = loadedRate);
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final l10n = context.l10n;
    final amount = parseCurrencyMinor(amountController.text, currency);
    if (amount == null || amount <= 0) {
      setState(() => showErrors = true);
      return;
    }
    if (kind == RuleKind.autoSave && goal == null) return;
    final title = titleController.text.trim().isNotEmpty
        ? titleController.text.trim()
        : kind == RuleKind.autoSave
            ? l10n.autoSaveInto(goal!.title)
            : '';
    if (title.isEmpty) {
      setState(() => showErrors = true);
      return;
    }
    await ref.read(budgetRepositoryProvider).addRecurringRule(
          title: title,
          categoryType: kind == RuleKind.autoSave ? 'savings' : 'monthly',
          subcategory: kind == RuleKind.autoSave ? '' : subcategory,
          amountMinor: amount,
          currency: currency,
          frequency: frequency,
          nextDueDate:
              DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day),
          savingsGoalId: kind == RuleKind.autoSave ? goal!.id : null,
        );
    invalidateMoneyProviders(ref);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final goals = ref.watch(savingsRecordsProvider).valueOrNull ?? const [];
    final openGoals = goals.where((item) => !item.isPurchased).toList();
    return AlertDialog(
      title: Text(l10n.addRecurring),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedButton<RuleKind>(
              segments: [
                ButtonSegment(
                  value: RuleKind.expense,
                  icon: const Icon(Icons.receipt_long),
                  label: Text(l10n.ruleKindExpense),
                ),
                ButtonSegment(
                  value: RuleKind.autoSave,
                  icon: const Icon(Icons.savings_outlined),
                  label: Text(l10n.autoSave),
                ),
              ],
              selected: {kind},
              onSelectionChanged: (value) => setState(() => kind = value.first),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleController,
              decoration: InputDecoration(
                labelText: l10n.titleLabel,
                errorText: kind == RuleKind.expense
                    ? requiredFieldError(
                        context, showErrors, titleController.text)
                    : null,
                hintText: kind == RuleKind.expense ? l10n.recurringHint : null,
              ),
            ),
            const SizedBox(height: 12),
            if (kind == RuleKind.expense)
              DropdownButtonFormField<String>(
                initialValue: subcategory,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.categoryLabel),
                items: [
                  for (final cat in kExpenseSubcategories)
                    DropdownMenuItem(
                      value: cat['name'] as String,
                      child:
                          Text(subcategoryLabel(l10n, cat['name'] as String)),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => subcategory = value ?? subcategory),
              )
            else if (openGoals.isEmpty)
              Text(l10n.noGoalsForAutoSave,
                  style: TextStyle(color: context.palette.warning))
            else
              DropdownButtonFormField<int>(
                initialValue: goal?.id,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.savingsGoal),
                items: [
                  for (final item in openGoals)
                    DropdownMenuItem(value: item.id, child: Text(item.title)),
                ],
                onChanged: (id) {
                  final selected =
                      openGoals.firstWhere((item) => item.id == id);
                  setState(() {
                    goal = selected;
                    currency = selected.currency;
                  });
                  _loadRate();
                },
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: frequency,
              decoration: InputDecoration(labelText: l10n.frequency),
              items: [
                for (final value in ['weekly', 'monthly', 'yearly'])
                  DropdownMenuItem(
                      value: value, child: Text(frequencyLabel(l10n, value))),
              ],
              onChanged: (value) =>
                  setState(() => frequency = value ?? 'monthly'),
            ),
            const SizedBox(height: 12),
            CurrencyDropdown(
              value: currency,
              onChanged: (value) {
                setState(() => currency = value);
                _loadRate();
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountController,
              decoration: InputDecoration(
                labelText: l10n.amountIn(currency),
                errorText: amountFieldError(
                    context, showErrors, amountController.text, currency),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
            ),
            ConvertedPreview(
              amountText: amountController.text,
              currency: currency,
              rate: rate,
            ),
            const SizedBox(height: 12),
            DateButton(
              label: l10n.firstDueDate,
              date: nextDueDate,
              onChanged: (date) => setState(() => nextDueDate = date),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: save, child: Text(l10n.save)),
      ],
    );
  }
}
