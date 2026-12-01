import 'package:flutter/material.dart';

import 'app.dart';
import 'storage/project_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(TilePlannerApp(store: SharedPrefsProjectStore()));
}
