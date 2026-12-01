import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'storage/project_store.dart';

class TilePlannerApp extends StatelessWidget {
  const TilePlannerApp({super.key, required this.store});

  final ProjectStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tile Planner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00897B)),
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: HomeScreen(store: store),
    );
  }
}
