import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../modelos/resultado_analisis.dart';
import '../modelos/registro_historial.dart';
import 'evaluador_calidad.dart';
import 'base_datos_servicio.dart';
import 'servicio_deteccion.dart';
import 'servicio_homogeneidad.dart';

class ProveedorAnalisis extends ChangeNotifier {
  final _db = BaseDatosServicio();
  final _servicioDet = ServicioDeteccion();
  final _servicioHomog = ServicioHomogeneidad();

  ResultadoAnalisis? _ultimoResultado;
  ResultadoHomogeneidad? _ultimaHomogeneidad;
  Float32List? _ultimaMascaraVelo;
  Float32List? _ultimaGrisRoi;
  bool _analizando = false;
  String? _mensajeError;
  String _mensajeProgreso = 'Procesando…';

  ResultadoAnalisis? get ultimoResultado => _ultimoResultado;
  ResultadoHomogeneidad? get ultimaHomogeneidad => _ultimaHomogeneidad;
  Float32List? get ultimaMascaraVelo => _ultimaMascaraVelo;
  Float32List? get ultimaGrisRoi => _ultimaGrisRoi;
  bool get analizando => _analizando;
  String? get mensajeError => _mensajeError;
  String get mensajeProgreso => _mensajeProgreso;

  Future<ResultadoAnalisis?> analizarDeteccion(File imagen) async {
    _analizando = true;
    _mensajeError = null;
    _mensajeProgreso = 'Detectando partículas y pajillas…';
    notifyListeners();

    try {
      await _servicioDet.inicializar();
      final raw = await _servicioDet.detectar(imagen);
      final calidad = EvaluadorCalidad.evaluar(raw.detecciones);

      final resultado = ResultadoAnalisis(
        imagen: imagen,
        detecciones: raw.detecciones,
        calidad: calidad,
        fechaHora: DateTime.now(),
        anchoImagen: raw.anchoOriginal,
        altoImagen: raw.altoOriginal,
      );

      _ultimoResultado = resultado;

      final rutaImagen = await _db.copiarImagen(imagen);
      await _db.guardar(RegistroHistorial(
        tipoAnalisis: 'deteccion',
        rutaImagen: rutaImagen,
        calidad: calidad.name,
        pajillas: resultado.totalPajillas,
        particulas: resultado.totalParticulas,
        confianzaPromedio: resultado.confianzaPromedio,
        fechaHora: resultado.fechaHora,
        anchoImagen: resultado.anchoImagen,
        altoImagen: resultado.altoImagen,
        deteccionesJson: jsonEncode(
          resultado.detecciones.map((d) => d.toJson()).toList(),
        ),
      ));

      return resultado;
    } catch (e) {
      _mensajeError = 'Error en detección: $e';
      return null;
    } finally {
      _analizando = false;
      notifyListeners();
    }
  }

  Future<ResultadoHomogeneidad?> analizarHomogeneidad(File imagen) async {
    _analizando = true;
    _mensajeError = null;
    _mensajeProgreso = 'Analizando homogeneidad…';
    notifyListeners();

    try {
      await _servicioHomog.inicializar();
      _mensajeProgreso = 'Segmentando velo…';
      notifyListeners();

      final resultado = await _servicioHomog.analizar(imagen);
      _ultimaHomogeneidad = resultado;
      _ultimaMascaraVelo = _servicioHomog.ultimaMascara;
      _ultimaGrisRoi = _servicioHomog.ultimaGrisRoi;

      if (resultado != null) {
        final rutaImagen = await _db.copiarImagen(imagen);
        await _db.guardar(RegistroHistorial(
          tipoAnalisis: 'homogeneidad',
          rutaImagen: rutaImagen,
          calidad: resultado.decision,
          pajillas: 0,
          particulas: 0,
          confianzaPromedio: 0,
          fechaHora: DateTime.now(),
          anchoImagen: 640,
          altoImagen: 640,
          homogeneidadJson: jsonEncode({
            'decision': resultado.decision,
            'metodo1': resultado.metodo1,
            'metodo2': resultado.metodo2,
            'metodo3': resultado.metodo3,
            'metodo4': resultado.metodo4,
            'cv1': resultado.cv1,
            'entropia1': resultado.entropia1,
            'cv2': resultado.cv2,
            'homogeneidad3': resultado.homogeneidad3,
            'cv4': resultado.cv4,
            'votosAlta': resultado.votosAlta,
            'votosMedia': resultado.votosMedia,
            'votosBaja': resultado.votosBaja,
          }),
        ));
      }

      return resultado;
    } catch (e) {
      _mensajeError = 'Error en homogeneidad: $e';
      return null;
    } finally {
      _analizando = false;
      notifyListeners();
    }
  }

  void limpiarResultado() {
    _ultimoResultado = null;
    _ultimaHomogeneidad = null;
    _ultimaMascaraVelo = null;
    _ultimaGrisRoi = null;
    _mensajeError = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _servicioDet.dispose();
    _servicioHomog.dispose();
    super.dispose();
  }
}
