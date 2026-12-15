import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/services/database_service.dart';
import 'core/services/storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Core Services
  try {
    await StorageService.init();
  } catch (e) {
    debugPrint('StorageService init error: $e');
  }

  try {
    await DatabaseService.instance.database;
  } catch (e) {
    debugPrint('DatabaseService init error: $e');
  }

  runApp(
    const ProviderScope(
      child: HexApp(),
    ),
  );
}
