import 'dart:convert';

typedef MarketCoin = ({String name, int silverHundredths});
typedef MarketCurrency = ({List<MarketCoin> coins, String source});
typedef Region = ({String id, String name});
typedef Country = ({String name, List<Region> regions});
typedef Route = ({List<String> via, List<String> legs});
typedef Quality = ({String name, int factor, int? variant, bool minimum});
typedef PricePage = ({String source, int page, List<String> lines});
typedef ListPrice = ({
  int amount,
  int? maximum,
  bool minimum,
  String basis,
  bool appliesQuality,
});
typedef SourcePrice = ({int amount, String source, String basis});

enum StockStatus {
  regular('Regulär erhältlich'),
  rare('Selten erhältlich'),
  unavailable('Nicht erhältlich'),
  outOfStock('Am Ziel kein Bestand belegt'),
  production('Herstellung belegt · Bestand unbekannt');

  const StockStatus(this.label);
  final String label;
}

typedef StockEvidence = ({
  StockStatus status,
  String source,
  int? priceFactorBps,
});
typedef AvailabilityRule = ({
  int base,
  int landPenalty,
  int seaPenalty,
  String source,
});
typedef TradeBorder = ({String to, String type, bool closed});
typedef RoutePlan = ({RouteStatus status, List<Route> options});

enum RouteStatus {
  local,
  connected,
  noDestination,
  noOrigin,
  blocked,
  unmapped,
  unavailable,
}

class Catalog {
  Catalog._(
    this.name,
    this.version,
    this.synthetic,
    this.countries,
    this.routes,
    this.goods,
    this.pricePages,
    this.tradeBorders,
    this.dangerZones,
    this.marketCurrencies,
  );

  final String name;
  final String version;
  final bool synthetic;
  final List<Country> countries;
  final Map<(String, String), List<Route>> routes;
  final List<Good> goods;
  final List<PricePage> pricePages;
  final Map<String, List<TradeBorder>> tradeBorders;
  final Set<String> dangerZones;
  final Map<String, MarketCurrency> marketCurrencies;

  RoutePlan planRoute(Good good, String? destination) {
    final origin = good.origin;
    if (destination == null)
      return (status: RouteStatus.noDestination, options: []);
    if (good.notForSale ||
        good.localStock[destination]?.status == StockStatus.unavailable) {
      return (status: RouteStatus.unavailable, options: []);
    }
    if (origin == null) return (status: RouteStatus.noOrigin, options: []);
    if (origin == destination) {
      return (status: RouteStatus.local, options: [(via: [], legs: [])]);
    }
    final options = <String, Route>{};
    void add(Route? route) {
      if (route != null) {
        options[jsonEncode([route.via, route.legs])] = route;
      }
    }

    for (final route in routes[(origin, destination)] ?? const <Route>[]) {
      final zones = [origin, ...route.via, destination];
      if (!route.legs.indexed.any(
        (leg) => tradeBorders[zones[leg.$1]]!.any(
          (border) =>
              border.to == zones[leg.$1 + 1] &&
              border.type == leg.$2 &&
              border.closed,
        ),
      )) {
        add(route);
      }
    }
    add(_shortest(good, origin, destination));
    if (options.isEmpty) {
      final blocked =
          _shortest(good, origin, destination, allowClosed: true) != null;
      return (
        status: blocked ? RouteStatus.blocked : RouteStatus.unmapped,
        options: [],
      );
    }
    add(_shortest(good, origin, destination, only: 'land'));
    add(_shortest(good, origin, destination, only: 'sea'));
    return (status: RouteStatus.connected, options: options.values.toList());
  }

