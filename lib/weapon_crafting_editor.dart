import 'package:flutter/material.dart';

import 'trade_theme.dart';
import 'weapon_crafting.dart';

class WeaponCraftingEditor extends StatelessWidget {
  const WeaponCraftingEditor({
    super.key,
    required this.kind,
    required this.value,
    required this.onChanged,
  });

  final WeaponKind kind;
  final WeaponCrafting value;
  final ValueChanged<WeaponCrafting> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget points(
      String label,
      int selected,
      int maximum,
      WeaponCrafting Function(int) change,
    ) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LedgerSelect<int>(
        label: label,
        value: selected,
        choices: [
          for (var step = 0; step <= maximum; step++)
            if (change(step).validate(kind) == null) (step, '$step'),
        ],
        onChanged: (step) {
          if (step != null) onChanged(change(step));
        },
      ),
    );
    final melee = {
      WeaponKind.blade,
      WeaponKind.restrictedBlade,
      WeaponKind.melee,
      WeaponKind.restrictedMelee,
    }.contains(kind);
    final blade =
        kind == WeaponKind.blade || kind == WeaponKind.restrictedBlade;
    return ExpansionTile(
      title: const ChapterTitle('Waffe anfertigen'),
      childrenPadding: const EdgeInsets.symmetric(horizontal: 12),
      children: [
        const Text(
          'WdS S. 185–189 · Preis einer besonderen Auftragswaffe. '
          'Ein passender Handwerker, Werkzeug und Fertigungskenntnisse sind erforderlich.',
        ),
        LedgerSelect<int>(
          label: 'Handwerker-TaW',
          value: value.skill,
          choices: [
            for (var skill = 15; skill <= 30; skill++)
              if (value.copyWith(skill: skill).validate(kind) == null)
                (skill, '$skill'),
          ],
          onChanged: (skill) {
            if (skill != null) onChanged(value.copyWith(skill: skill));
          },
        ),
        const SizedBox(height: 8),
        if (melee ||
            kind == WeaponKind.throwing ||
            kind == WeaponKind.throwingKnife) ...[
          points(
            'BF-Senkung in Punkten',
            value.bf,
            value.skill >= 18 ? 7 : 5,
            (bf) => value.copyWith(bf: bf),
          ),
          points(
            'Zusätzliche TP',
            value.tp,
            value.skill >= 18 ? 3 : 2,
            (tp) => value.copyWith(tp: tp),
          ),
        ],
        if (kind == WeaponKind.blade || kind == WeaponKind.melee) ...[
          points(
            'Persönliche Waffe · INI-Bonus',
            value.ini,
            1,
            (ini) => value.copyWith(ini: ini),
          ),
          points(
            'Persönliche Waffe · AT-WM-Bonus',
            value.attack,
            1,
            (attack) => value.copyWith(attack: attack),
          ),
          points(
            'Persönliche Waffe · PA-WM-Bonus',
            value.parry,
            1,
            (parry) => value.copyWith(parry: parry),
          ),
        ],
        if (kind == WeaponKind.bow)
          points(
            'Verringerte Bogen-KK',
            value.bowStrength,
            2,
            (strength) => value.copyWith(bowStrength: strength),
          ),
        if ({
          WeaponKind.bow,
          WeaponKind.crossbow,
          WeaponKind.throwing,
        }.contains(kind))
          points(
            'Persönliche Waffe · FK-Erleichterung',
            value.ranged,
            2,
            (ranged) => value.copyWith(ranged: ranged),
          ),
        if (blade) ...[
          LedgerSelect<WeaponMaterial>(
            label: 'Waffenmaterial',
            value: value.material,
            choices: [
              for (final material in WeaponMaterial.values)
                if (value.copyWith(material: material).validate(kind) == null)
                  (material, material.label),
            ],
            onChanged: (material) {
              if (material != null)
                onChanged(value.copyWith(material: material));
            },
          ),
          CheckboxListTile(
            title: const Text('Berufsgeheimnis der gewählten Technik bekannt'),
            value: value.secretKnown,
            onChanged: (known) => onChanged(
              value.copyWith(
                secretKnown: known,
                technique: known == false && value.technique.secret
                    ? WeaponTechnique.standard
                    : value.technique,
              ),
            ),
          ),
          LedgerSelect<WeaponTechnique>(
            label: 'Schmiedetechnik',
            value: value.technique,
            choices: [
              for (final technique in WeaponTechnique.values)
                if (value.copyWith(technique: technique).validate(kind) == null)
                  (technique, technique.label),
            ],
            onChanged: (technique) {
              if (technique != null)
                onChanged(value.copyWith(technique: technique));
            },
          ),
          const Text(
            'Persönliche Metallwaffen erfordern TaW 18 und gutes Material '
            '(Maraskanstahl oder Zwergenstahl). Eisenguss ist eine eigene Fertigungsweise. '
            'Magische Metalle benötigen einen eigenen Gewichts- und Legierungsbeleg. '
            'Zwergenspan ist unverkäuflich.',
          ),
        ],
        if (kind == WeaponKind.restrictedBlade ||
            kind == WeaponKind.restrictedMelee ||
            kind == WeaponKind.throwingKnife)
          const Text(
            'Nahkampfpersonalisierung für diesen Typ ausgeschlossen '
            'oder bislang nicht einzeln belegt.',
          ),
        if (value.active) ...[
          Text('Sonderanfertigung · ${value.label}'),
          Text(
            'Preisfaktor · ${value.factorFormula} = ${(value.factorBps / 10000).toString().replaceAll('.', ',')}',
          ),
          TextButton(
            onPressed: () => onChanged(const WeaponCrafting()),
            child: const Text('Standardwaffe verwenden'),
          ),
        ],
      ],
    );
  }
}
