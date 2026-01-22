import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../models/user.dart';

class AuthNotifier extends StateNotifier<AsyncValue<User?>> {
  AuthNotifier(this._apiClient) : super(const AsyncValue.loading()) {
    _loadUser();
  }

  final ApiClient _apiClient;

  Future<void> _loadUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final userEmail = prefs.getString('user_email');
      final userId = prefs.getString('user_id');
      final userName = prefs.getString('user_name');
      
      if (kDebugMode) {
        print('AuthNotifier: Loading user - Token exists: ${token != null}');
      }
      
      if (token != null && userEmail != null && userId != null) {
        try {
          final userData = User(
            id: userId,
            email: userEmail,
            name: userName,
          );
          
          if (kDebugMode) {
            print('AuthNotifier: User loaded from storage: ${userData.email}');
          }
          
          state = AsyncValue.data(userData);
        } catch (e) {
          if (kDebugMode) {
            print('AuthNotifier: Error loading user from storage: $e');
          }
          await logout();
          state = const AsyncValue.data(null);
        }
      } else {
        if (kDebugMode) {
          print('AuthNotifier: No stored user found');
        }
        state = const AsyncValue.data(null);
      }
    } catch (e) {
      if (kDebugMode) {
        print('AuthNotifier: Error in _loadUser: $e');
      }
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> login(String email, String password) async {
    try {
      if (kDebugMode) {
        print('AuthNotifier: Starting login for: $email');
      }
      
      state = const AsyncValue.loading();
      
      final response = await _apiClient.dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });

      if (kDebugMode) {
        print('AuthNotifier: Login response status: ${response.statusCode}');
        print('AuthNotifier: Login response data: ${response.data}');
      }

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final token = data['token'] as String;
        
        // Since the API only returns token, we'll create a user object with the email
        // and extract user ID from the JWT token if possible
        String userId = 'user_${DateTime.now().millisecondsSinceEpoch}';
        
        // Try to decode JWT token to get user info (basic decode without verification)
        try {
          final parts = token.split('.');
          if (parts.length == 3) {
            final payload = parts[1];
            // Add padding if needed
            String normalizedPayload = payload;
            switch (payload.length % 4) {
              case 1:
                normalizedPayload += '===';
                break;
              case 2:
                normalizedPayload += '==';
                break;
              case 3:
                normalizedPayload += '=';
                break;
            }
            
            final decoded = utf8.decode(base64Url.decode(normalizedPayload));
            final tokenData = jsonDecode(decoded) as Map<String, dynamic>;
            
            if (tokenData.containsKey('id')) {
              userId = tokenData['id'] as String;
            }
            
            if (kDebugMode) {
              print('AuthNotifier: Decoded token data: $tokenData');
            }
          }
        } catch (e) {
          if (kDebugMode) {
            print('AuthNotifier: Could not decode JWT token: $e');
          }
        }
        
        final user = User(
          id: userId,
          email: email, // Use the email from login form
          name: null, // API doesn't provide name in login response
        );
        
        // Store auth data
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', token);
        await prefs.setString('user_email', user.email);
        await prefs.setString('user_id', user.id);
        
        if (kDebugMode) {
          print('AuthNotifier: Login successful, token stored');
        }
        
        state = AsyncValue.data(user);
      } else {
        throw Exception('Login failed: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        print('AuthNotifier: Login DioException: ${e.type} - ${e.message}');
        print('AuthNotifier: Response data: ${e.response?.data}');
      }
      
      String errorMessage = 'Login failed';
      if (e.response?.data != null) {
        final responseData = e.response!.data;
        if (responseData is Map<String, dynamic> && responseData.containsKey('message')) {
          errorMessage = responseData['message'];
        } else if (responseData is String) {
          errorMessage = responseData;
        }
      } else if (e.message != null) {
        errorMessage = e.message!;
      }
      
      state = AsyncValue.error(errorMessage, StackTrace.current);
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('AuthNotifier: Login error: $e');
      }
      state = AsyncValue.error(e, StackTrace.current);
      rethrow;
    }
  }

  Future<void> register(String email, String password, {String? name}) async {
    try {
      if (kDebugMode) {
        print('AuthNotifier: Starting registration for: $email');
      }
      
      state = const AsyncValue.loading();
      
      final response = await _apiClient.dio.post('/auth/register', data: {
        'email': email,
        'password': password,
        if (name != null) 'name': name,
      });

      if (kDebugMode) {
        print('AuthNotifier: Registration response status: ${response.statusCode}');
        print('AuthNotifier: Registration response data: ${response.data}');
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data as Map<String, dynamic>;
        final token = data['token'] as String;
        
        // Since the API only returns token, we'll create a user object with the provided info
        String userId = 'user_${DateTime.now().millisecondsSinceEpoch}';
        
        // Try to decode JWT token to get user info (basic decode without verification)
        try {
          final parts = token.split('.');
          if (parts.length == 3) {
            final payload = parts[1];
            // Add padding if needed
            String normalizedPayload = payload;
            switch (payload.length % 4) {
              case 1:
                normalizedPayload += '===';
                break;
              case 2:
                normalizedPayload += '==';
                break;
              case 3:
                normalizedPayload += '=';
                break;
            }
            
            final decoded = utf8.decode(base64Url.decode(normalizedPayload));
            final tokenData = jsonDecode(decoded) as Map<String, dynamic>;
            
            if (tokenData.containsKey('id')) {
              userId = tokenData['id'] as String;
            }
            
            if (kDebugMode) {
              print('AuthNotifier: Decoded token data: $tokenData');
            }
          }
        } catch (e) {
          if (kDebugMode) {
            print('AuthNotifier: Could not decode JWT token: $e');
          }
        }
        
        final user = User(
          id: userId,
          email: email, // Use the email from registration form
          name: name, // Use the name from registration form
        );
        
        // Store auth data after successful registration
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', token);
        await prefs.setString('user_email', user.email);
        await prefs.setString('user_id', user.id);
        if (user.name != null) {
          await prefs.setString('user_name', user.name!);
        }
        
        if (kDebugMode) {
          print('AuthNotifier: Registration successful, user logged in automatically');
        }
        
        // Automatically log in the user after successful registration
        state = AsyncValue.data(user);
      } else {
        throw Exception('Registration failed: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        print('AuthNotifier: Registration DioException: ${e.type} - ${e.message}');
        print('AuthNotifier: Response data: ${e.response?.data}');
      }
      
      String errorMessage = 'Registration failed';
      if (e.response?.data != null) {
        final responseData = e.response!.data;
        if (responseData is Map<String, dynamic> && responseData.containsKey('message')) {
          errorMessage = responseData['message'];
        } else if (responseData is String) {
          errorMessage = responseData;
        }
      } else if (e.message != null) {
        errorMessage = e.message!;
      }
      
      state = AsyncValue.error(errorMessage, StackTrace.current);
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('AuthNotifier: Registration error: $e');
      }
      state = AsyncValue.error(e, StackTrace.current);
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      if (kDebugMode) {
        print('AuthNotifier: Logging out user');
      }
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_email');
      await prefs.remove('user_id');
      await prefs.remove('user_name');
      
      if (kDebugMode) {
        print('AuthNotifier: User logged out, tokens cleared');
      }
      
      state = const AsyncValue.data(null);
    } catch (e) {
      if (kDebugMode) {
        print('AuthNotifier: Error during logout: $e');
      }
      // Even if there's an error, clear the state
      state = const AsyncValue.data(null);
    }
  }

  // Method to check if user is authenticated
  bool get isAuthenticated {
    return state.value != null;
  }

  // Method to get current user
  User? get currentUser {
    return state.value;
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AsyncValue<User?>>((ref) {
  final apiClient = ref.read(apiClientProvider);
  return AuthNotifier(apiClient);
});