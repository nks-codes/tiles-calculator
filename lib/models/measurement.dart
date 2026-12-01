import '../core/units.dart';

/// A length typed by the user: the value in millimetres plus the unit they
/// chose to see it in. Different fields may use different units.
class Measurement {
  const Measurement({required this.mm, required this.unit});

  factory Measurement.fromValue(double value, LengthUnit unit) =>
      Measurement(mm: unit.toMm(value), unit: unit);

  final double mm;
  final LengthUnit unit;

  double get valueInUnit => unit.fromMm(mm);

  /// Short text such as "4 m" or "12 in".
  String get label =>
      '${formatNumber(valueInUnit, maxDecimals: 3)} ${unit.symbol}';

  Map<String, dynamic> toJson() => {'mm': mm, 'unit': unit.name};

  factory Measurement.fromJson(Map<String, dynamic> json) => Measurement(
        mm: (json['mm'] as num).toDouble(),
        unit: LengthUnit.fromName(json['unit'] as String?),
      );
}
