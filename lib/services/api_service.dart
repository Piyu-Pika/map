import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../core/api_client.dart';

class ApiService {
  final ApiClient _apiClient;

  ApiService(this._apiClient);

  // Test API connection
  Future<bool> testConnection() async {
    try {
      if (kDebugMode) {
        print('ApiService: Testing API connection...');
      }
      
      final response = await _apiClient.dio.get('/health').timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Connection timeout');
        },
      );
      
      if (kDebugMode) {
        print('ApiService: Connection test response: ${response.statusCode}');
      }
      
      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) {
        print('ApiService: Connection test failed: $e');
      }
      return false;
    }
  }

  // Test auth endpoints
  Future<Map<String, dynamic>?> testAuth() async {
    try {
      if (kDebugMode) {
        print('ApiService: Testing auth endpoints...');
      }
      
      // Try to register a test user
      final response = await _apiClient.dio.post('/auth/register', data: {
        'email': 'test@example.com',
        'password': 'test123',
        'name': 'Test User',
      });
      
      if (kDebugMode) {
        print('ApiService: Auth test response: ${response.statusCode}');
        print('ApiService: Auth test data: ${response.data}');
      }
      
      return response.data;
    } catch (e) {
      if (kDebugMode) {
        print('ApiService: Auth test failed: $e');
      }
      return null;
    }
  }
}