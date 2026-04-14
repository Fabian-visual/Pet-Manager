import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'historial_model.g.dart';

enum TipoRegistro {
  vacuna,
  desparasitacion,
  antipulgas,
  consultaVeterinaria,
  cirugia,
  alergia,
  peso,
  notaGeneral,
}

extension TipoRegistroExtension on TipoRegistro {
  String get dbValue {
    switch (this) {
      case TipoRegistro.vacuna:               return 'vacuna';
      case TipoRegistro.desparasitacion:      return 'desparasitacion';
      case TipoRegistro.antipulgas:           return 'antipulgas';
      case TipoRegistro.consultaVeterinaria:  return 'consulta_veterinaria';
      case TipoRegistro.cirugia:              return 'cirugia';
      case TipoRegistro.alergia:              return 'alergia';
      case TipoRegistro.peso:                 return 'peso';
      case TipoRegistro.notaGeneral:          return 'nota_general';
    }
  }

  String get label {
    switch (this) {
      case TipoRegistro.vacuna:               return 'Vacuna';
      case TipoRegistro.desparasitacion:      return 'Desparasitación';
      case TipoRegistro.antipulgas:           return 'Antipulgas';
      case TipoRegistro.consultaVeterinaria:  return 'Consulta veterinaria';
      case TipoRegistro.cirugia:              return 'Cirugía';
      case TipoRegistro.alergia:              return 'Alergia';
      case TipoRegistro.peso:                 return 'Registro de peso';
      case TipoRegistro.notaGeneral:          return 'Nota general';
    }
  }

  String get emoji {
    switch (this) {
      case TipoRegistro.vacuna:               return '💉';
      case TipoRegistro.desparasitacion:      return '🪱';
      case TipoRegistro.antipulgas:           return '🦟';
      case TipoRegistro.consultaVeterinaria:  return '🏥';
      case TipoRegistro.cirugia:              return '🔬';
      case TipoRegistro.alergia:              return '⚠️';
      case TipoRegistro.peso:                 return '⚖️';
      case TipoRegistro.notaGeneral:          return '📝';
    }
  }
}

@JsonSerializable()
class HistorialModel extends Equatable {
  final String id;
  @JsonKey(name: 'mascota_id')
  final String mascotaId;
  @JsonKey(name: 'registrado_por')
  final String registradoPor;
  @JsonKey(name: 'tipo_registro')
  final String tipoRegistro;
  final String titulo;
  final String? descripcion;
  @JsonKey(name: 'fecha_evento')
  final DateTime fechaEvento;
  @JsonKey(name: 'proxima_fecha')
  final DateTime? proximaFecha;
  @JsonKey(name: 'datos_extra')
  final Map<String, dynamic> datosExtra;
  @JsonKey(name: 'archivo_url')
  final String? archivoUrl;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? mascotaNombre;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? mascotaFotoUrl;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? mascotaEspecie;

  const HistorialModel({
    required this.id,
    required this.mascotaId,
    required this.registradoPor,
    required this.tipoRegistro,
    required this.titulo,
    this.descripcion,
    required this.fechaEvento,
    this.proximaFecha,
    this.datosExtra = const {},
    this.archivoUrl,
    required this.createdAt,
    this.mascotaNombre,
    this.mascotaFotoUrl,
    this.mascotaEspecie,
  });

  TipoRegistro get tipoEnum {
    switch (tipoRegistro) {
      case 'vacuna':               return TipoRegistro.vacuna;
      case 'desparasitacion':      return TipoRegistro.desparasitacion;
      case 'antipulgas':           return TipoRegistro.antipulgas;
      case 'consulta_veterinaria': return TipoRegistro.consultaVeterinaria;
      case 'cirugia':              return TipoRegistro.cirugia;
      case 'alergia':              return TipoRegistro.alergia;
      case 'peso':                 return TipoRegistro.peso;
      default:                     return TipoRegistro.notaGeneral;
    }
  }

  bool get tieneAlertaPendiente {
    if (proximaFecha == null) return false;
    return proximaFecha!.isAfter(DateTime.now());
  }

  int? get diasRestantes {
    if (proximaFecha == null) return null;
    return proximaFecha!.difference(DateTime.now()).inDays;
  }

  double? get pesoKg => datosExtra['peso_kg'] as double?;
  String? get veterinario => datosExtra['veterinario'] as String?;
  String? get alergiaA => datosExtra['alergia_a'] as String?;

  factory HistorialModel.fromJson(Map<String, dynamic> json) {
    
    final mascotaJoin = json['mis_mascotas'] as Map<String, dynamic>?;

    final base = _$HistorialModelFromJson(json);
    return HistorialModel(
      id: base.id,
      mascotaId: base.mascotaId,
      registradoPor: base.registradoPor,
      tipoRegistro: base.tipoRegistro,
      titulo: base.titulo,
      descripcion: base.descripcion,
      fechaEvento: base.fechaEvento,
      proximaFecha: base.proximaFecha,
      datosExtra: base.datosExtra,
      archivoUrl: base.archivoUrl,
      createdAt: base.createdAt,
      
      mascotaNombre: mascotaJoin?['nombre'] as String?,
      mascotaFotoUrl: mascotaJoin?['foto_url'] as String?,
      mascotaEspecie: mascotaJoin?['especie'] as String?,
    );
  }

  Map<String, dynamic> toJson() => _$HistorialModelToJson(this);

  @override
  List<Object?> get props => [id, mascotaId, tipoRegistro, fechaEvento];
}
