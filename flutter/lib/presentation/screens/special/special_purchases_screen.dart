import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n.dart';
import '../../../core/receipt_storage_web.dart'
    if (dart.library.io) '../../../core/receipt_storage_io.dart';
import '../../../data/local/database.dart';
import '../../../logic/budget_providers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/goal_widgets.dart';
import '../../widgets/ui_kit.dart';

class SpecialPurchasesScreen extends ConsumerWidget {
  const SpecialPurchasesScreen({this.embedded = false, super.key});

  /// Inside the Plans tab the screen shows no app bar of its own.
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final summary = ref.watch(specialSummaryProvider);
    final items = ref.watch(specialPurchasesProvider);
    return FabScrollScope(
      child: Scaffold(
        appBar: embedded ? null : AppBar(title: Text(l10n.specialPurchases)),
        body: summary.when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => LoadError(error),
          data: (purchaseSummary) => items.when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => LoadError(error),
            data: (list) {
              final query = ref.watch(specialSearchProvider).toLowerCase();
              final visible = list
                  .where((item) =>
                      query.isEmpty || item.title.toLowerCase().contains(query))
                  .toList();
              return ListView(
                padding: AppSpacing.pagePadding,
                children: [
                  SummaryMetricsCard(
                    summary: purchaseSummary,
                    budgetLabel: l10n.target,
                    spentLabel: l10n.funded,
                    isGoal: true,
                  ),
                  // How-it-works hint only until the first item exists.
                  if (list.isEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(l10n.specialIntro,
                          style: context.text.bodySmall),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  AppSearchField(
                    hint: l10n.searchPurchases,
                    initialValue: ref.read(specialSearchProvider),
                    onChanged: (value) =>
                        ref.read(specialSearchProvider.notifier).state = value,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (visible.isEmpty)
                    EmptyMessage(
                      l10n.noSpecialPurchases,
                      icon: Icons.shopping_bag_outlined,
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
                              .deleteSpecialPurchase(item.id);
                          await deleteReceipt(item.receiptPhotoPath);
                          invalidateMoneyProviders(ref);
                        },
                        child: FundingItemCard(
                          item: item,
                          onPurchasedChanged: (purchased) async {
                            await ref
                                .read(budgetRepositoryProvider)
                                .setPurchased(item, purchased);
                            invalidateMoneyProviders(ref);
                          },
                          onAddMoney: () => showDialog<void>(
                            context: context,
                            builder: (_) => ContributeDialog(
                              item: item,
                              onSave: (amount) async {
                                await ref
                                    .read(budgetRepositoryProvider)
                                    .contributeToSpecialPurchase(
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
                            builder: (_) =>
                                AddSpecialPurchaseDialog(initial: item),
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
            heroTag: 'fab-purchases',
            tooltip: l10n.addSpecialPurchase,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const AddSpecialPurchaseDialog(),
            ),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.addPurchase),
          ),
        ),
      ),
    );
  }
}

class AddSpecialPurchaseDialog extends ConsumerStatefulWidget {
  const AddSpecialPurchaseDialog({super.key, this.initial});

  final BudgetTransaction? initial;

  @override
  ConsumerState<AddSpecialPurchaseDialog> createState() =>
      _AddSpecialPurchaseDialogState();
}

class _AddSpecialPurchaseDialogState
    extends ConsumerState<AddSpecialPurchaseDialog> {
  bool showErrors = false;
  final titleController = TextEditingController();
  final amountController = TextEditingController();
  late String currency;
  double rate = 1;
  String? receiptPhotoPath;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      titleController.text = initial.title;
      currency = initial.currency;
      receiptPhotoPath = initial.receiptPhotoPath;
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
    if (titleController.text.trim().isEmpty || amount == null || amount <= 0) {
      setState(() => showErrors = true);
      return;
    }
    final repository = ref.read(budgetRepositoryProvider);
    final previousReceipt = widget.initial?.receiptPhotoPath;
    if (widget.initial == null) {
      await repository.addSpecialPurchase(
        title: titleController.text.trim(),
        amountMinor: amount,
        currency: currency,
        receiptPhotoPath: receiptPhotoPath,
      );
    } else {
      await repository.updateSpecialPurchase(
        id: widget.initial!.id,
        title: titleController.text.trim(),
        amountMinor: amount,
        currency: currency,
        receiptPhotoPath: receiptPhotoPath,
      );
    }
    if (previousReceipt != null && previousReceipt != receiptPhotoPath) {
      await deleteReceipt(previousReceipt);
    }
    invalidateMoneyProviders(ref);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(
          widget.initial == null ? l10n.addSpecialPurchase : l10n.editPurchase),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: titleController,
              decoration: InputDecoration(
                labelText: l10n.itemName,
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
                labelText: l10n.targetPrice(currency),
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
            ReceiptPicker(
              path: receiptPhotoPath,
              onChanged: (path) => setState(() => receiptPhotoPath = path),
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
