import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../perfil/presentation/providers/perfiles_provider.dart';

class FamiliaModel {
  final String id;
  final String nombre;
  final String ownerId;

  const FamiliaModel({
    required this.id,
    required this.nombre,
    required this.ownerId,
  });

  factory FamiliaModel.fromJson(Map<String, dynamic> j) => FamiliaModel(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        ownerId: j['owner_id'] as String,
      );
}

class MiembroModel {
  final String id;
  final String familiaId;
  final String usuarioId;
  final String rol;
  final String? nombre;
  final String? avatarUrl;

  const MiembroModel({
    required this.id,
    required this.familiaId,
    required this.usuarioId,
    required this.rol,
    this.nombre,
    this.avatarUrl,
  });
}

class FamiliaRepository {
  final SupabaseClient _client;
  FamiliaRepository(this._client);

  Future<List<FamiliaModel>> getMisFamilias() async {
    final uid = _client.auth.currentUser!.id;
    final data = await _client
        .from('familia_miembros')
        .select('familia_id, familias(id, nombre, owner_id)')
        .eq('usuario_id', uid);

    return (data as List).map((row) {
      final fam = row['familias'] as Map<String, dynamic>;
      return FamiliaModel.fromJson(fam);
    }).toList();
  }

  Future<List<MiembroModel>> getMiembros(String familiaId) async {
    final data = await _client
        .from('familia_miembros')
        .select('id, familia_id, usuario_id, rol, perfiles(nombre, avatar_url)')
        .eq('familia_id', familiaId);

    return (data as List).map((row) {
      final perfil = row['perfiles'] as Map<String, dynamic>?;
      return MiembroModel(
        id: row['id'] as String,
        familiaId: row['familia_id'] as String,
        usuarioId: row['usuario_id'] as String,
        rol: row['rol'] as String,
        nombre: perfil?['nombre'] as String?,
        avatarUrl: perfil?['avatar_url'] as String?,
      );
    }).toList();
  }

  Future<FamiliaModel> crearFamilia(String nombre) async {
    final uid = _client.auth.currentUser!.id;
    final data = await _client
        .from('familias')
        .insert({'nombre': nombre, 'owner_id': uid})
        .select()
        .single();
    return FamiliaModel.fromJson(data);
  }

  Future<String> invitarMiembro(String familiaId, String email) async {
    
    final existing = await _client
        .from('invitaciones')
        .select('token')
        .eq('familia_id', familiaId)
        .eq('email', email)
        .eq('estado', 'pendiente')
        .maybeSingle();

    if (existing != null) return existing['token'] as String;

    final data = await _client
        .from('invitaciones')
        .insert({'familia_id': familiaId, 'email': email})
        .select('token')
        .single();
    return data['token'] as String;
  }

  Future<List<Map<String, dynamic>>> getInvitacionesPendientes(
      String familiaId) async {
    final data = await _client
        .from('invitaciones')
        .select()
        .eq('familia_id', familiaId)
        .eq('estado', 'pendiente')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<void> aceptarInvitacion(String token) async {
    
    final inv = await _client
        .from('invitaciones')
        .select()
        .eq('token', token)
        .eq('estado', 'pendiente')
        .single();

    final familiaId = inv['familia_id'] as String;
    final uid = _client.auth.currentUser!.id;

    await _client.from('familia_miembros').insert({
      'familia_id': familiaId,
      'usuario_id': uid,
      'rol': 'miembro',
    });

    await _client
        .from('invitaciones')
        .update({'estado': 'aceptada'}).eq('token', token);
  }

  Future<void> eliminarMiembro(String familiaId, String usuarioId) async {
    await _client
        .from('familia_miembros')
        .delete()
        .eq('familia_id', familiaId)
        .eq('usuario_id', usuarioId);
  }

  Future<void> actualizarNombreFamilia(String id, String nombre) async {
    await _client.from('familias').update({'nombre': nombre}).eq('id', id);
  }
}

final familiaRepositoryProvider = Provider<FamiliaRepository>(
  (ref) => FamiliaRepository(Supabase.instance.client),
);

final misFamiliasFullProvider =
    FutureProvider<List<FamiliaModel>>((ref) async {
  ref.watch(authUserIdProvider); 
  return ref.read(familiaRepositoryProvider).getMisFamilias();
});

final miembrosProvider =
    FutureProvider.family<List<MiembroModel>, String>((ref, familiaId) async {
  return ref.read(familiaRepositoryProvider).getMiembros(familiaId);
});

final invitacionesPendientesProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>(
        (ref, familiaId) async {
  return ref
      .read(familiaRepositoryProvider)
      .getInvitacionesPendientes(familiaId);
});

class FamiliaScreen extends ConsumerWidget {
  const FamiliaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final familiasAsync = ref.watch(misFamiliasFullProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mi Familia')),
      body: familiasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (familias) {
          if (familias.isEmpty) {
            return _SinFamilia(onCreate: () => _crearFamilia(context, ref));
          }
          
          final familiaAdmin = familias.where((f) => f.ownerId ==
              Supabase.instance.client.auth.currentUser!.id).firstOrNull;
          final familia = familiaAdmin ?? familias.first;
          return _FamiliaDetalle(
            familia: familia,
            onCrearNueva: () => _crearFamilia(context, ref),
          );
        },
      ),
      floatingActionButton: familiasAsync.when(
        data: (f) => f.isEmpty
            ? FloatingActionButton.extended(
                onPressed: () => _crearFamilia(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('Crear familia'),
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
              )
            : null,
        loading: () => null,
        error: (_, __) => null,
      ),
    );
  }

