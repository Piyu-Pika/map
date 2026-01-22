import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/auth_provider.dart';
import '../providers/location_provider.dart';
import '../widgets/coordinate_display.dart';
import '../models/location.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  LatLng? _selectedPoint;
  late AnimationController _fabAnimationController;
  late AnimationController _panelAnimationController;
  bool _isPanelExpanded = false;

  @override
  void initState() {
    super.initState();
    _fabAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _panelAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    // Get current location when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(locationNotifierProvider.notifier).getCurrentLocation();
    });
  }

  @override
  void dispose() {
    _fabAnimationController.dispose();
    _panelAnimationController.dispose();
    super.dispose();
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    setState(() {
      _selectedPoint = point;
    });
    _fabAnimationController.forward();
  }

  void _centerOnCurrentLocation() {
    final locationAsync = ref.read(locationNotifierProvider);
    locationAsync.whenData((location) {
      if (location != null) {
        _mapController.move(
          LatLng(location.latitude, location.longitude),
          15.0,
        );
      }
    });
  }

  void _togglePanel() {
    setState(() {
      _isPanelExpanded = !_isPanelExpanded;
    });
    if (_isPanelExpanded) {
      _panelAnimationController.forward();
    } else {
      _panelAnimationController.reverse();
    }
  }

  void _shareCurrentLocation() {
    final locationAsync = ref.read(locationNotifierProvider);

    locationAsync.when(
      data: (location) {
        if (location != null) {
          final coordinateText =
              '${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}';
          final googleMapsUrl =
              'https://maps.google.com/?q=${location.latitude},${location.longitude}';

          Share.share(
            'Check out my current location:\n\nCoordinates: $coordinateText\nGoogle Maps: $googleMapsUrl',
            subject: 'My Current Location',
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Location not available yet. Please try refreshing.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      error: (error, _) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cannot share location: $error'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      loading: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Getting accurate location... Please wait.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }

  Future<void> _handleLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await ref.read(authNotifierProvider.notifier).logout();
      // Navigation is handled automatically by AuthWrapper
      // No need to manually navigate here
    }
  }

  @override
  Widget build(BuildContext context) {
    final locationAsync = ref.watch(locationNotifierProvider);
    final userAsync = ref.watch(authNotifierProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.95),
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade600,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.map, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Map Explorer',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  userAsync.value?.email ?? 'Welcome',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: PopupMenuButton<String>(
              onSelected: (value) {
                switch (value) {
                  case 'refresh':
                    ref
                        .read(locationNotifierProvider.notifier)
                        .refreshLocation();
                    break;
                  case 'center':
                    _centerOnCurrentLocation();
                    break;
                  case 'share':
                    _shareCurrentLocation();
                    break;
                  // case 'debug':
                  //   Navigator.of(context).push(
                  //     MaterialPageRoute(builder: (context) => const DebugScreen()),
                  //   );
                  //   break;
                  case 'logout':
                    _handleLogout();
                    break;
                }
              },
              icon: const Icon(Icons.more_vert, color: Colors.black87),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'refresh',
                  child: Row(
                    children: [
                      Icon(Icons.refresh, color: Colors.blue),
                      SizedBox(width: 12),
                      Text('Refresh Location'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'center',
                  child: Row(
                    children: [
                      Icon(Icons.my_location, color: Colors.green),
                      SizedBox(width: 12),
                      Text('Center on Me'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'share',
                  child: Row(
                    children: [
                      Icon(Icons.share, color: Colors.purple),
                      SizedBox(width: 12),
                      Text('Share Location'),
                    ],
                  ),
                ),
                // const PopupMenuItem(
                //   value: 'debug',
                //   child: Row(
                //     children: [
                //       Icon(Icons.bug_report, color: Colors.orange),
                //       SizedBox(width: 12),
                //       Text('Debug & Test'),
                //     ],
                //   ),
                // ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout, color: Colors.red),
                      SizedBox(width: 12),
                      Text('Logout'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(28.629442, 77.379047),
              initialZoom: 13.0,
              onTap: _onMapTap,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.map',
              ),
              MarkerLayer(
                markers: [
                  // Current location marker with custom design
                  ...locationAsync.when(
                    data: (location) => location != null
                        ? [
                            Marker(
                              point: LatLng(
                                location.latitude,
                                location.longitude,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade600,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.blue.withValues(alpha: 0.3),
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.person,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ]
                        : <Marker>[],
                    loading: () => <Marker>[],
                    error: (_, __) => <Marker>[],
                  ),
                  // Selected point marker with animation
                  if (_selectedPoint != null)
                    Marker(
                      point: _selectedPoint!,
                      child: AnimatedBuilder(
                        animation: _fabAnimationController,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: 0.8 + (_fabAnimationController.value * 0.2),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.red.shade600,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.red.withValues(alpha: 0.4),
                                    blurRadius: 15,
                                    spreadRadius: 3,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.place,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ],
          ),

          // Coordinate display with improved design
          if (_selectedPoint != null)
            Positioned(
              top: 120,
              left: 16,
              right: 16,
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0, -1),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: _fabAnimationController,
                        curve: Curves.elasticOut,
                      ),
                    ),
                child: CoordinateDisplay(
                  latitude: _selectedPoint!.latitude,
                  longitude: _selectedPoint!.longitude,
                  onClose: () {
                    setState(() => _selectedPoint = null);
                    _fabAnimationController.reverse();
                  },
                ),
              ),
            ),

          // Bottom panel with location info
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: GestureDetector(
              onTap: _togglePanel,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
                height: _isPanelExpanded
                    ? MediaQuery.of(context).size.height * 0.35
                    : 120,
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.4,
                  minHeight: 120,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Handle bar
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Location content
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: locationAsync.when(
                          data: (location) => location != null
                              ? _buildLocationInfo(location)
                              : _buildNoLocationInfo(),
                          loading: () => _buildLoadingInfo(),
                          error: (error, _) => _buildErrorInfo(error),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Center location FAB
          FloatingActionButton(
            heroTag: "center",
            onPressed: _centerOnCurrentLocation,
            backgroundColor: Colors.white,
            foregroundColor: Colors.blue.shade600,
            elevation: 4,
            child: const Icon(Icons.my_location),
          ),
          const SizedBox(height: 16),
          // Clear selection FAB (only show when point is selected)
          if (_selectedPoint != null)
            ScaleTransition(
              scale: _fabAnimationController,
              child: FloatingActionButton(
                heroTag: "clear",
                onPressed: () {
                  setState(() => _selectedPoint = null);
                  _fabAnimationController.reverse();
                },
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                elevation: 4,
                child: const Icon(Icons.clear),
              ),
            ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildLocationInfo(LocationData location) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.location_on,
                color: Colors.green.shade600,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Current Location',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'LIVE',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Coordinates
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.place, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 8),
                  const Text(
                    'Latitude:',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      location.latitude.toStringAsFixed(6),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.place, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 8),
                  const Text(
                    'Longitude:',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      location.longitude.toStringAsFixed(6),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (location.accuracy != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.gps_fixed,
                      size: 16,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Accuracy:',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    Text(
                      '±${location.accuracy!.toStringAsFixed(1)}m',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: location.accuracy! < 10
                            ? Colors.green
                            : Colors.orange,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        if (_isPanelExpanded) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _centerOnCurrentLocation(),
                  icon: const Icon(Icons.center_focus_strong, size: 18),
                  label: const Text('Center Map'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => ref
                      .read(locationNotifierProvider.notifier)
                      .refreshLocation(),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text(
                    'Refresh',
                    style: TextStyle(color: Colors.black),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16), // Add bottom padding for scroll
      ],
    );
  }

  Widget _buildNoLocationInfo() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.location_off, size: 48, color: Colors.grey),
        const SizedBox(height: 16),
        const Text(
          'Location not available',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 16), // Add bottom padding for scroll
      ],
    );
  }

  Widget _buildLoadingInfo() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        const Text(
          'Getting your location...',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 16), // Add bottom padding for scroll
      ],
    );
  }

  Widget _buildErrorInfo(Object error) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
        const SizedBox(height: 16),
        Text(
          'Location Error',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.red.shade600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          error.toString(),
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600),
        ),
        const SizedBox(height: 16),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton.icon(
              onPressed: () =>
                  ref.read(locationNotifierProvider.notifier).refreshLocation(),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (error.toString().contains('permission') ||
                error.toString().contains('denied'))
              TextButton.icon(
                onPressed: () => ref
                    .read(locationNotifierProvider.notifier)
                    .openAppSettings(),
                icon: const Icon(Icons.settings, size: 18),
                label: const Text('Open Settings'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.blue.shade600,
                ),
              ),
            if (error.toString().contains('Location services'))
              TextButton.icon(
                onPressed: () => ref
                    .read(locationNotifierProvider.notifier)
                    .openLocationSettings(),
                icon: const Icon(Icons.location_on, size: 18),
                label: const Text('Enable Location'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.blue.shade600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 16), // Add bottom padding for scroll
      ],
    );
  }
}
