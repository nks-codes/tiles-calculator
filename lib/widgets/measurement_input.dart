import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/units.dart';
import '../core/validation.dart';
import '../models/measurement.dart';

/// A number field with its own unit selector, so every field can use a
/// different unit (for example room in metres, tile in inches).
class MeasurementInput extends StatefulWidget {
  const MeasurementInput({
    super.key,
    required this.label,
    required this.initial,
    required this.limits,
    required this.onChanged,
    this.helper,
  });

  final String label;
  final Measurement initial;
  final FieldLimits limits;
  final String? helper;

  /// Called with the new value, or null while the text is not a valid number.
  final ValueChanged<Measurement?> onChanged;

  @override
  State<MeasurementInput> createState() => _MeasurementInputState();
}

class _MeasurementInputState extends State<MeasurementInput> {
  late final TextEditingController _controller;
  late LengthUnit _unit;

  @override
  void initState() {
    super.initState();
    _unit = widget.initial.unit;
    _controller = TextEditingController(
      text: formatNumber(widget.initial.valueInUnit, maxDecimals: 3),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Measurement? _current() {
    final v = parseNumber(_controller.text);
    if (v == null) return null;
    return Measurement.fromValue(v, _unit);
  }

  String? _validate(String? text) {
    if (text == null || text.trim().isEmpty) return 'Enter a value';
    final v = parseNumber(text);
    if (v == null) return 'Use a number like 12.5 or 3/4';
    return validateMm(_unit.toMm(v), widget.limits);
  }

  void _changeUnit(LengthUnit? unit) {
    if (unit == null || unit == _unit) return;
    final current = _current();
    setState(() {
      _unit = unit;
      // Keep the same physical length, just show it in the new unit.
      if (current != null) {
        _controller.text =
            formatNumber(unit.fromMm(current.mm), maxDecimals: 3);
      }
    });
    widget.onChanged(_current());
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: _controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,/ ]')),
        ],
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: _validate,
        onChanged: (_) => widget.onChanged(_current()),
        decoration: InputDecoration(
          labelText: widget.label,
          helperText: widget.helper,
          border: const OutlineInputBorder(),
          suffixIcon: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<LengthUnit>(
                value: _unit,
                items: [
                  for (final u in LengthUnit.values)
                    DropdownMenuItem(
                      value: u,
                      child: Text(u.symbol),
                    ),
                ],
                onChanged: _changeUnit,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
