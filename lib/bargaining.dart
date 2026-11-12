import 'package:flutter/material.dart';

import 'catalog.dart';
import 'market_money.dart';
import 'pricing.dart';

enum BargainingCheck {
  pending('Ausstehend'),
  success('Gelungen'),
  failure('Misslungen');

  const BargainingCheck(this.label);
  final String label;
}

final _amountScale = BigInt.from(10).pow(10);
final _hundred = BigInt.from(100);

class BargainingDialog extends StatefulWidget {
  const BargainingDialog({
    super.key,
    required this.currency,
    required this.unit,
    this.subject,
    this.market,
    this.reference,
    this.referenceStatus,
  });

  final String currency, unit;
  final String? subject;
  final MarketCurrency? market;
  final BigInt? reference;
  final String? referenceStatus;

  @override
  State<BargainingDialog> createState() => _BargainingDialogState();
}

class _BargainingDialogState extends State<BargainingDialog> {
  late bool _useReference =
      widget.reference != null && widget.referenceStatus == null;
  bool _markup = true;
  String _manual = '';
  int _difficulty = 0;
  BargainingCheck _check = BargainingCheck.pending;

  @override
  Widget build(BuildContext context) {
    final reference = widget.reference;
    final manual = RegExp(
      r'^([0-9]{1,15})(?:[,.]([0-9]{1,10}))?$',
    ).firstMatch(_manual.trim());
    final manualAmount = manual == null
        ? null
        : BigInt.parse(manual[1]!) * _amountScale +
              BigInt.parse((manual[2] ?? '').padRight(10, '0'));
    // Keep two additional places for each percentage operation.
    final start = _useReference && reference != null
        ? reference * BigInt.from(_markup ? 125 : 100)
        : manualAmount == null
        ? null
        : manualAmount * _hundred;
    final percent = _check == BargainingCheck.success
        ? 5 * (_difficulty + 1)
        : 0;
    final end = start == null ? null : start * BigInt.from(100 - percent);
    final coin = localCoin(widget.market, widget.currency);
    String money(BigInt value, int places) {
      final original = '${formatDecimal(value, places)} ${widget.currency}';
      return coin == null
          ? original
          : '${localAmount(value, widget.currency, coin, places: places)} ($original)';
    }

    return AlertDialog(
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
            if (reference != null) ...[
              Text('Referenz · ${money(reference, 10)} je ${widget.unit}'),
              if (widget.referenceStatus case final status?) Text(status),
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
                  labelText: 'Startangebot in ${widget.currency}',
                  errorText: _manual.isNotEmpty && manual == null
                      ? 'Gib einen Betrag mit Dezimalkomma ein.'
                      : null,
                ),
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _difficulty,
              decoration: const InputDecoration(
                labelText: 'Freiwillige Erschwernis',
              ),
              items: [
                for (var step = 0; step <= 9; step++)
                  DropdownMenuItem(value: step, child: Text('+$step')),
              ],
              onChanged: (value) => setState(() {
                _difficulty = value!;
                _check = BargainingCheck.pending;
              }),
            ),
            const SizedBox(height: 12),
            const Text('Ergebnis der Probe'),
            Wrap(
              spacing: 8,
              children: [
                for (final check in BargainingCheck.values)
                  ChoiceChip(
                    label: Text(check.label),
                    selected: _check == check,
                    onSelected: (_) => setState(() => _check = check),
                  ),
              ],
            ),
            if (start != null) ...[
              const Divider(),
              Text('Startangebot · ${money(start, 12)} je ${widget.unit}'),
              if (_check != BargainingCheck.pending && end != null) ...[
                Text('Rabatt · $percent %'),
                Text(
                  '${money(start, 12)} × (1 − $percent %) = ${money(end, 14)}',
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
    super.dispose();
  }
}
