import 'package:flutter/material.dart';

import 'bargaining.dart';
import 'catalog.dart';
import 'market_money.dart';
import 'pricing.dart';
import 'trade_theme.dart';
import 'weapon_crafting.dart';

typedef BasketItem = ({
  String id,
  String name,
  String quality,
  String unit,
  String currency,
  BigInt? reference,
  String? status,
  String? evidence,
});

String? basketUnavailable(Catalog catalog, Good good, String? market) {
  if (good.notForSale) return 'Unverkäuflich laut Quelle';
  final stock = catalog.stockAt(good, market)?.status;
  return switch (stock) {
    StockStatus.unavailable ||
    StockStatus.outOfStock ||
    StockStatus.procurementBlocked => stock!.label,
    _ => null,
  };
}

bool basketItemUnavailable(Catalog catalog, BasketItem item, String? market) {
  final good = catalog.goods.where((good) => good.id == item.id).firstOrNull;
  final decoded = WeaponCrafting.decode(item.quality);
  return good == null ||
      !good.qualities.any((quality) => quality.name == decoded.quality) ||
      (decoded.crafting != null &&
          (good.weaponKind == null ||
              decoded.crafting!.validate(good.weaponKind!) != null)) ||
      basketUnavailable(catalog, good, market) != null;
}

BasketItem repriceBasketItem(Catalog catalog, BasketItem item, String? market) {
  final good = catalog.goods.where((good) => good.id == item.id).firstOrNull;
  final decoded = WeaponCrafting.decode(item.quality);
  final quality = good?.qualities
      .where((entry) => entry.name == decoded.quality)
      .firstOrNull;
  if (good == null ||
      quality == null ||
      (decoded.crafting != null &&
          (good.weaponKind == null ||
              decoded.crafting!.validate(good.weaponKind!) != null))) {
    return (
      id: item.id,
      name: item.name,
      quality: item.quality,
      unit: item.unit,
      currency: item.currency,
      reference: null,
      status: 'Ausführung im aktuellen Katalog nicht verfügbar',
      evidence: null,
    );
  }
  final option = marketRoutes(
    catalog,
    good,
    quality,
    market,
    crafting: decoded.crafting,
  ).firstOrNull;
  final quote =
      option?.quote ?? Quote(good, quality, null, crafting: decoded.crafting);
  final stock = catalog.stockAt(good, market);
  final unavailable = basketUnavailable(catalog, good, market);
  final list = good.qualityDetails[quality.name]?.listPrice ?? good.listPrice;
  final listed = quote.listReference(list);
  final regional = quote.regionalOffer(stock, listed);
  final total = quote.total;
  final status =
      unavailable ??
      switch ((total, option?.dangers.isNotEmpty, quote.minimum)) {
        _ when decoded.crafting?.active == true =>
          'Sonderanfertigung · Verfügbarkeit beim Handwerker klären',
        (null, _, _) when good.unresolvedPriceConflict => 'Strittiger Preis',
        (null, _, _) when good.sourcePrices.isNotEmpty => 'Quellenpreise',
        (null, _, _) when regional != null =>
          'Bedingtes Angebot bei einem spezialisierten Händler',
        (null, _, _) when list != null => 'Listenpreis · Marktpreis offen',
        (null, _, _) => 'Marktpreis offen',
        (_, true, _) => 'Zwischenpreis ohne Gefahrenzuschlag',
        (_, _, true) => 'Untergrenze',
        _ when quote.merchantChance == 0 =>
          'Theoretischer Preis · Händlerchance 0 %',
        _ when dutiesFor(catalog, market, quote).isNotEmpty =>
          'Warenpreis · Abgaben separat',
        _ => null,
      };
  final evidence = [
    if (decoded.crafting?.active == true)
      'Sonderanfertigung · ${decoded.crafting!.label} · WdS S. 185–189',
    if (stock != null)
      '${stock.status.label} · ${stock.source}'
    else if (market != null)
      'Bestand am Ziel unbekannt',
    if (unavailable != null && total != null)
      'Möglicher Beschaffungsweg · ${quote.minimum ? 'ab ' : ''}${quote.formatTotal(total)} je ${good.unit}${option!.dangers.isEmpty ? '' : ' vor Gefahr'}',
    if (total == null && good.sourcePrices.isNotEmpty)
      for (final price in good.sourcePrices)
        '${quote.formatMinor(price.amount)} je ${good.unit} · ${price.basis} · ${price.source}'
    else if (total == null && list != null)
      '${quote.formatListPrice(list)} je ${good.unit} · ${list.basis} · ${good.qualityDetails[quality.name]?.source ?? good.source}',
    if (total != null && quote.minimum)
      'ab ${quote.formatTotal(total)} je ${good.unit}',
  ].join('\n');
  return (
    id: good.id,
    name: good.name,
    quality: item.quality,
    unit: good.offerMeasure?.purchaseUnit ?? good.unit,
    currency: good.currency,
    reference: unavailable != null || (total != null && quote.minimum)
        ? null
        : total ?? regional,
    status: status,
    evidence: evidence.isEmpty ? null : evidence,
  );
}

Map<String, dynamic> encodeBasketItem(BasketItem item, int count) => {
  'id': item.id,
  'name': item.name,
  'quality': item.quality,
  'unit': item.unit,
  'currency': item.currency,
  'reference': item.reference?.toString(),
  'status': item.status,
  'evidence': item.evidence,
  'count': count,
};

