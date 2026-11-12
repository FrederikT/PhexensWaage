import 'package:flutter/material.dart';

import 'bargaining.dart';
import 'catalog.dart';
import 'market_money.dart';
import 'pricing.dart';

typedef BasketItem = ({
  String name,
  String quality,
  String unit,
  String currency,
  BigInt? reference,
  String? status,
});

/// Returns an exact sum in one currency, or no sum for incomplete baskets.
({BigInt amount, String currency})? basketTotal(Map<BasketItem, int> items) {
  if (items.isEmpty || items.keys.any((item) => item.reference == null)) {
    return null;
  }
  final currencies = items.keys.map((item) => item.currency).toSet();
  if (currencies.length == 1) {
    return (
      amount: items.entries.fold(
        BigInt.zero,
        (sum, entry) => sum + entry.key.reference! * BigInt.from(entry.value),
      ),
      currency: currencies.single,
    );
  }
  if (!currencies.every(standardCoinValues.containsKey)) return null;
  // One Kreuzer is the smallest reference unit. All rates are integers in K.
  return (
    amount: items.entries.fold(
      BigInt.zero,
      (sum, entry) =>
          sum +
          entry.key.reference! *
              BigInt.from(
                entry.value * standardCoinValues[entry.key.currency]!,
              ),
    ),
    currency: 'K',
  );
}

class BasketPage extends StatefulWidget {
  const BasketPage({
    super.key,
    required this.items,
    required this.market,
    this.marketCurrency,
  });

  final Map<BasketItem, int> items;
  final String? market;
  final MarketCurrency? marketCurrency;

  @override
  State<BasketPage> createState() => _BasketPageState();
}

class _BasketPageState extends State<BasketPage> {
  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final total = basketTotal(items);
    final referenceStatus = items.keys.any((item) => item.status != null)
        ? 'Enthält bedingte oder unverbindliche Preise. Als Angebot nur nach Rücksprache verwenden.'
        : null;
    String money(BigInt amount, String currency) {
      final original = '${formatDecimal(amount, 10)} $currency';
      final coin = localCoin(widget.marketCurrency, currency);
      return coin == null
          ? original
          : '${localAmount(amount, currency, coin)} ($original)';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Warenkorb')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.market case final market?) Text('Markt · $market'),
          if (items.isEmpty) const Text('Der Warenkorb ist leer.'),
          for (final MapEntry(key: item, value: count) in items.entries)
            Card(
              child: ListTile(
                title: Text(item.name),
                subtitle: Text(
                  [
                    '${item.quality} · $count × ${item.unit}',
                    if (item.reference case final amount?)
                      '${money(amount, item.currency)} je ${item.unit}'
                    else
                      'Preis offen',
                    if (item.status case final status?) status,
                  ].join('\n'),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: count == 1
                          ? 'Position entfernen'
                          : 'Menge verringern',
                      icon: const Icon(Icons.remove),
                      onPressed: () => setState(() {
                        if (count == 1) {
                          items.remove(item);
                        } else {
                          items[item] = count - 1;
                        }
                      }),
                    ),
                    IconButton(
                      tooltip: 'Menge erhöhen',
                      icon: const Icon(Icons.add),
                      onPressed: () => setState(() => items[item] = count + 1),
                    ),
                  ],
                ),
              ),
            ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              total == null
                  ? 'Gesamtpreis offen'
                  : 'Summe · ${money(total.amount, total.currency)}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (referenceStatus != null) Text(referenceStatus),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.balance),
              label: const Text('Gesamtangebot verhandeln'),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => BargainingDialog(
                  subject: 'Warenkorb',
                  market: widget.marketCurrency,
                  currency: total?.currency ?? items.keys.first.currency,
                  unit: 'Warenkorb',
                  reference: total?.amount,
                  referenceStatus: referenceStatus,
                ),
              ),
            ),
            const Text(
              'Für einen Einkauf bei demselben Händler. Das Ergebnis der Probe gibst du im Dialog ein.',
            ),
          ],
        ],
      ),
    );
  }
}
