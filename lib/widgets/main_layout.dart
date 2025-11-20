import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../services/firebase_config.dart';
import '../screens/dashboard_screen.dart';
import '../screens/sales_screen.dart';
import '../screens/inventory_screen.dart';
import '../screens/grn_screen.dart';
import '../screens/customer_management_screen.dart';
import '../screens/supplier_management_screen.dart';
import '../screens/installment_settlements_screen.dart';
import '../screens/warranty_returns_screen.dart';
import '../screens/job_notes_screen.dart';
import '../screens/cash_flow_screen.dart';
import '../screens/reports_screen.dart';
import '../screens/settings_screen.dart';

final selectedScreenProvider = StateProvider<int>((ref) => 0);

class MainLayout extends ConsumerStatefulWidget {
  final Widget? initialScreen;

  const MainLayout({super.key, this.initialScreen});

  @override
  ConsumerState<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends ConsumerState<MainLayout> {
  final List<_NavItem> _navItems = [
    _NavItem(icon: Icons.dashboard, label: 'Dashboard', screen: const DashboardScreen()),
    _NavItem(icon: Icons.point_of_sale, label: 'Sales', screen: const SalesScreen()),
    _NavItem(icon: Icons.inventory_2, label: 'Inventory', screen: const InventoryScreen()),
    _NavItem(icon: Icons.inventory, label: 'GRN', screen: const GrnScreen()),
    _NavItem(icon: Icons.people, label: 'Customers', screen: const CustomerManagementScreen()),
    _NavItem(icon: Icons.business, label: 'Suppliers', screen: const SupplierManagementScreen()),
    _NavItem(icon: Icons.payment, label: 'Installments', screen: const InstallmentSettlementsScreen()),
    _NavItem(icon: Icons.assignment_return, label: 'Warranty & Returns', screen: const WarrantyReturnsScreen()),
    _NavItem(icon: Icons.note, label: 'Job Notes', screen: const JobNotesScreen()),
    _NavItem(icon: Icons.account_balance_wallet, label: 'Cash Flow', screen: const CashFlowScreen()),
    _NavItem(icon: Icons.analytics, label: 'Reports', screen: const ReportsScreen()),
    _NavItem(icon: Icons.settings, label: 'Settings', screen: const SettingsScreen()),
  ];

  @override
  Widget build(BuildContext context) {
    final selectedIndex = ref.watch(selectedScreenProvider);
    final settings = DatabaseService.settings.get('default');
    final shopName = settings?.shopName ?? 'A2 Computer Systems';

    return Scaffold(
      body: Row(
        children: [
          // Sidebar Navigation
          Container(
            width: 240,
            color: Colors.white,
            child: Column(
              children: [
                // Logo/Shop Name
               // Logo/Shop Name
                Container(
                  height: 64, // <--- FIXED HEIGHT to match AppBar
                  padding: const EdgeInsets.symmetric(horizontal: 20), // Remove vertical padding
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Theme.of(context).dividerColor,
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.store,
                        color: Theme.of(context).colorScheme.primary,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          shopName,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                          maxLines: 2, // Keep multi-line support
                          // overflow: TextOverflow.ellipsis, 
                        ),
                      ),
                    ],
                  ),
                ),
                // Navigation Items
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _navItems.length,
                    itemBuilder: (context, index) {
                      final item = _navItems[index];
                      final isSelected = selectedIndex == index;
                      return _NavTile(
                        icon: item.icon,
                        label: item.label,
                        isSelected: isSelected,
                        onTap: () {
                          ref.read(selectedScreenProvider.notifier).state = index;
                        },
                      );
                    },
                  ),
                ),
                // Sync Status
                _buildSyncStatus(context),
              ],
            ),
          ),
          // Main Content Area
          Expanded(
            child: Column(
              children: [
                // Top App Bar
                _buildAppBar(context, selectedIndex),
                // Content
                Expanded(
                  child: Container(
                    color: Theme.of(context).colorScheme.surface,
                    child: IndexedStack(
                      index: selectedIndex,
                      children: _navItems.map((item) => item.screen).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, int selectedIndex) {
    final now = DateTime.now();
    final dateTimeStr = DateFormat('EEEE, MMMM d, y • h:mm a').format(now);
    final isOnline = DatabaseService.firebaseAvailable;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).dividerColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Text(
            _navItems[selectedIndex].label,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const Spacer(),
          // Date/Time
          Text(
            dateTimeStr,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                ),
          ),
          const SizedBox(width: 16),
          // Sync Status Indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isOnline
                  ? Colors.green.withValues(alpha: 0.1)
                  : Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isOnline ? Colors.green : Colors.grey,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isOnline ? 'Online' : 'Offline',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isOnline ? Colors.green.shade700 : Colors.grey.shade700,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncStatus(BuildContext context) {
    if (!FirebaseConfig.isConfigured) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor,
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sync Status',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                DatabaseService.firebaseAvailable
                    ? Icons.cloud_done
                    : Icons.cloud_off,
                size: 16,
                color: DatabaseService.firebaseAvailable
                    ? Colors.green
                    : Colors.grey,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  DatabaseService.firebaseAvailable
                      ? 'Synced'
                      : 'Offline',
                  style: Theme.of(context).textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final Widget screen;

  _NavItem({
    required this.icon,
    required this.label,
    required this.screen,
  });
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavTile({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                  width: 1,
                )
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

