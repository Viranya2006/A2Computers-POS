import '../models/credit_note.dart';
import '../models/return_record.dart';
import '../models/cash_flow.dart';
import '../models/grn.dart';
import 'database_service.dart';
import 'firebase_rest_service.dart';
import 'firebase_config.dart';

class FirebaseSyncService {
  FirebaseRestService? _restService;
  bool _isInitialized = false;
  
  FirebaseSyncService() {
    _initialize();
  }
  
  void _initialize() {
    if (FirebaseConfig.isConfigured) {
      try {
        _restService = FirebaseRestService(
          projectId: FirebaseConfig.projectId,
          apiKey: FirebaseConfig.apiKey,
        );
        _isInitialized = true;
      } catch (e) {
        print('Failed to initialize Firebase REST service: $e');
        _isInitialized = false;
      }
    }
  }
  
  // Check if Firebase is available and ready
  Future<bool> get isAvailable async {
    // Always check if Firebase is configured
    if (!FirebaseConfig.isConfigured) {
      print('Firebase not configured');
      return false;
    }
    
    // Initialize if not already initialized
    if (!_isInitialized || _restService == null) {
      _initialize();
      if (!_isInitialized || _restService == null) {
        print('Firebase REST service not initialized');
        return false;
      }
    }
    
    // Check connection
    final hasConnection = await _restService!.checkConnection();
    if (hasConnection) {
      // Update the global flag
      DatabaseService.firebaseAvailable = true;
    }
    return hasConnection;
  }

  // Sync all unsynced data to Firebase
  Future<void> syncAll() async {
    if (!await isAvailable) {
      print('Firebase not available - skipping sync');
      return;
    }
    
    print('Starting full sync to Firebase...');
    int totalSynced = 0;
    
    try {
      print('Syncing products...');
      await syncProducts();
      totalSynced++;
      
      print('Syncing customers...');
      await syncCustomers();
      totalSynced++;
      
      print('Syncing suppliers...');
      await syncSuppliers();
      totalSynced++;
      
      print('Syncing invoices...');
      await syncInvoices();
      totalSynced++;
      
      print('Syncing payments...');
      await syncPayments();
      totalSynced++;
      
      print('Syncing credit notes...');
      await syncCreditNotes();
      totalSynced++;
      
      print('Syncing returns...');
      await syncReturns();
      totalSynced++;
      
      print('Syncing cash flow...');
      await syncCashFlow();
      totalSynced++;
      
      print('Syncing GRN...');
      await syncGrn();
      totalSynced++;
      
      print('Syncing job notes...');
      await syncJobNotes();
      totalSynced++;
      
      print('Syncing settings...');
      await syncSettings();
      totalSynced++;
      
      print('✓ Full sync completed successfully! Synced $totalSynced data types.');
    } catch (e, stackTrace) {
      print('✗ Error syncing all data: $e');
      print('Stack trace: $stackTrace');
      // Don't rethrow - allow app to continue in offline mode
    }
  }

  Future<void> syncProducts() async {
    if (!await isAvailable) {
      print('Firebase not available - skipping products sync');
      return;
    }
    
    try {
      final unsyncedProducts = DatabaseService.products.values
          .where((p) => !p.synced)
          .toList();

      if (unsyncedProducts.isEmpty) {
        print('No unsynced products to sync');
        return;
      }

      print('Found ${unsyncedProducts.length} unsynced products');
      final now = DateTime.now();
      final writes = <Map<String, dynamic>>[];

      for (final product in unsyncedProducts) {
        final json = product.toJson();
        json['barcodes'] = product.barcodes; // Include multiple barcodes
        
        writes.add({
          'collection': 'products',
          'documentId': product.id,
          'data': json,
        });
      }

      // Batch write (Firestore REST API supports up to 500 writes per batch)
      for (var i = 0; i < writes.length; i += 500) {
        final batch = writes.skip(i).take(500).toList();
        print('Batch writing ${batch.length} products (batch ${i ~/ 500 + 1})...');
        await _restService!.batchWrite(batch);
      }

      // Mark as synced
      for (final product in unsyncedProducts) {
        await DatabaseService.products.put(
          product.id,
          product.copyWith(synced: true, updatedAt: now),
        );
      }

      print('✓ Synced ${unsyncedProducts.length} products');
    } catch (e, stackTrace) {
      print('✗ Error syncing products: $e');
      print('Stack trace: $stackTrace');
      rethrow; // Rethrow to see which data type is failing
    }
  }

