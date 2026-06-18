import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:yandex_mapkit/yandex_mapkit.dart' as yandex;

import 'models/location_data.dart';

enum MapProvider { google, yandex }

class MapLocationPickerScreen extends StatefulWidget {
  final MapProvider provider;
  final String? googleMapsApiKey;
  final String? yandexMapsApiKey;
  final ValueChanged<LocationData>? onLocationPicked;
  final Locale? locale;
  final google.CameraPosition? initialGoogleCameraPosition;
  final yandex.CameraPosition? initialYandexCameraPosition;

  const MapLocationPickerScreen({
    super.key,
    required this.provider,
    this.googleMapsApiKey,
    this.yandexMapsApiKey,
    this.onLocationPicked,
    this.locale,
    this.initialGoogleCameraPosition,
    this.initialYandexCameraPosition,
  });

  @override
  State<MapLocationPickerScreen> createState() =>
      _MapLocationPickerScreenState();
}

class _MapLocationPickerScreenState extends State<MapLocationPickerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _jumpAnimation;

  google.GoogleMapController? _googleController;
  yandex.YandexMapController? _yandexController;

  LocationData? _selectedLocation;
  String? _currentAddress;
  bool _isLoading = false;

  // Track current camera center for Google Maps
  double _googleCenterLat = 41.2995;
  double _googleCenterLng = 69.2401;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _jumpAnimation = Tween<double>(begin: 0, end: -12).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.provider == MapProvider.yandex) {
        _moveYandexCameraToInitial();
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _moveYandexCameraToInitial() async {
    if (_yandexController == null) return;
    final pos = widget.initialYandexCameraPosition ??
        const yandex.CameraPosition(
          target: yandex.Point(latitude: 41.2995, longitude: 69.2401),
          zoom: 12,
        );
    await _yandexController!.moveCamera(
      yandex.CameraUpdate.newCameraPosition(pos),
      animation: const yandex.MapAnimation(duration: 0),
    );
  }

  Future<void> _getAddressFromLatLng(double lat, double lng) async {
    setState(() => _isLoading = true);
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        _currentAddress = [
          p.street,
          p.locality,
          p.country,
        ].where((e) => e != null && e.isNotEmpty).join(', ');
        if (_currentAddress!.isEmpty) {
          _currentAddress = p.name;
        }
        _selectedLocation = LocationData(
          latitude: lat,
          longitude: lng,
          address: _currentAddress,
          city: p.locality,
          country: p.country,
        );
      }
    } catch (_) {
      _currentAddress = '$lat, $lng';
      _selectedLocation = LocationData(
        latitude: lat,
        longitude: lng,
        address: '$lat, $lng',
      );
    }
    if (mounted) setState(() => _isLoading = false);
  }

  void _onGoogleCameraMove(google.CameraPosition position) {
    _googleCenterLat = position.target.latitude;
    _googleCenterLng = position.target.longitude;
    _animController.forward();
  }

  void _onGoogleCameraIdle() {
    _animController.reverse();
    _getAddressFromLatLng(_googleCenterLat, _googleCenterLng);
  }

  void _onYandexCameraChanged(
    yandex.CameraPosition position,
    yandex.CameraUpdateReason reason,
    bool finished,
  ) {
    if (!finished) {
      _animController.forward();
      return;
    }
    _animController.reverse();
    _getAddressFromLatLng(position.target.latitude, position.target.longitude);
  }

  void _moveToUserLocation() async {
    if (widget.provider == MapProvider.google) {
      if (_googleController != null) {
        // Geolocator package would be needed for full GPS-based location
      }
    } else {
      await _yandexController?.toggleUserLayer(visible: true);
      final userPos = await _yandexController?.getUserCameraPosition();
      if (userPos != null) {
        await _yandexController?.moveCamera(
          yandex.CameraUpdate.newCameraPosition(userPos),
          animation: const yandex.MapAnimation(duration: 1),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick Location'),
        actions: [
          if (_selectedLocation != null)
            TextButton(
              onPressed: () =>
                  widget.onLocationPicked?.call(_selectedLocation!),
              child: const Text('Confirm'),
            ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: _buildMap(isDark),
          ),

          // Center Marker with bounce animation
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _jumpAnimation,
              builder: (_, _) {
                return Center(
                  child: Transform.translate(
                    offset: Offset(0, _jumpAnimation.value),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 48,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // My Location Button
          Positioned(
            right: 16,
            bottom: 180,
            child: FloatingActionButton.small(
              onPressed: _moveToUserLocation,
              child: const Icon(Icons.my_location),
            ),
          ),

          // Bottom Panel
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomPanel(),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(bool isDark) {
    switch (widget.provider) {
      case MapProvider.google:
        return _buildGoogleMap();
      case MapProvider.yandex:
        return _buildYandexMap(isDark);
    }
  }

  Widget _buildGoogleMap() {
    return google.GoogleMap(
      initialCameraPosition: widget.initialGoogleCameraPosition ??
          const google.CameraPosition(
            target: google.LatLng(41.2995, 69.2401),
            zoom: 12,
          ),
      mapType: google.MapType.normal,
      onMapCreated: (controller) {
        _googleController = controller;
      },
      onCameraMoveStarted: () {
        _animController.forward();
      },
      onCameraMove: _onGoogleCameraMove,
      onCameraIdle: _onGoogleCameraIdle,
      myLocationEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      compassEnabled: true,
    );
  }

  Widget _buildYandexMap(bool isDark) {
    return yandex.YandexMap(
      mapType: yandex.MapType.vector,
      nightModeEnabled: isDark,
      fastTapEnabled: false,
      rotateGesturesEnabled: true,
      onCameraPositionChanged: _onYandexCameraChanged,
      onMapCreated: (controller) async {
        _yandexController = controller;
        _moveYandexCameraToInitial();
      },
    );
  }

  Widget _buildBottomPanel() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isLoading)
              const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else ...[
              Text(
                _currentAddress ?? 'Move the map to select a location',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _selectedLocation != null
                      ? () =>
                          widget.onLocationPicked?.call(_selectedLocation!)
                      : null,
                  icon: const Icon(Icons.check),
                  label: const Text('Confirm Location'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
