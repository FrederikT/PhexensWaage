import 'dart:convert';
import 'weapon_crafting.dart';

typedef MarketCoin = ({String name, int? silverHundredths});
typedef MarketCurrency = ({List<MarketCoin> coins, String source});
typedef Region = ({
  String id,
  String name,
  String? zone,
  String? period,
  String? marketStatus,
  String? duties,
  String? source,
  MarketCurrency? currency,
});
typedef Country = ({String name, List<Region> regions});
typedef Route = ({List<String> via, List<String> legs});
typedef Quality = ({String name, int factor, int? variant, bool minimum});
typedef PricePage = ({String source, int page, List<String> lines});
typedef ListPrice = ({
  int amount,
  int? maximum,
  bool minimum,
  bool upperBound,
  bool approximate,
  String basis,
  bool appliesQuality,
});
typedef SourcePrice = ({int amount, String source, String basis});
typedef OriginPrice = ({
  String zone,
  int? amount,
  Map<String, int> variants,
  int? listDivisor,
  String source,
});
typedef OfferMeasure = ({String label, String purchaseUnit});
typedef QualityDetails = ({
  Map<String, String> attributes,
  String? source,
  ListPrice? listPrice,
});

enum StockStatus {
  distributed('Regional verbreitet · Bestand unbekannt'),
  market('Marktangebot belegt · Bestand offen'),
  regular('Regulär erhältlich'),
  rare('Selten erhältlich'),
  unavailable('Am Ziel nicht erhältlich'),
  outOfStock('Am Ziel kein Bestand belegt'),
  procurementBlocked('Beschaffung am Ziel gesperrt'),
  production('Herstellung oder Ausfuhr belegt · Bestand offen');

  const StockStatus(this.label);
  final String label;

  bool get hasMarketEvidence =>
      this == regular || this == rare || this == distributed || this == market;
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
typedef TradeBorder = ({String to, String type, bool closed, String? source});
typedef TradeCrossing = ({String from, TradeBorder border});
typedef TradeDuty = ({
  String label,
  String source,
  int? amountMinor,
  int? maximumMinor,
  (int, int)? rateBps,
  String currency,
  String? market,
  (String, String, String)? crossing,
});
typedef RoutePlan = ({
  RouteStatus status,
  List<Route> options,
  List<TradeCrossing> blockedCrossings,
});

enum RouteStatus {
  local,
  connected,
  noDestination,
  noOrigin,
  blocked,
  unmapped,
  unavailable,
}

enum TradeSeason {
  spring('Frühjahr'),
  summer('Sommer'),
  autumn('Herbst'),
  winter('Winter');

  const TradeSeason(this.label);
  final String label;
}

typedef DangerRule = ({String source, Map<String, Map<String, int>> stars});
typedef RouteDanger = ({int stars, List<String> unresolved, bool seasonal});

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
    this.unassessedDangerZones,
    this.marketCurrencies,
    this.dangerRule,
    this.tradeDuties,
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
  final Set<String> unassessedDangerZones;
  final List<TradeDuty> tradeDuties;
  final Map<String, MarketCurrency> marketCurrencies;
  final DangerRule? dangerRule;

  RouteDanger assessDanger(
    Route route,
    String origin,
    String destination, {
    TradeSeason? season,
  }) {
    if (route.legs.isEmpty) return (stars: 0, unresolved: [], seasonal: false);
    final rule = dangerRule;
    var stars = 0;
    var seasonal = false;
    final unresolved = <String>[];
    for (final zone in [if (rule == null) origin, ...route.via, destination]) {
      final values = rule?.stars[zone];
      final name = zoneName(zone) ?? zone;
      if (unassessedDangerZones.contains(zone)) {
        unresolved.add('$name (Gefahrenlage ungeprüft)');
      } else if (values != null) {
        final varies = values.keys.any((key) => key != 'allYear');
        seasonal = seasonal || varies;
        if (varies && season == null) {
          unresolved.add('$name (Jahreszeit offen)');
        } else {
          stars += values[season?.name] ?? values['allYear'] ?? 0;
        }
      } else if (dangerZones.contains(zone)) {
        unresolved.add(name);
      }
    }
    return (stars: stars, unresolved: unresolved, seasonal: seasonal);
  }

