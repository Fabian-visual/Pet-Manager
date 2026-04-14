import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repositories/perfiles_repository.dart';

class MiPerfilNotifier extends AsyncNotifier<Map<String, dynamic>> {
  @override
  Future<Map<String, dynamic>> build() async {
    
    final authAsync = ref.watch(authUserIdProvider);
    final uid = authAsync.value;

    if (uid == null) {
      
      await Future.delayed(const Duration(milliseconds: 600));
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) throw Exception('No hay sesión activa');
    }

    return ref.read(perfilesRepositoryProvider).getMiPerfil();
  }

  Future<void> actualizar(Map<String, dynamic> data) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await ref.read(perfilesRepositoryProvider).actualizarPerfil(data);
      return ref.read(perfilesRepositoryProvider).getMiPerfil();
    });
  }

  Future<void> cambiarPassword(String newPassword) async {
    await ref.read(perfilesRepositoryProvider).actualizarPassword(newPassword);
  }
}

final authUserIdProvider = StreamProvider<String?>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange
      .map((data) => data.session?.user.id);
});

final miPerfilProvider =
    AsyncNotifierProvider<MiPerfilNotifier, Map<String, dynamic>>(() {
  return MiPerfilNotifier();
});
