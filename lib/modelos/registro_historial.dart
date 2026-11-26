import 'dart:convert';
import 'deteccion.dart';

class RegistroHistorial {
  final int? id;
  final String tipoAnalisis;
  final String rutaImagen;
  final String calidad;
  final int pajillas;
  final int particulas;
  final double confianzaPromedio;
  final DateTime fechaHora;
  final int? anchoImagen;
  final int? altoImagen;
  final String? deteccionesJson;
  final String? homogeneidadJson;
  final String? especialistaNombre;
  final String? especialistaOpinion;
  final String? especialistaRecomendacion;

  const RegistroHistorial({
    this.id,
    this.tipoAnalisis = 'deteccion',
    required this.rutaImagen,
    required this.calidad,
    required this.pajillas,
    required this.particulas,
    required this.confianzaPromedio,
    required this.fechaHora,
    this.anchoImagen,
    this.altoImagen,
    this.deteccionesJson,
    this.homogeneidadJson,
    this.especialistaNombre,
    this.especialistaOpinion,
    this.especialistaRecomendacion,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'tipo_analisis': tipoAnalisis,
        'ruta_imagen': rutaImagen,
        'calidad': calidad,
        'pajillas': pajillas,
        'particulas': particulas,
        'confianza_promedio': confianzaPromedio,
        'fecha_hora': fechaHora.toIso8601String(),
        'ancho_imagen': anchoImagen,
        'alto_imagen': altoImagen,
        'detecciones_json': deteccionesJson,
        'homogeneidad_json': homogeneidadJson,
        'especialista_nombre': especialistaNombre,
        'especialista_opinion': especialistaOpinion,
        'especialista_recomendacion': especialistaRecomendacion,
      };

  factory RegistroHistorial.fromMap(Map<String, dynamic> map) =>
      RegistroHistorial(
        id: map['id'] as int?,
        tipoAnalisis: map['tipo_analisis'] as String? ?? 'deteccion',
        rutaImagen: map['ruta_imagen'] as String,
        calidad: map['calidad'] as String,
        pajillas: map['pajillas'] as int,
        particulas: map['particulas'] as int,
        confianzaPromedio: (map['confianza_promedio'] as num).toDouble(),
        fechaHora: DateTime.parse(map['fecha_hora'] as String),
        anchoImagen: map['ancho_imagen'] as int?,
        altoImagen: map['alto_imagen'] as int?,
        deteccionesJson: map['detecciones_json'] as String?,
        homogeneidadJson: map['homogeneidad_json'] as String?,
        especialistaNombre: map['especialista_nombre'] as String?,
        especialistaOpinion: map['especialista_opinion'] as String?,
        especialistaRecomendacion: map['especialista_recomendacion'] as String?,
      );

  int get totalDetecciones => pajillas + particulas;

  List<Deteccion> get detecciones {
    if (deteccionesJson == null || deteccionesJson!.isEmpty) return [];
    final data = jsonDecode(deteccionesJson!) as List<dynamic>;
    return data
        .map((item) => Deteccion.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Map<String, dynamic> get homogeneidad {
    if (homogeneidadJson == null || homogeneidadJson!.isEmpty) return {};
    return jsonDecode(homogeneidadJson!) as Map<String, dynamic>;
  }
}
