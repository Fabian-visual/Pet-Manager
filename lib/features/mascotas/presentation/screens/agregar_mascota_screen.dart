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

final misFamiliasProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final uid = Supabase.instance.client.auth.currentUser!.id;
  final data = await Supabase.instance.client
      .from('familia_miembros')
      .select('familia_id, familias(id, nombre)')
      .eq('usuario_id', uid);
  return List<Map<String, dynamic>>.from(data);
});

class AgregarMascotaScreen extends ConsumerStatefulWidget {
  const AgregarMascotaScreen({super.key});

  @override
  ConsumerState<AgregarMascotaScreen> createState() => _AgregarMascotaScreenState();
}

class _AgregarMascotaScreenState extends ConsumerState<AgregarMascotaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _razaCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _microchipCtrl = TextEditingController();
  final _contactoCtrl = TextEditingController();

  Especie _especieSeleccionada = Especie.perro;
  String? _sexo;
  DateTime? _fechaNacimiento;
  bool _esAdoptado = false;
  File? _fotoSeleccionada;
  String? _familiaId;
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
    if (picked != null) {
      setState(() => _fotoSeleccionada = File(picked.path));
    }
  }

  Future<String?> _subirFoto(String mascotaId) async {
    if (_fotoSeleccionada == null) return null;
    final bytes = await _fotoSeleccionada!.readAsBytes();
    final ext = _fotoSeleccionada!.path.split('.').last;
    final path = 'mascotas/$mascotaId.$ext';
    await Supabase.instance.client.storage
        .from('pet-media')
        .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: 'image/$ext', upsert: true));
    return Supabase.instance.client.storage
        .from('pet-media')
        .getPublicUrl(path);
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_familiaId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una familia primero')),
      );
      return;
    }

    setState(() => _cargando = true);
    try {
      
      final mascota = await ref.read(mascotasRepositoryProvider).crearMascota(
        familiaId: _familiaId!,
        nombre: _nombreCtrl.text.trim(),
        especie: _especieSeleccionada.name,
        raza: _razaCtrl.text.trim().isEmpty ? null : _razaCtrl.text.trim(),
        fechaNacimiento: _fechaNacimiento,
        sexo: _sexo,
        color: _colorCtrl.text.trim().isEmpty ? null : _colorCtrl.text.trim(),
        esAdoptado: _esAdoptado,
        contactoEmergencia: _contactoCtrl.text.trim().isEmpty ? null : _contactoCtrl.text.trim(),
      );

      if (_fotoSeleccionada != null) {
        final url = await _subirFoto(mascota.id);
        if (url != null) {
          await ref.read(mascotasRepositoryProvider).actualizarMascota(
            mascota.id,
            {'foto_url': url},
          );
        }
      }

      ref.invalidate(misMascotasProvider);
      if (mounted) {
        context.go('/mascotas');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('¡${mascota.nombre} fue agregado! 🐾'),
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

  @override
  Widget build(BuildContext context) {
    final familiasAsync = ref.watch(misFamiliasProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nueva Mascota'),
        actions: [
          if (_cargando)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _guardar,
              child: const Text('Guardar', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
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
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        width: 2,
                      ),
                      image: _fotoSeleccionada != null
                          ? DecorationImage(
                              image: FileImage(_fotoSeleccionada!),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: _fotoSeleccionada == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _especieSeleccionada.emoji,
                                style: const TextStyle(fontSize: 40),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Foto',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ],
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 28),

              _SectionLabel('Especie *'),
              const SizedBox(height: 10),
              _EspecieSelector(
                seleccionada: _especieSeleccionada,
                onChanged: (e) => setState(() => _especieSeleccionada = e),
              ),
              const SizedBox(height: 20),

              _SectionLabel('Nombre *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nombreCtrl,
                decoration: const InputDecoration(
                  hintText: 'Ej: Firulais, Michi...',
                  prefixIcon: Icon(Icons.pets),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'El nombre es requerido' : null,
              ),
              const SizedBox(height: 16),

              _SectionLabel('Raza'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _razaCtrl,
                decoration: const InputDecoration(
                  hintText: 'Ej: Labrador, Siamés... (opcional)',
                  prefixIcon: Icon(Icons.search),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),

              _SectionLabel('Fecha de nacimiento'),
              const SizedBox(height: 8),
              _DatePickerField(
                selectedDate: _fechaNacimiento,
                onChanged: (d) => setState(() => _fechaNacimiento = d),
              ),
              const SizedBox(height: 16),

              _SectionLabel('Sexo'),
              const SizedBox(height: 8),
              SegmentedButton<String?>(
                segments: const [
                  ButtonSegment(value: 'macho', label: Text('♂ Macho')),
                  ButtonSegment(value: 'hembra', label: Text('♀ Hembra')),
                ],
                selected: {_sexo},
                emptySelectionAllowed: true,
                onSelectionChanged: (s) => setState(() => _sexo = s.firstOrNull),
              ),
              const SizedBox(height: 16),

              _SectionLabel('Color / Pelaje'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _colorCtrl,
                decoration: const InputDecoration(
                  hintText: 'Ej: Negro con manchas blancas',
                  prefixIcon: Icon(Icons.palette_outlined),
                ),
              ),
              const SizedBox(height: 16),

              _SectionLabel('Número de microchip'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _microchipCtrl,
                decoration: const InputDecoration(
                  hintText: 'Opcional',
                  prefixIcon: Icon(Icons.qr_code),
                ),
              ),
              const SizedBox(height: 16),

              _SectionLabel('Contacto de emergencia (para el QR)'),
              const SizedBox(height: 4),
              const Text(
                'Este dato aparece en el carné QR si tu mascota se pierde.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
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
                subtitle: const Text('Para llevar un registro especial'),
                value: _esAdoptado,
                onChanged: (v) => setState(() => _esAdoptado = v),
                activeThumbColor: AppTheme.primaryColor,
                activeTrackColor: AppTheme.primaryColor.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 16),

              _SectionLabel('Familia *'),
              const SizedBox(height: 8),
              familiasAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => _NoFamiliaWarning(onCreate: () => _crearFamiliaRapida()),
                data: (familias) {
                  if (familias.isEmpty) {
                    return _NoFamiliaWarning(onCreate: () => _crearFamiliaRapida());
                  }
                  
                  if (familias.length == 1 && _familiaId == null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      setState(() => _familiaId = familias[0]['familia_id'] as String);
                    });
                  }
                  return DropdownButtonFormField<String>(
                    initialValue: _familiaId,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.group_outlined),
                    ),
                    hint: const Text('Selecciona una familia'),
                    items: familias.map((f) {
                      final fam = f['familias'] as Map<String, dynamic>;
                      return DropdownMenuItem(
                        value: f['familia_id'] as String,
                        child: Text(fam['nombre'] as String),
                      );
                    }).toList(),
                    onChanged: (v) => setState(() => _familiaId = v),
                    validator: (_) => _familiaId == null ? 'Selecciona una familia' : null,
                  );
                },
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _cargando ? null : _guardar,
                  icon: _cargando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.pets),
                  label: const Text('Agregar mascota'),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _crearFamiliaRapida() async {
    final nombre = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final ctrl = TextEditingController();
        return AlertDialog(
          title: const Text('Crear mi familia'),
          content: TextField(
            controller: ctrl,
            decoration: const InputDecoration(hintText: 'Nombre de la familia (ej: Familia García)'),
            autofocus: true,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Crear'),
            ),
          ],
        );
      },
    );
    if (nombre != null && nombre.isNotEmpty) {
      final uid = Supabase.instance.client.auth.currentUser!.id;
      final data = await Supabase.instance.client
          .from('familias')
          .insert({'nombre': nombre, 'owner_id': uid})
          .select('id')
          .single();
      setState(() => _familiaId = data['id'] as String);
      ref.invalidate(misFamiliasProvider);
    }
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
    );
  }
}

