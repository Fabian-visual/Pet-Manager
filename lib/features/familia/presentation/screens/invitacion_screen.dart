import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../familia/presentation/screens/familia_screen.dart';

class InvitacionScreen extends ConsumerStatefulWidget {
  final String token;
  const InvitacionScreen({required this.token, super.key});

  @override
  ConsumerState<InvitacionScreen> createState() => _InvitacionScreenState();
}

class _InvitacionScreenState extends ConsumerState<InvitacionScreen> {
  Map<String, dynamic>? _invitacion;
  bool _loading = true;
  bool _aceptando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarInvitacion();
  }

  Future<void> _cargarInvitacion() async {
    try {
      
      final data = await Supabase.instance.client.rpc(
        'get_invitacion',
        params: {'token_input': widget.token},
      );

      if (data == null || (data as List).isEmpty) {
        setState(() {
          _error =
              'Esta invitación no existe, ya fue usada o está expirada.';
          _loading = false;
        });
        return;
      }

      setState(() {
        _invitacion = Map<String, dynamic>.from(data.first);
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error al cargar la invitación: $e';
        _loading = false;
      });
    }
  }

  Future<void> _aceptarInvitacion() async {
    
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      context.go('/login');
      return;
    }

    setState(() => _aceptando = true);

    try {
      
      final result = await Supabase.instance.client
          .rpc('aceptar_invitacion', params: {'token_input': widget.token});

      final data = result as Map<String, dynamic>;
      if (data['error'] != null) throw Exception(data['error']);

      ref.invalidate(misFamiliasFullProvider);
      if (mounted) {
        context.go('/familia');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '¡Te uniste a "${_invitacion!["familia_nombre"]}"! 🎉',
            ),
            backgroundColor: AppTheme.accentColor,
          ),
        );
      }
    } on PostgrestException catch (e) {
      setState(() => _aceptando = false);
      
      final mensaje = e.code == '23505'
          ? 'Ya eres miembro de esta familia.'
          : 'Error: ${e.message}';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mensaje), backgroundColor: Colors.orange),
        );
        if (e.code == '23505') context.go('/mascotas');
      }
    } catch (e) {
      setState(() => _aceptando = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _ErrorState(mensaje: _error!)
                  : _InvitacionContent(
                      invitacion: _invitacion!,
                      aceptando: _aceptando,
                      onAceptar: _aceptarInvitacion,
                    ),
        ),
      ),
    );
  }
}

class _InvitacionContent extends StatelessWidget {
  final Map<String, dynamic> invitacion;
  final bool aceptando;
  final VoidCallback onAceptar;

  const _InvitacionContent({
    required this.invitacion,
    required this.aceptando,
    required this.onAceptar,
  });

  @override
  Widget build(BuildContext context) {
    final familiaNombre =
        invitacion['familia_nombre'] as String? ?? 'una familia';

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('👨‍👩‍👧‍👦', style: TextStyle(fontSize: 72))
            .animate()
            .scale(duration: 600.ms, curve: Curves.elasticOut),
        const SizedBox(height: 24),
        Text(
          '¡Te invitaron!',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
        ),
        const SizedBox(height: 12),
        Text(
          'Fuiste invitado a unirte a la familia',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.primaryColor, AppTheme.primaryDark],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            familiaNombre,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Al unirte podrás ver y compartir el cuidado de todas las mascotas de esta familia en tiempo real.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            height: 1.6,
          ),
        ),
        const SizedBox(height: 40),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: aceptando ? null : onAceptar,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            child: aceptando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Text(
                    '✅ Aceptar invitación',
                    style: TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () => context.go('/mascotas'),
          child: Text(
            'Rechazar',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String mensaje;
  const _ErrorState({required this.mensaje});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('😕', style: TextStyle(fontSize: 64)),
        const SizedBox(height: 16),
        Text(
          'Invitación no válida',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          mensaje,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: () => context.go('/mascotas'),
          child: const Text('Ir a inicio'),
        ),
      ],
    );
  }
}
