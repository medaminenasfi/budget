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
    final hasFilters = _hasActiveFilters(ref);

    void addExpense() => showDialog<void>(
          context: context,
          builder: (_) => const AddExpenseDialog(),
        );

    return FabScrollScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.monthlyExpenses),
          actions: [
            // Labelled, so it is clear this edits the month's budget.
            Tooltip(
              message: l10n.setMonthlyBudget,
              child: TextButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const SetBudgetDialog(),
                ),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(l10n.budget),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
        body: summary.when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => LoadError(error),
          data: (monthlySummary) => expenses.when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => LoadError(error),
            data: (items) => ListView(
              padding: AppSpacing.pagePadding,
              children: [
                _MonthSelector(selectedMonth: selectedMonth),
                const SizedBox(height: AppSpacing.md),
                SummaryMetricsCard(summary: monthlySummary),
                const SizedBox(height: AppSpacing.md),
                AppSearchField(
                  hint: l10n.searchExpenses,
                  initialValue: ref.read(monthlySearchProvider),
                  onChanged: (value) =>
                      ref.read(monthlySearchProvider.notifier).state = value,
                  trailing: SquareIconButton(
                    icon: Icons.tune_rounded,
                    tooltip: l10n.filters,
                    active: filterVisible,
                    badge: hasFilters && !filterVisible,
                    onPressed: () => ref
                        .read(filterVisibleProvider.notifier)
                        .state = !filterVisible,
                  ),
                ),
                AnimatedSize(
                  duration: AppMotion.medium,
                  curve: AppMotion.curve,
                  alignment: Alignment.topCenter,
                  child: filterVisible
                      ? Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: _MonthlyFilterPanel(
                              allItems: allExpenses.valueOrNull ?? const []),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                if (items.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SpendingAnalyticsCard(items: items),
                ],
                SectionHeader(
                  l10n.transactions,
                  trailing: items.isEmpty
                      ? null
                      : StatusPill(
                          label: '${items.length}',
                          color: context.colors.primary),
                ),
                if (items.isEmpty)
                  EmptyMessage(
                    l10n.noExpensesYet,
                    icon: Icons.receipt_long_outlined,
                  )
                else
                  ..._groupByDay(context, items),
              ],
            ),
          ),
        ),
        floatingActionButton: AutoHideFab(
          child: FloatingActionButton(
            heroTag: 'fab-expenses',
            tooltip: l10n.addExpense,
            onPressed: addExpense,
            child: const Icon(Icons.add_rounded),
          ),
        ),
      ),
    );
  }

  /// Day headers ("Today", "Yesterday", date) with that day's expenses in
  /// one grouped card.
  List<Widget> _groupByDay(
      BuildContext context, List<BudgetTransaction> items) {
    final l10n = context.l10n;
    final groups = <DateTime, List<BudgetTransaction>>{};
    for (final item in items) {
      final day = DateTime(item.date.year, item.date.month, item.date.day);
      groups.putIfAbsent(day, () => []).add(item);
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    String label(DateTime day) {
      if (day == today) return l10n.today;
      if (day == today.subtract(const Duration(days: 1))) return l10n.yesterday;
      return shortDate(day);
    }

    return [
      for (final entry in groups.entries) ...[
        Padding(
          padding: const EdgeInsetsDirectional.only(
              start: 4, top: AppSpacing.xs, bottom: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Text(label(entry.key).toUpperCase(),
                    style: context.text.labelSmall),
              ),
              Consumer(
                builder: (context, ref, _) => Text(
                  formatAmount(
                      entry.value.fold<int>(
                          0, (sum, e) => sum + e.convertedAmountMinor),
                      ref.watch(appCurrencyProvider)),
                  style: context.text.labelSmall
                      ?.copyWith(fontFeatures: AppTypography.tabular),
                ),
              ),
            ],
          ),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < entry.value.length; i++) ...[
                if (i > 0) const Divider(indent: 72, endIndent: AppSpacing.md),
                _ExpenseTile(item: entry.value[i]),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    ];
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
    final palette = context.palette;
    return Dismissible(
      key: ValueKey(item.id),
      background: deleteBackground(),
      direction: DismissDirection.endToStart,
      onDismissed: (_) async {
        await ref.read(budgetRepositoryProvider).deleteExpense(item.id);
        await deleteReceipt(item.receiptPhotoPath);
        invalidateMoneyProviders(ref);
      },
      child: InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => AddExpenseDialog(initial: item),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: AppSpacing.sm),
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
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            subcategoryLabel(l10n, item.subcategory),
                            style: context.text.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (item.isRecurring) ...[
                          const SizedBox(width: 6),
                          Tooltip(
                            message: l10n.recurringBadge,
                            child: Icon(Icons.repeat_rounded,
                                size: 14, color: palette.textSecondary),
                          ),
                        ],
                        if (item.receiptPhotoPath != null) ...[
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () =>
                                showReceipt(context, item.receiptPhotoPath!),
                            child: Icon(Icons.receipt_long_rounded,
                                size: 15, color: context.colors.primary),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              TransactionAmount(
                amountMinor: item.amountMinor,
                currency: item.currency,
                convertedMinor: item.convertedAmountMinor,
              ),
            ],
          ),
        ),
      ),
    );
  }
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
    return AppCard(
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).previousMonthTooltip,
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () =>
                _go(ref, DateTime(selectedMonth.year, selectedMonth.month - 1)),
          ),
          Expanded(
            child: InkWell(
              borderRadius: AppRadius.medium,
              onTap: () async {
                final picked = await _pickMonthYear(context, selectedMonth);
                if (picked != null) _go(ref, picked);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.calendar_month_outlined,
                        size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Flexible(
                        child: AnimatedSwitcher(
                      duration: AppMotion.fast,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween(
                                  begin: const Offset(0, 0.25),
                                  end: Offset.zero)
                              .animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                        monthYearLabel(context, selectedMonth),
                        key: ValueKey(selectedMonth),
                        style: context.text.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    )),
                    Icon(Icons.expand_more_rounded,
                        size: 20, color: context.palette.textSecondary),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: MaterialLocalizations.of(context).nextMonthTooltip,
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: isCurrentOrFuture
                ? null
                : () => _go(
                    ref, DateTime(selectedMonth.year, selectedMonth.month + 1)),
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
                            borderRadius: AppRadius.small,
                          ),
                          child: Center(
                            child: Text(
                              shortMonthLabel(context, month),
                              style: TextStyle(
                                color: isFuture
                                    ? context.palette.textMuted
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

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune_rounded,
                  size: 18, color: context.palette.textSecondary),
              const SizedBox(width: 8),
              Text(l10n.filters, style: context.text.titleSmall),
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
                      foregroundColor: context.palette.error,
                      visualDensity: VisualDensity.compact),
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
            icon: const Icon(Icons.date_range_outlined, size: 18),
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
// Add / edit expense
// ---------------------------------------------------------------------------

class AddExpenseDialog extends ConsumerStatefulWidget {
  const AddExpenseDialog({super.key, this.initial});

  final BudgetTransaction? initial;

  @override
  ConsumerState<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends ConsumerState<AddExpenseDialog> {
  bool showErrors = false;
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
      setState(() => showErrors = true);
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
              decoration: InputDecoration(
                labelText: l10n.titleLabel,
                errorText: requiredFieldError(
                    context, showErrors, titleController.text),
              ),
              onChanged: (_) {
                if (showErrors) setState(() {});
              },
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

// ---------------------------------------------------------------------------
// Set monthly budget (stored in TND, the base currency)
// ---------------------------------------------------------------------------

class SetBudgetDialog extends ConsumerStatefulWidget {
  const SetBudgetDialog({super.key});

  @override
  ConsumerState<SetBudgetDialog> createState() => _SetBudgetDialogState();
}

class _SetBudgetDialogState extends ConsumerState<SetBudgetDialog> {
  bool showErrors = false;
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
    if (amount == null || amount <= 0) {
      setState(() => showErrors = true);
      return;
    }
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
            decoration: InputDecoration(
              labelText: l10n.budgetIn('TND'),
              errorText: amountFieldError(
                  context, showErrors, amountController.text, 'TND'),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (showErrors) setState(() {});
            },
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
