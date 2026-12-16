import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n.dart';
import '../../../data/local/database.dart';
import '../../../data/models/default_categories.dart';
import '../../../logic/budget_providers.dart';
import '../../widgets/common_widgets.dart';

/// Manual exchange-rate editor (spec §5 / Phase 4 — Settings currency editor).
class ExchangeRatesScreen extends ConsumerWidget {
  const ExchangeRatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final rates = ref.watch(exchangeRatesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.exchangeRates)),
      body: rates.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => LoadError(error),
        data: (list) {
          final byCurrency = {for (final rate in list) rate.targetCurrency: rate};
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.ratesNote,
                  style: TextStyle(color: subtleTextColor(context))),
              const SizedBox(height: 12),
              Card(
                elevation: 0,
                color: surfaceCardColor(context),
                child: Column(
                  children: [
                    for (final currency
                        in kSupportedCurrencies.where((c) => c != 'TND'))
                      ListTile(
                        leading: CircleAvatar(
                          child: Text(currencySymbol(currency),
                              style: const TextStyle(fontSize: 13)),
                        ),
                        title: Text(byCurrency[currency] == null
                            ? currency
                            : l10n.rateValue(
                                currency,
                                byCurrency[currency]!.rate.toString(),
                              )),
                        subtitle: Text(
                          byCurrency[currency] == null
                              ? l10n.rateNotSet
                              : l10n.updatedOn(
                                  shortDate(byCurrency[currency]!.updatedAt)),
                          style: TextStyle(
                            color: byCurrency[currency] == null
                                ? Colors.orange.shade800
                                : null,
                          ),
                        ),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: () => showDialog<void>(
                          context: context,
                          builder: (_) => ExchangeRateDialog(
                            currency: currency,
                            current: byCurrency[currency],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class ExchangeRateDialog extends ConsumerStatefulWidget {
  const ExchangeRateDialog({required this.currency, this.current, super.key});

  final String currency;
  final ExchangeRate? current;

  @override
  ConsumerState<ExchangeRateDialog> createState() => _ExchangeRateDialogState();
}

class _ExchangeRateDialogState extends ConsumerState<ExchangeRateDialog> {
  late final TextEditingController rateController =
      TextEditingController(text: widget.current?.rate.toString() ?? '');

  @override
  void dispose() {
    rateController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final rate = double.tryParse(rateController.text.replaceAll(',', '.'));
    if (rate == null || rate <= 0) return;
    await ref.read(budgetRepositoryProvider).setExchangeRate(
          currency: widget.currency,
          rate: rate,
        );
    ref.invalidate(exchangeRatesProvider);
    invalidateMoneyProviders(ref);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.setRateFor(widget.currency)),
      content: TextField(
        controller: rateController,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.rateLabel(widget.currency)),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
