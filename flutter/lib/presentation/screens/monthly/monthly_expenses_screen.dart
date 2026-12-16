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

class MonthlyExpensesScreen extends ConsumerWidget {
  const MonthlyExpensesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selectedMonth = ref.watch(selectedMonthProvider);
    final summary = ref.watch(monthlySummaryProvider);
    final expenses = ref.watch(filteredMonthlyExpensesProvider);
    final allExpenses = ref.watch(monthlyExpensesProvider);
    final filterVisible = ref.watch(filterVisibleProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.monthlyExpenses),
        actions: [
          IconButton(
            tooltip: l10n.filters,
            onPressed: () =>
                ref.read(filterVisibleProvider.notifier).state = !filterVisible,
            icon: Badge(
              isLabelVisible: _hasActiveFilters(ref),
              smallSize: 8,
              backgroundColor: Colors.orange,
              child: Icon(
                  filterVisible ? Icons.filter_list_off : Icons.filter_list),
            ),
          ),
          IconButton(
            tooltip: l10n.setMonthlyBudget,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const SetBudgetDialog(),
            ),
            icon: const Icon(Icons.account_balance_wallet_outlined),
          ),
        ],
      ),
      body: summary.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => LoadError(error),
        data: (monthlySummary) => expenses.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => LoadError(error),
          data: (items) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              _MonthSelector(selectedMonth: selectedMonth),
              const SizedBox(height: 14),
              _MonthlyBudgetSummary(summary: monthlySummary),
              const SizedBox(height: 18),
              TextField(
                decoration: InputDecoration(
                  labelText: l10n.searchExpenses,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: ref.watch(monthlySearchProvider).isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.clearSearch,
                          onPressed: () => ref
                              .read(monthlySearchProvider.notifier)
                              .state = '',
                          icon: const Icon(Icons.clear),
                        ),
                ),
                onChanged: (value) =>
                    ref.read(monthlySearchProvider.notifier).state = value,
              ),
              const SizedBox(height: 10),
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                child: filterVisible
                    ? _MonthlyFilterPanel(
                        allItems: allExpenses.valueOrNull ?? const [])
                    : const SizedBox.shrink(),
              ),
              if (filterVisible) const SizedBox(height: 14),
              SpendingPieChart(items: items),
              if (items.isNotEmpty) const SizedBox(height: 12),
              WeeklySpendingBarChart(items: items),
              if (items.isNotEmpty) const SizedBox(height: 18),
              if (items.isEmpty)
                EmptyMessage(l10n.noExpensesYet)
              else
                ...items.map((item) => _ExpenseTile(item: item)),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.addExpense,
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => const AddExpenseDialog(),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }

  bool _hasActiveFilters(WidgetRef ref) {
    return ref.watch(monthlyCategoryProvider) != null ||
        ref.watch(monthlyCurrencyFilterProvider) != null ||
        ref.watch(monthlyDateRangeProvider) != null ||
        ref.watch(monthlyMinAmountProvider) != null ||
        ref.watch(monthlyMaxAmountProvider) != null;
  }
}

class _ExpenseTile extends ConsumerWidget {
  const _ExpenseTile({required this.item});

  final BudgetTransaction item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey(item.id),
        background: deleteBackground(),
        direction: DismissDirection.endToStart,
        onDismissed: (_) async {
          await ref.read(budgetRepositoryProvider).deleteExpense(item.id);
          await deleteReceipt(item.receiptPhotoPath);
          invalidateMoneyProviders(ref);
        },
        child: Card(
          elevation: 0,
          color: surfaceCardColor(context),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFEF8354).withAlpha(38),
              child: Text(
                _categoryEmoji(item.subcategory),
                style: const TextStyle(fontSize: 18),
              ),
            ),
            title: Text(item.title,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${subcategoryLabel(l10n, item.subcategory)} · ${shortDate(item.date)}',
                  style: TextStyle(color: subtleTextColor(context)),
                ),
                if (item.isRecurring)
                  Tooltip(
                    message: l10n.recurringBadge,
                    child: Icon(Icons.repeat,
                        size: 14, color: subtleTextColor(context)),
                  ),
                if (item.receiptPhotoPath != null)
                  InkWell(
                    onTap: () => showReceipt(context, item.receiptPhotoPath!),
                    child: Icon(Icons.receipt_long,
                        size: 16, color: Theme.of(context).colorScheme.primary),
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
              builder: (_) => AddExpenseDialog(initial: item),
            ),
          ),
        ),
      ),
    );
  }
}

