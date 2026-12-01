import 'package:flutter/material.dart';

import '../storage/project_store.dart';
import 'project_screen.dart';
import 'projects_list_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.store});

  final ProjectStore store;

  void _go(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 12),
            Icon(Icons.grid_view_rounded,
                size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text('Tile Planner',
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            Text('Tile Layout Calculator', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('Works offline. No account needed.',
                style: theme.textTheme.bodyMedium),
            const SizedBox(height: 28),
            _HomeButton(
              icon: Icons.add_box_outlined,
              title: 'New Tile Project',
              subtitle: 'Enter a room and tiles, then preview the layout',
              onTap: () => _go(context, ProjectScreen(store: store)),
            ),
            _HomeButton(
              icon: Icons.folder_open,
              title: 'My Projects',
              subtitle: 'Open a saved project',
              onTap: () => _go(context, ProjectsListScreen(store: store)),
            ),
            _HomeButton(
              icon: Icons.calculate_outlined,
              title: 'Quick Tile Calculator',
              subtitle: 'Fast tile count without saving',
              onTap: () =>
                  _go(context, ProjectScreen(store: store, quick: true)),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeButton extends StatelessWidget {
  const _HomeButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(icon, size: 34),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
