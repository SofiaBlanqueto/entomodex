import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../core/constants.dart';
import '../models/sighting.dart';
import '../providers/sightings_provider.dart';
import '../services/image_service.dart';

class FormScreen extends ConsumerStatefulWidget {
  const FormScreen({super.key});

  @override
  ConsumerState<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends ConsumerState<FormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _commonName = TextEditingController();
  final _scientificName = TextEditingController();
  final _habitat = TextEditingController();
  final _notes = TextEditingController();
  final _imageService = ImageService();

  String? _order;
  DangerLevel _danger = DangerLevel.baja;
  Uint8List? _imageBytes;
  bool _imageError = false;
  bool _picking = false;
  bool _saving = false;

  @override
  void dispose() {
    _commonName.dispose();
    _scientificName.dispose();
    _habitat.dispose();
    _notes.dispose();
    super.dispose();
  }

  // ───────────── Imagen ─────────────

  Future<void> _chooseSource() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!kIsWeb)
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Tomar foto'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    setState(() => _picking = true);
    try {
      final bytes = await _imageService.pickCompressed(source);
      if (!mounted) return;
      setState(() {
        if (bytes != null) {
          _imageBytes = bytes;
          _imageError = false;
        }
        _picking = false;
      });
    } catch (e) {
      debugPrint('Error al seleccionar imagen: $e');
      if (!mounted) return;
      setState(() => _picking = false);
      _showMessage('No se pudo cargar la imagen. Intenta de nuevo.');
    }
  }

  // ───────────── Guardado ─────────────

  Future<void> _save() async {
    final formOk = _formKey.currentState!.validate();
    setState(() => _imageError = _imageBytes == null);
    if (!formOk || _imageBytes == null) return;

    setState(() => _saving = true);
    try {
      final service = ref.read(supabaseServiceProvider);
      final url = await service.uploadImage(_imageBytes!);

      final sighting = Sighting(
        id: '', // lo genera la base de datos
        commonName: _commonName.text.trim(),
        scientificName: _scientificName.text.trim(),
        orderType: _order!,
        habitat: _habitat.text.trim(),
        notes: _notes.text.trim(),
        imageUrl: url,
        danger: _danger,
        createdAt: DateTime.now(),
      );

      // Inserta en Supabase y agrega el registro a la lista sin recargar todo.
      await ref.read(sightingsProvider.notifier).add(sighting);

      if (!mounted) return;
      _showMessage('Avistamiento guardado');
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Error al guardar: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('No se pudo guardar. Revisa tu conexión e intenta de nuevo.');
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ───────────── UI ─────────────

  Widget _imagePicker(ThemeData theme) {
    final busy = _picking || _saving;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: busy ? null : _chooseSource,
          child: Container(
            height: 220,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _imageError
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary.withValues(alpha: 0.4),
                width: 2,
              ),
            ),
            child: _picking
                ? const Center(child: CircularProgressIndicator())
                : _imageBytes != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(_imageBytes!, fit: BoxFit.cover),
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: FilledButton.tonalIcon(
                              onPressed: busy ? null : _chooseSource,
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Cambiar'),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_outlined,
                              size: 48, color: theme.colorScheme.primary),
                          const SizedBox(height: 8),
                          const Text('Toca para añadir una foto *'),
                        ],
                      ),
          ),
        ),
        if (_imageError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(
              'La foto es obligatoria',
              style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo avistamiento')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _imagePicker(theme),
            const SizedBox(height: 20),
            TextFormField(
              controller: _commonName,
              enabled: !_saving,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nombre común *'),
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty) return 'El nombre común es obligatorio';
                if (t.length > 80) return 'Máximo 80 caracteres';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _scientificName,
              enabled: !_saving,
              decoration: const InputDecoration(labelText: 'Nombre científico'),
              validator: (v) => (v != null && v.trim().length > 100)
                  ? 'Máximo 100 caracteres'
                  : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _order,
              decoration:
                  const InputDecoration(labelText: 'Orden taxonómico *'),
              items: kOrders
                  .map((o) => DropdownMenuItem(
                        value: o,
                        child: Text('${kOrderEmoji[o]} $o'),
                      ))
                  .toList(),
              onChanged: _saving ? null : (v) => setState(() => _order = v),
              validator: (v) => v == null ? 'Selecciona un orden' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _habitat,
              enabled: !_saving,
              decoration: const InputDecoration(labelText: 'Hábitat'),
            ),
            const SizedBox(height: 18),
            Text('Peligrosidad', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<DangerLevel>(
              segments: DangerLevel.values
                  .map((d) => ButtonSegment(value: d, label: Text(d.label)))
                  .toList(),
              selected: {_danger},
              onSelectionChanged:
                  _saving ? null : (s) => setState(() => _danger = s.first),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _notes,
              enabled: !_saving,
              maxLines: 4,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Notas',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Guardando...' : 'Guardar avistamiento'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
