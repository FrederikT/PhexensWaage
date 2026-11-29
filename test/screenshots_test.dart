// Erzeugt die Bildschirmfotos für das README unter docs/bilder/.
// Verwendet ausschließlich den frei erfundenen Beispielkatalog.
//
// Aufruf (PowerShell):
//   $env:PHEX_SCREENSHOTS = '1'
//   flutter test test/screenshots_test.dart
// Danach die PNG-Dateien wie in docs/ENTWICKLUNG.md beschrieben verkleinern.
@Tags(['screenshots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phexens_waage/catalog_store.dart';
import 'package:phexens_waage/main.dart';

final _enabled = Platform.environment.containsKey('PHEX_SCREENSHOTS');

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final file in files) {
      loader.addFont(
        Future.value(ByteData.sublistView(File(file).readAsBytesSync())),
      );
    }
    await loader.load();
  }

  const fonts = 'assets/fonts';
  await family('Almendra', [
    '$fonts/Almendra-Regular.ttf',
    '$fonts/Almendra-Bold.ttf',
    '$fonts/Almendra-Italic.ttf',
  ]);
  await family('Almendra SC', ['$fonts/AlmendraSC-Regular.ttf']);
  await family('Crimson Pro', [
    '$fonts/CrimsonPro-Regular.ttf',
    '$fonts/CrimsonPro-Medium.ttf',
    '$fonts/CrimsonPro-SemiBold.ttf',
    '$fonts/CrimsonPro-Italic.ttf',
  ]);
  await family('UnifrakturMaguntia', ['$fonts/UnifrakturMaguntia-Book.ttf']);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    await family('MaterialIcons', [
      '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    ]);
  }
}

Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.runAsync(() async {
    final context = find.byType(Scaffold).evaluate().first;
    for (final asset in [
      'assets/pergament.jpg',
      'assets/leder.png',
      'assets/marke-fuchs.jpg',
      'assets/marke-medaillon.png',
      'assets/waage-zeichnung.jpg',
    ]) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pump();
}

Future<void> _shot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('screenshot')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('docs/bilder/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<Finder> _start(
  WidgetTester tester,
  Size size, {
  required bool dark,
}) async {
  await _loadFonts();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  final directory = Directory.systemTemp.createTempSync('phex-screenshots');
  File('${directory.path}/settings.json').writeAsStringSync(
    '{"dark": $dark, "country": "Kupferhain", "region": "kueste"}',
  );
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('screenshot'),
      child: TradeApp(store: CatalogStore(directory)),
    ),
  );
  await _wait(tester);
  return find.text('Mondglaslaterne').first;
}

Finder _details() => find
    .descendant(of: find.byType(GoodDetails), matching: find.byType(Scrollable))
    .first;

void main() {
  const desktop = Size(1280, 800);
  const phone = Size(390, 844);

  testWidgets('Desktop hell mit Warenkarte', skip: !_enabled, (tester) async {
    await tester.tap(await _start(tester, desktop, dark: false));
    await _wait(tester);
    await _shot(tester, 'desktop-hell');
    await tester.tap(find.text('Feilschen'));
    await _wait(tester);
    await _shot(tester, 'feilschen');
  });

  testWidgets('Desktop dunkel mit Rechenweg', skip: !_enabled, (
    tester,
  ) async {
    await tester.tap(await _start(tester, desktop, dark: true));
    await _wait(tester);
    await _shot(tester, 'desktop-dunkel');
  });

  testWidgets('Handy hell: Warenliste und Rechenweg', skip: !_enabled, (
    tester,
  ) async {
    final good = await _start(tester, phone, dark: false);
    await _shot(tester, 'handy-liste');
    await tester.ensureVisible(good);
    await tester.pumpAndSettle();
    await tester.tap(good);
    await _wait(tester);
    final journal = find.text('Rechenweg');
    await tester.scrollUntilVisible(journal, 200, scrollable: _details());
    await tester.pumpAndSettle();
    await tester.tap(journal);
    await _wait(tester);
    await tester.drag(_details(), const Offset(0, -260));
    await _wait(tester);
    await _shot(tester, 'handy-rechenweg');
  });

  testWidgets('Handy dunkel: Warenkarte', skip: !_enabled, (tester) async {
    final good = await _start(tester, phone, dark: true);
    await tester.ensureVisible(good);
    await tester.pumpAndSettle();
    await tester.tap(good);
    await _wait(tester);
    await _shot(tester, 'handy-ware-dunkel');
  });
}
