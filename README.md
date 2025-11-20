# A2 Computer Systems - Desktop POS Application

A comprehensive desktop Point of Sale (POS) application built with Flutter for Windows.

## Features

- **Offline-First Architecture**: Works fully offline, syncs to Firebase when online
- **Complete POS Operations**: Sales, Inventory, Customer Management, Installments, Returns
- **Warranty Management**: Track warranties and process returns
- **Payment Flexibility**: Support for cash, card, cheque, credit, and installments
- **Comprehensive Reporting**: Sales, payments, inventory, and cash flow reports

## Tech Stack

- Flutter 3.29.2
- Dart 3.7.2
- Firebase Firestore
- Hive (Local Database)
- Riverpod (State Management)

## Getting Started

1. Install Flutter dependencies:
   ```bash
   flutter pub get
   ```

2. Generate code:
   ```bash
   flutter pub run build_runner build --delete-conflicting-outputs
   ```

3. Initialize Firebase:
   - Add your `firebase_options.dart` file (generate via Firebase CLI)
   - Configure Firebase project

4. Run the application:
   ```bash
   flutter run -d windows
   ```

## Project Structure

```
lib/
├── main.dart
├── models/          # Data models
├── services/        # Business logic and services
├── repositories/    # Data access layer
├── providers/       # Riverpod providers
├── screens/         # UI screens
├── widgets/         # Reusable widgets
└── utils/           # Utilities and helpers
```

