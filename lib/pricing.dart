import 'catalog.dart';

final _bps = BigInt.from(10000);
final _minorUnits = BigInt.from(100);

class Quote {
  Quote(this.good, this.quality, this.route);

  final Good good;
  final Quality quality;
  final Route? route;

  // Base amounts are expressed in 1/10000 of a minor currency unit.
  BigInt? get referenceBase {
    final base = good.base;
    return base == null
        ? null
        : BigInt.from(base) * BigInt.from(quality.factor);
  }

  BigInt? get chosenBase {
    final variant = quality.variant;
    return variant == null ? referenceBase : BigInt.from(variant) * _bps;
  }

  int get land => route?.legs.where((leg) => leg == 'land').length ?? 0;
  int get sea => route?.legs.where((leg) => leg == 'sea').length ?? 0;
  int? get merchantChance {
    final rule = good.availabilityRule;
    if (rule == null || route == null) return null;
    final target =
        BigInt.from(rule.base) -
        BigInt.from(land) * BigInt.from(rule.landPenalty) -
        BigInt.from(sea) * BigInt.from(rule.seaPenalty);
    if (target < BigInt.zero) return 0;
    if (target > BigInt.from(20)) return 100;
    return target.toInt() * 5;
  }

  BigInt get surcharge =>
      BigInt.from(land) * BigInt.from(good.landRate) +
      BigInt.from(sea) * BigInt.from(good.seaRate);

  bool get minimum => quality.variant == null && quality.minimum;

  // Totals carry one additional basis-point scale, so nothing is rounded.
  BigInt? get total => good.disputed ? null : _withTransport(chosenBase);

  BigInt listAmount(int value, ListPrice price) =>
      BigInt.from(value) *
      BigInt.from(price.appliesQuality ? quality.factor : 10000) *
      _bps;

  bool listMinimum(ListPrice price) =>
      price.minimum || (price.appliesQuality && quality.minimum);

  String formatListPrice(ListPrice price) {
    String amount(int value) => formatTotal(listAmount(value, price));
    final maximum = price.maximum;
    final prefix = listMinimum(price) ? 'ab ' : '';
    return '$prefix${amount(price.amount)}${maximum == null ? '' : ' bis ${amount(maximum)}'}';
  }

  BigInt? get alternative {
    final reference = referenceBase;
    return !good.disputed &&
            quality.variant != null &&
            (reference != chosenBase || quality.minimum)
        ? _withTransport(reference)
        : null;
  }

  BigInt? _withTransport(BigInt? amount) =>
      route == null || amount == null ? null : amount * (_bps + surcharge);

  String formatTotal(BigInt value) =>
      '${formatDecimal(value, 10)} ${good.currency}';
  String formatBase(BigInt value) =>
      '${formatDecimal(value, 6)} ${good.currency}';
  String formatMinor(int value) =>
      '${formatDecimal(BigInt.from(value), 2)} ${good.currency}';
  String formatFactor() => formatDecimal(BigInt.from(quality.factor), 4);
  String formatPercent(BigInt value) => '${formatDecimal(value, 2)} %';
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
