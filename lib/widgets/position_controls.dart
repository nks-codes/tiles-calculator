import 'package:flutter/material.dart';

import '../core/format.dart';
import '../models/layout_result.dart';
import '../models/layout_settings.dart';

/// Mode selector, wall buttons, arrow pad and step size.
class PositionControls extends StatelessWidget {
  const PositionControls({
    super.key,
    required this.settings,
    required this.result,
    required this.system,
    required this.stepMm,
    required this.onModeChanged,
    required this.onWallTap,
    required this.onStepChanged,
    required this.onMove,
    required this.onCenter,
    required this.onReset,
    required this.onToggleLock,
  });

  final LayoutSettings settings;
  final LayoutResult result;
  final DisplaySystem system;
  final int stepMm;
  final ValueChanged<PositionMode> onModeChanged;
  final ValueChanged<Wall> onWallTap;
  final ValueChanged<int> onStepChanged;
  final void Function(double dxMm, double dyMm) onMove;
  final VoidCallback onCenter;
  final VoidCallback onReset;
  final VoidCallback onToggleLock;

  bool get _fit => settings.mode == PositionMode.fitToWall;

  @override
  Widget build(BuildContext context) {
    final locked = settings.locked;
    final canX = !locked && !(_fit && settings.wall.fixesX);
    final canY = !locked && !(_fit && !settings.wall.fixesX);
    final step = stepMm.toDouble();
    final theme = Theme.of(context);

    Widget arrow(IconData icon, String tip, bool enabled, double dx, double dy) {
      return IconButton.filledTonal(
        tooltip: tip,
        onPressed: enabled ? () => onMove(dx, dy) : null,
        icon: Icon(icon),
      );
    }

    String edge(double cut, double full) => cut >= full - 0.05
        ? 'full'
        : formatLengthMm(cut, system);
    final tx = result.tile.footprintXMm;
    final ty = result.tile.footprintYMm;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<PositionMode>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: const [
              ButtonSegment(
                  value: PositionMode.fitToWall, label: Text('Fit to wall')),
              ButtonSegment(value: PositionMode.center, label: Text('Center')),
              ButtonSegment(value: PositionMode.manual, label: Text('Manual')),
            ],
            selected: {settings.mode},
            onSelectionChanged: locked ? null : (s) => onModeChanged(s.first),
          ),
          if (settings.mode != PositionMode.center) ...[
            const SizedBox(height: 10),
            Text(
              _fit ? 'Start tiles from this wall:' : 'Snap layout to a wall:',
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 0,
              children: [
                for (final w in Wall.values)
                  ChoiceChip(
                    label: Text(w.label),
                    selected: _fit && settings.wall == w,
                    onSelected: locked ? null : (_) => onWallTap(w),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Text('Move step:', style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          SegmentedButton<int>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: const [
              ButtonSegment(value: 10, label: Text('1 cm')),
              ButtonSegment(value: 50, label: Text('5 cm')),
              ButtonSegment(value: 100, label: Text('10 cm')),
            ],
            selected: {stepMm},
            onSelectionChanged: (s) => onStepChanged(s.first),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  arrow(Icons.keyboard_arrow_up, 'Move up', canY, 0, -step),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      arrow(Icons.keyboard_arrow_left, 'Move left', canX, -step,
                          0),
                      const SizedBox(width: 44, height: 44),
                      arrow(Icons.keyboard_arrow_right, 'Move right', canX,
                          step, 0),
                    ],
                  ),
                  arrow(Icons.keyboard_arrow_down, 'Move down', canY, 0, step),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: locked ? null : onCenter,
                      icon: const Icon(Icons.center_focus_strong, size: 18),
                      label: const Text('Center'),
                    ),
                    OutlinedButton.icon(
                      onPressed: locked ? null : onReset,
                      icon: const Icon(Icons.restart_alt, size: 18),
                      label: const Text('Reset'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: onToggleLock,
                      icon: Icon(locked ? Icons.lock : Icons.lock_open,
                          size: 18),
                      label: Text(locked ? 'Locked' : 'Unlocked'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_fit)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                settings.wall.fixesX
                    ? 'The ${settings.wall.label.toLowerCase()} wall is fixed. '
                        'You can move the layout up and down.'
                    : 'The ${settings.wall.label.toLowerCase()} wall is fixed. '
                        'You can move the layout left and right.',
                style: theme.textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 8),
          Text('Edge pieces', style: theme.textTheme.labelLarge),
          const SizedBox(height: 2),
          Wrap(
            spacing: 14,
            children: [
              Text('Left: ${edge(result.horizontalEdges.near, tx)}',
                  style: theme.textTheme.bodySmall),
              Text('Right: ${edge(result.horizontalEdges.far, tx)}',
                  style: theme.textTheme.bodySmall),
              Text('Top: ${edge(result.verticalEdges.near, ty)}',
                  style: theme.textTheme.bodySmall),
              Text('Bottom: ${edge(result.verticalEdges.far, ty)}',
                  style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}
