import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../shared/services/firebase_push_service.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/mascotas/presentation/screens/mis_mascotas_screen.dart';
import '../../features/mascotas/presentation/screens/perfil_mascota_screen.dart';
import '../../features/mascotas/presentation/screens/agregar_mascota_screen.dart';
import '../../features/mascotas/presentation/screens/agregar_historial_screen.dart';
import '../../features/mascotas/presentation/screens/editar_mascota_screen.dart';
import '../../features/mascotas/presentation/screens/carne_publico_screen.dart';
import '../../features/scanner/presentation/screens/scanner_qr_screen.dart';
import '../../features/asistente_ia/presentation/screens/chat_ia_screen.dart';
import '../../features/salud/presentation/screens/salud_screen.dart';
import '../../features/razas/presentation/screens/razas_screen.dart';
import '../../features/razas/presentation/screens/raza_detalle_screen.dart';
import '../../features/perfil/presentation/screens/perfil_screen.dart';
import '../../features/familia/presentation/screens/familia_screen.dart';
import '../../features/familia/presentation/screens/invitacion_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/perfil/presentation/screens/modificar_perfil_screen.dart';
import '../../features/perfil/presentation/screens/ajustes_screen.dart';
import '../../features/lugares/presentation/screens/lugares_screen.dart';
import '../../shared/widgets/main_scaffold.dart';

part 'app_router.g.dart';

@riverpod
GoRouter appRouter(Ref ref) {
  return GoRouter(
    navigatorKey: pushNavigatorKey,
    initialLocation: '/onboarding', 
    debugLogDiagnostics: true,
    redirect: (context, state) {
      
      final uri = Uri.tryParse(state.uri.toString());
      if (uri != null && uri.scheme == 'petmanager') {
        final path = '/${uri.host}${uri.path}';
        return path;
      }

      final session = Supabase.instance.client.auth.currentSession;
      final isLoggedIn = session != null;
      final isAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      
      final isPublicRoute = state.matchedLocation.startsWith('/carne/') ||
          state.matchedLocation.startsWith('/invitacion/') ||
          state.matchedLocation == '/onboarding';

      if (!isLoggedIn && !isAuthRoute && !isPublicRoute) return '/login';
      if (isLoggedIn && isAuthRoute) return '/mascotas';
      return null;
    },
    routes: [
      
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),

      GoRoute(
        path: '/login',
        name: 'login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (_, __) => const RegisterScreen(),
      ),

      GoRoute(
        path: '/carne/:slug',
        name: 'carne-publico',
        builder: (_, state) =>
            CarnePublicoScreen(slug: state.pathParameters['slug']!),
      ),

      GoRoute(
        path: '/invitacion/:token',
        name: 'invitacion',
        builder: (_, state) =>
            InvitacionScreen(token: state.pathParameters['token']!),
      ),

      ShellRoute(
        builder: (context, state, child) => MainScaffold(child: child),
        routes: [
          GoRoute(
            path: '/mascotas',
            name: 'mascotas',
            builder: (_, __) => const MisMascotasScreen(),
            routes: [
              GoRoute(
                path: 'nueva',
                name: 'mascota-nueva',
                builder: (_, __) => const AgregarMascotaScreen(),
              ),
              GoRoute(
                path: ':id',
                name: 'mascota-detalle',
                builder: (_, state) =>
                    PerfilMascotaScreen(id: state.pathParameters['id']!),
                routes: [
                  GoRoute(
                    path: 'historial/nuevo',
                    name: 'historial-nuevo',
                    builder: (_, state) => AgregarHistorialScreen(
                      mascotaId: state.pathParameters['id']!,
                      mascotaNombre: state.uri.queryParameters['nombre'] ?? 'Mascota',
                    ),
                  ),
                  GoRoute(
                    path: 'chat',
                    name: 'chat-ia',
                    builder: (_, state) => ChatIaScreen(
                      mascotaId: state.pathParameters['id']!,
                      mascotaNombre: state.uri.queryParameters['nombre'] ?? 'Mascota',
                      mascotaEspecie: state.uri.queryParameters['especie'] ?? 'perro',
                    ),
                  ),
                  GoRoute(
                    path: 'editar',
                    name: 'mascota-editar',
                    builder: (_, state) {
                      
                      final mascota = state.extra as dynamic;
                      return EditarMascotaScreen(mascota: mascota);
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/salud',
            name: 'salud',
            builder: (_, __) => const SaludScreen(),
          ),
          GoRoute(
            path: '/lugares',
            name: 'lugares',
            builder: (_, __) => const LugaresMascotasScreen(),
          ),
          GoRoute(
            path: '/razas',
            name: 'razas',
            builder: (_, __) => const RazasScreen(),
            routes: [
              GoRoute(
                path: ':especie/:razaId',
                name: 'raza-detalle',
                builder: (_, state) => RazaDetalleScreen(
                  especie: state.pathParameters['especie']!,
                  razaId: state.pathParameters['razaId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/perfil',
            name: 'perfil',
            builder: (_, __) => const PerfilScreen(),
          ),
          GoRoute(
            path: '/scanner',
            name: 'scanner',
            builder: (_, __) => const ScannerQrScreen(),
          ),
          GoRoute(
            path: '/familia',
            name: 'familia',
            builder: (_, __) => const FamiliaScreen(),
          ),
          GoRoute(
            path: '/perfil/editar',
            name: 'perfil-editar',
            builder: (_, __) => const ModificarPerfilScreen(),
          ),
          GoRoute(
            path: '/perfil/ajustes',
            name: 'perfil-ajustes',
            builder: (_, __) => const AjustesScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Página no encontrada: ${state.error}'),
      ),
    ),
  );
}