  RoutePlan planRoute(
    Good good,
    String? destination, {
    String? from,
    String? marketId,
  }) {
    final origin = from ?? good.origins.firstOrNull?.zone;
    if (destination == null)
      return (
        status: RouteStatus.noDestination,
        options: [],
        blockedCrossings: [],
      );
    final stock =
        (good.localStock[marketId] ?? good.localStock[destination])?.status;
    if (good.notForSale || stock == StockStatus.procurementBlocked) {
      return (
        status: RouteStatus.unavailable,
        options: [],
        blockedCrossings: [],
      );
    }
    if (origin == null) {
      return (status: RouteStatus.noOrigin, options: [], blockedCrossings: []);
    }
    if (origin == destination) {
      if (stock == StockStatus.unavailable || stock == StockStatus.outOfStock) {
        return (
          status: RouteStatus.unavailable,
          options: [],
          blockedCrossings: [],
        );
      }
      return (
        status: RouteStatus.local,
        options: [(via: [], legs: [])],
        blockedCrossings: [],
      );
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
      final diagnosticPath = _shortest(
        good,
        origin,
        destination,
        allowClosed: true,
      );
      return (
        status: diagnosticPath == null
            ? RouteStatus.unmapped
            : RouteStatus.blocked,
        options: [],
        blockedCrossings: diagnosticPath == null
            ? []
            : crossingsFor(
                diagnosticPath,
                origin,
                destination,
              ).where((crossing) => crossing.border.closed).toList(),
      );
    }
    add(_shortest(good, origin, destination, only: 'land'));
    add(_shortest(good, origin, destination, only: 'sea'));
    final uncertain = {...dangerZones, ...unassessedDangerZones};
    if (uncertain.isNotEmpty &&
        (dangerRule != null || !uncertain.contains(origin)) &&
        !uncertain.contains(destination)) {
      add(_shortest(good, origin, destination, avoiding: uncertain));
    }
    if (good.availabilityRule != null) {
      add(_shortest(good, origin, destination, byAvailability: true));
    }
    return (
      status: RouteStatus.connected,
      options: options.values.toList(),
      blockedCrossings: [],
    );
  }

