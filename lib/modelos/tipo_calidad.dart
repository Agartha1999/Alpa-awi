import 'package:flutter/material.dart';
import '../constantes/colores.dart';

/// Resultado de la evaluación de calidad de la muestra
enum TipoCalidad { apta, observada, noApta }

extension TipoCalidadExt on TipoCalidad {
  String get etiqueta {
    switch (this) {
      case TipoCalidad.apta:      return 'APTA';
      case TipoCalidad.observada: return 'OBSERVADA';
      case TipoCalidad.noApta:    return 'NO APTA';
    }
  }

  String get descripcion {
    switch (this) {
      case TipoCalidad.apta:
        return 'La muestra cumple todos los estándares de calidad para exportación.';
      case TipoCalidad.observada:
        return 'La muestra requiere revisión. Nivel de impurezas en rango límite.';
      case TipoCalidad.noApta:
        return 'La muestra no cumple los estándares. Exceso de impurezas detectado.';
    }
  }

  Color get color {
    switch (this) {
      case TipoCalidad.apta:      return Colores.apta;
      case TipoCalidad.observada: return Colores.observada;
      case TipoCalidad.noApta:    return Colores.noApta;
    }
  }

  Color get colorFondo {
    switch (this) {
      case TipoCalidad.apta:      return Colores.aptaBg;
      case TipoCalidad.observada: return Colores.observadaBg;
      case TipoCalidad.noApta:    return Colores.noAptaBg;
    }
  }

  String get icono {
    switch (this) {
      case TipoCalidad.apta:      return '✓';
      case TipoCalidad.observada: return '⚠';
      case TipoCalidad.noApta:    return '✗';
    }
  }
}
