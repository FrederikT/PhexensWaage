import 'catalog.dart';
import 'weapon_crafting.dart';
import 'market_money.dart' show amountRange, assessDuty, dutiesFor, sumDuties;

final _bps = BigInt.from(10000);
final _minorUnits = BigInt.from(100);

/// RS S. 191; GEO S. 133 / Arsenal S. 132 apply the quality modifier
/// to availability. Price level is a separate roll and is not changed here.
/// HKK S. 186: surcharge is a percentage of the producer price, not
/// of the local wholesale price. Result has two additional decimal places.
BigInt negotiatedSale(BigInt wholesale, BigInt producer, int percent) =>
    wholesale * BigInt.from(100) + producer * BigInt.from(percent);

enum MerchantQuality {
  exceptional('Besonders sortiert, gut', 4),
  good('Gut sortiert, sehr gut', 2),
  normal('Normal sortiert, solide', 0),
  simple('Einfach sortiert, mäßig', -1),
  poor('Mäßig sortiert, schlicht', -3);

  const MerchantQuality(this.label, this.modifier);
  final String label;
  final int modifier;
}

/// Geographic reminders, not hard route closures. The trade zones are coarser
/// than the coastal sections named by GEO S. 131.
List<String> navigationNotices(
  Route? route,
  String? origin,
  String? destination,
) {
  if (route == null || !route.legs.contains('sea')) return [];
  final zones = {origin, ...route.via, destination};
  return [
    if (zones.any({'NM', 'IF'}.contains))
      'Nördlich von Thorwal ruht die Seefahrt meist von Travia bis Peraine. GEO S. 131.',
    if (zones.contains('SW'))
      'Für Fahrtabschnitte zwischen Grangor und Thorwal ruht die Seefahrt meist von Ende Boron bis Anfang Phex. Die Angabe gilt für diesen Küstenabschnitt, nicht pauschal für das Meer der Sieben Winde. GEO S. 131.',
    if (zones.any({'TS', 'GP'}.contains))
      'Im nördlichen Perlenmeer ruht die Seefahrt meist von Ende Boron bis Anfang Phex. Den tatsächlichen Fahrtabschnitt beachten; keine vollständige Sperre der Seezone. GEO S. 131.',
  ];
}

typedef MarketRoute = ({Quote quote, List<String> dangers, bool seasonal});

List<MarketRoute> marketRoutes(
  Catalog catalog,
  Good good,
  Quality quality,
  String? market, {
  TradeSeason? season,
  String? originZone,
  int? manualOriginMinor,
  MerchantQuality merchantQuality = MerchantQuality.normal,
  WeaponCrafting? crafting,
}) {
  final destination = catalog.region(market)?.zone;
  if (destination == null) return [];
  final options = <MarketRoute>[];
  for (final origin in good.origins) {
    if (originZone != null && origin.zone != originZone) continue;
    final effectiveOrigin =
        manualOriginMinor != null && originZone == origin.zone
        ? (
            zone: origin.zone,
            amount: origin.amount,
            variants: {...origin.variants, quality.name: manualOriginMinor},
            listDivisor: origin.listDivisor,
            source: origin.source,
          )
        : origin;
    final plan = catalog.planRoute(
      good,
      destination,
      from: origin.zone,
      marketId: market,
    );
    for (final route in plan.options) {
      final danger = catalog.assessDanger(
        route,
        origin.zone,
        destination,
        season: season,
      );
      options.add((
        quote: Quote(
          good,
          quality,
          route,
          origin: effectiveOrigin,
          dangerStars: danger.unresolved.isEmpty ? danger.stars : 0,
          merchantQuality: merchantQuality,
          crafting: crafting,
        ),
        dangers: danger.unresolved,
        seasonal: danger.seasonal,
      ));
    }
  }
  // Border duties differ per route, so the comparison uses the goods price
  // plus the known lower duty sum. Routes with unpriced duties rank after
  // routes whose duties are fully known.
  final duties = [
    for (final option in options) routeDuties(catalog, market, option.quote),
  ];
  int rank(int index) {
    final option = options[index];
    if (option.quote.total == null) return 5;
    if (option.dangers.isNotEmpty) return 4;
    if (option.quote.merchantChance == 0) return 3;
    if (duties[index].open) return 2;
    return option.quote.minimum ? 1 : 0;
  }

  BigInt comparable(int index) =>
      options[index].quote.total! + duties[index].lower;

  final order = [for (var index = 0; index < options.length; index++) index]
    ..sort((a, b) {
      final byStatus = rank(a).compareTo(rank(b));
      if (byStatus != 0) return byStatus;
      final byPrice = rank(a) < 4 ? comparable(a).compareTo(comparable(b)) : 0;
      return byPrice == 0 ? a.compareTo(b) : byPrice;
    });
  return [for (final index in order) options[index]];
}

