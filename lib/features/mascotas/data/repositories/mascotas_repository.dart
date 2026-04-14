import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/mascota_model.dart';
import '../models/historial_model.dart';

part 'mascotas_repository.g.dart';

@riverpod
MascotasRepository mascotasRepository(Ref ref) {
  return MascotasRepository(Supabase.instance.client);
}

class MascotasRepository {
  final SupabaseClient _client;
  MascotasRepository(this._client);

  Future<List<MascotaModel>> getMisMascotas() async {
    final response = await _client
        .from('mis_mascotas')
        .select()
        .order('created_at', ascending: true);
    return (response as List)
        .map((json) => MascotaModel.fromJson(json))
        .toList();
  }

  Future<MascotaModel> getMascotaById(String id) async {
    final response = await _client
        .from('mis_mascotas')
        .select()
        .eq('id', id)
        .single();
    return MascotaModel.fromJson(response);
  }

  Future<MascotaModel> crearMascota({
    required String familiaId,
    required String nombre,
    required String especie,
    String? raza,
    DateTime? fechaNacimiento,
    String? sexo,
    String? color,
    String? fotoUrl,
    bool esAdoptado = false,
    String? contactoEmergencia,
  }) async {
    final userId = _client.auth.currentUser!.id;

    final response = await _client
        .from('mis_mascotas')
        .insert({
          'familia_id': familiaId,
          'owner_id': userId,
          'nombre': nombre,
          'especie': especie,
          'raza': raza,
          'fecha_nacimiento':
              fechaNacimiento?.toIso8601String().split('T')[0],
          'sexo': sexo,
          'color': color,
          'foto_url': fotoUrl,
          'es_adoptado': esAdoptado,
          'contacto_emergencia': contactoEmergencia,
        })
        .select()
        .single();
    return MascotaModel.fromJson(response);
  }

  Future<MascotaModel> actualizarMascota(
    String id,
    Map<String, dynamic> datos,
  ) async {
    final response = await _client
        .from('mis_mascotas')
        .update(datos)
        .eq('id', id)
        .select()
        .single();
    return MascotaModel.fromJson(response);
  }

  Future<void> eliminarMascota(String id) async {
    await _client.from('mis_mascotas').delete().eq('id', id);
  }

  Future<List<HistorialModel>> getHistorial(String mascotaId) async {
    final response = await _client
        .from('historial_medico')
        .select()
        .eq('mascota_id', mascotaId)
        .order('fecha_evento', ascending: false);
    return (response as List)
        .map((json) => HistorialModel.fromJson(json))
        .toList();
  }

  Future<List<HistorialModel>> getAlertas({int diasAdelante = 30}) async {
    final hoy = DateTime.now();
    final limite = hoy.add(Duration(days: diasAdelante));

    final response = await _client
        .from('historial_medico')
        
        .select('*, mis_mascotas!inner(nombre, foto_url, especie, familia_id)')
        .gte('proxima_fecha', hoy.toIso8601String().split('T')[0])
        .lte('proxima_fecha', limite.toIso8601String().split('T')[0])
        .order('proxima_fecha', ascending: true);

    return (response as List)
        .map((json) => HistorialModel.fromJson(json))
        .toList();
  }

  Future<HistorialModel> agregarHistorial({
    required String mascotaId,
    required String tipoRegistro,
    required String titulo,
    required DateTime fechaEvento,
    String? descripcion,
    DateTime? proximaFecha,
    Map<String, dynamic> datosExtra = const {},
    String? archivoUrl,
  }) async {
    final userId = _client.auth.currentUser!.id;
    final response = await _client
        .from('historial_medico')
        .insert({
          'mascota_id': mascotaId,
          'registrado_por': userId,
          'tipo_registro': tipoRegistro,
          'titulo': titulo,
          'descripcion': descripcion,
          'fecha_evento': fechaEvento.toIso8601String().split('T')[0],
          'proxima_fecha':
              proximaFecha?.toIso8601String().split('T')[0],
          'datos_extra': datosExtra,
          'archivo_url': archivoUrl,
        })
        .select()
        .single();
    return HistorialModel.fromJson(response);
  }

  Future<void> eliminarHistorial(String id) async {
    await _client.from('historial_medico').delete().eq('id', id);
  }
}
