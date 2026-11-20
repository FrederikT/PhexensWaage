import 'dart:math';

import 'package:flutter/material.dart';

import 'catalog.dart';
import 'market_money.dart';
import 'pricing.dart';
import 'talent_check.dart';
import 'trade_theme.dart';

enum BargainingCheck {
  pending('Ausstehend'),
  success('Gelungen'),
  failure('Misslungen');

  const BargainingCheck(this.label);
  final String label;
}

final _hundred = BigInt.from(100);

int bargainingDiscount(int difficulty, {int counter = 0}) =>
    max(0, 5 * (difficulty - counter + 1));

class BargainingDialog extends StatefulWidget {
  const BargainingDialog({
    super.key,
    required this.currency,
    required this.unit,
    this.subject,
    this.market,
    this.selectedCoin,
    this.reference,
    this.referenceStatus,
    this.referenceEvidence,
    this.sourceScenarios = const [],
  });

  final String currency, unit;
  final String? subject;
  final MarketCurrency? market;
  final String? selectedCoin;
  final BigInt? reference;
  final String? referenceStatus;
  final String? referenceEvidence;
  final List<SourcePrice> sourceScenarios;

  @override
  State<BargainingDialog> createState() => _BargainingDialogState();
}

class _BargainingDialogState extends State<BargainingDialog> {
  late bool _useReference =
      widget.reference != null && widget.referenceStatus == null;
  bool _markup = true;
  bool _selling = false;
  final _producer = TextEditingController();
  final _tradeTap = TextEditingController();
  int? get _tradePoints {
    if (_tradeTap.text.trim().isEmpty) return 0;
    final points = int.tryParse(_tradeTap.text.trim());
    return points != null && points >= 0 && points <= 999 ? points : null;
  }

  int get _effectiveDifficulty => _selling
      ? min(9, _difficulty + appraisalBonus(_tradePoints ?? 0))
      : _difficulty;
  String _manual = '';
  int _difficulty = 0;
  int _counter = 0;
  BargainingCheck _check = BargainingCheck.pending;
  bool _diceMode = false;
  final _attributes = List.generate(3, (_) => TextEditingController());
  final _dice = List.generate(3, (_) => TextEditingController());
  final _talent = TextEditingController();
  final _modifier = TextEditingController();
  final _appraisal = TextEditingController();
  bool _useAppraisal = false;
  int? _scenarioIndex;

