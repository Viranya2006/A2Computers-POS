import 'dart:async';
import 'package:flutter/foundation.dart';
import 'database_service.dart';

/// Background auto-sync service that periodically syncs data to Firebase
class AutoSyncService {
  static AutoSyncService? _instance;
  static AutoSyncService? get instance => _instance;
  
  Timer? _syncTimer;
  bool _isRunning = false;
  
  AutoSyncService._();
  
  /// Initialize the auto-sync service
  static void initialize() {
    if (_instance == null) {
      _instance = AutoSyncService._();
      _instance!._startAutoSync();
    }
  }
  
  /// Start auto-sync based on current settings
  void _startAutoSync() {
    _stopAutoSync(); // Stop any existing timer
    
    final settings = DatabaseService.settings.get('default');
    if (settings == null || !settings.enableAutoSync) {
      if (kDebugMode) {
        print('Auto-sync is disabled');
      }
      return;
    }
    
    final intervalMinutes = settings.syncIntervalMinutes;
    if (intervalMinutes < 1) {
      if (kDebugMode) {
        print('Invalid sync interval: $intervalMinutes minutes');
      }
      return;
    }
    
    _isRunning = true;
    final interval = Duration(minutes: intervalMinutes);
    
    if (kDebugMode) {
      print('Auto-sync started: Every $intervalMinutes minutes');
    }
    
    // Perform initial sync after a short delay
    Future.delayed(const Duration(seconds: 10), () {
      _performSync();
    });
    
    // Set up periodic sync
    _syncTimer = Timer.periodic(interval, (_) {
      _performSync();
    });
  }
  
  /// Stop auto-sync
  void _stopAutoSync() {
    _syncTimer?.cancel();
    _syncTimer = null;
    _isRunning = false;
    if (kDebugMode) {
      print('Auto-sync stopped');
    }
  }
  
  /// Perform a background sync (non-blocking)
  Future<void> _performSync() async {
    if (!_isRunning) return;
    
    try {
      if (kDebugMode) {
        print('Auto-sync: Starting background sync...');
      }
      
      // Check if auto-sync is still enabled
      final settings = DatabaseService.settings.get('default');
      if (settings == null || !settings.enableAutoSync) {
        _stopAutoSync();
        return;
      }
      
      // Perform sync in background (non-blocking)
      final syncService = DatabaseService.firebaseSyncService;
      final isAvailable = await syncService.isAvailable;
      
      if (!isAvailable) {
        if (kDebugMode) {
          print('Auto-sync: Firebase not available, skipping sync');
        }
        return;
      }
      
      // Sync all data silently in background
      await syncService.syncAll();
      
      if (kDebugMode) {
        print('Auto-sync: Background sync completed successfully');
      }
    } catch (e) {
      // Silently handle errors - don't disturb the user
      if (kDebugMode) {
        print('Auto-sync: Error during background sync: $e');
      }
    }
  }
  
  /// Update settings and restart auto-sync if needed
  void updateSettings() {
    final settings = DatabaseService.settings.get('default');
    if (settings == null || !settings.enableAutoSync) {
      _stopAutoSync();
    } else {
      _startAutoSync();
    }
  }
  
  /// Dispose the service
  void dispose() {
    _stopAutoSync();
    _instance = null;
  }
  
  /// Check if auto-sync is currently running
  bool get isRunning => _isRunning;
}