/// Summe der für diesen Weg und Markt geltenden Abgaben.
({BigInt lower, BigInt upper, bool open}) routeDuties(
  Catalog catalog,
  String? market,
  Quote quote,
) => sumDuties(
  dutiesFor(catalog, market, quote).map((duty) => assessDuty(duty, quote)),
);

enum MarketPriceStatus {
  fixed('Berechneter Preis'),
  preliminary('Zwischenpreis ohne Gefahrenzuschlag'),
  conditional('Bedingter Preis'),
  list('Listenpreis'),
  sources('Quellenpreise'),
  disputed('Strittiger Preis'),
  origin('Ursprungspreis'),
  theoretical('Theoretischer Preis · Händlerchance 0 %'),
  unknown('Preis offen'),
  unavailable('Unverkäuflich laut Quelle');

  const MarketPriceStatus(this.label);
  final String label;
}

({MarketPriceStatus status, List<String> amounts}) marketPricePreview(
  Catalog catalog,
  Good good,
  String? market, {
  String Function(BigInt)? formatAmount,
}) {
  if (good.notForSale) {
    return (status: MarketPriceStatus.unavailable, amounts: []);
  }
  final quality = good.defaultQuality;
  final quote = Quote(good, quality, null);
  final amount = formatAmount ?? quote.formatTotal;
  final sources = [
    for (final source in good.sourcePrices)
      amount(quote.minorAsTotal(source.amount)),
  ];
  if (good.unresolvedPriceConflict) {
    return (status: MarketPriceStatus.disputed, amounts: sources);
  }
  final origins = good.origins;
  final possibleBases = [
    for (final origin in origins)
      if (origin.amount != null || origin.variants.containsKey(quality.name))
        Quote(good, quality, null, origin: origin),
  ];
  if (possibleBases.isNotEmpty) {
    final option = marketRoutes(
      catalog,
      good,
      quality,
      market,
    ).where((option) => option.quote.total != null).firstOrNull;
    if (option != null) {
      final duties = routeDuties(catalog, market, option.quote);
      final base = option.quote.total!;
      final bounded = !option.quote.minimum && duties.lower != duties.upper;
      final status = option.dangers.isNotEmpty
          ? MarketPriceStatus.preliminary
          : option.quote.minimum
          ? MarketPriceStatus.conditional
          : option.quote.merchantChance == 0
          ? MarketPriceStatus.theoretical
          : duties.open || bounded
          ? MarketPriceStatus.conditional
          : MarketPriceStatus.fixed;
      return (
        status: status,
        amounts: [
          if (option.quote.minimum)
            'ab ${amount(base + duties.lower)}'
          else
            amountRange(base + duties.lower, base + duties.upper, amount),
          if (duties.open) 'Weitere Abgaben offen',
        ],
      );
    }
  }
  final listed = good.qualityDetails[quality.name]?.listPrice ?? good.listPrice;
  final regional = quote.regionalOffer(
    catalog.stockAt(good, market),
    quote.listReference(listed),
  );
  if (regional != null) {
    return (status: MarketPriceStatus.conditional, amounts: [amount(regional)]);
  }
  if (listed != null) {
    final unit = good.offerMeasure?.label;
    final formatted = quote.formatListPrice(listed, formatAmount: amount);
    return (
      status: MarketPriceStatus.list,
      amounts: ['$formatted${unit == null ? '' : ' / $unit'}'],
    );
  }
  if (sources.isNotEmpty) {
    return (status: MarketPriceStatus.sources, amounts: sources);
  }
  if (possibleBases.isNotEmpty) {
    return (
      status: MarketPriceStatus.origin,
      amounts: {
        for (final base in possibleBases)
          '${base.minimum ? 'ab ' : ''}${amount(base.chosenBase! * _bps)}',
      }.toList(),
    );
  }
  return (status: MarketPriceStatus.unknown, amounts: []);
}