(BasketItem, int)? decodeBasketItem(Object? data, {required bool outdated}) {
  if (data case {
    'id': final String id,
    'name': final String name,
    'quality': final String quality,
    'unit': final String unit,
    'currency': final String currency,
    'count': final int count,
  } when count > 0) {
    final reference = data['reference'];
    return (
      (
        id: id,
        name: name,
        quality: quality,
        unit: unit,
        currency: currency,
        reference: reference is String ? BigInt.tryParse(reference) : null,
        status: outdated
            ? 'Preis nach Katalogupdate prüfen'
            : switch (data['status']) {
                final String status => status,
                _ => null,
              },
        evidence: switch (data['evidence']) {
          final String evidence => evidence,
          _ => null,
        },
      ),
      count,
    );
  }
  return null;
}

/// Returns an exact sum in one currency, or no sum for incomplete baskets.
({BigInt amount, String currency})? basketTotal(Map<BasketItem, int> items) {
  if (items.isEmpty ||
      items.keys.any((item) => item.reference == null || item.status != null)) {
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
              BigInt.from(entry.value) *
              BigInt.from(standardCoinValues[entry.key.currency]!),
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
    this.selectedCoin,
    this.onChanged,
    this.marketChanged = false,
    this.isUnavailable,
  });

  final Map<BasketItem, int> items;
  final String? market;
  final MarketCurrency? marketCurrency;
  final String? selectedCoin;
  final VoidCallback? onChanged;
  final bool marketChanged;
  final bool Function(BasketItem)? isUnavailable;

  @override
  State<BasketPage> createState() => _BasketPageState();
}

class _BasketPageState extends State<BasketPage> {
  void _setQuantity(BasketItem item, int count) {
    setState(() {
      if (count == 0) {
        widget.items.remove(item);
      } else {
        widget.items[item] = count;
      }
    });
    widget.onChanged?.call();
  }

  Future<void> _editQuantity(BasketItem item, int count) async {
    var input = '$count';
    final next = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final quantity = int.tryParse(input);
          final valid = quantity != null && quantity > 0 && quantity <= 999999;
          return LedgerDialog(
            title: Text('Menge · ${item.name}'),
            content: TextFormField(
              initialValue: input,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Menge'),
              onChanged: (value) => update(() => input = value),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Abbrechen'),
              ),
              FilledButton(
                onPressed: valid
                    ? () => Navigator.pop(context, quantity)
                    : null,
                child: const Text('Übernehmen'),
              ),
            ],
          );
        },
      ),
    );
    if (mounted && next != null) _setQuantity(item, next);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final total = basketTotal(items);
    final referenceStatus = items.keys.any((item) => item.status != null)
        ? 'Einzelne Positionen sind offen, unverbindlich oder hier nicht verfügbar.'
        : null;
    String money(BigInt amount, String currency) {
      final original = '${formatDecimal(amount, 10)} $currency';
      final coin = localCoin(
        widget.marketCurrency,
        currency,
        selected: widget.selectedCoin,
      );
      return coin == null
          ? original
          : '${localAmount(amount, currency, coin)} ($original)';
    }

    return Scaffold(
      appBar: phexAppBar(title: const Text('Warenkorb')),
      body: BookPage(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.market case final market?) Text('Markt · $market'),
            if (items.isNotEmpty && widget.marketChanged)
              const ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Markt gewechselt'),
                subtitle: Text(
                  'Preise können sich ändern und Artikel regional fehlen. Deine Auswahl bleibt im Warenkorb.',
                ),
              ),
            if (items.isEmpty) const Text('Der Warenkorb ist leer.'),
            for (final MapEntry(key: item, value: count) in items.entries)
              Card(
                color: widget.isUnavailable?.call(item) == true
                    ? Theme.of(context).colorScheme.surfaceContainerHighest
                    : null,
                child: ListTile(
                  textColor: widget.isUnavailable?.call(item) == true
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : null,
                  title: Text(item.name),
                  subtitle: Text(
                    [
                      '${basketQualityLabel(item.quality)} · $count × ${item.unit}',
                      if (item.reference case final amount?
                          when item.evidence == null ||
                              localCoin(
                                    widget.marketCurrency,
                                    item.currency,
                                    selected: widget.selectedCoin,
                                  ) !=
                                  null)
                        '${money(amount, item.currency)} je ${item.unit}'
                      else if (item.evidence == null)
                        'Preis offen',
                      if (item.status case final status?) status,
                      if (item.evidence case final evidence?) evidence,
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
                        onPressed: () => _setQuantity(item, count - 1),
                      ),
                      IconButton(
                        tooltip: 'Menge erhöhen',
                        icon: const Icon(Icons.add),
                        onPressed: () => _setQuantity(item, count + 1),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Position bearbeiten',
                        onSelected: (action) {
                          if (action == 'edit') {
                            _editQuantity(item, count);
                          } else {
                            _setQuantity(item, 0);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Text('Menge eingeben'),
                          ),
                          PopupMenuItem(
                            value: 'remove',
                            child: Text('Position entfernen'),
                          ),
                        ],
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
                    selectedCoin: widget.selectedCoin,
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
      ),
    );
  }
}