  Route? _shortest(
    Good good,
    String origin,
    String destination, {
    String? only,
    bool allowClosed = false,
  }) {
    final pending =
        <String, ({BigInt cost, List<String> zones, List<String> legs})>{
          origin: (cost: BigInt.zero, zones: [], legs: []),
        };
    final visited = <String>{};
    while (pending.isNotEmpty) {
      final current = pending.entries.reduce(
        (a, b) => a.value.cost <= b.value.cost ? a : b,
      );
      pending.remove(current.key);
      if (current.key == destination) {
        final zones = current.value.zones;
        return (
          via: zones.sublist(0, zones.length - 1),
          legs: current.value.legs,
        );
      }
      visited.add(current.key);
      for (final border in tradeBorders[current.key] ?? const <TradeBorder>[]) {
        if (visited.contains(border.to) ||
            (!allowClosed && border.closed) ||
            (only != null && border.type != only))
          continue;
        final rate = border.type == 'land' ? good.landRate : good.seaRate;
        final cost = current.value.cost + BigInt.from(rate);
        final previous = pending[border.to];
        if (previous == null || cost < previous.cost) {
          pending[border.to] = (
            cost: cost,
            zones: [...current.value.zones, border.to],
            legs: [...current.value.legs, border.type],
          );
        }
      }
    }
    return null;
  }

  Region? region(String? id) {
    for (final country in countries) {
      for (final region in country.regions) {
        if (region.id == id) return region;
      }
    }
    return null;
  }

