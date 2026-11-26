import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import '../constantes/umbrales.dart';
import '../modelos/deteccion.dart';

class ResultadoDeteccionRaw {
  final List<Deteccion> detecciones;
  final int anchoOriginal;
  final int altoOriginal;

  const ResultadoDeteccionRaw({
    required this.detecciones,
    required this.anchoOriginal,
    required this.altoOriginal,
  });
}

class ServicioDeteccion {
  Interpreter? _interprete;
  List<String> _clases = ['pajilla', 'particula'];

  Future<void> inicializar() async {
    if (_interprete != null) return;

    final modelo = await rootBundle.load('assets/modelos/deteccion_float32.tflite');
    _interprete = Interpreter.fromBuffer(modelo.buffer.asUint8List());

    try {
      final etiquetas = await rootBundle.loadString('assets/modelos/labels.txt');
      _clases = etiquetas.split('\n').where((e) => e.trim().isNotEmpty).toList();
    } catch (_) {
      _clases = ['pajilla', 'particula'];
    }
  }

  Future<ResultadoDeteccionRaw> detectar(File imagen) async {
    if (_interprete == null) await inicializar();

    final bytes = await imagen.readAsBytes();
    final imagenDec = img.decodeImage(bytes);
    if (imagenDec == null) {
      return const ResultadoDeteccionRaw(detecciones: [], anchoOriginal: 640, altoOriginal: 640);
    }

    final anchoOriginal = imagenDec.width;
    final altoOriginal = imagenDec.height;

    final redimensionada = img.copyResize(imagenDec, width: Umbrales.tamanoEntrada, height: Umbrales.tamanoEntrada);

    final input = Float32List(1 * 3 * Umbrales.tamanoEntrada * Umbrales.tamanoEntrada);
    int idx = 0;
    for (int y = 0; y < Umbrales.tamanoEntrada; y++) {
      for (int x = 0; x < Umbrales.tamanoEntrada; x++) {
        final pixel = redimensionada.getPixel(x, y);
        input[idx++] = pixel.r / 255.0;
        input[idx++] = pixel.g / 255.0;
        input[idx++] = pixel.b / 255.0;
      }
    }

    final inputTensor = input.reshape([1, Umbrales.tamanoEntrada, Umbrales.tamanoEntrada, 3]);

    final outputTensor = _interprete!.getOutputTensors();
    final outputShape = outputTensor[0].shape;

    List<Deteccion> detecciones;

    if (outputShape.length == 3 && outputShape[2] <= 300 && outputShape[1] <= 300) {
      detecciones = _parsearFormatoNMS(inputTensor, outputShape);
    } else {
      detecciones = _parsearFormatoRaw(inputTensor, outputShape);
    }

    return ResultadoDeteccionRaw(
      detecciones: detecciones,
      anchoOriginal: anchoOriginal,
      altoOriginal: altoOriginal,
    );
  }

  List<Deteccion> _parsearFormatoNMS(List<dynamic> inputTensor, List<int> shape) {
    final maxDet = shape[1];
    final attrs = shape[2];

    final output = List.filled(1 * maxDet * attrs, 0.0).reshape([1, maxDet, attrs]);
    _interprete!.run(inputTensor, output);

    final raw = (output[0] as List)
        .map((fila) => List<double>.from(fila as List))
        .toList();
    final detecciones = <Deteccion>[];

    final numScores = attrs - 5;
    final formatoClassId = numScores == 1;

    for (final det in raw) {
      if (det.length < 6) continue;
      final confianza = det[4];
      if (confianza < Umbrales.confianzaMinima) continue;

      int claseIdx;
      if (formatoClassId) {
        claseIdx = det[5].round().clamp(0, _clases.length - 1);
      } else {
        claseIdx = 0;
        double maxScore = 0;
        for (int i = 5; i < det.length; i++) {
          if (det[i] > maxScore) {
            maxScore = det[i];
            claseIdx = i - 5;
          }
        }
      }

      final clase = claseIdx < _clases.length ? _clases[claseIdx] : 'desconocido';

      final x1 = _normalizarCoord(det[0]);
      final y1 = _normalizarCoord(det[1]);
      final x2 = _normalizarCoord(det[2]);
      final y2 = _normalizarCoord(det[3]);

      final left = x1 < x2 ? x1 : x2;
      final top = y1 < y2 ? y1 : y2;
      final w = (x2 - x1).abs();
      final h = (y2 - y1).abs();

      detecciones.add(Deteccion(
        clase: clase,
        confianza: confianza,
        boundingBox: Rect.fromLTWH(left, top, w, h),
      ));
    }

    return detecciones;
  }

