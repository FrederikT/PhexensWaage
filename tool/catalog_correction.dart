import 'dart:convert';
import 'dart:io';

import '../lib/catalog.dart';

Future<void> main(List<String> args) async {
  if (args.length != 3) {
    stderr.writeln(
      'Aufruf: dart tool/catalog_correction.dart <Paket> <Korrektur> <Exportordner>',
    );
    exitCode = 64;
    return;
  }
  try {
    final package = await File(args[0]).readAsString();
    final previous = Catalog.parse(package);
    final root = _object(jsonDecode(package));
    final correction = _object(jsonDecode(await File(args[1]).readAsString()));
    if (correction['fromVersion'] != previous.version) {
      throw const FormatException('Die erwartete Ausgangsversion fehlt.');
    }
    final nextVersion = correction['version'];
    if (nextVersion is! String ||
        !RegExp(r'^\d+\.\d+\.\d+$').hasMatch(nextVersion) ||
        nextVersion == previous.version) {
      throw const FormatException(
        'Eine neue Version im Format X.Y.Z ist nötig.',
      );
    }
    final id = _required(correction, 'goodId');
    final source = _required(correction, 'source');
    final reason = _required(correction, 'reason');
    final field = _required(correction, 'field');
    if (field == 'id' || !correction.containsKey('value')) {
      throw const FormatException(
        'Die Korrektur benötigt ein Warenfeld und einen Wert.',
      );
    }
    final good = (root['goods'] as List)
        .map(_object)
        .where((entry) => entry['id'] == id)
        .firstOrNull;
    if (good == null) throw FormatException('Ware $id fehlt im Paket.');
    final before = good[field];
    final after = correction['value'];
    if (!correction.containsKey('previous') ||
        jsonEncode(before) != jsonEncode(correction['previous']) ||
        jsonEncode(before) == jsonEncode(after)) {
      throw const FormatException(
        'Der erwartete alte oder der neue Wert stimmt nicht.',
      );
    }
    if (!good.containsKey(field) &&
        !const {
          'section',
          'purchaseNote',
          'notForSale',
          'origin',
          'origins',
          'listPrice',
          'baseMinor',
          'landBps',
          'seaBps',
          'sourcePrices',
          'disputed',
          'decisionId',
          'localStock',
          'availabilityRule',
        }.contains(field)) {
      throw FormatException('Unbekanntes Warenfeld $field.');
    }
    good[field] = after;
    root['version'] = nextVersion;
    const encoder = JsonEncoder.withIndent('  ');
    final result = encoder.convert(root);
    Catalog.parse(result);

    final separator = Platform.pathSeparator;
    final target = Directory(args[2]).absolute;
    if (await FileSystemEntity.type(target.path) !=
        FileSystemEntityType.notFound) {
      throw const FormatException('Der Exportordner muss neu sein.');
    }
    final staging = await target.parent.createTemp('.catalog-');
    try {
      await File(
        '${staging.path}${separator}katalog.json',
      ).writeAsString('$result\n', flush: true);
      await File('${staging.path}${separator}aenderung.json').writeAsString(
        '${encoder.convert({'fromVersion': previous.version, 'version': nextVersion, 'goodId': id, 'field': field, 'previous': before, 'value': after, 'source': source, 'reason': reason})}\n',
        flush: true,
      );
      await staging.rename(target.path);
    } finally {
      if (await staging.exists()) await staging.delete(recursive: true);
    }
    stdout.writeln('Katalog $nextVersion exportiert · $id · $field');
  } on FormatException catch (error) {
    stderr.writeln(error.message);
    exitCode = 65;
  } on IOException catch (error) {
    stderr.writeln(error);
    exitCode = 74;
  }
}

Map<String, dynamic> _object(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw const FormatException('Ein JSON-Objekt wurde erwartet.');
}

String _required(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is String && value.trim().isNotEmpty) return value.trim();
  throw FormatException('Pflichtfeld $field fehlt.');
}
