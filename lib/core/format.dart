import 'units.dart';

/// Which unit family is used to DISPLAY results.
enum DisplaySystem { metric, imperial }

const double mm2PerSquareFoot = 304.8 * 304.8;

/// Small lengths such as tile and cut-piece sizes: mm or inches.
String formatLengthMm(double mm, DisplaySystem system) {
  if (system == DisplaySystem.metric) {
    return '${formatNumber(mm, maxDecimals: 1)} mm';
  }
  return '${formatNumber(mm / 25.4, maxDecimals: 2)} in';
}

/// Large lengths such as room sides: metres or feet.
String formatRoomLength(double mm, DisplaySystem system) {
  if (system == DisplaySystem.metric) {
    return '${formatNumber(mm / 1000, maxDecimals: 3)} m';
  }
  return '${formatNumber(mm / 304.8, maxDecimals: 2)} ft';
}

/// Width x height of a piece, e.g. "182 x 300 mm".
String formatDims(double aMm, double bMm, DisplaySystem system) {
  if (system == DisplaySystem.metric) {
    return '${formatNumber(aMm, maxDecimals: 1)} \u00d7 ${formatNumber(bMm, maxDecimals: 1)} mm';
  }
  return '${formatNumber(aMm / 25.4, maxDecimals: 2)} \u00d7 ${formatNumber(bMm / 25.4, maxDecimals: 2)} in';
}

String formatAreaMm2(double mm2, DisplaySystem system) {
  if (system == DisplaySystem.metric) {
    return '${formatNumber(mm2 / 1e6, maxDecimals: 2)} m\u00b2';
  }
  return '${formatNumber(mm2 / mm2PerSquareFoot, maxDecimals: 2)} ft\u00b2';
}