  Future<void> _crearFamilia(BuildContext context, WidgetRef ref) async {
    final nombre = await _inputDialog(
      context: context,
      titulo: 'Crear familia',
      hint: 'Ej: Familia García, Los Pérez...',
    );
    if (nombre == null || nombre.isEmpty) return;

    try {
      await ref.read(familiaRepositoryProvider).crearFamilia(nombre);
      ref.invalidate(misFamiliasFullProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('¡Familia "$nombre" creada! 🎉'),
            backgroundColor: AppTheme.accentColor,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}

class _FamiliaDetalle extends ConsumerStatefulWidget {
  final FamiliaModel familia;
  final VoidCallback onCrearNueva;

  const _FamiliaDetalle({required this.familia, required this.onCrearNueva});

  @override
  ConsumerState<_FamiliaDetalle> createState() => _FamiliaDetalleState();
}

class _FamiliaDetalleState extends ConsumerState<_FamiliaDetalle> {
  List<MiembroModel>? _miembrosCache;

  @override
  Widget build(BuildContext context) {
    final familia = widget.familia;
    final miembrosAsync = ref.watch(miembrosProvider(familia.id));
    final invitacionesAsync = ref.watch(invitacionesPendientesProvider(familia.id));
    final uid = Supabase.instance.client.auth.currentUser!.id;
    final esAdmin = familia.ownerId == uid;

    miembrosAsync.whenData((data) { _miembrosCache = data; });
    final miembros = miembrosAsync.valueOrNull ?? _miembrosCache ?? [];

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(miembrosProvider(familia.id));
        ref.invalidate(invitacionesPendientesProvider(familia.id));
      },
      child: CustomScrollView(
        slivers: [
          
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('👨‍👩‍👧‍👦', style: TextStyle(fontSize: 32)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              familia.nombre,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                Text(
                                '${miembros.length} ${miembros.length == 1 ? "miembro" : "miembros"}',
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
                              ),
                          ],
                        ),
                      ),
                      if (esAdmin)
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.white70),
                          onPressed: () =>
                              _editarNombre(context, ref, familia),
                        ),
                    ],
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(
                children: [
                  const Text(
                    'Miembros',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                  const Spacer(),
                  if (esAdmin)
                    TextButton.icon(
                      icon: const Icon(Icons.person_add_outlined, size: 18),
                      label: const Text('Invitar'),
                      onPressed: () => _invitar(context, ref, familia),
                    ),
                ],
              ),
            ),
          ),

          SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => _MiembroTile(
                  miembro: miembros[i],
                  familiaOwnerId: familia.ownerId,
                  currentUserId: uid,
                  esAdmin: esAdmin,
                  onEliminar: esAdmin && miembros[i].usuarioId != uid
                      ? () async {
                          final usuarioId = miembros[i].usuarioId;
                          
                          final result = await Supabase.instance.client.rpc(
                            'eliminar_miembro_familia',
                            params: {
                              'p_familia_id': familia.id,
                              'p_usuario_id': usuarioId,
                            },
                          );
                          final data = result as Map<String, dynamic>;
                          if (data['error'] != null) {
                            throw Exception(data['error']);
                          }
                          
                          try {
                            await Supabase.instance.client.rpc(
                              'crear_familia_por_defecto',
                              params: {
                                'p_user_id': usuarioId,
                                'p_nombre': 'Mi Familia',
                              },
                            );
                          } catch (_) {}
                          await Future.delayed(const Duration(milliseconds: 300));
                          ref.invalidate(miembrosProvider(familia.id));
                        }
                      : null,
                ).animate().fadeIn(delay: Duration(milliseconds: i * 60)),
                childCount: miembros.length,
              ),
          ),

          invitacionesAsync.when(
            data: (invitaciones) {
              if (invitaciones.isEmpty) return const SliverToBoxAdapter();
              return SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
                      child: Text(
                        'Invitaciones pendientes',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 18),
                      ),
                    ),
                    ...invitaciones.map((inv) => _InvitacionTile(
                          email: inv['email'] as String,
                          token: inv['token'] as String,
                          expires: DateTime.parse(inv['expires_at'] as String),
                          onCopiarLink: () => _copiarLink(context, inv['token'] as String),
                        )),
                  ],
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(),
            error: (_, __) => const SliverToBoxAdapter(),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Future<void> _invitar(
      BuildContext context, WidgetRef ref, FamiliaModel familia) async {
    final email = await _inputDialog(
      context: context,
      titulo: 'Invitar por correo',
      hint: 'correo@ejemplo.com',
      keyboardType: TextInputType.emailAddress,
    );
    if (email == null || email.isEmpty) return;

    try {
      final token = await ref
          .read(familiaRepositoryProvider)
          .invitarMiembro(familia.id, email);

      ref.invalidate(invitacionesPendientesProvider(familia.id));

      final link = 'petmanager://invitacion/$token';

      if (context.mounted) {
        _mostrarLinkInvitacion(context, link, email);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _mostrarLinkInvitacion(
      BuildContext context, String link, String email) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('✉️', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            const Text(
              '¡Invitación creada!',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
            const SizedBox(height: 8),
            Text(
              'Comparte este link con $email',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                link,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: link));
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Link copiado al portapapeles')),
                  );
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copiar link'),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  void _copiarLink(BuildContext context, String token) {
    final link = 'petmanager://invitacion/$token';
    Clipboard.setData(ClipboardData(text: link));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link copiado al portapapeles')),
    );
  }

  Future<void> _editarNombre(
      BuildContext context, WidgetRef ref, FamiliaModel familia) async {
    final nuevoNombre = await _inputDialog(
      context: context,
      titulo: 'Renombrar familia',
      hint: familia.nombre,
      inicial: familia.nombre,
    );
    if (nuevoNombre == null || nuevoNombre.isEmpty || nuevoNombre == familia.nombre) return;

    await ref
        .read(familiaRepositoryProvider)
        .actualizarNombreFamilia(familia.id, nuevoNombre);
    ref.invalidate(misFamiliasFullProvider);
  }
}

