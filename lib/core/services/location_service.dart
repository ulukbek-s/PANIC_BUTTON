import 'package:geolocator/geolocator.dart';

/// Handles permission and current position. Location used only when SOS triggered.
class LocationService {
  /// Result of getting location: either success with [Position] or a [LocationFailure] reason.
  Future<LocationResult> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationResult.failure(LocationFailure.serviceDisabled);
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return LocationResult.failure(LocationFailure.permissionDeniedForever);
    }
    if (permission == LocationPermission.denied) {
      return LocationResult.failure(LocationFailure.permissionDenied);
    }

    try {
      final position = await Geolocator.getCurrentPosition();
      return LocationResult.success(position);
    } catch (_) {
      return LocationResult.failure(LocationFailure.permissionDenied);
    }
  }

  /// Returns true if location permission is granted (whileInUse or always).
  Future<bool> hasLocationPermission() async {
    final p = await Geolocator.checkPermission();
    return p == LocationPermission.whileInUse || p == LocationPermission.always;
  }

  /// Ask for location permission if not yet decided. Call on first app launch so the system dialog appears early.
  /// If status is [LocationPermission.denied], shows the system "Allow location?" dialog once.
  Future<void> requestPermissionIfNeeded() async {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }
  }

  /// Open system location settings (e.g. to turn on GPS).
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  /// Open app settings (e.g. to grant permission after "denied forever").
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  /// Build Google Maps link for given coordinates.
  static String mapsLink(double lat, double lng) {
    return 'https://maps.google.com/?q=$lat,$lng';
  }
}

/// Result of a location request.
sealed class LocationResult {
  const LocationResult();
  factory LocationResult.success(Position position) = LocationSuccess;
  factory LocationResult.failure(LocationFailure reason) = LocationFailureResult;
}

class LocationSuccess extends LocationResult {
  final Position position;
  const LocationSuccess(this.position);
}

class LocationFailureResult extends LocationResult {
  final LocationFailure reason;
  const LocationFailureResult(this.reason);
}

enum LocationFailure {
  /// Location services (GPS) are disabled in system settings.
  serviceDisabled,
  /// User denied permission (can ask again).
  permissionDenied,
  /// User denied forever; must open app settings to grant.
  permissionDeniedForever,
  /// Request took too long (e.g. no GPS on emulator).
  timedOut,
}