  List<Deteccion> _parsearFormatoRaw(List<dynamic> inputTensor, List<int> shape) {
    final salidaTranspuesta = shape[1] > shape[2];
    final numAttrs = salidaTranspuesta ? shape[2] : shape[1];
    final numAnchors = salidaTranspuesta ? shape[1] : shape[2];

    final output = List.filled(1 * shape[1] * shape[2], 0.0).reshape([1, shape[1], shape[2]]);
    _interprete!.run(inputTensor, output);

    final raw = (output[0] as List)
        .map((fila) => List<double>.from(fila as List))
        .toList();
    final detecciones = <_DeteccionRaw>[];

    final numClases = numAttrs - 4;

    for (int i = 0; i < numAnchors; i++) {
      final cx = _normalizarCoord(_valorRaw(raw, salidaTranspuesta, i, 0));
      final cy = _normalizarCoord(_valorRaw(raw, salidaTranspuesta, i, 1));
      final w = _normalizarCoord(_valorRaw(raw, salidaTranspuesta, i, 2));
      final h = _normalizarCoord(_valorRaw(raw, salidaTranspuesta, i, 3));

      int mejorClase = 0;
      double mejorScore = 0;
      for (int c = 0; c < numClases; c++) {
        final score = _valorRaw(raw, salidaTranspuesta, i, 4 + c);
        if (score > mejorScore) {
          mejorScore = score;
          mejorClase = c;
        }
      }

      if (mejorScore < Umbrales.confianzaMinima) continue;

      final left = (cx - w / 2).clamp(0.0, 1.0);
      final top = (cy - h / 2).clamp(0.0, 1.0);

      detecciones.add(_DeteccionRaw(
        clase: mejorClase < _clases.length ? _clases[mejorClase] : 'desconocido',
        confianza: mejorScore,
        left: left,
        top: top,
        width: w.clamp(0.0, 1.0 - left),
        height: h.clamp(0.0, 1.0 - top),
      ));
    }

    detecciones.sort((a, b) => b.confianza.compareTo(a.confianza));

    final seleccionadas = <Deteccion>[];
    for (final det in detecciones) {
      bool suprimida = false;
      for (final sel in seleccionadas) {
        if (_calcularIoU(det.toRect(), sel.boundingBox) > 0.45) {
          suprimida = true;
          break;
        }
      }
      if (!suprimida) {
        seleccionadas.add(Deteccion(
          clase: det.clase,
          confianza: det.confianza,
          boundingBox: det.toRect(),
        ));
      }
    }

    return seleccionadas;
  }

  double _valorRaw(List<List<double>> raw, bool transpuesta, int anchor, int attr) =>
      transpuesta ? raw[anchor][attr] : raw[attr][anchor];

  double _normalizarCoord(double valor) =>
      (valor > 1.0 ? valor / Umbrales.tamanoEntrada : valor).clamp(0.0, 1.0);

  double _calcularIoU(Rect a, Rect b) {
    final x1 = a.left > b.left ? a.left : b.left;
    final y1 = a.top > b.top ? a.top : b.top;
    final x2 = a.right < b.right ? a.right : b.right;
    final y2 = a.bottom < b.bottom ? a.bottom : b.bottom;
    if (x2 <= x1 || y2 <= y1) return 0.0;
    final inter = (x2 - x1) * (y2 - y1);
    final union = a.width * a.height + b.width * b.height - inter;
    return union > 0 ? inter / union : 0.0;
  }

  void dispose() {
    _interprete?.close();
    _interprete = null;
  }
}

class _DeteccionRaw {
  final String clase;
  final double confianza;
  final double left;
  final double top;
  final double width;
  final double height;

  const _DeteccionRaw({required this.clase, required this.confianza, required this.left, required this.top, required this.width, required this.height});

  Rect toRect() => Rect.fromLTWH(left, top, width, height);
}
