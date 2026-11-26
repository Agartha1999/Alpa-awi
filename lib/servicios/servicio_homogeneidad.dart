import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class ResultadoHomogeneidad {
  final String decision;
  final String metodo1;
  final String metodo2;
  final String metodo3;
  final String metodo4;
  final double cv1;
  final double entropia1;
  final double cv2;
  final double homogeneidad3;
  final double cv4;
  final int votosAlta;
  final int votosMedia;
  final int votosBaja;

  const ResultadoHomogeneidad({
    required this.decision,
    required this.metodo1,
    required this.metodo2,
    required this.metodo3,
    required this.metodo4,
    required this.cv1,
    required this.entropia1,
    required this.cv2,
    required this.homogeneidad3,
    required this.cv4,
    required this.votosAlta,
    required this.votosMedia,
    required this.votosBaja,
  });
}

class ServicioHomogeneidad {
  Interpreter? _interprete;
  Float32List? ultimaMascara;
  Float32List? ultimaGrisRoi;
  Float32List? ultimaGrisOriginal;

  Future<void> inicializar() async {
    if (_interprete != null) return;

    final modelo = await rootBundle.load('assets/modelos/homogeneidad_float32.tflite');
    final bytes = modelo.buffer.asUint8List();

    _interprete = Interpreter.fromBuffer(bytes);
  }

  Future<ResultadoHomogeneidad?> analizar(File imagen) async {
    if (_interprete == null) await inicializar();

    final bytes = await imagen.readAsBytes();
    final imagenDec = img.decodeImage(bytes);
    if (imagenDec == null) return null;

    final redimensionada = img.copyResize(imagenDec, width: 640, height: 640);

    final gris = _aGris(redimensionada);

    Float32List mascaraVelo;
    try {
      mascaraVelo = await _segmentarVelo(redimensionada, gris);
    } catch (_) {
      mascaraVelo = _segmentarConOtsu(gris);
    }

    final roiGris = _aplicarMascara(gris, mascaraVelo);

    ultimaMascara = mascaraVelo;
    ultimaGrisRoi = roiGris;
    ultimaGrisOriginal = gris;

    final m1 = _metodo1IntensidadEntropia(gris, mascaraVelo);
    final m2 = _metodo2PerfilVelo(mascaraVelo);
    final m3 = _metodo3GLCM(roiGris, mascaraVelo);
    final m4 = _metodo4Bloques(roiGris, mascaraVelo);

    final votos = _votarFinal(m1['clase'] as String, m2['clase'] as String, m3['clase'] as String, m4['clase'] as String);

    return ResultadoHomogeneidad(
      decision: votos['decision'] as String,
      metodo1: m1['clase'] as String,
      metodo2: m2['clase'] as String,
      metodo3: m3['clase'] as String,
      metodo4: m4['clase'] as String,
      cv1: m1['cv'] as double,
      entropia1: m1['entropia'] as double,
      cv2: m2['cv'] as double,
      homogeneidad3: m3['homogeneidad'] as double,
      cv4: m4['cv'] as double,
      votosAlta: votos['altas'] as int,
      votosMedia: votos['medias'] as int,
      votosBaja: votos['bajas'] as int,
    );
  }

  Future<Float32List> _segmentarVelo(img.Image imagen, Float32List gris) async {
    final outputTensors = _interprete!.getOutputTensors();

    if (outputTensors.length == 1) {
      final shape = List<int>.from(outputTensors[0].shape as List);
      final resultado = await _segmentarMascaraDirecta(imagen, shape);
      if (resultado != null) return _limpiarMascara(resultado);
    }

    if (outputTensors.length >= 2) {
      final resultado = await _segmentarConTFLite(imagen, outputTensors);
      if (resultado != null) return _limpiarMascara(resultado);
    }

    return _limpiarMascara(_segmentarConOtsu(gris));
  }

