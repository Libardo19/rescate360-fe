import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';

/// CentroAyudaOut de GET /centros-ayuda (albergues, comedores, puestos médicos y centros de acopio).
class CentroAyudaModel {
  final String id;
  final String nombre;
  final String tipo;
  final String estado;
  final String? direccion;
  final String? recursos;
  final double lat;
  final double lng;

  /// Metros hasta el usuario. Solo llega si se pidió la lista con su posición.
  final double? distanciaM;

  const CentroAyudaModel({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.estado,
    required this.lat,
    required this.lng,
    this.direccion,
    this.recursos,
    this.distanciaM,
  });

  factory CentroAyudaModel.fromJson(Map<String, dynamic> json) {
    final ubicacion = json['ubicacion'] as Map<String, dynamic>;
    return CentroAyudaModel(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      tipo: json['tipo'] as String,
      estado: json['estado'] as String,
      direccion: json['direccion'] as String?,
      recursos: json['recursos_disponibles'] as String?,
      lat: (ubicacion['lat'] as num).toDouble(),
      lng: (ubicacion['lng'] as num).toDouble(),
      distanciaM: (json['distancia_m'] as num?)?.toDouble(),
    );
  }

  bool get activo => estado == 'activo';

  String get tipoEtiqueta => switch (tipo) {
        'albergue' => 'Albergue',
        'comedor' => 'Comedor',
        'puesto_medico' => 'Puesto médico',
        'centro_acopio' => 'Centro de acopio',
        _ => tipo,
      };

  IconData get icono => switch (tipo) {
        'albergue' => Icons.home_outlined,
        'comedor' => Icons.restaurant_outlined,
        'puesto_medico' => Icons.local_hospital_outlined,
        _ => Icons.inventory_2_outlined,
      };

  Color get color => switch (tipo) {
        'albergue' => AppColors.success,
        'comedor' => AppColors.warning,
        'puesto_medico' => AppColors.danger,
        _ => AppColors.info,
      };

  /// "850 m" o "2.4 km"; null si no se conoce la posición del usuario.
  String? get distanciaTexto {
    final d = distanciaM;
    if (d == null) return null;
    return d < 1000 ? '${d.round()} m' : '${(d / 1000).toStringAsFixed(1)} km';
  }
}