  factory Catalog.parse(String json) {
    final root = _object(jsonDecode(json));
    if (root['schemaVersion'] != 1) {
      throw const FormatException(
        'Diese Schema-Version wird nicht unterstützt.',
      );
    }

    final regionIds = <String>{};
    final countryNames = <String>{};
    final countries = _list(root, 'countries', requiredItems: true).map((
      value,
    ) {
      final entry = _object(value);
      final name = _label(entry['name']);
      _require(countryNames.add(name), 'Doppelter Landesname.');
      final regions = _list(entry, 'regions', requiredItems: true).map((value) {
        final entry = _object(value);
        final id = _label(entry['id']);
        _require(regionIds.add(id), 'Doppelte Regionskennung.');
        return (id: id, name: _label(entry['name']));
      }).toList();
      return (name: name, regions: regions);
    }).toList();

    String regionId(Object? value) {
      final id = _label(value);
      _require(regionIds.contains(id), 'Eine Region fehlt im Ortsverzeichnis.');
      return id;
    }

    final routes = <(String, String), List<Route>>{};
    for (final value in _list(root, 'routes')) {
      final entry = _object(value);
      final from = regionId(entry['from']);
      final to = regionId(entry['to']);
      final via = _list(entry, 'via').map(regionId).toList();
      final legs = _list(entry, 'legs').map(_label).toList();
      _require(
        {from, ...via, to}.length == via.length + 2 &&
            legs.length == via.length + 1 &&
            legs.every((leg) => leg == 'land' || leg == 'sea'),
        'Ungültiger Verlauf einer Handelsroute.',
      );
      final paths = routes[(from, to)] ??= [];
      _require(
        !paths.any(
          (path) =>
              jsonEncode([path.via, path.legs]) == jsonEncode([via, legs]),
        ),
        'Doppelte Handelsroute.',
      );
      paths.add((via: via, legs: legs));
    }

    final tradeBorders = <String, List<TradeBorder>>{};
    final borderKeys = <(String, String, String)>{};
    if (root.containsKey('tradeBorders')) {
      for (final value in _list(root, 'tradeBorders')) {
        final entry = _object(value);
        final from = regionId(entry['from']);
        final to = regionId(entry['to']);
        final type = _label(entry['type']);
        _require(
          from != to && (type == 'land' || type == 'sea'),
          'Ungültige Handelsgrenze.',
        );
        final key = from.compareTo(to) < 0
            ? (from, to, type)
            : (to, from, type);
        _require(borderKeys.add(key), 'Doppelte Handelsgrenze.');
        final closed = _flag(entry['closed'] ?? false);
        (tradeBorders[from] ??= []).add((to: to, type: type, closed: closed));
        (tradeBorders[to] ??= []).add((to: from, type: type, closed: closed));
      }
    }
    // A published route also attests its individual directed crossings.
    for (final MapEntry(key: (from, to), value: paths) in routes.entries) {
      for (final path in paths) {
        final zones = [from, ...path.via, to];
        for (final (index, type) in path.legs.indexed) {
          final next = zones[index + 1];
          final borders = tradeBorders[zones[index]] ??= [];
          if (!borders.any(
            (border) => border.to == next && border.type == type,
          )) {
            borders.add((to: next, type: type, closed: false));
          }
        }
      }
    }

    final goodIds = <String>{};
    final goods = _list(root, 'goods', requiredItems: true).map((value) {
      final entry = _object(value);
      final id = _label(entry['id']);
      _require(goodIds.add(id), 'Doppelte Warenkennung.');
      final qualityNames = <String>{};
      final qualities = _list(entry, 'qualities', requiredItems: true).map((
        value,
      ) {
        final entry = _object(value);
        final name = _label(entry['name']);
        _require(qualityNames.add(name), 'Doppelte Qualität einer Ware.');
        return (
          name: name,
          factor: _number(entry['factorBps'], minimum: 1),
          variant: _optionalNumber(entry['variantMinor']),
          minimum: _flag(entry['minimum'] ?? false),
        );
      }).toList();
      final localStock = <String, StockEvidence>{};
      if (entry['localStock'] case final stock?) {
        for (final MapEntry(key: id, value: value) in _object(stock).entries) {
          final proof = _object(value);
          final status = switch (proof['status']) {
            'regular' => StockStatus.regular,
            'rare' => StockStatus.rare,
            'unavailable' => StockStatus.unavailable,
            'production' => StockStatus.production,
            null =>
              _flag(proof['available'])
                  ? StockStatus.regular
                  : StockStatus.outOfStock,
            _ => throw const FormatException(
              'Ungültiger Verfügbarkeitsstatus.',
            ),
          };
          localStock[regionId(id)] = (
            status: status,
            source: _label(proof['source']),
            priceFactorBps: proof['priceFactorBps'] == null
                ? null
                : _number(proof['priceFactorBps'], minimum: 1),
          );
        }
      }
      final rule = entry['availabilityRule'] == null
          ? null
          : _object(entry['availabilityRule']);
      return Good(
        id: id,
        name: _label(entry['name']),
        aliases: _list(entry, 'aliases').map(_label).toList(),
        category: _label(entry['category']),
        section: entry['section'] == null ? null : _label(entry['section']),
        purchaseNote: entry['purchaseNote'] == null
            ? null
            : _label(entry['purchaseNote']),
        notForSale: _flag(entry['notForSale'] ?? false),
        unit: _label(entry['unit']),
        currency: _label(entry['currency']),
        origin: entry['origin'] == null ? null : regionId(entry['origin']),
        listPrice: switch (entry['listPrice']) {
          final Map<String, dynamic> price => (
            amount: _number(price['amountMinor']),
            maximum: _optionalNumber(price['maximumMinor']),
            minimum: _flag(price['minimum'] ?? false),
            basis: _label(price['basis']),
            appliesQuality: _flag(price['appliesQuality'] ?? false),
          ),
          null => null,
          _ => throw const FormatException('Ungültiger Listenpreis.'),
        },
        base: _optionalNumber(entry['baseMinor']),
        landRate: _number(entry['landBps']),
        seaRate: _number(entry['seaBps']),
        source: _label(entry['source']),
        qualities: qualities,
        sourcePrices: entry['sourcePrices'] == null
            ? const []
            : _list(entry, 'sourcePrices', requiredItems: true).map((value) {
                final price = _object(value);
                return (
                  amount: _number(price['amountMinor']),
                  source: _label(price['source']),
                  basis: _label(price['basis']),
                );
              }).toList(),
        disputed: _flag(entry['disputed'] ?? false),
        localStock: localStock,
        availabilityRule: rule == null
            ? null
            : (
                base: _number(rule['base']),
                landPenalty: _number(rule['landPenalty']),
                seaPenalty: _number(rule['seaPenalty']),
                source: _label(rule['source']),
              ),
      );
    }).toList();
    return Catalog._(
      _label(root['name']),
      _label(root['version']),
      _flag(root['synthetic']),
      countries,
      routes,
      goods,
      root.containsKey('pricePages')
          ? _list(root, 'pricePages').map((value) {
              final entry = _object(value);
              return (
                source: _label(entry['source']),
                page: _number(entry['page'], minimum: 1),
                lines: _list(entry, 'lines', requiredItems: true).map((line) {
                  if (line is String && line.trim().isNotEmpty) return line;
                  throw const FormatException(
                    'Ungültige Zeile im Preisregister.',
                  );
                }).toList(),
              );
            }).toList()
          : const [],
      tradeBorders,
      root.containsKey('dangerZones')
          ? _list(root, 'dangerZones').map(regionId).toSet()
          : const {},
      {
        if (root['marketCurrencies'] case final markets?)
          for (final MapEntry(key: id, value: value) in _object(
            markets,
          ).entries)
            regionId(id): _marketCurrency(_object(value)),
      },
    );
  }
}

