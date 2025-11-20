import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider to trigger UI refresh when data changes
final dataRefreshProvider = StateProvider<int>((ref) => 0);

/// Helper function to refresh all data-dependent widgets
void refreshData(WidgetRef ref) {
  ref.read(dataRefreshProvider.notifier).state++;
}

