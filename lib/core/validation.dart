import 'units.dart';

/// Allowed range for one kind of measurement field (in millimetres).
class FieldLimits {
  const FieldLimits({
    required this.minMm,
    required this.maxMm,
    this.allowZero = false,
  });

  final double minMm;
  final double maxMm;
  final bool allowZero;
}

const FieldLimits roomLimits = FieldLimits(minMm: 100, maxMm: 100000);
const FieldLimits tileLimits = FieldLimits(minMm: 10, maxMm: 5000);
const FieldLimits groutLimits =
    FieldLimits(minMm: 0, maxMm: 50, allowZero: true);

String _describe(double mm) =>
    '${formatNumber(mm, maxDecimals: 1)} mm (${formatNumber(mm / 25.4, maxDecimals: 2)} in)';

/// Returns an error message, or null when the value is acceptable.
String? validateMm(double mm, FieldLimits limits) {
  if (mm.isNaN || mm.isInfinite) return 'Enter a valid number';
  if (mm == 0) return limits.allowZero ? null : 'Must be greater than zero';
  if (mm < 0) return 'Cannot be negative';
  if (mm < limits.minMm) return 'Too small (minimum ${_describe(limits.minMm)})';
  if (mm > limits.maxMm) return 'Too large (maximum ${_describe(limits.maxMm)})';
  return null;
}
