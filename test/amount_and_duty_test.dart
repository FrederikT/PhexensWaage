import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phexens_waage/catalog.dart';
import 'package:phexens_waage/catalog_store.dart';
import 'package:phexens_waage/market_money.dart';
import 'package:phexens_waage/pricing.dart';

Map<String, dynamic> _demo() =>
    jsonDecode(File(demoAsset).readAsStringSync()) as Map<String, dynamic>;

void main() {
  group('Betragseingabe in deutscher Schreibweise', () {
    for (final (text, places, expected) in [
      ('1500', 2, 150000),
      ('1.500', 2, 150000),
      ('1.500,50', 2, 150050),
      ('12.000.000', 2, 1200000000),
      ('12,5', 2, 1250),
      ('12.5', 2, 1250),
      ('1.50', 2, 150),
      (' 37,50 ', 10, 375000000000),
      ('1,500', 10, 15000000000),
    ]) {
      test('„$text“ mit $places Stellen', () {
        expect(parseAmount(text, places: places), BigInt.from(expected));
      });
    }

    for (final text in ['1,500', '1.50,5', '12,3,4', 'ungültig', '', '-5']) {
      test('„$text“ ist ungültig', () {
        expect(parseAmount(text, places: 2), isNull);
      });
    }

    test('Zu viele Vorkommastellen werden abgelehnt', () {
      expect(parseAmount('12345678901', places: 2, maxDigits: 10), isNull);
    });
  });

  test('Grenzzoll fließt in die Rangfolge der Handelswege ein', () {
    final plain = Catalog.parse(jsonEncode(_demo()));
    final good = plain.goods.first;
    final cheapest = marketRoutes(
      plain,
      good,
      good.defaultQuality,
      'riff',
    ).first.quote;
    expect((cheapest.land, cheapest.sea), (0, 1));

    final data = _demo();
    data['tradeDuties'] = [
      {
        'label': 'Hafenzoll',
        'source': 'Fiktiver Hafenbrief',
        'currency': 'KM',
        'from': 'weiden',
        'to': 'riff',
        'type': 'sea',
        'amountMinor': 500,
      },
    ];
    final catalog = Catalog.parse(jsonEncode(data));
    final first = marketRoutes(
      catalog,
      catalog.goods.first,
      catalog.goods.first.defaultQuality,
      'riff',
    ).first.quote;
    expect((first.land, first.sea), (1, 1));
    expect(marketPricePreview(catalog, catalog.goods.first, 'riff').amounts, [
      '16,8 KM',
    ]);
  });
}
