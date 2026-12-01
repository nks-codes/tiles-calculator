import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/layout_result.dart';
import '../models/geometry.dart';

/// Colours shared by the drawing and the legend.
class LayoutColors {
  static const Color fullTile = Color(0xFF4DB6AC);
  static const Color cutTile = Color(0xFFFFB74D);
  static const Color outside = Color(0x66E57373);
  static const Color room = Color(0xFFE0E0E0);
  static const Color outline = Color(0xFF37474F);
  static const Color selected = Color(0xFF1565C0);
  static const Color tileEdge = Color(0x66000000);
  static const Color canvas = Color(0xFFFAFAFA);
}

/// Draws the room and tiles. All geometry comes from [LayoutResult];
/// this class only converts millimetres to screen pixels.
class LayoutPainter extends CustomPainter {
  LayoutPainter({
    required this.result,
    required this.scale,
    required this.pan,
    required this.selected,
    required this.widthLabel,
    required this.lengthLabel,
  });

  final LayoutResult result;

  /// Pixels per millimetre.
  final double scale;

  /// Screen position of the room's top-left corner.
  final Offset pan;
  final TilePiece? selected;
  final String widthLabel;
  final String lengthLabel;

  Rect _rect(Box b) => Rect.fromLTRB(b.left, b.top, b.right, b.bottom);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = LayoutColors.canvas,
    );
    canvas.clipRect(Offset.zero & size);

    canvas.save();
    canvas.translate(pan.dx, pan.dy);
    canvas.scale(scale);
    final onePixel = 1.0 / scale;

    final fill = Paint()..style = PaintingStyle.fill;

    // 1. Parts of cut tiles that stick out of the room (unused material).
    //    They are drawn first; the room fill below covers their inside part.
    fill.color = LayoutColors.outside;
    for (final p in result.pieces) {
      if (p.isCut) canvas.drawRect(_rect(p.fullBox), fill);
    }

    // 2. Room floor (shows through as grout lines between tiles).
    fill.color = LayoutColors.room;
    canvas.drawRect(_rect(result.room.box), fill);

    // 3. Tiles (only the part inside the room).
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = onePixel * 0.8
      ..color = LayoutColors.tileEdge;
    final showEdges = scale *
            math.min(result.tile.footprintXMm, result.tile.footprintYMm) >
        4;
    for (final p in result.pieces) {
      fill.color = p.isCut ? LayoutColors.cutTile : LayoutColors.fullTile;
      final r = _rect(p.clipBox);
      canvas.drawRect(r, fill);
      if (showEdges) canvas.drawRect(r, edge);
    }

    // 4. Selected piece.
    final sel = selected;
    if (sel != null) {
      canvas.drawRect(
        _rect(sel.fullBox),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = onePixel * 1.5
          ..color = LayoutColors.selected.withAlpha(120),
      );
      canvas.drawRect(
        _rect(sel.clipBox),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = onePixel * 3
          ..color = LayoutColors.selected,
      );
    }

    // 5. Room boundary.
    canvas.drawRect(
      _rect(result.room.box),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = onePixel * 2.5
        ..color = LayoutColors.outline,
    );
    canvas.restore();

    // 6. Dimension labels (drawn in screen space so text stays readable).
    final w = result.room.widthMm * scale;
    final l = result.room.lengthMm * scale;
    _label(canvas, widthLabel, Offset(pan.dx + w / 2, pan.dy - 14));
    _label(canvas, lengthLabel, Offset(pan.dx - 14, pan.dy + l / 2),
        rotate: -math.pi / 2);
  }

  void _label(Canvas canvas, String text, Offset center, {double rotate = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: LayoutColors.outline,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (rotate != 0) canvas.rotate(rotate);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant LayoutPainter old) =>
      old.result != result ||
      old.scale != scale ||
      old.pan != pan ||
      old.selected != selected ||
      old.widthLabel != widthLabel ||
      old.lengthLabel != lengthLabel;
}

/// Colour legend: full tile, cut piece, outside the room.
class LegendBar extends StatelessWidget {
  const LegendBar({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Wrap(
        spacing: 14,
        runSpacing: 4,
        children: [
          _LegendItem(color: LayoutColors.fullTile, label: 'Full tile'),
          _LegendItem(color: LayoutColors.cutTile, label: 'Cut piece'),
          _LegendItem(color: Color(0xFFEFA9A9), label: 'Outside room (unused)'),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: Colors.black26),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