  Future<void> syncCustomers() async {
    if (!await isAvailable) return;
    
    try {
      final unsyncedCustomers = DatabaseService.customers.values
          .where((c) => !c.synced)
          .toList();

      if (unsyncedCustomers.isEmpty) return;

      final now = DateTime.now();
      final writes = <Map<String, dynamic>>[];

      for (final customer in unsyncedCustomers) {
        writes.add({
          'collection': 'customers',
          'documentId': customer.id,
          'data': customer.toJson(),
        });
      }

      for (var i = 0; i < writes.length; i += 500) {
        final batch = writes.skip(i).take(500).toList();
        await _restService!.batchWrite(batch);
      }

      // Mark as synced
      for (final customer in unsyncedCustomers) {
        await DatabaseService.customers.put(
          customer.id,
          customer.copyWith(synced: true, updatedAt: now),
        );
      }

      print('Synced ${unsyncedCustomers.length} customers');
    } catch (e) {
      print('Error syncing customers: $e');
    }
  }

  Future<void> syncSuppliers() async {
    if (!await isAvailable) return;
    
    try {
      final unsyncedSuppliers = DatabaseService.suppliers.values
          .where((s) => !s.synced)
          .toList();

      if (unsyncedSuppliers.isEmpty) return;

      final now = DateTime.now();
      final writes = <Map<String, dynamic>>[];

      for (final supplier in unsyncedSuppliers) {
        writes.add({
          'collection': 'suppliers',
          'documentId': supplier.id,
          'data': supplier.toJson(),
        });
      }

      for (var i = 0; i < writes.length; i += 500) {
        final batch = writes.skip(i).take(500).toList();
        await _restService!.batchWrite(batch);
      }

      // Mark as synced
      for (final supplier in unsyncedSuppliers) {
        await DatabaseService.suppliers.put(
          supplier.id,
          supplier.copyWith(synced: true, updatedAt: now),
        );
      }

      print('Synced ${unsyncedSuppliers.length} suppliers');
    } catch (e) {
      print('Error syncing suppliers: $e');
    }
  }

  Future<void> syncInvoices() async {
    if (!await isAvailable) return;
    
    try {
      final unsyncedInvoices = DatabaseService.invoices.values
          .where((inv) => !inv.synced)
          .toList();

      if (unsyncedInvoices.isEmpty) return;

      final now = DateTime.now();
      final writes = <Map<String, dynamic>>[];

      for (final invoice in unsyncedInvoices) {
        writes.add({
          'collection': 'invoices',
          'documentId': invoice.id,
          'data': invoice.toJson(),
        });
      }

      for (var i = 0; i < writes.length; i += 500) {
        final batch = writes.skip(i).take(500).toList();
        await _restService!.batchWrite(batch);
      }

      // Mark as synced
      for (final invoice in unsyncedInvoices) {
        await DatabaseService.invoices.put(
          invoice.id,
          invoice.copyWith(synced: true, updatedAt: now),
        );
      }

      print('Synced ${unsyncedInvoices.length} invoices');
    } catch (e) {
      print('Error syncing invoices: $e');
    }
  }

