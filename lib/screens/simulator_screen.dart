import 'package:flutter/material.dart';

import '../core/format.dart';
import '../engine/layout_engine.dart';
import '../models/layout_result.dart';
import '../models/layout_settings.dart';
import '../models/tile_project.dart';
import '../widgets/layout_painter.dart';
import '../widgets/piece_info_card.dart';
import '../widgets/position_controls.dart';
import '../widgets/result_summary.dart';
import '../widgets/simulator_canvas.dart';

/// Large room preview with positioning controls and the material summary.
class SimulatorScreen extends StatefulWidget {
  const SimulatorScreen({
    super.key,
    required this.project,
    required this.onChanged,
  });

  final TileProject project;

  /// Called after every change so the caller can keep (and later save) the
  /// latest layout settings.
  final ValueChanged<TileProject> onChanged;

  @override
  State<SimulatorScreen> createState() => _SimulatorScreenState();
}

class _SimulatorScreenState extends State<SimulatorScreen> {
  late TileProject _project;
  late LayoutResult _result;
  TilePiece? _selected;
  int _stepMm = 10;
  late DisplaySystem _system;

  @override
  void initState() {
    super.initState();
    _project = widget.project;
    _system = _project.roomWidth.unit.isImperial
        ? DisplaySystem.imperial
        : DisplaySystem.metric;
    _recompute();
  }

  void _recompute() {
    _result = LayoutEngine.compute(
      room: _project.toRoomSpec(),
      tile: _project.toTileSpec(),
      settings: _project.settings,
    );
  }

  void _apply(LayoutSettings settings) {
    setState(() {
      _project = _project.copyWith(settings: settings);
      _selected = null; // tile indexes change when the layout moves
      _recompute();
    });
    widget.onChanged(_project);
  }

  LayoutSettings get _s => _project.settings;

  void _move(double dx, double dy) {
    _apply(LayoutEngine.move(
      _project.toRoomSpec(),
      _project.toTileSpec(),
      _s,
      dxMm: dx,
      dyMm: dy,
    ));
  }

  void _changeMode(PositionMode mode) {
    final room = _project.toRoomSpec();
    final tile = _project.toTileSpec();
    switch (mode) {
      case PositionMode.fitToWall:
        _apply(_s.copyWith(mode: PositionMode.fitToWall));
      case PositionMode.center:
        _apply(_s.copyWith(mode: PositionMode.center));
      case PositionMode.manual:
        _apply(LayoutEngine.toManual(room, tile, _s));
    }
  }

  void _wallTap(Wall wall) {
    if (_s.mode == PositionMode.fitToWall) {
      // Changing the wall resets the sliding shift (it belongs to the old wall).
      _apply(_s.copyWith(wall: wall, shiftMm: 0));
    } else {
      _apply(LayoutEngine.snapToWall(
          _project.toRoomSpec(), _project.toTileSpec(), _s, wall));
    }
  }

  void _toggleLock() => _apply(_s.copyWith(locked: !_s.locked));

  @override
  Widget build(BuildContext context) {
    final tile = _project.toTileSpec();
    final selected = _selected;

    final canvas = SimulatorCanvas(
      result: _result,
      selected: selected,
      dragMovesLayout: !_s.locked,
      onDragLayout: _move,
      onTapPiece: (p) => setState(() => _selected = p),
      widthLabel: formatRoomLength(_result.room.widthMm, _system),
      lengthLabel: formatRoomLength(_result.room.lengthMm, _system),
      overlay: selected == null
          ? null
          : PieceInfoCard(
              piece: selected,
              tile: tile,
              system: _system,
              onClose: () => setState(() => _selected = null),
            ),
    );

    final panel = DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(tabs: [
            Tab(text: 'Position'),
            Tab(text: 'Materials'),
          ]),
          Expanded(
            child: TabBarView(
              children: [
                SingleChildScrollView(
                  child: PositionControls(
                    settings: _s,
                    result: _result,
                    system: _system,
                    stepMm: _stepMm,
                    onModeChanged: _changeMode,
                    onWallTap: _wallTap,
                    onStepChanged: (v) => setState(() => _stepMm = v),
                    onMove: _move,
                    onCenter: () => _apply(LayoutEngine.centerLayout(
                        _project.toRoomSpec(), tile, _s)),
                    onReset: () => _apply(LayoutEngine.reset(_s)),
                    onToggleLock: _toggleLock,
                  ),
                ),
                SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SystemToggle(
                        value: _system,
                        onChanged: (v) => setState(() => _system = v),
                      ),
                      const SizedBox(height: 10),
                      ResultSummary(result: _result, system: _system),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_project.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: _s.locked ? 'Unlock layout' : 'Lock layout',
            onPressed: _toggleLock,
            icon: Icon(_s.locked ? Icons.lock : Icons.lock_open),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, c) {
          final landscape = c.maxWidth > c.maxHeight;
          if (landscape) {
            return Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const LegendBar(),
                      Expanded(child: canvas),
                    ],
                  ),
                ),
                SizedBox(width: 360, child: panel),
              ],
            );
          }
          final panelHeight = (c.maxHeight * 0.44).clamp(240.0, 360.0);
          return Column(
            children: [
              const LegendBar(),
              Expanded(child: canvas),
              SizedBox(height: panelHeight, child: panel),
            ],
          );
        }),
      ),
    );
  }
}
