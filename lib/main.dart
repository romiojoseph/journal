import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'database/database_service.dart';
import 'services/app_window_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SQLite database
  await DatabaseService.instance.initialize();

  await AppWindowService.initialize();

  runApp(const ProviderScope(child: JournalApp()));
}
