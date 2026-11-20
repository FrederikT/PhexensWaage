import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:phexens_waage/trade_theme.dart';
import 'package:phexens_waage/catalog.dart';
import 'package:phexens_waage/pricing.dart';
import 'package:phexens_waage/bargaining.dart';
import 'package:phexens_waage/talent_check.dart';

void main() {
  test('Fernhandelsverkauf verwendet Herstellerpreis für den Aufschlag', () {
    final result = negotiatedSale(
      BigInt.from(10000),
      BigInt.from(2000),
      bargainingDiscount(9, counter: 5),
    );
    expect(result, BigInt.from(1050000));
    expect(
      negotiatedSale(BigInt.from(10000), BigInt.from(2000), 50),
      BigInt.from(1100000),
    );
  });
  testWidgets(
    'Verkaufsmodus nimmt örtlichen Ankaufspreis und Herstellerpreis getrennt an',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BargainingDialog(currency: 'KM', unit: 'Stück'),
          ),
        ),
      );
      final mode = find.byWidgetPredicate(
        (w) => w is LedgerSelect<String> && w.label == 'Handelsfall',
      );
      await tester.tap(mode);
      await tester.pumpAndSettle();
      await tester.tap(
        find.text('Verkauf an Großhändler · HKK S. 185–186').last,
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('manual-offer')), '100');
      final producer = find.widgetWithText(
        TextField,
        'Herstellerpreis in KM je Stück',
      );
      await tester.enterText(producer, '20');
      await tester.ensureVisible(find.text('Gelungen'));
      await tester.tap(find.text('Gelungen'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Ausgehandelter Preis · 101 KM'),
        findsOneWidget,
      );
    },
  );

  test('Bevorzugter Streitpreis berechnet nur den gewählten Quellenwert', () {
    final data =
        jsonDecode(File('examples/handelsbuch.json').readAsStringSync()) as Map;
    final entry = (data['goods'] as List).first as Map;
    entry.remove('origin');
    entry.remove('baseMinor');
    entry['listPrice'] = {'amountMinor': 15, 'basis': 'Quelle A'};
    entry['sourcePrices'] = [
      {'amountMinor': 15, 'source': 'A', 'basis': 'Portion'},
      {'amountMinor': 150, 'source': 'B', 'basis': 'Portion'},
    ];
    entry['disputed'] = true;
    entry['preferredPrice'] = true;
    entry['decisionId'] = 'TEST-1';
    var catalog = Catalog.parse(jsonEncode(data));
    expect(catalog.goods.first.disputed, isTrue);
    expect(marketPricePreview(catalog, catalog.goods.first, 'weiden').amounts, [
      '0,15 KM',
    ]);
    expect(
      Quote(
        catalog.goods.first,
        catalog.goods.first.defaultQuality,
        null,
      ).listReference(catalog.goods.first.listPrice!),
      isNotNull,
    );
    entry['preferredPrice'] = false;
    catalog = Catalog.parse(jsonEncode(data));
    expect(
      marketPricePreview(catalog, catalog.goods.first, 'weiden').status,
      MarketPriceStatus.disputed,
    );
    entry['preferredPrice'] = true;
    entry['listPrice'] = {'amountMinor': 16, 'basis': 'Unbelegt'};
    expect(() => Catalog.parse(jsonEncode(data)), throwsFormatException);
  });

  test('Händlersortiment verändert Chance, bewahrt Preis und begrenzt W20', () {
    final catalog = Catalog.parse(
      File('examples/handelsbuch.json').readAsStringSync(),
    );
    final good = catalog.goods.first;
    final route = (via: <String>[], legs: <String>['land']);
    final standard = Quote(good, good.defaultQuality, route);
    for (final quality in MerchantQuality.values) {
      final quote = Quote(
        good,
        good.defaultQuality,
        route,
        merchantQuality: quality,
      );
      expect(quote.total, standard.total);
      if (standard.merchantThreshold != null) {
        expect(
          quote.merchantThreshold,
          standard.merchantThreshold! + BigInt.from(quality.modifier),
        );
        expect(quote.merchantChance, inInclusiveRange(0, 100));
      }
    }
    expect(
      Quote(
        good,
        good.defaultQuality,
        null,
        merchantQuality: MerchantQuality.exceptional,
      ).merchantChance,
      isNull,
    );
  });
  test(
    'Begutachtungsbonus zählt volle Dreiergruppen und erleichtert Probe',
    () {
      expect([0, 2, 3, 5, 6, 9, -3].map(appraisalBonus), [0, 0, 1, 1, 2, 3, 0]);
      final before = talentCheck(
        attributes: (13, 13, 13),
        dice: (14, 14, 14),
        talent: 4,
        modifier: 2,
      );
      final after = talentCheck(
        attributes: (13, 13, 13),
        dice: (14, 14, 14),
        talent: 4,
        modifier: 2 - appraisalBonus(6),
      );
      expect(before.success, isFalse);
      expect(after.success, isTrue);
      expect(bargainingDiscount(9, counter: 5), 25);
    },
  );
  test('Saisonhinweise benennen Küstenabschnitte ohne harte Sperre', () {
    expect(
      navigationNotices(
        (via: ['SW'], legs: ['sea', 'sea']),
        'HOR',
        'THO',
      ).join(),
      contains('Grangor'),
    );
    expect(
      navigationNotices(
        (via: ['TS'], legs: ['sea', 'sea']),
        'BOR',
        'ARA',
      ).join(),
      contains('nördlichen Perlenmeer'),
    );
    expect(
      navigationNotices(
        (via: ['NM'], legs: ['sea', 'sea']),
        'THO',
        'RIV',
      ).join(),
      contains('Travia bis Peraine'),
    );
    expect(
      navigationNotices((via: ['SW'], legs: ['land', 'land']), 'HOR', 'THO'),
      isEmpty,
    );
  });
}
