import 'dart:math' as math;

import '../models/geometry.dart';
import '../models/layout_result.dart';
import '../models/layout_settings.dart';
import '../models/specs.dart';

/// Pure geometry: no Flutter imports, so it can be unit tested.
///
/// Coordinates are millimetres, origin = room's top-left corner,
/// x grows right, y grows down.
///
/// The tile grid is described by ONE point, the "origin": the top-left corner
/// of any tile. Tile (col, row) then occupies
///   x: origin.x + col * pitchX  ..  + tileWidthOnFloor
///   y: origin.y + row * pitchY  ..  + tileHeightOnFloor
/// where pitch = tile size + grout. The grout is the empty strip between
/// neighbouring tiles. No grout is ever added outside the room boundary.
class LayoutEngine {
  LayoutEngine._();

  /// Overlaps smaller than this (mm) are treated as "touching only".
  static const double epsilonMm = 0.01;

  /// Safety limit so a wrong unit cannot freeze the phone.
  static const int maxTiles = 20000;

  /// Cut pieces thinner than this are flagged as hard to cut.
  static const double thinPieceMm = 20;

  // ---------------------------------------------------------------------------
  // Validation
  // ---------------------------------------------------------------------------

  static bool _positive(double v) => v.isFinite && v > 0;

  /// Returns a list of problems. Empty list = safe to calculate.
  static List<String> validate(RoomSpec room, TileSpec tile) {
    final errors = <String>[];
    if (!_positive(room.widthMm) || !_positive(room.lengthMm)) {
      errors.add('Room width and length must be greater than zero.');
    }
    if (!_positive(tile.widthMm) || !_positive(tile.lengthMm)) {
      errors.add('Tile width and length must be greater than zero.');
    }
    if (!(tile.groutMm.isFinite && tile.groutMm >= 0)) {
      errors.add('Grout spacing cannot be negative.');
    }
    if (errors.isNotEmpty) return errors;

    if (tile.groutMm >= math.min(tile.widthMm, tile.lengthMm)) {
      errors.add('Grout spacing must be smaller than the tile size.');
      return errors;
    }

    final cols = room.widthMm / (tile.footprintXMm + tile.groutMm) + 2;
    final rows = room.lengthMm / (tile.footprintYMm + tile.groutMm) + 2;
    if (cols * rows > maxTiles) {
      errors.add('This would need more than $maxTiles tiles. '
          'Please check the units of the room and tile sizes.');
    }
    return errors;
  }

  // ---------------------------------------------------------------------------
  // Grid origin for each positioning mode
  // ---------------------------------------------------------------------------

  /// Wraps [value] into [0, pitch). Moving the grid by exactly one pitch gives
  /// an identical layout, so only the remainder matters.
  static double _wrap(double value, double pitch) {
    final m = value % pitch;
    return m < 0 ? m + pitch : m;
  }

  /// Tile size seen along one axis at the start/end of the room.
  ///
  /// Used to compare the two centred layouts. [origin] is any grid origin on
  /// this axis; returns the visible size of the first tile touching the
  /// near wall and of the last tile touching the far wall.
  static AxisEdgeCuts edgeCuts(
      double origin, double roomLen, double tileSize, double grout) {
    final pitch = tileSize + grout;
    final s = _wrap(origin, pitch);

    // First tile whose far edge is inside the room (> epsilon from the wall).
    final k0 = ((epsilonMm - tileSize - s) / pitch).floor() + 1;
    final start0 = s + k0 * pitch;
    final near = math.min(start0 + tileSize, roomLen) - math.max(start0, 0);

    // Last tile that starts before the far wall.
    final k1 = ((roomLen - epsilonMm - s) / pitch).ceil() - 1;
    final start1 = s + k1 * pitch;
    final far = math.min(start1 + tileSize, roomLen) - math.max(start1, 0);

    return AxisEdgeCuts(near.clamp(0, tileSize).toDouble(),
        far.clamp(0, tileSize).toDouble());
  }

