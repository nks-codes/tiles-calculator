import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/tile_project.dart';

/// Where projects are saved. The app only talks to this interface, so the
/// storage can be swapped (or faked in tests) without touching the screens.
abstract class ProjectStore {
  Future<List<TileProject>> loadAll();
  Future<void> save(TileProject project);
  Future<void> delete(String id);
}

/// Saves projects on the phone only (no internet, no account).
class SharedPrefsProjectStore implements ProjectStore {
  static const String _key = 'tile_planner_projects_v1';

  @override
  Future<List<TileProject>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];

    final projects = <TileProject>[];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      for (final item in list) {
        try {
          projects.add(TileProject.fromJson(item as Map<String, dynamic>));
        } catch (_) {
          // Skip one damaged entry instead of losing every project.
        }
      }
    } catch (_) {
      return [];
    }
    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return projects;
  }

  @override
  Future<void> save(TileProject project) async {
    final all = await loadAll();
    final updated = project.copyWith(updatedAt: DateTime.now());
    final index = all.indexWhere((p) => p.id == project.id);
    if (index >= 0) {
      all[index] = updated;
    } else {
      all.add(updated);
    }
    await _write(all);
  }

  @override
  Future<void> delete(String id) async {
    final all = await loadAll();
    all.removeWhere((p) => p.id == id);
    await _write(all);
  }

  Future<void> _write(List<TileProject> projects) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(projects.map((p) => p.toJson()).toList()));
  }
}

/// Keeps projects in memory only. Used by the automated tests.
class InMemoryProjectStore implements ProjectStore {
  final Map<String, TileProject> _items = {};

  @override
  Future<List<TileProject>> loadAll() async {
    final list = _items.values.toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  @override
  Future<void> save(TileProject project) async {
    _items[project.id] = project.copyWith(updatedAt: DateTime.now());
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
  }
}
