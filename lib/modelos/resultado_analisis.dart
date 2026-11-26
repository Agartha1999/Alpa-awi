import 'dart:io';
import 'deteccion.dart';
import 'tipo_calidad.dart';

class ResultadoAnalisis {
  final File imagen;
  final List<Deteccion> detecciones;
  final TipoCalidad calidad;
  final DateTime fechaHora;
  final int anchoImagen;
  final int altoImagen;

  const ResultadoAnalisis({
    required this.imagen,
    required this.detecciones,
    required this.calidad,
    required this.fechaHora,
    required this.anchoImagen,
    required this.altoImagen,
  });

  int get totalPajillas =>
      detecciones.where((d) => d.clase == 'pajilla').length;

  int get totalParticulas =>
      detecciones.where((d) => d.clase == 'particula' || d.clase == 'partícula').length;

  int get totalDetecciones => detecciones.length;

  double get confianzaPromedio {
    if (detecciones.isEmpty) return 0.0;
    return detecciones.map((d) => d.confianza).reduce((a, b) => a + b) /
        detecciones.length;
  }
}
