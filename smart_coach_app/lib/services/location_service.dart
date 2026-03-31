// // TODO Implement this library.
// import 'package:geolocator/geolocator.dart';
// import 'package:permission_handler/permission_handler.dart';

// class LocationService {
//   static Future<bool> requestLocationPermission() async {
//     final status = await Permission.location.request();
//     return status == PermissionStatus.granted;
//   }

//   static Future<Position?> getCurrentLocation() async {
//     try {
//       bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
//       if (!serviceEnabled) throw Exception('Location services are disabled.');

//       LocationPermission permission = await Geolocator.checkPermission();
//       if (permission == LocationPermission.denied) {
//         permission = await Geolocator.requestPermission();
//         if (permission == LocationPermission.denied) {
//           throw Exception('Location permissions are denied');
//         }
//       }
//       if (permission == LocationPermission.deniedForever) {
//         throw Exception('Location permissions are permanently denied');
//       }

//       Position position = await Geolocator.getCurrentPosition(
//         desiredAccuracy: LocationAccuracy.high,
//         timeLimit: const Duration(seconds: 10),
//       );
//       return position;
//     } catch (e) {
//       print("⚠️ Error getting location: $e");
//       return null;
//     }
//   }

//   static Future<Position?> getLocationWithPermission() async {
//     final hasPermission = await requestLocationPermission();
//     if (!hasPermission) return null;
//     return await getCurrentLocation();
//   }
// }
