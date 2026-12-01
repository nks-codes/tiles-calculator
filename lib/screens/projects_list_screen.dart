import 'package:flutter/material.dart';

import '../models/tile_project.dart';
import '../storage/project_store.dart';
import 'project_screen.dart';

/// Lists saved projects (stored on this phone only).
class ProjectsListScreen extends StatefulWidget {
  const ProjectsListScreen({super.key, required this.store});

  final ProjectStore store;

  @override
  State<ProjectsListScreen> createState() => _ProjectsListScreenState();
}

class _ProjectsListScreenState extends State<ProjectsListScreen> {
  List<TileProject>? _projects;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await widget.store.loadAll();
    if (!mounted) return;
    setState(() => _projects = items);
  }

  Future<void> _open(TileProject p) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ProjectScreen(store: widget.store, project: p),
    ));
    _load();
  }

  Future<void> _delete(TileProject p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete project?'),
        content: Text('"${p.name}" will be removed from this phone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    await widget.store.delete(p.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _projects;
    return Scaffold(
      appBar: AppBar(title: const Text('My Projects')),
      body: SafeArea(
        child: items == null
            ? const Center(child: CircularProgressIndicator())
            : items.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No saved projects yet.\n'
                        'Create one with "New Tile Project".',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final p = items[i];
                      return ListTile(
                        title: Text(p.name),
                        subtitle: Text(
                          'Room ${p.roomWidth.label} \u00d7 ${p.roomLength.label}'
                          '  \u00b7  Tile ${p.tileWidth.label} \u00d7 ${p.tileLength.label}',
                        ),
                        onTap: () => _open(p),
                        trailing: IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(p),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