  TalentResult? _rollResult() {
    int? number(TextEditingController field, int min, int max) {
      final value = int.tryParse(field.text.trim());
      return value != null && value >= min && value <= max ? value : null;
    }

    final attributes = _attributes
        .map((field) => number(field, 1, 99))
        .toList();
    final dice = _dice.map((field) => number(field, 1, 20)).toList();
    final talent = number(_talent, -99, 99);
    final appraisalPoints = _useAppraisal ? number(_appraisal, 0, 999) : 0;
    final modifier = _modifier.text.trim().isEmpty
        ? 0
        : number(_modifier, -99, 99);
    if (attributes.contains(null) ||
        dice.contains(null) ||
        talent == null ||
        appraisalPoints == null ||
        (_selling && _tradePoints == null) ||
        modifier == null) {
      return null;
    }
    return talentCheck(
      attributes: (attributes[0]!, attributes[1]!, attributes[2]!),
      dice: (dice[0]!, dice[1]!, dice[2]!),
      talent: talent,
      modifier:
          modifier + _effectiveDifficulty - appraisalBonus(appraisalPoints),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scenario = _scenarioIndex == null
        ? null
        : widget.sourceScenarios[_scenarioIndex!];
    final reference = scenario == null
        ? widget.reference
        : BigInt.from(scenario.amount) * BigInt.from(100000000);
    final manualAmount = parseAmount(_manual, places: 10);
    // Keep two additional places for each percentage operation.
    final start = _useReference && reference != null
        ? reference * BigInt.from(_markup ? 125 : 100)
        : manualAmount == null
        ? null
        : manualAmount * _hundred;
    final result = _diceMode ? _rollResult() : null;
    final check = !_diceMode
        ? _check
        : result == null
        ? BargainingCheck.pending
        : result.success
        ? BargainingCheck.success
        : BargainingCheck.failure;
    final potentialDiscount = bargainingDiscount(
      _effectiveDifficulty,
      counter: _counter,
    );
    final percent = check == BargainingCheck.success ? potentialDiscount : 0;
    final producer = parseAmount(_producer.text, places: 10);
    final end = start == null || (_selling && _tradePoints == null)
        ? null
        : _selling
        ? producer == null
              ? null
              : negotiatedSale(start, producer * _hundred, percent)
        : start * BigInt.from(100 - percent);
    final coin = localCoin(
      widget.market,
      widget.currency,
      selected: widget.selectedCoin,
    );
    String money(BigInt value, int places) {
      final original = '${formatDecimal(value, places)} ${widget.currency}';
      return coin == null
          ? original
          : '${localAmount(value, widget.currency, coin, places: places)} ($original)';
    }

    Widget valueField(
      TextEditingController controller,
      String label, {
      bool signed = false,
    }) => TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(signed: signed),
      decoration: InputDecoration(labelText: label),
      onChanged: (_) => setState(() {}),
    );

    return LedgerDialog(
      title: Text(
        widget.subject == null ? 'Feilschen' : 'Feilschen · ${widget.subject}',
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      scrollable: true,
      content: SizedBox(
        width: 430,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            LedgerSelect<String>(
              label: 'Handelsfall',
              value: _selling ? 'sell' : 'buy',
              choices: const [
                ('buy', 'Einkauf · HKK S. 183'),
                ('sell', 'Verkauf an Großhändler · HKK S. 185–186'),
              ],
              onChanged: (value) => setState(() {
                _selling = value == 'sell';
                _useReference =
                    !_selling &&
                    widget.reference != null &&
                    widget.referenceStatus == null;
                _useAppraisal = false;
                _check = BargainingCheck.pending;
              }),
            ),
            if (widget.referenceStatus case final status?) Text(status),
            if (widget.referenceEvidence case final evidence?) Text(evidence),
            if (widget.sourceScenarios.isNotEmpty)
              LedgerSelect<int>(
                label: 'Quellenwert als Szenario',
                value: _scenarioIndex,
                choices: [
                  for (final (index, price) in widget.sourceScenarios.indexed)
                    (
                      index,
                      '${formatDecimal(BigInt.from(price.amount), 2)} ${widget.currency} · ${price.source}',
                    ),
                ],
                onChanged: (index) => setState(() {
                  _scenarioIndex = index;
                  _useReference = false;
                }),
              ),
            if (scenario != null) Text('Szenario · ${scenario.basis}'),
            if (reference != null && !_selling) ...[
              Text('Referenz · ${money(reference, 10)} je ${widget.unit}'),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _useReference,
                title: const Text('Referenz als Basis verwenden'),
                onChanged: (value) => setState(() => _useReference = value!),
              ),
            ],
            if (_useReference)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _markup,
                title: const Text('25 % Aufschlag auf die Referenz'),
                onChanged: (value) => setState(() => _markup = value!),
              )
            else
              TextField(
                key: const ValueKey('manual-offer'),
                controller: _manualController,
                onChanged: (value) => setState(() => _manual = value),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: _selling
                      ? 'Örtlicher Ankaufspreis in ${widget.currency}'
                      : 'Startangebot in ${widget.currency}',
                  errorText: _manual.trim().isNotEmpty && manualAmount == null
                      ? amountInputHint
                      : null,
                ),
              ),
            if (_selling) ...[
              const Text(
                'Ankaufspreis des Großhändlers eingeben. Ein Endkunden-Listenpreis ist eine andere Preisbasis. HKK S. 185–186.',
              ),
              TextField(
                controller: _producer,
                decoration: InputDecoration(
                  labelText:
                      'Herstellerpreis in ${widget.currency} je ${widget.unit}',
                  errorText:
                      _producer.text.trim().isNotEmpty && producer == null
                      ? amountInputHint
                      : null,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
              valueField(_tradeTap, 'TaP* der gelungenen Handel-Probe'),
              Text(
                'Handel-Ergebnis: je 3 TaP* ein Punkt Zuschlag; insgesamt +$_effectiveDifficulty, höchstens +9. HKK S. 186.',
              ),
            ],
            const SizedBox(height: 12),
            LedgerSelect<int>(
              label: 'Freiwillige Erschwernis',
              value: _difficulty,
              choices: [
                for (var step = 0; step <= 9; step++)
                  (step, '+$step · ${bargainingDiscount(step)} % bei Erfolg'),
              ],
              onChanged: (value) => setState(() {
                _difficulty = value!;
                _check = BargainingCheck.pending;
              }),
            ),
            const SizedBox(height: 12),
            LedgerSelect<int>(
              label: _selling
                  ? 'Gelungene Gegenprobe des Abnehmers'
                  : 'Gelungene Gegenprobe des Händlers',
              value: _counter,
              choices: [
                (0, 'Ohne wirksamen Abzug'),
                for (var step = 1; step <= 9; step++) (step, '+$step'),
              ],
              onChanged: (value) => setState(() => _counter = value!),
            ),
            if (_counter > 0)
              const Text(
                'Abzug vom Käuferzuschlag · Handelsherr und Kiepenkerl, S. 183',
              ),
            if (start != null && !_selling)
              Text(
                'Mögliche Ersparnis: ${money(start * BigInt.from(potentialDiscount), 14)} bei gelungener Probe.',
              ),
            const SizedBox(height: 12),
            if (!_selling)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _useAppraisal,
                title: const Text('Begutachtung gelungen'),
                onChanged: (value) => setState(() => _useAppraisal = value!),
              ),
            if (_useAppraisal) ...[
              valueField(_appraisal, 'TaP* der gelungenen Begutachtung'),
              Text(
                'Probenbonus: ${appraisalBonus(int.tryParse(_appraisal.text.trim()) ?? 0)} · je 3 TaP* ein Punkt; Handelsherr und Kiepenkerl S. 183',
              ),
              if (!_diceMode)
                const Text(
                  'Diesen Bonus bei der extern gewürfelten Feilschenprobe berücksichtigen.',
                ),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('3W20-Probe auswerten'),
              value: _diceMode,
              onChanged: (value) => setState(() => _diceMode = value),
            ),
            if (_diceMode) ...[
              for (var index = 0; index < 3; index++)
                Row(
                  children: [
                    Expanded(
                      child: valueField(
                        _attributes[index],
                        ['MU', 'IN', 'CH'][index],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: valueField(_dice[index], 'Wurf ${index + 1}'),
                    ),
                  ],
                ),
              Row(
                children: [
                  Expanded(child: valueField(_talent, 'TaW', signed: true)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: valueField(
                      _modifier,
                      'Situativer Modifikator',
                      signed: true,
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  final random = Random();
                  for (final field in _dice) {
                    field.text = '${random.nextInt(20) + 1}';
                  }
                }),
                icon: const Icon(Icons.casino_outlined),
                label: const Text('3W20 würfeln'),
              ),
              if (result != null) ...[
                Text(
                  'Probe · ${check.label}${result.automatic ? ' (automatisch)' : ''}',
                ),
                Text('Modifizierter TaW · ${result.adjustedTalent}'),
                if (!result.automatic && result.adjustedTalent >= 0)
                  Text('Ausgleich · ${result.pointsSpent} Punkte benötigt'),
                Text('TaP* · ${result.remaining}'),
              ] else
                const Text(
                  'Eigenschaften, Talentwert und drei Würfe von 1 bis 20 eingeben.',
                ),
            ] else ...[
              const Text('Ergebnis der Probe'),
              Wrap(
                spacing: 8,
                children: [
                  for (final option in BargainingCheck.values)
                    ChoiceChip(
                      label: Text(option.label),
                      selected: _check == option,
                      onSelected: (_) => setState(() => _check = option),
                    ),
                ],
              ),
            ],
            if (start != null) ...[
              const Divider(),
              Text('Startangebot · ${money(start, 12)} je ${widget.unit}'),
              if (check != BargainingCheck.pending && end != null) ...[
                Text(
                  '${_selling ? 'Aufschlag auf den Herstellerpreis' : 'Rabatt'} · $percent %',
                ),
                Text(
                  _selling
                      ? '${money(start, 12)} + ${money(producer! * _hundred, 12)} × $percent % = ${money(end, 14)}'
                      : '${money(start, 12)} × (1 − $percent %) = ${money(end, 14)}',
                ),
                Text(
                  'Ausgehandelter Preis · ${money(end, 14)} je ${widget.unit}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Schließen'),
        ),
      ],
    );
  }

  final _manualController = TextEditingController();

  @override
  void dispose() {
    _manualController.dispose();
    for (final field in [
      ..._attributes,
      ..._dice,
      _talent,
      _modifier,
      _appraisal,
      _producer,
      _tradeTap,
    ]) {
      field.dispose();
    }
    super.dispose();
  }
}
