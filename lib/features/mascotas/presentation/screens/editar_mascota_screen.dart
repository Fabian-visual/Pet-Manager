import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/mascota_model.dart';
import '../../data/repositories/mascotas_repository.dart';
import '../providers/mascotas_provider.dart';

class EditarMascotaScreen extends ConsumerStatefulWidget {
  final MascotaModel mascota;
  const EditarMascotaScreen({required this.mascota, super.key});

  @override
  ConsumerState<EditarMascotaScreen> createState() =>
      _EditarMascotaScreenState();
}

class _EditarMascotaScreenState extends ConsumerState<EditarMascotaScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nombreCtrl = TextEditingController(text: widget.mascota.nombre);
  late final _razaCtrl = TextEditingController(text: widget.mascota.raza ?? '');
  late final _colorCtrl =
      TextEditingController(text: widget.mascota.color ?? '');
  late final _microchipCtrl =
      TextEditingController(text: widget.mascota.microchip ?? '');
  late final _contactoCtrl =
      TextEditingController(text: widget.mascota.contactoEmergencia ?? '');

  late Especie _especie = widget.mascota.especieEnum;
  late String? _sexo = widget.mascota.sexo;
  late DateTime? _fechaNacimiento = widget.mascota.fechaNacimiento;
  late bool _esAdoptado = widget.mascota.esAdoptado == true;

  File? _nuevaFoto;
  bool _cargando = false;

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _razaCtrl.dispose();
    _colorCtrl.dispose();
    _microchipCtrl.dispose();
    _contactoCtrl.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 80,
    );
    if (picked != null) setState(() => _nuevaFoto = File(picked.path));
  }

  Future<String?> _subirFoto() async {
    if (_nuevaFoto == null) return widget.mascota.fotoUrl;
    final bytes = await _nuevaFoto!.readAsBytes();
    final ext = _nuevaFoto!.path.split('.').last;
    final path = 'mascotas/${widget.mascota.id}.$ext';
    await Supabase.instance.client.storage.from('pet-media').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: 'image/$ext', upsert: true),
        );
    return Supabase.instance.client.storage
        .from('pet-media')
        .getPublicUrl(path);
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      final fotoUrl = await _subirFoto();
      await ref.read(mascotasRepositoryProvider).actualizarMascota(
        widget.mascota.id,
        {
          'nombre': _nombreCtrl.text.trim(),
          'especie': _especie.name,
          'raza': _razaCtrl.text.trim().isEmpty ? null : _razaCtrl.text.trim(),
          'sexo': _sexo,
          'color':
              _colorCtrl.text.trim().isEmpty ? null : _colorCtrl.text.trim(),
          'microchip': _microchipCtrl.text.trim().isEmpty
              ? null
              : _microchipCtrl.text.trim(),
          'contacto_emergencia': _contactoCtrl.text.trim().isEmpty
              ? null
              : _contactoCtrl.text.trim(),
          'fecha_nacimiento': _fechaNacimiento?.toIso8601String().split('T')[0],
          'es_adoptado': _esAdoptado,
          if (fotoUrl != null) 'foto_url': fotoUrl,
        },
      );
      ref.invalidate(misMascotasProvider);
      ref.invalidate(mascotaDetalleProvider(widget.mascota.id));
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ ${_nombreCtrl.text} actualizado'),
            backgroundColor: AppTheme.accentColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _eliminarMascota() async {
    
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final nombre = widget.mascota.nombre;
    final id = widget.mascota.id;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('⚠️ Eliminar mascota'),
        content: Text(
          '¿Seguro que quieres eliminar a $nombre? '
          'Se perderá todo su historial médico y registros de actividades.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Eliminar definitivamente'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _cargando = true);
    try {
      
      await Supabase.instance.client.from('mis_mascotas').delete().eq('id', id);

      ref.invalidate(misMascotasProvider);
      messenger.showSnackBar(SnackBar(
        content: Text('$nombre fue eliminado.'),
        backgroundColor: Colors.red,
      ));
      router.go('/mascotas');
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        content: Text('Error: $e'),
        backgroundColor: Colors.red,
      ));
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fotoActual = _nuevaFoto != null
        ? FileImage(_nuevaFoto!)
        : (widget.mascota.fotoUrl != null
            ? NetworkImage(widget.mascota.fotoUrl!) as ImageProvider
            : null);

    return Scaffold(
      appBar: AppBar(
        title: Text('Editar ${widget.mascota.nombre}'),
        actions: [
          if (_cargando)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else ...[
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _eliminarMascota,
              tooltip: 'Eliminar mascota',
            ),
            TextButton(
              onPressed: _guardar,
              child: const Text('Guardar',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              Center(
                child: GestureDetector(
                  onTap: _seleccionarFoto,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundColor:
                            AppTheme.primaryColor.withValues(alpha: 0.1),
                        backgroundImage: fotoActual,
                        child: fotoActual == null
                            ? Text(_especie.emoji,
                                style: const TextStyle(fontSize: 48))
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppTheme.primaryColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.edit,
                              color: Colors.white, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),

              const _Label('Especie'),
              const SizedBox(height: 10),
              SizedBox(
                height: 70,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: Especie.values.map((e) {
                    final sel = e == _especie;
                    return GestureDetector(
                      onTap: () => setState(() => _especie = e),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 10),
                        width: 70,
                        decoration: BoxDecoration(
                          color: sel
                              ? AppTheme.primaryColor
                              : AppTheme.primaryColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: sel
                                ? AppTheme.primaryColor
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(e.emoji, style: const TextStyle(fontSize: 22)),
                            Text(
                              e.label,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color:
                                    sel ? Colors.white : AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),

              const _Label('Nombre '),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nombreCtrl,
                decoration: const InputDecoration(
                  hintText: 'Nombre de tu mascota',
                  prefixIcon: Icon(Icons.pets),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'El nombre es requerido'
                    : null,
              ),
              const SizedBox(height: 16),

              const _Label('Raza'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _razaCtrl,
                decoration: const InputDecoration(
                  hintText: 'Opcional',
                  prefixIcon: Icon(Icons.search),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),

              const _Label('Fecha de nacimiento'),
              const SizedBox(height: 8),
              _DatePicker(
                fecha: _fechaNacimiento,
                onChanged: (d) => setState(() => _fechaNacimiento = d),
              ),
              const SizedBox(height: 16),

              const _Label('Sexo'),
              const SizedBox(height: 8),
              SegmentedButton<String?>(
                segments: const [
                  ButtonSegment(value: 'macho', label: Text('♂ Macho')),
                  ButtonSegment(value: 'hembra', label: Text('♀ Hembra')),
                ],
                selected: {_sexo},
                emptySelectionAllowed: true,
                onSelectionChanged: (s) =>
                    setState(() => _sexo = s.firstOrNull),
              ),
              const SizedBox(height: 16),

              const _Label('Color / Pelaje'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _colorCtrl,
                decoration: const InputDecoration(
                  hintText: 'Ej: Negro con manchas blancas',
                  prefixIcon: Icon(Icons.palette_outlined),
                ),
              ),
              const SizedBox(height: 16),

              const _Label('Número de microchip'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _microchipCtrl,
                decoration: const InputDecoration(
                  hintText: 'Opcional',
                  prefixIcon: Icon(Icons.qr_code),
                ),
              ),
              const SizedBox(height: 16),

              const _Label('Contacto de emergencia (aparece en el QR)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _contactoCtrl,
                decoration: const InputDecoration(
                  hintText: 'Ej: María López - +58 414 1234567',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 16),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('¿Es adoptado?'),
                value: _esAdoptado,
                onChanged: (v) => setState(() => _esAdoptado = v),
                activeThumbColor: AppTheme.primaryColor,
                activeTrackColor: AppTheme.primaryColor.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _cargando ? null : _guardar,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Guardar cambios'),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _cargando ? null : _eliminarMascota,
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text('Eliminar mascota',
                      style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.red.withValues(alpha: 0.5)),
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14));
}

class _DatePicker extends StatelessWidget {
  final DateTime? fecha;
  final ValueChanged<DateTime?> onChanged;
  const _DatePicker({required this.fecha, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate:
              fecha ?? DateTime.now().subtract(const Duration(days: 365)),
          firstDate: DateTime(2000),
          lastDate: DateTime.now(),
        );
        onChanged(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : const Color(0xFFF0EEFF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.cake_outlined, color: AppTheme.primaryColor),
            const SizedBox(width: 12),
            Text(
              fecha != null
                  ? '${fecha!.day}/${fecha!.month}/${fecha!.year}'
                  : 'Seleccionar fecha',
              style: TextStyle(
                  color: fecha != null ? null : Colors.grey, fontSize: 15),
            ),
            const Spacer(),
            if (fecha != null)
              GestureDetector(
                onTap: () => onChanged(null),
                child: const Icon(Icons.close, size: 16, color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }
}
