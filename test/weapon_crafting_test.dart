import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phexens_waage/basket.dart';
import 'package:phexens_waage/catalog.dart';
import 'package:phexens_waage/main.dart';
import 'package:phexens_waage/pricing.dart';
import 'package:phexens_waage/trade_theme.dart';
import 'package:phexens_waage/weapon_crafting.dart';
import 'package:phexens_waage/weapon_crafting_editor.dart';

void main() {
  test(
    'WdS-Buchbeispiele addieren Aufschläge und multiplizieren Abschläge',
    () {
      const first = WeaponCrafting(bf: 2, tp: 1, ini: 1);
      const second = WeaponCrafting(
        tp: 1,
        material: WeaponMaterial.dwarfSteel,
        technique: WeaponTechnique.folded33,
        secretKnown: true,
      );
      const cheap = WeaponCrafting(
        material: WeaponMaterial.uhdenbergOre,
        technique: WeaponTechnique.castIron,
      );
      expect(first.factorBps, 120000);
      expect(second.factorBps, 200000);
      expect(cheap.factorBps, 5625);
      final catalog = fixture();
      final good = catalog.goods.first;
      final quote = marketRoutes(
        catalog,
        good,
        good.defaultQuality,
        'weiden',
        crafting: second,
      ).single.quote;
      expect(quote.formatTotal(quote.total!), '360 D');
      expect(
        Quote(good, good.defaultQuality, (
          via: [],
          legs: [],
        ), crafting: cheap).formatBase(
          Quote(good, good.defaultQuality, (
            via: [],
            legs: [],
          ), crafting: cheap).chosenBase!,
        ),
        '10,125 D',
      );
    },
  );

  test('Fertigungsgrenzen sperren unzulässige Personalisierung', () {
    for (final kind in [
      WeaponKind.restrictedBlade,
      WeaponKind.restrictedMelee,
      WeaponKind.bow,
      WeaponKind.crossbow,
      WeaponKind.throwing,
    ]) {
      expect(const WeaponCrafting(ini: 1).validate(kind), isNotNull);
    }
    expect(
      const WeaponCrafting(ranged: 1).validate(WeaponKind.throwingKnife),
      isNotNull,
    );
    expect(
      const WeaponCrafting(tp: 1).validate(WeaponKind.throwingKnife),
      isNull,
    );
    expect(
      const WeaponCrafting(bowStrength: 2).validate(WeaponKind.bow),
      isNull,
    );
    expect(
      const WeaponCrafting(bowStrength: 1).validate(WeaponKind.crossbow),
      isNotNull,
    );
    expect(const WeaponCrafting(tp: 3).validate(WeaponKind.blade), isNotNull);
    expect(
      const WeaponCrafting(tp: 3, skill: 18).validate(WeaponKind.blade),
      isNull,
    );
    expect(
      const WeaponCrafting(
        technique: WeaponTechnique.folded3,
      ).validate(WeaponKind.blade),
      isNotNull,
    );
    expect(
      const WeaponCrafting(
        ini: 1,
        material: WeaponMaterial.dwarfSteel,
      ).validate(WeaponKind.blade),
      isNotNull,
    );
    expect(
      const WeaponCrafting(
        ini: 1,
        skill: 18,
        material: WeaponMaterial.dwarfSteel,
      ).validate(WeaponKind.blade),
      isNull,
    );
  });

  test('Gespeicherte Sonderanfertigung bleibt beim Marktwechsel erhalten', () {
    final catalog = fixture();
    final good = catalog.goods.first;
    const crafting = WeaponCrafting(bf: 2, tp: 1, ini: 1);
    final item = (
      id: good.id,
      name: good.name,
      quality: crafting.encode(good.defaultQuality.name),
      unit: good.unit,
      currency: good.currency,
      reference: BigInt.zero,
      status: 'Sonderanfertigung',
      evidence: null,
    );
    final saved = decodeBasketItem(encodeBasketItem(item, 2), outdated: false)!;
    final local = repriceBasketItem(catalog, saved.$1, 'weiden');
    final remote = repriceBasketItem(catalog, local, 'kueste');
    expect(
      Quote(good, good.defaultQuality, null).formatTotal(local.reference!),
      '216 D',
    );
    expect(
      Quote(good, good.defaultQuality, null).formatTotal(remote.reference!),
      '280,8 D',
    );
    expect(basketQualityLabel(remote.quality), contains('BF −2'));
    expect(basketItemUnavailable(catalog, remote, 'kueste'), isFalse);
    expect(basketTotal({remote: 2}), isNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'Fertigungswahl schmal mit großer Schrift · ' + brightness.name,
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: tradeTheme(brightness),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: WeaponCraftingEditor(
                  kind: WeaponKind.blade,
                  value: const WeaponCrafting(),
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Waffe anfertigen'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Schmiedetechnik'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Sonderanfertigung erreicht Detailpreis und Warenkorb', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1500));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final catalog = fixture();
    BasketItem? item;
    await tester.pumpWidget(
      MaterialApp(
        theme: tradeTheme(Brightness.light),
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
    await tester.ensureVisible(find.text('Waffe anfertigen'));
    await tester.tap(find.text('Waffe anfertigen'));
    await tester.pumpAndSettle();
    final control = find.byWidgetPredicate(
      (widget) =>
          widget is LedgerSelect<int> && widget.label == 'Zusätzliche TP',
    );
    await tester.ensureVisible(control);
    await tester.tap(control);
    await tester.pumpAndSettle();
    await tester.tap(find.text('1').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('54 D je'), findsOneWidget);
    await tester.ensureVisible(find.text('In den Warenkorb'));
    await tester.tap(find.text('In den Warenkorb'));
    expect(WeaponCrafting.decode(item!.quality).crafting!.tp, 1);
    expect(item!.status, contains('Sonderanfertigung'));
  });
}

Catalog fixture() {
  final data =
      jsonDecode(File('examples/handelsbuch.json').readAsStringSync()) as Map;
  final good = data['goods'][0] as Map;
  good['weaponKind'] = 'blade';
  good['currency'] = 'D';
  good['baseMinor'] = 1800;
  good['qualities'] = [
    {'name': 'Standard', 'factorBps': 10000},
  ];
  return Catalog.parse(jsonEncode(data));
}
