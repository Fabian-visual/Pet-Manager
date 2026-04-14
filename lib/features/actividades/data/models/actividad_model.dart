import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'actividad_model.g.dart';

enum TipoActividad {
  comidaManana,
  comidaTarde,
  comidaNoche,
  paseo,
  medicacion,
  higiene,
  juego,
  agua,
  otro,
}

extension TipoActividadExtension on TipoActividad {
  String get dbValue {
    switch (this) {
      case TipoActividad.comidaManana: return 'comida_manana';
      case TipoActividad.comidaTarde:  return 'comida_tarde';
      case TipoActividad.comidaNoche:  return 'comida_noche';
      case TipoActividad.paseo:        return 'paseo';
      case TipoActividad.medicacion:   return 'medicacion';
      case TipoActividad.higiene:      return 'higiene';
      case TipoActividad.juego:        return 'juego';
      case TipoActividad.agua:         return 'agua';
      case TipoActividad.otro:         return 'otro';
    }
  }

  String get emoji {
    switch (this) {
      case TipoActividad.comidaManana: return '🌅';
      case TipoActividad.comidaTarde:  return '🍽️';
      case TipoActividad.comidaNoche:  return '🌙';
      case TipoActividad.paseo:        return '🦮';
      case TipoActividad.medicacion:   return '💊';
      case TipoActividad.higiene:      return '🛁';
      case TipoActividad.juego:        return '🎾';
      case TipoActividad.agua:         return '💧';
      case TipoActividad.otro:         return '📌';
    }
  }

  String get label {
    switch (this) {
      case TipoActividad.comidaManana: return 'Desayuno';
      case TipoActividad.comidaTarde:  return 'Almuerzo';
      case TipoActividad.comidaNoche:  return 'Cena';
      case TipoActividad.paseo:        return 'Paseo';
      case TipoActividad.medicacion:   return 'Medicación';
      case TipoActividad.higiene:      return 'Higiene';
      case TipoActividad.juego:        return 'Juego';
      case TipoActividad.agua:         return 'Agua';
      case TipoActividad.otro:         return 'Otro';
    }
  }
}

@JsonSerializable()
class ActividadModel extends Equatable {
  final String id;
  @JsonKey(name: 'mascota_id')
  final String mascotaId;
  @JsonKey(name: 'usuario_id')
  final String usuarioId;
  @JsonKey(name: 'tipo_actividad')
  final String tipoActividad;
  final String? notas;
  final DateTime timestamp;
  @JsonKey(name: 'fecha_local')
  final String fechaLocal;

  const ActividadModel({
    required this.id,
    required this.mascotaId,
    required this.usuarioId,
    required this.tipoActividad,
    this.notas,
    required this.timestamp,
    required this.fechaLocal,
  });

  TipoActividad get tipoEnum {
    return TipoActividad.values.firstWhere(
      (t) => t.dbValue == tipoActividad,
      orElse: () => TipoActividad.otro,
    );
  }

  factory ActividadModel.fromJson(Map<String, dynamic> json) =>
      _$ActividadModelFromJson(json);

  Map<String, dynamic> toJson() => _$ActividadModelToJson(this);

  @override
  List<Object?> get props => [id, mascotaId, tipoActividad, fechaLocal];
}
