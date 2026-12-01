import 'geometry.dart';

class RoomSpec {
  const RoomSpec({required this.widthMm, required this.lengthMm});

  /// Left-right size (x direction).
  final double widthMm;

  /// Top-bottom size (y direction).
  final double lengthMm;

  double get areaMm2 => widthMm * lengthMm;
  Box get box => Box(0, 0, widthMm, lengthMm);
}

/// vertical   = tile width runs left-right, tile length runs top-bottom.
/// horizontal = tile is turned 90 degrees (length runs left-right).
enum TileOrientation { vertical, horizontal }

class TileSpec {
  const TileSpec({
    required this.widthMm,
    required this.lengthMm,
    required this.groutMm,
    this.orientation = TileOrientation.vertical,
  });

  final double widthMm;
  final double lengthMm;
  final double groutMm;
  final TileOrientation orientation;

  /// Size of the tile as placed on the floor, left-right.
  double get footprintXMm =>
      orientation == TileOrientation.vertical ? widthMm : lengthMm;

  /// Size of the tile as placed on the floor, top-bottom.
  double get footprintYMm =>
      orientation == TileOrientation.vertical ? lengthMm : widthMm;

  double get areaMm2 => widthMm * lengthMm;
}
