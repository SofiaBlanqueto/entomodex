import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Centro por defecto cuando no hay GPS ni coordenadas previas (Mérida, Yucatán).
const LatLng kDefaultMapCenter = LatLng(20.9674, -89.5926);

class LocationResult {
  final LatLng? position;
  final String? error;

  const LocationResult({this.position, this.error});
  bool get ok => position != null;
}

class LocationService {
  /// Solicita permiso si hace falta y devuelve la posición actual o un mensaje claro.
  Future<LocationResult> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return const LocationResult(
        error: 'El GPS o servicio de ubicación está apagado.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return const LocationResult(error: 'Permiso de ubicación denegado.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return const LocationResult(
        error: 'Permiso de ubicación bloqueado permanentemente. Habilítalo en los ajustes.',
      );
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return LocationResult(position: LatLng(pos.latitude, pos.longitude));
    } catch (_) {
      return const LocationResult(
        error: 'No se pudo obtener tu ubicación. Intenta de nuevo.',
      );
    }
  }
}
