import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:a2_computer_systems/theme/app_theme.dart';
import 'package:a2_computer_systems/services/database_service.dart';
import 'package:a2_computer_systems/services/firebase_config.dart';
import 'package:a2_computer_systems/services/auto_sync_service.dart';
import 'package:a2_computer_systems/widgets/main_layout.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive
  await Hive.initFlutter();
  
  // Initialize Firebase REST API (no C++ SDK needed)
  // Check if Firebase is configured and available
  bool firebaseAvailable = false;
  if (FirebaseConfig.isConfigured) {
    try {
      // Test connection to Firebase REST API
      final testService = DatabaseService.firebaseSyncService;
      firebaseAvailable = await testService.isAvailable;
      
      if (firebaseAvailable) {
        print('Firebase REST API initialized successfully - Online sync enabled');
      } else {
        print('Firebase REST API not available (no internet) - App will work offline');
      }
    } catch (e) {
      print('Firebase REST API initialization failed: $e');
      print('App will continue in offline mode');
      firebaseAvailable = false;
    }
  } else {
    print('Firebase not configured - App running in offline mode only');
  }
  
  DatabaseService.firebaseAvailable = firebaseAvailable;
  
  // Initialize local database
  await DatabaseService.initialize();
  
  // Initialize auto-sync service (runs in background)
  AutoSyncService.initialize();
  
  runApp(
    const ProviderScope(
      child: A2ComputerSystemsApp(),
    ),
  );
}

class A2ComputerSystemsApp extends StatelessWidget {
  const A2ComputerSystemsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'A2 Computer Systems',
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: const MainLayout(),
    );
  }
}

