import '../constantes/umbrales.dart';
import '../modelos/deteccion.dart';
import '../modelos/tipo_calidad.dart';

class EvaluadorCalidad {
  EvaluadorCalidad._();

  static TipoCalidad evaluar(List<Deteccion> detecciones) {
    final totalImperfecciones = detecciones.where(_esImperfeccion).length;

    if (totalImperfecciones > Umbrales.imperfeccionesObservada) {
      return TipoCalidad.noApta;
    }

    if (totalImperfecciones > Umbrales.imperfeccionesApta) {
      return TipoCalidad.observada;
    }

    return TipoCalidad.apta;
  }

  static bool _esImperfeccion(Deteccion deteccion) {
    final clase = _normalizarClase(deteccion.clase);
    return clase == 'pajilla' || clase == 'particula';
  }

  static String _normalizarClase(String clase) {
    return clase
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u');
  }
}
