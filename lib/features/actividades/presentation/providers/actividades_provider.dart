import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/actividad_model.dart';

part 'actividades_provider.g.dart';

@riverpod
Stream<List<ActividadModel>> actividadesHoy(Ref ref, String mascotaId) {
  final today = DateTime.now().toIso8601String().split('T')[0];

  return Supabase.instance.client
      .from('registro_actividades')
      .stream(primaryKey: ['id'])
      .eq('mascota_id', mascotaId)
      .order('timestamp', ascending: false)
      .map((rows) => rows
          .where((row) => row['fecha_local'] == today)
          .map(ActividadModel.fromJson)
          .toList());
}

@riverpod
Future<bool> actividadYaRegistrada(
  Ref ref,
  String mascotaId,
  String tipoActividad,
) async {
  final today = DateTime.now().toIso8601String().split('T')[0];
  final response = await Supabase.instance.client
      .from('registro_actividades')
      .select('id')
      .eq('mascota_id', mascotaId)
      .eq('tipo_actividad', tipoActividad)
      .eq('fecha_local', today)
      .limit(1);
  return response.isNotEmpty;
}

@riverpod
class ActividadesNotifier extends _$ActividadesNotifier {
  @override
  FutureOr<void> build() {}

  Future<void> registrarActividad({
    required String mascotaId,
    required String tipoActividad,
    String? notas,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final userId = Supabase.instance.client.auth.currentUser!.id;
      await Supabase.instance.client.from('registro_actividades').insert({
        'mascota_id': mascotaId,
        'usuario_id': userId,
        'tipo_actividad': tipoActividad,
        'notas': notas,
        'fecha_local': DateTime.now().toIso8601String().split('T')[0],
      });
    });
  }
}
