import 'package:flutter/material.dart';
import '../constantes/colores.dart';

class Deteccion {
  final String clase;
  final double confianza;
  final Rect boundingBox;

  const Deteccion({
    required this.clase,
    required this.confianza,
    required this.boundingBox,
  });

  Map<String, dynamic> toJson() => {
        'clase': clase,
        'confianza': confianza,
        'left': boundingBox.left,
        'top': boundingBox.top,
        'width': boundingBox.width,
        'height': boundingBox.height,
      };

  factory Deteccion.fromJson(Map<String, dynamic> json) => Deteccion(
        clase: json['clase'] as String,
        confianza: (json['confianza'] as num).toDouble(),
        boundingBox: Rect.fromLTWH(
          (json['left'] as num).toDouble(),
          (json['top'] as num).toDouble(),
          (json['width'] as num).toDouble(),
          (json['height'] as num).toDouble(),
        ),
      );

  Color get color {
    switch (clase.toLowerCase()) {
      case 'pajilla':   return Colores.colorPajilla;
      case 'particula': return Colores.colorParticula;
      default:          return Colores.azulBrillo;
    }
  }

  String get etiqueta =>
      '${clase[0].toUpperCase()}${clase.substring(1)} ${(confianza * 100).toStringAsFixed(0)}%';

  @override
  String toString() => 'Deteccion($clase, conf=${confianza.toStringAsFixed(2)}, box=$boundingBox)';
}