  Route? _shortest(
    Good good,
    String origin,
    String destination, {
    String? only,
    bool allowClosed = false,
    Set<String> avoiding = const {},
    bool byAvailability = false,
  }) {
    final pending =
        <
          String,
          ({int unknown, BigInt cost, List<String> zones, List<String> legs})
        >{origin: (unknown: 0, cost: BigInt.zero, zones: [], legs: [])};
    final visited = <String>{};
    while (pending.isNotEmpty) {
      final current = pending.entries.reduce(
        (a, b) =>
            a.value.unknown < b.value.unknown ||
                (a.value.unknown == b.value.unknown &&
                    a.value.cost <= b.value.cost)
            ? a
            : b,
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
            avoiding.contains(border.to) ||
            (only != null && border.type != only))
          continue;
        final isLand = border.type == 'land';
        final rate = byAvailability
            ? (isLand
                  ? good.availabilityRule!.landPenalty
                  : good.availabilityRule!.seaPenalty)
            : (isLand ? good.landRate : good.seaRate);
        final unknown = current.value.unknown + (rate == null ? 1 : 0);
        final cost = current.value.cost + BigInt.from(rate ?? 0);
        final previous = pending[border.to];
        if (previous == null ||
            unknown < previous.unknown ||
            (unknown == previous.unknown && cost < previous.cost)) {
          pending[border.to] = (
            unknown: unknown,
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

  String? zoneName(String? id) => id == null
      ? null
      : region(id)?.name ??
            countries
                .expand((country) => country.regions)
                .where((market) => market.zone == id)
                .firstOrNull
                ?.name;

  MarketCurrency? currencyAt(String? marketId) {
    final market = region(marketId);
    return market?.currency ?? marketCurrencies[market?.zone];
  }

  StockEvidence? stockAt(Good good, String? marketId) =>
      good.localStock[marketId] ?? good.localStock[region(marketId)?.zone];

  List<TradeCrossing> crossingsFor(Route route, String from, String to) {
    final zones = [from, ...route.via, to];
    return [
      for (final (index, type) in route.legs.indexed)
        (
          from: zones[index],
          border: tradeBorders[zones[index]]!.firstWhere(
            (border) => border.to == zones[index + 1] && border.type == type,
          ),
        ),
    ];
  }

  factory Catalog.parse(String json) {
    final root = _object(jsonDecode(json));
    if (root['schemaVersion'] != 1) {
      throw const FormatException(
        'Diese Schema-Version wird nicht unterstützt.',
      );
    }

    final regionIds = <String>{};
    final zoneIds = <String>{};
    final countryNames = <String>{};
    String? optionalLabel(Object? value) =>
        value == null ? null : _label(value);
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
        final zone = entry.containsKey('zone')
            ? optionalLabel(entry['zone'])
            : id;
        if (zone != null) zoneIds.add(zone);
        return (
          id: id,
          name: _label(entry['name']),
          zone: zone,
          period: optionalLabel(entry['period']),
          marketStatus: optionalLabel(entry['marketStatus']),
          duties: optionalLabel(entry['duties']),
          source: optionalLabel(entry['source']),
          currency: entry['currency'] == null
              ? null
              : _marketCurrency(_object(entry['currency'])),
        );
      }).toList();
      return (name: name, regions: regions);
    }).toList();

    String regionId(Object? value) {
      final id = _label(value);
      _require(
        zoneIds.contains(id),
        'Handelszone $id fehlt im Ortsverzeichnis.',
      );
      return id;
    }

    final routes = <(String, String), List<Route>>{};
    final routeSources = <(String, String, String), String>{};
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
      if (optionalLabel(entry['source']) case final source?) {
        final zones = [from, ...via, to];
        for (final (index, type) in legs.indexed) {
          routeSources[(zones[index], zones[index + 1], type)] = source;
        }
      }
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
        final source = optionalLabel(entry['source']);
        (tradeBorders[from] ??= []).add((
          to: to,
          type: type,
          closed: closed,
          source: source,
        ));
        (tradeBorders[to] ??= []).add((
          to: from,
          type: type,
          closed: closed,
          source: source,
        ));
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
            borders.add((
              to: next,
              type: type,
              closed: false,
              source: routeSources[(zones[index], next, type)],
            ));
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
      final qualityDetails = <String, QualityDetails>{};
      final configurations = <String>{};
      Set<String>? dimensions;
      final qualities = _list(entry, 'qualities', requiredItems: true).map((
        value,
      ) {
        final entry = _object(value);
        final name = _label(entry['name']);
        _require(qualityNames.add(name), 'Doppelte Qualität einer Ware.');
        final attributes = <String, String>{
          if (entry['attributes'] case final values?)
            for (final MapEntry(key: key, value: value) in _object(
              values,
            ).entries)
              _label(key): _label(value),
        };
        dimensions ??= attributes.keys.toSet();
        _require(
          dimensions!.length == attributes.length &&
              dimensions!.containsAll(attributes.keys),
          'Uneinheitliche Variantenmerkmale ($id).',
        );
        _require(
          attributes.isEmpty ||
              configurations.add(
                jsonEncode([
                  for (final dimension in dimensions!) attributes[dimension],
                ]),
              ),
          'Doppelte Merkmalskombination ($id).',
        );
        qualityDetails[name] = (
          attributes: attributes,
          source: optionalLabel(entry['source']),
          listPrice: entry['listPrice'] == null
              ? null
              : _listPrice(_object(entry['listPrice'])),
        );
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
            'outOfStock' => StockStatus.outOfStock,
            'procurementBlocked' => StockStatus.procurementBlocked,
            'production' => StockStatus.production,
            'distributed' =>
              _flag(proof['marketOffer'] ?? false)
                  ? StockStatus.market
                  : StockStatus.distributed,
            'market' => StockStatus.market,
            null =>
              _flag(proof['available'])
                  ? StockStatus.regular
                  : StockStatus.outOfStock,
            _ => throw const FormatException(
              'Ungültiger Verfügbarkeitsstatus.',
            ),
          };
          _require(
            regionIds.contains(id) || zoneIds.contains(id),
            'Unbekannter Ort oder unbekannte Handelszone im Bestandsbeleg ($id).',
          );
          localStock[id] = (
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
      final sourcePrices = entry['sourcePrices'] == null
          ? <SourcePrice>[]
          : _list(entry, 'sourcePrices', requiredItems: true).map((value) {
              final price = _object(value);
              return (
                amount: _number(price['amountMinor']),
                source: _label(price['source']),
                basis: _label(price['basis']),
              );
            }).toList();
      final disputed = _flag(entry['disputed'] ?? false);
      final preferredPrice = _flag(entry['preferredPrice'] ?? false);
      final decisionId = entry['decisionId'] == null
          ? null
          : _label(entry['decisionId']);
      _require(
        !disputed ||
            sourcePrices.map((price) => price.amount).toSet().length > 1,
        'Strittiger Preis ohne abweichende Quellenpreise ($id).',
      );
      _require(
        !preferredPrice ||
            (disputed &&
                decisionId != null &&
                entry['listPrice'] is Map &&
                sourcePrices.any(
                  (p) => p.amount == (entry['listPrice'] as Map)['amountMinor'],
                )),
        'Bevorzugter Streitpreis ohne belegten Listenpreis und Entscheidung ($id).',
      );
      final origin = entry['origin'] == null ? null : regionId(entry['origin']);
      final originZones = {if (origin != null) origin};
      final additionalOrigins = <OriginPrice>[];
      if (entry['origins'] != null) {
        for (final value in _list(entry, 'origins')) {
          final data = _object(value);
          final zone = regionId(data['zone']);
          _require(
            originZones.add(zone),
            'Doppelter Warenursprung ($id, $zone).',
          );
          final variants = <String, int>{};
          if (data['variantMinorByQuality'] case final values?) {
            for (final MapEntry(key: name, value: amount) in _object(
              values,
            ).entries) {
              _require(
                qualityNames.contains(name),
                'Unbekannte Qualität ($id, $name).',
              );
              variants[name] = _number(amount);
            }
          }
          additionalOrigins.add((
            zone: zone,
            amount: _optionalNumber(data['baseMinor']),
            variants: variants,
            listDivisor: data['listDivisor'] == null
                ? null
                : _number(data['listDivisor'], minimum: 2),
            source: _label(data['source']),
          ));
        }
      }
      final offerMeasure = entry['offerMeasure'] == null
          ? null
          : _object(entry['offerMeasure']);
      _require(
        offerMeasure == null || entry['listPrice'] != null,
        'Bezugswert ohne Listenpreis ($id).',
      );
      return Good(
        weaponKind: entry['weaponKind'] == null
            ? null
            : WeaponKind.values
                      .where((kind) => kind.name == entry['weaponKind'])
                      .firstOrNull ??
                  (throw FormatException('Unbekannter Waffentyp ($id).')),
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
        origin: origin,
        additionalOrigins: additionalOrigins,
        listPrice: switch (entry['listPrice']) {
          final Map<String, dynamic> price => _listPrice(price),
          null => null,
          _ => throw const FormatException('Ungültiger Listenpreis.'),
        },
        base: _optionalNumber(entry['baseMinor']),
        landRate: _optionalNumber(entry['landBps']),
        seaRate: _optionalNumber(entry['seaBps']),
        source: _label(entry['source']),
        qualities: qualities,
        qualityDetails: qualityDetails,
        sourcePrices: sourcePrices,
        disputed: disputed,
        preferredPrice: preferredPrice,
        decisionId: decisionId,
        offerMeasure: offerMeasure == null
            ? null
            : (
                label: _label(offerMeasure['label']),
                purchaseUnit: _label(offerMeasure['purchaseUnit']),
              ),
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
    final danger = root['dangerRule'] == null
        ? null
        : _object(root['dangerRule']);
    final duties = <TradeDuty>[];
    if (root.containsKey('tradeDuties')) {
      for (final value in _list(root, 'tradeDuties')) {
        final entry = _object(value);
        final market = optionalLabel(entry['market']);
        final from = entry['from'] == null ? null : regionId(entry['from']);
        final to = entry['to'] == null ? null : regionId(entry['to']);
        final type = optionalLabel(entry['type']);
        final crossing = from == null || to == null || type == null
            ? null
            : (from, to, type);
        _require(
          market != null
              ? regionIds.contains(market) &&
                    from == null &&
                    to == null &&
                    type == null
              : crossing != null &&
                    (tradeBorders[from]?.any(
                          (border) =>
                              border.to == to &&
                              border.type == type &&
                              !border.closed,
                        ) ??
                        false),
          'Eine Abgabe braucht einen bekannten Markt oder einen offenen gerichteten Übergang.',
        );
        final amount = _optionalNumber(entry['amountMinor']);
        final maximum = _optionalNumber(entry['maximumMinor']);
        final minimumRate = _optionalNumber(entry['minimumBps']);
        final maximumRate = _optionalNumber(entry['maximumBps']);
        final hasRate = minimumRate != null || maximumRate != null;
        _require(
          (maximum == null || (amount != null && maximum >= amount)) &&
              (!hasRate ||
                  (amount == null &&
                      maximum == null &&
                      minimumRate != null &&
                      maximumRate != null &&
                      maximumRate >= minimumRate)),
          'Ungültige Abgabenspanne.',
        );
        duties.add((
          label: _label(entry['label']),
          source: _label(entry['source']),
          amountMinor: amount,
          maximumMinor: maximum,
          rateBps: minimumRate == null ? null : (minimumRate, maximumRate!),
          currency: hasRate ? '' : _label(entry['currency']),
          market: market,
          crossing: crossing,
        ));
      }
    }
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
      root.containsKey('unassessedDangerZones')
          ? _list(root, 'unassessedDangerZones').map(regionId).toSet()
          : const {},
      {
        if (root['marketCurrencies'] case final markets?)
          for (final MapEntry(key: id, value: value) in _object(
            markets,
          ).entries)
            regionId(id): _marketCurrency(_object(value)),
      },
      danger == null
          ? null
          : (
              source: _label(danger['source']),
              stars: {
                for (final MapEntry(key: zone, value: values) in _object(
                  danger['stars'],
                ).entries)
                  regionId(zone): {
                    for (final MapEntry(key: season, value: stars) in _object(
                      values,
                    ).entries)
                      _dangerSeason(season): _number(stars),
                  },
              },
            ),
      duties,
    );
  }
}

String _dangerSeason(String season) {
  _require(
    season == 'allYear' ||
        TradeSeason.values.any((value) => value.name == season),
    'Ungültige Jahreszeit einer Gefahrenzone.',
  );
  return season;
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
    this.additionalOrigins = const [],
    this.listPrice,
    required this.base,
    required this.landRate,
    required this.seaRate,
    required this.source,
    required this.qualities,
    this.qualityDetails = const {},
    this.localStock = const {},
    this.availabilityRule,
    this.sourcePrices = const [],
    this.disputed = false,
    this.preferredPrice = false,
    this.decisionId,
    this.offerMeasure,
    this.weaponKind,
  });

