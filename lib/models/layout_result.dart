import 'geometry.dart';
import 'specs.dart';

enum PieceKind { full, partial }

/// One tile that touches the room.
class TilePiece {
  const TilePiece({
    required this.row,
    required this.col,
    required this.kind,
    required this.fullBox,
    required this.clipBox,
  });

  final int row;
  final int col;
  final PieceKind kind;

  /// The whole tile, even the part that sticks out of the room.
  final Box fullBox;

  /// Only the part inside the room (the piece that must be cut).
  final Box clipBox;

  bool get isCut => kind == PieceKind.partial;
  double get widthMm => clipBox.width;
  double get heightMm => clipBox.height;
  double get areaMm2 => clipBox.area;
}

/// Size of the edge tiles along one axis (near = left/top, far = right/bottom).
class AxisEdgeCuts {
  const AxisEdgeCuts(this.near, this.far);
  final double near;
  final double far;
}

/// A group of identical cut pieces, e.g. "12 pieces of 182 x 300 mm".
class CutSize {
  const CutSize(this.widthMm, this.heightMm, this.count);
  final double widthMm;
  final double heightMm;
  final int count;
}

class LayoutResult {
  const LayoutResult({
    required this.room,
    required this.tile,
    required this.originXMm,
    required this.originYMm,
    required this.pieces,
    required this.fullCount,
    required this.cutCount,
    required this.tiledAreaMm2,
    required this.cutSizes,
    required this.thinPieceCount,
    required this.horizontalEdges,
    required this.verticalEdges,
  });

  final RoomSpec room;
  final TileSpec tile;

  /// Position of the tile grid (top-left corner of the tile nearest the room's
  /// top-left, wrapped into one tile pitch).
  final double originXMm;
  final double originYMm;

  final List<TilePiece> pieces;
  final int fullCount;
  final int cutCount;

  /// Total visible tile area inside the room (grout and wall gaps excluded).
  final double tiledAreaMm2;

  final List<CutSize> cutSizes;

  /// Cut pieces thinner than a few centimetres (hard to cut and lay).
  final int thinPieceCount;

  final AxisEdgeCuts horizontalEdges; // near = left, far = right
  final AxisEdgeCuts verticalEdges; // near = top, far = bottom

  double get roomAreaMm2 => room.areaMm2;

  /// Pieces that must be laid: full tiles + cut pieces.
  int get piecesRequired => fullCount + cutCount;

  /// Whole tiles to buy WITHOUT reusing any offcut: every cut piece is
  /// assumed to come from its own tile. This is a safe, honest estimate.
  int get tilesToPurchase => piecesRequired;

  /// The very best case: every offcut could be reused perfectly.
  /// Real jobs never reach this; it is shown for comparison only.
  int get theoreticalMinimumTiles {
    final raw = tiledAreaMm2 / tile.areaMm2 - 1e-6;
    return raw <= 0 ? 0 : raw.ceil();
  }

  double get purchasedAreaMm2 => tilesToPurchase * tile.areaMm2;
  double get wasteAreaMm2 => purchasedAreaMm2 - tiledAreaMm2;
  double get wastePercent =>
      purchasedAreaMm2 <= 0 ? 0 : wasteAreaMm2 / purchasedAreaMm2 * 100;

  /// Finds the tile piece under a point (millimetres), or null for grout,
  /// wall gaps or points outside the room.
  TilePiece? pieceAt(double xMm, double yMm) {
    for (final p in pieces) {
      if (p.clipBox.containsPoint(xMm, yMm)) return p;
    }
    return null;
  }
}
