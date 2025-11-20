import 'firebase_sync_service.dart';

/// Helper class to trigger Firebase sync after data modifications
/// Syncs happen in the background and don't block the UI
class SyncHelper {
  static final FirebaseSyncService _syncService = FirebaseSyncService();
  
  /// Trigger a background sync after data modification
  /// This is non-blocking and won't affect app performance
  static void triggerSync() {
    // Run sync in background without blocking
    _syncService.syncAll().catchError((error) {
      print('Background sync error (non-critical): $error');
      // Silently fail - app continues working offline
    });
  }
  
  /// Sync specific data type immediately (for critical operations)
  static Future<void> syncNow() async {
    try {
      await _syncService.syncAll();
    } catch (e) {
      print('Sync error: $e');
      // Don't throw - allow app to continue
    }
  }
}

