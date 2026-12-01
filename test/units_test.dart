import 'package:flutter_test/flutter_test.dart';
import 'package:tile_planner/core/units.dart';
import 'package:tile_planner/core/validation.dart';
import 'package:tile_planner/models/measurement.dart';

void main() {
  group('unit conversion', () {
    test('known factors', () {
      expect(LengthUnit.centimetre.toMm(30), 300);
      expect(LengthUnit.metre.toMm(2.5), 2500);
      expect(LengthUnit.inch.toMm(1), closeTo(25.4, 1e-9));
      expect(LengthUnit.foot.toMm(10), closeTo(3048, 1e-9));
    });

    test('round trip', () {
      for (final u in LengthUnit.values) {
        expect(u.fromMm(u.toMm(12.34)), closeTo(12.34, 1e-9));
      }
    });

    test('mixed units give the same millimetres', () {
      final a = Measurement.fromValue(12, LengthUnit.inch);
      final b = Measurement.fromValue(30.48, LengthUnit.centimetre);
      expect(a.mm, closeTo(b.mm, 1e-9));
    });
  });

  group('parseNumber', () {
    test('plain, comma and fractions', () {
      expect(parseNumber('12'), 12);
      expect(parseNumber(' 12.5 '), 12.5);
      expect(parseNumber('1,5'), 1.5);
      expect(parseNumber('3/4'), 0.75);
      expect(parseNumber('5 1/2'), 5.5);
    });

    test('rejects bad input', () {
      expect(parseNumber(''), isNull);
      expect(parseNumber('abc'), isNull);
      expect(parseNumber('1/0'), isNull);
      expect(parseNumber(null), isNull);
    });
  });

  group('formatNumber', () {
    test('trims zeros', () {
      expect(formatNumber(4.0), '4');
      expect(formatNumber(3.5), '3.5');
      expect(formatNumber(3.175, maxDecimals: 3), '3.175');
    });
  });

  group('validateMm', () {
    test('zero, negative and limits', () {
      expect(validateMm(0, roomLimits), isNotNull);
      expect(validateMm(-5, roomLimits), isNotNull);
      expect(validateMm(50, roomLimits), isNotNull); // too small
      expect(validateMm(200000, roomLimits), isNotNull); // too large
      expect(validateMm(3000, roomLimits), isNull);
    });

    test('grout may be zero but not negative', () {
      expect(validateMm(0, groutLimits), isNull);
      expect(validateMm(-1, groutLimits), isNotNull);
      expect(validateMm(3, groutLimits), isNull);
      expect(validateMm(80, groutLimits), isNotNull);
    });
  });
}
