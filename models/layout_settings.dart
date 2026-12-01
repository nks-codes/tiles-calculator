enum PositionMode { fitToWall, center, manual }

enum Wall {
  left,
  right,
  top,
  bottom;

  /// Left/Right walls fix the horizontal (x) position of the tiles.
  bool get fixesX => this == Wall.left || this == Wall.right;

  String get label => name[0].toUpperCase() + name.substring(1);
}

/// How the tile grid is positioned inside the room.
class LayoutSettings {
  const LayoutSettings({
    this.mode = PositionMode.fitToWall,
    this.wall = Wall.left,
    this.shiftMm = 0,
    this.manualXMm = 0,
    this.manualYMm = 0,
    this.locked = false,
  });

  final PositionMode mode;

  /// Fit to Wall: the wall the tiles start from (kept fixed).
  final Wall wall;

  /// Fit to Wall: how far the layout was moved ALONG the wall
  /// (vertical shift for Left/Right, horizontal shift for Top/Bottom).
  final double shiftMm;

  /// Manual: position of one tile's top-left corner, from the room's top-left.
  final double manualXMm;
  final double manualYMm;

  final bool locked;

  LayoutSettings copyWith({
    PositionMode? mode,
    Wall? wall,
    double? shiftMm,
    double? manualXMm,
    double? manualYMm,
    bool? locked,
  }) =>
      LayoutSettings(
        mode: mode ?? this.mode,
        wall: wall ?? this.wall,
        shiftMm: shiftMm ?? this.shiftMm,
        manualXMm: manualXMm ?? this.manualXMm,
        manualYMm: manualYMm ?? this.manualYMm,
        locked: locked ?? this.locked,
      );

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'wall': wall.name,
        'shiftMm': shiftMm,
        'manualXMm': manualXMm,
        'manualYMm': manualYMm,
        'locked': locked,
      };

  factory LayoutSettings.fromJson(Map<String, dynamic> json) => LayoutSettings(
        mode: PositionMode.values.firstWhere(
          (m) => m.name == json['mode'],
          orElse: () => PositionMode.fitToWall,
        ),
        wall: Wall.values.firstWhere(
          (w) => w.name == json['wall'],
          orElse: () => Wall.left,
        ),
        shiftMm: (json['shiftMm'] as num?)?.toDouble() ?? 0,
        manualXMm: (json['manualXMm'] as num?)?.toDouble() ?? 0,
        manualYMm: (json['manualYMm'] as num?)?.toDouble() ?? 0,
        locked: json['locked'] as bool? ?? false,
      );
}
