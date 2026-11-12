import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart' hide Route;
import 'package:flutter_localizations/flutter_localizations.dart';

import 'bargaining.dart';
import 'basket.dart';
import 'catalog.dart';
import 'catalog_store.dart';
import 'market_money.dart';
import 'pricing.dart';
import 'trade_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TradeApp());
}

class TradeApp extends StatefulWidget {
  const TradeApp({super.key, this.store, this.pick = pickCatalog});

  final CatalogStore? store;
  final Future<XFile?> Function() pick;

  @override
  State<TradeApp> createState() => _TradeAppState();
}

class _TradeAppState extends State<TradeApp> {
  late final Future<void> _startup;
  late final CatalogStore _store;
  late Catalog _demo;
  late Catalog _catalog;
  bool _imported = false;
  bool _recovered = false;
  bool _dark = false;
  bool _busy = false;
  String? _country;
  String? _region;
  String _query = '';
  String? _category;
  String? _section;
  bool _verifiedOnly = false;
  List<String> _recentCountries = [];
  final _baskets = <String?, Map<BasketItem, int>>{};
  Good? _good;
  Future<void> _settingsWrites = Future.value();

  @override
  void initState() {
    super.initState();
    _startup = _load();
  }

  Future<void> _load() async {
    _store = widget.store ?? await CatalogStore.open();
    _demo = await _store.demo();
    _catalog = _demo;
    try {
      final imported = await _store.imported();
      if (imported != null) {
        _catalog = imported;
        _imported = true;
      }
    } on FormatException {
      _recovered = true;
    } on IOException {
      _recovered = true;
    }
    final settings = await _store.settings();
    if (!mounted) return;
    setState(() {
      _dark = settings.dark;
      _recentCountries = settings.recentCountries;
      if (!_recovered) _restoreLocation(settings.country, settings.region);
    });
  }

  void _restoreLocation(String? countryName, String? regionId) {
    _country = null;
    _region = null;
    for (final country in _catalog.countries) {
      if (country.name != countryName) continue;
      if (regionId != null &&
          !country.regions.any((region) => region.id == regionId))
        return;
      _country = country.name;
      _region =
          regionId ??
          (country.regions.length == 1 ? country.regions.single.id : null);
      return;
    }
  }