  Future<void> syncPayments() async {
    if (!await isAvailable) return;
    
    try {
      final unsyncedPayments = DatabaseService.payments.values
          .where((p) => !p.synced)
          .toList();

      if (unsyncedPayments.isEmpty) return;

      final now = DateTime.now();
      final writes = <Map<String, dynamic>>[];

      for (final payment in unsyncedPayments) {
        writes.add({
          'collection': 'payments',
          'documentId': payment.id,
          'data': payment.toJson(),
        });
      }

      for (var i = 0; i < writes.length; i += 500) {
        final batch = writes.skip(i).take(500).toList();
        await _restService!.batchWrite(batch);
      }

      // Mark as synced
      for (final payment in unsyncedPayments) {
        await DatabaseService.payments.put(
          payment.id,
          payment.copyWith(synced: true, updatedAt: now),
        );
      }

      print('Synced ${unsyncedPayments.length} payments');
    } catch (e) {
      print('Error syncing payments: $e');
    }
  }

  Future<void> syncCreditNotes() async {
    if (!await isAvailable) return;
    
    try {
      final unsyncedCreditNotes = DatabaseService.creditNotes.values
          .where((cn) => !cn.synced)
          .toList();

      if (unsyncedCreditNotes.isEmpty) return;

      final now = DateTime.now();
      final writes = <Map<String, dynamic>>[];

      for (final creditNote in unsyncedCreditNotes) {
        writes.add({
          'collection': 'creditNotes',
          'documentId': creditNote.id,
          'data': creditNote.toJson(),
        });
      }

      for (var i = 0; i < writes.length; i += 500) {
        final batch = writes.skip(i).take(500).toList();
        await _restService!.batchWrite(batch);
      }

      // Mark as synced
      for (final creditNote in unsyncedCreditNotes) {
        final updated = CreditNote(
          id: creditNote.id,
          customerId: creditNote.customerId,
          sourceInvoiceId: creditNote.sourceInvoiceId,
          date: creditNote.date,
          totalCredit: creditNote.totalCredit,
          usedAmount: creditNote.usedAmount,
          remainingCredit: creditNote.remainingCredit,
          status: creditNote.status,
          createdAt: creditNote.createdAt,
          updatedAt: now,
          synced: true,
        );
        await DatabaseService.creditNotes.put(updated.id, updated);
      }

      print('Synced ${unsyncedCreditNotes.length} credit notes');
    } catch (e) {
      print('Error syncing credit notes: $e');
    }
  }

  Future<void> syncReturns() async {
    if (!await isAvailable) return;
    
    try {
      final unsyncedReturns = DatabaseService.returns.values
          .where((r) => !r.synced)
          .toList();

      if (unsyncedReturns.isEmpty) return;

      final now = DateTime.now();
      final writes = <Map<String, dynamic>>[];

      for (final returnRecord in unsyncedReturns) {
        writes.add({
          'collection': 'returns',
          'documentId': returnRecord.id,
          'data': returnRecord.toJson(),
        });
      }

      for (var i = 0; i < writes.length; i += 500) {
        final batch = writes.skip(i).take(500).toList();
        await _restService!.batchWrite(batch);
      }

      // Mark as synced
      for (final returnRecord in unsyncedReturns) {
        final updated = ReturnRecord(
          id: returnRecord.id,
          invoiceId: returnRecord.invoiceId,
          customerId: returnRecord.customerId,
          date: returnRecord.date,
          itemsReturned: returnRecord.itemsReturned,
          refundType: returnRecord.refundType,
          refundAmount: returnRecord.refundAmount,
          creditNoteId: returnRecord.creditNoteId,
          notes: returnRecord.notes,
          createdAt: returnRecord.createdAt,
          updatedAt: now,
          synced: true,
        );
        await DatabaseService.returns.put(updated.id, updated);
      }

      print('Synced ${unsyncedReturns.length} returns');
    } catch (e) {
      print('Error syncing returns: $e');
    }
  }

