import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart'; 
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/perfiles_provider.dart';

class ModificarPerfilScreen extends ConsumerStatefulWidget {
  const ModificarPerfilScreen({super.key});

  @override
  ConsumerState<ModificarPerfilScreen> createState() =>
      _ModificarPerfilScreenState();
}

class _ModificarPerfilScreenState extends ConsumerState<ModificarPerfilScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  Uint8List? _nuevaFotoBytes;
  String? _nuevaFotoExtension;

  bool _cargando = false;

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 500,
      maxHeight: 500,
      imageQuality: 80,
    );

    if (picked != null) {
      
      final bytes = await picked.readAsBytes();

      setState(() {
        _nuevaFotoBytes = bytes;
        
        _nuevaFotoExtension = picked.name.split('.').last;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final perfilAsync = ref.watch(miPerfilProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Editar Perfil')),
      body: perfilAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (perfil) {
          
          if (_nombreCtrl.text.isEmpty) {
            _nombreCtrl.text = perfil['nombre']?.toString() ?? '';
          }

          final avatarUrl = perfil['avatar_url'] as String?;

          final fotoActual = _nuevaFotoBytes != null
              ? MemoryImage(_nuevaFotoBytes!)
              : (avatarUrl != null
                  ? NetworkImage(avatarUrl) as ImageProvider
                  : null);

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Center(
                  child: GestureDetector(
                    onTap: _seleccionarFoto,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 56,
                          backgroundColor:
                              AppTheme.primaryColor.withValues(alpha: 0.1),
                          backgroundImage: fotoActual,
                          child: fotoActual == null
                              ? const Text('👤', style: TextStyle(fontSize: 40))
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
                            child: const Icon(Icons.camera_alt,
                                color: Colors.white, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                const Text('Tu nombre',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nombreCtrl,
                  decoration: const InputDecoration(hintText: 'Ej: Juan Pérez'),
                  validator: (v) => v == null || v.isEmpty ? 'Requerido' : null,
                ),
                const SizedBox(height: 24),
                const Text('Cambiar Contraseña (opcional)',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passCtrl,
                  decoration:
                      const InputDecoration(hintText: 'Nueva contraseña'),
                  obscureText: true,
                ),
                const SizedBox(height: 48),
                ElevatedButton(
                  onPressed: _cargando ? null : _guardar,
                  child: _cargando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white))
                      : const Text('Guardar Cambios'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<String?> _subirFoto() async {
    if (_nuevaFotoBytes == null) return null;
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return null;

    final ext = _nuevaFotoExtension?.toLowerCase() ?? 'jpeg';
    final path = 'perfiles/$uid.$ext';

    final mimeType = (ext == 'jpg') ? 'image/jpeg' : 'image/$ext';

    await Supabase.instance.client.storage.from('pet-media').uploadBinary(
          
          path,
          _nuevaFotoBytes!,
          fileOptions: FileOptions(
              contentType: mimeType, 
              upsert: true),
        );

    final url = Supabase.instance.client.storage
        .from('pet-media')
        .getPublicUrl(path);
    
    return '$url?t=${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cargando = true);

    try {
      final fotoUrl = await _subirFoto();
      final updates = {
        'nombre': _nombreCtrl.text.trim(),
        if (fotoUrl != null) 'avatar_url': fotoUrl,
      };

      await ref.read(miPerfilProvider.notifier).actualizar(updates);

      if (_passCtrl.text.isNotEmpty) {
        await ref
            .read(miPerfilProvider.notifier)
            .cambiarPassword(_passCtrl.text);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Perfil actualizado')),
        );
      }

      final avatarUrl = updates['avatar_url'];
      if (avatarUrl != null) {
        try {
          await NetworkImage(avatarUrl).evict();
        } catch (_) {}
      }

      if (mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/perfil');
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }
}
