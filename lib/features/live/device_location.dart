import 'package:geolocator/geolocator.dart';

/// A captured location (GPS or map pick).
typedef GeoPoint = ({double latitude, double longitude});

/// Friendly error for the form's SnackBar.
class LocationUnavailable implements Exception {
  const LocationUnavailable(this.message);
  final String message;
  @override
  String toString() => message;
}

/// "Use GPS": asks for permission when needed and returns the device position.
/// Throws [LocationUnavailable] with a message the student can act on.
Future<GeoPoint> currentDeviceLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const LocationUnavailable(
        'Location services are turned off. Turn them on, or choose on the map.');
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw const LocationUnavailable(
        'Location permission was denied. You can still choose on the map.');
  }
  if (permission == LocationPermission.deniedForever) {
    throw const LocationUnavailable(
        'Location permission is blocked. Enable it in Settings, or choose on the map.');
  }
  try {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return (latitude: position.latitude, longitude: position.longitude);
  } catch (_) {
    throw const LocationUnavailable(
        'Could not get your location. Try again outdoors, or choose on the map.');
  }
}
