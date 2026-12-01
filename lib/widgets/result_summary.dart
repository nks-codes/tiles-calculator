import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/units.dart';
import '../models/layout_result.dart';

/// Metric / Imperial switch for displayed results.
class SystemToggle extends StatelessWidget {
  const SystemToggle({super.key, required this.value, required this.onChanged});

  final DisplaySystem value;
  final ValueChanged<DisplaySystem> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<DisplaySystem>(
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: const [
        ButtonSegment(value: DisplaySystem.metric, label: Text('Metric')),
        ButtonSegment(value: DisplaySystem.imperial, label: Text('Imperial')),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

/// Material summary: areas, counts, cut sizes and the purchase estimate.
class ResultSummary extends StatelessWidget {
  const ResultSummary({super.key, required this.result, required this.system});

  final LayoutResult result;
  final DisplaySystem system;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = result;

    Widget row(String label, String value, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(label)),
              const SizedBox(width: 8),
              Text(
                value,
                style: TextStyle(
                  fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row('Room',
            '${formatRoomLength(r.room.widthMm, system)} \u00d7 ${formatRoomLength(r.room.lengthMm, system)}'),
        row('Total room area', formatAreaMm2(r.roomAreaMm2, system)),
        const Divider(height: 18),
        row('Full tiles', '${r.fullCount}'),
        row('Cut pieces', '${r.cutCount}'),
        row('Pieces required (full + cut)', '${r.piecesRequired}'),
        const Divider(height: 18),
        row('Whole tiles to buy (no offcut reuse)', '${r.tilesToPurchase}',
            strong: true),
        row(
          'Estimated waste',
          '${formatAreaMm2(r.wasteAreaMm2, system)} (${formatNumber(r.wastePercent, maxDecimals: 1)}%)',
        ),
        const SizedBox(height: 4),
        Text(
          'Each cut piece is counted as coming from its own tile. Reusing '
          'offcuts is not calculated. If every offcut could be reused '
          'perfectly, the very lowest count would be '
          '${r.theoreticalMinimumTiles} tiles, which is rarely reachable. '
          'Many installers also add 5\u201310% for breakage.',
          style: theme.textTheme.bodySmall,
        ),
        if (r.thinPieceCount > 0) ...[
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded,
                  size: 18, color: theme.colorScheme.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${r.thinPieceCount} cut piece(s) are thinner than '
                  '20 mm. Try moving the layout to avoid thin slivers.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ],
        const Divider(height: 18),
        Text('Cut piece sizes', style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        if (r.cutSizes.isEmpty)
          const Text('No cuts needed.')
        else
          for (final c in r.cutSizes)
            row(formatDims(c.widthMm, c.heightMm, system),
                '\u00d7 ${c.count}'),
      ],
    );
  }
}