String _categoryEmoji(String? subcategory) {
  const map = {
    'Food & Dining': '🍽️',
    'Groceries': '🛒',
    'Transport': '🚗',
    'Shopping': '🛍️',
    'Bills & Utilities': '📃',
    'Rent / Housing': '🏠',
    'Health': '💊',
    'Entertainment': '🎬',
    'Education': '📚',
    'Travel': '✈️',
    'Subscriptions': '📱',
    'Personal Care': '🧴',
    'Family': '👨‍👩‍👧',
  };
  return map[subcategory] ?? '💰';
}

// ---------------------------------------------------------------------------
// Month selector
// ---------------------------------------------------------------------------

class _MonthSelector extends ConsumerWidget {
  const _MonthSelector({required this.selectedMonth});

  final DateTime selectedMonth;

  void _go(WidgetRef ref, DateTime month) {
    ref.read(selectedMonthProvider.notifier).state = month;
    // Filters belong to the month being viewed.
    ref.read(monthlySearchProvider.notifier).state = '';
    ref.read(monthlyCategoryProvider.notifier).state = null;
    ref.read(monthlyDateRangeProvider.notifier).state = null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final isCurrentOrFuture = selectedMonth.year > now.year ||
        (selectedMonth.year == now.year && selectedMonth.month >= now.month);
    return Container(
      decoration: BoxDecoration(
        color: surfaceCardColor(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => _go(
                ref, DateTime(selectedMonth.year, selectedMonth.month - 1)),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () async {
              final picked = await _pickMonthYear(context, selectedMonth);
              if (picked != null) _go(ref, picked);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.calendar_month,
                      size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    monthYearLabel(context, selectedMonth),
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Icon(Icons.arrow_drop_down, color: theme.colorScheme.primary),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: isCurrentOrFuture
                ? null
                : () => _go(ref,
                    DateTime(selectedMonth.year, selectedMonth.month + 1)),
          ),
        ],
      ),
    );
  }