  /// Centre layout along one axis. Two symmetric choices exist:
  ///  A) a tile sits in the middle of the room;
  ///  B) a grout joint sits in the middle of the room.
  /// Both give equal cuts on opposite walls. We pick the one with the larger
  /// edge pieces, which avoids thin slivers. Ties go to A.
  static double centerOrigin(double roomLen, double tileSize, double grout) {
    final a = roomLen / 2 - tileSize / 2;
    final b = roomLen / 2 - grout / 2 - tileSize;
    final ea = edgeCuts(a, roomLen, tileSize, grout);
    final eb = edgeCuts(b, roomLen, tileSize, grout);
    final scoreA = math.min(ea.near, ea.far);
    final scoreB = math.min(eb.near, eb.far);
    return scoreB > scoreA + 1e-9 ? b : a;
  }

  /// Where the tile grid starts for the given settings.
  static MmPoint gridOrigin(
      RoomSpec room, TileSpec tile, LayoutSettings settings) {
    final tx = tile.footprintXMm;
    final ty = tile.footprintYMm;
    final g = tile.groutMm;

    if (settings.mode == PositionMode.manual) {
      return MmPoint(settings.manualXMm, settings.manualYMm);
    }
    if (settings.mode == PositionMode.center) {
      return MmPoint(
        centerOrigin(room.widthMm, tx, g),
        centerOrigin(room.lengthMm, ty, g),
      );
    }

    // Fit to Wall: the chosen wall fixes one axis; the other axis starts at the
    // top/left and can be shifted without touching the fixed axis.
    switch (settings.wall) {
      case Wall.left:
        return MmPoint(0, settings.shiftMm);
      case Wall.right:
        // A tile's right edge sits exactly on the right wall.
        return MmPoint(room.widthMm - tx, settings.shiftMm);
      case Wall.top:
        return MmPoint(settings.shiftMm, 0);
      case Wall.bottom:
        return MmPoint(settings.shiftMm, room.lengthMm - ty);
    }
  }

  // ---------------------------------------------------------------------------
  // The calculation
  // ---------------------------------------------------------------------------

  /// Builds every tile, clips it against the room rectangle and totals the
  /// results. Throws [ArgumentError] when [validate] reports a problem.
  static LayoutResult compute({
    required RoomSpec room,
    required TileSpec tile,
    required LayoutSettings settings,
  }) {
    final errors = validate(room, tile);
    if (errors.isNotEmpty) throw ArgumentError(errors.join(' '));

    final tx = tile.footprintXMm;
    final ty = tile.footprintYMm;
    final g = tile.groutMm;
    final pitchX = tx + g;
    final pitchY = ty + g;

    final origin = gridOrigin(room, tile, settings);
    final ox = _wrap(origin.x, pitchX);
    final oy = _wrap(origin.y, pitchY);

    final roomBox = room.box;
    final pieces = <TilePiece>[];

    // Index range wide enough to cover the room plus one tile on each side.
    final colMin = ((-tx - ox) / pitchX).floor();
    final colMax = ((room.widthMm - ox) / pitchX).ceil();
    final rowMin = ((-ty - oy) / pitchY).floor();
    final rowMax = ((room.lengthMm - oy) / pitchY).ceil();

    var fullCount = 0;
    var cutCount = 0;
    var tiledArea = 0.0;
    var thin = 0;
    final groups = <String, List<double>>{}; // key -> [w, h, count]

    for (var row = rowMin; row <= rowMax; row++) {
      for (var col = colMin; col <= colMax; col++) {
        final left = ox + col * pitchX;
        final top = oy + row * pitchY;
        final whole = Box(left, top, left + tx, top + ty);

        // Geometric intersection with the room rectangle.
        final clip = whole.intersect(roomBox);
        if (clip == null ||
            clip.width <= epsilonMm ||
            clip.height <= epsilonMm) {
          continue; // outside the room (or only touching the wall)
        }

        final isFull =
            clip.width >= tx - epsilonMm && clip.height >= ty - epsilonMm;
        pieces.add(TilePiece(
          row: row,
          col: col,
          kind: isFull ? PieceKind.full : PieceKind.partial,
          fullBox: whole,
          clipBox: clip,
        ));
        tiledArea += clip.area;

        if (isFull) {
          fullCount++;
        } else {
          cutCount++;
          if (math.min(clip.width, clip.height) < thinPieceMm) thin++;
          final key =
              '${(clip.width * 10).round()}x${(clip.height * 10).round()}';
          final entry = groups.putIfAbsent(
              key, () => [clip.width, clip.height, 0.0]);
          entry[2] += 1;
        }
      }
    }

    final cutSizes = groups.values
        .map((e) => CutSize(e[0], e[1], e[2].round()))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    return LayoutResult(
      room: room,
      tile: tile,
      originXMm: ox,
      originYMm: oy,
      pieces: pieces,
      fullCount: fullCount,
      cutCount: cutCount,
      tiledAreaMm2: tiledArea,
      cutSizes: cutSizes,
      thinPieceCount: thin,
      horizontalEdges: edgeCuts(origin.x, room.widthMm, tx, g),
      verticalEdges: edgeCuts(origin.y, room.lengthMm, ty, g),
    );
  }

