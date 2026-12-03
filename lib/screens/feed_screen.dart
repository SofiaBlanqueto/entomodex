import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/sighting.dart';
import '../providers/filters_provider.dart';
import '../providers/sightings_provider.dart';
import '../widgets/order_chips.dart';
import '../widgets/sighting_card.dart';
import 'detail_screen.dart';
import 'form_screen.dart';
import 'assistant_screen.dart';
import 'map_screen.dart';
import '../widgets/user_menu.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // ───────────── Búsqueda ─────────────

  /// Espera 300 ms sin escribir antes de filtrar.
  void _onSearchChanged(String value) {
    setState(() {}); // para mostrar/ocultar el botón de limpiar
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      ref.read(searchQueryProvider.notifier).set(value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    ref.read(searchQueryProvider.notifier).set('');
    setState(() {});
  }

  void _clearFilters() {
    _clearSearch();
    ref.read(selectedOrderProvider.notifier).set(null);
  }

  // ───────────── Pull to refresh ─────────────

  Future<void> _refresh() async {
    try {
      final result = ref.refresh(sightingsProvider.future);
      await result;
    } catch (_) {
      // El error se muestra en pantalla mediante el estado del provider.
    }
  }

  // ───────────── Eliminar ─────────────

  Future<void> _confirmDelete(Sighting sighting) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar avistamiento?'),
        content: Text(
          'Se eliminará "${sighting.commonName}" de forma permanente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(sightingsProvider.notifier).remove(sighting);
      if (!mounted) return;
      _showMessage('Avistamiento eliminado');
    } catch (e) {
      debugPrint('Error al eliminar: $e');
      if (!mounted) return;
      _showMessage('No se pudo eliminar. Intenta de nuevo.');
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ───────────── UI ─────────────

  @override
  Widget build(BuildContext context) {
    final sightings = ref.watch(filteredSightingsProvider);
    final selectedOrder = ref.watch(selectedOrderProvider);
    final query = ref.watch(searchQueryProvider);
    final hasFilters = selectedOrder != null || query.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('EntomoDex'),

        actions: [
          IconButton(
            tooltip: 'Mapa de avistamientos',
            icon: const Icon(Icons.map_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MapScreen()),
            ),
          ),
          const UserMenu(),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Buscar por nombre común o científico',
              leading: const Icon(Icons.search),
              trailing: [
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Limpiar búsqueda',
                    onPressed: _clearSearch,
                  ),
              ],
              elevation: const WidgetStatePropertyAll(0),
              backgroundColor: const WidgetStatePropertyAll(Colors.white),
              onChanged: _onSearchChanged,
            ),
          ),
          OrderChips(
            selected: selectedOrder,
            onChanged: (order) =>
                ref.read(selectedOrderProvider.notifier).set(order),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: sightings.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _ErrorState(
                message: 'No se pudieron cargar los avistamientos',
                onRetry: () => ref.invalidate(sightingsProvider),
              ),
              data: (items) => RefreshIndicator(
                onRefresh: _refresh,
                child: items.isEmpty
                    ? _EmptyState(
                        hasFilters: hasFilters,
                        onClear: _clearFilters,
                      )
                    : GridView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              childAspectRatio: 0.78,
                            ),
                        itemCount: items.length,
                        itemBuilder: (_, i) => SightingCard(
                          sighting: items[i],
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DetailScreen(sighting: items[i]),
                            ),
                          ),
                          onLongPress: () => _confirmDelete(items[i]),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            heroTag: 'assistant_fab',
            tooltip: 'Asistente',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AssistantScreen()),
            ),
            child: const Icon(Icons.smart_toy_outlined),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'new_sighting_fab',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FormScreen()),
            ),
            icon: const Icon(Icons.add_a_photo_outlined),
            label: const Text('Nuevo avistamiento'),
          ),
        ],
      ),
    );
  }
}

/// Es desplazable para que el pull-to-refresh también funcione sin resultados.
class _EmptyState extends StatelessWidget {
  final bool hasFilters;
  final VoidCallback onClear;

  const _EmptyState({required this.hasFilters, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.bug_report_outlined,
                  size: 64,
                  color: Colors.black38,
                ),
                const SizedBox(height: 12),
                Text(
                  hasFilters
                      ? 'No hay avistamientos con estos filtros'
                      : 'Aún no hay avistamientos. ¡Registra el primero!',
                  textAlign: TextAlign.center,
                ),
                if (hasFilters) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: onClear,
                    icon: const Icon(Icons.filter_alt_off_outlined),
                    label: const Text('Limpiar filtros'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 64, color: Colors.black38),
          const SizedBox(height: 12),
          Text(message),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}
