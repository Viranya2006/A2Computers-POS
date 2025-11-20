import 'database_service.dart';
import 'firebase_rest_service.dart';
import 'firebase_config.dart';

/// Service for deleting all data (local and Firebase)
class DataDeletionService {
  /// Delete all local data from Hive
  static Future<void> deleteAllLocalData() async {
    try {
      // Clear all Hive boxes
      await DatabaseService.products.clear();
      await DatabaseService.customers.clear();
      await DatabaseService.suppliers.clear();
      await DatabaseService.invoices.clear();
      await DatabaseService.payments.clear();
      await DatabaseService.creditNotes.clear();
      await DatabaseService.returns.clear();
      await DatabaseService.cashFlow.clear();
      await DatabaseService.grn.clear();
      await DatabaseService.jobNotes.clear();
      
      // Don't delete settings - keep shop configuration
      // await DatabaseService.settings.clear();
      
      print('All local data deleted successfully');
    } catch (e) {
      print('Error deleting local data: $e');
      rethrow;
    }
  }
  
  /// Delete all data from Firebase (using local document IDs)
  static Future<void> deleteAllFirebaseData() async {
    if (!FirebaseConfig.isConfigured) {
      print('Firebase not configured - skipping Firebase deletion');
      return;
    }
    
    try {
      final restService = FirebaseRestService(
        projectId: FirebaseConfig.projectId,
        apiKey: FirebaseConfig.apiKey,
      );
      
      // Check if Firebase is available
      final isAvailable = await restService.checkConnection();
      if (!isAvailable) {
        print('Firebase not available - skipping Firebase deletion');
        return;
      }
      
      // Get all document IDs from local data before deletion
      final deletes = <Map<String, dynamic>>[];
      
      // Products
      for (final product in DatabaseService.products.values) {
        deletes.add({
          'collection': 'products',
          'documentId': product.id,
        });
      }
      
      // Customers
      for (final customer in DatabaseService.customers.values) {
        deletes.add({
          'collection': 'customers',
          'documentId': customer.id,
        });
      }
      
      // Suppliers
      for (final supplier in DatabaseService.suppliers.values) {
        deletes.add({
          'collection': 'suppliers',
          'documentId': supplier.id,
        });
      }
      
      // Invoices
      for (final invoice in DatabaseService.invoices.values) {
        deletes.add({
          'collection': 'invoices',
          'documentId': invoice.id,
        });
      }
      
      // Payments
      for (final payment in DatabaseService.payments.values) {
        deletes.add({
          'collection': 'payments',
          'documentId': payment.id,
        });
      }
      
      // Credit Notes
      for (final creditNote in DatabaseService.creditNotes.values) {
        deletes.add({
          'collection': 'creditNotes',
          'documentId': creditNote.id,
        });
      }
      
      // Returns
      for (final returnRecord in DatabaseService.returns.values) {
        deletes.add({
          'collection': 'returns',
          'documentId': returnRecord.id,
        });
      }
      
      // Cash Flow
      for (final cashFlow in DatabaseService.cashFlow.values) {
        deletes.add({
          'collection': 'cashFlow',
          'documentId': cashFlow.id,
        });
      }
      
      // GRN
      for (final grn in DatabaseService.grn.values) {
        deletes.add({
          'collection': 'grn',
          'documentId': grn.id,
        });
      }
      
      // Job Notes
      for (final jobNote in DatabaseService.jobNotes.values) {
        deletes.add({
          'collection': 'jobNotes',
          'documentId': jobNote.id,
        });
      }
      
      // Batch delete all documents (Firestore REST API supports up to 500 deletes per batch)
      if (deletes.isNotEmpty) {
        print('Deleting ${deletes.length} documents from Firebase...');
        
        for (var i = 0; i < deletes.length; i += 500) {
          final batch = deletes.skip(i).take(500).toList();
          await _batchDelete(restService, batch);
        }
        
        print('✓ Deleted ${deletes.length} documents from Firebase');
      } else {
        print('No documents to delete from Firebase');
      }
      
    } catch (e) {
      print('Error deleting Firebase data: $e');
      rethrow;
    }
  }
  
  /// Batch delete documents from Firebase
  static Future<void> _batchDelete(
    FirebaseRestService restService,
    List<Map<String, dynamic>> deletes,
  ) async {
    // Note: Firestore REST API batch delete requires using the commit endpoint
    // with delete operations. We'll need to implement this in FirebaseRestService
    // For now, we'll delete one by one or implement batch delete
    
    // Since we don't have a batch delete method, we'll need to add it to FirebaseRestService
    // For now, let's use individual deletes (slower but works)
    for (final delete in deletes) {
      try {
        final collection = delete['collection'] as String;
        final documentId = delete['documentId'] as String;
        await restService.deleteDocument(
          collection: collection,
          documentId: documentId,
        );
      } catch (e) {
        print('Error deleting document ${delete['documentId']}: $e');
        // Continue with other deletions
      }
    }
  }
  
  /// Delete all data (local and Firebase)
  static Future<void> deleteAllData() async {
    try {
      // Delete Firebase data first (using local document IDs before local deletion)
      await deleteAllFirebaseData();
      
      // Delete local data
      await deleteAllLocalData();
      
      print('All data deleted successfully (local and Firebase)');
    } catch (e) {
      print('Error deleting all data: $e');
      // Even if Firebase deletion fails, continue with local deletion
      try {
        await deleteAllLocalData();
        print('Local data deleted (Firebase deletion had errors)');
      } catch (localError) {
        print('Error deleting local data: $localError');
        rethrow;
      }
    }
  }
}

