import 'dart:convert';

enum WeaponKind {
  blade,
  restrictedBlade,
  melee,
  restrictedMelee,
  bow,
  crossbow,
  throwing,
  throwingKnife,
}

enum WeaponMaterial {
  steel('Gewöhnlicher Stahl', 0),
  dwarfSteel('Zwergenstahl', 50000),
  maraskanSteel('Maraskanstahl', 30000),
  greatRiverSteel('Großer-Fluss-Stahl', 15000),
  khunchomSteel('Khunchomer Stahl', 15000),
  premOre('Premer Erz', 7500),
  uhdenbergOre('Uhdenberger Erz', 7500);

  const WeaponMaterial(this.label, this.factorBps);
  final String label;
  final int factorBps;
}

enum WeaponTechnique {
  standard('Übliche Fertigung', 0, false),
  castIron('Eisenguss', 7500, false),
  iron('Eisenwaffe', 7500, false),
  folded3('3-fach geflämmt', 20000, true),
  folded12('12-fach geflämmt', 40000, true),
  folded33('33-fach geflämmt', 120000, true),
  clay('Lehmbachtechnik', 20000, true),
  orc('Orkische Schmiede', 15000, false);

  const WeaponTechnique(this.label, this.factorBps, this.secret);
  final String label;
  final int factorBps;
  final bool secret;
}

class WeaponCrafting {
  const WeaponCrafting({
    this.bf = 0,
    this.tp = 0,
    this.ini = 0,
    this.attack = 0,
    this.parry = 0,
    this.bowStrength = 0,
    this.ranged = 0,
    this.skill = 15,
    this.secretKnown = false,
    this.material = WeaponMaterial.steel,
    this.technique = WeaponTechnique.standard,
  });

  final int bf, tp, ini, attack, parry, bowStrength, ranged, skill;
  final bool secretKnown;
  final WeaponMaterial material;
  final WeaponTechnique technique;

  WeaponCrafting copyWith({
    int? bf,
    int? tp,
    int? ini,
    int? attack,
    int? parry,
    int? bowStrength,
    int? ranged,
    int? skill,
    bool? secretKnown,
    WeaponMaterial? material,
    WeaponTechnique? technique,
  }) => WeaponCrafting(
    bf: bf ?? this.bf,
    tp: tp ?? this.tp,
    ini: ini ?? this.ini,
    attack: attack ?? this.attack,
    parry: parry ?? this.parry,
    bowStrength: bowStrength ?? this.bowStrength,
    ranged: ranged ?? this.ranged,
    skill: skill ?? this.skill,
    secretKnown: secretKnown ?? this.secretKnown,
    material: material ?? this.material,
    technique: technique ?? this.technique,
  );

  bool get active =>
      bf + tp + ini + attack + parry + bowStrength + ranged > 0 ||
      material != WeaponMaterial.steel ||
      technique != WeaponTechnique.standard;
  bool get personal => ini + attack + parry + bowStrength + ranged > 0;

  String? validate(WeaponKind kind) {
    final melee = {
      WeaponKind.blade,
      WeaponKind.restrictedBlade,
      WeaponKind.melee,
      WeaponKind.restrictedMelee,
    }.contains(kind);
    if ([
          bf,
          tp,
          ini,
          attack,
          parry,
          bowStrength,
          ranged,
        ].any((value) => value < 0) ||
        skill < 0 ||
        skill > 30)
      return 'Ungültige Fertigungswerte.';
    if (active && skill < 15)
      return 'Besondere Waffen erfordern einen Handwerker mit TaW 15.';
    if (bf > (skill >= 18 ? 7 : 5) || tp > (skill >= 18 ? 3 : 2)) {
      return 'Die Verbesserung überschreitet die Grenze des Handwerkers.';
    }
    if ((bf > 0 || tp > 0) &&
        !melee &&
        kind != WeaponKind.throwing &&
        kind != WeaponKind.throwingKnife) {
      return 'TP und BF lassen sich hier nur für Nahkampf- und Wurfwaffen verbessern.';
    }
    if (ini > 1 ||
        attack > 1 ||
        parry > 1 ||
        ((ini + attack + parry > 0) &&
            kind != WeaponKind.blade &&
            kind != WeaponKind.melee)) {
      return 'Dieser Waffentyp erlaubt die gewählte Nahkampfpersonalisierung nicht.';
    }
    if (bowStrength > 2 || (bowStrength > 0 && kind != WeaponKind.bow)) {
      return 'Die KK-Voraussetzung lässt sich nur bei Bögen um bis zu zwei Punkte senken.';
    }
    if (ranged > 2 ||
        (ranged > 0 &&
            !{
              WeaponKind.bow,
              WeaponKind.crossbow,
              WeaponKind.throwing,
            }.contains(kind))) {
      return 'Diese Waffe erlaubt die gewählte FK-Personalisierung nicht.';
    }
    if (material != WeaponMaterial.steel ||
        technique != WeaponTechnique.standard) {
      if (kind != WeaponKind.blade && kind != WeaponKind.restrictedBlade) {
        return 'Die Metallkombination braucht eine belegte Metallklinge.';
      }
      if (personal &&
          (skill < 18 ||
              !{
                WeaponMaterial.dwarfSteel,
                WeaponMaterial.maraskanSteel,
              }.contains(material))) {
        return 'Persönliche Metallwaffen brauchen TaW 18 und gutes Material.';
      }
    }
    if (technique.secret && !secretKnown)
      return 'Das Berufsgeheimnis der Technik muss bekannt sein.';
    return null;
  }

