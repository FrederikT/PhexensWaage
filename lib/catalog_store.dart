import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'catalog.dart';

const demoAsset = 'examples/handelsbuch.json';
const _maxPackageBytes = 32 * 1024 * 1024;

class CatalogPackage {
  CatalogPackage._(this.catalog, this._content);
  final Catalog catalog;
  final String _content;
}

class CatalogStore {
  CatalogStore(this.directory);
  final Directory directory;

  static Future<CatalogStore> open() async {
    final support = await getApplicationSupportDirectory();
    return CatalogStore(
      await Directory(
        '${support.path}${Platform.pathSeparator}PhexensWaage',
      ).create(recursive: true),
    );
  }

  File _file(String name) =>
      File('${directory.path}${Platform.pathSeparator}$name');
  File get _active => _file('active-catalog.json');

  Future<Catalog> demo() async =>
      Catalog.parse(await rootBundle.loadString(demoAsset));
  Future<Catalog?> imported() async => await _active.exists()
      ? Catalog.parse(await _read(XFile(_active.path)))
      : null;

  Future<Catalog> import(XFile file) async {
    final package = await prepare(file);
    return activate(package);
  }

  Future<CatalogPackage> prepare(XFile file) async {
    final content = await _read(file);
    return CatalogPackage._(Catalog.parse(content), content);
  }

  Future<Catalog> activate(CatalogPackage package) async {
    await _replace(_active, package._content);
    return package.catalog;
  }

  Future<void> useDemo() async {
    if (await _active.exists()) await _active.delete();
  }

  Future<Map<String, dynamic>> localState(String file) async {
    try {
      final data = jsonDecode(await _file(file).readAsString());
      if (data is Map<String, dynamic>) return data;
    } on FormatException {
      // Start with empty local state if an older file cannot be read.
    } on IOException {
      // First launch or unavailable local state.
    }
    return {};
  }

  Future<void> saveLocalState(String file, Map<String, dynamic> state) =>
      _replace(_file(file), jsonEncode(state));

  Future<
    ({bool dark, String? country, String? region, List<String> recentCountries})
  >
  settings() async {
    try {
      final data = jsonDecode(await _file('settings.json').readAsString());
      if (data is Map<String, dynamic>) {
        final country = data['country'];
        final region = data['region'];
        return (
          dark: data['dark'] == true,
          country: country is String ? country : null,
          region: region is String ? region : null,
          recentCountries: switch (data['recentCountries']) {
            final List values => values.whereType<String>().take(5).toList(),
            _ => const <String>[],
          },
        );
      }
    } on FormatException {
      // A corrupt preference file can be replaced with the next selection.
    } on FileSystemException {
      // First launch or inaccessible preferences.
    }
    return (
      dark: false,
      country: null,
      region: null,
      recentCountries: const <String>[],
    );
  }

  Future<void> saveSettings(
    bool dark,
    String? country,
    String? region, {
    List<String> recentCountries = const [],
  }) => _replace(
    _file('settings.json'),
    jsonEncode({
      'dark': dark,
      'country': country,
      'region': region,
      'recentCountries': recentCountries,
    }),
  );

  Future<String> _read(XFile file) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in file.openRead()) {
      if (bytes.length + chunk.length > _maxPackageBytes) {
        throw const FormatException('Das Paket überschreitet 32 MB.');
      }
      bytes.add(chunk);
    }
    try {
      return utf8.decode(bytes.takeBytes());
    } on FormatException {
      throw const FormatException('Das Katalogpaket enthält ungültiges UTF-8.');
    }
  }

  Future<void> _replace(File target, String content) async {
    final staging = await directory.createTemp('.staging-');
    try {
      final pending = File('${staging.path}${Platform.pathSeparator}pending');
      await pending.writeAsString(content, flush: true);
      await pending.rename(target.path);
    } finally {
      try {
        await staging.delete(recursive: true);
      } on FileSystemException {
        // Cleanup must not turn a committed replacement into a reported failure.
      }
    }
  }
}

Future<XFile?> pickCatalog() => openFile(
  acceptedTypeGroups: const [
    XTypeGroup(
      label: 'JSON-Katalog',
      extensions: ['json'],
      mimeTypes: ['application/json'],
    ),
  ],
);
