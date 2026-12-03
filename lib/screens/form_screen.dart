import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../core/constants.dart';
import '../models/sighting.dart';
import '../providers/auth_provider.dart';
import '../providers/sightings_provider.dart';
import '../services/image_service.dart';
import '../services/location_service.dart';
import '../widgets/insect_image.dart';

/// Formulario de avistamiento. Sin [sighting] crea uno nuevo; con [sighting]
/// pasa a modo edición con los campos precargados.
class FormScreen extends ConsumerStatefulWidget {
  final Sighting? sighting;
  const FormScreen({super.key, this.sighting});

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
  final _locationService = LocationService();
  final _mapController = MapController();

  String? _order;
  DangerLevel _danger = DangerLevel.baja;
  Uint8List? _imageBytes;
  LatLng? _selectedLocation;
  bool _imageError = false;
  bool _picking = false;
  bool _locating = false;
  bool _saving = false;

  bool get _isEditing => widget.sighting != null;
  String get _existingImageUrl => widget.sighting?.imageUrl ?? '';
  bool get _hasImage => _imageBytes != null || _existingImageUrl.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final s = widget.sighting;
    if (s != null) {
      _commonName.text = s.commonName;
      _scientificName.text = s.scientificName;
      _habitat.text = s.habitat;
      _notes.text = s.notes;
      _order = kOrders.contains(s.orderType) ? s.orderType : null;
      _danger = s.danger;
      if (s.hasLocation) {
        _selectedLocation = LatLng(s.latitude!, s.longitude!);
      }
    }
  }

  @override
  void dispose() {
    _commonName.dispose();
    _scientificName.dispose();
    _habitat.dispose();
    _notes.dispose();
    _mapController.dispose();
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

  // ───────────── Ubicación ─────────────

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    final res = await _locationService.getCurrentLocation();
    if (!mounted) return;
    setState(() => _locating = false);

    if (!res.ok) {
      _showMessage(res.error ?? 'No se pudo obtener la ubicación.');
      return;
    }

    setState(() => _selectedLocation = res.position);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _mapController.move(res.position!, 15);
    });
  }

  // ───────────── Guardado ─────────────

  Future<void> _save() async {
    final formOk = _formKey.currentState!.validate();
    setState(() => _imageError = !_hasImage);
    if (!formOk || !_hasImage) return;

    final user = ref.read(currentUserProvider);
    final original = widget.sighting;

    if (_isEditing && (user == null || user.uid != original!.userId)) {
      _showMessage('Solo puedes editar tus propios avistamientos.');
      return;
    }

    setState(() => _saving = true);
    try {
      final notifier = ref.read(sightingsProvider.notifier);

      if (_isEditing) {
        final updated = Sighting(
          id: original!.id,
          commonName: _commonName.text.trim(),
          scientificName: _scientificName.text.trim(),
          orderType: _order!,
          habitat: _habitat.text.trim(),
          notes: _notes.text.trim(),
          imageUrl: original.imageUrl,
          danger: _danger,
          createdAt: original.createdAt,
          userId: original.userId,
          authorName: original.authorName,
          latitude: _selectedLocation?.latitude,
          longitude: _selectedLocation?.longitude,
        );
        await notifier.updateSighting(updated, newImage: _imageBytes);
      } else {
        final url = await ref
            .read(supabaseServiceProvider)
            .uploadImage(_imageBytes!);
        final sighting = Sighting(
          id: '',
          commonName: _commonName.text.trim(),
          scientificName: _scientificName.text.trim(),
          orderType: _order!,
          habitat: _habitat.text.trim(),
          notes: _notes.text.trim(),
          imageUrl: url,
          danger: _danger,
          createdAt: DateTime.now(),
          userId: user?.uid,
          authorName: user?.displayName ?? user?.email ?? 'Usuario',
          latitude: _selectedLocation?.latitude,
          longitude: _selectedLocation?.longitude,
        );
        await notifier.add(sighting);
      }

      if (!mounted) return;
      _showMessage(_isEditing ? 'Cambios guardados' : 'Avistamiento guardado');
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Error al guardar: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(
        'No se pudo guardar. Revisa tu conexión e intenta de nuevo.',
      );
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

    Widget? preview;
    if (_imageBytes != null) {
      preview = Image.memory(
        _imageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    } else if (_existingImageUrl.isNotEmpty) {
      preview = InsectImage(
        imageUrl: _existingImageUrl,
        orderType: _order ?? widget.sighting?.orderType ?? 'Otros',
      );
    }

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
                : preview != null
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      preview,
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
                      Icon(
                        Icons.add_a_photo_outlined,
                        size: 48,
                        color: theme.colorScheme.primary,
                      ),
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

  Widget _locationSection(ThemeData theme) {
    final center = _selectedLocation ?? kDefaultMapCenter;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Ubicación (opcional)', style: theme.textTheme.titleSmall),
            const Spacer(),
            if (_selectedLocation != null)
              TextButton.icon(
                onPressed: _saving
                    ? null
                    : () => setState(() => _selectedLocation = null),
                icon: const Icon(Icons.close, size: 18),
                label: const Text('Quitar'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: (_saving || _locating) ? null : _useCurrentLocation,
          icon: _locating
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location),
          label: Text(
            _locating ? 'Obteniendo ubicación...' : 'Usar mi ubicación',
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 200,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: _selectedLocation != null ? 15 : 12,
                onTap: _saving
                    ? null
                    : (_, point) => setState(() => _selectedLocation = point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.entomodex.app',
                ),
                if (_selectedLocation != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _selectedLocation!,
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
          _selectedLocation != null
              ? 'Coordenadas: ${_selectedLocation!.latitude.toStringAsFixed(5)}, ${_selectedLocation!.longitude.toStringAsFixed(5)} · Toca el mapa para mover el pin'
              : 'Toca en cualquier punto del mapa para marcar dónde lo viste',
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar avistamiento' : 'Nuevo avistamiento'),
      ),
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
              decoration: const InputDecoration(
                labelText: 'Orden taxonómico *',
              ),
              items: kOrders
                  .map(
                    (o) => DropdownMenuItem(
                      value: o,
                      child: Text('${kOrderEmoji[o]} $o'),
                    ),
                  )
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
              onSelectionChanged: _saving
                  ? null
                  : (s) => setState(() => _danger = s.first),
            ),
            const SizedBox(height: 18),
            _locationSection(theme),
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
              label: Text(
                _saving
                    ? 'Guardando...'
                    : (_isEditing ? 'Guardar cambios' : 'Guardar avistamiento'),
              ),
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