  final String id, name, category, unit, currency, source;
  final String? origin;
  final List<OriginPrice> additionalOrigins;
  final String? section, purchaseNote;
  final bool notForSale;
  final ListPrice? listPrice;
  final List<String> aliases;
  final int? base;
  final int? landRate, seaRate;
  final List<Quality> qualities;
  final Map<String, QualityDetails> qualityDetails;
  final Map<String, StockEvidence> localStock;
  final AvailabilityRule? availabilityRule;
  final List<SourcePrice> sourcePrices;
  final bool disputed;
  final bool preferredPrice;
  bool get unresolvedPriceConflict => disputed && !preferredPrice;
  final String? decisionId;
  final OfferMeasure? offerMeasure;
  final WeaponKind? weaponKind;

  Quality get defaultQuality => qualities.firstWhere(
    (quality) =>
        quality.factor == 10000 && quality.variant == null && !quality.minimum,
    orElse: () => qualities.first,
  );

  List<OriginPrice> get origins => [
    if (origin case final zone?)
      (
        zone: zone,
        amount: base,
        listDivisor: null,
        variants: {
          for (final quality in qualities)
            if (quality.variant case final amount?) quality.name: amount,
        },
        source: source,
      ),
    ...additionalOrigins,
  ];

  bool matches(String query) {
    final terms = searchKey(query).trim().split(RegExp(r'\s+'));
    final searchable = searchKey(
      [name, category, if (section != null) section!, ...aliases].join(' '),
    );
    return terms.every(searchable.contains);
  }
}

