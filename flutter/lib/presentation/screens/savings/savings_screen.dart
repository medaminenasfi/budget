import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n.dart';
import '../../../data/local/database.dart';
import '../../../logic/budget_providers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/goal_widgets.dart';
import '../../widgets/ui_kit.dart';
import '../settings/recurring_rules_screen.dart';

class SavingsScreen extends ConsumerWidget {
  const SavingsScreen({this.embedded = false, super.key});

  /// Inside the Plans tab the screen shows no app bar of its own.
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final summary = ref.watch(savingsSummaryProvider);
    final records = ref.watch(savingsRecordsProvider);
    return FabScrollScope(
      child: Scaffold(
        appBar: embedded
            ? null
            : AppBar(
                title: Text(l10n.savings),
                actions: [
                  IconButton(
                    tooltip: l10n.autoSave,
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => const AddRecurringRuleDialog(
                          initialKind: RuleKind.autoSave),
                    ),
                    icon: const Icon(Icons.event_repeat),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              ),
        body: summary.when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => LoadError(error),
          data: (savingSummary) => records.when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => LoadError(error),
            data: (items) {
              final query = ref.watch(savingsSearchProvider).toLowerCase();
              final visible = items
                  .where((item) =>
                      query.isEmpty || item.title.toLowerCase().contains(query))
                  .toList();
              return ListView(
                padding: AppSpacing.pagePadding,
                children: [
                  SummaryMetricsCard(
                    summary: savingSummary,
                    budgetLabel: l10n.goals,
                    spentLabel: l10n.saved,
                    isGoal: true,
                  ),
                  // How-it-works hint only until the first item exists.
                  if (items.isEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(l10n.savingsIntro,
                          style: context.text.bodySmall),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  AppSearchField(
                    hint: l10n.searchSavings,
                    initialValue: ref.read(savingsSearchProvider),
                    onChanged: (value) =>
                        ref.read(savingsSearchProvider.notifier).state = value,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (visible.isEmpty)
                    EmptyMessage(
                      l10n.noSavingsGoals,
                      icon: Icons.savings_outlined,
                    )
                  else
                    ...visible.map(
                      (item) => Dismissible(
                        key: ValueKey(item.id),
                        direction: DismissDirection.endToStart,
                        background: deleteBackground(),
                        onDismissed: (_) async {
                          await ref
                              .read(budgetRepositoryProvider)
                              .deleteSaving(item.id);
                          invalidateMoneyProviders(ref);
                        },
                        child: FundingItemCard(
                          item: item,
                          onAddMoney: () => showDialog<void>(
                            context: context,
                            builder: (_) => ContributeDialog(
                              item: item,
                              onSave: (amount) async {
                                await ref
                                    .read(budgetRepositoryProvider)
                                    .contributeToSaving(
                                      item: item,
                                      addMinor: amount,
                                    );
                                ref.invalidate(contributionsProvider(item.id));
                                invalidateMoneyProviders(ref);
                              },
                            ),
                          ),
                          onEdit: () => showDialog<void>(
                            context: context,
                            builder: (_) => AddSavingDialog(initial: item),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        floatingActionButton: AutoHideFab(
          child: FloatingActionButton.extended(
            heroTag: 'fab-savings',
            tooltip: l10n.addSavingsGoal,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const AddSavingDialog(),
            ),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.addGoal),
          ),
        ),
      ),
    );
  }
}

class AddSavingDialog extends ConsumerStatefulWidget {
  const AddSavingDialog({super.key, this.initial});

  final BudgetTransaction? initial;

  @override
  ConsumerState<AddSavingDialog> createState() => _AddSavingDialogState();
}

class _AddSavingDialogState extends ConsumerState<AddSavingDialog> {
  bool showErrors = false;
  final titleController = TextEditingController();
  final amountController = TextEditingController();
  late String currency;
  double rate = 1;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      titleController.text = initial.title;
      currency = initial.currency;
      amountController.text = minorToInput(initial.amountMinor, currency);
    } else {
      currency = ref.read(appCurrencyProvider);
    }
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
    final amount = parseCurrencyMinor(amountController.text, currency);
    final title = titleController.text.trim();
    if (title.isEmpty || amount == null || amount <= 0) {
      setState(() => showErrors = true);
      return;
    }
    final repository = ref.read(budgetRepositoryProvider);
    if (widget.initial == null) {
      await repository.addSavingGoal(
        title: title,
        amountMinor: amount,
        currency: currency,
      );
    } else {
      await repository.updateSaving(
        id: widget.initial!.id,
        title: title,
        amountMinor: amount,
        currency: currency,
      );
    }
    invalidateMoneyProviders(ref);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.initial == null ? l10n.addSavingsGoal : l10n.editGoal),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: titleController,
              decoration: InputDecoration(
                labelText: l10n.goalName,
                errorText: requiredFieldError(
                    context, showErrors, titleController.text),
              ),
              onChanged: (_) {
                if (showErrors) setState(() {});
              },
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
                labelText: l10n.goalAmount(currency),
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