class _MiembroTile extends StatelessWidget {
  final MiembroModel miembro;
  final String familiaOwnerId;
  final String currentUserId;
  final bool esAdmin;
  final Future<void> Function()? onEliminar;

  const _MiembroTile({
    required this.miembro,
    required this.familiaOwnerId,
    required this.currentUserId,
    required this.esAdmin,
    this.onEliminar,
  });

  @override
  Widget build(BuildContext context) {
    final esOwner = miembro.usuarioId == familiaOwnerId;
    final esTuCuenta = miembro.usuarioId == currentUserId;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
        backgroundImage: miembro.avatarUrl != null
            ? NetworkImage(miembro.avatarUrl!)
            : null,
        child: miembro.avatarUrl == null
            ? Text(
                (miembro.nombre?.isNotEmpty == true)
                    ? miembro.nombre![0].toUpperCase()
                    : '?',
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: AppTheme.primaryColor),
              )
            : null,
      ),
      title: Text(
        '${miembro.nombre ?? "Miembro"}${esTuCuenta ? " (Tú)" : ""}',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(esOwner ? '👑 Propietario' : '• Miembro'),
      trailing: esAdmin && !esOwner && onEliminar != null
          ? IconButton(
              icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
              onPressed: () => _confirmarEliminar(context),
            )
          : null,
    );
  }

  Future<void> _confirmarEliminar(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar miembro'),
        content: Text(
            '¿Seguro que quieres eliminar a ${miembro.nombre ?? "este miembro"} de la familia?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await onEliminar?.call();
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }
}

class _InvitacionTile extends StatelessWidget {
  final String email;
  final String token;
  final DateTime expires;
  final VoidCallback onCopiarLink;

  const _InvitacionTile({
    required this.email,
    required this.token,
    required this.expires,
    required this.onCopiarLink,
  });

  @override
  Widget build(BuildContext context) {
    final diasRestantes = expires.difference(DateTime.now()).inDays;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.warningColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.warningColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Text('✉️', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(email,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  'Pendiente · expira en $diasRestantes días',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.copy, size: 18),
            tooltip: 'Copiar link',
            onPressed: onCopiarLink,
          ),
        ],
      ),
    );
  }
}

class _SinFamilia extends StatelessWidget {
  final VoidCallback onCreate;
  const _SinFamilia({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('👨‍👩‍👧‍👦', style: TextStyle(fontSize: 72))
                .animate()
                .scale(duration: 600.ms, curve: Curves.elasticOut),
            const SizedBox(height: 24),
            Text(
              'Crea tu familia',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            const Text(
              'Invita a los miembros de tu hogar para que todos puedan ver y registrar el cuidado de sus mascotas en tiempo real.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, height: 1.6),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Crear mi familia'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<String?> _inputDialog({
  required BuildContext context,
  required String titulo,
  required String hint,
  String? inicial,
  TextInputType keyboardType = TextInputType.text,
}) {
  final ctrl = TextEditingController(text: inicial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: TextField(
        controller: ctrl,
        decoration: InputDecoration(hintText: hint),
        keyboardType: keyboardType,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar')),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
          child: const Text('Confirmar'),
        ),
      ],
    ),
  );
}