  void _saveSettings(ScaffoldMessengerState messenger) {
    final dark = _dark;
    final country = _country;
    final region = _region;
    final recentCountries = _recentCountries;
    _settingsWrites = _settingsWrites.then((_) async {
      try {
        await _store.saveSettings(
          dark,
          country,
          region,
          recentCountries: recentCountries,
        );
      } on IOException {
        if (messenger.mounted) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Einstellungen konnten nicht gespeichert werden.'),
            ),
          );
        }
      }
    });
  }

  Future<void> _changeCatalog(
    BuildContext context, {
    required bool demo,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final Catalog next;
      if (demo) {
        await _store.useDemo();
        next = _demo;
      } else {
        final file = await widget.pick();
        if (file == null) return;
        next = await _store.import(file);
      }
      if (!mounted) return;
      setState(() {
        _catalog = next;
        _imported = !demo;
        _recovered = false;
        _query = '';
        _category = null;
        _section = null;
        _verifiedOnly = false;
        _baskets.clear();
        _good = null;
        _restoreLocation(_country, _region);
      });
      _saveSettings(messenger);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Aktiv · ${next.name} · Version ${next.version}'),
        ),
      );
    } on FormatException catch (error) {
      final message = error.source == null
          ? error.message
          : 'Die Datei enthält kein gültiges JSON oder UTF-8.';
      messenger.showSnackBar(
        SnackBar(content: Text('Import fehlgeschlagen. $message')),
      );
    } on Exception {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            demo
                ? 'Der Beispielkatalog konnte nicht aktiviert werden.'
                : 'Das Katalogpaket konnte nicht gelesen oder gespeichert werden.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Phexens Waage',
    locale: const Locale('de'),
    supportedLocales: const [Locale('de')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: tradeTheme(Brightness.light),
    darkTheme: tradeTheme(Brightness.dark),
    themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
    home: FutureBuilder<void>(
      future: _startup,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('Der Beispielkatalog konnte nicht geladen werden.'),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return _home(context);
      },
    ),
  );

  Widget _home(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    final regions = _catalog.countries
        .where((country) => country.name == _country)
        .expand((country) => country.regions)
        .toList();
    final countryNames =
        _catalog.countries.map((country) => country.name).toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final countries = {
      ..._recentCountries.where(countryNames.contains),
      ...countryNames,
    };
    final sections =
        _catalog.goods
            .map((good) => good.section)
            .whereType<String>()
            .toSet()
            .toList()
          ..sort();
    final goodsInSection = _catalog.goods.where(
      (good) => _section == null || good.section == _section,
    );
    final categories =
        goodsInSection.map((good) => good.category).toSet().toList()..sort();
    final goods =
        goodsInSection
            .where(
              (good) =>
                  (_category == null || good.category == _category) &&
                  (!_verifiedOnly ||
                      good.localStock[_region]?.status == StockStatus.regular ||
                      good.localStock[_region]?.status == StockStatus.rare) &&
                  good.matches(_query),
            )
            .toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
    final hasRegionalEvidence =
        _region != null &&
        _catalog.goods.any((good) => good.localStock.containsKey(_region));
    final basket = _baskets[_region] ??= {};
    Future<void> openBasket() async {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => BasketPage(
            items: basket,
            market: _catalog.region(_region)?.name,
            marketCurrency: _catalog.marketCurrencies[_region],
          ),
        ),
      );
      if (mounted) setState(() {});
    }

    void addToBasket(BasketItem item) {
      setState(
        () =>
            basket.update(item, (quantity) => quantity + 1, ifAbsent: () => 1),
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text('${item.name} im Warenkorb'),
          action: SnackBarAction(label: 'Öffnen', onPressed: openBasket),
        ),
      );
    }

    final catalogLabel = '${_catalog.name} · Version ${_catalog.version}';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Phexens Waage'),
        actions: [
          IconButton(
            tooltip: 'Warenkorb',
            icon: Badge(
              isLabelVisible: basket.isNotEmpty,
              label: Text(
                '${basket.values.fold(0, (sum, count) => sum + count)}',
              ),
              child: const Icon(Icons.shopping_basket_outlined),
            ),
            onPressed: openBasket,
          ),
          Tooltip(
            message: _dark
                ? 'Zum Aventurischen Handelsbuch wechseln'
                : 'Zur Münzmeistergilde wechseln',
            child: Switch(
              value: _dark,
              thumbIcon: WidgetStatePropertyAll(
                Icon(
                  _dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                ),
              ),
              onChanged: _busy
                  ? null
                  : (value) {
                      setState(() => _dark = value);
                      _saveSettings(messenger);
                    },
            ),
          ),
          if (_catalog.pricePages.isNotEmpty)
            IconButton(
              tooltip: 'Listenpreise',
              icon: const Icon(Icons.menu_book_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _PriceRegister(pages: _catalog.pricePages),
                ),
              ),
            ),
          PopupMenuButton<String>(
            tooltip: 'Einstellungen',
            icon: const Icon(Icons.settings_outlined),
            enabled: !_busy,
            onSelected: (action) {
              switch (action) {
                case 'import':
                  _changeCatalog(context, demo: false);
                case 'demo':
                  _changeCatalog(context, demo: true);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(enabled: false, child: Text(catalogLabel)),
              const PopupMenuItem(
                value: 'import',
                child: Text('Katalogpaket importieren'),
              ),
              PopupMenuItem(
                value: 'demo',
                enabled: _imported || _recovered,
                child: const Text('Beispielkatalog verwenden'),
              ),
            ],
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final split = !Platform.isAndroid && constraints.maxWidth >= 780;
          final countryField = _choice(
            context: context,
            key: const ValueKey('country'),
            label: 'Land',
            value: _country,
            choices: [
              for (final country in countries)
                (
                  country,
                  _recentCountries.contains(country) && country != _country
                      ? '$country · zuletzt gewählt'
                      : country,
                ),
            ],
            onChanged: (country) {
              final choices = _catalog.countries
                  .firstWhere((entry) => entry.name == country)
                  .regions;
              setState(() {
                _country = country;
                _recentCountries = [
                  country,
                  ..._recentCountries.where((old) => old != country),
                ].take(5).toList();
                _region = choices.length == 1 ? choices.single.id : null;
                _verifiedOnly = false;
              });
              _saveSettings(messenger);
            },
          );
          final regionField = regions.length == 1
              ? InputDecorator(
                  decoration: const InputDecoration(labelText: 'Region'),
                  child: Text(
                    regions.single.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                )
              : _choice(
                  context: context,
                  key: const ValueKey('region'),
                  label: 'Region',
                  value: _region,
                  choices: [
                    for (final region in regions) (region.id, region.name),
                  ],
                  onChanged: regions.length < 2
                      ? null
                      : (region) {
                          setState(() {
                            _region = region;
                            _verifiedOnly = false;
                          });
                          _saveSettings(messenger);
                        },
                );
          Widget buildGood(BuildContext context, int index) {
            final good = goods[index];
            final stock = good.localStock[_region];
            return ListTile(
              title: Text(good.name),
              subtitle: Text(
                '${good.category} · ${good.unit}'
                '${good.notForSale
                    ? '\nUnverkäuflich laut Quelle'
                    : stock == null
                    ? ''
                    : '\n${stock.status.label}'}',
              ),
              selected: split && _good == good,
              selectedTileColor: Theme.of(
                context,
              ).colorScheme.secondaryContainer,
              trailing: split ? null : const Icon(Icons.chevron_right),
              onTap: () {
                if (split) {
                  setState(() => _good = good);
                } else {
                  final catalog = _catalog;
                  final region = _region;
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(
                          title: const Text('Warendetails'),
                          actions: [
                            IconButton(
                              tooltip: 'Warenkorb',
                              icon: const Icon(Icons.shopping_basket_outlined),
                              onPressed: openBasket,
                            ),
                          ],
                        ),
                        body: GoodDetails(
                          catalog: catalog,
                          good: good,
                          region: region,
                          onAdd: addToBasket,
                        ),
                      ),
                    ),
                  );
                }
              },
            );
          }

          final searchControls = Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextFormField(
                  key: ObjectKey(_catalog),
                  initialValue: _query,
                  decoration: const InputDecoration(
                    labelText: 'Ware suchen',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 12),
                if (sections.isNotEmpty) ...[
                  _choice(
                    context: context,
                    label: 'Bereich',
                    value: _section ?? '',
                    choices: [
                      ('', 'Alle Bereiche'),
                      for (final section in sections) (section, section),
                    ],
                    onChanged: (value) => setState(() {
                      _section = value.isEmpty ? null : value;
                      _category = null;
                    }),
                  ),
                  const SizedBox(height: 8),
                ],
                _choice(
                  context: context,
                  label: 'Warengruppe',
                  value: _category ?? '',
                  choices: [
                    ('', 'Alle Warengruppen'),
                    for (final item in categories) (item, item),
                  ],
                  onChanged: (value) =>
                      setState(() => _category = value.isEmpty ? null : value),
                ),
                if (hasRegionalEvidence)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilterChip(
                      label: const Text('Nur belegt erhältlich'),
                      selected: _verifiedOnly,
                      onSelected: (value) =>
                          setState(() => _verifiedOnly = value),
                    ),
                  ),
              ],
            ),
          );
          const empty = Center(child: Text('Keine passenden Waren.'));
          final marketControls = Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LedgerHeading(
                  catalogLabel: _catalog.synthetic
                      ? 'DEMO · $catalogLabel'
                      : catalogLabel,
                ),
                const SizedBox(height: 16),
                if (constraints.maxWidth < 430) ...[
                  countryField,
                  const SizedBox(height: 8),
                  regionField,
                ] else
                  Row(
                    children: [
                      Expanded(child: countryField),
                      const SizedBox(width: 12),
                      Expanded(child: regionField),
                    ],
                  ),
              ],
            ),
          );
          final list = split
              ? Column(
                  children: [
                    searchControls,
                    Expanded(
                      child: goods.isEmpty
                          ? empty
                          : ListView.separated(
                              itemCount: goods.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: buildGood,
                            ),
                    ),
                  ],
                )
              : CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: marketControls),
                    SliverToBoxAdapter(child: searchControls),
                    if (goods.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: empty,
                      )
                    else
                      SliverList.separated(
                        itemCount: goods.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: buildGood,
                      ),
                  ],
                );
          return AbsorbPointer(
            absorbing: _busy,
            child: Column(
              children: [
                if (_busy) const LinearProgressIndicator(),
                if (_recovered)
                  const ListTile(
                    leading: Icon(Icons.warning_amber),
                    title: Text(
                      'Gespeicherter Katalog unlesbar. Beispielkatalog aktiv.',
                    ),
                  ),
                if (split) marketControls,
                if (split) const Divider(height: 1),
                Expanded(
                  child: split
                      ? Row(
                          children: [
                            Expanded(flex: 2, child: list),
                            const VerticalDivider(width: 1),
                            Expanded(
                              flex: 3,
                              child: _good == null
                                  ? const Center(
                                      child: Text(
                                        'Wähle eine Ware aus dem Handelsbuch.',
                                      ),
                                    )
                                  : GoodDetails(
                                      key: ObjectKey(_good),
                                      catalog: _catalog,
                                      good: _good!,
                                      region: _region,
                                      onAdd: addToBasket,
                                    ),
                            ),
                          ],
                        )
                      : list,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

Widget _choice({
  required BuildContext context,
  Key? key,
  required String label,
  required String? value,
  required List<(String, String)> choices,
  required ValueChanged<String>? onChanged,
}) {
  final colors = Theme.of(context).colorScheme;
  return DropdownButtonFormField<String>(
    // Rebuild the form field when its initial selection changes externally.
    key: ValueKey((key, label, value, colors.brightness)),
    dropdownColor: colors.surfaceContainerHigh,
    style: Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(color: colors.onSurface),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final (id, name) in choices)
        DropdownMenuItem(
          value: id,
          child: Text(name, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: onChanged == null
        ? null
        : (value) {
            if (value != null) onChanged(value);
          },
  );
}

class GoodDetails extends StatefulWidget {
  const GoodDetails({
    super.key,
    required this.catalog,
    required this.good,
    required this.region,
    this.onAdd,
  });

  final Catalog catalog;
  final Good good;
  final String? region;
  final ValueChanged<BasketItem>? onAdd;

  @override
  State<GoodDetails> createState() => _GoodDetailsState();
}

class _GoodDetailsState extends State<GoodDetails> {
  String? _quality;
  int _routeIndex = 0;

  @override
  void didUpdateWidget(covariant GoodDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.region != widget.region) _routeIndex = 0;
  }

  @override
  Widget build(BuildContext context) {
    final good = widget.good;
    final catalog = widget.catalog;
    final region = widget.region;
    final quality = good.qualities.firstWhere(
      (entry) => entry.name == _quality,
      orElse: () => good.qualities.firstWhere(
        (entry) =>
            entry.factor == 10000 && entry.variant == null && !entry.minimum,
        orElse: () => good.qualities.first,
      ),
    );
    final plan = catalog.planRoute(good, region);
    List<String> dangers(Route route) => route.legs.isEmpty
        ? []
        : [good.origin, ...route.via, region]
              .whereType<String>()
              .where(catalog.dangerZones.contains)
              .map((id) => catalog.region(id)!.name)
              .toList();
    final options = [
      for (final (index, route) in plan.options.indexed)
        (
          index: index,
          quote: Quote(good, quality, route),
          dangers: dangers(route),
        ),
    ];
    options.sort((a, b) {
      final left = a.dangers.isEmpty && !a.quote.minimum ? a.quote.total : null;
      final right = b.dangers.isEmpty && !b.quote.minimum
          ? b.quote.total
          : null;
      final order = left == null
          ? (right == null ? 0 : 1)
          : (right == null ? -1 : left.compareTo(right));
      return order == 0 ? a.index.compareTo(b.index) : order;
    });
    final selected = options.isEmpty ? null : options[_routeIndex];
    final quote = selected?.quote ?? Quote(good, quality, null);
    final route = quote.route;
    final total = quote.total;
    final chosen = quote.chosenBase;
    final reference = quote.referenceBase;
    final alternative = quote.alternative;
    final originName = catalog.region(good.origin)?.name;
    final targetName = catalog.region(region)?.name;
    final minimum = quote.minimum ? 'ab ' : '';
    final dangerZones = selected?.dangers ?? const <String>[];
    final preliminary = total != null && dangerZones.isNotEmpty;
    final routeMessage = switch (plan.status) {
      RouteStatus.noDestination => 'Wähle zuerst Land und Region.',
      RouteStatus.noOrigin => 'Für die Ware ist kein Ursprung belegt.',
      RouteStatus.blocked =>
        'Die erfassten Verbindungen zum Ziel führen über eine Handelssperre.',
      RouteStatus.unmapped =>
        'Im erfassten Grenznetz fehlt eine Verbindung zum Ziel.',
      RouteStatus.unavailable =>
        'Diese Ware ist am gewählten Markt laut Quelle nicht erhältlich.',
      RouteStatus.local || RouteStatus.connected => null,
    };
    final stock = good.localStock[region];
    final chance = quote.merchantChance;
    final market = catalog.marketCurrencies[region];
    final coin = localCoin(market, good.currency);
    String marketAmount(BigInt amount) => coin == null
        ? quote.formatTotal(amount)
        : localAmount(amount, good.currency, coin);
    String listedAmount(ListPrice price) {
      final start = marketAmount(quote.listAmount(price.amount, price));
      final end = price.maximum;
      return '${quote.listMinimum(price) ? 'ab ' : ''}$start'
          '${end == null ? '' : ' bis ${marketAmount(quote.listAmount(end, price))}'}';
    }

    final list = good.listPrice;
    final listReference =
        !good.disputed &&
            good.sourcePrices.isEmpty &&
            list != null &&
            list.maximum == null &&
            !quote.listMinimum(list)
        ? quote.listAmount(list.amount, list)
        : null;
    final regionalOffer = switch ((stock?.priceFactorBps, listReference)) {
      (final int factor, final BigInt price) =>
        price * BigInt.from(factor) ~/ BigInt.from(10000),
      _ => null,
    };
    final referencePrice = total ?? regionalOffer ?? listReference;
    final referenceStatus = preliminary
        ? 'Zwischenpreis ohne Gefahrenzuschlag'
        : total != null && quote.minimum
        ? 'Untergrenze'
        : total == null && regionalOffer != null
        ? 'Bedingtes Angebot bei einem spezialisierten Händler'
        : total == null && listReference != null
        ? 'Listenpreis'
        : null;
    final canTrade =
        !good.notForSale && stock?.status != StockStatus.unavailable;
    final details = ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(good.category, style: Theme.of(context).textTheme.labelLarge),
        Text(good.name, style: Theme.of(context).textTheme.headlineMedium),
        if (targetName != null) Text('Zielregion · $targetName'),
        const SizedBox(height: 16),
        if (good.qualities.length > 1) ...[
          _choice(
            context: context,
            label: 'Qualität',
            value: quality.name,
            choices: [
              for (final entry in good.qualities) (entry.name, entry.name),
            ],
            onChanged: (value) => setState(() {
              _quality = value;
              _routeIndex = 0;
            }),
          ),
          const SizedBox(height: 16),
        ] else
          Text('Qualität · ${quality.name}'),
        if (good.purchaseNote case final note?) ...[
          const SizedBox(height: 8),
          Text(note),
        ],
        Card(
          color: preliminary
              ? Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xff503621)
                    : const Color(0xffffe1b0)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  good.notForSale
                      ? 'Unverkäuflich laut Quelle'
                      : total != null
                      ? preliminary
                            ? 'Zwischenpreis ohne Gefahrenzuschlag'
                            : 'Berechneter Preis'
                      : good.disputed
                      ? 'Strittiger Preis'
                      : good.sourcePrices.isNotEmpty
                      ? 'Quellenpreise'
                      : good.listPrice != null
                      ? 'Listenpreis'
                      : 'Preis offen',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                if (total != null)
                  Text(
                    '$minimum${marketAmount(total)} je ${good.unit}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  )
                else if (good.sourcePrices.isNotEmpty) ...[
                  for (final price in good.sourcePrices) ...[
                    Text(
                      '${marketAmount(BigInt.from(price.amount) * BigInt.from(100000000))} je ${good.unit}',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(price.source),
                    Text(price.basis),
                    if (coin != null)
                      Text('Quelle · ${quote.formatMinor(price.amount)}'),
                  ],
                ] else if (good.listPrice case final listed?) ...[
                  Text(
                    '${listedAmount(listed)} je ${good.unit}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(listed.basis),
                  if (coin != null)
                    Text('Quellwährung · ${quote.formatListPrice(listed)}'),
                ],
                if (total == null) ...[
                  if (routeMessage != null) Text(routeMessage),
                  if (chosen == null && good.origin != null)
                    const Text(
                      'Für diese Ausführung fehlt ein belegter Ursprungspreis.',
                    ),
                  if (chosen != null && !good.disputed)
                    Text(
                      'Preis am Ursprung · $minimum${quote.formatBase(chosen)} je ${good.unit}',
                    ),
                ],
              ],
            ),
          ),
        ),
        if (region != null) ...[
          const SizedBox(height: 8),
          Text(
            stock == null ? 'Bestand am Ziel unbekannt' : stock.status.label,
          ),
          if (regionalOffer != null)
            Text(
              'Beim spezialisierten Händler · ${marketAmount(regionalOffer)} je ${good.unit}',
            ),
          if (chance != null)
            Text(
              'Händlerchance im Grundmodell · $chance %${dangerZones.isEmpty ? '' : ' vor Gefahr'}',
            ),
        ],
        if (options.length > 1)
          ExpansionTile(
            title: Text('Handelswege (${options.length})'),
            children: [
              for (final (index, option) in options.indexed)
                ListTile(
                  selected: index == _routeIndex,
                  leading: Icon(
                    index == _routeIndex
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                  ),
                  title: Text(
                    '${option.quote.land} Land / ${option.quote.sea} See'
                    '${option.quote.route!.via.isEmpty ? '' : ' · über ${option.quote.route!.via.map((id) => catalog.region(id)!.name).join(' → ')}'}',
                  ),
                  subtitle: Text(
                    [
                      if (option.quote.total case final price?)
                        '$minimum${marketAmount(price)}${option.dangers.isEmpty ? '' : ' vor Gefahr'}'
                      else
                        'Preis offen',
                      if (option.quote.merchantChance case final probability?)
                        'Händlerchance $probability %${option.dangers.isEmpty ? '' : ' vor Gefahr'}'
                      else
                        'Händlerchance unbekannt',
                    ].join('\n'),
                  ),
                  onTap: () => setState(() => _routeIndex = index),
                ),
            ],
          ),
        ExpansionTile(
          title: const Text('Rechenweg'),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (originName != null) Text('Ursprung · $originName'),
            Text('Beleg · ${good.source}'),
            if (coin != null && market != null) ...[
              Text(
                'Umrechnung · ${coin.name} = ${formatDecimal(BigInt.from(coin.silverHundredths), 2)} S',
              ),
              Text('Währungsbeleg · ${market.source}'),
            ],
            if (good.listPrice?.appliesQuality == true)
              Text('Listenpreis × Qualitätsfaktor ${quote.formatFactor()}'),
            if (stock != null) Text('Bestandsbeleg · ${stock.source}'),
            if (stock?.priceFactorBps case final factor?)
              Text(
                'Bedingtes Angebot · Listenpreis × ${formatDecimal(BigInt.from(factor), 4)}',
              ),
            if (chance != null)
              Text('Händlerchance · ${good.availabilityRule!.source}'),
            if (good.base case final base?)
              Text(
                'Einfacher Ursprungspreis · ${quote.formatMinor(base)} je ${good.unit}',
              ),
            if (quality.variant case final variant?)
              Text('Konkreter Variantenpreis · ${quote.formatMinor(variant)}'),
            if (reference != null &&
                (quality.variant == null ||
                    reference != chosen ||
                    quality.minimum))
              Text(
                'Qualitätsfaktor · × ${quote.formatFactor()} → ${quality.minimum ? 'ab ' : ''}${quote.formatBase(reference)}',
              ),
            if (route != null) ...[
              Text(
                route.legs.isEmpty
                    ? 'Lokaler Bezug · $originName'
                    : '${stock?.status == StockStatus.regular ? 'Route' : 'Möglicher Beschaffungsweg'} · ${[originName, ...route.via.map((id) => catalog.region(id)!.name), targetName].join(' → ')}',
              ),
              Text(
                'Land · ${quote.land} × ${quote.formatPercent(BigInt.from(good.landRate))}',
              ),
              Text(
                'See · ${quote.sea} × ${quote.formatPercent(BigInt.from(good.seaRate))}',
              ),
              if (dangerZones.isNotEmpty)
                Text(
                  'Gefahrenzuschlag offen · ${dangerZones.join(', ')}. '
                  'Die genaue Anwendung hängt von der Zone und gegebenenfalls der Jahreszeit ab.',
                ),
              if (total != null)
                Text(
                  '${quote.formatBase(chosen!)} × (1 + ${quote.formatPercent(quote.surcharge)}) = $minimum${quote.formatTotal(total)}',
                ),
            ],
            if (alternative != null)
              Text(
                'Vergleichspreis mit Qualitätsfaktor · ${quality.minimum ? 'ab ' : ''}${quote.formatTotal(alternative)}',
              ),
          ],
        ),
      ],
    );
    return Column(
      children: [
        Expanded(child: details),
        const Divider(height: 1),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.balance),
                    label: const Text('Feilschen'),
                    onPressed: !canTrade
                        ? null
                        : () => showDialog<void>(
                            context: context,
                            builder: (_) => BargainingDialog(
                              subject: good.name,
                              market: market,
                              currency: good.currency,
                              unit: good.unit,
                              reference: referencePrice,
                              referenceStatus: referenceStatus,
                            ),
                          ),
                  ),
                  if (widget.onAdd != null)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add_shopping_cart),
                      label: const Text('In den Warenkorb'),
                      onPressed: !canTrade
                          ? null
                          : () => widget.onAdd!((
                              name: good.name,
                              quality: quality.name,
                              unit: good.unit,
                              currency: good.currency,
                              reference: total != null && quote.minimum
                                  ? null
                                  : referencePrice,
                              status: referenceStatus,
                            )),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LedgerHeading extends StatelessWidget {
  const _LedgerHeading({required this.catalogLabel});

  final String catalogLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brass = colors.tertiary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        border: Border.all(color: brass),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: brass.withAlpha(110)),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/waage.png',
                width: 48,
                height: 48,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Warenverzeichnis',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 19,
                      color: colors.onSurface,
                    ),
                  ),
                  Text(
                    catalogLabel,
                    style: theme.textTheme.bodySmall?.copyWith(color: brass),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceRegister extends StatefulWidget {
  const _PriceRegister({required this.pages});

  final List<PricePage> pages;

  @override
  State<_PriceRegister> createState() => _PriceRegisterState();
}

class _PriceRegisterState extends State<_PriceRegister> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final pages = widget.pages.where((page) {
      return _query.isEmpty ||
          '${page.source} ${page.lines.join(' ')}'.toLowerCase().contains(
            _query,
          );
    }).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Listenpreise')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'In Preislisten suchen',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: pages.isEmpty
                ? const Center(child: Text('Keine passende Fundstelle.'))
                : ListView.builder(
                    itemCount: pages.length,
                    itemBuilder: (context, index) {
                      final page = pages[index];
                      final label = '${page.source} · PDF-Seite ${page.page}';
                      return Card(
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: ListTile(
                          leading: const Icon(Icons.menu_book_outlined),
                          title: Text(
                            label,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),

                          subtitle: _query.isEmpty
                              ? null
                              : Text(
                                  page.lines
                                      .firstWhere(
                                        (line) =>
                                            line.toLowerCase().contains(_query),
                                        orElse: () => '',
                                      )
                                      .trim(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => Scaffold(
                                appBar: AppBar(title: Text(label)),
                                body: ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: page.lines.length,
                                  separatorBuilder: (_, _) =>
                                      const Divider(height: 12),
                                  itemBuilder: (context, index) => DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: index.isEven
                                          ? Theme.of(
                                              context,
                                            ).colorScheme.surfaceContainerHigh
                                          : null,
                                      border: Border(
                                        left: BorderSide(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.tertiary,
                                        ),
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      child: SelectableText(
                                        page.lines[index].trim().replaceAll(
                                          RegExp(r' {4,}'),
                                          '  ·  ',
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
