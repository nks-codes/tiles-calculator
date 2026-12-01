/// Length units supported by the app.
///
/// Everything inside the layout engine is stored in MILLIMETRES.
/// Units only matter when the user types a value or reads a result.
enum LengthUnit {
  millimetre('mm', 1.0, 'Millimetres'),
  centimetre('cm', 10.0, 'Centimetres'),
  metre('m', 1000.0, 'Metres'),
  inch('in', 25.4, 'Inches'),
  foot('ft', 304.8, 'Feet');

  const LengthUnit(this.symbol, this.mmPerUnit, this.label);

  final String symbol;
  final double mmPerUnit;
  final String label;

  double toMm(double value) => value * mmPerUnit;
  double fromMm(double mm) => mm / mmPerUnit;

  bool get isImperial => this == LengthUnit.inch || this == LengthUnit.foot;

  static LengthUnit fromName(String? name) {
    return LengthUnit.values.firstWhere(
      (u) => u.name == name,
      orElse: () => LengthUnit.millimetre,
    );
  }
}

/// Accepts "12", "12.5", "12,5", "3/4" and "5 1/2" (whole number + fraction).
/// Returns null when the text is not a usable number.
final RegExp _fractionPattern =
    RegExp(r'^(?:(\d+(?:\.\d+)?)\s+)?(\d+)\s*/\s*(\d+)$');

double? parseNumber(String? input) {
  if (input == null) return null;
  final text = input.trim().replaceAll(',', '.');
  if (text.isEmpty) return null;

  final fraction = _fractionPattern.firstMatch(text);
  if (fraction != null) {
    final whole = double.tryParse(fraction.group(1) ?? '0') ?? 0;
    final top = double.parse(fraction.group(2)!);
    final bottom = double.parse(fraction.group(3)!);
    if (bottom == 0) return null;
    return whole + top / bottom;
  }

  final value = double.tryParse(text);
  if (value == null || value.isNaN || value.isInfinite) return null;
  return value;
}

/// Formats a number and removes useless trailing zeros (3.50 -> 3.5, 4.00 -> 4).
String formatNumber(double value, {int maxDecimals = 2}) {
  var s = value.toStringAsFixed(maxDecimals);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '');
    s = s.replaceFirst(RegExp(r'\.$'), '');
  }
  if (s == '-0') s = '0';
  return s;
}
