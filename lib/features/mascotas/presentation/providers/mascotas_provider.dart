import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';

import '../../data/models/mascota_model.dart';
import '../../data/models/historial_model.dart';
import '../../data/repositories/mascotas_repository.dart';

part 'mascotas_provider.g.dart';

@riverpod
Future<List<MascotaModel>> misMascotas(Ref ref) async {
  return ref.read(mascotasRepositoryProvider).getMisMascotas();
}

@riverpod
Future<MascotaModel> mascotaDetalle(Ref ref, String id) async {
  return ref.read(mascotasRepositoryProvider).getMascotaById(id);
}

@riverpod
Future<List<HistorialModel>> historialMedico(Ref ref, String mascotaId) async {
  return ref.read(mascotasRepositoryProvider).getHistorial(mascotaId);
}

@riverpod
Future<Map<TipoRegistro, List<HistorialModel>>> historialAgrupado(
  Ref ref,
  String mascotaId,
) async {
  final items = await ref.watch(historialMedicoProvider(mascotaId).future);
  return groupBy(items, (h) => h.tipoEnum);
}

@riverpod
Future<List<HistorialModel>> alertasSalud(Ref ref) async {
  return ref.read(mascotasRepositoryProvider).getAlertas(diasAdelante: 30);
}

@riverpod
Future<List<HistorialModel>> historialPesos(Ref ref, String mascotaId) async {
  final historial = await ref.watch(historialMedicoProvider(mascotaId).future);
  return historial
      .where((h) => h.tipoEnum == TipoRegistro.peso)
      .take(12)
      .toList()
      ..sort((a, b) => a.fechaEvento.compareTo(b.fechaEvento));
}