class Good {
  Good({
    required this.id,
    required this.name,
    required this.aliases,
    required this.category,
    this.section,
    this.purchaseNote,
    this.notForSale = false,
    required this.unit,
    required this.currency,
    required this.origin,
    this.listPrice,
    required this.base,
    required this.landRate,
    required this.seaRate,
    required this.source,
    required this.qualities,
    this.localStock = const {},
    this.availabilityRule,
    this.sourcePrices = const [],
    this.disputed = false,
  });

  final String id, name, category, unit, currency, source;
  final String? origin;
  final String? section, purchaseNote;
  final bool notForSale;
  final ListPrice? listPrice;
  final List<String> aliases;
  final int? base;
  final int landRate, seaRate;
  final List<Quality> qualities;
  final Map<String, StockEvidence> localStock;
  final AvailabilityRule? availabilityRule;
  final List<SourcePrice> sourcePrices;
  final bool disputed;

  bool matches(String query) {
    final terms = query.trim().toLowerCase().split(RegExp(r'\s+'));
    final searchable = [
      name,
      category,
      if (section != null) section!,
      ...aliases,
    ].join(' ').toLowerCase();
    return terms.every(searchable.contains);
  }
}

MarketCurrency _marketCurrency(Map<String, dynamic> entry) {
  final coins = _list(entry, 'coins', requiredItems: true).map((value) {
    final coin = _object(value);
    return (
      name: _label(coin['name']),
      silverHundredths: _number(coin['silverHundredths'], minimum: 1),
    );
  }).toList()..sort((a, b) => b.silverHundredths.compareTo(a.silverHundredths));
  return (coins: coins, source: _label(entry['source']));
}

void _require(bool condition, String message) {
  if (!condition) throw FormatException(message);
}

Map<String, dynamic> _object(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw const FormatException('Im Katalog wurde ein Objekt erwartet.');
}

List<dynamic> _list(
  Map<String, dynamic> entry,
  String field, {
  bool requiredItems = false,
}) {
  final value = entry[field];
  if (value is List && (!requiredItems || value.isNotEmpty)) return value;
  throw FormatException('Ungültige Liste: $field.');
}

String _label(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  throw const FormatException('Ein erforderlicher Text fehlt.');
}

int _number(Object? value, {int minimum = 0}) {
  if (value is int && value >= minimum && value <= 9007199254740991)
    return value;
  throw const FormatException('Ungültiger Preis oder Rechenparameter.');
}

int? _optionalNumber(Object? value) => value == null ? null : _number(value);

bool _flag(Object? value) {
  if (value is bool) return value;
  throw const FormatException('Ungültiger Kennzeichnungswert.');
}
