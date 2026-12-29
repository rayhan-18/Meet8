import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationService {
  LocationService._();

  static Future<LocationProblem?> check() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationProblem.gpsOff;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) return LocationProblem.denied;
    if (permission == LocationPermission.deniedForever) {
      return LocationProblem.deniedForever;
    }
    return null;
  }

  static Stream<Position> positions({required bool background}) {
    final LocationSettings settings;
    if (defaultTargetPlatform == TargetPlatform.android) {
      settings = AndroidSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 5,
        intervalDuration: const Duration(seconds: 2),
        foregroundNotificationConfig: background
            ? const ForegroundNotificationConfig(
                notificationTitle: 'Sedang lari',
                notificationText:
                    'Jarak dan waktu tetap dihitung saat layar mati',
                notificationChannelName: 'Pelacak lari',
                enableWakeLock: true,
                setOngoing: true,
              )
            : null,
      );
    } else {
      settings = const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 5,
      );
    }
    return Geolocator.getPositionStream(locationSettings: settings);
  }

  static Future<Position?> lastKnown() async {
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (_) {
      return null;
    }
  }

  static Future<bool> openLocationSettings() =>
      Geolocator.openLocationSettings();
  static Future<bool> openAppSettings() => Geolocator.openAppSettings();

  static Future<String?> streetName(double lat, double lng) async {
    try {
      final list = await Geocoding(locale: const Locale('id', 'ID'))
          .placemarkFromCoordinates(lat, lng);
      if (list.isEmpty) return null;
      final p = list.first;
      final name = [p.thoroughfare, p.street, p.subLocality, p.locality]
          .firstWhere(
            (s) => s != null && s.trim().isNotEmpty && !s.contains('+'),
            orElse: () => null,
          );
      return name?.trim();
    } catch (e) {
      debugPrint('[GPS] Gagal mencari nama jalan: $e');
      return null;
    }
  }
}

enum LocationProblem {
  gpsOff(
    'GPS (Lokasi) di HP masih mati. Nyalakan dulu.',
    'Buka pengaturan Lokasi',
  ),
  denied(
    'Aplikasi butuh izin lokasi untuk menghitung jarak lari.',
    'Izinkan lokasi',
  ),
  deniedForever(
    'Izin lokasi ditolak permanen. Aktifkan di pengaturan aplikasi → Izin → Lokasi.',
    'Buka pengaturan aplikasi',
  );

  const LocationProblem(this.message, this.action);
  final String message;
  final String action;
}
