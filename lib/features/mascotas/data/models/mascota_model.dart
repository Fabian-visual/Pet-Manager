import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'mascota_model.g.dart';

enum Especie { perro, gato, conejo, ave, reptil, otro }

extension EspecieExtension on Especie {
  String get emoji {
    switch (this) {
      case Especie.perro:   return '🐶';
      case Especie.gato:    return '🐱';
      case Especie.conejo:  return '🐰';
      case Especie.ave:     return '🐦';
      case Especie.reptil:  return '🦎';
      case Especie.otro:    return '🐾';
    }
  }

  String get label {
    switch (this) {
      case Especie.perro:   return 'Perro';
      case Especie.gato:    return 'Gato';
      case Especie.conejo:  return 'Conejo';
      case Especie.ave:     return 'Ave';
      case Especie.reptil:  return 'Reptil';
      case Especie.otro:    return 'Otro';
    }
  }
}

@JsonSerializable()
class MascotaModel extends Equatable {
  final String id;
  @JsonKey(name: 'familia_id')
  final String familiaId;
  @JsonKey(name: 'owner_id')
  final String ownerId;
  final String nombre;
  final String especie;
  final String? raza;
  @JsonKey(name: 'fecha_nacimiento')
  final DateTime? fechaNacimiento;
  final String? sexo;
  final String? color;
  @JsonKey(name: 'foto_url')
  final String? fotoUrl;
  final String? microchip;
  @JsonKey(name: 'es_adoptado')
  final bool esAdoptado;
  @JsonKey(name: 'contacto_emergencia')
  final String? contactoEmergencia;
  @JsonKey(name: 'qr_slug')
  final String? qrSlug;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  const MascotaModel({
    required this.id,
    required this.familiaId,
    required this.ownerId,
    required this.nombre,
    required this.especie,
    this.raza,
    this.fechaNacimiento,
    this.sexo,
    this.color,
    this.fotoUrl,
    this.microchip,
    this.esAdoptado = false,
    this.contactoEmergencia,
    this.qrSlug,
    required this.createdAt,
  });

  String get edadTexto {
    if (fechaNacimiento == null) return 'Edad desconocida';
    final now = DateTime.now();
    final years = now.year - fechaNacimiento!.year;
    final months = now.month - fechaNacimiento!.month;
    final totalMonths = years * 12 + months;
    if (totalMonths < 1) return 'Recién nacido';
    if (totalMonths < 12) return '$totalMonths ${totalMonths == 1 ? "mes" : "meses"}';
    final y = totalMonths ~/ 12;
    final m = totalMonths % 12;
    final yearStr = '$y ${y == 1 ? "año" : "años"}';
    if (m == 0) return yearStr;
    return '$yearStr y $m ${m == 1 ? "mes" : "meses"}';
  }

  Especie get especieEnum {
    return Especie.values.firstWhere(
      (e) => e.name == especie,
      orElse: () => Especie.otro,
    );
  }

  factory MascotaModel.fromJson(Map<String, dynamic> json) =>
      _$MascotaModelFromJson(json);

  Map<String, dynamic> toJson() => _$MascotaModelToJson(this);

  MascotaModel copyWith({
    String? nombre,
    String? raza,
    DateTime? fechaNacimiento,
    String? sexo,
    String? color,
    String? fotoUrl,
    String? microchip,
    bool? esAdoptado,
    String? contactoEmergencia,
  }) {
    return MascotaModel(
      id: id,
      familiaId: familiaId,
      ownerId: ownerId,
      nombre: nombre ?? this.nombre,
      especie: especie,
      raza: raza ?? this.raza,
      fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
      sexo: sexo ?? this.sexo,
      color: color ?? this.color,
      fotoUrl: fotoUrl ?? this.fotoUrl,
      microchip: microchip ?? this.microchip,
      esAdoptado: esAdoptado ?? this.esAdoptado,
      contactoEmergencia: contactoEmergencia ?? this.contactoEmergencia,
      qrSlug: qrSlug,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [id, nombre, especie, raza, fechaNacimiento];
}