String searchKey(String value) => value
    .toLowerCase()
    .replaceAll('ä', 'ae')
    .replaceAll('ö', 'oe')
    .replaceAll('ü', 'ue')
    .replaceAll('ß', 'ss')
    .replaceAll('ô', 'o')
    .replaceAll('é', 'e')
    .replaceAll('’', "'");

MarketCurrency _marketCurrency(Map<String, dynamic> entry) {
  final names = <String>{};
  final coins =
      _list(entry, 'coins', requiredItems: true).map((value) {
        final coin = _object(value);
        final name = _label(coin['name']);
        _require(names.add(name), 'Doppelte Marktwährung ($name).');
        return (
          name: name,
          silverHundredths: coin['silverHundredths'] == null
              ? null
              : _number(coin['silverHundredths'], minimum: 1),
        );
      }).toList()..sort(
        (a, b) => (b.silverHundredths ?? 0).compareTo(a.silverHundredths ?? 0),
      );
  return (coins: coins, source: _label(entry['source']));
}

ListPrice _listPrice(Map<String, dynamic> price) {
  final amount = _number(price['amountMinor']);
  final maximum = _optionalNumber(price['maximumMinor']);
  final minimum = _flag(price['minimum'] ?? false);
  final upperBound = _flag(price['upperBound'] ?? false);
  _require(
    (!upperBound || !minimum) &&
        (maximum == null || (!minimum && !upperBound)) &&
        (maximum == null || maximum >= amount),
    'Ungültige Listenpreisspanne oder Preisgrenze.',
  );
  return (
    amount: amount,
    maximum: maximum,
    minimum: minimum,
    upperBound: upperBound,
    approximate: _flag(price['approximate'] ?? false),
    basis: _label(price['basis']),
    appliesQuality: _flag(price['appliesQuality'] ?? false),
  );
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
