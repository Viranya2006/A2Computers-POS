/// Firebase Configuration
/// Contains Firebase project credentials for REST API access
class FirebaseConfig {
  static const String projectId = 'a2-computer-systems-1b30b';
  static const String apiKey = 'AIzaSyCInvO_n2WP1k0SJj7782Tqs1A251cn2HI';
  
  /// Check if Firebase is configured
  static bool get isConfigured => projectId.isNotEmpty && apiKey.isNotEmpty;
}

