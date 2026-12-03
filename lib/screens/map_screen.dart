import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../core/constants.dart';
import '../models/sighting.dart';
import '../providers/sightings_provider.dart';
import '../services/location_service.dart';
import 'detail_screen.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _mapController = MapController();
  final _locationService = LocationService();

  LatLng? _myPosition;
  Sighting? _selected;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentLocation(moveCamera: false);
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentLocation({bool moveCamera = true}) async {
    setState(() => _locating = true);
    final res = await _locationService.getCurrentLocation();
    if (!mounted) return;
    setState(() => _locating = false);

    if (!res.ok) {
      if (moveCamera) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(res.error ?? 'No se pudo obtener ubicación'),
            ),
          );
      }
      return;
    }

    setState(() => _myPosition = res.position);
    if (moveCamera && res.position != null) {
      _mapController.move(res.position!, 14);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sightingsAsync = ref.watch(sightingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mapa de avistamientos')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Mi ubicación',
        onPressed: _locating
            ? null
            : () => _loadCurrentLocation(moveCamera: true),
        child: _locating
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.my_location),
      ),
      body: sightingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(
          child: Text('No se pudieron cargar los avistamientos'),
        ),
        data: (all) {
          final located = all.where((s) => s.hasLocation).toList();
          final initialCenter = located.isNotEmpty
              ? LatLng(located.first.latitude!, located.first.longitude!)
              : (_myPosition ?? kDefaultMapCenter);

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: initialCenter,
                  initialZoom: 12,
                  onTap: (_, __) => setState(() => _selected = null),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.entomodex.app',
                  ),
                  MarkerLayer(
                    markers: [
                      if (_myPosition != null)
                        Marker(
                          point: _myPosition!,
                          width: 36,
                          height: 36,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: const [
                                BoxShadow(blurRadius: 6, color: Colors.black26),
                              ],
                            ),
                            child: const Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ...located.map(
                        (s) => Marker(
                          point: LatLng(s.latitude!, s.longitude!),
                          width: 44,
                          height: 44,
                          child: GestureDetector(
                            onTap: () => setState(() => _selected = s),
                            child: Container(
                              decoration: BoxDecoration(
                                color: _selected?.id == s.id
                                    ? theme.colorScheme.primary
                                    : Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: s.danger.color,
                                  width: 3,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    blurRadius: 6,
                                    color: Colors.black26,
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                kOrderEmoji[s.orderType] ?? '🐛',
                                style: const TextStyle(fontSize: 20),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (located.isEmpty)
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'Aún no hay avistamientos con ubicación registrada.',
                        style: theme.textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              if (_selected != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 84,
                  child: Card(
                    elevation: 4,
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(kOrderEmoji[_selected!.orderType] ?? '🐛'),
                      ),
                      title: Text(
                        _selected!.commonName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        _selected!.scientificName.isEmpty
                            ? _selected!.orderType
                            : _selected!.scientificName,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DetailScreen(sighting: _selected!),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
