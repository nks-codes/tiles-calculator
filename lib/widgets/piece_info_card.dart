import 'package:flutter/material.dart';

import '../core/format.dart';
import '../models/layout_result.dart';
import '../models/specs.dart';

/// Shows the size of the tile the user tapped.
class PieceInfoCard extends StatelessWidget {
  const PieceInfoCard({
    super.key,
    required this.piece,
    required this.tile,
    required this.system,
    required this.onClose,
  });

  final TilePiece piece;
  final TileSpec tile;
  final DisplaySystem system;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tx = tile.footprintXMm;
    final ty = tile.footprintYMm;
    final cutX = tx - piece.widthMm;
    final cutY = ty - piece.heightMm;
    final style = Theme.of(context).textTheme.bodySmall;

    final lines = <String>[
      'Piece to lay: ${formatDims(piece.widthMm, piece.heightMm, system)}',
      'Whole tile: ${formatDims(tx, ty, system)}',
      if (piece.isCut && cutX > 0.05)
        'Cut off the width: ${formatLengthMm(cutX, system)}',
      if (piece.isCut && cutY > 0.05)
        'Cut off the length: ${formatLengthMm(cutY, system)}',
      'From left wall: ${formatLengthMm(piece.clipBox.left, system)}'
          '  \u00b7  from top wall: ${formatLengthMm(piece.clipBox.top, system)}',
    ];

    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 4, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 2),
                    child: Text(
                      piece.isCut ? 'Cut tile' : 'Full tile',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  for (final l in lines) Text(l, style: style),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Close',
              visualDensity: VisualDensity.compact,
              onPressed: onClose,
              icon: const Icon(Icons.close, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}
