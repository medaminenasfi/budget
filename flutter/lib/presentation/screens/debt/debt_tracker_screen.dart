import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n.dart';
import '../../../data/local/database.dart';
import '../../../logic/budget_providers.dart';
import '../../widgets/common_widgets.dart';
import '../settings/exchange_rates_screen.dart';

class DebtTrackerScreen extends ConsumerWidget {
  const DebtTrackerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final debts = ref.watch(debtsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.debtTracker),
        actions: [
          IconButton(
            tooltip: l10n.exchangeRates,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ExchangeRatesScreen()),
            ),
            icon: const Icon(Icons.currency_exchange),
          ),
        ],
      ),
      body: debts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => LoadError(error),
        data: (items) {
          final owe = items.where((debt) => debt.direction == 'i_owe').toList();
          final owed =
              items.where((debt) => debt.direction != 'i_owe').toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              _DebtTotals(items: items),
              const SizedBox(height: 18),
              if (items.isEmpty) EmptyMessage(l10n.noActiveDebtsLong),
              if (owe.isNotEmpty) ...[
                _sectionTitle(context, l10n.iOwe),
                ...owe.map((debt) => _DebtTile(debt: debt)),
              ],
              if (owed.isNotEmpty) ...[
                _sectionTitle(context, l10n.owedToMe),
                ...owed.map((debt) => _DebtTile(debt: debt)),
              ],
              const SizedBox(height: 24),
              _sectionTitle(context, l10n.settledHistory),
              Consumer(builder: (context, ref, _) {
                final settled = ref.watch(settledDebtsProvider);
                return settled.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (done) => done.isEmpty
                      ? Text(l10n.noSettledDebts,
                          style: TextStyle(color: subtleTextColor(context)))
                      : Column(
                          children: [
                            for (final debt in done)
                              ListTile(
                                leading: const Icon(Icons.check_circle_outline,
                                    color: Colors.green),
                                title: Text(debt.personName),
                                subtitle: Text(
                                  '${debt.direction == 'i_owe' ? l10n.iOwe : l10n.owedToMe}'
                                  ' · ${l10n.settled}',
                                ),
                                trailing: Text(formatMinor(
                                    debt.originalAmountMinor ?? debt.amountMinor,
                                    debt.currency)),
                                onLongPress: () async {
                                  await ref
                                      .read(budgetRepositoryProvider)
                                      .deleteDebt(debt.id);
                                  ref.invalidate(settledDebtsProvider);
                                },
                              ),
                          ],
                        ),
                );
              }),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.addDebt,
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => const AddDebtDialog(),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}

class _DebtTile extends ConsumerWidget {
  const _DebtTile({required this.debt});

  final Debt debt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final iOwe = debt.direction == 'i_owe';
    final overdue = debt.dueDate != null &&
        debt.dueDate!.isBefore(DateTime.now().subtract(const Duration(days: 1)));
    final original = debt.originalAmountMinor;
    return Dismissible(
      key: ValueKey(debt.id),
      direction: DismissDirection.endToStart,
      background: deleteBackground(),
      onDismissed: (_) async {
        await ref.read(budgetRepositoryProvider).deleteDebt(debt.id);
        invalidateMoneyProviders(ref);
      },
      child: Card(
        elevation: 0,
        color: surfaceCardColor(context),
        child: ListTile(
          leading: CircleAvatar(
            child: Icon(iOwe ? Icons.arrow_upward : Icons.arrow_downward),
          ),
          title: Text(debt.personName),
          subtitle: Text(
            [
              if (debt.dueDate != null) l10n.dueOn(shortDate(debt.dueDate!)),
              if (original != null && original != debt.amountMinor)
                l10n.originalAmount(formatMinor(original, debt.currency)),
              if (debt.notes != null) debt.notes!,
            ].join(' · '),
            style: TextStyle(color: overdue ? Colors.red.shade700 : null),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatMinor(debt.amountMinor, debt.currency),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(
                l10n.remaining,
                style: TextStyle(color: subtleTextColor(context), fontSize: 11),
              ),
            ],
          ),
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => PayDebtDialog(debt: debt),
          ),
        ),
      ),
    );
  }
}

class _DebtTotals extends ConsumerWidget {
  const _DebtTotals({required this.items});

