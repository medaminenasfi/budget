import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n.dart';
import '../../../core/receipt_storage_web.dart'
    if (dart.library.io) '../../../core/receipt_storage_io.dart';
import '../../../data/local/database.dart';
import '../../../data/models/default_categories.dart';
import '../../../data/repositories/budget_repository.dart';
import '../../../logic/budget_providers.dart';
import '../../widgets/charts.dart';
import '../../widgets/common_widgets.dart';

class TravelScreen extends ConsumerWidget {
  const TravelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final trips = ref.watch(tripsProvider);
    final currency = ref.watch(appCurrencyProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.travel)),
      body: trips.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => LoadError(error),
        data: (list) => list.isEmpty
            ? EmptyMessage(l10n.noTrips)
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final progress = list[index];
                  final trip = progress.trip;
                  final ratio = progress.budgetMinor <= 0
                      ? 0.0
                      : (progress.spentMinor / progress.budgetMinor)
                          .clamp(0.0, 1.0);
                  return Dismissible(
                    key: ValueKey(trip.id),
                    direction: DismissDirection.endToStart,
                    background: deleteBackground(),
                    confirmDismiss: (_) => _confirmDelete(context, trip),
                    onDismissed: (_) async {
                      final expenses = await ref
                          .read(budgetRepositoryProvider)
                          .travelExpenses(trip.id);
                      await ref.read(budgetRepositoryProvider).deleteTrip(trip);
                      for (final expense in expenses) {
                        await deleteReceipt(expense.receiptPhotoPath);
                      }
                      invalidateMoneyProviders(ref);
                    },
                    child: Card(
                      elevation: 0,
                      color: surfaceCardColor(context),
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.flight)),
                        title: Text(trip.destination,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.tripDates(shortDate(trip.startDate),
                                shortDate(trip.endDate))),
                            Text(l10n.budgetRemaining(
                              formatAmount(progress.budgetMinor, currency),
                              formatAmount(progress.remainingMinor, currency),
                            )),
                            const SizedBox(height: 6),
                            LinearProgressIndicator(
                              value: ratio,
                              color: progress.remainingMinor < 0
                                  ? Colors.red.shade700
                                  : null,
                            ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          tooltip: l10n.editTrip,
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (_) => AddTripDialog(initial: trip),
                          ),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => TripDetailsScreen(trip: trip),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.addTrip,
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => const AddTripDialog(),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context, Trip trip) {
    final l10n = context.l10n;
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteTripTitle),
        content: Text(l10n.deleteTripBody(trip.destination)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
  }
}

class AddTripDialog extends ConsumerStatefulWidget {
  const AddTripDialog({super.key, this.initial});

  final Trip? initial;

  @override
  ConsumerState<AddTripDialog> createState() => _AddTripDialogState();
}

