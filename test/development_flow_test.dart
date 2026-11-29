import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phexens_waage/bargaining.dart';
import 'package:phexens_waage/basket.dart';
import 'package:phexens_waage/catalog.dart';
import 'package:phexens_waage/catalog_store.dart';
import 'package:phexens_waage/main.dart';
import 'package:phexens_waage/market_money.dart';
import 'package:phexens_waage/pricing.dart';
import 'package:phexens_waage/talent_check.dart';

void main() {
  test('Preisübersicht bewahrt Mindestpreis und getrennte Quellenpreise', () {
    final data = jsonDecode(File(demoAsset).readAsStringSync()) as Map;
    final entry = (data['goods'] as List).first as Map;
    entry.remove('origin');
    entry.remove('baseMinor');
    entry['listPrice'] = {
      'amountMinor': 150,
      'minimum': true,
      'basis': 'Tabellenwert',
    };
    entry['sourcePrices'] = [
      {'amountMinor': 300, 'source': 'Quelle A', 'basis': 'Stadtpreis'},
      {'amountMinor': 400, 'source': 'Quelle B', 'basis': 'Stadtpreis'},
    ];
    var catalog = Catalog.parse(jsonEncode(data));
    var preview = marketPricePreview(catalog, catalog.goods.first, 'weiden');
    expect(preview.status, MarketPriceStatus.list);
    expect(preview.amounts, ['ab 1,5 KM']);
    entry['disputed'] = true;
    catalog = Catalog.parse(jsonEncode(data));
    preview = marketPricePreview(catalog, catalog.goods.first, 'weiden');
    expect(preview.status, MarketPriceStatus.disputed);
    expect(preview.amounts, ['3 KM', '4 KM']);
  });

  test('Zusatzkosten behalten gerichteten Grenzbezug und offenen Betrag', () {
    final data = jsonDecode(File(demoAsset).readAsStringSync()) as Map;
    data['tradeDuties'] = [
      {
        'label': 'Brückenzoll',
        'source': 'Fiktiver Zollbrief',
        'currency': 'KM',
        'from': 'weiden',
        'to': 'kueste',
        'type': 'land',
        'amountMinor': 75,
      },
      {
        'label': 'Marktabgabe',
        'source': 'Fiktiver Marktbrief',
        'currency': 'KM',
        'market': 'kueste',
      },
    ];
    final catalog = Catalog.parse(jsonEncode(data));
    final good = catalog.goods.first;
    final quote = marketRoutes(
      catalog,
      good,
      good.defaultQuality,
      'kueste',
    ).first.quote;
    final duties = dutiesFor(catalog, 'kueste', quote);
    expect(duties.map((duty) => duty.label), ['Brückenzoll', 'Marktabgabe']);
    expect(quote.formatTotal(convertDuty(duties.first, quote)!), '0,75 KM');
    expect(convertDuty(duties.last, quote), isNull);
    expect(grossExchange(BigInt.from(80), 20), BigInt.from(100));
  });

  testWidgets(
    'Zollspanne steht im Preis und wird im Rechenweg aufgeschlüsselt',
    (tester) async {
      final data = jsonDecode(File(demoAsset).readAsStringSync()) as Map;
      final entry = (data['goods'] as List).first as Map;
      entry['baseMinor'] = 10000;
      entry['qualities'] = [
        {'name': 'Standard', 'factorBps': 10000},
      ];
      data['tradeDuties'] = [
        {
          'label': 'Einfuhrzoll',
          'source': 'Synthetischer Zollbeleg',
          'market': 'weiden',
          'minimumBps': 500,
          'maximumBps': 1000,
        },
      ];
      final catalog = Catalog.parse(jsonEncode(data));
      final good = catalog.goods.first;
      final preview = marketPricePreview(catalog, good, 'weiden');
      expect(preview.status, MarketPriceStatus.conditional);
      expect(preview.amounts, ['105 KM bis 110 KM']);
      final coastQuote = marketRoutes(
        catalog,
        good,
        good.defaultQuality,
        'kueste',
      ).first.quote;
      expect(marketPricePreview(catalog, good, 'kueste').amounts, [
        coastQuote.formatTotal(coastQuote.total!),
      ]);

      await tester.binding.setSurfaceSize(const Size(850, 1800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GoodDetails(catalog: catalog, good: good, region: 'weiden'),
          ),
        ),
      );
      expect(find.text('Preisspanne mit Abgaben'), findsOneWidget);
      expect(
        find.textContaining('105 KM bis 110 KM', findRichText: true),
        findsWidgets,
      );
      await tester.tap(find.text('Rechenweg'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('100 KM + 5 KM bis 10 KM = 105 KM bis 110 KM'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Bezugsgebiet und eigener Preis ergeben ein gekennzeichnetes Szenario',
    (tester) async {
      final data =
          jsonDecode(File(demoAsset).readAsStringSync())
              as Map<String, dynamic>;
      final goodData = (data['goods'] as List).first as Map<String, dynamic>;
      goodData['origins'] = [
        {'zone': 'kueste', 'source': 'Synthetischer Ausfuhrbeleg'},
      ];
      final catalog = Catalog.parse(jsonEncode(data));
      await tester.binding.setSurfaceSize(const Size(720, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GoodDetails(
              catalog: catalog,
              good: catalog.goods.first,
              region: 'riff',
            ),
          ),
        ),
      );
      await tester.tap(find.text('Alle vergleichen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bernsteinküste').last);
      await tester.pumpAndSettle();
      expect(find.text('Erfasste Route · 0 Land / 1 See'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '10,00');
      await tester.pumpAndSettle();
      expect(find.text('SL-Szenario · eigener Ursprungspreis'), findsOneWidget);
    },
  );

  testWidgets('Ausführungen zeigen eigene Preise und regionale Belege', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final data = jsonDecode(File(demoAsset).readAsStringSync()) as Map;
    final entry = (data['goods'] as List).first as Map;
    entry.remove('origin');
    entry.remove('baseMinor');
    entry['qualities'] = [
      {
        'name': 'Unbestätigt',
        'factorBps': 10000,
        'listPrice': {
          'amountMinor': 800,
          'approximate': true,
          'basis': 'Probe',
        },
      },
      {
        'name': 'Bestätigt A',
        'factorBps': 10000,
        'listPrice': {
          'amountMinor': 300,
          'maximumMinor': 1200,
          'basis': 'Probe',
        },
      },
    ];
    entry['localStock'] = {
      'weiden': {'status': 'distributed', 'source': 'Fiktives Zonenregister'},
      'kueste': {'status': 'distributed', 'source': 'Fiktives Zonenregister'},
    };
    final catalog = Catalog.parse(jsonEncode(data));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoodDetails(
            catalog: catalog,
            good: catalog.goods.first,
            region: 'weiden',
          ),
        ),
      ),
    );
    expect(find.text('ca. 8 KM je Stück'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bestätigt A').last);
    await tester.pumpAndSettle();
    expect(find.text('3 KM bis 12 KM je Stück'), findsOneWidget);
    await tester.tap(find.text('Herkunft und regionale Belege'));
    await tester.pumpAndSettle();
    expect(find.text('Bernsteinküste'), findsOneWidget);
    expect(
      find.textContaining('Regional verbreitet · Bestand unbekannt'),
      findsWidgets,
    );
  });

  testWidgets('Saisonwahl löst den vorläufigen Routenpreis auf', (
    tester,
  ) async {
    final data =
        jsonDecode(File(demoAsset).readAsStringSync()) as Map<String, dynamic>;
    data['dangerRule'] = {
      'source': 'Synthetische Quelle',
      'stars': {
        'weiden': {'allYear': 2},
        'kueste': {'winter': 2},
      },
    };
    final catalog = Catalog.parse(jsonEncode(data));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoodDetails(
            catalog: catalog,
            good: catalog.goods.first,
            region: 'kueste',
          ),
        ),
      ),
    );
    expect(find.text('Zwischenpreis ohne Gefahrenzuschlag'), findsOneWidget);
    expect(find.text('15,6 KM je Stück'), findsOneWidget);
    await tester.tap(find.text('Offen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Winter').last);
    await tester.pumpAndSettle();
    expect(find.text('Berechneter Preis'), findsOneWidget);
    expect(find.text('23,4 KM je Stück'), findsOneWidget);
  });

  testWidgets('Umland und Händlerbestand bleiben als SL-Festlegung erkennbar', (
    tester,
  ) async {
    final catalog = Catalog.parse(File(demoAsset).readAsStringSync());
    BasketItem? item;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoodDetails(
            catalog: catalog,
            good: catalog.goods.first,
            region: 'weiden',
            onAdd: (value) => item = value,
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text('Spielleitung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spielleitung'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Umland-Szenario (+10 %)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Umland-Szenario (+10 %)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('13,2 KM je Stück'), findsOneWidget);
    await tester.ensureVisible(find.text('Vorhanden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vorhanden'));
    await tester.pumpAndSettle();
    expect(find.text('SL-Festlegung · Bestand vorhanden'), findsOneWidget);
    await tester.tap(find.text('In den Warenkorb'));
    expect(item!.status, 'Umland-Szenario');
    expect(basketTotal({item!: 1}), isNull);
  });

  test(
    'Talentprobe wertet positive und negative TaW sowie Doppelwürfe aus',
    () {
      TalentResult roll((int, int, int) dice, int talent, int modifier) =>
          talentCheck(
            attributes: (13, 12, 13),
            dice: dice,
            talent: talent,
            modifier: modifier,
          );
      expect(roll((14, 13, 5), 2, 0).remaining, 1);
      expect(roll((14, 13, 5), 7, 3).remaining, 2);
      expect(roll((7, 11, 4), 1, 3).success, isFalse);
      expect(roll((7, 10, 4), 1, 3).remaining, 1);
      expect(roll((1, 20, 1), 1, 9).success, isTrue);
      expect(roll((1, 20, 1), 1, 9).remaining, 0);
      expect(roll((1, 20, 1), 12, 9).remaining, 3);
      expect(roll((20, 2, 20), 30, 0).success, isFalse);
      expect(bargainingDiscount(9, counter: 5), 25);
      expect(bargainingDiscount(4, counter: 4), 5);
      expect(bargainingDiscount(1, counter: 3), 0);
    },
  );

  test(
    'Gespeicherte Preise einer früheren Paketversion bilden keine feste Summe',
    () {
      final saved = {
        'id': 'ware',
        'name': 'Ware',
        'quality': 'Einfach',
        'unit': 'Stück',
        'currency': 'S',
        'reference': '10000000000',
        'count': 2,
      };
      final (current, quantity) = decodeBasketItem(saved, outdated: false)!;
      expect(
        basketTotal({current: quantity})?.amount,
        BigInt.from(20000000000),
      );
      final (old, oldQuantity) = decodeBasketItem(saved, outdated: true)!;
      expect(old.status, 'Preis nach Katalogupdate prüfen');
      expect(basketTotal({old: oldQuantity}), isNull);
    },
  );

  test('Fehlender Grenzsatz, belegter Nullsatz und Ortsbezug', () {
    final data = jsonDecode(File(demoAsset).readAsStringSync()) as Map;
    final entry = (data['goods'] as List).first as Map;
    entry.remove('landBps');
    Catalog read() => Catalog.parse(jsonEncode(data));
    var catalog = read();
    var good = catalog.goods.first;
    final land = catalog.routes[('weiden', 'kueste')]!.single;
    final local = catalog.planRoute(good, 'weiden').options.single;
    final unknown = Quote(good, good.qualities.first, land);
    expect(unknown.total, isNull);
    expect(unknown.missingTransportRate, isTrue);
    expect(Quote(good, good.qualities.first, local).total, isNotNull);
    entry['landBps'] = 0;
    catalog = read();
    good = catalog.goods.first;
    expect(
      Quote(good, good.qualities.first, land).total,
      Quote(good, good.qualities.first, local).total,
    );
  });

  test('Orte teilen eine Zone, behalten aber Bestand und Währung', () {
    final data = jsonDecode(File(demoAsset).readAsStringSync()) as Map;
    (data['countries'] as List).add({
      'name': 'Uferbund',
      'regions': [
        {
          'id': 'uferstadt',
          'zone': 'weiden',
          'name': 'Uferstadt',
          'currency': {
            'source': 'Stadtregister',
            'coins': [
              {'name': 'Ufertaler', 'silverHundredths': 300},
              {'name': 'Uferkrone'},
            ],
          },
        },
        {'id': 'offen', 'name': 'Umland', 'zone': null},
      ],
    });
    final entry = (data['goods'] as List).first as Map;
    (entry['localStock'] as Map)['uferstadt'] = {
      'status': 'unavailable',
      'source': 'Bestandsregister',
    };
    entry['origins'] = [
      {'zone': 'kueste', 'baseMinor': 1000, 'source': 'Küstenregister'},
    ];
    (data['tradeBorders'] as List).add({
      'from': 'weiden',
      'to': 'kueste',
      'type': 'land',
    });
    final catalog = Catalog.parse(jsonEncode(data));
    final good = catalog.goods.first;
    final location = catalog.region('uferstadt')!;
    expect(location.zone, 'weiden');
    expect(catalog.region('offen')!.zone, isNull);
    expect(catalog.stockAt(good, location.id)!.status, StockStatus.unavailable);
    expect(
      catalog.planRoute(good, location.zone, marketId: location.id).status,
      RouteStatus.unavailable,
    );
    final origin = good.origins.last;
    final procurement = catalog.planRoute(
      good,
      location.zone,
      from: origin.zone,
      marketId: location.id,
    );
    expect(procurement.status, RouteStatus.connected);
    expect(
      Quote(
        good,
        good.qualities.first,
        procurement.options.first,
        origin: origin,
      ).base,
      1000,
    );
    final market = catalog.currencyAt(location.id);
    final coin = localCoin(market, 'S', selected: 'Ufertaler')!;
    expect(
      localAmount(BigInt.from(10).pow(10), 'S', coin),
      '≈ 0,3333 Ufertaler',
    );
    expect(localCoin(market, 'D', selected: 'Uferkrone'), isNull);
    expect(localCoin(market, 'KM', selected: 'Ufertaler'), isNull);
    (entry['localStock'] as Map)['uferstadt']['status'] = 'procurementBlocked';
    final blocked = Catalog.parse(jsonEncode(data));
    expect(
      blocked
          .planRoute(
            blocked.goods.first,
            'weiden',
            from: 'kueste',
            marketId: location.id,
          )
          .status,
      RouteStatus.unavailable,
    );
  });

  test('Feste Summe nur aus festen, umrechenbaren Positionen', () {
    BasketItem item(String currency, {String? status}) => (
      id: currency,
      name: 'Probe',
      quality: 'Einfach',
      unit: 'Stück',
      currency: currency,
      reference: BigInt.from(10).pow(10),
      status: status,
      evidence: null,
    );
    expect(basketTotal({item('D'): 2, item('S'): 3}), (
      currency: 'K',
      amount: BigInt.from(2300) * BigInt.from(10).pow(10),
    ));
    expect(basketTotal({item('D'): 1, item('KM'): 1}), isNull);
    for (final status in [
      'Listenpreis',
      'Untergrenze',
      'Strittiger Preis',
      'Zwischenpreis ohne Gefahrenzuschlag',
      'Bedingtes Angebot',
    ]) {
      expect(basketTotal({item('D'): 1, item('S', status: status): 1}), isNull);
    }
  });

  testWidgets('Preisspanne und Beleg bleiben in Korb und Feilschen', (
    tester,
  ) async {
    final data = jsonDecode(File(demoAsset).readAsStringSync()) as Map;
    final entry = (data['goods'] as List).first as Map;
    entry['baseMinor'] = null;
    entry['qualities'] = [
      {'name': 'Einfach', 'factorBps': 10000},
    ];
    entry['listPrice'] = {
      'amountMinor': 200,
      'maximumMinor': 400,
      'basis': 'Synthetischer Listenort',
    };
    final catalog = Catalog.parse(jsonEncode(data));
    BasketItem? item;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoodDetails(
            catalog: catalog,
            good: catalog.goods.first,
            region: 'weiden',
            onAdd: (value) => item = value,
          ),
        ),
      ),
    );
    expect(find.text('2 KM bis 4 KM je Stück'), findsOneWidget);
    await tester.tap(find.text('Feilschen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Synthetischer Listenort'), findsWidgets);
    expect(find.text('Referenz als Basis verwenden'), findsNothing);
    await tester.tap(find.text('Schließen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('In den Warenkorb'));
    await tester.pumpWidget(
      MaterialApp(
        home: BasketPage(items: {item!: 2}, market: 'Testmarkt'),
      ),
    );
    expect(find.text('Gesamtpreis offen'), findsOneWidget);
    expect(find.textContaining('2 KM bis 4 KM je Stück'), findsOneWidget);
  });

  test('Listenpreis kennzeichnet Richtwerte und Preisobergrenzen', () {
    final data =
        jsonDecode(File(demoAsset).readAsStringSync()) as Map<String, dynamic>;
    final goodData = (data['goods'] as List).first as Map<String, dynamic>;
    final price = <String, dynamic>{
      'amountMinor': 200,
      'basis': 'Synthetische Quelle',
      'approximate': true,
    };
    goodData['listPrice'] = price;
    String formatted() {
      final good = Catalog.parse(jsonEncode(data)).goods.first;
      return Quote(
        good,
        good.qualities.first,
        null,
      ).formatListPrice(good.listPrice!);
    }

    expect(formatted(), 'ca. 2 KM');
    price
      ..remove('approximate')
      ..['upperBound'] = true;
    expect(formatted(), 'bis zu 2 KM');
    price['minimum'] = true;
    expect(formatted, throwsFormatException);
  });

  test('Handelsgrenzen verbinden Orte und gesperrte Übergänge bleiben aus', () {
    final data =
        jsonDecode(File(demoAsset).readAsStringSync()) as Map<String, dynamic>;
    data['routes'] = [
      {
        'from': 'weiden',
        'to': 'riff',
        'via': [],
        'legs': ['land'],
      },
    ];
    data['tradeBorders'] = [
      {'from': 'weiden', 'to': 'riff', 'type': 'land', 'closed': true},
      {
        'from': 'weiden',
        'to': 'kueste',
        'type': 'land',
        'source': 'Fiktiver Landbeleg',
      },
      {
        'from': 'kueste',
        'to': 'riff',
        'type': 'sea',
        'source': 'Fiktiver Seebeleg',
      },
    ];
    final catalog = Catalog.parse(jsonEncode(data));
    final route = catalog.planRoute(catalog.goods.first, 'riff').options.single;
    expect(route.via, ['kueste']);
    expect(route.legs, ['land', 'sea']);
    final crossings = catalog.crossingsFor(route, 'weiden', 'riff');
    expect(crossings.map((crossing) => crossing.from), ['weiden', 'kueste']);
    expect(crossings.map((crossing) => crossing.border.to), ['kueste', 'riff']);
    expect(crossings.map((crossing) => crossing.border.source), [
      'Fiktiver Landbeleg',
      'Fiktiver Seebeleg',
    ]);
    expect(
      catalog.planRoute(catalog.goods.first, 'moor').status,
      RouteStatus.unmapped,
    );
    data['tradeBorders'] = [
      {
        'from': 'weiden',
        'to': 'riff',
        'type': 'land',
        'closed': true,
        'source': 'Fiktive Handelssperre',
      },
    ];
    final closed = Catalog.parse(jsonEncode(data));
    final plan = closed.planRoute(closed.goods.first, 'riff');
    expect(plan.status, RouteStatus.blocked);
    expect(plan.options, isEmpty);
    expect(plan.blockedCrossings.single.border.source, 'Fiktive Handelssperre');
  });

  test('Synthetische Preise: lokal, Land, See, Mischroute und Untergrenze', () {
    final catalog = Catalog.parse(File(demoAsset).readAsStringSync());
    final lantern = catalog.goods.first;
    final local = Quote(lantern, lantern.qualities[1], (via: [], legs: []));
    expect(local.formatTotal(local.total!), '12 KM');
    final land = Quote(
      lantern,
      lantern.qualities.first,
      catalog.routes[('weiden', 'kueste')]!.single,
    );
    expect(land.formatTotal(land.total!), '12,48 KM');
    final mixed = Quote(
      lantern,
      lantern.qualities[2],
      catalog.routes[('weiden', 'riff')]!.single,
    );
    expect(mixed.formatTotal(mixed.total!), '28 KM');
    expect(mixed.formatTotal(mixed.alternative!), '25,2 KM');
    expect(mixed.merchantChance, 65);
    expect(lantern.localStock['riff']?.status, StockStatus.outOfStock);
    expect(catalog.planRoute(lantern, 'riff').options, hasLength(2));
    final minimum = Quote(
      lantern,
      lantern.qualities.last,
      catalog.routes[('weiden', 'riff')]!.single,
    );
    expect(minimum.minimum, isTrue);
    expect(minimum.formatTotal(minimum.total!), '50,4 KM');
    expect(Quote(lantern, lantern.qualities.first, null).total, isNull);

    final tea = catalog.goods[1];
    final sea = Quote(
      tea,
      tea.qualities.last,
      catalog.routes[('kueste', 'riff')]!.single,
    );
    expect(sea.formatTotal(sea.total!), '7,616 KM');
    final salt = catalog.goods[2];
    expect(
      Quote(
        salt,
        salt.qualities.first,
        catalog.routes[('kueste', 'riff')]!.single,
      ).total,
      isNull,
    );
  });

  testWidgets('Feilschen verwendet Startangebot und gewählte Erschwernis', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(540, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: BargainingDialog(
          currency: 'KM',
          unit: 'Stück',
          reference: BigInt.from(1000000000000),
        ),
      ),
    );
    expect(find.text('Startangebot · 125 KM je Stück'), findsOneWidget);
    expect(find.textContaining('Ausgehandelter Preis'), findsNothing);
    await tester.tap(find.text('+0 · 5 % bei Erfolg'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+3 · 20 % bei Erfolg').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Mögliche Ersparnis: 25 KM bei gelungener Probe.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Gelungen'));
    await tester.pumpAndSettle();
    expect(find.text('Rabatt · 20 %'), findsOneWidget);
    expect(find.text('Ausgehandelter Preis · 100 KM je Stück'), findsOneWidget);
    await tester.tap(find.text('Ohne wirksamen Abzug'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+1').last);
    await tester.pumpAndSettle();
    expect(find.text('Rabatt · 15 %'), findsOneWidget);
    expect(
      find.text('Ausgehandelter Preis · 106,25 KM je Stück'),
      findsOneWidget,
    );
    await tester.tap(find.text('Misslungen'));
    await tester.pumpAndSettle();
    expect(find.text('Ausgehandelter Preis · 125 KM je Stück'), findsOneWidget);
    await tester.tap(find.text('Referenz als Basis verwenden'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('manual-offer')), '37,50');
    await tester.pumpAndSettle();
    expect(
      find.text('Ausgehandelter Preis · 37,5 KM je Stück'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const ValueKey('manual-offer')), '1.500');
    await tester.pumpAndSettle();
    expect(
      find.text('Ausgehandelter Preis · 1500 KM je Stück'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('manual-offer')),
      'ungültig',
    );
    await tester.pumpAndSettle();
    expect(find.text(amountInputHint), findsOneWidget);
    expect(find.textContaining('Ausgehandelter Preis'), findsNothing);
  });

  test(
    'Fehlgeschlagener Import lässt das vorige Paket auf der Platte',
    () async {
      final directory = await Directory.systemTemp.createTemp('phexens-waage');
      addTearDown(() => directory.delete(recursive: true));
      final store = CatalogStore(directory);
      final second = await store.import(XFile('examples/nebelfurt.json'));
      expect(second.version, '1.1.0');
      final invalid = await File(
        '${directory.path}/invalid.json',
      ).writeAsString('{"schemaVersion":2}');
      await expectLater(
        store.import(XFile(invalid.path)),
        throwsFormatException,
      );
      await invalid.writeAsString('{');
      await expectLater(
        store.import(XFile(invalid.path)),
        throwsFormatException,
      );
      await invalid.writeAsBytes([0xc3, 0x28]);
      await expectLater(
        store.import(XFile(invalid.path)),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'Meldung',
            contains('UTF-8'),
          ),
        ),
      );
      final oversized = await invalid.open(mode: FileMode.write);
      await oversized.truncate(32 * 1024 * 1024 + 1);
      await oversized.close();
      await expectLater(
        store.import(XFile(invalid.path)),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'Meldung',
            contains('32 MB'),
          ),
        ),
      );
      expect((await CatalogStore(directory).imported())?.name, second.name);
      await store.import(XFile(demoAsset));
      expect((await CatalogStore(directory).imported())?.version, '1.0.0');
      await store.useDemo();
      expect(await CatalogStore(directory).imported(), isNull);
    },
  );

  testWidgets(
    'Demo öffnen, Alias suchen, Land, Region und Qualität wählen, Preis prüfen und Paket wechseln',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final directory = Directory.systemTemp.createTempSync('phexens-waage-ui');
      addTearDown(() => directory.deleteSync(recursive: true));
      final store = CatalogStore(directory);
      Future<XFile?> pick() async => XFile('examples/nebelfurt.json');

      Future<void> start() async {
        await tester.pumpWidget(TradeApp(store: store, pick: pick));
        await tester.runAsync(() async {
          for (
            var attempt = 0;
            attempt < 100 && find.text('Phexens Waage').evaluate().isEmpty;
            attempt++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
            await tester.pump();
          }
        });
        await tester.pumpAndSettle();
        expect(find.text('Phexens Waage'), findsOneWidget);
      }

      Future<void> select(String field, String option) async {
        await tester.tap(
          find.widgetWithText(DropdownButtonFormField<String>, field),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(option).last);
        await tester.pumpAndSettle();
      }

      await start();
      expect(find.textContaining('DEMO · Kupferhain'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      await select('Warengruppe', 'Reisebedarf');
      expect(find.text('Nebelblütentee'), findsNothing);
      await select('Warengruppe', 'Alle Warengruppen');
      await tester.enterText(find.byType(TextField), 'REISELEUCHTE');
      await tester.pumpAndSettle();
      expect(find.text('Nebelblütentee'), findsNothing);
      await tester.tap(find.text('Mondglaslaterne'));
      await tester.pumpAndSettle();
      await select('Land', 'Kupferhain');
      await select('Region', 'Bernsteinküste');
      await select('Qualität', 'Fein');
      expect(find.text('26 KM je Stück'), findsOneWidget);
      expect(find.text('Feilschen'), findsOneWidget);
      final qualityDropdown = find.descendant(
        of: find.widgetWithText(DropdownButtonFormField<String>, 'Qualität'),
        matching: find.byType(DropdownButton<String>),
      );
      final darkDropdown = tester
          .widget<DropdownButton<String>>(qualityDropdown)
          .dropdownColor;
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(
        tester.widget<DropdownButton<String>>(qualityDropdown).dropdownColor,
        isNot(darkDropdown),
      );
      expect(find.text('26 KM je Stück'), findsOneWidget);

      await tester.tap(find.text('Feilschen'));
      await tester.pumpAndSettle();
      expect(find.text('Feilschen · Mondglaslaterne'), findsOneWidget);
      expect(find.text('Referenz · 26 KM je Stück'), findsOneWidget);
      await tester.tap(find.text('Schließen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('In den Warenkorb'));
      await tester.pumpAndSettle();
      expect(find.text('Im Warenkorb'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Im Warenkorb'), findsNothing);
      await tester.tap(find.byTooltip('Warenkorb'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Menge erhöhen'));
      await tester.pumpAndSettle();
      expect(find.text('Summe · 52 KM'), findsOneWidget);
      await tester.tap(find.text('Gesamtangebot verhandeln'));
      await tester.pumpAndSettle();
      expect(find.text('Feilschen · Warenkorb'), findsOneWidget);
      expect(find.text('Referenz · 52 KM je Warenkorb'), findsOneWidget);
      await tester.tap(find.text('Schließen'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Rechenweg'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(GoodDetails),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rechenweg'));
      await tester.pumpAndSettle();
      expect(find.text('Land · 1 × 30 %'), findsOneWidget);
      expect(find.text('20 KM × (1 + 1 × 30 %) = 26 KM'), findsOneWidget);
      expect(
        find.textContaining('Landgrenze · Windweiden › Bernsteinküste'),
        findsOneWidget,
      );
      expect(
        find.text('Vergleichspreis mit Qualitätsfaktor · 23,4 KM'),
        findsOneWidget,
      );

      await select('Region', 'Windweiden');
      await tester.tap(find.byTooltip('Warenkorb'));
      await tester.pumpAndSettle();
      expect(find.text('Markt gewechselt'), findsOneWidget);
      expect(find.text('Summe · 40 KM'), findsOneWidget);
      await tester.tap(find.text('Gesamtangebot verhandeln'));
      await tester.pumpAndSettle();
      expect(find.text('Referenz · 40 KM je Warenkorb'), findsOneWidget);
      await tester.tap(find.text('Schließen'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await select('Land', 'Wolkenriff');
      await tester.tap(find.byTooltip('Warenkorb'));
      await tester.pumpAndSettle();
      expect(find.text('Mondglaslaterne'), findsOneWidget);
      expect(find.textContaining('Fein · 2 × Stück'), findsOneWidget);
      expect(
        find.textContaining('Am Ziel kein Bestand belegt'),
        findsOneWidget,
      );
      expect(find.text('Gesamtpreis offen'), findsOneWidget);
      final unavailableTile = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'Mondglaslaterne'),
      );
      expect(unavailableTile.textColor, isNotNull);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Einstellungen'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Katalogpaket importieren'));
        for (
          var attempt = 0;
          attempt < 100 && find.text('Paket aktivieren').evaluate().isEmpty;
          attempt++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.pumpAndSettle();
        expect(find.text('Katalogvorschau'), findsOneWidget);
        await tester.tap(find.text('Paket aktivieren'));
        for (
          var attempt = 0;
          attempt < 100 && find.text('Glutfaserseil').evaluate().isEmpty;
          attempt++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump(const Duration(milliseconds: 50));
        }
      });
      await tester.pumpAndSettle();
      expect(find.text('Glutfaserseil'), findsOneWidget);
      expect(find.text('Mondglaslaterne'), findsNothing);
      expect(find.text('Bernsteinküste'), findsNothing);

      await tester.binding.setSurfaceSize(const Size(390, 740));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await select('Land', 'Glutbucht');
        // Einstellungen und Warenkorb werden nacheinander mit flush
        // geschrieben; auf langsamen CI-Rechnern dauert das deutlich
        // länger als lokal. Bis zu zehn Sekunden auf beide warten.
        for (
          var attempt = 0;
          attempt < 1000 &&
              ((await store.settings()).region != 'bucht' ||
                  (await store.localState('shopping.json')).values.every(
                    (entry) =>
                        entry is! Map || entry['basketMarket'] != 'bucht',
                  ));
          attempt++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
        }
        expect((await store.settings()).country, 'Glutbucht');
        expect((await store.settings()).region, 'bucht');
      });

      await tester.pumpWidget(const SizedBox.shrink());
      await start();
      await tester.runAsync(() async {
        for (
          var attempt = 0;
          attempt < 1000 && find.text('Glutbucht').evaluate().length < 2;
          attempt++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
        }
      });
      await tester.pumpAndSettle();
      expect(find.textContaining('DEMO · Nebelfurt'), findsOneWidget);
      expect(find.text('Glutbucht'), findsNWidgets(2));
      await tester.tap(find.text('Glutfaserseil'));
      await tester.pumpAndSettle();
      expect(find.text('Warendetails'), findsOneWidget);
      await select('Qualität', 'Fein');
      expect(find.text('16,1 KM je Bündel'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Einstellungen'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Beispielkatalog verwenden'));
        for (
          var attempt = 0;
          attempt < 100 && find.text('Mondglaslaterne').evaluate().isEmpty;
          attempt++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump(const Duration(milliseconds: 50));
        }
      });
      await tester.pumpAndSettle();
      expect(find.textContaining('DEMO · Kupferhain'), findsOneWidget);
    },
  );
}
