import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

class LocationService {
  Future<bool> requestPermission() async {
    var status = await Permission.location.status;
    if (status.isDenied) {
      status = await Permission.location.request();
    }
    return status.isGranted;
  }

  Future<Position?> getCurrentPosition() async {
    final hasPermission = await requestPermission();
    if (!hasPermission) return null;

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
    } catch (_) {
      // Fallback to last known
      return await Geolocator.getLastKnownPosition();
    }
  }

  /// Returns distance in meters between two coordinates.
  double distanceBetween(
    double lat1, double lon1,
    double lat2, double lon2,
  ) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }

  /// Returns true if current position is within [radiusMeters] of office.
  Future<bool> isInsideGeofence({
    required double officeLat,
    required double officeLon,
    required double radiusMeters,
  }) async {
    final position = await getCurrentPosition();
    if (position == null) return false;

    // Detect mock location on Android
    if (position.isMocked) return false;

    final distance = distanceBetween(
      position.latitude, position.longitude,
      officeLat, officeLon,
    );
    return distance <= radiusMeters;
  }

  Stream<Position> getPositionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: 50, // Update every 50 meters
      ),
    );
  }
}