class _AddTripDialogState extends ConsumerState<AddTripDialog> {
  final destinationController = TextEditingController();
  final budgetController = TextEditingController();
  DateTime startDate = DateTime.now();
  DateTime endDate = DateTime.now().add(const Duration(days: 7));
  int _existingSpent = 0;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      destinationController.text = initial.destination;
      startDate = initial.startDate;
      endDate = initial.endDate;
      _loadExistingTripValues(initial);
    }
  }

  Future<void> _loadExistingTripValues(Trip trip) async {
    final budget = await ref.read(tripBudgetProvider(trip.budgetId).future);
    final expenses =
        await ref.read(budgetRepositoryProvider).travelExpenses(trip.id);
    if (!mounted) return;
    setState(() {
      budgetController.text = minorToInput(budget.amountMinor, 'TND');
      _existingSpent = expenses.fold<int>(
          0, (sum, expense) => sum + expense.convertedAmountMinor);
    });
  }

  @override
  void dispose() {
    destinationController.dispose();
    budgetController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final budget = parseTnd(budgetController.text);
    if (destinationController.text.trim().isEmpty ||
        budget == null ||
        budget <= 0) {
      return;
    }
    final repository = ref.read(budgetRepositoryProvider);
    if (widget.initial == null) {
      await repository.addTrip(
        destination: destinationController.text.trim(),
        startDate: startDate,
        endDate: endDate,
        budgetMinor: budget,
      );
    } else {
      await repository.updateTrip(
        trip: widget.initial!,
        destination: destinationController.text.trim(),
        startDate: startDate,
        endDate: endDate,
        budgetMinor: budget,
      );
      ref.invalidate(tripBudgetProvider(widget.initial!.budgetId));
    }
    invalidateMoneyProviders(ref);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currency = ref.watch(appCurrencyProvider);
    final budget = parseTnd(budgetController.text) ?? 0;
    return AlertDialog(
      title: Text(widget.initial == null ? l10n.addTrip : l10n.editTrip),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: destinationController,
              decoration: InputDecoration(labelText: l10n.destination),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: budgetController,
              decoration: InputDecoration(labelText: l10n.budgetIn('TND')),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
            ),
            if (currency != 'TND' && budget > 0)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.convertedPreview(formatAmount(budget, currency)),
                  style:
                      TextStyle(color: subtleTextColor(context), fontSize: 13),
                ),
              ),
            if (_existingSpent > 0)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.existingExpenses(
                    formatAmount(_existingSpent, currency),
                    formatAmount(budget - _existingSpent, currency),
                  ),
                  style: TextStyle(color: subtleTextColor(context)),
                ),
              ),
            const SizedBox(height: 12),
            DateButton(
              label: l10n.startLabel,
              date: startDate,
              onChanged: (selected) => setState(() {
                startDate = selected;
                if (endDate.isBefore(startDate)) endDate = startDate;
              }),
            ),
            const SizedBox(height: 8),
            DateButton(
              label: l10n.endLabel,
              date: endDate,
              firstDate: startDate,
              onChanged: (selected) => setState(() => endDate = selected),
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

class TripDetailsScreen extends ConsumerWidget {
  const TripDetailsScreen({required this.trip, super.key});

  final Trip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final budget = ref.watch(tripBudgetProvider(trip.budgetId));
    final expenses = ref.watch(travelExpensesProvider(trip.id));
    return Scaffold(
      appBar: AppBar(title: Text(trip.destination)),
      body: budget.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => LoadError(error),
        data: (tripBudget) => expenses.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => LoadError(error),
          data: (items) {
            final query =
                ref.watch(travelSearchProvider(trip.id)).toLowerCase();
            final visible = items
                .where((item) =>
                    query.isEmpty ||
                    item.title.toLowerCase().contains(query) ||
                    subcategoryLabel(l10n, item.subcategory)
                        .toLowerCase()
                        .contains(query))
                .toList();
            final spent = items.fold(
                0, (total, item) => total + item.convertedAmountMinor);
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: [
                SummaryMetricsCard(
                  summary: CategorySummary(
                    category: const Category(
                      id: 0,
                      type: 'travel',
                      name: '',
                      icon: 'flight_takeoff',
                      colorValue: 0,
                    ),
                    budgetMinor: tripBudget.amountMinor,
                    spentMinor: spent,
                  ),
                ),
                const SizedBox(height: 18),
                SpendingPieChart(items: items),
                if (items.isNotEmpty) const SizedBox(height: 18),
                TextField(
                  decoration: InputDecoration(
                    labelText: l10n.searchTravel,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (value) => ref
                      .read(travelSearchProvider(trip.id).notifier)
                      .state = value,
                ),
                const SizedBox(height: 18),
                if (visible.isEmpty)
                  EmptyMessage(l10n.noTripExpenses)
                else
                  ...visible.map(
                    (item) => Dismissible(
                      key: ValueKey(item.id),
                      direction: DismissDirection.endToStart,
                      background: deleteBackground(),
                      onDismissed: (_) async {
                        await ref
                            .read(budgetRepositoryProvider)
                            .deleteTravelExpense(item.id);
                        await deleteReceipt(item.receiptPhotoPath);
                        ref.invalidate(travelExpensesProvider(trip.id));
                        invalidateMoneyProviders(ref);
                      },
                      child: Card(
                        elevation: 0,
                        color: surfaceCardColor(context),
                        child: ListTile(
                          title: Text(item.title),
                          subtitle: Row(
                            children: [
                              Flexible(
                                child: Text(
                                    '${subcategoryLabel(l10n, item.subcategory)} · ${shortDate(item.date)}'),
                              ),
                              if (item.receiptPhotoPath != null)
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: l10n.viewReceipt,
                                  onPressed: () => showReceipt(
                                      context, item.receiptPhotoPath!),
                                  icon: const Icon(Icons.receipt_long,
                                      size: 18),
                                ),
                            ],
                          ),
                          trailing: TransactionAmount(
                            amountMinor: item.amountMinor,
                            currency: item.currency,
                            convertedMinor: item.convertedAmountMinor,
                          ),
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => AddTravelExpenseDialog(
                              trip: trip,
                              initial: item,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.addTravelExpense,
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => AddTravelExpenseDialog(trip: trip),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class AddTravelExpenseDialog extends ConsumerStatefulWidget {
  const AddTravelExpenseDialog({
    required this.trip,
    this.initial,
    super.key,
  });

  final Trip trip;
  final BudgetTransaction? initial;

  @override
  ConsumerState<AddTravelExpenseDialog> createState() =>
      _AddTravelExpenseDialogState();
}

class _AddTravelExpenseDialogState
    extends ConsumerState<AddTravelExpenseDialog> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();
  String category = kTravelSubcategories.first;
  late String currency;
  double rate = 1;
  String? receiptPhotoPath;
  late DateTime date;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      titleController.text = initial.title;
      category = initial.subcategory ?? 'Other';
      currency = initial.currency;
      receiptPhotoPath = initial.receiptPhotoPath;
      amountController.text = minorToInput(initial.amountMinor, currency);
      date = initial.date;
    } else {
      currency = ref.read(appCurrencyProvider);
      final today = DateTime.now();
      final start = widget.trip.startDate;
      final end = widget.trip.endDate;
      date = today.isBefore(start) || today.isAfter(end) ? start : today;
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
      return;
    }
    final repository = ref.read(budgetRepositoryProvider);
    final previousReceipt = widget.initial?.receiptPhotoPath;
    if (widget.initial == null) {
      await repository.addTravelExpense(
        tripId: widget.trip.id,
        title: titleController.text.trim(),
        subcategory: category,
        amountMinor: amount,
        currency: currency,
        date: date,
        receiptPhotoPath: receiptPhotoPath,
      );
    } else {
      await repository.updateTravelExpense(
        id: widget.initial!.id,
        title: titleController.text.trim(),
        subcategory: category,
        amountMinor: amount,
        currency: currency,
        date: date,
        receiptPhotoPath: receiptPhotoPath,
      );
    }
    if (previousReceipt != null && previousReceipt != receiptPhotoPath) {
      await deleteReceipt(previousReceipt);
    }
    ref.invalidate(travelExpensesProvider(widget.trip.id));
    invalidateMoneyProviders(ref);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final categories = [
      ...kTravelSubcategories,
      if (!kTravelSubcategories.contains(category)) category,
    ];
    return AlertDialog(
      title: Text(widget.initial == null
          ? l10n.addTravelExpense
          : l10n.editTravelExpense),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: titleController,
              decoration: InputDecoration(labelText: l10n.titleLabel),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: InputDecoration(labelText: l10n.categoryLabel),
              items: [
                for (final value in categories)
                  DropdownMenuItem(
                      value: value, child: Text(subcategoryLabel(l10n, value))),
              ],
              onChanged: (value) =>
                  setState(() => category = value ?? category),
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
            DateButton(
              label: l10n.dateLabel,
              date: date,
              onChanged: (value) => setState(() => date = value),
            ),
            const SizedBox(height: 8),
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