  Future<void> syncCashFlow() async {
    if (!await isAvailable) return;
    
    try {
      final unsyncedCashFlow = DatabaseService.cashFlow.values
          .where((cf) => !cf.synced)
          .toList();

      if (unsyncedCashFlow.isEmpty) return;

      final now = DateTime.now();
      final writes = <Map<String, dynamic>>[];

      for (final cashFlow in unsyncedCashFlow) {
        writes.add({
          'collection': 'cashFlow',
          'documentId': cashFlow.id,
          'data': cashFlow.toJson(),
        });
      }

      for (var i = 0; i < writes.length; i += 500) {
        final batch = writes.skip(i).take(500).toList();
        await _restService!.batchWrite(batch);
      }

      // Mark as synced
      for (final cashFlow in unsyncedCashFlow) {
        final updated = CashFlow(
          id: cashFlow.id,
          date: cashFlow.date,
          type: cashFlow.type,
          amount: cashFlow.amount,
          paymentMethod: cashFlow.paymentMethod,
          invoiceId: cashFlow.invoiceId,
          returnId: cashFlow.returnId,
          description: cashFlow.description,
          createdAt: cashFlow.createdAt,
          updatedAt: now,
          synced: true,
        );
        await DatabaseService.cashFlow.put(updated.id, updated);
      }

      print('Synced ${unsyncedCashFlow.length} cash flow entries');
    } catch (e) {
      print('Error syncing cash flow: $e');
    }
  }

  Future<void> syncGrn() async {
    if (!await isAvailable) return;
    
    try {
      final unsyncedGrn = DatabaseService.grn.values
          .where((g) => !g.synced)
          .toList();

      if (unsyncedGrn.isEmpty) return;

      final now = DateTime.now();
      final writes = <Map<String, dynamic>>[];

      for (final grn in unsyncedGrn) {
        writes.add({
          'collection': 'grn',
          'documentId': grn.id,
          'data': grn.toJson(),
        });
      }

      for (var i = 0; i < writes.length; i += 500) {
        final batch = writes.skip(i).take(500).toList();
        await _restService!.batchWrite(batch);
      }

      // Mark as synced
      for (final grn in unsyncedGrn) {
        final updated = Grn(
          id: grn.id,
          supplierId: grn.supplierId,
          date: grn.date,
          items: grn.items,
          notes: grn.notes,
          createdAt: grn.createdAt,
          updatedAt: now,
          synced: true,
        );
        await DatabaseService.grn.put(updated.id, updated);
      }

      print('Synced ${unsyncedGrn.length} GRN records');
    } catch (e) {
      print('Error syncing GRN: $e');
    }
  }

  Future<void> syncJobNotes() async {
    if (!await isAvailable) return;
    
    try {
      final unsyncedJobNotes = DatabaseService.jobNotes.values
          .where((jn) => !jn.synced)
          .toList();

      if (unsyncedJobNotes.isEmpty) return;

      final now = DateTime.now();
      final writes = <Map<String, dynamic>>[];

      for (final jobNote in unsyncedJobNotes) {
        writes.add({
          'collection': 'jobNotes',
          'documentId': jobNote.id,
          'data': jobNote.toJson(),
        });
      }

      for (var i = 0; i < writes.length; i += 500) {
        final batch = writes.skip(i).take(500).toList();
        await _restService!.batchWrite(batch);
      }

      // Mark as synced
      for (final jobNote in unsyncedJobNotes) {
        await DatabaseService.jobNotes.put(
          jobNote.id,
          jobNote.copyWith(synced: true, updatedAt: now),
        );
      }

      print('Synced ${unsyncedJobNotes.length} job notes');
    } catch (e) {
      print('Error syncing job notes: $e');
    }
  }

  Future<void> syncSettings() async {
    if (!await isAvailable) {
      print('Firebase not available - skipping settings sync');
      return;
    }
    
    try {
      final settingsBox = DatabaseService.settings;
      final settings = settingsBox.get('default');

      if (settings == null) {
        print('No settings to sync');
        return;
      }

      print('Syncing settings to Firebase...');
      final settingsJson = settings.toJson();
      print('Settings data: $settingsJson');
      
      await _restService!.setDocument(
        collection: 'settings',
        documentId: 'default',
        data: settingsJson,
      );

      // Update the updatedAt timestamp
      final updated = settings.copyWith(updatedAt: DateTime.now());
      await settingsBox.put('default', updated);

      print('✓ Synced settings');
    } catch (e, stackTrace) {
      print('✗ Error syncing settings: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }
}
