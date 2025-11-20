/// Firebase Configuration
/// Contains Firebase project credentials for REST API access
class FirebaseConfig {
  static const String projectId = 'xxxxxxxxxxxxxxxxx';
  static const String apiKey = 'xxxxxxxxxxxxxxxxxx';
  
  /// Check if Firebase is configured
  static bool get isConfigured => projectId.isNotEmpty && apiKey.isNotEmpty;
}

