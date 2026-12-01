import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/layout_result.dart';
import 'layout_painter.dart';

/// Interactive drawing area.
///
///  * One finger: moves the tile layout (when [dragMovesLayout] is true),
///    otherwise pans the view.
///  * Two fingers: pinch to zoom, drag to pan the view.
///  * Tap a tile: reports it through [onTapPiece].
class SimulatorCanvas extends StatefulWidget {
  const SimulatorCanvas({
    super.key,
    required this.result,
    required this.selected,
    required this.dragMovesLayout,
    required this.onDragLayout,
    required this.onTapPiece,
    required this.widthLabel,
    required this.lengthLabel,
    this.overlay,
  });

  final LayoutResult result;
  final TilePiece? selected;
  final bool dragMovesLayout;

  /// Called with the drag distance converted to millimetres.
  final void Function(double dxMm, double dyMm) onDragLayout;
  final ValueChanged<TilePiece?> onTapPiece;
  final String widthLabel;
  final String lengthLabel;

  /// Optional card drawn at the bottom of the canvas (selected piece info).
  final Widget? overlay;

  @override
  State<SimulatorCanvas> createState() => _SimulatorCanvasState();
}

class _SimulatorCanvasState extends State<SimulatorCanvas> {
  static const double _margin = 40;

  double _scale = 1;
  double _fitScale = 1;
  Offset _pan = Offset.zero;
  Size _size = Size.zero;
  String? _roomKey;

  // Gesture bookkeeping.
  double _startScale = 1;
  Offset _startPan = Offset.zero;
  Offset _startFocal = Offset.zero;
  Offset _lastFocal = Offset.zero;

  void _fit() {
    final room = widget.result.room;
    final availW = math.max(10.0, _size.width - 2 * _margin);
    final availH = math.max(10.0, _size.height - 2 * _margin);
    _fitScale = math.min(availW / room.widthMm, availH / room.lengthMm);
    _scale = _fitScale;
    _pan = Offset(
      (_size.width - room.widthMm * _scale) / 2,
      (_size.height - room.lengthMm * _scale) / 2,
    );
  }

  void _ensureFit(Size size) {
    final room = widget.result.room;
    final key = '${room.widthMm}x${room.lengthMm}';
    if (_roomKey != key || _size != size) {
      _size = size;
      _roomKey = key;
      _fit();
    }
  }

  double _clampScale(double s) =>
      s.clamp(_fitScale * 0.5, _fitScale * 60).toDouble();

  void _zoomBy(double factor) {
    final center = Offset(_size.width / 2, _size.height / 2);
    final world = (center - _pan) / _scale;
    final newScale = _clampScale(_scale * factor);
    setState(() {
      _scale = newScale;
      _pan = center - world * newScale;
    });
  }

  void _onScaleStart(ScaleStartDetails d) {
    _startScale = _scale;
    _startPan = _pan;
    _startFocal = d.localFocalPoint;
    _lastFocal = d.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount >= 2) {
      // Pinch: keep the point under the fingers where it was.
      final world = (_startFocal - _startPan) / _startScale;
      final newScale = _clampScale(_startScale * d.scale);
      setState(() {
        _scale = newScale;
        _pan = d.localFocalPoint - world * newScale;
      });
    } else {
      final delta = d.localFocalPoint - _lastFocal;
      if (widget.dragMovesLayout) {
        widget.onDragLayout(delta.dx / _scale, delta.dy / _scale);
      } else {
        setState(() => _pan += delta);
      }
    }
    _lastFocal = d.localFocalPoint;
  }

  void _onTapUp(TapUpDetails d) {
    final mm = (d.localPosition - _pan) / _scale;
    widget.onTapPiece(widget.result.pieceAt(mm.dx, mm.dy));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final size = Size(
        math.max(1, constraints.maxWidth),
        math.max(1, constraints.maxHeight),
      );
      _ensureFit(size);

      return ClipRect(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onScaleStart: _onScaleStart,
                onScaleUpdate: _onScaleUpdate,
                onTapUp: _onTapUp,
                child: CustomPaint(
                  size: Size.infinite,
                  painter: LayoutPainter(
                    result: widget.result,
                    scale: _scale,
                    pan: _pan,
                    selected: widget.selected,
                    widthLabel: widget.widthLabel,
                    lengthLabel: widget.lengthLabel,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 8,
              top: 8,
              child: IgnorePointer(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(220),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    widget.dragMovesLayout
                        ? '1 finger: move layout \u00b7 2 fingers: zoom/pan'
                        : 'Layout locked \u00b7 drag to pan \u00b7 pinch to zoom',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: Column(
                children: [
                  FloatingActionButton.small(
                    heroTag: null,
                    tooltip: 'Zoom in',
                    onPressed: () => _zoomBy(1.4),
                    child: const Icon(Icons.add),
                  ),
                  const SizedBox(height: 6),
                  FloatingActionButton.small(
                    heroTag: null,
                    tooltip: 'Zoom out',
                    onPressed: () => _zoomBy(1 / 1.4),
                    child: const Icon(Icons.remove),
                  ),
                  const SizedBox(height: 6),
                  FloatingActionButton.small(
                    heroTag: null,
                    tooltip: 'Fit room to screen',
                    onPressed: () => setState(_fit),
                    child: const Icon(Icons.fit_screen),
                  ),
                ],
              ),
            ),
            if (widget.overlay != null)
              Positioned(
                left: 8,
                right: 64,
                bottom: 8,
                child: widget.overlay!,
              ),
          ],
        ),
      );
    });
  }
}