  // ---------------------------------------------------------------------------
  // Movement helpers (pure functions on settings)
  // ---------------------------------------------------------------------------

  /// Freezes the current position as manual coordinates, so nothing jumps
  /// when the user starts moving a Fit-to-Wall or Center layout by hand.
  static LayoutSettings toManual(
      RoomSpec room, TileSpec tile, LayoutSettings settings) {
    if (settings.mode == PositionMode.manual) return settings;
    final o = gridOrigin(room, tile, settings);
    return settings.copyWith(
      mode: PositionMode.manual,
      manualXMm: o.x,
      manualYMm: o.y,
    );
  }

  /// Moves the whole layout by (dx, dy) millimetres. Positive dx = right,
  /// positive dy = down.
  ///  * Locked layouts do not move.
  ///  * Fit to Wall: the wall axis stays fixed; only the other axis moves.
  ///  * Center / Manual: switches to Manual and moves freely.
  static LayoutSettings move(
    RoomSpec room,
    TileSpec tile,
    LayoutSettings settings, {
    required double dxMm,
    required double dyMm,
  }) {
    if (settings.locked) return settings;
    if (settings.mode == PositionMode.fitToWall) {
      return settings.wall.fixesX
          ? settings.copyWith(shiftMm: settings.shiftMm + dyMm)
          : settings.copyWith(shiftMm: settings.shiftMm + dxMm);
    }
    final m = toManual(room, tile, settings);
    return m.copyWith(
      manualXMm: m.manualXMm + dxMm,
      manualYMm: m.manualYMm + dyMm,
    );
  }

  /// Manual mode: butts the tile grid against one wall (one axis only).
  static LayoutSettings snapToWall(
      RoomSpec room, TileSpec tile, LayoutSettings settings, Wall wall) {
    if (settings.locked) return settings;
    final m = toManual(room, tile, settings);
    switch (wall) {
      case Wall.left:
        return m.copyWith(manualXMm: 0);
      case Wall.right:
        return m.copyWith(manualXMm: room.widthMm - tile.footprintXMm);
      case Wall.top:
        return m.copyWith(manualYMm: 0);
      case Wall.bottom:
        return m.copyWith(manualYMm: room.lengthMm - tile.footprintYMm);
    }
  }

  /// Puts the layout in the centred position (stays in Manual mode so the
  /// user can nudge it afterwards).
  static LayoutSettings centerLayout(
      RoomSpec room, TileSpec tile, LayoutSettings settings) {
    if (settings.locked) return settings;
    return settings.copyWith(
      mode: PositionMode.manual,
      manualXMm: centerOrigin(room.widthMm, tile.footprintXMm, tile.groutMm),
      manualYMm: centerOrigin(room.lengthMm, tile.footprintYMm, tile.groutMm),
    );
  }

  /// Back to the default: Fit to Wall, Left wall, no shift.
  static LayoutSettings reset(LayoutSettings settings) {
    if (settings.locked) return settings;
    return LayoutSettings(locked: settings.locked);
  }
}
