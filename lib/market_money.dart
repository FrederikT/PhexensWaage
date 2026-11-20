import 'catalog.dart';
import 'pricing.dart';

const standardCoinValues = {'D': 1000, 'S': 100, 'ST': 100, 'H': 10, 'K': 1};

List<TradeDuty> dutiesFor(Catalog catalog, String? market, Quote quote) {
  if (catalog.tradeDuties.isEmpty || market == null) return const [];
  final route = quote.route;
  final origin = quote.origin?.zone;
  final zone = catalog.region(market)?.zone;
  final crossings = route == null || origin == null || zone == null
      ? const <(String, String, String)>{}
      : {
          for (final crossing in catalog.crossingsFor(route, origin, zone))
            (crossing.from, crossing.border.to, crossing.border.type),
        };
  return [
    for (final duty in catalog.tradeDuties)
      if (duty.market == market || crossings.contains(duty.crossing)) duty,
  ];
}

BigInt? convertDuty(TradeDuty duty, Quote quote) {
  final charge = assessDuty(duty, quote);
  return charge?.$1 == charge?.$2 ? charge?.$1 : null;
}

(BigInt, BigInt)? assessDuty(TradeDuty duty, Quote quote) {
  if (duty.rateBps case (final low, final high)) {
    final base = quote.total;
    if (base == null) return null;
    final scale = BigInt.from(10000);
    return (
      base * BigInt.from(low) ~/ scale,
      base * BigInt.from(high) ~/ scale,
    );
  }
  final minimum = duty.amountMinor;
  if (minimum == null) return null;
  final lower = _convertDutyAmount(duty, quote, minimum);
  final upper = _convertDutyAmount(duty, quote, duty.maximumMinor ?? minimum);
  return lower == null || upper == null ? null : (lower, upper);
}

BigInt? _convertDutyAmount(TradeDuty duty, Quote quote, int amount) {
  if (amount == 0 || duty.currency == quote.good.currency) {
    return quote.minorAsTotal(amount);
  }
  final from = standardCoinValues[duty.currency];
  final to = standardCoinValues[quote.good.currency];
  if (from == null || to == null) return null;
  return quote.minorAsTotal(amount) * BigInt.from(from) ~/ BigInt.from(to);
}

({BigInt lower, BigInt upper, bool open}) sumDuties(
  Iterable<(BigInt, BigInt)?> charges,
) {
  var lower = BigInt.zero;
  var upper = BigInt.zero;
  var open = false;
  for (final charge in charges) {
    if (charge case (final from, final to)) {
      lower += from;
      upper += to;
    } else {
      open = true;
    }
  }
  return (lower: lower, upper: upper, open: open);
}

String amountRange(
  BigInt lower,
  BigInt upper,
  String Function(BigInt) format,
) => lower == upper ? format(lower) : '${format(lower)} bis ${format(upper)}';

/// Hinweistext für Betragsfelder, passend zu [parseAmount].
const amountInputHint = 'Betrag wie 1.500 oder 12,50 eingeben.';

final _groupedThousands = RegExp(r'^\d{1,3}(\.\d{3})+$');
final _plainAmount = RegExp(r'^(\d+)(?:[,.](\d+))?$');

/// Liest einen Betrag in deutscher Schreibweise und liefert ihn in Einheiten
/// von 10^-[places]. Ein Komma trennt immer die Nachkommastellen. Ein Punkt
/// gilt als Tausendertrennung, wenn er wie in „1.500“ oder „12.000,50“ Gruppen
/// aus genau drei Ziffern bildet; sonst als Dezimalpunkt („12.5“).
/// Gibt null zurück bei leerer oder ungültiger Eingabe, zu vielen
/// Nachkommastellen oder mehr als [maxDigits] Vorkommastellen.
BigInt? parseAmount(String text, {required int places, int maxDigits = 15}) {
  var value = text.trim().replaceAll(' ', '');
  if (value.isEmpty) return null;
  if (value.contains(',')) {
    final parts = value.split(',');
    if (parts.length != 2) return null;
    final whole = parts.first;
    if (whole.contains('.') && !_groupedThousands.hasMatch(whole)) {
      return null;
    }
    value = '${whole.replaceAll('.', '')},${parts.last}';
  } else if (_groupedThousands.hasMatch(value)) {
    value = value.replaceAll('.', '');
  }
  final match = _plainAmount.firstMatch(value);
  if (match == null) return null;
  final whole = match[1]!;
  final fraction = match[2] ?? '';
  if (whole.length > maxDigits || fraction.length > places) return null;
  return BigInt.parse(whole) * BigInt.from(10).pow(places) +
      BigInt.parse(
        fraction.padRight(places, '0').isEmpty
            ? '0'
            : fraction.padRight(places, '0'),
      );
}

BigInt grossExchange(BigInt net, int feePercent) {
  final divisor = BigInt.from(100 - feePercent);
  // Round up at the calculation scale so the net amount is covered.
  return (net * BigInt.from(100) + divisor - BigInt.one) ~/ divisor;
}

MarketCoin? localCoin(
  MarketCurrency? market,
  String currency, {
  String? selected,
}) {
  final value = standardCoinValues[currency];
  if (market == null || value == null || selected == ' ') return null;
  final known = market.coins.where((coin) => coin.silverHundredths != null);
  if (selected != null && selected.isNotEmpty) {
    return known.where((coin) => coin.name == selected).firstOrNull;
  }
  if (known.isEmpty) return null;
  if (currency == 'D') return known.first;
  return known.firstWhere(
    (coin) => coin.silverHundredths! <= value,
    orElse: () => known.last,
  );
}

String localAmount(
  BigInt amount,
  String currency,
  MarketCoin coin, {
  int places = 10,
}) {
  final numerator = amount * BigInt.from(standardCoinValues[currency]!);
  final denominator =
      BigInt.from(10).pow(places) * BigInt.from(coin.silverHundredths!);
  final scaled = numerator * BigInt.from(10000);
  final rounded = (scaled + denominator ~/ BigInt.two) ~/ denominator;
  final exact = scaled % denominator == BigInt.zero;
  return '${exact ? '' : '≈ '}${formatDecimal(rounded, 4)} ${coin.name}';
}
