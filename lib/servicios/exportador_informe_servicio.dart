import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../modelos/registro_historial.dart';

class ExportadorInformeServicio {
  ExportadorInformeServicio._();

  static Future<List<File>> exportar(RegistroHistorial registro) async {
    Directory? dirBase;
    try {
      dirBase = await getDownloadsDirectory();
    } catch (_) {
      dirBase = null;
    }
    dirBase ??= await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(dirBase.path, 'informes_alpanawi'));
    if (!await dir.exists()) await dir.create(recursive: true);

    final sello = registro.fechaHora.millisecondsSinceEpoch;
    final csv = File(p.join(dir.path, 'informe_$sello.csv'));
    await csv.writeAsString(_construirCsv(registro), flush: true);

    final archivos = <File>[csv];
    final imagen = await _crearImagenAnotada(registro, dir.path, sello);
    if (imagen != null) archivos.add(imagen);
    return archivos;
  }

  static String _construirCsv(RegistroHistorial r) {
    final filas = <List<Object?>>[
      [
        'Tipo de analisis',
        'Fecha',
        'Calidad/Decision',
        'Pajillas',
        'Particulas',
        'Confianza promedio',
        'Ruta imagen',
        'Especialista',
        'Opinion especialista',
        'Recomendacion especialista',
      ],
      [
        r.tipoAnalisis,
        r.fechaHora.toIso8601String(),
        r.calidad,
        r.pajillas,
        r.particulas,
        r.confianzaPromedio,
        r.rutaImagen,
        r.especialistaNombre ?? '',
        r.especialistaOpinion ?? '',
        r.especialistaRecomendacion ?? '',
      ],
      [],
    ];

    if (r.tipoAnalisis == 'deteccion') {
      filas.add([
        'N',
        'Clase',
        'Confianza',
        'Left normalizado',
        'Top normalizado',
        'Width normalizado',
        'Height normalizado',
      ]);
      for (int i = 0; i < r.detecciones.length; i++) {
        final d = r.detecciones[i];
        filas.add([
          i + 1,
          d.clase,
          d.confianza,
          d.boundingBox.left,
          d.boundingBox.top,
          d.boundingBox.width,
          d.boundingBox.height,
        ]);
      }
    } else {
      final h = r.homogeneidad;
      filas.addAll([
        [
          'Decision',
          'Metodo 1',
          'CV 1',
          'Entropia 1',
          'Metodo 2',
          'CV 2',
          'Metodo 3',
          'Homogeneidad GLCM',
          'Metodo 4',
          'CV 4',
          'Votos alta',
          'Votos media',
          'Votos baja',
        ],
        [
          h['decision'] ?? r.calidad,
          h['metodo1'] ?? '',
          h['cv1'] ?? '',
          h['entropia1'] ?? '',
          h['metodo2'] ?? '',
          h['cv2'] ?? '',
          h['metodo3'] ?? '',
          h['homogeneidad3'] ?? '',
          h['metodo4'] ?? '',
          h['cv4'] ?? '',
          h['votosAlta'] ?? '',
          h['votosMedia'] ?? '',
          h['votosBaja'] ?? '',
        ],
      ]);
    }

    return '\uFEFF${filas.map((fila) => fila.map(_csv).join(',')).join('\n')}';
  }

  static String _csv(Object? valor) {
    final texto = '${valor ?? ''}'.replaceAll('"', '""');
    return '"$texto"';
  }

  static Future<File?> _crearImagenAnotada(
    RegistroHistorial r,
    String dir,
    int sello,
  ) async {
    if (r.tipoAnalisis != 'deteccion' || r.detecciones.isEmpty) return null;

    final original = File(r.rutaImagen);
    if (!await original.exists()) return null;

    final decoded = img.decodeImage(await original.readAsBytes());
    if (decoded == null) return null;

    final copia = img.Image.from(decoded);
    for (final d in r.detecciones) {
      final color = d.clase.toLowerCase().contains('pajilla')
          ? img.ColorRgb8(244, 156, 35)
          : img.ColorRgb8(231, 76, 60);
      final x1 = (d.boundingBox.left * copia.width).round();
      final y1 = (d.boundingBox.top * copia.height).round();
      final x2 =
          ((d.boundingBox.left + d.boundingBox.width) * copia.width).round();
      final y2 =
          ((d.boundingBox.top + d.boundingBox.height) * copia.height).round();
      img.drawRect(
        copia,
        x1: x1.clamp(0, copia.width - 1),
        y1: y1.clamp(0, copia.height - 1),
        x2: x2.clamp(0, copia.width - 1),
        y2: y2.clamp(0, copia.height - 1),
        color: color,
        thickness: 4,
      );
    }

    final salida = File(p.join(dir, 'imagen_anotada_$sello.png'));
    await salida.writeAsBytes(img.encodePng(copia), flush: true);
    return salida;
  }
}
