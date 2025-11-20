import 'dart:convert';
import 'package:http/http.dart' as http;

/// Firebase REST API Service
/// Uses Firestore REST API to avoid C++ SDK linking issues on Windows
class FirebaseRestService {
  final String projectId;
  final String apiKey;
  final String baseUrl;

  FirebaseRestService({
    required this.projectId,
    required this.apiKey,
  }) : baseUrl = 'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents';
  
  // Get the document resource name (without the base URL prefix)
  String _getDocumentName(String collection, String documentId) {
    return 'projects/$projectId/databases/(default)/documents/$collection/$documentId';
  }

  /// Check if Firebase is available (internet connection check)
  Future<bool> checkConnection() async {
    // Try multiple endpoints to ensure we can reach the internet
    final endpoints = [
      'https://www.google.com',
      'https://www.googleapis.com',
      'https://firestore.googleapis.com',
    ];
    
    Exception? lastException;
    
    for (final endpoint in endpoints) {
      try {
        print('Checking connectivity via $endpoint...');
        final response = await http.get(
          Uri.parse(endpoint),
        ).timeout(const Duration(seconds: 10));
        
        // Any response (even 404, 400, etc.) means we have internet connectivity
        // Only network errors (timeout, no connection) should return false
        print('✓ Internet connectivity check: Status ${response.statusCode} - Connection available via $endpoint');
        return true;
      } on http.ClientException catch (e) {
        // This is definitely a network error
        print('✗ Network error (ClientException) with $endpoint: $e');
        lastException = e;
        continue; // Try next endpoint
      } catch (e) {
        // Check if it's a network-level error
        final errorStr = e.toString().toLowerCase();
        final isNetworkError = errorStr.contains('timeout') || 
            errorStr.contains('socket') || 
            errorStr.contains('network') ||
            errorStr.contains('connection') ||
            errorStr.contains('failed host lookup') ||
            errorStr.contains('name resolution') ||
            errorStr.contains('clientexception') ||
            errorStr.contains('os error') ||
            errorStr.contains('handshake') ||
            errorStr.contains('certificate');
        
        if (isNetworkError) {
          print('✗ Network error with $endpoint: $e');
          lastException = e is Exception ? e : Exception(e.toString());
          continue; // Try next endpoint
        } else {
          // Other errors might be configuration issues, but connectivity exists
          print('✓ Connection check: Got response from $endpoint (error but connectivity exists): $e');
          return true; // Assume connectivity exists, error might be config-related
        }
      }
    }
    
    // All endpoints failed - no internet
    print('✗ All connectivity checks failed - No internet connection');
    if (lastException != null) {
      print('Last error: $lastException');
    }
    return false;
  }

  /// Delete a document
  Future<void> deleteDocument({
    required String collection,
    required String documentId,
  }) async {
    try {
      final url = '$baseUrl/$collection/$documentId?key=$apiKey';
      
      final response = await http.delete(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200 && response.statusCode != 404) {
        // 404 is OK - document doesn't exist
        throw Exception('Failed to delete document: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error deleting document: $e');
      rethrow;
    }
  }

  /// Create or update a document
  Future<void> setDocument({
    required String collection,
    required String documentId,
    required Map<String, dynamic> data,
  }) async {
    try {
      final url = '$baseUrl/$collection/$documentId?key=$apiKey';
      
      // Convert data to Firestore format
      final firestoreData = _convertToFirestoreFormat(data);
      
      final response = await http.patch(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'fields': firestoreData,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Failed to set document: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error setting document: $e');
      rethrow;
    }
  }

  /// Batch write multiple documents
  Future<void> batchWrite(List<Map<String, dynamic>> writes) async {
    try {
      final url = '$baseUrl:commit?key=$apiKey';
      
      final batchWrites = writes.map((write) {
        final collection = write['collection'] as String;
        final documentId = write['documentId'] as String;
        final data = write['data'] as Map<String, dynamic>;
        
        // Use the correct document name format (resource path, not full URL)
        final documentName = _getDocumentName(collection, documentId);
        
        return {
          'update': {
            'name': documentName,
            'fields': _convertToFirestoreFormat(data),
          }
        };
      }).toList();

      final requestBody = jsonEncode({
        'writes': batchWrites,
      });
      
      print('Batch writing ${writes.length} documents to Firestore...');
      
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
        },
        body: requestBody,
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        print('Batch write failed: Status ${response.statusCode}');
        print('Response body: ${response.body}');
        throw Exception('Failed to batch write: ${response.statusCode} - ${response.body}');
      }
      
      print('✓ Batch write successful: ${writes.length} documents');
    } catch (e, stackTrace) {
      print('✗ Error batch writing: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Convert Dart data to Firestore format
  Map<String, dynamic> _convertToFirestoreFormat(Map<String, dynamic> data) {
    final result = <String, dynamic>{};
    
    for (final entry in data.entries) {
      final value = entry.value;
      
      if (value == null) {
        // Firestore REST API: null values should be represented as {'nullValue': null}
        // But we'll include them so they're stored in Firestore
        result[entry.key] = {'nullValue': null};
      } else if (value is String) {
        result[entry.key] = {'stringValue': value};
      } else if (value is int) {
        result[entry.key] = {'integerValue': value.toString()};
      } else if (value is double) {
        result[entry.key] = {'doubleValue': value};
      } else if (value is bool) {
        result[entry.key] = {'booleanValue': value};
      } else if (value is DateTime) {
        result[entry.key] = {'timestampValue': value.toUtc().toIso8601String()};
      } else if (value is List) {
        result[entry.key] = {
          'arrayValue': {
            'values': value.map((v) => _convertValue(v)).toList(),
          }
        };
      } else if (value is Map) {
        result[entry.key] = {
          'mapValue': {
            'fields': _convertToFirestoreFormat(Map<String, dynamic>.from(value)),
          }
        };
      } else {
        // Convert to string as fallback
        result[entry.key] = {'stringValue': value.toString()};
      }
    }
    
    return result;
  }

  /// Convert a single value to Firestore format
  Map<String, dynamic> _convertValue(dynamic value) {
    if (value == null) {
      return {'nullValue': null};
    } else if (value is String) {
      return {'stringValue': value};
    } else if (value is int) {
      return {'integerValue': value.toString()};
    } else if (value is double) {
      return {'doubleValue': value};
    } else if (value is bool) {
      return {'booleanValue': value};
    } else if (value is DateTime) {
      return {'timestampValue': value.toUtc().toIso8601String()};
    } else if (value is Map) {
      return {
        'mapValue': {
          'fields': _convertToFirestoreFormat(Map<String, dynamic>.from(value)),
        }
      };
    } else {
      return {'stringValue': value.toString()};
    }
  }
}

