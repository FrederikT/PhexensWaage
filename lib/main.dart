import 'dart:async';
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
import 'weapon_crafting.dart';
import 'weapon_crafting_editor.dart';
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
  bool _previewing = false;
  String? _country;
  String? _region;
  final _marketCoins = <String, String>{};
  final _favorites = <String>{};
  bool _favoritesOnly = false;
  Map<String, dynamic> _shopping = {};
  String _query = '';
  String? _category;
  String? _section;
  bool _verifiedOnly = false;
  MarketPriceStatus? _priceFilter;
  int _searchReset = 0;
  List<String> _recentCountries = [];
  final _basket = <BasketItem, int>{};
  bool _basketMarketChanged = false;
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
    final shopping = await _store.localState('shopping.json');
    if (!mounted) return;
    setState(() {
      _dark = settings.dark;
      _recentCountries = settings.recentCountries;
      if (!_recovered) _restoreLocation(settings.country, settings.region);
      _shopping = shopping;
      _restoreShopping();
    });
  }

  String get _shoppingKey => '${_catalog.synthetic}:${_catalog.name}';

  void _restoreShopping() {
    _basket.clear();
    _basketMarketChanged = false;
    _marketCoins.clear();
    _favorites.clear();
    _favoritesOnly = false;
    final saved = _shopping[_shoppingKey];
    if (saved is! Map<String, dynamic>) return;
    if (saved['favorites'] case final List favorites) {
      _favorites.addAll(favorites.whereType<String>());
    }
    if (saved['coins'] case final Map<String, dynamic> coins) {
      for (final MapEntry(key: market, value: coin) in coins.entries) {
        if (coin is String &&
            (coin.isEmpty ||
                coin == ' ' ||
                _catalog
                        .currencyAt(market)
                        ?.coins
                        .any((entry) => entry.name == coin) ==
                    true)) {
          _marketCoins[market] = coin;
        }
      }
    }
    void restoreItems(List items, {required bool reprice}) {
      for (final item in items) {
        if (decodeBasketItem(item, outdated: false) case (
          final position,
          final quantity,
        )) {
          _addBasketItem(
            reprice ? repriceBasketItem(_catalog, position, _region) : position,
            quantity,
          );
        }
      }
    }

    if (saved['basket'] case final List items) {
      _basketMarketChanged =
          saved['basketMarketChanged'] == true ||
          (items.isNotEmpty && saved['basketMarket'] != _region);
      restoreItems(
        items,
        reprice:
            saved['version'] != _catalog.version ||
            saved['basketMarket'] != _region,
      );
    } else if (saved['baskets'] case final List baskets) {
      for (final basket in baskets) {
        if (basket case {
          'market': final String? market,
          'items': final List items,
        }) {
          restoreItems(
            items,
            reprice: market != _region || saved['version'] != _catalog.version,
          );
          _basketMarketChanged |= market != _region && items.isNotEmpty;
        }
      }
    }
  }

  void _addBasketItem(BasketItem item, int quantity) {
    final existing = _basket.keys
        .where(
          (position) =>
              position.id == item.id &&
              position.quality == item.quality &&
              position.unit == item.unit &&
              position.currency == item.currency &&
              position.reference == item.reference &&
              position.status == item.status &&
              (item.status == null || position.evidence == item.evidence),
        )
        .firstOrNull;
    _basket.update(
      existing ?? item,
      (count) => count + quantity,
      ifAbsent: () => quantity,
    );
  }

  void _selectMarket(String? market) {
    if (_region == market) return;
    _region = market;
    _verifiedOnly = false;
    if (_basket.isEmpty) return;
    final previous = Map.of(_basket);
    _basket.clear();
    for (final MapEntry(key: item, value: count) in previous.entries) {
      _addBasketItem(repriceBasketItem(_catalog, item, market), count);
    }
    _basketMarketChanged = true;
  }

  void _saveShopping(ScaffoldMessengerState messenger) {
    _shopping[_shoppingKey] = {
      'version': _catalog.version,
      'favorites': _favorites.toList(),
      'coins': Map.of(_marketCoins),
      'basketMarket': _region,
      'basketMarketChanged': _basketMarketChanged,
      'basket': [
        for (final MapEntry(key: item, value: count) in _basket.entries)
          encodeBasketItem(item, count),
      ],
    };
    final snapshot = Map.of(_shopping);
    _settingsWrites = _settingsWrites.then((_) async {
      try {
        await _store.saveLocalState('shopping.json', snapshot);
      } on IOException {
        if (messenger.mounted) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Einkauf konnte nicht gespeichert werden.'),
            ),
          );
        }
      }
    });
  }

  Future<void> _searchMarket(
    BuildContext context,
    ScaffoldMessengerState messenger,
  ) async {
    var query = '';
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final terms = searchKey(query).trim().split(RegExp(r'\s+'));
          final matches = [
            for (final country in _catalog.countries)
              for (final region in country.regions)
                if (terms.every(
                  searchKey('${country.name} ${region.name}').contains,
                ))
                  (country.name, region),
          ];
          return LedgerDialog(
            title: const Text('Markt suchen'),
            content: SizedBox(
              width: 420,
              height: 320,
              child: Column(
                children: [
                  TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Land oder Ort',
                    ),
                    onChanged: (value) => update(() => query = value),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (context, index) {
                        final (country, region) = matches[index];
                        return ListTile(
                          title: Text(region.name),
                          subtitle: Text(country),
                          onTap: () =>
                              Navigator.pop(context, (country, region.id)),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (!mounted || result == null) return;
    final (country, market) = result;
    setState(() {
      _country = country;
      _selectMarket(market);
      _recentCountries = [
        country,
        ..._recentCountries.where((entry) => entry != country),
      ].take(5).toList();
    });
    _saveSettings(messenger);
    _saveShopping(messenger);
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
        final package = await _store.prepare(file);
        if (!context.mounted) return;
        final candidate = package.catalog;
        final unpriced = candidate.goods
            .where(
              (good) =>
                  !good.notForSale &&
                  good.listPrice == null &&
                  good.qualityDetails.values.every(
                    (details) => details.listPrice == null,
                  ) &&
                  good.sourcePrices.isEmpty &&
                  good.base == null &&
                  good.qualities.every((quality) => quality.variant == null) &&
                  good.additionalOrigins.every(
                    (origin) =>
                        origin.amount == null && origin.variants.isEmpty,
                  ),
            )
            .length;
        setState(() => _previewing = true);
        final accepted = await showDialog<bool>(
          context: context,
          builder: (context) => LedgerDialog(
            title: const Text('Katalogvorschau'),
            content: Text(
              '${candidate.name} · Version ${candidate.version}\n'
              '${candidate.goods.length} Waren · $unpriced ohne Preisangabe\n'
              'Aktiv ist derzeit ${_catalog.name} · Version ${_catalog.version}.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Abbrechen'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Paket aktivieren'),
              ),
            ],
          ),
        );
        if (!mounted) return;
        setState(() => _previewing = false);
        if (accepted != true) return;
        next = await _store.activate(package);
      }
      if (!mounted) return;
      setState(() {
        _catalog = next;
        _imported = !demo;
        _recovered = false;
        _query = '';
        _category = null;
        _section = null;
        _priceFilter = null;
        _verifiedOnly = false;
        _restoreLocation(_country, _region);
        _restoreShopping();
        _good = null;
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
    debugShowCheckedModeBanner: false,
    title: 'Phexens Waage',
    locale: const Locale('de'),
    supportedLocales: const [Locale('de')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: tradeTheme(Brightness.light),
    darkTheme: tradeTheme(Brightness.dark),
    themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
    builder: (context, child) => LeatherBackdrop(child: child!),
    home: FutureBuilder<void>(
      future: _startup,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: BookPage(
              child: Center(
                child: Text('Der Beispielkatalog konnte nicht geladen werden.'),
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      decoration: BoxDecoration(
                        border: Border.all(color: PhexTokens.brass, width: 2),
                        boxShadow: const [
                          BoxShadow(color: Color(0xb3000000), blurRadius: 18),
                        ],
                      ),
                      child: Image.asset(
                        'assets/banner.jpg',
                        semanticLabel: 'Phexens Waage',
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const SizedBox(
                    width: 180,
                    child: LinearProgressIndicator(
                      color: PhexTokens.leatherInk,
                      backgroundColor: Color(0x33e9c987),
                    ),
                  ),
                ],
              ),
            ),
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
    final market = _catalog.region(_region);
    final marketCurrency = _catalog.currencyAt(_region);
    final marketCoin = _marketCoins[_region];
    final pricePreviews =
        <Good, ({MarketPriceStatus status, List<String> amounts})>{};
    ({MarketPriceStatus status, List<String> amounts}) previewFor(Good good) =>
        pricePreviews.putIfAbsent(good, () {
          final coin = localCoin(
            marketCurrency,
            good.currency,
            selected: marketCoin,
          );
          return marketPricePreview(
            _catalog,
            good,
            _region,
            formatAmount: coin == null
                ? null
                : (value) => localAmount(value, good.currency, coin),
          );
        });
    final goods =
        goodsInSection
            .where(
              (good) =>
                  (_category == null || good.category == _category) &&
                  (!_favoritesOnly || _favorites.contains(good.id)) &&
                  (_priceFilter == null ||
                      previewFor(good).status == _priceFilter) &&
                  (!_verifiedOnly ||
                      _catalog
                              .stockAt(good, _region)
                              ?.status
                              .hasMarketEvidence ==
                          true) &&
                  good.matches(_query),
            )
            .toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
    final hasRegionalEvidence =
        _region != null &&
        _catalog.goods.any((good) => _catalog.stockAt(good, _region) != null);
    final basket = _basket;
    final basketCatalog = _catalog;
    final basketMarketId = _region;
    final basketMarket = _catalog.region(basketMarketId)?.name;
    Future<void> openBasket() async {
      if (!mounted || !identical(_catalog, basketCatalog)) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => BasketPage(
            items: basket,
            market: basketMarket,
            marketCurrency: marketCurrency,
            selectedCoin: marketCoin,
            marketChanged: _basketMarketChanged,
            isUnavailable: (item) =>
                basketItemUnavailable(basketCatalog, item, basketMarketId),
            onChanged: () {
              if (basket.isEmpty) _basketMarketChanged = false;
              _saveShopping(messenger);
            },
          ),
        ),
      );
      if (mounted) setState(() {});
    }

    void addToBasket(BasketItem item) {
      setState(() => _addBasketItem(item, 1));
      _saveShopping(messenger);
    }

    final catalogLabel = '${_catalog.name} · Version ${_catalog.version}';
    final headerWidth = MediaQuery.sizeOf(context).width;
    final wideHeader = headerWidth >= 760;
    final themeLabel = headerWidth >= 1000;
    final themeName = _dark ? 'Münzmeistergilde' : 'Handelsbuch';
    return Scaffold(
      appBar: phexAppBar(
        height: wideHeader ? 80 : 68,
        titleSpacing: 14,
        title: Row(
          children: [
            PhexMark(size: wideHeader ? 56 : 38),
            SizedBox(width: wideHeader ? 14 : 10),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Phexens Waage',
                      style: TextStyle(fontSize: wideHeader ? 32 : 23),
                    ),
                  ),
                  if (wideHeader)
                    Text(
                      _dark
                          ? 'Münzmeistergilde · Kontor zu ${_catalog.region(_region)?.name ?? 'Aventurien'}'
                          : 'Aventurisches Handelsbuch · Kontor zu ${_catalog.region(_region)?.name ?? 'Aventurien'}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: titleFont,
                        fontStyle: FontStyle.italic,
                        fontSize: 16,
                        color: PhexTokens.leatherText,
                        shadows: [],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Warenkorb',
            padding: const EdgeInsets.all(2),
            icon: BrassKnob(
              child: Badge(
                isLabelVisible: basket.isNotEmpty,
                offset: const Offset(10, -10),
                label: Text(
                  '${basket.values.fold(0, (sum, count) => sum + count)}',
                ),
                child: const Icon(Icons.shopping_basket_outlined),
              ),
            ),
            onPressed: openBasket,
          ),
          if (_catalog.pricePages.isNotEmpty)
            IconButton(
              tooltip: 'Listenpreise',
              padding: const EdgeInsets.all(2),
              icon: const BrassKnob(child: Icon(Icons.menu_book_outlined)),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _PriceRegister(pages: _catalog.pricePages),
                ),
              ),
            ),
          Tooltip(
            message: _dark
                ? 'Zum Aventurischen Handelsbuch wechseln'
                : 'Zur Münzmeistergilde wechseln',
            child: Container(
              height: 46,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: EdgeInsets.only(
                left: wideHeader ? 6 : 2,
                right: themeLabel ? 12 : 2,
              ),
              decoration: BoxDecoration(
                color: const Color(0x59000000),
                borderRadius: BorderRadius.circular(23),
                border: Border.all(color: const Color(0xffb98f4e)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (wideHeader)
                    Icon(
                      _dark ? Icons.nightlight_round : Icons.wb_sunny_outlined,
                      color: PhexTokens.leatherInk,
                      size: 20,
                    ),
                  Switch(
                    value: _dark,
                    onChanged: _busy
                        ? null
                        : (value) {
                            setState(() => _dark = value);
                            _saveSettings(messenger);
                          },
                  ),
                  if (themeLabel)
                    Text(
                      themeName,
                      style: const TextStyle(
                        fontFamily: titleFont,
                        fontSize: 17,
                        color: Color(0xfff3e3bf),
                      ),
                    ),
                ],
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Einstellungen',
            padding: const EdgeInsets.all(2),
            icon: const BrassKnob(child: Icon(Icons.settings_outlined)),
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
          SizedBox(width: wideHeader ? 10 : 4),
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
                _selectMarket(choices.length == 1 ? choices.single.id : null);
              });
              _saveSettings(messenger);
              _saveShopping(messenger);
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
                          setState(() => _selectMarket(region));
                          _saveSettings(messenger);
                          _saveShopping(messenger);
                        },
                );
          final currencyField = marketCurrency == null
              ? null
              : _choice(
                  context: context,
                  key: ValueKey(('coin', _region)),
                  label: 'Marktwährung',
                  value: marketCoin ?? '',
                  choices: [
                    ('', 'Automatisch'),
                    (' ', 'Quellwährung'),
                    for (final coin in marketCurrency.coins)
                      (coin.name, coin.name),
                  ],
                  onChanged: (value) {
                    setState(() => _marketCoins[_region!] = value);
                    _saveShopping(messenger);
                  },
                );
          Widget buildGood(BuildContext context, int index) {
            final good = goods[index];
            final stock = _catalog.stockAt(good, _region);
            final tokens = PhexTokens.of(context);
            final (status: status, amounts: amounts) = previewFor(good);
            final selected = split && _good == good;
            return _LedgerRow(
              indent: split ? 56 : 48,
              selected: selected,
              name: good.name,
              meta: '${good.category} · ${good.unit}',
              stock: stock?.status.label,
              amounts: amounts,
              status: status.shortLabel,
              statusColor: status == MarketPriceStatus.fixed
                  ? tokens.rubric
                  : status == MarketPriceStatus.preliminary
                  ? (tokens.dark
                        ? PhexTokens.warnDarkInk
                        : const Color(0xff7a4a0c))
                  : tokens.muted,
              favorite: IconButton(
                tooltip: _favorites.contains(good.id)
                    ? 'Favorit entfernen'
                    : 'Als Favorit merken',
                color: _favorites.contains(good.id)
                    ? tokens.gold
                    : tokens.muted,
                icon: Icon(
                  _favorites.contains(good.id) ? Icons.star : Icons.star_border,
                ),
                onPressed: () {
                  setState(() {
                    if (!_favorites.add(good.id)) _favorites.remove(good.id);
                  });
                  _saveShopping(messenger);
                },
              ),
              onTap: () {
                if (split) {
                  setState(() => _good = good);
                } else {
                  final catalog = _catalog;
                  final region = _region;
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: phexAppBar(
                          title: const Text('Warendetails'),
                          actions: [
                            IconButton(
                              tooltip: 'Warenkorb',
                              icon: const BrassKnob(
                                child: Icon(Icons.shopping_basket_outlined),
                              ),
                              onPressed: openBasket,
                            ),
                            const SizedBox(width: 8),
                          ],
                        ),
                        body: BookPage(
                          child: GoodDetails(
                            catalog: catalog,
                            good: good,
                            region: region,
                            selectedCoin: marketCoin,
                            onAdd: addToBasket,
                          ),
                        ),
                      ),
                    ),
                  );
                }
              },
            );
          }

          final tokens = PhexTokens.of(context);
          final inset = EdgeInsets.fromLTRB(
            split ? 56 : 48,
            0,
            split ? 30 : 16,
            0,
          );
          final searchControls = Padding(
            padding: inset.copyWith(top: 12),
            child: Column(
              children: [
                TextFormField(
                  key: ValueKey((_catalog, _searchReset)),
                  initialValue: _query,
                  decoration: const InputDecoration(
                    labelText: 'Ware suchen',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 10),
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
                const SizedBox(height: 10),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: tokens.rule, width: 1.5),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 4,
                          children: [
                            FilterChip(
                              label: const Text('Favoriten'),
                              showCheckmark: false,
                              selected: _favoritesOnly,
                              onSelected: (value) =>
                                  setState(() => _favoritesOnly = value),
                            ),
                            if (hasRegionalEvidence)
                              FilterChip(
                                label: const Text('Mit Marktbeleg'),
                                showCheckmark: false,
                                selected: _verifiedOnly,
                                onSelected: (value) =>
                                    setState(() => _verifiedOnly = value),
                              ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Preisstatus der Standardausführung filtern',
                        icon: Icon(
                          _priceFilter == null
                              ? Icons.filter_list
                              : Icons.filter_alt,
                          color: _priceFilter == null
                              ? tokens.muted
                              : tokens.rubric,
                        ),
                        onSelected: (value) => setState(() {
                          _priceFilter = MarketPriceStatus.values
                              .where((status) => status.name == value)
                              .firstOrNull;
                        }),
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'all',
                            child: Text('Alle Preisstatus'),
                          ),
                          for (final status in MarketPriceStatus.values)
                            PopupMenuItem(
                              value: status.name,
                              child: Text(status.label),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
          final listHeader = Padding(
            padding: inset.copyWith(top: 12, bottom: 4),
            child: Row(
              children: [
                Text('Ware', style: rubricStyle(context)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    market == null
                        ? 'Preis'
                        : 'Preis / Richtwert · ${market.name}',
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: rubricStyle(context),
                  ),
                ),
              ],
            ),
          );
          final headerRule = Divider(
            height: 1.5,
            thickness: 1.5,
            color: tokens.rule,
          );
          Widget illustration(double width) => tokens.dark
              ? Opacity(
                  opacity: .9,
                  child: Image.asset(
                    'assets/marke-medaillon.png',
                    width: width * .62,
                    excludeFromSemantics: true,
                  ),
                )
              : Image.asset(
                  'assets/waage-zeichnung.jpg',
                  width: width,
                  colorBlendMode: BlendMode.multiply,
                  color: const Color(0xffffffff),
                  excludeFromSemantics: true,
                );
          final empty = Center(
            child: Padding(
              padding: inset,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  illustration(160),
                  const SizedBox(height: 8),
                  const Text('Keine passenden Waren.'),
                  TextButton(
                    onPressed: () => setState(() {
                      _query = '';
                      _searchReset++;
                      _category = null;
                      _section = null;
                      _verifiedOnly = false;
                      _favoritesOnly = false;
                      _priceFilter = null;
                    }),
                    child: const Text('Filter zurücksetzen'),
                  ),
                ],
              ),
            ),
          );
          final catalogText = Text(
            _catalog.synthetic ? 'DEMO · $catalogLabel' : catalogLabel,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontStyle: FontStyle.italic,
              fontSize: 14,
              color: tokens.muted,
            ),
          );
          final searchMarket = IconButton(
            tooltip: 'Markt suchen',
            color: tokens.rubric,
            onPressed: () => _searchMarket(context, messenger),
            icon: const Icon(Icons.travel_explore),
          );
          final marketControls = Padding(
            padding: inset.copyWith(top: split ? 22 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Warenverzeichnis',
                    style: titleStyle(context, split ? 30 : 27),
                  ),
                ),
                catalogText,
                const SizedBox(height: 14),
                if (constraints.maxWidth < 430) ...[
                  Row(
                    children: [
                      Expanded(child: countryField),
                      searchMarket,
                    ],
                  ),
                  const SizedBox(height: 8),
                  regionField,
                ] else
                  Row(
                    children: [
                      Expanded(child: countryField),
                      const SizedBox(width: 12),
                      Expanded(child: regionField),
                      searchMarket,
                    ],
                  ),
                if (currencyField != null) ...[
                  const SizedBox(height: 10),
                  currencyField,
                ],
                if (market != null && market.zone == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Handelszone dieses Marktes ungeklärt',
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: tokens.rubric,
                      ),
                    ),
                  ),
              ],
            ),
          );
          final recovered = _recovered
              ? const ListTile(
                  leading: Icon(Icons.warning_amber),
                  title: Text(
                    'Gespeicherter Katalog unlesbar. Beispielkatalog aktiv.',
                  ),
                )
              : null;
          final Widget body;
          if (split) {
            final left = Stack(
              children: [
                const LedgerMargin(left: 40),
                Column(
                  children: [
                    ?recovered,
                    marketControls,
                    searchControls,
                    listHeader,
                    headerRule,
                    Expanded(
                      child: goods.isEmpty
                          ? empty
                          : ListView.builder(
                              itemCount: goods.length,
                              itemBuilder: buildGood,
                            ),
                    ),
                  ],
                ),
              ],
            );
            final right = _good == null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        illustration(300),
                        const SizedBox(height: 12),
                        Text(
                          'Wähle eine Ware aus dem Handelsbuch.',
                          style: titleStyle(context, 22),
                        ),
                      ],
                    ),
                  )
                : GoodDetails(
                    key: ObjectKey(_good),
                    catalog: _catalog,
                    good: _good!,
                    region: _region,
                    selectedCoin: marketCoin,
                    onAdd: addToBasket,
                  );
            body = Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xbf000000),
                      blurRadius: 26,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const PageEdge(),
                    Expanded(
                      flex: 2,
                      child: BookPage(gutter: AxisDirection.right, child: left),
                    ),
                    Expanded(
                      flex: 3,
                      child: BookPage(gutter: AxisDirection.left, child: right),
                    ),
                    const PageEdge(),
                  ],
                ),
              ),
            );
          } else {
            body = BookPage(
              child: Stack(
                children: [
                  const LedgerMargin(left: 32),
                  CustomScrollView(
                    slivers: [
                      if (recovered != null)
                        SliverToBoxAdapter(child: recovered),
                      SliverToBoxAdapter(child: marketControls),
                      SliverToBoxAdapter(child: searchControls),
                      SliverToBoxAdapter(child: listHeader),
                      SliverToBoxAdapter(child: headerRule),
                      if (goods.isEmpty)
                        SliverFillRemaining(hasScrollBody: false, child: empty)
                      else
                        SliverList.builder(
                          itemCount: goods.length,
                          itemBuilder: buildGood,
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    ],
                  ),
                ],
              ),
            );
          }
          return AbsorbPointer(
            absorbing: _busy,
            child: Column(
              children: [
                if (_busy && !_previewing) const LinearProgressIndicator(),
                Expanded(child: body),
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
  return LedgerSelect<String>(
    key: key,
    label: label,
    value: value,
    choices: choices,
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
    this.selectedCoin,
    this.onAdd,
  });

  final Catalog catalog;
  final Good good;
  final String? region;
  final String? selectedCoin;
  final ValueChanged<BasketItem>? onAdd;

  @override
  State<GoodDetails> createState() => _GoodDetailsState();
}

class _GoodDetailsState extends State<GoodDetails> {
  WeaponCrafting _crafting = const WeaponCrafting();
  String? _quality;
  int _routeIndex = 0;
  String _effect = '';
  bool _outskirts = false;
  String? _originZone;
  String _originPrice = '';
  bool? _merchantStock;
  MerchantQuality _merchantQuality = MerchantQuality.normal;
  TradeSeason? _season;
  String _exchangeSelection = 'none';
  Timer? _addedTimer;
  bool _added = false;

  void _showAdded() {
    _addedTimer?.cancel();
    setState(() => _added = true);
    _addedTimer = Timer(const Duration(seconds: 2), () {
      setState(() => _added = false);
    });
  }

  @override
  void dispose() {
    _addedTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant GoodDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.region != widget.region) {
      _addedTimer?.cancel();
      _added = false;
      _routeIndex = 0;
      _outskirts = false;
      _merchantStock = null;
      _merchantQuality = MerchantQuality.normal;
      _exchangeSelection = 'none';
    }
    if (oldWidget.selectedCoin != widget.selectedCoin) {
      _exchangeSelection = 'none';
    }
    if (oldWidget.good.id != widget.good.id ||
        oldWidget.catalog != widget.catalog) {
      _crafting = const WeaponCrafting();
      _originZone = null;
      _originPrice = '';
      _routeIndex = 0;
      _exchangeSelection = 'none';
    }
  }

  @override
  Widget build(BuildContext context) {
    final good = widget.good;
    // Nur eine für diesen Waffentyp gültige Anfertigung geht in die Rechnung ein.
    final craftingActive =
        _crafting.active &&
        good.weaponKind != null &&
        _crafting.validate(good.weaponKind!) == null;
    final catalog = widget.catalog;
    final marketId = widget.region;
    final location = catalog.region(marketId);
    final region = location?.zone;
    final quality = good.qualities.firstWhere(
      (entry) => entry.name == _quality,
      orElse: () => good.defaultQuality,
    );
    final qualityDetails = good.qualityDetails[quality.name];
    final attributes = qualityDetails?.attributes ?? const <String, String>{};
    final attributeFields = <Widget>[];
    var compatible = good.qualities;
    for (final MapEntry(key: dimension, value: value) in attributes.entries) {
      final choices = <String, String>{};
      for (final entry in compatible) {
        final option = good.qualityDetails[entry.name]!.attributes[dimension]!;
        choices.putIfAbsent(option, () => entry.name);
      }
      attributeFields.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _choice(
            key: ValueKey((dimension, value, choices.keys.join('\u0000'))),
            context: context,
            label: dimension,
            value: value,
            choices: [for (final option in choices.keys) (option, option)],
            onChanged: choices.length < 2
                ? null
                : (option) => setState(() {
                    _quality = choices[option];
                    _originPrice = '';
                    _routeIndex = 0;
                  }),
          ),
        ),
      );
      compatible = compatible
          .where(
            (entry) =>
                good.qualityDetails[entry.name]!.attributes[dimension] == value,
          )
          .toList();
    }
    final allOrigins = good.origins;
    final origins = _originZone == null
        ? allOrigins
        : allOrigins.where((origin) => origin.zone == _originZone).toList();
    final manualMinor = parseAmount(
      _originPrice,
      places: 2,
      maxDigits: 10,
    )?.toInt();
    final plans = [
      for (final origin in origins)
        (
          origin: origin,
          plan: catalog.planRoute(
            good,
            region,
            from: origin.zone,
            marketId: marketId,
          ),
        ),
    ];
    final fallbackPlan =
        plans.firstOrNull?.plan ??
        catalog.planRoute(good, region, marketId: marketId);
    final options = marketRoutes(
      catalog,
      good,
      quality,
      marketId,
      season: _season,
      originZone: _originZone,
      manualOriginMinor: manualMinor,
      merchantQuality: _merchantQuality,
      crafting: craftingActive ? _crafting : null,
    );
    final selected = options.isEmpty ? null : options[_routeIndex];
    final quote =
        selected?.quote ??
        Quote(
          good,
          quality,
          null,
          origin: origins.firstOrNull,
          merchantQuality: _merchantQuality,
          crafting: craftingActive ? _crafting : null,
        );
    final plan =
        plans
            .where((entry) => entry.origin.zone == quote.origin?.zone)
            .firstOrNull
            ?.plan ??
        fallbackPlan;
    final hasBlockedCrossings = plans.any(
      (entry) => entry.plan.blockedCrossings.isNotEmpty,
    );
    final route = quote.route;
    final total = quote.total;
    final chosen = quote.chosenBase;
    final reference = quote.referenceBase;
    final alternative = quote.alternative;
    final originName = catalog.zoneName(quote.origin?.zone);
    final targetName = location?.name;
    final minimum = quote.minimum ? 'ab ' : '';
    final dangerZones = selected?.dangers ?? const <String>[];
    final preliminary = total != null && dangerZones.isNotEmpty;
    final seaNavigation = navigationNotices(route, quote.origin?.zone, region);
    String? routeMessage(RouteStatus status) => switch (status) {
      RouteStatus.noDestination when marketId != null =>
        'Für diesen Markt ist die Handelszone ungeklärt.',
      RouteStatus.noDestination => 'Wähle zuerst Land und Region.',
      RouteStatus.noOrigin => 'Für die Ware ist kein Ursprung belegt.',
      RouteStatus.blocked =>
        'Die erfassten Verbindungen zum Ziel führen über eine Handelssperre.',
      RouteStatus.unmapped =>
        'Im erfassten Grenznetz fehlt eine Verbindung zum Ziel.',
      RouteStatus.unavailable =>
        'Für diesen Markt liegt kein verfügbarer Bezug vor.',
      RouteStatus.local || RouteStatus.connected => null,
    };
    String crossingLabel(TradeCrossing crossing) {
      final (from: from, border: border) = crossing;
      final type = border.type == 'land' ? 'Landgrenze' : 'Seegrenze';
      final start = catalog.zoneName(from) ?? from;
      final end = catalog.zoneName(border.to) ?? border.to;
      return '$type · $start › $end'
          '${border.closed ? ' · gesperrt' : ''}'
          ' · ${border.source ?? 'Keine Fundstelle im Katalog'}';
    }

    final stock = catalog.stockAt(good, marketId);
    final chance = quote.merchantChance;
    final market = catalog.currencyAt(marketId);
    final coin = localCoin(
      market,
      good.currency,
      selected: widget.selectedCoin,
    );
    String marketAmount(BigInt amount) => coin == null
        ? quote.formatTotal(amount)
        : localAmount(amount, good.currency, coin);
    final regionalEstimate = quote.regionalEstimate(marketAmount);
    String listedAmount(ListPrice price) =>
        quote.formatListPrice(price, formatAmount: marketAmount);
    final outskirts =
        total != null &&
            !preliminary &&
            !quote.minimum &&
            manualMinor == null &&
            chance != 0
        ? total * BigInt.from(11)
        : null;
    final outskirtsOriginal = outskirts == null
        ? null
        : '${formatDecimal(outskirts, 11)} ${good.currency}';
    final outskirtsPrice = outskirts == null || coin == null
        ? outskirtsOriginal
        : localAmount(outskirts, good.currency, coin, places: 11);
    final usesOutskirts = _outskirts && outskirts != null;
    final duties = dutiesFor(catalog, marketId, quote);
    final assessedDuties = duties
        .map((duty) => assessDuty(duty, quote))
        .toList();
    final dutySum = sumDuties(assessedDuties);
    final hasOpenDuties = dutySum.open;
    final dutyRange = dutySum.lower != dutySum.upper;
    String withDuties(BigInt base, String Function(BigInt) format) =>
        quote.minimum
        ? 'ab ${format(base + dutySum.lower)}'
        : amountRange(base + dutySum.lower, base + dutySum.upper, format);
    final firmSubtotal =
        total != null &&
            !preliminary &&
            !quote.minimum &&
            manualMinor == null &&
            chance != 0
        ? (total + dutySum.lower, total + dutySum.upper)
        : null;
    final exchangeRate = int.tryParse(_exchangeSelection);
    final gross = firmSubtotal != null && !hasOpenDuties && exchangeRate != null
        ? (
            grossExchange(firmSubtotal.$1, exchangeRate),
            grossExchange(firmSubtotal.$2, exchangeRate),
          )
        : null;

    final list = qualityDetails?.listPrice ?? good.listPrice;
    final conversionAmounts = [
      if (total != null) ...[
        total + dutySum.lower,
        if (dutyRange && !quote.minimum) total + dutySum.upper,
      ] else if (!good.unresolvedPriceConflict && list != null) ...[
        quote.listAmount(list.amount, list),
        if (list.maximum case final maximum?) quote.listAmount(maximum, list),
      ] else
        for (final price in good.sourcePrices) quote.minorAsTotal(price.amount),
    ];
    final priceSource = qualityDetails?.source ?? good.source;
    final measure = good.offerMeasure;
    final parsedEffect = int.tryParse(_effect);
    final effect =
        parsedEffect != null && parsedEffect > 0 && parsedEffect <= 999999
        ? parsedEffect
        : null;
    final measuredOffer = measure != null && effect != null && list != null
        ? '${quote.formatListPrice(list, formatAmount: marketAmount, quantity: effect)}'
              ' je ${measure.purchaseUnit} · $effect ${measure.label}'
        : null;
    final purchaseUnit = measure?.purchaseUnit ?? good.unit;
    final listReference = quote.listReference(list);
    final regionalOffer = quote.regionalOffer(stock, listReference);
    final referencePrice = total ?? regionalOffer ?? listReference;
    final referenceStatus = total != null && manualMinor != null
        ? (preliminary
              ? 'SL-Szenario · vor Gefahr'
              : 'SL-Szenario · eigener Ursprungspreis')
        : preliminary
        ? 'Zwischenpreis ohne Gefahrenzuschlag'
        : total != null && quote.minimum
        ? 'Untergrenze'
        : total != null && chance == 0
        ? 'Theoretischer Preis · Händlerchance 0 %'
        : total == null && regionalOffer != null
        ? 'Bedingtes Angebot bei einem spezialisierten Händler'
        : total == null && good.unresolvedPriceConflict
        ? 'Strittiger Preis'
        : total == null && good.sourcePrices.isNotEmpty && !good.preferredPrice
        ? 'Quellenpreise'
        : total == null && measure != null
        ? 'Wirkungsabhängiger Listenpreis'
        : total == null && list != null
        ? 'Listenpreis'
        : total == null
        ? 'Marktpreis offen'
        : null;
    final referenceEvidence = [
      if (craftingActive)
        'Sonderanfertigung · ${_crafting.label} · WdS S. 185–189',
      if (good.decisionId case final decision?) 'Entscheidung · $decision',
      if (total == null && good.sourcePrices.isNotEmpty)
        for (final price in good.sourcePrices)
          '${quote.formatMinor(price.amount)} je ${good.unit} · ${price.basis} · ${price.source}'
      else if (total == null && list != null)
        '${quote.formatListPrice(list)} je ${good.unit} · ${list.basis} · $priceSource',
      if (regionalOffer != null && total == null)
        '${quote.formatTotal(regionalOffer)} je ${good.unit} · ${stock!.source}',
      if (measuredOffer != null) measuredOffer,
      if (quote.missingTransportRate)
        'Für diese Route fehlt ein Transportsatz.',
      if (manualMinor != null)
        'SL-Ursprungspreis für die gewählte Ausführung · ${quote.formatMinor(manualMinor)}',
      if (preliminary) 'Gefahrenzonen · ${dangerZones.join(', ')}',
      if (quote.dangerStars > 0)
        'Gefahrenzuschlag · ${quote.dangerStars} × 25 % · ${catalog.dangerRule!.source}',
      if (total != null && referenceStatus != null)
        '$minimum${quote.formatTotal(total)} je ${good.unit} · ${quote.origin?.source ?? good.source}',
    ].join('\n');
    final tradeReference = usesOutskirts || dutyRange ? null : referencePrice;
    final tradeStatus = craftingActive
        ? 'Sonderanfertigung · Verfügbarkeit beim Handwerker klären'
        : usesOutskirts
        ? 'Umland-Szenario'
        : referenceStatus ??
              (duties.isEmpty
                  ? null
                  : dutyRange
                  ? 'Preisspanne mit Abgaben'
                  : 'Warenpreis · Abgaben separat');
    final tradeEvidence = usesOutskirts
        ? '$outskirtsOriginal je ${good.unit} · +10 % gemäß GEO S. 133–136'
        : (referenceEvidence.isEmpty && !dutyRange
              ? null
              : [
                  if (referenceEvidence.isNotEmpty) referenceEvidence,
                  if (dutyRange && total != null)
                    withDuties(total, quote.formatTotal),
                ].join('\n'));
    final canTrade =
        !good.notForSale && stock?.status != StockStatus.procurementBlocked;
    final unavailableInBasket = basketUnavailable(catalog, good, marketId);
    String rateText(String label, int crossings, int? rate) => rate == null
        ? '$label · $crossings × unbekannter Satz'
        : '$label · $crossings × ${quote.formatPercent(BigInt.from(rate))}';
    final tokens = PhexTokens.of(context);
    final compact = MediaQuery.sizeOf(context).width < 600;
    final note = TextStyle(
      fontStyle: FontStyle.italic,
      fontSize: 15,
      color: tokens.muted,
    );
    final sealKind = good.notForSale
        ? SealKind.blocked
        : total != null
        ? (preliminary ? SealKind.preliminary : SealKind.fixed)
        : (good.sourcePrices.isNotEmpty || list != null)
        ? SealKind.listed
        : SealKind.open;
    final sealLabel = switch (sealKind) {
      SealKind.fixed => 'berechnet',
      SealKind.preliminary => 'vorläufig',
      SealKind.blocked => 'gesperrt',
      SealKind.listed => 'Quelle',
      SealKind.open => 'offen',
    };
    Widget bigAmount(BuildContext context, String amount) => Text.rich(
      TextSpan(
        children: [
          TextSpan(text: amount, style: titleStyle(context, compact ? 34 : 44)),
          TextSpan(
            text: ' je ${good.unit}',
            style: TextStyle(
              fontSize: compact ? 17 : 20,
              fontStyle: FontStyle.italic,
              color: PhexTokens.light.muted,
            ),
          ),
        ],
      ),
    );
    final details = ListView(
      padding: EdgeInsets.fromLTRB(
        compact ? 18 : 60,
        compact ? 16 : 24,
        compact ? 18 : 40,
        20,
      ),
      children: [
        Row(
          children: [
            Initial(good.name, size: compact ? 56 : 68),
            SizedBox(width: compact ? 12 : 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    good.category,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Text(
                    good.name,
                    style: titleStyle(context, compact ? 29 : 38),
                  ),
                  if (originName != null)
                    Text('Ware aus $originName', style: note),
                ],
              ),
            ),
            if (searchKey(
              '${good.section ?? ''} ${good.category}',
            ).contains('alchim'))
              Image.asset(
                'assets/alchimie-vignette.png',
                width: compact ? 70 : 110,
                excludeFromSemantics: true,
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (targetName != null) Text('Zielregion · $targetName', style: note),
        if (location?.period case final period?)
          Text('Ortsstand · $period', style: note),
        if (location?.marketStatus case final status?)
          Text('Marktstatus · $status', style: note),
        if (allOrigins.length > 1 ||
            (allOrigins.length == 1 && allOrigins.single.amount == null)) ...[
          _choice(
            context: context,
            label: 'Ursprung / Bezugsgebiet',
            value: _originZone ?? '',
            choices: [
              ('', 'Alle vergleichen'),
              for (final origin in allOrigins)
                (origin.zone, catalog.zoneName(origin.zone) ?? origin.zone),
            ],
            onChanged: (value) => setState(() {
              _originZone = value.isEmpty ? null : value;
              _originPrice = '';
              _routeIndex = 0;
            }),
          ),
          if (_originZone != null && origins.single.amount == null)
            TextFormField(
              key: ValueKey((good.id, _originZone, quality.name)),
              initialValue: _originPrice,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Eigener Ursprungspreis (${good.currency})',
                helperText:
                    'Optionales SL-Szenario für diese Ausführung und Einheit',
                errorText: _originPrice.trim().isNotEmpty && manualMinor == null
                    ? '$amountInputHint Höchstens zwei Nachkommastellen.'
                    : null,
              ),
              onChanged: (value) => setState(() {
                _originPrice = value;
                _routeIndex = 0;
              }),
            ),
        ],
        if (location?.duties case final duties?)
          Text('Abgaben · $duties', style: note),
        const SizedBox(height: 16),
        if (options.any(
          (option) => option.quote.land + option.quote.sea > 0,
        )) ...[
          _choice(
            context: context,
            label: 'Jahreszeit der Route',
            value: _season?.name ?? 'open',
            choices: [
              ('open', 'Offen'),
              for (final season in TradeSeason.values)
                (season.name, season.label),
            ],
            onChanged: (value) => setState(() {
              _season = value == 'open'
                  ? null
                  : TradeSeason.values.byName(value);
              _routeIndex = 0;
            }),
          ),
          const SizedBox(height: 8),
        ],
        if (attributeFields.isNotEmpty)
          ...attributeFields
        else if (good.qualities.length > 1) ...[
          _choice(
            context: context,
            label: 'Qualität',
            value: quality.name,
            choices: [
              for (final entry in good.qualities) (entry.name, entry.name),
            ],
            onChanged: (value) => setState(() {
              _quality = value;
              _originPrice = '';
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
        if (good.weaponKind case final kind?)
          WeaponCraftingEditor(
            key: ValueKey((good.id, quality.name)),
            kind: kind,
            value: _crafting,
            onChanged: (value) => setState(() {
              _crafting = value;
              _routeIndex = 0;
            }),
          ),
        if (measure != null) ...[
          const SizedBox(height: 8),
          TextFormField(
            initialValue: _effect,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Bestätigte Wirkung in ${measure.label}',
              errorText: _effect.isNotEmpty && effect == null
                  ? 'Gib eine ganze Zahl von 1 bis 999999 ein.'
                  : null,
            ),
            onChanged: (value) => setState(() => _effect = value.trim()),
          ),
          if (measuredOffer != null) Text(measuredOffer),
        ],
        const SizedBox(height: 4),
        PriceSlip(
          warning: preliminary,
          child: Builder(
            builder: (context) => Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        good.notForSale
                            ? 'Unverkäuflich laut Quelle'
                            : craftingActive
                            ? 'Sonderanfertigung · Preisvorschlag'
                            : total != null
                            ? manualMinor != null
                                  ? referenceStatus!
                                  : preliminary
                                  ? 'Zwischenpreis ohne Gefahrenzuschlag'
                                  : chance == 0
                                  ? 'Theoretischer Preis · Händlerchance 0 %'
                                  : hasOpenDuties
                                  ? 'Preis vor offenen Abgaben'
                                  : dutyRange
                                  ? 'Preisspanne mit Abgaben'
                                  : 'Berechneter Preis'
                            : good.unresolvedPriceConflict
                            ? 'Strittiger Preis'
                            : list != null
                            ? 'Listenpreis'
                            : good.sourcePrices.isNotEmpty
                            ? 'Quellenpreise'
                            : 'Preis offen',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      if (total != null)
                        bigAmount(context, withDuties(total, marketAmount))
                      else if (!good.unresolvedPriceConflict &&
                          list != null) ...[
                        bigAmount(context, listedAmount(list)),
                        Text(list.basis),
                        if (coin != null)
                          Text('Quellwährung · ${quote.formatListPrice(list)}'),
                      ],
                      if (total == null && good.sourcePrices.isNotEmpty) ...[
                        for (final price in good.sourcePrices) ...[
                          if (!good.unresolvedPriceConflict && list != null)
                            Text(
                              'Quellenvergleich · ${marketAmount(quote.minorAsTotal(price.amount))}',
                            )
                          else
                            bigAmount(
                              context,
                              marketAmount(quote.minorAsTotal(price.amount)),
                            ),
                          Text(price.source),
                          Text(price.basis),
                          if (coin != null)
                            Text('Quelle · ${quote.formatMinor(price.amount)}'),
                        ],
                      ],
                      if (total == null) ...[
                        if (regionalEstimate != null) ...[
                          Text(
                            'Routenschätzung · $regionalEstimate je ${good.unit}'
                            '${dangerZones.isEmpty ? '' : ' · vor Gefahr'}',
                          ),
                          const Text(
                            'Heimatregion ca. ein Drittel des Listenpreises · Meistertabelle S. 26',
                          ),
                        ],
                        if (quote.missingTransportRate)
                          const Text(
                            'Für diese Route fehlt ein Transportsatz.',
                          ),
                        if (good.decisionId case final decision?)
                          Text('Entscheidung · $decision'),
                        if (routeMessage(plan.status) case final message?)
                          Text(message),
                        if (chosen == null && quote.origin != null)
                          const Text(
                            'Für diese Ausführung fehlt ein belegter Ursprungspreis.',
                          ),
                        if (route != null && chosen == null)
                          Text(
                            'Erfasste Route · ${quote.land} Land / ${quote.sea} See',
                          ),
                        if (chosen != null && !good.unresolvedPriceConflict)
                          Text(
                            'Preis am Ursprung · $minimum${quote.formatBase(chosen)} je ${good.unit}',
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  children: [
                    WaxSeal(sealKind, size: compact ? 56 : 70),
                    Text(
                      sealLabel,
                      style: TextStyle(
                        fontFamily: titleFont,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: switch (sealKind) {
                          SealKind.fixed => PhexTokens.light.rubric,
                          SealKind.preliminary => PhexTokens.warnInk,
                          SealKind.blocked => PhexTokens.light.ink,
                          _ => PhexTokens.light.muted,
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (region != null) ...[
          const SizedBox(height: 10),
          Text(
            stock == null ? 'Bestand am Ziel unbekannt' : stock.status.label,
            style: note,
          ),
          if (regionalOffer != null)
            Text(
              'Beim spezialisierten Händler · ${marketAmount(regionalOffer)} je ${good.unit}',
              style: note,
            ),
          if (chance != null)
            Text(
              'Händlerchance · $chance %${dangerZones.isEmpty ? '' : ' vor Gefahr'}',
              style: note,
            ),
        ],
        const SizedBox(height: 8),
        if (good.localStock.isNotEmpty || origins.isNotEmpty)
          ExpansionTile(
            title: const ChapterTitle('Herkunft und regionale Belege'),
            children: [
              for (final origin in origins)
                ListTile(
                  dense: true,
                  title: Text(catalog.zoneName(origin.zone) ?? origin.zone),
                  subtitle: Text('Herkunft · ${origin.source}'),
                ),
              for (final MapEntry(key: id, value: proof)
                  in good.localStock.entries)
                ListTile(
                  dense: true,
                  title: Text(catalog.zoneName(id) ?? id),
                  subtitle: Text('${proof.status.label}\n${proof.source}'),
                ),
            ],
          ),
        if (marketId != null && !good.notForSale)
          ExpansionTile(
            title: const ChapterTitle('Spielleitung', star: true),
            children: [
              if (outskirts != null)
                CheckboxListTile(
                  title: const Text('Umland-Szenario (+10 %)'),
                  value: _outskirts,
                  onChanged: (value) => setState(() => _outskirts = value!),
                ),
              if (usesOutskirts)
                Text(
                  'Umland-Szenario · $outskirtsPrice je ${good.unit} · GEO S. 133–136',
                ),
              if (good.availabilityRule != null) ...[
                _choice(
                  context: context,
                  label: 'Sortiment dieses Händlers',
                  value: _merchantQuality.name,
                  choices: [
                    for (final quality in MerchantQuality.values)
                      (
                        quality.name,
                        '${quality.label} (${quality.modifier >= 0 ? '+' : ''}${quality.modifier})',
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _merchantQuality = MerchantQuality.values.byName(value);
                    _routeIndex = 0;
                  }),
                ),
                const Text(
                  'Sortimentsmodifikator auf W20; Preisniveau separat. Ritterburgen & Spelunken S. 191; GEO S. 133.',
                ),
              ],
              const Text('Bestand bei diesem Händler festlegen'),
              Wrap(
                spacing: 8,
                children: [
                  for (final (value, label) in [
                    (null, 'Offen'),
                    (true, 'Vorhanden'),
                    (false, 'Fehlt'),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _merchantStock == value,
                      onSelected: (_) => setState(() => _merchantStock = value),
                    ),
                ],
              ),
              if (_merchantStock case final available?)
                Text(
                  'SL-Festlegung · ${available ? 'Bestand vorhanden' : 'kein Bestand'}',
                ),
            ],
          ),
        if (options.length > 1 || plans.length > 1 || hasBlockedCrossings)
          ExpansionTile(
            title: ChapterTitle(
              options.isEmpty && hasBlockedCrossings
                  ? 'Handelssperren'
                  : 'Handelswege (${options.length})',
            ),
            children: [
              for (final (index, option) in options.indexed)
                _RouteEntry(
                  selected: index == _routeIndex,
                  title:
                      '${plans.length > 1 ? '${catalog.zoneName(option.quote.origin!.zone)} · ' : ''}'
                      '${option.quote.land} Land / ${option.quote.sea} See'
                      '${option.quote.route!.via.isEmpty ? '' : ' · über ${option.quote.route!.via.map(catalog.zoneName).join(' › ')}'}',
                  amount: switch (option.quote.total) {
                    final price? => switch (routeDuties(
                      catalog,
                      marketId,
                      option.quote,
                    )) {
                      final duties =>
                        option.quote.minimum
                            ? 'ab ${marketAmount(price + duties.lower)}'
                            : amountRange(
                                price + duties.lower,
                                price + duties.upper,
                                marketAmount,
                              ),
                    },
                    null => option.quote.regionalEstimate(marketAmount) ?? '—',
                  },
                  note: [
                    if (option.quote.total != null &&
                        dutiesFor(catalog, marketId, option.quote).isNotEmpty)
                      routeDuties(catalog, marketId, option.quote).open
                          ? 'mit bekannten Abgaben · weitere offen'
                          : 'mit Abgaben',
                    if (option.quote.total != null && option.dangers.isNotEmpty)
                      'vor Gefahr'
                    else if (option.quote.total == null &&
                        option.quote.missingTransportRate)
                      'Preis offen · Transportsatz fehlt'
                    else if (option.quote.regionalEstimate(marketAmount) !=
                        null)
                      'Routenschätzung${option.dangers.isEmpty ? '' : ' vor Gefahr'}'
                    else if (option.quote.total == null)
                      'Preis offen',
                    if (option.quote.merchantChance case final probability?)
                      'Händlerchance $probability %${option.dangers.isEmpty ? '' : ' vor Gefahr'}'
                    else
                      'Händlerchance unbekannt',
                    ...catalog
                        .crossingsFor(
                          option.quote.route!,
                          option.quote.origin!.zone,
                          region!,
                        )
                        .map((crossing) => crossing.border.source)
                        .whereType<String>()
                        .toSet(),
                  ].join(' · '),
                  onTap: () => setState(() => _routeIndex = index),
                ),
              for (final entry in plans.where(
                (entry) => entry.plan.options.isEmpty,
              ))
                ListTile(
                  title: Text(catalog.zoneName(entry.origin.zone)!),
                  subtitle: Text(
                    [
                      routeMessage(entry.plan.status),
                      entry.origin.source,
                      ...entry.plan.blockedCrossings.map(crossingLabel),
                    ].whereType<String>().join('\n'),
                  ),
                ),
            ],
          ),
        ExpansionTile(
          title: const ChapterTitle('Rechenweg', star: true),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: _journal(context, [
            if (craftingActive) ...[
              const Text('Sonderanfertigung · WdS S. 185–189'),
              Text(_crafting.label),
              Text(
                'Preisfaktor = Summe der Verbesserungs-, Material- und Technikfaktoren × Faktoren unter 1\n'
                '${_crafting.factorFormula} = ${formatDecimal(BigInt.from(_crafting.factorBps), 4)}',
              ),
              if (chosen != null) ...[
                const Text(
                  'Auftragsbasis = Preis der gewählten Ausführung × Preisfaktor',
                ),
                Text(
                  '${quote.formatBase((quote.variant == null ? quote.referenceBase : BigInt.from(quote.variant!) * BigInt.from(10000))!)}'
                  ' × ${formatDecimal(BigInt.from(_crafting.factorBps), 4)} = ${quote.formatBase(chosen)}',
                ),
              ],
              if (chosen == null && list != null)
                Text(
                  'Auftragsbasis = Listenpreis der gewählten Ausführung × Preisfaktor\n'
                  '${Quote(good, quality, null).formatListPrice(list)} × ${formatDecimal(BigInt.from(_crafting.factorBps), 4)} = ${quote.formatListPrice(list)}',
                ),
              const Text(
                'Die Händlerchance beschreibt die Standardware. '
                'Handwerker und persönliche Anpassung brauchen einen gesonderten Bezug.',
              ),
            ],
            if (originName != null) Text('Ursprung · $originName'),
            Text('Beleg · ${quote.origin?.source ?? good.source}'),
            if (location?.source case final source?)
              Text('Ortsbeleg · $source'),
            if (coin != null && conversionAmounts.isNotEmpty) ...[
              if (total != null)
                Text(
                  'Originalbetrag · ${withDuties(total, quote.formatTotal)}',
                ),
              const Text(
                'Münzgegenwert = Originalbetrag × Wert der Quellmünze ÷ Wert der Zielmünze',
              ),
              for (final amount in conversionAmounts.toSet())
                Text(
                  '${quote.formatTotal(amount)} × ${formatDecimal(BigInt.from(standardCoinValues[good.currency]!), 2)}'
                  ' ÷ ${formatDecimal(BigInt.from(coin.silverHundredths!), 2)} = ${marketAmount(amount)}',
                ),
            ],
            if (market != null && widget.selectedCoin != ' ' && coin == null)
              Text(
                'Kein belegter Kurs für ${good.currency} zur gewählten Marktwährung.',
              ),
            if (coin != null && market != null) ...[
              Text(
                'Umrechnung · ${coin.name} = ${formatDecimal(BigInt.from(coin.silverHundredths!), 2)} S',
              ),
              Text('Währungsbeleg · ${market.source}'),
            ],
            if (good.disputed && good.preferredPrice)
              Text(
                'Strittiger Quellenpreis · bevorzugter Wert nach ${good.decisionId}; abweichende Quellenpreise bleiben unten sichtbar.',
              ),
            if (qualityDetails?.source case final source?)
              Text('Ausführungsbeleg · $source'),
            if (list?.appliesQuality == true)
              Text(
                'Ausführungspreis = Quellenpreis × Qualitätsfaktor\n'
                '${quote.formatMinor(list!.amount)}'
                '${list.maximum == null ? '' : ' bis ${quote.formatMinor(list.maximum!)}'}'
                ' × ${quote.formatFactor()} = ${Quote(good, quality, null).formatListPrice(list)}',
              ),
            if (measuredOffer != null)
              Text(
                '${listedAmount(list!)} je ${good.unit} × $effect = $measuredOffer',
              ),
            if (stock != null) Text('Bestandsbeleg · ${stock.source}'),
            if (regionalOffer != null)
              Text(
                'Bedingtes Angebot = Listenpreis × Händlerfaktor\n'
                '${quote.formatTotal(listReference!)} × ${formatDecimal(BigInt.from(stock!.priceFactorBps!), 4)}'
                ' = ${quote.formatTotal(regionalOffer)}',
              ),
            if (quote.merchantFormula case final formula?) ...[
              Text('Händlerchance · ${good.availabilityRule!.source}'),
              const Text(
                'W20-Schwelle = Basis − Landabzüge − Seeabzüge − Gefahrensterne + Sortimentsmodifikator',
              ),
              Text(formula),
              Text(
                'Sortiment · ${_merchantQuality.label} · Ritterburgen & Spelunken S. 191',
              ),
            ] else if (route != null)
              const Text('Händlerchance offen · W20-Schwelle nicht belegt'),
            if (chance == 0)
              const Text(
                'Händlerchance 0 % · Ein Rechenpreis bleibt theoretisch.',
              ),
            if (quote.base case final base?)
              Text(
                'Einfacher Ursprungspreis · ${quote.formatMinor(base)} je ${good.unit}',
              ),
            if (quote.variant case final variant?)
              Text(
                '${manualMinor == null ? 'Konkreter Variantenpreis' : 'SL-Ursprungspreis'} · ${quote.formatMinor(variant)}',
              ),
            if (reference != null &&
                (quote.variant == null ||
                    reference != chosen ||
                    quality.minimum))
              Text(
                'Qualitätspreis = Einfacher Ursprungspreis × Qualitätsfaktor\n'
                '${quote.formatMinor(quote.base!)} × ${quote.formatFactor()}'
                ' = ${quality.minimum ? 'ab ' : ''}${quote.formatBase(reference)}',
              ),
            if (route != null) ...[
              Text(
                route.legs.isEmpty
                    ? 'Lokaler Bezug · $originName'
                    : '${stock?.status == StockStatus.regular ? 'Route' : 'Möglicher Beschaffungsweg'} · ${[originName, ...route.via.map(catalog.zoneName), targetName].join(' › ')}',
              ),
              Text(rateText('Land', quote.land, good.landRate)),
              Text(rateText('See', quote.sea, good.seaRate)),
              for (final crossing in catalog.crossingsFor(
                route,
                quote.origin!.zone,
                region!,
              ))
                Text(crossingLabel(crossing)),
              if (route.legs.isNotEmpty)
                Text(
                  'Optionale Lieferzeit · ${switch (_season) {
                    TradeSeason.spring || TradeSeason.autumn => 'W6 + 2 Wochen',
                    TradeSeason.winter => 'W6 + 4 Wochen',
                    TradeSeason.summer => 'W6 Wochen',
                    null => 'W6 Wochen. Frühjahr und Herbst W6 + 2, Winter W6 + 4 Wochen',
                  }} · GEO S. 135',
                ),
              for (final notice in seaNavigation) Text(notice),
              if (dangerZones.isNotEmpty)
                Text(
                  'Gefahrenzuschlag offen · ${dangerZones.join(', ')}. '
                  'Die Rechnung zeigt den Betrag vor Gefahr.',
                ),
              if (quote.transportFormula case final formula?) ...[
                const Text(
                  'Preis nach Transport = Preis der Ausführung × (1 + Landübergänge × Landsatz + Seeübergänge × Seesatz)',
                ),
                if (quote.dangerStars == 0 && duties.isEmpty && total != null)
                  _JournalSum(Text(formula))
                else
                  Text(formula),
              ],
              if (quote.dangerStars > 0)
                Text(
                  'Gefahr · ${quote.dangerStars} × 25 % auf den Preis nach Transport, −${quote.dangerStars} auf den W20-Schwellenwert. ${catalog.dangerRule!.source}',
                ),
              if (quote.dangerStars > 0 && total != null) ...[
                const Text(
                  'Preis nach Gefahr = Preis nach Transport × (1 + Gefahrensterne × 25 %)',
                ),
                (duties.isEmpty ? _JournalSum.new : _plain)(
                  Text(
                    '${quote.formatTotal(quote.beforeDanger!)} × (1 + ${quote.dangerStars} × 25 %) = $minimum${quote.formatTotal(total)}',
                  ),
                ),
              ],
              if (regionalEstimate != null && list != null) ...[
                const Text(
                  'Routenschätzung = Listenpreis ÷ Heimatfaktor × Transportfaktor × Gefahrenfaktor',
                ),
                Text(
                  '(${quote.formatListPrice(list)}) ÷ ${quote.origin!.listDivisor}'
                  ' × ${quote.transportFactor} × (1 + ${quote.dangerStars} × 25 %)'
                  ' = ${quote.regionalEstimate(quote.formatTotal)}',
                ),
              ],
              if (usesOutskirts)
                Text(
                  'Umlandpreis = Marktpreis × 1,10\n'
                  '${quote.formatTotal(total!)} × 1,10 = $outskirtsOriginal',
                ),
            ],
            if (alternative != null)
              Text(
                'Vergleichspreis mit Qualitätsfaktor · ${quality.minimum ? 'ab ' : ''}${quote.formatTotal(alternative)}',
              ),
            if (duties.isNotEmpty) ...[
              const Text('Zölle und Abgaben je Kaufeinheit'),
              for (final (index, duty) in duties.indexed) ...[
                Text('${duty.label} · ${duty.source}'),
                if (assessedDuties[index] case (final low, final high))
                  Text(
                    '${duty.rateBps == null ? '' : '${amountRange(BigInt.from(duty.rateBps!.$1), BigInt.from(duty.rateBps!.$2), quote.formatPercent)} vom Warenpreis = '}'
                    '${amountRange(low, high, quote.formatTotal)}',
                  )
                else
                  Text(
                    duty.amountMinor == null
                        ? 'Betrag offen'
                        : '${amountRange(BigInt.from(duty.amountMinor!), BigInt.from(duty.maximumMinor ?? duty.amountMinor!), (amount) => '${formatDecimal(amount, 2)} ${duty.currency}')} · Kurs offen',
                  ),
              ],
              if (total != null)
                _JournalSum(
                  Text(
                    '${hasOpenDuties ? 'Summe vor offenen Abgaben' : 'Warenpreis mit Abgaben'} = Warenpreis + Abgaben\n'
                    '$minimum${quote.formatTotal(total)} + ${amountRange(dutySum.lower, dutySum.upper, quote.formatTotal)} = ${withDuties(total, quote.formatTotal)}',
                  ),
                ),
            ],
            if (coin != null && firmSubtotal != null && !hasOpenDuties) ...[
              _choice(
                context: context,
                label: 'Fremdwährungszahlung · Geldwechsel',
                value: _exchangeSelection,
                choices: [
                  ('none', 'Nur Münzgegenwert anzeigen'),
                  ('open', 'Geldwechsel · Gebühr offen'),
                  for (var percent = 10; percent <= 30; percent++)
                    ('$percent', 'Geldwechsel · $percent % Einbehalt'),
                ],
                onChanged: (value) =>
                    setState(() => _exchangeSelection = value),
              ),
              if (_exchangeSelection != 'none') ...[
                const Text(
                  'Geldwechsel als SL-Szenario · Richtspanne 10–30 % gemäß GEO S. 141',
                ),
                if (gross == null)
                  Text(
                    'Nettogegenwert · ${amountRange(firmSubtotal.$1, firmSubtotal.$2, marketAmount)} · Zahlbetrag offen',
                  )
                else ...[
                  Text(
                    'Bruttogegenwert = Nettogegenwert ÷ (1 − Gebührensatz)\n'
                    '(${amountRange(firmSubtotal.$1, firmSubtotal.$2, quote.formatTotal)}) ÷ (1 − $exchangeRate %) = ${amountRange(gross.$1, gross.$2, quote.formatTotal)}',
                  ),
                  Text(
                    'Wechselgebühr · ${amountRange(gross.$1 - firmSubtotal.$1, gross.$2 - firmSubtotal.$2, marketAmount)}',
                  ),
                  Text(
                    'Bruttogegenwert · ${amountRange(gross.$1, gross.$2, marketAmount)}',
                  ),
                ],
              ],
            ],
          ]),
        ),
      ],
    );
    final bargain = FilledButton.tonalIcon(
      icon: const Icon(Icons.balance, size: 22),
      label: const FittedBox(child: Text('Feilschen')),
      onPressed: !canTrade
          ? null
          : () => showDialog<void>(
              context: context,
              builder: (_) => BargainingDialog(
                subject: good.name,
                market: market,
                selectedCoin: widget.selectedCoin,
                currency: good.currency,
                unit: purchaseUnit,
                reference: tradeReference,
                referenceStatus: tradeStatus,
                referenceEvidence: tradeEvidence,
                sourceScenarios: total == null ? good.sourcePrices : const [],
              ),
            ),
    );
    final addToBasket = widget.onAdd == null
        ? null
        : OutlinedButton.icon(
            icon: const Icon(Icons.add_shopping_cart, size: 22),
            label: const FittedBox(child: Text('In den Warenkorb')),
            onPressed: !canTrade
                ? null
                : () {
                    widget.onAdd!((
                      id: good.id,
                      name: good.name,
                      quality: craftingActive
                          ? _crafting.encode(quality.name)
                          : quality.name,
                      unit: purchaseUnit,
                      currency: good.currency,
                      reference: unavailableInBasket == null
                          ? tradeReference
                          : null,
                      status: unavailableInBasket ?? tradeStatus,
                      evidence: tradeEvidence ?? stock?.source,
                    ));
                    _showAdded();
                  },
          );
    final added = _added
        ? Semantics(
            liveRegion: true,
            child: Text(
              'Im Warenkorb',
              style: TextStyle(
                fontFamily: titleFont,
                fontStyle: FontStyle.italic,
                color: tokens.teal,
              ),
            ),
          )
        : null;
    return Column(
      children: [
        Expanded(child: details),
        SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(compact ? 16 : 60, 8, 16, 14),
            child: compact
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(child: bargain),
                          if (addToBasket != null) ...[
                            const SizedBox(width: 10),
                            Expanded(child: addToBasket),
                          ],
                        ],
                      ),
                      if (added != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: added,
                        ),
                    ],
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [bargain, ?addToBasket, ?added],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

extension on MarketPriceStatus {
  String get shortLabel => switch (this) {
    MarketPriceStatus.fixed => 'berechnet',
    MarketPriceStatus.preliminary => 'Zwischenpreis',
    MarketPriceStatus.conditional => 'bedingt',
    MarketPriceStatus.list => 'Listenpreis',
    MarketPriceStatus.sources => 'Quellenpreise',
    MarketPriceStatus.disputed => 'strittig',
    MarketPriceStatus.origin => 'Ursprungspreis',
    MarketPriceStatus.theoretical => 'Theoretisch · 0 %',
    MarketPriceStatus.unknown => 'Preis offen',
    MarketPriceStatus.unavailable => 'unverkäuflich',
  };
}

/// Eine Zeile im Warenverzeichnis: Ware links, Betrag als Spalte rechts.
class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.selected,
    required this.indent,
    required this.name,
    required this.meta,
    required this.stock,
    required this.amounts,
    required this.status,
    required this.statusColor,
    required this.favorite,
    required this.onTap,
  });

  final bool selected;
  final double indent;
  final String name;
  final String meta;
  final String? stock;
  final List<String> amounts;
  final String status;
  final Color statusColor;
  final Widget favorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = PhexTokens.of(context);
    final nameBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w500,
            color: tokens.ink,
          ),
        ),
        Text(meta, style: TextStyle(fontSize: 15, color: tokens.muted)),
        if (stock case final stock?)
          Text(
            stock,
            style: TextStyle(
              fontSize: 14,
              fontStyle: FontStyle.italic,
              color: tokens.muted,
            ),
          ),
      ],
    );
    final priceBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final amount in amounts)
          Text(
            amount,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: tokens.ink,
            ),
          ),
        Text(
          status,
          textAlign: TextAlign.end,
          style: TextStyle(
            fontSize: 14,
            fontStyle: FontStyle.italic,
            color: statusColor,
          ),
        ),
      ],
    );
    return Semantics(
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              gradient: selected
                  ? LinearGradient(
                      colors: [tokens.selection, tokens.selection.withAlpha(0)],
                      stops: const [.0, .9],
                    )
                  : null,
              border: Border(bottom: BorderSide(color: tokens.softRule)),
            ),
            child: Stack(
              children: [
                if (selected)
                  const Positioned(
                    left: 0,
                    top: 10,
                    child: CustomPaint(
                      size: Size(38, 22),
                      painter: _BookmarkPainter(),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(indent, 9, 4, 9),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked =
                          constraints.maxWidth < 380 ||
                          MediaQuery.textScalerOf(context).scale(20) > 26;
                      if (stacked) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(child: nameBlock),
                                favorite,
                              ],
                            ),
                            const SizedBox(height: 4),
                            Align(
                              alignment: Alignment.centerRight,
                              child: priceBlock,
                            ),
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(flex: 3, child: nameBlock),
                          const SizedBox(width: 10),
                          Expanded(flex: 2, child: priceBlock),
                          favorite,
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookmarkPainter extends CustomPainter {
  const _BookmarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width * .82, size.height / 2)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawShadow(path, Colors.black, 2, false);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff9a3a2a), Color(0xff6e241a)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_BookmarkPainter old) => false;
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
      appBar: phexAppBar(title: const Text('Listenpreise')),
      body: BookPage(
        child: Column(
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
                                          (line) => line.toLowerCase().contains(
                                            _query,
                                          ),
                                          orElse: () => '',
                                        )
                                        .trim(),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => Scaffold(
                                  appBar: phexAppBar(title: Text(label)),
                                  body: BookPage(
                                    child: ListView.separated(
                                      padding: const EdgeInsets.all(16),
                                      itemCount: page.lines.length,
                                      separatorBuilder: (_, _) =>
                                          const Divider(height: 12),
                                      itemBuilder: (context, index) =>
                                          DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: index.isEven
                                                  ? Theme.of(context)
                                                        .colorScheme
                                                        .surfaceContainerHigh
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
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 7,
                                                  ),
                                              child: SelectableText(
                                                page.lines[index]
                                                    .trim()
                                                    .replaceAll(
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
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ergebniszeile des Rechenwegs, die mit Doppelstrich abgeschlossen wird.
class _JournalSum extends StatelessWidget {
  const _JournalSum(this.text);

  final Text text;

  @override
  Widget build(BuildContext context) => text;
}

Widget _plain(Text text) => text;

/// Rechenweg als Buchungsjournal. Zeilentypen:
/// - Summe: ausdrücklich mit [_JournalSum] markiert, fett mit Doppelstrich.
/// - Formel: „Name = Rechenvorschrift“ ohne Zahlen links vom Gleichheitszeichen,
///   kursiv und gedämpft.
/// - Rechnung: Zeile mit Zahlen links vom Gleichheitszeichen.
/// - Beleg: Fundstellen, kursiv und klein.
/// - Posten: alle übrigen Zeilen mit feiner Linie.
List<Widget> _journal(BuildContext context, List<Widget> lines) {
  final tokens = PhexTokens.of(context);
  final evidence = RegExp(r'^(Beleg|\w*beleg|Händlerchance ·)');
  // Zahlen zählen nur als eigene Werte, nicht als Teil von Bezeichnungen wie „W20“.
  final digit = RegExp(r'(?<![\wÄÖÜäöüß])\d');
  bool computes(String text) => text
      .split('\n')
      .any(
        (line) =>
            line.contains(' = ') && digit.hasMatch(line.split(' = ').first),
      );
  Widget styled(Widget line, TextStyle style, {EdgeInsets? padding}) => Padding(
    padding: padding ?? const EdgeInsets.symmetric(vertical: 3),
    child: DefaultTextStyle.merge(style: style, child: line),
  );
  return [
    for (final line in lines)
      if (line is _JournalSum)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 6, bottom: 4),
          padding: const EdgeInsets.only(top: 3, bottom: 4),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: tokens.rule)),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: tokens.rule)),
            ),
            child: styled(
              line.text,
              TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 18,
                color: tokens.ink,
              ),
              padding: const EdgeInsets.only(top: 4),
            ),
          ),
        )
      else if (line is Text && (line.data ?? '').contains(' = '))
        computes(line.data!)
            ? styled(
                line,
                TextStyle(fontSize: 17, color: tokens.ink),
                padding: const EdgeInsets.only(left: 12, top: 2, bottom: 6),
              )
            : styled(
                line,
                TextStyle(
                  fontStyle: FontStyle.italic,
                  fontSize: 15,
                  color: tokens.muted,
                ),
                padding: const EdgeInsets.only(top: 6),
              )
      else if (line is Text && evidence.hasMatch(line.data ?? ''))
        styled(
          line,
          TextStyle(
            fontStyle: FontStyle.italic,
            fontSize: 14.5,
            color: tokens.muted,
          ),
          padding: const EdgeInsets.only(bottom: 3),
        )
      else
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tokens.softRule)),
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(fontSize: 17, color: tokens.ink),
            child: line,
          ),
        ),
  ];
}

/// Handelsweg im Kontorbuch: Raute als Auswahl, Punktlinie zum Betrag.
class _RouteEntry extends StatelessWidget {
  const _RouteEntry({
    required this.selected,
    required this.title,
    required this.amount,
    required this.note,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String amount;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = PhexTokens.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(3, 7, 10, 0),
                    child: Transform.rotate(
                      angle: .785398,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: selected ? PhexTokens.tealSeal : null,
                          border: Border.all(
                            color: selected ? tokens.ink : tokens.rule,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Flexible(
                    flex: 3,
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: selected ? FontWeight.w600 : null,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                  const Expanded(child: DotLeader()),
                  Text(
                    amount,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 25),
                child: Text(
                  selected ? '$note · gewählt' : note,
                  style: TextStyle(
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                    color: selected ? tokens.teal : tokens.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
