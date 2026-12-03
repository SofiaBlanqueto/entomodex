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

  /// Actualiza un avistamiento. Si llega [newImage], sube la foto nueva y,
  /// una vez guardado el registro, borra la anterior (`updated.imageUrl`).
  Future<Sighting> updateSighting(
    Sighting updated, {
    Uint8List? newImage,
  }) async {
    String? uploadedUrl;
    try {
      if (newImage != null) uploadedUrl = await uploadImage(newImage);

      // Solo se modifican los campos editables; autor y fecha no cambian.
      final rows = await _client
          .from(_table)
          .update({
            'common_name': updated.commonName,
            'scientific_name': updated.scientificName,
            'order_type': updated.orderType,
            'habitat': updated.habitat,
            'notes': updated.notes,
            'image_url': uploadedUrl ?? updated.imageUrl,
            'danger_level': updated.danger.name,
            'latitude': updated.latitude,
            'longitude': updated.longitude,
          })
          .eq('id', updated.id)
          .select();

      // Con RLS, si falta la política UPDATE Supabase no da error: modifica 0 filas.
      if (rows.isEmpty) {
        throw Exception(
          'No se modificó ningún registro. Revisa la política de edición en Supabase.',
        );
      }

      final saved = Sighting.fromJson(rows.first);
      if (uploadedUrl != null) await deleteImageByUrl(updated.imageUrl);
      return saved;
    } catch (e) {
      // Si falló después de subir la foto nueva, no dejarla huérfana.
      if (uploadedUrl != null) await deleteImageByUrl(uploadedUrl);
      rethrow;
    }
  }

  /// Sube la foto al bucket público y devuelve su URL pública.
  Future<String> uploadImage(Uint8List bytes) async {
    final path = '${const Uuid().v4()}.jpg';
    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return _client.storage.from(_bucket).getPublicUrl(path);
  }

  /// Elimina el registro y, si la foto está en el bucket, también el archivo.
  Future<void> deleteSighting(Sighting sighting) async {
    final deleted = await _client
        .from(_table)
        .delete()
        .eq('id', sighting.id)
        .select();
    if (deleted.isEmpty) {
      throw Exception(
        'No se eliminó ningún registro. Revisa la política de borrado en Supabase.',
      );
    }
    await deleteImageByUrl(sighting.imageUrl);
  }

  /// Borra un archivo del bucket a partir de su URL pública.
  /// Ignora URLs que no son del bucket (assets de ejemplo, vacías).
  Future<void> deleteImageByUrl(String imageUrl) async {
    final marker = '/$_bucket/';
    final i = imageUrl.indexOf(marker);
    if (i == -1) return;
    final path = imageUrl.substring(i + marker.length);
    try {
      await _client.storage.from(_bucket).remove([path]);
    } catch (e) {
      debugPrint('No se pudo borrar la foto: $e');
    }
  }
}
