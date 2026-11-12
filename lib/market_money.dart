import 'catalog.dart';
import 'pricing.dart';

const standardCoinValues = {'D': 1000, 'S': 100, 'ST': 100, 'H': 10, 'K': 1};

MarketCoin? localCoin(MarketCurrency? market, String currency) {
  final value = standardCoinValues[currency];
  if (market == null || value == null) return null;
  if (currency == 'D') return market.coins.first;
  return market.coins.firstWhere(
    (coin) => coin.silverHundredths <= value,
    orElse: () => market.coins.last,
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
      BigInt.from(10).pow(places) * BigInt.from(coin.silverHundredths);
  final scaled = numerator * BigInt.from(10000);
  final rounded = (scaled + denominator ~/ BigInt.two) ~/ denominator;
  final exact = scaled % denominator == BigInt.zero;
  return '${exact ? '' : '≈ '}${formatDecimal(rounded, 4)} ${coin.name}';
}