  final List<Debt> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final currency = ref.watch(appCurrencyProvider);
    final owe = items
        .where((debt) => debt.direction == 'i_owe')
        .fold<int>(0, (sum, debt) => sum + debt.convertedAmountMinor);
    final owed = items
        .where((debt) => debt.direction == 'owed_to_me')
        .fold<int>(0, (sum, debt) => sum + debt.convertedAmountMinor);
    Widget metric(String label, int amount, {Color? color}) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: subtleTextColor(context))),
              const SizedBox(height: 4),
              Text(formatAmount(amount, currency),
                  style: TextStyle(fontWeight: FontWeight.w700, color: color)),
            ],
          ),
        );
    return Card(
      elevation: 0,
      color: surfaceCardColor(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            metric(l10n.iOwe, owe),
            metric(l10n.owedToMe, owed),
            metric(l10n.net, owed - owe,
                color: owed - owe < 0 ? Colors.red.shade700 : null),
          ],
        ),
      ),
    );
  }
}

class AddDebtDialog extends ConsumerStatefulWidget {
  const AddDebtDialog({super.key});

  @override
  ConsumerState<AddDebtDialog> createState() => _AddDebtDialogState();
}

class _AddDebtDialogState extends ConsumerState<AddDebtDialog> {
  final personController = TextEditingController();
  final amountController = TextEditingController();
  final notesController = TextEditingController();
  String direction = 'i_owe';
  late String currency;
  double rate = 1;
  DateTime? dueDate;

  @override
  void initState() {
    super.initState();
    currency = ref.read(appCurrencyProvider);
    _loadRate();
  }

  Future<void> _loadRate() async {
    final loadedRate =
        await ref.read(budgetRepositoryProvider).exchangeRate(currency);
    if (mounted) setState(() => rate = loadedRate);
  }

  @override
  void dispose() {
    personController.dispose();
    amountController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final amount = parseCurrencyMinor(amountController.text, currency);
    if (personController.text.trim().isEmpty || amount == null || amount <= 0) {
      return;
    }
    await ref.read(budgetRepositoryProvider).addDebt(
          personName: personController.text.trim(),
          direction: direction,
          amountMinor: amount,
          currency: currency,
          dueDate: dueDate,
          notes: notesController.text.trim().isEmpty
              ? null
              : notesController.text.trim(),
        );
    invalidateMoneyProviders(ref);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.addDebt),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: personController,
              decoration: InputDecoration(labelText: l10n.person),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'i_owe', label: Text(l10n.iOwe)),
                ButtonSegment(value: 'owed_to_me', label: Text(l10n.owedToMe)),
              ],
              selected: {direction},
              onSelectionChanged: (value) =>
                  setState(() => direction = value.first),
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
              decoration: InputDecoration(labelText: l10n.amountIn(currency)),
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
            TextField(
              controller: notesController,
              decoration: InputDecoration(labelText: l10n.notes),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DateButton(
                    label: l10n.dueDate,
                    date: dueDate ?? DateTime.now(),
                    onChanged: (value) => setState(() => dueDate = value),
                  ),
                ),
                if (dueDate != null)
                  IconButton(
                    tooltip: l10n.clearAll,
                    onPressed: () => setState(() => dueDate = null),
                    icon: const Icon(Icons.close),
                  ),
              ],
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

class PayDebtDialog extends ConsumerStatefulWidget {
  const PayDebtDialog({required this.debt, super.key});

  final Debt debt;

  @override
  ConsumerState<PayDebtDialog> createState() => _PayDebtDialogState();
}

class _PayDebtDialogState extends ConsumerState<PayDebtDialog> {
  final amountController = TextEditingController();
  bool recordAsExpense = false;

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  Future<void> _pay(int amount) async {
    final l10n = context.l10n;
    await ref.read(budgetRepositoryProvider).payDebt(
          debt: widget.debt,
          payMinor: amount,
          recordAsExpenseTitle: recordAsExpense
              ? l10n.debtPaymentTitle(widget.debt.personName)
              : null,
        );
    invalidateMoneyProviders(ref);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> save() async {
    final amount =
        parseCurrencyMinor(amountController.text, widget.debt.currency);
    if (amount == null || amount <= 0) return;
    await _pay(amount);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final debt = widget.debt;
    final iOwe = debt.direction == 'i_owe';
    return AlertDialog(
      title: Text(iOwe ? l10n.payPerson(debt.personName) : l10n.receiveFrom(debt.personName)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.remainingAmount(formatMinor(debt.amountMinor, debt.currency))),
          const SizedBox(height: 12),
          TextField(
            controller: amountController,
            decoration: InputDecoration(labelText: l10n.payment(debt.currency)),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
          ),
          if (iOwe)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: recordAsExpense,
              onChanged: (value) =>
                  setState(() => recordAsExpense = value ?? false),
              title: Text(l10n.recordAsExpense),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => _pay(debt.amountMinor),
          child: Text(l10n.settleAll),
        ),
        FilledButton(onPressed: save, child: Text(l10n.pay)),
      ],
    );
  }
}
