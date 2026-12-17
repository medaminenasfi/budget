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
import '../../widgets/ui_kit.dart';

class TravelScreen extends ConsumerWidget {
  const TravelScreen({this.embedded = false, super.key});

  /// Inside the Plans tab the screen shows no app bar of its own.
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final trips = ref.watch(tripsProvider);
    final currency = ref.watch(appCurrencyProvider);
    void addTrip() => showDialog<void>(
          context: context,
          builder: (_) => const AddTripDialog(),
        );
    return FabScrollScope(
      child: Scaffold(
        appBar: embedded ? null : AppBar(title: Text(l10n.travel)),
        body: trips.when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => LoadError(error),
          data: (list) => list.isEmpty
              ? EmptyMessage(
                  l10n.noTripsHint,
                  icon: Icons.flight_takeoff_rounded,
                )
              : ListView.separated(
                  padding: AppSpacing.pagePadding,
                  itemCount: list.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final progress = list[index];
                    final trip = progress.trip;
                    return Dismissible(
                      key: ValueKey(trip.id),
                      direction: DismissDirection.endToStart,
                      background: deleteBackground(),
                      confirmDismiss: (_) => _confirmDelete(context, trip),
                      onDismissed: (_) async {
                        final expenses = await ref
                            .read(budgetRepositoryProvider)
                            .travelExpenses(trip.id);
                        await ref
                            .read(budgetRepositoryProvider)
                            .deleteTrip(trip);
                        for (final expense in expenses) {
                          await deleteReceipt(expense.receiptPhotoPath);
                        }
                        invalidateMoneyProviders(ref);
                      },
                      child: _TripCard(progress: progress, currency: currency),
                    );
                  },
                ),
        ),
        floatingActionButton: AutoHideFab(
          child: FloatingActionButton.extended(
            heroTag: 'fab-travel',
            tooltip: l10n.addTrip,
            onPressed: addTrip,
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.addTrip),
          ),
        ),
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

class _TripCard extends StatelessWidget {
  const _TripCard({required this.progress, required this.currency});

  final TripProgress progress;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final trip = progress.trip;
    final ratio = progress.budgetMinor <= 0
        ? 0.0
        : progress.spentMinor / progress.budgetMinor;
    final over = progress.remainingMinor < 0;
    final now = DateTime.now();
    final active = !now.isBefore(trip.startDate) &&
        !now.isAfter(trip.endDate.add(const Duration(days: 1)));
    final finished = now.isAfter(trip.endDate.add(const Duration(days: 1)));
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TripDetailsScreen(trip: trip)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CategoryIcon(
                  icon: Icons.flight_takeoff_rounded, color: AppColors.travel),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(trip.destination,
                        style: context.text.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    // Dates and status share a wrapping line so the title
                    // keeps the full width on narrow screens.
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.tripDates(shortDate(trip.startDate),
                              shortDate(trip.endDate)),
                          style: context.text.bodySmall,
                        ),
                        if (active || finished)
                          StatusPill(
                            label: active ? l10n.inProgress : l10n.completed,
                            color: active
                                ? AppColors.travel
                                : palette.textSecondary,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.editTrip,
                visualDensity: VisualDensity.compact,
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => AddTripDialog(initial: trip),
                ),
                icon: Icon(Icons.edit_outlined,
                    size: 20, color: palette.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AnimatedProgressBar(
            value: ratio,
            height: 6,
            color: over ? palette.error : AppColors.travel,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: MetricColumn(
                  label: l10n.spent,
                  value: formatAmount(progress.spentMinor, currency),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: MetricColumn(
                  label: l10n.remaining,
                  value: formatAmount(progress.remainingMinor, currency),
                  valueColor: over ? palette.error : null,
                  crossAxisAlignment: CrossAxisAlignment.end,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${l10n.budget}: ${formatAmount(progress.budgetMinor, currency)}',
            style: context.text.bodySmall
                ?.copyWith(fontFeatures: AppTypography.tabular),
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
  bool showErrors = false;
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
      setState(() => showErrors = true);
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
              decoration: InputDecoration(
                labelText: l10n.destination,
                errorText: requiredFieldError(
                    context, showErrors, destinationController.text),
              ),
              onChanged: (_) {
                if (showErrors) setState(() {});
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: budgetController,
              decoration: InputDecoration(
                labelText: l10n.budgetIn('TND'),
                errorText: amountFieldError(
                    context, showErrors, budgetController.text, 'TND'),
              ),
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
    return FabScrollScope(
      child: Scaffold(
        appBar: AppBar(title: Text(trip.destination)),
        body: budget.when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => LoadError(error),
          data: (tripBudget) => expenses.when(
            skipLoadingOnReload: true,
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
                padding: AppSpacing.pagePadding,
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
                  if (items.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    SpendingPieChart(items: items),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  AppSearchField(
                    hint: l10n.searchTravel,
                    onChanged: (value) => ref
                        .read(travelSearchProvider(trip.id).notifier)
                        .state = value,
                  ),
                  SectionHeader(l10n.transactions),
                  if (visible.isEmpty)
                    EmptyMessage(l10n.noTripExpenses,
                        icon: Icons.luggage_outlined)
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
                        child: AppCard(
                          margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm),
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => AddTravelExpenseDialog(
                              trip: trip,
                              initial: item,
                            ),
                          ),
                          child: Row(
                            children: [
                              CategoryIcon(
                                icon: subcategoryIcon(item.subcategory),
                                color: subcategoryColor(item.subcategory),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.title,
                                        style: context.text.titleSmall,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${subcategoryLabel(l10n, item.subcategory)} · ${shortDate(item.date)}',
                                      style: context.text.bodySmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              if (item.receiptPhotoPath != null)
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: l10n.viewReceipt,
                                  onPressed: () => showReceipt(
                                      context, item.receiptPhotoPath!),
                                  icon: Icon(Icons.receipt_long_rounded,
                                      size: 18, color: context.colors.primary),
                                ),
                              TransactionAmount(
                                amountMinor: item.amountMinor,
                                currency: item.currency,
                                convertedMinor: item.convertedAmountMinor,
                              ),
                            ],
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
          child: FloatingActionButton(
            heroTag: 'fab-trip-details',
            tooltip: l10n.addTravelExpense,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => AddTravelExpenseDialog(trip: trip),
            ),
            child: const Icon(Icons.add),
          ),
        ),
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
  bool showErrors = false;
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
      setState(() => showErrors = true);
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
              decoration: InputDecoration(
                labelText: l10n.titleLabel,
                errorText: requiredFieldError(
                    context, showErrors, titleController.text),
              ),
              onChanged: (_) {
                if (showErrors) setState(() {});
              },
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
