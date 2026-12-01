import '../core/units.dart';
import 'layout_settings.dart';
import 'measurement.dart';
import 'specs.dart';

/// Everything saved for one project.
class TileProject {
  const TileProject({
    required this.id,
    required this.name,
    required this.roomWidth,
    required this.roomLength,
    required this.tileWidth,
    required this.tileLength,
    required this.grout,
    required this.orientation,
    required this.settings,
    required this.updatedAt,
  });

  /// A new project with friendly starting values.
  factory TileProject.create({String name = 'My tile project'}) => TileProject(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: name,
        roomWidth: Measurement.fromValue(4, LengthUnit.metre),
        roomLength: Measurement.fromValue(3, LengthUnit.metre),
        tileWidth: Measurement.fromValue(30, LengthUnit.centimetre),
        tileLength: Measurement.fromValue(60, LengthUnit.centimetre),
        grout: Measurement.fromValue(3, LengthUnit.millimetre),
        orientation: TileOrientation.vertical,
        settings: const LayoutSettings(),
        updatedAt: DateTime.now(),
      );

  final String id;
  final String name;
  final Measurement roomWidth;
  final Measurement roomLength;
  final Measurement tileWidth;
  final Measurement tileLength;
  final Measurement grout;
  final TileOrientation orientation;
  final LayoutSettings settings;
  final DateTime updatedAt;

  RoomSpec toRoomSpec() =>
      RoomSpec(widthMm: roomWidth.mm, lengthMm: roomLength.mm);

  TileSpec toTileSpec() => TileSpec(
        widthMm: tileWidth.mm,
        lengthMm: tileLength.mm,
        groutMm: grout.mm,
        orientation: orientation,
      );

  TileProject copyWith({
    String? name,
    Measurement? roomWidth,
    Measurement? roomLength,
    Measurement? tileWidth,
    Measurement? tileLength,
    Measurement? grout,
    TileOrientation? orientation,
    LayoutSettings? settings,
    DateTime? updatedAt,
  }) =>
      TileProject(
        id: id,
        name: name ?? this.name,
        roomWidth: roomWidth ?? this.roomWidth,
        roomLength: roomLength ?? this.roomLength,
        tileWidth: tileWidth ?? this.tileWidth,
        tileLength: tileLength ?? this.tileLength,
        grout: grout ?? this.grout,
        orientation: orientation ?? this.orientation,
        settings: settings ?? this.settings,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'roomWidth': roomWidth.toJson(),
        'roomLength': roomLength.toJson(),
        'tileWidth': tileWidth.toJson(),
        'tileLength': tileLength.toJson(),
        'grout': grout.toJson(),
        'orientation': orientation.name,
        'settings': settings.toJson(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory TileProject.fromJson(Map<String, dynamic> json) => TileProject(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Untitled project',
        roomWidth:
            Measurement.fromJson(json['roomWidth'] as Map<String, dynamic>),
        roomLength:
            Measurement.fromJson(json['roomLength'] as Map<String, dynamic>),
        tileWidth:
            Measurement.fromJson(json['tileWidth'] as Map<String, dynamic>),
        tileLength:
            Measurement.fromJson(json['tileLength'] as Map<String, dynamic>),
        grout: Measurement.fromJson(json['grout'] as Map<String, dynamic>),
        orientation: TileOrientation.values.firstWhere(
          (o) => o.name == json['orientation'],
          orElse: () => TileOrientation.vertical,
        ),
        settings: LayoutSettings.fromJson(
            (json['settings'] as Map<String, dynamic>?) ?? {}),
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
