import 'dart:math';
import 'package:flutter/material.dart';
import '../modelos/deteccion.dart';

class PintorDetecciones extends CustomPainter {
  final List<Deteccion> detecciones;
  final int anchoImagen;
  final int altoImagen;

  const PintorDetecciones({
    required this.detecciones,
    required this.anchoImagen,
    required this.altoImagen,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (anchoImagen <= 0 || altoImagen <= 0) return;

    final scale = min(size.width / anchoImagen, size.height / altoImagen);
    final displayW = anchoImagen * scale;
    final displayH = altoImagen * scale;
    final offsetX = (size.width - displayW) / 2;
    final offsetY = (size.height - displayH) / 2;

    for (final det in detecciones) {
      _dibujarCaja(canvas, det, offsetX, offsetY, displayW, displayH);
    }
  }

  void _dibujarCaja(Canvas canvas, Deteccion det, double offsetX, double offsetY, double displayW, double displayH) {
    final rect = Rect.fromLTWH(
      det.boundingBox.left * displayW + offsetX,
      det.boundingBox.top * displayH + offsetY,
      det.boundingBox.width * displayW,
      det.boundingBox.height * displayH,
    );
    final color = det.color;

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.inflate(1.5), const Radius.circular(5)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..strokeWidth = 4.5
        ..style = PaintingStyle.stroke,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      Paint()
        ..color = color.withValues(alpha: 0.14)
        ..style = PaintingStyle.fill,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      Paint()
        ..color = color
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke,
    );

    _dibujarEsquinas(canvas, rect, color);
    _dibujarEtiqueta(canvas, rect, det, color);
  }

  void _dibujarEsquinas(Canvas canvas, Rect rect, Color color) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const L = 10.0;
    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(L, 0), p);
    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(0, L), p);
    canvas.drawLine(rect.topRight, rect.topRight + const Offset(-L, 0), p);
    canvas.drawLine(rect.topRight, rect.topRight + const Offset(0, L), p);
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(L, 0), p);
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(0, -L), p);
    canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(-L, 0), p);
    canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(0, -L), p);
  }

  void _dibujarEtiqueta(Canvas canvas, Rect rect, Deteccion det, Color color) {
    const altEt = 20.0;
    const padH = 6.0;

    final tp = TextPainter(
      text: TextSpan(
        text: det.etiqueta.toUpperCase(),
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final anchoEt = tp.width + padH * 2;
    final xEt = rect.left.clamp(0.0, double.infinity);
    final arriba = rect.top - altEt >= 0;
    final yFondo = arriba ? rect.top - altEt : rect.top;

    canvas.drawRRect(
      RRect.fromLTRBR(xEt, yFondo, xEt + anchoEt, yFondo + altEt, const Radius.circular(4)),
      Paint()..color = color,
    );
    tp.paint(canvas, Offset(xEt + padH, yFondo + (altEt - tp.height) / 2));
  }

  @override
  bool shouldRepaint(PintorDetecciones old) =>
      old.detecciones != detecciones ||
      old.anchoImagen != anchoImagen ||
      old.altoImagen != altoImagen;
}
