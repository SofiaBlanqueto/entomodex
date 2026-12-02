import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/sighting.dart';

/// Acceso a la tabla `sightings` y al bucket `insect-photos`.
class SupabaseService {
  final SupabaseClient _client;
  SupabaseService(this._client);

  static const _table = 'sightings';
  static const _bucket = 'insect-photos';

  Future<List<Sighting>> fetchSightings() async {
    final rows = await _client
        .from(_table)
        .select()
        .order('created_at', ascending: false);

    return rows.map<Sighting>((row) => Sighting.fromJson(row)).toList();
  }

  Future<Sighting> insertSighting(Sighting sighting) async {
    final row = await _client
        .from(_table)
        .insert(sighting.toInsertJson())
        .select()
        .single();

    return Sighting.fromJson(row);
  }

  /// Sube la foto al bucket público y devuelve su URL pública.
  Future<String> uploadImage(Uint8List bytes) async {
    final path = '${const Uuid().v4()}.jpg';
    await _client.storage.from(_bucket).uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return _client.storage.from(_bucket).getPublicUrl(path);
  }

  /// Elimina el registro y, si la foto está en el bucket, también el archivo.
  Future<void> deleteSighting(Sighting sighting) async {
    // Con RLS, si falta la política de borrado Supabase no da error:
    // simplemente borra 0 filas. Por eso se verifica el resultado.
    final deleted =
        await _client.from(_table).delete().eq('id', sighting.id).select();
    if (deleted.isEmpty) {
      throw Exception(
        'No se eliminó ningún registro. Revisa la política de borrado en Supabase.',
      );
    }

    // Foto en Storage (los datos de ejemplo usan assets y se omiten).
    final marker = '/$_bucket/';
    final i = sighting.imageUrl.indexOf(marker);
    if (i != -1) {
      final path = sighting.imageUrl.substring(i + marker.length);
      try {
        await _client.storage.from(_bucket).remove([path]);
      } catch (e) {
        debugPrint('No se pudo borrar la foto: $e');
      }
    }
  }
}
