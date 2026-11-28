import 'dart:convert';
import 'dart:math' as math;

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/sport_item.dart';
import '../models/venue.dart';

class NearbyVenuesResult {
  const NearbyVenuesResult({
    required this.locationLabel,
    required this.venues,
  });

  final String locationLabel;
  final List<Venue> venues;
}

/// Handles GPS acquisition, reverse geocoding, and Google Places (New) 5 km venue search.
class LocationPlacesService {
  LocationPlacesService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;
  static final Uri _placesSearchUri =
      Uri.parse('https://places.googleapis.com/v1/places:searchText');

  Future<NearbyVenuesResult> findNearbyVenues(SportItem sport) async {
    final position = await _determinePosition();
    final locationLabel =
        await _getAddressFromCoordinates(position.latitude, position.longitude);
    final venues = await _searchNearbySportsVenues(
      sport: sport,
      userLat: position.latitude,
      userLng: position.longitude,
    );
    return NearbyVenuesResult(locationLabel: locationLabel, venues: venues);
  }

  Future<Position> _determinePosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationException(
        'Unable to detect GPS location. Please ensure Location Services (GPS) are enabled.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const LocationException(
          'Location permission is required to find nearby venues.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Location permission denied permanently. Please enable it in App Settings.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  Future<String> _getAddressFromCoordinates(double lat, double lng) async {
    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final parts = <String>[
          if ((place.street ?? '').trim().isNotEmpty) place.street!.trim(),
          if ((place.subLocality ?? '').trim().isNotEmpty)
            place.subLocality!.trim(),
          if ((place.locality ?? '').trim().isNotEmpty) place.locality!.trim(),
          if ((place.administrativeArea ?? '').trim().isNotEmpty)
            place.administrativeArea!.trim(),
        ];
        if (parts.isNotEmpty) {
          return parts.toSet().join(', ');
        }
      }
    } catch (_) {
      // Fall back to formatted coordinates matching legacy Geocoder fallback.
    }
    return 'Lat: ${lat.toStringAsFixed(4)}, Lng: ${lng.toStringAsFixed(4)}';
  }

  Future<List<Venue>> _searchNearbySportsVenues({
    required SportItem sport,
    required double userLat,
    required double userLng,
  }) async {
    final apiKey = AppConfig.googleMapsKey;
    if (apiKey.isEmpty) {
      throw const LocationException(
        'Google Maps / Places API key is not configured.',
      );
    }

    final searchQuery = '${sport.cleanName} court';

    // 5 km bounding box matching HomeFragment.kt
    final latOffset = 5.0 / 111.0;
    final cosLat = math.cos(userLat * math.pi / 180.0).abs();
    final lngOffset = 5.0 / (111.0 * (cosLat < 0.01 ? 0.01 : cosLat));

    final body = jsonEncode({
      'textQuery': searchQuery,
      'maxResultCount': 10,
      'locationRestriction': {
        'rectangle': {
          'low': {
            'latitude': userLat - latOffset,
            'longitude': userLng - lngOffset,
          },
          'high': {
            'latitude': userLat + latOffset,
            'longitude': userLng + lngOffset,
          },
        },
      },
    });

    final http.Response response;
    try {
      response = await _client.post(
        _placesSearchUri,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': apiKey,
          'X-Goog-FieldMask':
              'places.displayName,places.websiteUri,places.location',
        },
        body: body,
      );
    } catch (_) {
      throw const LocationException(
        '📶 Network Error: Unable to connect to Google Places. Please check your internet / Wi-Fi connection.',
      );
    }

    if (response.statusCode == 403) {
      throw const LocationException(
        "Places API permission error. Please enable 'Places API (New)' in Google Cloud Console.",
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw LocationException(
        'Failed to search nearby venues (HTTP ${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final places = (decoded['places'] as List<dynamic>?) ?? [];

    final venues = <Venue>[];
    for (final raw in places) {
      final place = raw as Map<String, dynamic>;
      final displayName = place['displayName'] as Map<String, dynamic>?;
      final name = displayName?['text']?.toString().trim();
      final loc = place['location'] as Map<String, dynamic>?;
      final placeLat = (loc?['latitude'] as num?)?.toDouble();
      final placeLng = (loc?['longitude'] as num?)?.toDouble();
      if (name == null || name.isEmpty || placeLat == null || placeLng == null) {
        continue;
      }

      final distanceMeters = Geolocator.distanceBetween(
        userLat,
        userLng,
        placeLat,
        placeLng,
      );
      final distanceKm = distanceMeters / 1000.0;
      if (distanceKm <= 5.0) {
        final website = place['websiteUri']?.toString().trim();
        final url = (website != null && website.isNotEmpty)
            ? website
            : 'https://www.google.com/search?q=${Uri.encodeComponent(name)}';
        venues.add(Venue(name: name, url: url, distanceKm: distanceKm));
      }
    }

    venues.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return venues;
  }
}

class LocationException implements Exception {
  const LocationException(this.message);
  final String message;

  @override
  String toString() => message;
}