class Quote {
  Quote(
    this.good,
    this.quality,
    this.route, {
    this.origin,
    this.dangerStars = 0,
    this.merchantQuality = MerchantQuality.normal,
    this.crafting,
  });

  final Good good;
  final Quality quality;
  final Route? route;
  final OriginPrice? origin;
  final int dangerStars;
  final MerchantQuality merchantQuality;
  final WeaponCrafting? crafting;
  String? get craftingError => crafting == null || !crafting!.active
      ? null
      : good.weaponKind == null
      ? 'Für diese Ware ist kein Waffentyp belegt.'
      : crafting!.validate(good.weaponKind!);
  BigInt? craftAmount(BigInt? amount) => amount == null || craftingError != null
      ? null
      : amount * BigInt.from(crafting?.factorBps ?? 10000) ~/ _bps;
  int? get base => origin == null ? good.base : origin!.amount;
  int? get variant =>
      origin == null ? quality.variant : origin!.variants[quality.name];

  // Base amounts are expressed in 1/10000 of a minor currency unit.
  BigInt? get referenceBase {
    final base = this.base;
    return base == null
        ? null
        : BigInt.from(base) * BigInt.from(quality.factor);
  }

  BigInt? get chosenBase {
    final variant = this.variant;
    return craftAmount(
      variant == null ? referenceBase : BigInt.from(variant) * _bps,
    );
  }

  int get land => route?.legs.where((leg) => leg == 'land').length ?? 0;
  int get sea => route?.legs.where((leg) => leg == 'sea').length ?? 0;
  BigInt? get merchantThreshold {
    final rule = good.availabilityRule;
    if (rule == null || route == null) return null;
    return BigInt.from(rule.base) -
        BigInt.from(land) * BigInt.from(rule.landPenalty) -
        BigInt.from(sea) * BigInt.from(rule.seaPenalty) -
        BigInt.from(dangerStars) +
        BigInt.from(merchantQuality.modifier);
  }

  int? get merchantChance {
    final threshold = merchantThreshold;
    if (threshold == null) return null;
    if (threshold < BigInt.zero) return 0;
    if (threshold > BigInt.from(20)) return 100;
    return threshold.toInt() * 5;
  }

  BigInt minorAsTotal(int amount) => BigInt.from(amount) * _bps * _bps;

  bool get missingTransportRate =>
      (land > 0 && good.landRate == null) || (sea > 0 && good.seaRate == null);

  BigInt? get surcharge => missingTransportRate
      ? null
      : BigInt.from(land) * BigInt.from(good.landRate ?? 0) +
            BigInt.from(sea) * BigInt.from(good.seaRate ?? 0);

  bool get minimum => variant == null && quality.minimum;

  // Totals carry one additional basis-point scale, so nothing is rounded.
  BigInt? get beforeDanger =>
      good.unresolvedPriceConflict ? null : _withTransport(chosenBase);
  BigInt? get total => _withDanger(beforeDanger);

  String? regionalEstimate(String Function(BigInt) formatAmount) {
    final divisor = origin?.listDivisor;
    final price =
        good.qualityDetails[quality.name]?.listPrice ?? good.listPrice;
    if (divisor == null ||
        price == null ||
        good.unresolvedPriceConflict ||
        good.notForSale ||
        route == null ||
        missingTransportRate ||
        chosenBase != null) {
      return null;
    }
    String amount(int minor) {
      final base = listAmount(minor, price) ~/ _bps;
      final transported = _withDanger(_withTransport(base))!;
      final fraction = BigInt.from(divisor);
      // Regional guidelines only warrant a rough estimate to two decimals.
      final scale = fraction * BigInt.from(100000000);
      final rounded = (transported + scale ~/ BigInt.two) ~/ scale;
      return formatAmount(rounded * BigInt.from(100000000));
    }

    return 'ca. ${amount(price.amount)}${price.maximum == null ? '' : ' bis ${amount(price.maximum!)}'}';
  }

  BigInt listAmount(int value, ListPrice price) => (craftAmount(
    BigInt.from(value) *
        BigInt.from(price.appliesQuality ? quality.factor : 10000) *
        _bps,
  ))!;

