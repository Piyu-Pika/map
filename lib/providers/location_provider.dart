import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';
import '../models/location.dart';

class LocationNotifier extends StateNotifier<AsyncValue<LocationData?>> {
  LocationNotifier() : super(const AsyncValue.loading()) {
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    // Add a small delay to ensure the widget is built
    await Future.delayed(const Duration(milliseconds: 500));
    await getCurrentLocation();
  }

  Future<LocationData?> getCurrentLocation() async {
    try {
      if (kDebugMode) {
        print('LocationNotifier: Starting location request...');
      }
      
      state = const AsyncValue.loading();
      
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (kDebugMode) {
        print('LocationNotifier: Location services enabled: $serviceEnabled');
      }
      
      if (!serviceEnabled) {
        // Location services are not enabled, try to enable them
        serviceEnabled = await Geolocator.openLocationSettings();
        if (!serviceEnabled) {
          throw Exception('Location services are disabled. Please enable location services in your device settings.');
        }
      }

      // Check location permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (kDebugMode) {
        print('LocationNotifier: Current permission: $permission');
      }
      
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (kDebugMode) {
          print('LocationNotifier: Permission after request: $permission');
        }
        
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied. Please grant location permission to use this feature.');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied. Please enable location permission in app settings.');
      }

      if (kDebugMode) {
        print('LocationNotifier: Getting current position...');
      }

      // Get current position with timeout
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 30),
        ),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Location request timed out. Please try again.');
        },
      );

      if (kDebugMode) {
        print('LocationNotifier: Got position: ${position.latitude}, ${position.longitude}');
      }

      final locationData = LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        altitude: position.altitude,
        heading: position.heading,
        speed: position.speed,
        timestamp: position.timestamp,
      );

      state = AsyncValue.data(locationData);
      return locationData;
    } catch (e) {
      if (kDebugMode) {
        print('LocationNotifier: Error getting location: $e');
      }
      
      String errorMessage = 'Failed to get location';
      if (e.toString().contains('Location services')) {
        errorMessage = 'Location services are disabled';
      } else if (e.toString().contains('permission')) {
        errorMessage = 'Location permission denied';
      } else if (e.toString().contains('timeout')) {
        errorMessage = 'Location request timed out';
      } else if (e.toString().contains('network')) {
        errorMessage = 'Network error while getting location';
      }
      
      state = AsyncValue.error(errorMessage, StackTrace.current);
      return null;
    }
  }

  Future<void> refreshLocation() async {
    if (kDebugMode) {
      print('LocationNotifier: Refreshing location...');
    }
    await getCurrentLocation();
  }

  // Method to check if location services are available
  Future<bool> isLocationServiceAvailable() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      LocationPermission permission = await Geolocator.checkPermission();
      
      return serviceEnabled && 
             permission != LocationPermission.denied && 
             permission != LocationPermission.deniedForever;
    } catch (e) {
      return false;
    }
  }

  // Method to open location settings
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  // Method to open app settings
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }
}

final locationNotifierProvider = StateNotifierProvider<LocationNotifier, AsyncValue<LocationData?>>((ref) {
  return LocationNotifier();
});