import 'package:hive_flutter/hive_flutter.dart';
import '../models/product.dart';
import '../models/customer.dart';
import '../models/supplier.dart';
import '../models/invoice.dart';
import '../models/invoice_item.dart';
import '../models/payment.dart';
import '../models/credit_note.dart';
import '../models/return_record.dart';
import '../models/return_item.dart';
import '../models/cash_flow.dart';
import '../models/grn.dart';
import '../models/grn_item.dart';
import '../models/job_note.dart';
import '../models/settings.dart';
import 'firebase_sync_service.dart';

class DatabaseService {
  static const String productsBox = 'products';
  static const String customersBox = 'customers';
  static const String suppliersBox = 'suppliers';
  static const String invoicesBox = 'invoices';
  static const String paymentsBox = 'payments';
  static const String creditNotesBox = 'creditNotes';
  static const String returnsBox = 'returns';
  static const String cashFlowBox = 'cashFlow';
  static const String grnBox = 'grn';
  static const String jobNotesBox = 'jobNotes';
  static const String settingsBox = 'settings';
  
  // Track Firebase availability for sync operations
  static bool firebaseAvailable = false;

  static Future<void> initialize() async {
    // Register adapters
    Hive.registerAdapter(ProductAdapter());
    Hive.registerAdapter(CustomerAdapter());
    Hive.registerAdapter(SupplierAdapter());
    Hive.registerAdapter(InvoiceAdapter());
    Hive.registerAdapter(InvoiceItemAdapter());
    Hive.registerAdapter(PaymentAdapter());
    Hive.registerAdapter(CreditNoteAdapter());
    Hive.registerAdapter(ReturnRecordAdapter());
    Hive.registerAdapter(ReturnItemAdapter());
    Hive.registerAdapter(CashFlowAdapter());
    Hive.registerAdapter(GrnAdapter());
    Hive.registerAdapter(GrnItemAdapter());
    Hive.registerAdapter(JobNoteAdapter());
    Hive.registerAdapter(SettingsAdapter());

    // Open boxes
    await Hive.openBox<Product>(productsBox);
    await Hive.openBox<Customer>(customersBox);
    await Hive.openBox<Supplier>(suppliersBox);
    await Hive.openBox<Invoice>(invoicesBox);
    await Hive.openBox<Payment>(paymentsBox);
    await Hive.openBox<CreditNote>(creditNotesBox);
    await Hive.openBox<ReturnRecord>(returnsBox);
    await Hive.openBox<CashFlow>(cashFlowBox);
    await Hive.openBox<Grn>(grnBox);
    await Hive.openBox<JobNote>(jobNotesBox);
    await Hive.openBox<Settings>(settingsBox);

    // Initialize default settings if not exists
    final settingsBoxRef = Hive.box<Settings>(settingsBox);
    if (settingsBoxRef.isEmpty) {
      await settingsBoxRef.put(
        'default',
        Settings(
          shopName: 'A2 Computer Systems',
          updatedAt: DateTime.now(),
          enableAutoSync: false,
          syncIntervalMinutes: 5,
        ),
      );
    }
  }

  static Box<Product> get products => Hive.box<Product>(productsBox);
  static Box<Customer> get customers => Hive.box<Customer>(customersBox);
  static Box<Supplier> get suppliers => Hive.box<Supplier>(suppliersBox);
  static Box<Invoice> get invoices => Hive.box<Invoice>(invoicesBox);
  static Box<Payment> get payments => Hive.box<Payment>(paymentsBox);
  static Box<CreditNote> get creditNotes =>
      Hive.box<CreditNote>(creditNotesBox);
  static Box<ReturnRecord> get returns => Hive.box<ReturnRecord>(returnsBox);
  static Box<CashFlow> get cashFlow => Hive.box<CashFlow>(cashFlowBox);
  static Box<Grn> get grn => Hive.box<Grn>(grnBox);
  static Box<JobNote> get jobNotes => Hive.box<JobNote>(jobNotesBox);
  static Box<Settings> get settings => Hive.box<Settings>(settingsBox);
  
  // Firebase sync service instance
  static final FirebaseSyncService firebaseSyncService = FirebaseSyncService();
}