  Future<DateTime?> _pickMonthYear(
      BuildContext context, DateTime initial) async {
    final now = DateTime.now();
    var selected = initial;
    return showDialog<DateTime>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(context.l10n.selectMonth),
            content: SizedBox(
              width: 280,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () => setState(() => selected =
                            DateTime(selected.year - 1, selected.month)),
                      ),
                      Text('${selected.year}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16)),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: selected.year >= now.year
                            ? null
                            : () => setState(() => selected = DateTime(
                                selected.year + 1,
                                selected.year + 1 == now.year &&
                                        selected.month > now.month
                                    ? now.month
                                    : selected.month)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    itemCount: 12,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      childAspectRatio: 1.4,
                    ),
                    itemBuilder: (context, i) {
                      final month = i + 1;
                      final isSelected = selected.month == month;
                      final isFuture =
                          selected.year == now.year && month > now.month;
                      return GestureDetector(
                        onTap: isFuture
                            ? null
                            : () => setState(() =>
                                selected = DateTime(selected.year, month)),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          margin: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              shortMonthLabel(context, month),
                              style: TextStyle(
                                color: isFuture
                                    ? Colors.grey
                                    : isSelected
                                        ? Theme.of(context)
                                            .colorScheme
                                            .onPrimary
                                        : Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(context.l10n.cancel)),
              FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, selected),
                  child: Text(context.l10n.select)),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Collapsible filter panel (spec §7: date range, category, amount, currency)
// ---------------------------------------------------------------------------

class _MonthlyFilterPanel extends ConsumerStatefulWidget {
  const _MonthlyFilterPanel({required this.allItems});

  final List<BudgetTransaction> allItems;

  @override
  ConsumerState<_MonthlyFilterPanel> createState() =>
      _MonthlyFilterPanelState();
}

class _MonthlyFilterPanelState extends ConsumerState<_MonthlyFilterPanel> {
  final _minCtrl = TextEditingController();
  final _maxCtrl = TextEditingController();

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  /// Input in the display currency → TND millimes for filtering.
  int? _toTnd(String text) {
    final display = ref.read(appCurrencyProvider);
    final minor = parseCurrencyMinor(text, display);
    if (minor == null) return null;
    return convertToTndMinor(minor, display, displayRateFor(display));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final display = ref.watch(appCurrencyProvider);
    final categories = <String>{
      for (final cat in kExpenseSubcategories) cat['name'] as String,
      for (final item in widget.allItems)
        if (item.subcategory?.trim().isNotEmpty == true) item.subcategory!,
    }.toList();
    final currencies = <String>{
      for (final item in widget.allItems) item.currency,
    }.toList()
      ..sort();

    final selected = ref.watch(monthlyCategoryProvider);
    final currency = ref.watch(monthlyCurrencyFilterProvider);
    final dateRange = ref.watch(monthlyDateRangeProvider);
    final hasFilters = selected != null ||
        currency != null ||
        dateRange != null ||
        ref.watch(monthlyMinAmountProvider) != null ||
        ref.watch(monthlyMaxAmountProvider) != null;

    return Container(
      decoration: BoxDecoration(
        color: surfaceCardColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.filter_alt_outlined,
                  size: 18, color: subtleTextColor(context)),
              const SizedBox(width: 6),
              Text(l10n.filters,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: subtleTextColor(context))),
              const Spacer(),
              if (hasFilters)
                TextButton.icon(
                  onPressed: () {
                    ref.read(monthlyCategoryProvider.notifier).state = null;
                    ref.read(monthlyCurrencyFilterProvider.notifier).state =
                        null;
                    ref.read(monthlyDateRangeProvider.notifier).state = null;
                    ref.read(monthlyMinAmountProvider.notifier).state = null;
                    ref.read(monthlyMaxAmountProvider.notifier).state = null;
                    _minCtrl.clear();
                    _maxCtrl.clear();
                  },
                  icon: const Icon(Icons.clear, size: 16),
                  label: Text(l10n.clearAll),
                  style: TextButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      padding: EdgeInsets.zero),
                ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            key: ValueKey('cat-$selected'),
            initialValue: selected,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.categoryLabel,
              prefixIcon: const Icon(Icons.category_outlined),
            ),
            items: [
              DropdownMenuItem<String?>(
                  value: null, child: Text(l10n.allCategories)),
              ...categories.map((category) => DropdownMenuItem<String?>(
                    value: category,
                    child: Text(subcategoryLabel(l10n, category)),
                  )),
            ],
            onChanged: (value) =>
                ref.read(monthlyCategoryProvider.notifier).state = value,
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String?>(
            key: ValueKey('cur-$currency'),
            initialValue: currency,
            decoration: InputDecoration(
              labelText: l10n.currency,
              prefixIcon: const Icon(Icons.currency_exchange),
            ),
            items: [
              DropdownMenuItem<String?>(
                  value: null, child: Text(l10n.allCurrencies)),
              ...{...currencies, if (currency != null) currency}.map(
                (code) =>
                    DropdownMenuItem<String?>(value: code, child: Text(code)),
              ),
            ],
            onChanged: (value) =>
                ref.read(monthlyCurrencyFilterProvider.notifier).state = value,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.minAmount(display),
                    prefixIcon: const Icon(Icons.arrow_downward, size: 18),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (value) => ref
                      .read(monthlyMinAmountProvider.notifier)
                      .state = _toTnd(value),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _maxCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.maxAmount(display),
                    prefixIcon: const Icon(Icons.arrow_upward, size: 18),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (value) => ref
                      .read(monthlyMaxAmountProvider.notifier)
                      .state = _toTnd(value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              final month = ref.read(selectedMonthProvider);
              final lastDay = DateTime(month.year, month.month + 1, 0);
              final selectedRange = await showDateRangePicker(
                context: context,
                firstDate: DateTime(month.year, month.month),
                lastDate: lastDay,
                initialDateRange: dateRange,
              );
              if (selectedRange != null) {
                ref.read(monthlyDateRangeProvider.notifier).state =
                    selectedRange;
              }
            },
            icon: const Icon(Icons.date_range, size: 18),
            label: Text(
              dateRange == null
                  ? l10n.dateRange
                  : '${shortDate(dateRange.start)} → ${shortDate(dateRange.end)}',
              overflow: TextOverflow.ellipsis,
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 44),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Monthly budget summary
// ---------------------------------------------------------------------------

class _MonthlyBudgetSummary extends ConsumerWidget {
  const _MonthlyBudgetSummary({required this.summary});

  final CategorySummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
          child: Text(
            monthYearLabel(context, selectedMonth),
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        SummaryMetricsCard(summary: summary),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Add / edit expense
// ---------------------------------------------------------------------------

class AddExpenseDialog extends ConsumerStatefulWidget {
  const AddExpenseDialog({super.key, this.initial});

  final BudgetTransaction? initial;

  @override
  ConsumerState<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends ConsumerState<AddExpenseDialog> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();
  late String currency;
  String? selectedCategory;
  double rate = 1;
  String? receiptPhotoPath;
  late DateTime date;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      currency = initial.currency;
      selectedCategory = initial.subcategory;
      receiptPhotoPath = initial.receiptPhotoPath;
      titleController.text = initial.title;
      amountController.text = minorToInput(initial.amountMinor, currency);
      date = initial.date;
    } else {
      currency = ref.read(appCurrencyProvider);
      final month = ref.read(selectedMonthProvider);
      final now = DateTime.now();
      date = month.year == now.year && month.month == now.month
          ? DateTime(now.year, now.month, now.day)
          : DateTime(month.year, month.month);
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
    final amountMinor = parseCurrencyMinor(amountController.text, currency);
    if (titleController.text.trim().isEmpty ||
        amountMinor == null ||
        amountMinor <= 0) {
      return;
    }
    final repository = ref.read(budgetRepositoryProvider);
    final previousReceipt = widget.initial?.receiptPhotoPath;
    if (widget.initial == null) {
      await repository.addMonthlyExpense(
        title: titleController.text.trim(),
        subcategory: selectedCategory ?? '',
        amountMinor: amountMinor,
        currency: currency,
        receiptPhotoPath: receiptPhotoPath,
        date: date,
      );
    } else {
      await repository.updateMonthlyExpense(
        id: widget.initial!.id,
        title: titleController.text.trim(),
        subcategory: selectedCategory ?? '',
        amountMinor: amountMinor,
        currency: currency,
        receiptPhotoPath: receiptPhotoPath,
        date: date,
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
    final categories = [
      for (final cat in kExpenseSubcategories) cat['name'] as String,
      if (selectedCategory != null &&
          !kExpenseSubcategories.any((c) => c['name'] == selectedCategory))
        selectedCategory!,
    ];

    return AlertDialog(
      title: Text(widget.initial == null ? l10n.addExpense : l10n.editExpense),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: titleController,
              decoration: InputDecoration(labelText: l10n.titleLabel),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: selectedCategory,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.categoryLabel),
              items: [
                DropdownMenuItem<String?>(
                    value: null, child: Text(l10n.selectCategory)),
                ...categories.map(
                  (c) => DropdownMenuItem<String?>(
                      value: c, child: Text(subcategoryLabel(l10n, c))),
                ),
              ],
              onChanged: (value) => setState(() => selectedCategory = value),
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

// ---------------------------------------------------------------------------
// Set monthly budget (stored in TND, the base currency)
// ---------------------------------------------------------------------------

class SetBudgetDialog extends ConsumerStatefulWidget {
  const SetBudgetDialog({super.key});

  @override
  ConsumerState<SetBudgetDialog> createState() => _SetBudgetDialogState();
}

class _SetBudgetDialogState extends ConsumerState<SetBudgetDialog> {
  final amountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCurrent();
  }

  Future<void> _loadCurrent() async {
    final current = await ref
        .read(budgetRepositoryProvider)
        .monthlyBudget(ref.read(selectedMonthProvider));
    if (current != null && mounted && amountController.text.isEmpty) {
      amountController.text = minorToInput(current, 'TND');
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final amount = parseTnd(amountController.text);
    if (amount == null || amount <= 0) return;
    await ref.read(budgetRepositoryProvider).setMonthlyBudget(
          amountMinor: amount,
          period: ref.read(selectedMonthProvider),
        );
    invalidateMoneyProviders(ref);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.setMonthlyBudget),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(monthYearLabel(context, ref.watch(selectedMonthProvider)),
              style: TextStyle(color: subtleTextColor(context))),
          const SizedBox(height: 8),
          TextField(
            controller: amountController,
            autofocus: true,
            decoration: InputDecoration(labelText: l10n.budgetIn('TND')),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ],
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