  List<int> get _factors => [
    for (var point = 0; point < bf; point++) 20000,
    for (var point = 0; point < tp; point++) 30000,
    for (var point = 0; point < ini + attack + parry + ranged; point++) 50000,
    for (var point = 0; point < bowStrength; point++) 30000,
    if (material.factorBps != 0) material.factorBps,
    if (technique.factorBps != 0) technique.factorBps,
  ];

  int get factorBps {
    final higher = _factors
        .where((factor) => factor >= 10000)
        .fold(0, (a, b) => a + b);
    var result = higher == 0 ? 10000 : higher;
    for (final factor in _factors.where((factor) => factor < 10000)) {
      result = result * factor ~/ 10000;
    }
    return result;
  }

  String get label => [
    if (bf > 0) 'BF −$bf',
    if (tp > 0) 'TP +$tp',
    if (ini > 0) 'INI +$ini',
    if (attack > 0) 'AT-WM +$attack',
    if (parry > 0) 'PA-WM +$parry',
    if (bowStrength > 0) 'Bogen-KK −$bowStrength',
    if (ranged > 0) 'FK −$ranged',
    if (material != WeaponMaterial.steel) material.label,
    if (technique != WeaponTechnique.standard) technique.label,
  ].join(', ');

  String get factorFormula {
    String number(int value) => value % 10000 == 0
        ? '${value ~/ 10000}'
        : (value / 10000).toString().replaceAll('.', ',');
    final higher = _factors
        .where((value) => value >= 10000)
        .map(number)
        .toList();
    final lower = _factors.where((value) => value < 10000).map(number);
    return [
      if (higher.isNotEmpty) '(${higher.join(' + ')})' else '1',
      ...lower,
    ].join(' × ');
  }

  String encode(String quality) =>
      '$quality\nWdS:${jsonEncode({'bf': bf, 'tp': tp, 'ini': ini, 'attack': attack, 'parry': parry, 'bowStrength': bowStrength, 'ranged': ranged, 'skill': skill, 'secretKnown': secretKnown, 'material': material.name, 'technique': technique.name})}';

  static ({String quality, WeaponCrafting? crafting}) decode(String value) {
    final split = value.indexOf('\nWdS:');
    if (split < 0) return (quality: value, crafting: null);
    try {
      final data =
          jsonDecode(value.substring(split + 5)) as Map<String, dynamic>;
      return (
        quality: value.substring(0, split),
        crafting: WeaponCrafting(
          bf: data['bf'] as int,
          tp: data['tp'] as int,
          ini: data['ini'] as int,
          attack: data['attack'] as int,
          parry: data['parry'] as int,
          bowStrength: data['bowStrength'] as int,
          ranged: data['ranged'] as int,
          skill: data['skill'] as int,
          secretKnown: data['secretKnown'] as bool,
          material: WeaponMaterial.values.byName(data['material'] as String),
          technique: WeaponTechnique.values.byName(data['technique'] as String),
        ),
      );
    } catch (_) {
      return (quality: value, crafting: null);
    }
  }
}

String basketQualityLabel(String encoded) {
  final decoded = WeaponCrafting.decode(encoded);
  return decoded.crafting == null
      ? encoded
      : '${decoded.quality} · Sonderanfertigung · ${decoded.crafting!.label}';
}
