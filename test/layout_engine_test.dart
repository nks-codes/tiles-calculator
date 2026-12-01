import 'package:flutter_test/flutter_test.dart';
import 'package:tile_planner/core/units.dart';
import 'package:tile_planner/engine/layout_engine.dart';
import 'package:tile_planner/models/layout_result.dart';
import 'package:tile_planner/models/layout_settings.dart';
import 'package:tile_planner/models/measurement.dart';
import 'package:tile_planner/models/specs.dart';

LayoutResult run(
  double w,
  double l,
  double tw,
  double tl,
  double grout, {
  LayoutSettings settings = const LayoutSettings(),
  TileOrientation orientation = TileOrientation.vertical,
}) {
  return LayoutEngine.compute(
    room: RoomSpec(widthMm: w, lengthMm: l),
    tile: TileSpec(
        widthMm: tw, lengthMm: tl, groutMm: grout, orientation: orientation),
    settings: settings,
  );
}

void main() {
  group('full and partial tiles', () {
    test('exact fit gives only full tiles', () {
      final r = run(3000, 2400, 300, 300, 0);
      expect(r.fullCount, 80);
      expect(r.cutCount, 0);
      expect(r.tilesToPurchase, 80);
      expect(r.wasteAreaMm2, closeTo(0, 1e-6));
    });

    test('2000 x 1000 room with 300 mm tiles', () {
      final r = run(2000, 1000, 300, 300, 0);
      expect(r.fullCount, 18);
      expect(r.cutCount, 10);
      expect(r.piecesRequired, 28);
      expect(r.tilesToPurchase, 28);
      // With no grout the tiles cover the whole room.
      expect(r.tiledAreaMm2, closeTo(2000 * 1000, 1e-6));
      expect(r.theoreticalMinimumTiles, 23);
      expect(r.wasteAreaMm2, closeTo(28 * 90000 - 2000000, 1e-6));
      expect(r.wastePercent, closeTo(20.63, 0.01));

      CutSize find(double w, double h) => r.cutSizes.firstWhere(
          (c) => (c.widthMm - w).abs() < 0.01 && (c.heightMm - h).abs() < 0.01);
      expect(find(200, 300).count, 3);
      expect(find(300, 100).count, 6);
      expect(find(200, 100).count, 1);
    });

    test('every piece stays inside the room', () {
      final r = run(2345, 1789, 330, 470, 4);
      for (final p in r.pieces) {
        expect(p.clipBox.left, greaterThanOrEqualTo(0));
        expect(p.clipBox.top, greaterThanOrEqualTo(0));
        expect(p.clipBox.right, lessThanOrEqualTo(2345 + 1e-9));
        expect(p.clipBox.bottom, lessThanOrEqualTo(1789 + 1e-9));
        expect(p.clipBox.width, greaterThan(0));
        expect(p.clipBox.height, greaterThan(0));
      }
      // Grout and gaps mean tiles cover less than the room.
      expect(r.tiledAreaMm2, lessThan(r.roomAreaMm2));
    });

    test('a tile that only touches the wall is outside', () {
      final r = run(3000, 300, 300, 300, 0);
      expect(r.pieces.length, 10);
      expect(r.cutCount, 0);
    });
  });

  group('grout', () {
    test('grout is not added outside the room (left wall)', () {
      final r = run(1000, 300, 100, 300, 10);
      expect(r.fullCount, 9);
      expect(r.cutCount, 1);
      final cut = r.pieces.firstWhere((p) => p.isCut);
      expect(cut.widthMm, closeTo(10, 1e-9));
      expect(cut.heightMm, closeTo(300, 1e-9));
      // First tile touches the left wall: no gap.
      final minLeft =
          r.pieces.map((p) => p.clipBox.left).reduce((a, b) => a < b ? a : b);
      expect(minLeft, 0);
    });

    test('right wall: last tile ends exactly on the wall', () {
      final r = run(1000, 300, 100, 300, 10,
          settings: const LayoutSettings(wall: Wall.right));
      final maxRight =
          r.pieces.map((p) => p.clipBox.right).reduce((a, b) => a > b ? a : b);
      expect(maxRight, closeTo(1000, 1e-9));
      expect(r.horizontalEdges.far, closeTo(100, 1e-9)); // full tile
      expect(r.horizontalEdges.near, closeTo(10, 1e-9)); // cut at left wall
      expect(r.fullCount, 9);
      expect(r.cutCount, 1);
    });

    test('grout must be smaller than the tile', () {
      expect(
        () => run(1000, 1000, 100, 100, 100),
        throwsArgumentError,
      );
    });
  });

  group('orientation', () {
    test('vertical and horizontal give different cuts', () {
      final v = run(3000, 3500, 300, 600, 0);
      expect(v.fullCount, 50);
      expect(v.cutCount, 10);
      expect(v.cutSizes.single.widthMm, closeTo(300, 1e-9));
      expect(v.cutSizes.single.heightMm, closeTo(500, 1e-9));

      final h = run(3000, 3500, 300, 600, 0,
          orientation: TileOrientation.horizontal);
      expect(h.fullCount, 55);
      expect(h.cutCount, 5);
      expect(h.cutSizes.single.widthMm, closeTo(600, 1e-9));
      expect(h.cutSizes.single.heightMm, closeTo(200, 1e-9));
    });
  });

  group('mixed units', () {
    test('metres, feet, inches and fractions of an inch', () {
      final room = RoomSpec(
        widthMm: Measurement.fromValue(3, LengthUnit.metre).mm,
        lengthMm: Measurement.fromValue(10, LengthUnit.foot).mm,
      );
      final tile = TileSpec(
        widthMm: Measurement.fromValue(12, LengthUnit.inch).mm,
        lengthMm: Measurement.fromValue(12, LengthUnit.inch).mm,
        groutMm: Measurement.fromValue(parseNumber('1/8')!, LengthUnit.inch).mm,
      );
      expect(room.lengthMm, closeTo(3048, 1e-9));
      expect(tile.groutMm, closeTo(3.175, 1e-9));

      final r = LayoutEngine.compute(
          room: room, tile: tile, settings: const LayoutSettings());
      expect(r.fullCount, 81);
      expect(r.cutCount, 19);

      CutSize find(double w, double h) => r.cutSizes.firstWhere(
          (c) => (c.widthMm - w).abs() < 0.01 && (c.heightMm - h).abs() < 0.01);
      expect(find(228.225, 304.8).count, 9);
      expect(find(304.8, 276.225).count, 9);
      expect(find(228.225, 276.225).count, 1);
    });
  });

  group('wall alignment', () {
    test('left vs right wall', () {
      final left = run(1000, 1000, 300, 300, 0);
      expect(left.horizontalEdges.near, closeTo(300, 1e-9));
      expect(left.horizontalEdges.far, closeTo(100, 1e-9));

      final right = run(1000, 1000, 300, 300, 0,
          settings: const LayoutSettings(wall: Wall.right));
      expect(right.horizontalEdges.near, closeTo(100, 1e-9));
      expect(right.horizontalEdges.far, closeTo(300, 1e-9));
    });

    test('top vs bottom wall', () {
      final top = run(1000, 1000, 300, 300, 0,
          settings: const LayoutSettings(wall: Wall.top));
      expect(top.verticalEdges.near, closeTo(300, 1e-9));
      expect(top.verticalEdges.far, closeTo(100, 1e-9));

      final bottom = run(1000, 1000, 300, 300, 0,
          settings: const LayoutSettings(wall: Wall.bottom));
      expect(bottom.verticalEdges.near, closeTo(100, 1e-9));
      expect(bottom.verticalEdges.far, closeTo(300, 1e-9));
    });

    test('moving along the wall keeps the wall fixed', () {
      const room = RoomSpec(widthMm: 1000, lengthMm: 1000);
      const tile = TileSpec(widthMm: 300, lengthMm: 300, groutMm: 0);
      var s = const LayoutSettings(wall: Wall.left);

      // Sideways movement is ignored while the left wall is selected.
      s = LayoutEngine.move(room, tile, s, dxMm: 50, dyMm: 0);
      expect(s.shiftMm, 0);

      // Vertical movement shifts the layout; the left wall stays aligned.
      s = LayoutEngine.move(room, tile, s, dxMm: 0, dyMm: 130);
      final r = LayoutEngine.compute(room: room, tile: tile, settings: s);
      expect(r.horizontalEdges.near, closeTo(300, 1e-9)); // still full at wall
      expect(r.verticalEdges.near, closeTo(130, 1e-9));
      expect(r.verticalEdges.far, closeTo(270, 1e-9));
    });
  });

  group('center layout', () {
    test('cuts are equal on opposite edges', () {
      final r = run(1000, 1000, 300, 300, 0,
          settings: const LayoutSettings(mode: PositionMode.center));
      expect(r.horizontalEdges.near, closeTo(r.horizontalEdges.far, 1e-9));
      expect(r.verticalEdges.near, closeTo(r.verticalEdges.far, 1e-9));
      // The joint-centred option (200 mm cuts) beats the tile-centred one (50 mm).
      expect(r.horizontalEdges.near, closeTo(200, 1e-9));
    });

    test('exact multiple becomes all full tiles', () {
      final r = run(3000, 3000, 300, 300, 0,
          settings: const LayoutSettings(mode: PositionMode.center));
      expect(r.cutCount, 0);
      expect(r.fullCount, 100);
    });

    test('with grout the cuts are still balanced', () {
      final r = run(3000, 3000, 300, 300, 3,
          settings: const LayoutSettings(mode: PositionMode.center));
      expect(r.horizontalEdges.near, closeTo(286.5, 1e-6));
      expect(r.horizontalEdges.far, closeTo(286.5, 1e-6));
    });
  });

  group('manual position', () {
    const room = RoomSpec(widthMm: 1000, lengthMm: 1000);
    const tile = TileSpec(widthMm: 300, lengthMm: 300, groutMm: 0);

    test('moving from Fit to Wall does not make the layout jump', () {
      const start = LayoutSettings(wall: Wall.right);
      final before = LayoutEngine.compute(room: room, tile: tile, settings: start);
      final manual = LayoutEngine.toManual(room, tile, start);
      final after = LayoutEngine.compute(room: room, tile: tile, settings: manual);
      expect(manual.mode, PositionMode.manual);
      expect(after.fullCount, before.fullCount);
      expect(after.cutCount, before.cutCount);
      expect(after.horizontalEdges.near, closeTo(before.horizontalEdges.near, 1e-9));
    });

    test('arrow movement by 50 mm', () {
      var s = LayoutEngine.toManual(room, tile, const LayoutSettings());
      s = LayoutEngine.move(room, tile, s, dxMm: 50, dyMm: 0);
      final r = LayoutEngine.compute(room: room, tile: tile, settings: s);
      expect(r.horizontalEdges.near, closeTo(50, 1e-9));
      expect(r.verticalEdges.near, closeTo(300, 1e-9));
      // Move back: identical to the start.
      s = LayoutEngine.move(room, tile, s, dxMm: -50, dyMm: 0);
      final back = LayoutEngine.compute(room: room, tile: tile, settings: s);
      expect(back.horizontalEdges.near, closeTo(300, 1e-9));
    });

    test('moving by a whole tile gives the same layout', () {
      var s = LayoutEngine.toManual(room, tile, const LayoutSettings());
      final a = LayoutEngine.compute(room: room, tile: tile, settings: s);
      s = LayoutEngine.move(room, tile, s, dxMm: 300, dyMm: 600);
      final b = LayoutEngine.compute(room: room, tile: tile, settings: s);
      expect(b.fullCount, a.fullCount);
      expect(b.cutCount, a.cutCount);
    });

    test('locked layout does not move', () {
      const locked = LayoutSettings(locked: true);
      final s = LayoutEngine.move(room, tile, locked, dxMm: 100, dyMm: 100);
      expect(identical(s, locked), isTrue);
    });

    test('snap to wall', () {
      var s = LayoutEngine.toManual(room, tile, const LayoutSettings());
      s = LayoutEngine.move(room, tile, s, dxMm: 70, dyMm: 40);
      s = LayoutEngine.snapToWall(room, tile, s, Wall.left);
      expect(s.manualXMm, 0);
      expect(s.manualYMm, 40); // other axis untouched
      s = LayoutEngine.snapToWall(room, tile, s, Wall.right);
      expect(s.manualXMm, 700);
      final r = LayoutEngine.compute(room: room, tile: tile, settings: s);
      expect(r.horizontalEdges.far, closeTo(300, 1e-9));
    });

    test('center action and reset', () {
      final c = LayoutEngine.centerLayout(room, tile, const LayoutSettings());
      expect(c.mode, PositionMode.manual);
      final r = LayoutEngine.compute(room: room, tile: tile, settings: c);
      expect(r.horizontalEdges.near, closeTo(r.horizontalEdges.far, 1e-9));

      final reset = LayoutEngine.reset(c);
      expect(reset.mode, PositionMode.fitToWall);
      expect(reset.wall, Wall.left);
      expect(reset.shiftMm, 0);
    });
  });

  group('inspecting pieces', () {
    test('pieceAt finds tiles and ignores grout', () {
      final r = run(1000, 300, 100, 300, 10);
      final first = r.pieceAt(50, 150);
      expect(first, isNotNull);
      expect(first!.kind, PieceKind.full);
      expect(r.pieceAt(105, 150), isNull); // inside the 10 mm grout joint
      final last = r.pieceAt(995, 150);
      expect(last, isNotNull);
      expect(last!.isCut, isTrue);
      expect(r.pieceAt(-5, 150), isNull);
    });
  });

  group('invalid input', () {
    test('zero and negative sizes are rejected', () {
      expect(() => run(0, 1000, 300, 300, 0), throwsArgumentError);
      expect(() => run(1000, -5, 300, 300, 0), throwsArgumentError);
      expect(() => run(1000, 1000, 0, 300, 0), throwsArgumentError);
      expect(() => run(1000, 1000, 300, 300, -1), throwsArgumentError);
      expect(() => run(double.nan, 1000, 300, 300, 0), throwsArgumentError);
    });

    test('absurd tile counts are rejected', () {
      expect(() => run(100000, 100000, 10, 10, 0), throwsArgumentError);
    });

    test('validate returns readable messages', () {
      final errors = LayoutEngine.validate(
        const RoomSpec(widthMm: 0, lengthMm: 1000),
        const TileSpec(widthMm: 300, lengthMm: 300, groutMm: 0),
      );
      expect(errors, isNotEmpty);
    });
  });

  group('thin pieces', () {
    test('slivers are counted', () {
      final r = run(1010, 1000, 100, 100, 0);
      expect(r.thinPieceCount, 10); // 10 mm wide pieces in the last column
    });
  });
}
