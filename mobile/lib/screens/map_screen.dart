import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  Position? _currentPosition;
  bool _isLoading = true;
  String? _errorMessage;
  String? _nickname;
  bool _shareLocation = false;
  Timer? _locationUpdateTimer;
  StreamSubscription<QuerySnapshot>? _locationsSubscription;
  List<Map<String, dynamic>> _otherUsersLocations = [];
  LatLng? _savedMapCenter;
  double? _savedMapZoom;

  @override
  void initState() {
    super.initState();
    _loadSavedData();
    _getCurrentLocation();
    _startListeningToLocations();
  }


  Future<void> _loadSavedData() async {
    final nickname = await AuthService.getNickname();
    final shareLocation = await AuthService.getShareLocation();
    final mapPosition = await AuthService.getMapPosition();
    setState(() {
      _nickname = nickname;
      _shareLocation = shareLocation;
      if (mapPosition != null) {
        _savedMapCenter = LatLng(
          mapPosition['latitude']!,
          mapPosition['longitude']!,
        );
        _savedMapZoom = mapPosition['zoom'];
      }
    });
  }

  Future<void> _openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  Future<void> _openAppSettings() async {
    await openAppSettings();
  }

  Future<void> _getCurrentLocation() async {
    try {
      // Check if location services are enabled first
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'location_services_disabled';
        });
        return;
      }

      // Request location permission
      final permission = await Permission.location.request();
      
      if (permission.isDenied || permission.isPermanentlyDenied) {
        setState(() {
          _isLoading = false;
          _errorMessage = permission.isPermanentlyDenied 
              ? 'location_permission_permanently_denied'
              : 'location_permission_denied';
        });
        return;
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentPosition = position;
        _isLoading = false;
        _savedMapCenter ??= LatLng(position.latitude, position.longitude);
        _savedMapZoom ??= 15.0;
      });

      // Save location to Firebase if sharing is enabled
      if (_shareLocation && _nickname != null) {
        await _saveLocationToFirebase();
        _startLocationUpdates();
      }

      // The map will automatically center on initialCenter from MapOptions
      // No need to call move() here as the map hasn't rendered yet
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to get your location: ${e.toString()}';
      });
    }
  }

  Future<void> _refreshLocation() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    await _getCurrentLocation();
  }

  void _centerOnLocation() {
    if (!mounted) return;
    LatLng? target;
    double zoom = _getInitialZoom();
    if (_currentPosition != null) {
      target = LatLng(_currentPosition!.latitude, _currentPosition!.longitude);
      zoom = _savedMapZoom ?? 15.0;
    } else if (_savedMapCenter != null) {
      target = _savedMapCenter;
      zoom = _savedMapZoom ?? zoom;
    }
    if (target != null) {
      try {
        _mapController.move(target, zoom);
        _saveMapViewState(target, zoom);
      } catch (e) {
        // Map might not be ready yet, ignore the error
      }
    }
  }

  Future<void> _saveLocationToFirebase() async {
    if (_currentPosition != null && _nickname != null && _shareLocation) {
      await FirebaseService.saveLocation(
        latitude: _currentPosition!.latitude,
        longitude: _currentPosition!.longitude,
        nickname: _nickname!,
      );
    }
  }

  Future<void> _deleteLocationFromFirebase() async {
    await FirebaseService.deleteLocation();
  }

  void _startLocationUpdates() {
    // Cancel existing timer if any
    _locationUpdateTimer?.cancel();

    // Update location every 5 seconds when sharing is enabled
    if (_shareLocation) {
      _locationUpdateTimer = Timer.periodic(
        const Duration(seconds: 5),
        (timer) async {
          if (_nickname != null && _shareLocation) {
            try {
              // Get fresh location
              Position position = await Geolocator.getCurrentPosition(
                desiredAccuracy: LocationAccuracy.high,
              );
              
              // Update state with new position
              setState(() {
                _currentPosition = position;
              });

              // Save to Firebase with nickname
              await FirebaseService.saveLocation(
                latitude: position.latitude,
                longitude: position.longitude,
                nickname: _nickname!,
              );
            } catch (e) {
              print('Error updating location: $e');
            }
          } else {
            timer.cancel();
          }
        },
      );
    }
  }

  void _stopLocationUpdates() {
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = null;
  }

  LatLng _getInitialCenter() {
    if (_savedMapCenter != null) {
      return _savedMapCenter!;
    }
    if (_currentPosition != null) {
      return LatLng(_currentPosition!.latitude, _currentPosition!.longitude);
    }
    return const LatLng(0, 0);
  }

  double _getInitialZoom() {
    if (_savedMapZoom != null) {
      return _savedMapZoom!;
    }
    if (_currentPosition != null) {
      return 15.0;
    }
    return 3.0;
  }

  Future<void> _saveMapViewState(LatLng center, double zoom) async {
    await AuthService.saveMapPosition(center.latitude, center.longitude, zoom);
    _savedMapCenter = center;
    _savedMapZoom = zoom;
  }

  void _handleMapPositionChanged(dynamic position, bool hasGesture) {
    if (!hasGesture) return;
    final center = position.center;
    final zoom = position.zoom;
    if (center != null && zoom != null) {
      _saveMapViewState(center, zoom);
    }
  }

  Future<void> _showShareDialog() async {
    final nicknameController = TextEditingController(text: _nickname ?? '');
    bool shareLocation = _shareLocation;

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF142328),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: SafeArea(
                  child: Builder(
                    builder: (dialogContext) {
                      final mediaQuery = MediaQuery.of(dialogContext);
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: mediaQuery.viewInsets.bottom,
                        ),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24.0),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: 420,
                              minWidth: 300,
                              maxHeight: mediaQuery.size.height * 0.85,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 8),
                                // Header with icon
                                Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF06D572).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.share_location,
                            color: Color(0xFF06D572),
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Share Your Location',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Set up your sharing preferences',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[400],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    // Nickname field
                    const Text(
                      'Your Nickname',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nicknameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Enter your nickname',
                        hintStyle: TextStyle(color: Colors.grey[400]),
                        prefixIcon: Icon(Icons.person_outline, color: Colors.grey[400]),
                        filled: true,
                        fillColor: Colors.transparent,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey[700]!),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey[700]!),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF06D572),
                            width: 2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Share Location toggle section
                    const Text(
                      'Location Sharing',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () {
                        setDialogState(() {
                          shareLocation = !shareLocation;
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: shareLocation 
                              ? const Color(0xFF06D572).withOpacity(0.2)
                              : Colors.grey[800]!.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: shareLocation 
                                ? const Color(0xFF06D572) 
                                : Colors.grey[500]!,
                            width: 2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: shareLocation 
                                    ? const Color(0xFF06D572)
                                    : Colors.grey[400],
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Share Location',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    shareLocation 
                                        ? 'Others can see your location' 
                                        : 'Your location is private',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[400],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: shareLocation,
                              onChanged: (value) {
                                setDialogState(() {
                                  shareLocation = value;
                                });
                              },
                              activeColor: const Color(0xFF06D572),
                              inactiveThumbColor: Colors.grey[400],
                              inactiveTrackColor: Colors.grey[600],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                                // Action buttons
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () {
                                          Navigator.of(context).pop();
                                        },
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(vertical: 16),
                                          side: BorderSide(color: Colors.grey[600]!),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                        ),
                                        child: const Text(
                                          'Cancel',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () async {
                                          final nickname = nicknameController.text.trim();
                                          if (nickname.isEmpty) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(
                                                content: Text('Please enter a nickname'),
                                                backgroundColor: Colors.red,
                                                behavior: SnackBarBehavior.floating,
                                              ),
                                            );
                                            return;
                                          }

                                          // Save nickname and share location state
                                          await AuthService.saveNickname(nickname);
                                          await AuthService.saveShareLocation(shareLocation);

                                          // Handle Firebase location saving/deletion
                                          if (shareLocation && _currentPosition != null) {
                                            await FirebaseService.saveLocation(
                                              latitude: _currentPosition!.latitude,
                                              longitude: _currentPosition!.longitude,
                                              nickname: nickname,
                                            );
                                            _startLocationUpdates();
                                          } else {
                                            await _deleteLocationFromFirebase();
                                            _stopLocationUpdates();
                                          }

                                          setState(() {
                                            _nickname = nickname;
                                            _shareLocation = shareLocation;
                                          });

                                          if (mounted) {
                                            Navigator.of(context).pop();
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.check_circle,
                                                      color: Colors.white,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        shareLocation
                                                            ? 'Location sharing enabled'
                                                            : 'Location sharing disabled',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                backgroundColor: const Color(0xFF06D572),
                                                behavior: SnackBarBehavior.floating,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF06D572),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 16),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          elevation: 0,
                                        ),
                                        child: const Text(
                                          'Save',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Location Share'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _refreshLocation,
            tooltip: 'Refresh Location',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF06D572)),
              ),
            )
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.location_off,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage == 'location_services_disabled'
                              ? 'Location services are disabled.\nPlease enable them in your device settings.'
                              : _errorMessage == 'location_permission_permanently_denied'
                                  ? 'Location permission is permanently denied.\nPlease enable it in app settings.'
                                  : _errorMessage == 'location_permission_denied'
                                      ? 'Location permission is required to show your current location.'
                                      : _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Color(0xFF142328),
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (_errorMessage == 'location_services_disabled')
                          ElevatedButton.icon(
                            onPressed: _openLocationSettings,
                            icon: const Icon(Icons.settings),
                            label: const Text('Open Location Settings'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF06D572),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                            ),
                          )
                        else if (_errorMessage == 'location_permission_permanently_denied')
                          ElevatedButton.icon(
                            onPressed: _openAppSettings,
                            icon: const Icon(Icons.settings),
                            label: const Text('Open App Settings'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF06D572),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                            ),
                          )
                        else
                          ElevatedButton(
                            onPressed: _refreshLocation,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF06D572),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                            ),
                            child: const Text('Try Again'),
                          ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _refreshLocation,
                          child: const Text(
                            'Refresh',
                            style: TextStyle(color: Color(0xFF06D572)),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : (_currentPosition != null || _savedMapCenter != null)
                  ? Stack(
                      children: [
                        FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: _getInitialCenter(),
                            initialZoom: _getInitialZoom(),
                            minZoom: 3.0,
                            maxZoom: 18.0,
                            onPositionChanged: _handleMapPositionChanged,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.example.mobile',
                              maxZoom: 19,
                            ),
                            MarkerLayer(
                              markers: _buildAllMarkers(),
                            ),
                          ],
                        ),
                        // Share button positioned on the map
                        Positioned(
                          top: 16,
                          right: 16,
                          child: FloatingActionButton(
                            onPressed: _showShareDialog,
                            backgroundColor: const Color(0xFF06D572),
                            mini: true,
                            child: const Icon(Icons.share),
                          ),
                        ),
                      ],
                    )
                  : const Center(
                      child: Text('Unable to get location'),
                    ),
      floatingActionButton: (_currentPosition != null || _savedMapCenter != null)
          ? FloatingActionButton(
              onPressed: _centerOnLocation,
              backgroundColor: const Color(0xFF06D572),
              child: const Icon(Icons.my_location),
            )
          : null,
    );
  }

  void _startListeningToLocations() {
    _locationsSubscription = FirebaseService.getSharedLocations().listen(
      (QuerySnapshot snapshot) {
        if (mounted) {
          final List<Map<String, dynamic>> locations = [];
          final currentUserId = _nickname?.toLowerCase().replaceAll(' ', '_');
          
          final now = DateTime.now();
          for (var doc in snapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final userId = doc.id;

            final latitude = data['latitude'];
            final longitude = data['longitude'];
            if (latitude == null || longitude == null) continue;

            DateTime? updatedTime;
            final timestampField = data['timestamp'];
            if (timestampField is Timestamp) {
              updatedTime = timestampField.toDate();
            } else if (timestampField is DateTime) {
              updatedTime = timestampField;
            } else if (timestampField is String) {
              updatedTime = DateTime.tryParse(timestampField);
            }

            if (updatedTime == null ||
                now.difference(updatedTime) > const Duration(minutes: 5)) {
              continue;
            }

            // Skip current user's location (we show it separately)
            if (userId != currentUserId) {
              locations.add({
                'nickname': data['nickname'] ?? 'Unknown',
                'latitude': (latitude as num).toDouble(),
                'longitude': (longitude as num).toDouble(),
                'userId': userId,
                'updatedAt': updatedTime,
              });
            }
          }
          
          setState(() {
            _otherUsersLocations = locations;
          });
        }
      },
      onError: (error) {
        print('Error listening to locations: $error');
      },
    );
  }

  List<Marker> _buildAllMarkers() {
    List<Marker> markers = [];
    
    // Add current user's location marker (green)
    if (_currentPosition != null) {
      markers.add(
        Marker(
          point: LatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          width: 50,
          height: 50,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF06D572),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: 3,
              ),
            ),
            child: const Icon(
              Icons.location_on,
              color: Colors.white,
              size: 30,
            ),
          ),
        ),
      );
    }
    
    // Add other users' location markers (blue with nickname)
    for (var location in _otherUsersLocations) {
      markers.add(
        Marker(
          point: LatLng(
            (location['latitude'] as num).toDouble(),
            (location['longitude'] as num).toDouble(),
          ),
          width: 70,
          height: 80,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  location['nickname'] as String,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.person,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    return markers;
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    _locationsSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }
}
