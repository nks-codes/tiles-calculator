import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tile_planner/core/units.dart';
import 'package:tile_planner/models/layout_settings.dart';
import 'package:tile_planner/models/measurement.dart';
import 'package:tile_planner/models/specs.dart';
import 'package:tile_planner/models/tile_project.dart';
import 'package:tile_planner/storage/project_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  TileProject sample() => TileProject.create(name: 'Kitchen').copyWith(
        roomWidth: Measurement.fromValue(12, LengthUnit.foot),
        tileWidth: Measurement.fromValue(12, LengthUnit.inch),
        orientation: TileOrientation.horizontal,
        settings: const LayoutSettings(
          mode: PositionMode.manual,
          manualXMm: 123.5,
          manualYMm: 45,
          locked: true,
        ),
      );

  test('JSON round trip keeps units and layout settings', () {
    final original = sample();
    final copy = TileProject.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>);
    expect(copy.name, 'Kitchen');
    expect(copy.roomWidth.unit, LengthUnit.foot);
    expect(copy.roomWidth.mm, closeTo(original.roomWidth.mm, 1e-9));
    expect(copy.tileWidth.unit, LengthUnit.inch);
    expect(copy.orientation, TileOrientation.horizontal);
    expect(copy.settings.mode, PositionMode.manual);
    expect(copy.settings.manualXMm, 123.5);
    expect(copy.settings.locked, isTrue);
  });

  test('in-memory store saves and deletes', () async {
    final store = InMemoryProjectStore();
    final p = sample();
    await store.save(p);
    expect((await store.loadAll()).length, 1);
    await store.delete(p.id);
    expect(await store.loadAll(), isEmpty);
  });

  test('shared preferences store saves, updates and deletes', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPrefsProjectStore();
    final p = sample();
    await store.save(p);
    await store.save(p.copyWith(name: 'Bathroom'));
    final all = await store.loadAll();
    expect(all.length, 1);
    expect(all.first.name, 'Bathroom');
    await store.delete(p.id);
    expect(await store.loadAll(), isEmpty);
  });

  test('damaged storage does not crash', () async {
    SharedPreferences.setMockInitialValues(
        {'tile_planner_projects_v1': 'not json'});
    expect(await SharedPrefsProjectStore().loadAll(), isEmpty);
  });
}
