# Setup Instructions for A2 Computer Systems POS

## Prerequisites

1. **Flutter SDK**: Ensure Flutter 3.29.2 is installed
   ```bash
   flutter --version
   ```

2. **Dart SDK**: Ensure Dart 3.7.2 is installed
   ```bash
   dart --version
   ```

3. **Windows Desktop Support**: Enable Windows desktop support
   ```bash
   flutter config --enable-windows-desktop
   ```

## Installation Steps

### 1. Install Dependencies

```bash
flutter pub get
```

### 2. Generate Code

Generate Hive adapters and other generated code:

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### 3. Firebase Setup

1. Create a Firebase project at https://console.firebase.google.com/

2. Add a Windows app to your Firebase project

3. Install Firebase CLI:
   ```bash
   npm install -g firebase-tools
   ```

4. Install FlutterFire CLI:
   ```bash
   dart pub global activate flutterfire_cli
   ```

5. Configure Firebase:
   ```bash
   flutterfire configure
   ```
   
   This will generate the `firebase_options.dart` file with your Firebase credentials.

6. Update `lib/firebase_options.dart` with your actual Firebase configuration values.

### 4. Run the Application

```bash
flutter run -d windows
```

## Project Structure

```
lib/
├── main.dart                 # Application entry point
├── firebase_options.dart     # Firebase configuration (generated)
├── models/                   # Data models with Hive annotations
├── services/                 # Business logic services
│   ├── database_service.dart
│   ├── firebase_sync_service.dart
│   ├── invoice_service.dart
│   ├── return_service.dart
│   ├── warranty_service.dart
│   └── receipt_service.dart
├── screens/                  # UI screens
│   ├── dashboard_screen.dart
│   ├── sales_screen.dart
│   ├── customer_management_screen.dart
│   ├── supplier_management_screen.dart
│   ├── inventory_screen.dart
│   ├── grn_screen.dart
│   ├── installment_settlements_screen.dart
│   ├── warranty_returns_screen.dart
│   ├── job_notes_screen.dart
│   ├── cash_flow_screen.dart
│   ├── reports_screen.dart
│   └── settings_screen.dart
├── theme/                    # App theme
│   └── app_theme.dart
└── widgets/                  # Reusable widgets (if any)
```

## Features

- ✅ Offline-first architecture with Hive local database
- ✅ Firebase sync for cloud backup
- ✅ Complete POS functionality
- ✅ Customer and Supplier management
- ✅ Inventory management with GRN
- ✅ Installment and payment tracking
- ✅ Warranty and returns processing
- ✅ Cash flow tracking
- ✅ Reports and analytics
- ✅ Receipt printing
- ✅ Job notes management

## Troubleshooting

### Issue: Hive adapters not generated

**Solution**: Run the build runner again:
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### Issue: Firebase not configured

**Solution**: Make sure you've run `flutterfire configure` and updated `firebase_options.dart` with your actual Firebase credentials.

### Issue: Windows desktop not supported

**Solution**: Enable Windows desktop support:
```bash
flutter config --enable-windows-desktop
```

### Issue: Dependencies not found

**Solution**: Run:
```bash
flutter clean
flutter pub get
```

## Development Notes

- The app uses Riverpod for state management
- Hive is used for local database storage
- Firebase Firestore is used for cloud sync
- All data is stored locally first, then synced to Firebase when online
- The app works fully offline - no internet connection required for daily operations

## Next Steps

1. Configure Firebase project and update `firebase_options.dart`
2. Run `flutter pub get` to install dependencies
3. Run `flutter pub run build_runner build` to generate code
4. Run `flutter run -d windows` to start the app

