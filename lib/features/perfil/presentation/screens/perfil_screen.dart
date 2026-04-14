import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_theme.dart';
import '../providers/perfiles_provider.dart';
import '../../../familia/presentation/screens/familia_screen.dart';

class PerfilScreen extends ConsumerWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfilAsync = ref.watch(miPerfilProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mi Perfil')),
      body: perfilAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error al cargar perfil: $e')),
        data: (perfil) {
          final nombre = perfil['nombre'] ?? 'Usuario';
          final avatarUrl = perfil['avatar_url'] as String?;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                      backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                      child: avatarUrl == null
                          ? const Text('🐾', style: TextStyle(fontSize: 40))
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      nombre,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Supabase.instance.client.auth.currentUser?.email ?? '',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              _PerfilTile(
                icon: Icons.person_outline,
                label: 'Modificar mi perfil',
                onTap: () => context.goNamed('perfil-editar'),
              ),

              const SizedBox(height: 16),

              _SectionHeader(titulo: 'Mi Familia'),
              _PerfilTile(
                icon: Icons.group_outlined,
                label: 'Gestionar familia',
                onTap: () => context.goNamed('familia'),
              ),
              _PerfilTile(
                icon: Icons.person_add_outlined,
                label: 'Invitar familiar',
                onTap: () => context.goNamed('familia'),
              ),

              const SizedBox(height: 16),
              _SectionHeader(titulo: 'Configuración'),
              _PerfilTile(
                icon: Icons.settings_outlined,
                label: 'Ajustes de la aplicación',
                onTap: () => context.goNamed('perfil-ajustes'),
              ),

              const SizedBox(height: 16),
              _SectionHeader(titulo: 'Cuenta'),
              _PerfilTile(
                icon: Icons.logout,
                label: 'Cerrar sesión',
                color: Colors.red,
                onTap: () async {
                  await Supabase.instance.client.auth.signOut();
                  ref.invalidate(miPerfilProvider);
                  ref.invalidate(misFamiliasFullProvider);
                  if (context.mounted) context.go('/login');
                },
              ),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String titulo;
  const _SectionHeader({required this.titulo});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        titulo,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 16,
          color: AppTheme.primaryColor,
        ),
      ),
    );
  }
}

class _PerfilTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _PerfilTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: effectiveColor),
        title: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: effectiveColor,
          ),
        ),
        trailing: const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
