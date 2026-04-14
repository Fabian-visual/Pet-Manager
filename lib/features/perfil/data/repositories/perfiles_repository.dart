import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PerfilesRepository {
  final SupabaseClient _client;
  PerfilesRepository(this._client);

  Future<Map<String, dynamic>> getMiPerfil() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('No hay sesión activa');

    final data = await _client
        .from('perfiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (data == null) {
      throw Exception('Perfil no encontrado. Intenta cerrar sesión y volver a entrar.');
    }

    return data;
  }

  Future<void> actualizarPerfil(Map<String, dynamic> data) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('No hay sesión activa');

    await _client
        .from('perfiles')
        .update(data)
        .eq('id', user.id);
  }

  Future<void> actualizarPassword(String newPassword) async {
    await _client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }
}

final perfilesRepositoryProvider = Provider((ref) {
  return PerfilesRepository(Supabase.instance.client);
});