  Future<Float32List?> _segmentarMascaraDirecta(img.Image imagen, List<int> shape) async {
    if (shape.length < 2) return null;

    final inputTensor = _crearInputTensor(imagen);
    final output = List.filled(shape.reduce((a, b) => a * b), 0.0).reshape(shape);
    _interprete!.run(inputTensor, output);

    int maskH;
    int maskW;
    double Function(int y, int x) leer;

    if (shape.length == 4) {
      final nhwc = shape[3] <= 8 && shape[1] > 8;
      if (nhwc) {
        maskH = shape[1];
        maskW = shape[2];
        final canales = shape[3];
        final canal = canales > 1 ? 1 : 0;
        leer = (y, x) => _comoDouble(((output[0] as List)[y] as List)[x][canal]);
      } else {
        final canales = shape[1];
        final canal = canales > 1 ? 1 : 0;
        maskH = shape[2];
        maskW = shape[3];
        leer = (y, x) => _comoDouble((((output[0] as List)[canal] as List)[y] as List)[x]);
      }
    } else if (shape.length == 3) {
      maskH = shape[1];
      maskW = shape[2];
      leer = (y, x) => _comoDouble(((output[0] as List)[y] as List)[x]);
    } else {
      maskH = shape[0];
      maskW = shape[1];
      leer = (y, x) => _comoDouble((output[y] as List)[x]);
    }

    final mask = Float32List(640 * 640);
    final scaleY = 640 / maskH;
    final scaleX = 640 / maskW;
    for (int y = 0; y < 640; y++) {
      for (int x = 0; x < 640; x++) {
        final sy = (y / scaleY).floor().clamp(0, maskH - 1);
        final sx = (x / scaleX).floor().clamp(0, maskW - 1);
        final prob = _probabilidadMascara(leer(sy, sx));
        mask[y * 640 + x] = prob > 0.5 ? 1.0 : 0.0;
      }
    }

    return mask;
  }

  Future<Float32List?> _segmentarConTFLite(img.Image imagen, List<dynamic> tensors) async {
    final shape0 = List<int>.from(tensors[0].shape as List);
    final shape1 = List<int>.from(tensors[1].shape as List);

    final h = 640;
    final w = 640;

    final inputTensor = _crearInputTensor(imagen);

    final salidaTranspuesta = shape0[1] > shape0[2];
    final numAttrs = salidaTranspuesta ? shape0[2] : shape0[1];
    final numAnchors = salidaTranspuesta ? shape0[1] : shape0[2];

    final protosNhwc = shape1.length == 4 && shape1[3] <= 256;
    final numProtos = protosNhwc ? shape1[3] : shape1[1];
    final maskH = protosNhwc ? shape1[1] : shape1[2];
    final maskW = protosNhwc ? shape1[2] : shape1[3];

    try {
      final output0 = List.filled(1 * shape0[1] * shape0[2], 0.0).reshape([1, shape0[1], shape0[2]]);
      final output1 = List.filled(1 * shape1[1] * shape1[2] * shape1[3], 0.0).reshape([1, shape1[1], shape1[2], shape1[3]]);
      _interprete!.runForMultipleInputs([inputTensor], {0: output0, 1: output1});

      final detRaw = (output0[0] as List)
          .map((fila) => List<double>.from(fila as List))
          .toList();
      final protos = (output1[0] as List)
          .map(
            (plano) => (plano as List)
                .map((fila) => List<double>.from(fila as List))
                .toList(),
          )
          .toList();

      final numClases = numAttrs - 4 - numProtos;
      if (numClases < 1) return null;

      int bestIdx = -1;
      double bestScore = 0.25;
      for (int i = 0; i < numAnchors; i++) {
        double maxCls = 0;
        for (int c = 0; c < numClases; c++) {
          final s = _valorDeteccion(detRaw, salidaTranspuesta, i, 4 + c);
          if (s > maxCls) maxCls = s;
        }
        if (maxCls > bestScore) {
          bestScore = maxCls;
          bestIdx = i;
        }
      }

      final maskCoeffStart = 4 + numClases;
      final List<double> maskCoeffs;
      if (bestIdx >= 0) {
        maskCoeffs = List.generate(
          numProtos,
          (c) => _valorDeteccion(detRaw, salidaTranspuesta, bestIdx, maskCoeffStart + c),
        );
      } else {
        maskCoeffs = List.filled(numProtos, 1.0 / numProtos);
      }

      final maskSmall = Float32List(maskH * maskW);
      for (int y = 0; y < maskH; y++) {
        for (int x = 0; x < maskW; x++) {
          double val = 0;
          for (int c = 0; c < numProtos; c++) {
            val += maskCoeffs[c] * _valorProto(protos, protosNhwc, y, x, c);
          }
          maskSmall[y * maskW + x] = 1.0 / (1.0 + exp(-val));
        }
      }

      final scaleY = h / maskH;
      final scaleX = w / maskW;

      final mask = Float32List(h * w);
      for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
          final sy = (y / scaleY).floor().clamp(0, maskH - 1);
          final sx = (x / scaleX).floor().clamp(0, maskW - 1);
          mask[y * w + x] = maskSmall[sy * maskW + sx] > 0.5 ? 1.0 : 0.0;
        }
      }

