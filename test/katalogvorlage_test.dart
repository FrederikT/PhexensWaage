import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phexens_waage/catalog.dart';
import 'package:phexens_waage/market_money.dart';
import 'package:phexens_waage/pricing.dart';

// Die Vorlage aus docs/KATALOGFORMAT.md muss importierbar bleiben und die
// dort beschriebenen Rechenbeispiele liefern.
void main() {
  final catalog = Catalog.parse(
    File('examples/katalogvorlage.json').readAsStringSync(),
  );
  Good good(String id) => catalog.goods.firstWhere((entry) => entry.id == id);
  String price(String id, String market, {TradeSeason? season}) {
    final entry = good(id);
    final route = marketRoutes(
      catalog,
      entry,
      entry.defaultQuality,
      market,
      season: season,
    ).first.quote;
    final duties = routeDuties(catalog, market, route);
    return amountRange(
      route.total! + duties.lower,
      route.total! + duties.upper,
      route.formatTotal,
    );
  }

  test('Vorlage lässt sich importieren', () {
    expect(catalog.synthetic, isTrue);
    expect(catalog.goods, hasLength(9));
    expect(catalog.tradeDuties, hasLength(2));
  });

  test('Lokaler Kauf ohne Grenze und ohne Abgabe', () {
    expect(price('seil', 'birkenfurt'), '2 S');
  });

  test('Marktabgabe als Prozentspanne', () {
    expect(price('seil', 'eschenhain'), '2,04 S bis 2,1 S');
  });

  test('Seeweg, Landweg, Gefahrenstern und Hafenzoll', () {
    // 2 S × (1 + 10 % + 20 %) = 2,6 S; im Sommer gilt der Jahreswert von
    // einem Gefahrenstern: +25 % = 3,25 S; dazu Hafenzoll 0,5 S auf dem
    // Übergang nord → kueste.
    expect(price('seil', 'felsgrat', season: TradeSeason.summer), '3,75 S');
    // Winter: zwei Sterne, +50 % = 3,9 S plus Hafenzoll.
    expect(price('seil', 'felsgrat', season: TradeSeason.winter), '4,4 S');
  });

  test('Ohne Jahreszeit bleibt der Gefahrenzuschlag offen', () {
    // Die Zone hat einen eigenen Winterwert; ohne gewählte Jahreszeit
    // zeigt die App den Zwischenpreis vor Gefahr.
    expect(price('seil', 'felsgrat'), '3,1 S');
    expect(
      marketPricePreview(catalog, good('seil'), 'felsgrat').status,
      MarketPriceStatus.preliminary,
    );
  });

  test('Gesperrte Grenze wird umgangen', () {
    final route = marketRoutes(
      catalog,
      good('seil'),
      good('seil').defaultQuality,
      'felsgrat',
    ).first.quote.route!;
    expect(route.via, ['kueste']);
  });

  test('Preisstatus der Sonderfälle', () {
    expect(
      marketPricePreview(catalog, good('krone'), 'birkenfurt').status,
      MarketPriceStatus.unavailable,
    );
    expect(
      marketPricePreview(catalog, good('salz'), 'birkenfurt').status,
      MarketPriceStatus.list,
    );
    expect(
      marketPricePreview(catalog, good('kerze'), 'salzhafen').status,
      MarketPriceStatus.conditional,
    );
  });
}
