// Prüft ein Katalogpaket mit denselben Regeln wie der Import der App.
//
// Aufruf: dart run tool/katalog_pruefen.dart <katalog.json>
//
// Exitcode 0: Der Katalog lässt sich importieren (Hinweise sind möglich).
// Exitcode 1: Der Import würde mit der ausgegebenen Fehlermeldung scheitern.
// Exitcode 64: Falscher Aufruf.
import 'dart:convert';
import 'dart:io';

import '../lib/catalog.dart';
import '../lib/pricing.dart';

const _maxPackageBytes = 32 * 1024 * 1024;

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('Aufruf: dart run tool/katalog_pruefen.dart <katalog.json>');
    exitCode = 64;
    return;
  }
  final file = File(args.single);
  if (!await file.exists()) {
    stderr.writeln('Datei nicht gefunden: ${file.path}');
    exitCode = 1;
    return;
  }
  final bytes = await file.readAsBytes();
  if (bytes.length > _maxPackageBytes) {
    stderr.writeln('Fehler: Das Paket überschreitet 32 MB.');
    exitCode = 1;
    return;
  }
  final Catalog catalog;
  try {
    catalog = Catalog.parse(utf8.decode(bytes));
  } on FormatException catch (error) {
    stderr.writeln('Fehler: ${error.message}');
    stderr.writeln('Der Import würde abgelehnt. Siehe docs/KATALOGFORMAT.md.');
    exitCode = 1;
    return;
  }

  final markets = [for (final country in catalog.countries) ...country.regions];
  final routeCount = catalog.routes.values.fold(
    0,
    (sum, list) => sum + list.length,
  );
  stdout
    ..writeln('Katalog: ${catalog.name} · Version ${catalog.version}')
    ..writeln(
      catalog.synthetic
          ? 'Kennzeichnung: Beispielkatalog (DEMO)'
          : 'Kennzeichnung: Vollkatalog',
    )
    ..writeln(
      'Länder: ${catalog.countries.length} · Märkte: ${markets.length} · '
      'vorgegebene Routen: $routeCount · Abgaben: ${catalog.tradeDuties.length}',
    )
    ..writeln('Waren: ${catalog.goods.length}');

  final hints = <String>[];
  for (final good in catalog.goods) {
    if (good.notForSale) continue;
    final hasPrice =
        good.listPrice != null ||
        good.sourcePrices.isNotEmpty ||
        good.qualityDetails.values.any(
          (details) => details.listPrice != null,
        ) ||
        good.origins.any(
          (origin) => origin.amount != null || origin.variants.isNotEmpty,
        );
    if (!hasPrice) {
      hints.add(
        '${good.id}: kein Preis (weder Ursprungs-, Listen- noch Quellenpreis); die App zeigt „Preis offen“.',
      );
    }
    if (good.origins.isNotEmpty &&
        (good.landRate == null || good.seaRate == null)) {
      hints.add(
        '${good.id}: Ursprung ohne landBps oder seaBps; Wege über diese Grenzart bleiben ohne Preis.',
      );
    }
  }
  for (final market in markets) {
    if (market.zone == null) {
      hints.add(
        'Markt ${market.id}: Handelszone offen (zone: null); dort gibt es keine Wegberechnung.',
      );
    }
  }
  final probe = markets.where((market) => market.zone != null).firstOrNull;
  if (probe != null) {
    final previews = [
      for (final good in catalog.goods)
        marketPricePreview(catalog, good, probe.id),
    ];
    final withAmount = previews.where((p) => p.amounts.isNotEmpty).length;
    final fixed = previews
        .where((p) => p.status == MarketPriceStatus.fixed)
        .length;
    stdout.writeln(
      'Probe am Markt ${probe.name}: $withAmount von ${catalog.goods.length} '
      'Waren mit Betrag, davon $fixed fest berechnet.',
    );
  }

  if (hints.isEmpty) {
    stdout.writeln('Keine Hinweise. Der Katalog kann importiert werden.');
  } else {
    stdout.writeln(
      'Importierbar, mit ${hints.length} Hinweis${hints.length == 1 ? '' : 'en'}:',
    );
    for (final hint in hints.take(50)) {
      stdout.writeln('- $hint');
    }
    if (hints.length > 50)
      stdout.writeln('- … und ${hints.length - 50} weitere');
  }
}