      return mask;
    } catch (_) {
      return null;
    }
  }

  double _valorDeteccion(
    List<List<double>> raw,
    bool transpuesta,
    int anchor,
    int attr,
  ) =>
      transpuesta ? raw[anchor][attr] : raw[attr][anchor];

  double _valorProto(
    List<List<List<double>>> protos,
    bool nhwc,
    int y,
    int x,
    int canal,
  ) =>
      nhwc ? protos[y][x][canal] : protos[canal][y][x];

  List<dynamic> _crearInputTensor(img.Image imagen) {
    const h = 640;
    const w = 640;
    final input = Float32List(1 * 3 * h * w);
    int idx = 0;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final pixel = imagen.getPixel(x, y);
        input[idx++] = pixel.r / 255.0;
        input[idx++] = pixel.g / 255.0;
        input[idx++] = pixel.b / 255.0;
      }
    }
    return input.reshape([1, h, w, 3]);
  }

  double _probabilidadMascara(double valor) {
    if (valor >= 0 && valor <= 1) return valor;
    return 1.0 / (1.0 + exp(-valor));
  }

  double _comoDouble(dynamic valor) => (valor as num).toDouble();

  Float32List _limpiarMascara(Float32List mascara) {
    final suavizada = _filtroMayoria(mascara, minimoVecinos: 4);
    final cerrada = _erosionar(_dilatar(suavizada));
    final principal = _componentePrincipal(cerrada);
    return principal ?? mascara;
  }

  Float32List _filtroMayoria(
    Float32List mascara, {
    required int minimoVecinos,
  }) {
    const w = 640;
    const h = 640;
    final salida = Float32List(w * h);

    for (int y = 1; y < h - 1; y++) {
      for (int x = 1; x < w - 1; x++) {
        int vecinos = 0;
        for (int dy = -1; dy <= 1; dy++) {
          for (int dx = -1; dx <= 1; dx++) {
            if (mascara[(y + dy) * w + x + dx] > 0.5) vecinos++;
          }
        }
        salida[y * w + x] = vecinos >= minimoVecinos ? 1.0 : 0.0;
      }
    }

    return salida;
  }

  Float32List _dilatar(Float32List mascara) {
    const w = 640;
    const h = 640;
    final salida = Float32List(w * h);

    for (int y = 1; y < h - 1; y++) {
      for (int x = 1; x < w - 1; x++) {
        bool activo = false;
        for (int dy = -1; dy <= 1 && !activo; dy++) {
          for (int dx = -1; dx <= 1; dx++) {
            if (mascara[(y + dy) * w + x + dx] > 0.5) {
              activo = true;
              break;
            }
          }
        }
        salida[y * w + x] = activo ? 1.0 : 0.0;
      }
    }

    return salida;
  }

  Float32List _erosionar(Float32List mascara) {
    const w = 640;
    const h = 640;
    final salida = Float32List(w * h);

    for (int y = 1; y < h - 1; y++) {
      for (int x = 1; x < w - 1; x++) {
        bool activo = true;
        for (int dy = -1; dy <= 1 && activo; dy++) {
          for (int dx = -1; dx <= 1; dx++) {
            if (mascara[(y + dy) * w + x + dx] <= 0.5) {
              activo = false;
              break;
            }
          }
        }
        salida[y * w + x] = activo ? 1.0 : 0.0;
      }
    }

    return salida;
  }

  Float32List? _componentePrincipal(Float32List mascara) {
    const w = 640;
    const h = 640;
    final labels = Int32List(w * h);
    final cola = Int32List(w * h);
    int etiqueta = 0;
    int mejorEtiqueta = 0;
    int mejorTamano = 0;

    for (int i = 0; i < mascara.length; i++) {
      if (mascara[i] <= 0.5 || labels[i] != 0) continue;

      etiqueta++;
      int inicio = 0;
      int fin = 0;
      int cuenta = 0;
      labels[i] = etiqueta;
      cola[fin++] = i;

      while (inicio < fin) {
        final actual = cola[inicio++];
        cuenta++;
        final x = actual % w;
        final y = actual ~/ w;

        if (x > 0) {
          fin = _visitarVecino(mascara, labels, cola, fin, actual - 1, etiqueta);
        }
        if (x < w - 1) {
          fin = _visitarVecino(mascara, labels, cola, fin, actual + 1, etiqueta);
        }
        if (y > 0) {
          fin = _visitarVecino(mascara, labels, cola, fin, actual - w, etiqueta);
        }
        if (y < h - 1) {
          fin = _visitarVecino(mascara, labels, cola, fin, actual + w, etiqueta);
        }
      }

      if (cuenta > mejorTamano) {
        mejorTamano = cuenta;
        mejorEtiqueta = etiqueta;
      }
    }

    if (mejorEtiqueta == 0 || mejorTamano < 500) return null;

    final salida = Float32List(w * h);
    for (int i = 0; i < labels.length; i++) {
      salida[i] = labels[i] == mejorEtiqueta ? 1.0 : 0.0;
    }
    return salida;
  }

  int _visitarVecino(
    Float32List mascara,
    Int32List labels,
    Int32List cola,
    int fin,
    int indice,
    int etiqueta,
  ) {
    if (mascara[indice] > 0.5 && labels[indice] == 0) {
      labels[indice] = etiqueta;
      cola[fin++] = indice;
    }
    return fin;
  }

  Float32List _segmentarConOtsu(Float32List gris) {
    final histograma = List.filled(256, 0);
    for (int i = 0; i < gris.length; i++) {
      final v = (gris[i] / 256 * 255).round().clamp(0, 255);
      histograma[v]++;
    }

    final total = gris.length;
    double sumaTotal = 0;
    for (int i = 0; i < 256; i++) {
      sumaTotal += i * histograma[i];
    }

    double mejorVar = 0;
    int mejorUmbral = 127;
    double peso0 = 0;
    double suma0 = 0;

    for (int t = 0; t < 256; t++) {
      peso0 += histograma[t];
      if (peso0 == 0) continue;
      final peso1 = total - peso0;
      if (peso1 == 0) break;

      suma0 += t * histograma[t];
      final media0 = suma0 / peso0;
      final media1 = (sumaTotal - suma0) / peso1;

      final varianza = peso0 * peso1 * (media0 - media1) * (media0 - media1);
      if (varianza > mejorVar) {
        mejorVar = varianza;
        mejorUmbral = t;
      }
    }

    final limite = mejorUmbral * 256.0 / 255.0;
    final mask = Float32List(gris.length);
    for (int i = 0; i < gris.length; i++) {
      mask[i] = gris[i] > limite ? 1.0 : 0.0;
    }

    return mask;
  }

  Float32List _aGris(img.Image imagen) {
    final gris = Float32List(640 * 640);
    for (int y = 0; y < 640; y++) {
      for (int x = 0; x < 640; x++) {
        final p = imagen.getPixel(x, y);
        gris[y * 640 + x] = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b);
      }
    }
    return gris;
  }

  Float32List _aplicarMascara(Float32List gris, Float32List mascara) {
    final resultado = Float32List(640 * 640);
    for (int i = 0; i < gris.length; i++) {
      resultado[i] = mascara[i] > 0.5 ? gris[i] : 0;
    }
    return resultado;
  }

  Map<String, dynamic> _metodo1IntensidadEntropia(Float32List gris, Float32List mascara) {
    final valores = <double>[];
    for (int i = 0; i < gris.length; i++) {
      if (mascara[i] > 0.5) valores.add(gris[i]);
    }

    if (valores.isEmpty) return {'cv': 0.0, 'entropia': 0.0, 'clase': 'BAJA HOMOGENEIDAD'};

    final media = valores.reduce((a, b) => a + b) / valores.length;
    final varianza = valores.map((v) => pow(v - media, 2)).reduce((a, b) => a + b) / valores.length;
    final std = sqrt(varianza);
    final cv = media > 0 ? std / media : 0.0;

    final histograma = List.filled(256, 0);
    for (final v in valores) {
      final idx = v.clamp(0, 255).toInt();
      histograma[idx]++;
    }
    final total = valores.length;
    double entropia = 0;
    for (final count in histograma) {
      if (count > 0) {
        final p = count / total;
        entropia -= p * log(p);
      }
    }

    String clase;
    if (cv < 0.10 && entropia < 4.0) {
      clase = 'ALTA HOMOGENEIDAD';
    } else if (cv < 0.15 && entropia < 5.0) {
      clase = 'MEDIA HOMOGENEIDAD';
    } else {
      clase = 'BAJA HOMOGENEIDAD';
    }

    return {'cv': cv, 'entropia': entropia, 'clase': clase};
  }

  Map<String, dynamic> _metodo2PerfilVelo(Float32List mascara) {
    final perfil = List.filled(640, 0.0);
    for (int x = 0; x < 640; x++) {
      int suma = 0;
      for (int y = 0; y < 640; y++) {
        if (mascara[y * 640 + x] > 0.5) suma++;
      }
      perfil[x] = suma.toDouble();
    }

    final media = perfil.reduce((a, b) => a + b) / perfil.length;
    final std = sqrt(perfil.map((v) => pow(v - media, 2)).reduce((a, b) => a + b) / perfil.length);
    final cv = media > 0 ? std / media : 0.0;

    String clase;
    if (cv < 0.10) {
      clase = 'ALTA HOMOGENEIDAD';
    } else if (cv < 0.20) {
      clase = 'MEDIA HOMOGENEIDAD';
    } else {
      clase = 'BAJA HOMOGENEIDAD';
    }

    return {'cv': cv, 'clase': clase};
  }

  Map<String, dynamic> _metodo3GLCM(Float32List roiGris, Float32List mascara) {
    final cuantizada = Uint8List(640 * 640);
    for (int i = 0; i < roiGris.length; i++) {
      cuantizada[i] = (roiGris[i] / 4).clamp(0, 63).toInt();
    }

    final nNiveles = 64;
    final glcm = List.generate(nNiveles, (_) => List.filled(nNiveles, 0.0));

    int cuenta = 0;
    const distancia = 5;

    for (int y = 0; y < 640; y++) {
      for (int x = 0; x < 640 - distancia; x++) {
        final idx1 = y * 640 + x;
        final idx2 = y * 640 + x + distancia;

        if (mascara[idx1] > 0.5 && mascara[idx2] > 0.5) {
          final i = cuantizada[idx1];
          final j = cuantizada[idx2];
          glcm[i][j]++;
          glcm[j][i]++;
          cuenta += 2;
        }
      }
    }

    if (cuenta == 0) return {'homogeneidad': 0.0, 'clase': 'BAJA HOMOGENEIDAD'};

    for (int i = 0; i < nNiveles; i++) {
      for (int j = 0; j < nNiveles; j++) {
        glcm[i][j] /= cuenta;
      }
    }

    double homogeneidad = 0;
    for (int i = 0; i < nNiveles; i++) {
      for (int j = 0; j < nNiveles; j++) {
        if (glcm[i][j] > 0) {
          homogeneidad += glcm[i][j] / (1 + (i - j).abs());
        }
      }
    }

    String clase;
    if (homogeneidad > 0.85) {
      clase = 'ALTA HOMOGENEIDAD';
    } else if (homogeneidad > 0.70) {
      clase = 'MEDIA HOMOGENEIDAD';
    } else {
      clase = 'BAJA HOMOGENEIDAD';
    }

    return {'homogeneidad': homogeneidad, 'clase': clase};
  }

  Map<String, dynamic> _metodo4Bloques(Float32List roiGris, Float32List mascara) {
    const n = 4;
    const tamano = 640 ~/ n;
    final medias = <double>[];

    for (int bi = 0; bi < n; bi++) {
      for (int bj = 0; bj < n; bj++) {
        final y1 = bi * tamano;
        final y2 = (bi + 1) * tamano;
        final x1 = bj * tamano;
        final x2 = (bj + 1) * tamano;

        double suma = 0;
        int cuenta = 0;
        for (int y = y1; y < y2; y++) {
          for (int x = x1; x < x2; x++) {
            if (mascara[y * 640 + x] > 0.5) {
              suma += roiGris[y * 640 + x];
              cuenta++;
            }
          }
        }

        if (cuenta > 10) {
          medias.add(suma / cuenta);
        }
      }
    }

    if (medias.isEmpty) return {'cv': 0.0, 'clase': 'BAJA HOMOGENEIDAD'};

    final media = medias.reduce((a, b) => a + b) / medias.length;
    final std = sqrt(medias.map((v) => pow(v - media, 2)).reduce((a, b) => a + b) / medias.length);
    final cv = media > 0 ? std / media : 0.0;

    String clase;
    if (cv < 0.08) {
      clase = 'ALTA HOMOGENEIDAD';
    } else if (cv < 0.15) {
      clase = 'MEDIA HOMOGENEIDAD';
    } else {
      clase = 'BAJA HOMOGENEIDAD';
    }

    return {'cv': cv, 'clase': clase};
  }

  Map<String, dynamic> _votarFinal(String r1, String r2, String r3, String r4) {
    final resultados = [r1, r2, r3, r4];
    final altas = resultados.where((r) => r.contains('ALTA')).length;
    final medias = resultados.where((r) => r.contains('MEDIA')).length;
    final bajas = resultados.where((r) => r.contains('BAJA')).length;

    String decision;
    if (bajas >= 2) {
      decision = 'BAJA HOMOGENEIDAD';
    } else if (bajas == 0 && altas >= 2) {
      decision = 'HOMOGÉNEO';
    } else {
      decision = 'MEDIA HOMOGENEIDAD';
    }

    return {'decision': decision, 'altas': altas, 'medias': medias, 'bajas': bajas};
  }

  void dispose() {
    _interprete?.close();
    _interprete = null;
  }
}
