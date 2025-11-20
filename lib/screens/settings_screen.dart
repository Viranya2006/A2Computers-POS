import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/settings.dart';
import '../services/database_service.dart';
import '../services/sync_helper.dart';
import '../services/auto_sync_service.dart';
import '../services/data_deletion_service.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_title.dart';
import '../widgets/primary_button.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _shopNameController;
  late TextEditingController _addressController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _returnPolicyController;
  late TextEditingController _taxPercentageController;
  late TextEditingController _syncIntervalController;
  bool _enableAutoSync = false;
  bool _dangerZoneUnlocked = false;
  int _dangerUnlockCount = 0;
  DateTime? _firstDangerUnlockAt;
  late FocusNode _dangerShortcutFocusNode;

  @override
  void initState() {
    super.initState();
    final settings = DatabaseService.settings.get('default') ??
        Settings(
          shopName: 'A2 Computer Systems',
          updatedAt: DateTime.now(),
        );
    _shopNameController =
        TextEditingController(text: settings.shopName);
    _addressController =
        TextEditingController(text: settings.address ?? '');
    _phoneController =
        TextEditingController(text: settings.phone ?? '');
    _emailController =
        TextEditingController(text: settings.email ?? '');
    _returnPolicyController =
        TextEditingController(text: settings.returnPolicyText ?? '');
    _taxPercentageController = TextEditingController(
      text: settings.taxPercentage?.toString() ?? '',
    );
    _syncIntervalController = TextEditingController(
      text: settings.syncIntervalMinutes.toString(),
    );
    _enableAutoSync = settings.enableAutoSync;
    _dangerShortcutFocusNode = FocusNode();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _dangerShortcutFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _returnPolicyController.dispose();
    _taxPercentageController.dispose();
    _syncIntervalController.dispose();
    _dangerShortcutFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _dangerShortcutFocusNode,
      autofocus: true,
      onKeyEvent: _handleDangerZoneKeyPress,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // Shop Details
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionTitle(title: 'Shop Details'),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _shopNameController,
                    decoration: const InputDecoration(
                      labelText: 'Shop Name *',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: 'Address',
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Return Policy
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionTitle(title: 'Return Policy'),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _returnPolicyController,
                    decoration: const InputDecoration(
                      labelText: 'Return Policy Text',
                      hintText: 'This text will appear on receipts',
                    ),
                    maxLines: 5,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Tax Settings
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionTitle(title: 'Tax Settings'),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _taxPercentageController,
                    decoration: const InputDecoration(
                      labelText: 'Tax Percentage (Optional)',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Auto Sync Settings
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionTitle(title: 'Auto Sync Settings'),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Enable Auto Sync'),
                    subtitle: const Text('Automatically sync data to Firebase in the background'),
                    value: _enableAutoSync,
                    onChanged: (value) {
                      setState(() {
                        _enableAutoSync = value;
                      });
                    },
                  ),
                  if (_enableAutoSync) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _syncIntervalController,
                      decoration: const InputDecoration(
                        labelText: 'Sync Interval (Minutes)',
                        hintText: 'How often to sync (e.g., 5)',
                        helperText: 'Minimum: 1 minute',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (_enableAutoSync && (value == null || value.isEmpty)) {
                          return 'Required when auto sync is enabled';
                        }
                        if (value != null && value.isNotEmpty) {
                          final interval = int.tryParse(value);
                          if (interval == null || interval < 1) {
                            return 'Must be at least 1 minute';
                          }
                        }
                        return null;
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Save Button
            PrimaryButton(
              label: 'Save Settings',
              icon: Icons.save,
              onPressed: _saveSettings,
            ),
            const SizedBox(height: 32),
            if (_dangerZoneUnlocked)
              _buildDangerZoneCard(context)
            else
              _buildDangerZoneUnlocker(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDangerZoneUnlocker(BuildContext context) {
    final warningColor = Colors.red.shade700;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: warningColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Use the Secret key to reveal the Danger Zone actions.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Text(
            'Progress: $_dangerUnlockCount / 3',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ensure this screen stays focused. Any other key or waiting too long will reset the counter.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildDangerZoneCard(BuildContext context) {
    final warningColor = Colors.red.shade700;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning, color: warningColor, size: 24),
              const SizedBox(width: 8),
              Text(
                'Danger Zone',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: warningColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Hide Danger Zone',
                icon: const Icon(Icons.visibility_off),
                color: warningColor,
                onPressed: () {
                  setState(() {
                    _dangerZoneUnlocked = false;
                    _dangerUnlockCount = 0;
                    _firstDangerUnlockAt = null;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'These actions cannot be undone. Proceed with extreme caution.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: warningColor,
                ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _showDeleteAllDataDialog,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                side: BorderSide(color: warningColor, width: 2),
                foregroundColor: warningColor,
              ),
              icon: const Icon(Icons.delete_forever),
              label: const Text('Delete All Data'),
            ),
          ),
        ],
      ),
    );
  }

  void _handleDangerZoneKeyPress(KeyEvent event) {
    if (_dangerZoneUnlocked || event is! KeyDownEvent) return;

    if (event.logicalKey != LogicalKeyboardKey.delete) {
      setState(() {
        _dangerUnlockCount = 0;
        _firstDangerUnlockAt = null;
      });
      return;
    }

    final now = DateTime.now();
    if (_firstDangerUnlockAt == null ||
        now.difference(_firstDangerUnlockAt!) > const Duration(seconds: 3)) {
      _firstDangerUnlockAt = now;
      _dangerUnlockCount = 1;
    } else {
      _dangerUnlockCount += 1;
    }

    if (_dangerUnlockCount >= 3) {
      setState(() {
        _dangerZoneUnlocked = true;
        _dangerUnlockCount = 0;
        _firstDangerUnlockAt = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Danger Zone unlocked'),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    setState(() {});
  }

  void _saveSettings() {
    if (_formKey.currentState!.validate()) {
      final syncInterval = _enableAutoSync
          ? int.tryParse(_syncIntervalController.text) ?? 5
          : 5;
      
      final settings = Settings(
        shopName: _shopNameController.text,
        address: _addressController.text.isEmpty
            ? null
            : _addressController.text,
        phone: _phoneController.text.isEmpty ? null : _phoneController.text,
        email: _emailController.text.isEmpty ? null : _emailController.text,
        returnPolicyText: _returnPolicyController.text.isEmpty
            ? null
            : _returnPolicyController.text,
        taxPercentage: _taxPercentageController.text.isEmpty
            ? null
            : double.tryParse(_taxPercentageController.text),
        updatedAt: DateTime.now(),
        enableAutoSync: _enableAutoSync,
        syncIntervalMinutes: syncInterval,
      );

      DatabaseService.settings.put('default', settings);
      SyncHelper.triggerSync();
      AutoSyncService.instance?.updateSettings();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_enableAutoSync
              ? 'Settings saved. Auto-sync enabled (every $syncInterval minutes)'
              : 'Settings saved'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _showDeleteAllDataDialog() {
    final confirmController = TextEditingController();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red.shade700, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Delete All Data',
                style: TextStyle(color: Colors.red.shade700),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This will permanently delete:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('• All products'),
            const Text('• All customers'),
            const Text('• All suppliers'),
            const Text('• All invoices and sales'),
            const Text('• All payments'),
            const Text('• All returns'),
            const Text('• All GRN records'),
            const Text('• All cash flow entries'),
            const Text('• All job notes'),
            const SizedBox(height: 16),
            const Text(
              'This action cannot be undone!',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: confirmController,
              decoration: const InputDecoration(
                labelText: 'Type "DELETE" to confirm',
                hintText: 'DELETE',
              ),
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              confirmController.dispose();
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (confirmController.text.trim().toUpperCase() == 'DELETE') {
                confirmController.dispose();
                Navigator.of(context).pop();
                _deleteAllData();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please type "DELETE" exactly to confirm'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete All Data'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAllData() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Deleting all data...'),
          ],
        ),
      ),
    );

    try {
      await DataDeletionService.deleteAllData();
      
      if (mounted) {
        Navigator.of(context).pop();
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All data has been deleted successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting data: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }
}
