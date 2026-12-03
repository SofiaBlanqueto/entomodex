import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/sighting.dart';
import '../services/supabase_service.dart';
import 'auth_provider.dart';

final supabaseServiceProvider = Provider<SupabaseService>(
  (ref) => SupabaseService(Supabase.instance.client),
);

/// Lista completa de avistamientos con estados loading / error / data.
class SightingsNotifier extends AsyncNotifier<List<Sighting>> {
  @override
  Future<List<Sighting>> build() {
    return ref.read(supabaseServiceProvider).fetchSightings();
  }

  /// Solo el autor puede editar o borrar (control a nivel de app).
  void _assertOwner(Sighting sighting) {
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null || sighting.userId != uid) {
      throw Exception('Solo puedes modificar tus propios avistamientos.');
    }
  }

  /// Guarda en Supabase y agrega al inicio de la lista sin reconsultar todo.
  Future<void> add(Sighting sighting) async {
    final saved =
        await ref.read(supabaseServiceProvider).insertSighting(sighting);
    state = AsyncData([saved, ...state.value ?? <Sighting>[]]);
  }

  /// Edita un avistamiento propio y reemplaza el registro en la lista local.
  Future<void> updateSighting(Sighting updated, {Uint8List? newImage}) async {
    _assertOwner(updated);
    final saved = await ref
        .read(supabaseServiceProvider)
        .updateSighting(updated, newImage: newImage);
    state = AsyncData(
      (state.value ?? <Sighting>[])
          .map((s) => s.id == saved.id ? saved : s)
          .toList(),
    );
  }

  /// Elimina un avistamiento propio y lo quita de la lista local.
  Future<void> remove(Sighting sighting) async {
    _assertOwner(sighting);
    await ref.read(supabaseServiceProvider).deleteSighting(sighting);
    state = AsyncData(
      (state.value ?? <Sighting>[]).where((s) => s.id != sighting.id).toList(),
    );
  }
}

final sightingsProvider =
    AsyncNotifierProvider<SightingsNotifier, List<Sighting>>(
        SightingsNotifier.new);
