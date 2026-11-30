import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

/// Selecciona una imagen (cámara o galería) y la devuelve ya comprimida.
class ImageService {
  final ImagePicker _picker = ImagePicker();

  /// Devuelve los bytes JPEG comprimidos, o null si el usuario cancela.
  Future<Uint8List?> pickCompressed(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      // En web, image_picker se encarga de reducir la imagen.
      maxWidth: kIsWeb ? 1024 : null,
      maxHeight: kIsWeb ? 1024 : null,
      imageQuality: kIsWeb ? 70 : null,
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    if (kIsWeb) return bytes;

    // Android / iOS: compresión con flutter_image_compress.
    try {
      return await FlutterImageCompress.compressWithList(
        bytes,
        minWidth: 1024,
        minHeight: 1024,
        quality: 70,
        format: CompressFormat.jpeg,
      );
    } catch (e) {
      // Si la plataforma no soporta compresión (p. ej. escritorio), usa el original.
      debugPrint('Compresión no disponible: $e');
      return bytes;
    }
  }
}
