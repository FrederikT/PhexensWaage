import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phexens_waage/bargaining.dart';
import 'package:phexens_waage/catalog.dart';
import 'package:phexens_waage/catalog_store.dart';
import 'package:phexens_waage/main.dart';
import 'package:phexens_waage/pricing.dart';

void main() {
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
      {'from': 'weiden', 'to': 'kueste', 'type': 'land'},
      {'from': 'kueste', 'to': 'riff', 'type': 'sea'},
    ];
    final catalog = Catalog.parse(jsonEncode(data));
    final route = catalog.planRoute(catalog.goods.first, 'riff').options.single;
    expect(route.via, ['kueste']);
    expect(route.legs, ['land', 'sea']);
    expect(
      catalog.planRoute(catalog.goods.first, 'moor').status,
      RouteStatus.unmapped,
    );
    data['tradeBorders'] = [
      {'from': 'weiden', 'to': 'riff', 'type': 'land', 'closed': true},
    ];
    final closed = Catalog.parse(jsonEncode(data));
    expect(
      closed.planRoute(closed.goods.first, 'riff').status,
      RouteStatus.blocked,
    );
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
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+3').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gelungen'));
    await tester.pumpAndSettle();
    expect(find.text('Rabatt · 20 %'), findsOneWidget);
    expect(find.text('Ausgehandelter Preis · 100 KM je Stück'), findsOneWidget);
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
      await tester.tap(find.text('Schließen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('In den Warenkorb'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Warenkorb'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Menge erhöhen'));
      await tester.pumpAndSettle();
      expect(find.text('Summe · 52 KM'), findsOneWidget);
      await tester.tap(find.text('Gesamtangebot verhandeln'));
      await tester.pumpAndSettle();
      expect(find.text('Feilschen · Warenkorb'), findsOneWidget);
      await tester.tap(find.text('Schließen'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rechenweg'));
      await tester.pumpAndSettle();
      expect(find.text('Land · 1 × 30 %'), findsOneWidget);
      expect(
        find.text('Vergleichspreis mit Qualitätsfaktor · 23,4 KM'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Einstellungen'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Katalogpaket importieren'));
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
        for (
          var attempt = 0;
          attempt < 100 && (await store.settings()).region != 'bucht';
          attempt++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
        }
        expect((await store.settings()).region, 'bucht');
      });

      await tester.pumpWidget(const SizedBox.shrink());
      await start();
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