  bool listMinimum(ListPrice price) =>
      price.minimum || (price.appliesQuality && quality.minimum);

  BigInt? listReference(ListPrice? price) =>
      !good.unresolvedPriceConflict &&
          (good.sourcePrices.isEmpty || good.preferredPrice) &&
          good.offerMeasure == null &&
          price != null &&
          price.maximum == null &&
          !price.upperBound &&
          !price.approximate &&
          !listMinimum(price)
      ? listAmount(price.amount, price)
      : null;

  BigInt? regionalOffer(StockEvidence? stock, BigInt? listed) =>
      switch ((stock?.priceFactorBps, listed)) {
        (final int factor, final BigInt price) =>
          price * BigInt.from(factor) ~/ _bps,
        _ => null,
      };

  String formatListPrice(
    ListPrice price, {
    String Function(BigInt)? formatAmount,
    int quantity = 1,
  }) {
    String amount(int value) => (formatAmount ?? formatTotal)(
      listAmount(value, price) * BigInt.from(quantity),
    );
    final maximum = price.maximum;
    final prefix = [
      if (price.approximate) 'ca. ',
      if (price.upperBound) 'bis zu ' else if (listMinimum(price)) 'ab ',
    ].join();
    return '$prefix${amount(price.amount)}${maximum == null ? '' : ' bis ${amount(maximum)}'}';
  }

  BigInt? get alternative {
    final reference = referenceBase;
    return !good.unresolvedPriceConflict &&
            variant != null &&
            (reference != chosenBase || quality.minimum)
        ? _withDanger(_withTransport(craftAmount(reference)))
        : null;
  }

  BigInt? _withTransport(BigInt? amount) {
    final rate = surcharge;
    return route == null || amount == null || rate == null
        ? null
        : amount * (_bps + rate);
  }

  BigInt? _withDanger(BigInt? amount) {
    if (amount == null || dangerStars == 0) return amount;
    // Keep the quote's fixed scale, rounding half up only below its precision.
    return (amount * (BigInt.from(4) + BigInt.from(dangerStars)) +
            BigInt.two) ~/
        BigInt.from(4);
  }

  String formatTotal(BigInt value) =>
      '${formatDecimal(value, 10)} ${good.currency}';
  String formatBase(BigInt value) =>
      '${formatDecimal(value, 6)} ${good.currency}';
  String formatMinor(int value) =>
      '${formatDecimal(BigInt.from(value), 2)} ${good.currency}';
  String formatFactor() => formatDecimal(BigInt.from(quality.factor), 4);
  String formatPercent(BigInt value) => '${formatDecimal(value, 2)} %';

  String get transportFactor {
    final landRate = good.landRate;
    final seaRate = good.seaRate;
    final terms = [
      '1',
      if (land > 0)
        '$land × ${landRate == null ? '?' : formatPercent(BigInt.from(landRate))}',
      if (sea > 0)
        '$sea × ${seaRate == null ? '?' : formatPercent(BigInt.from(seaRate))}',
    ];
    return '(${terms.join(' + ')})';
  }

  String? get transportFormula {
    final amount = chosenBase;
    if (route == null || good.unresolvedPriceConflict) return null;
    final result = beforeDanger;
    return '${amount == null ? 'Ursprungspreis offen' : formatBase(amount)}'
        ' × $transportFactor = ${result == null ? 'offen' : '${minimum ? 'ab ' : ''}${formatTotal(result)}'}';
  }

  String? get merchantFormula {
    final target = merchantThreshold;
    final chance = merchantChance;
    if (target == null || chance == null) return null;
    final rule = good.availabilityRule!;
    return '${rule.base} − ($land × ${rule.landPenalty})'
        ' − ($sea × ${rule.seaPenalty}) − $dangerStars'
        ' + (${merchantQuality.modifier}) = $target auf W20'
        '\n${chance ~/ 5} ÷ 20 × 100 = $chance %';
  }
}

String formatDecimal(BigInt value, int places) {
  final scale = places == 2 ? _minorUnits : BigInt.from(10).pow(places);
  final whole = value ~/ scale;
  final fraction = (value % scale)
      .toString()
      .padLeft(places, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return fraction.isEmpty ? '$whole' : '$whole,$fraction';
}
