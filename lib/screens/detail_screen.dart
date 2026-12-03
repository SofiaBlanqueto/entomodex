import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../core/constants.dart';
import '../models/sighting.dart';
import '../providers/auth_provider.dart';
import '../providers/sightings_provider.dart';
import '../widgets/insect_image.dart';
import 'assistant_screen.dart';
import 'form_screen.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class DetailScreen extends ConsumerWidget {
  final Sighting sighting;
  const DetailScreen({super.key, required this.sighting});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // Versión más reciente del registro: se actualiza al editar.
    var current = sighting;
    final list = ref.watch(sightingsProvider).value;
    if (list != null) {
      for (final s in list) {
        if (s.id == sighting.id) {
          current = s;
          break;
        }
      }
    }

    final uid = ref.watch(currentUserProvider)?.uid;
    final isOwner = uid != null && current.userId == uid;
    final date = DateFormat("d 'de' MMMM, y", 'es').format(current.createdAt);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => AssistantScreen(sighting: current)),
        ),
        icon: const Icon(Icons.smart_toy_outlined),
        label: const Text('Preguntar al asistente'),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            backgroundColor: theme.colorScheme.surface,
            actions: [
              if (isOwner)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: IconButton.filledTonal(
                    tooltip: 'Editar',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FormScreen(sighting: current),
                      ),
                    ),
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'sighting-${current.id}',
                child: InsectImage(
                  imageUrl: current.imageUrl,
                  orderType: current.orderType,
                  emojiSize: 110,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    current.commonName,
                    style: GoogleFonts.fraunces(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    current.scientificName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontStyle: FontStyle.italic,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        avatar: Text(kOrderEmoji[current.orderType] ?? '🐛'),
                        label: Text(current.orderType),
                      ),
                      Chip(
                        avatar: Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: current.danger.color,
                        ),
                        label: Text('Peligrosidad: ${current.danger.label}'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _Section(
                    icon: Icons.forest_outlined,
                    title: 'Hábitat',
                    body: current.habitat,
                  ),
                  _Section(
                    icon: Icons.event_outlined,
                    title: 'Fecha de avistamiento',
                    body: date,
                  ),
                  _Section(
                    icon: Icons.notes_outlined,
                    title: 'Notas',
                    body: current.notes,
                  ),
                  _Section(
                    icon: Icons.person_outline,
                    title: 'Registrado por',
                    body: current.authorName ?? 'Catálogo de ejemplo',
                  ),
                  if (current.hasLocation) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.place_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Ubicación del avistamiento',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        height: 190,
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(
                              current.latitude!,
                              current.longitude!,
                            ),
                            initialZoom: 15,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.entomodex.app',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: LatLng(
                                    current.latitude!,
                                    current.longitude!,
                                  ),
                                  width: 40,
                                  height: 40,
                                  child: Icon(
                                    Icons.location_pin,
                                    size: 40,
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${current.latitude!.toStringAsFixed(5)}, ${current.longitude!.toStringAsFixed(5)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  const SizedBox(height: 72), // espacio para el botón flotante
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _Section({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body.isEmpty ? '—' : body,
                  style: theme.textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
