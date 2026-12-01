import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/validation.dart';
import '../engine/layout_engine.dart';
import '../models/layout_result.dart';
import '../models/layout_settings.dart';
import '../models/measurement.dart';
import '../models/specs.dart';
import '../models/tile_project.dart';
import '../storage/project_store.dart';
import '../widgets/measurement_input.dart';
import '../widgets/result_summary.dart';
import 'simulator_screen.dart';

/// Room, tile and layout inputs.
///
/// [quick] = true is the Quick Tile Calculator: nothing is saved and the
/// results appear under the form.
class ProjectScreen extends StatefulWidget {
  const ProjectScreen({
    super.key,
    required this.store,
    this.project,
    this.quick = false,
  });

  final ProjectStore store;
  final TileProject? project;
  final bool quick;

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  final _formKey = GlobalKey<FormState>();
  late TileProject _p;
  late final TextEditingController _name;

  Measurement? _roomW;
  Measurement? _roomL;
  Measurement? _tileW;
  Measurement? _tileL;
  Measurement? _grout;

  List<String> _errors = [];
  LayoutResult? _quickResult;
  DisplaySystem _system = DisplaySystem.metric;

  @override
  void initState() {
    super.initState();
    _p = widget.project ??
        TileProject.create(
            name: widget.quick ? 'Quick calculation' : 'My tile project');
    _name = TextEditingController(text: _p.name);
    _roomW = _p.roomWidth;
    _roomL = _p.roomLength;
    _tileW = _p.tileWidth;
    _tileL = _p.tileLength;
    _grout = _p.grout;
    _system = _p.roomWidth.unit.isImperial
        ? DisplaySystem.imperial
        : DisplaySystem.metric;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Builds a project from the current fields, or null if one is missing.
  TileProject? _collect() {
    final rw = _roomW, rl = _roomL, tw = _tileW, tl = _tileL, g = _grout;
    if (rw == null || rl == null || tw == null || tl == null || g == null) {
      return null;
    }
    final name = _name.text.trim();
    return _p.copyWith(
      name: name.isEmpty ? 'Untitled project' : name,
      roomWidth: rw,
      roomLength: rl,
      tileWidth: tw,
      tileLength: tl,
      grout: g,
    );
  }

  void _fieldChanged(void Function() assign) {
    setState(() {
      assign();
      _quickResult = null;
    });
  }

  void _setMode(PositionMode mode) {
    var s = _p.settings;
    if (mode == PositionMode.manual) {
      // Freeze the current position so switching to Manual does not move tiles.
      final candidate = _collect();
      if (candidate != null &&
          LayoutEngine.validate(
                  candidate.toRoomSpec(), candidate.toTileSpec())
              .isEmpty) {
        s = LayoutEngine.toManual(
            candidate.toRoomSpec(), candidate.toTileSpec(), s);
      } else {
        s = s.copyWith(mode: PositionMode.manual);
      }
    } else {
      s = s.copyWith(mode: mode);
    }
    setState(() {
      _p = _p.copyWith(settings: s);
      _quickResult = null;
    });
  }

  void _setWall(Wall wall) {
    setState(() {
      _p = _p.copyWith(
          settings: _p.settings
              .copyWith(mode: PositionMode.fitToWall, wall: wall, shiftMm: 0));
      _quickResult = null;
    });
  }

  Future<void> _calculate() async {
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState?.validate() ?? false;
    final project = valid ? _collect() : null;
    if (project == null) {
      setState(() => _errors = ['Please fix the highlighted fields.']);
      return;
    }
    final errors =
        LayoutEngine.validate(project.toRoomSpec(), project.toTileSpec());
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    _p = project;

    if (widget.quick) {
      setState(() {
        _errors = [];
        _quickResult = LayoutEngine.compute(
          room: project.toRoomSpec(),
          tile: project.toTileSpec(),
          settings: project.settings,
        );
      });
      return;
    }

    setState(() => _errors = []);
    await widget.store.save(project);
    if (!mounted) return;
    await _openSimulator();
  }

  Future<void> _openSimulator() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SimulatorScreen(
        project: _p,
        onChanged: (updated) => _p = updated,
      ),
    ));
    // Save the layout position the user ended with.
    if (!widget.quick) await widget.store.save(_p);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = _p.settings;
    final title = widget.quick
        ? 'Quick Tile Calculator'
        : (widget.project == null ? 'New Tile Project' : 'Tile Project');

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              if (!widget.quick) ...[
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Project name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Text('Room', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              MeasurementInput(
                label: 'Room width (left to right)',
                initial: _p.roomWidth,
                limits: roomLimits,
                onChanged: (m) => _fieldChanged(() => _roomW = m),
              ),
              MeasurementInput(
                label: 'Room length (top to bottom)',
                initial: _p.roomLength,
                limits: roomLimits,
                onChanged: (m) => _fieldChanged(() => _roomL = m),
              ),
              const SizedBox(height: 6),
              Text('Tile', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              MeasurementInput(
                label: 'Tile width',
                initial: _p.tileWidth,
                limits: tileLimits,
                onChanged: (m) => _fieldChanged(() => _tileW = m),
              ),
              MeasurementInput(
                label: 'Tile length',
                initial: _p.tileLength,
                limits: tileLimits,
                onChanged: (m) => _fieldChanged(() => _tileL = m),
              ),
              MeasurementInput(
                label: 'Grout spacing',
                initial: _p.grout,
                limits: groutLimits,
                helper: 'Gap between tiles. Use 0 for no grout.',
                onChanged: (m) => _fieldChanged(() => _grout = m),
              ),
              Text('Tile direction', style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              SegmentedButton<TileOrientation>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: TileOrientation.vertical,
                    label: Text('Vertical'),
                    icon: Icon(Icons.crop_portrait),
                  ),
                  ButtonSegment(
                    value: TileOrientation.horizontal,
                    label: Text('Horizontal'),
                    icon: Icon(Icons.crop_landscape),
                  ),
                ],
                selected: {_p.orientation},
                onSelectionChanged: (v) => setState(() {
                  _p = _p.copyWith(orientation: v.first);
                  _quickResult = null;
                }),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Vertical: tile width runs left\u2013right. '
                  'Horizontal: the tile is turned 90\u00b0.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 22),
              Text('Layout position', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              SegmentedButton<PositionMode>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(
                      value: PositionMode.fitToWall, label: Text('Fit to wall')),
                  ButtonSegment(
                      value: PositionMode.center, label: Text('Center')),
                  ButtonSegment(
                      value: PositionMode.manual, label: Text('Manual')),
                ],
                selected: {s.mode},
                onSelectionChanged: (v) => _setMode(v.first),
              ),
              if (s.mode == PositionMode.fitToWall) ...[
                const SizedBox(height: 10),
                Text('Start tiles from this wall:',
                    style: theme.textTheme.labelLarge),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final w in Wall.values)
                      ChoiceChip(
                        label: Text(w.label),
                        selected: s.wall == w,
                        onSelected: (_) => _setWall(w),
                      ),
                  ],
                ),
              ],
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  s.mode == PositionMode.manual
                      ? 'Drag the layout or use the arrows in the preview.'
                      : s.mode == PositionMode.center
                          ? 'Cut pieces are balanced on opposite walls.'
                          : 'You can fine-tune the position in the preview.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              if (_errors.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final e in _errors)
                        Text(e,
                            style: TextStyle(
                                color: theme.colorScheme.onErrorContainer)),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _calculate,
                icon: Icon(widget.quick ? Icons.calculate : Icons.grid_view),
                label: Text(widget.quick ? 'Calculate' : 'Calculate / Preview'),
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52)),
              ),
              if (_quickResult != null) ...[
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text('Results', style: theme.textTheme.titleMedium),
                    ),
                    SystemToggle(
                      value: _system,
                      onChanged: (v) => setState(() => _system = v),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ResultSummary(result: _quickResult!, system: _system),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _openSimulator,
                  icon: const Icon(Icons.visibility),
                  label: const Text('Open visual preview'),
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48)),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