class _EspecieSelector extends StatelessWidget {
  final Especie seleccionada;
  final ValueChanged<Especie> onChanged;

  const _EspecieSelector({required this.seleccionada, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final especies = Especie.values;
    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: especies.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final e = especies[i];
          final selected = e == seleccionada;
          return GestureDetector(
            onTap: () => onChanged(e),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 70,
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.primaryColor
                    : AppTheme.primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? AppTheme.primaryColor : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(e.emoji, style: const TextStyle(fontSize: 24)),
                  const SizedBox(height: 4),
                  Text(
                    e.label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DatePickerField extends StatelessWidget {
  final DateTime? selectedDate;
  final ValueChanged<DateTime?> onChanged;

  const _DatePickerField({required this.selectedDate, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: selectedDate ?? DateTime.now().subtract(const Duration(days: 365)),
          firstDate: DateTime(2000),
          lastDate: DateTime.now(),
          helpText: 'Fecha de nacimiento',
        );
        onChanged(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppTheme.darkCard
              : const Color(0xFFF0EEFF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.cake_outlined, color: AppTheme.primaryColor),
            const SizedBox(width: 12),
            Text(
              selectedDate != null
                  ? '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'
                  : 'Seleccionar fecha',
              style: TextStyle(
                color: selectedDate != null ? null : Colors.grey,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoFamiliaWarning extends StatelessWidget {
  final VoidCallback onCreate;
  const _NoFamiliaWarning({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.warningColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.warningColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '⚠️ No tienes ninguna familia creada',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Necesitas crear una familia para agregar mascotas.',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add),
            label: const Text('Crear mi familia'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.warningColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
