import 'package:flutter/material.dart';
import '../constantes/colores.dart';

class PintorPatronAndino extends CustomPainter {
  final Color color;
  final double opacidad;

  const PintorPatronAndino({
    this.color = Colores.dorado,
    this.opacidad = 0.06,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()
      ..color = color.withValues(alpha: opacidad)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const paso = 32.0;
    const mitad = paso / 2;

    for (double y = 0; y < size.height + paso; y += paso) {
      for (double x = 0; x < size.width + paso; x += paso) {
        final path = Path();
        path.moveTo(x, y - mitad);
        path.lineTo(x + mitad, y);
        path.lineTo(x, y + mitad);
        path.lineTo(x - mitad, y);
        path.close();
        canvas.drawPath(path, pincel);
      }
    }

    final pincelFino = Paint()
      ..color = color.withValues(alpha: opacidad * 0.6)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    for (double y = mitad; y < size.height + paso; y += paso) {
      for (double x = mitad; x < size.width + paso; x += paso) {
        canvas.drawLine(
          Offset(x - mitad * 0.4, y),
          Offset(x + mitad * 0.4, y),
          pincelFino,
        );
        canvas.drawLine(
          Offset(x, y - mitad * 0.4),
          Offset(x, y + mitad * 0.4),
          pincelFino,
        );
      }
    }
  }

  @override
  bool shouldRepaint(PintorPatronAndino old) =>
      old.color != color || old.opacidad != opacidad;
}

class FondoAndino extends StatelessWidget {
  final Widget child;
  final Color color;
  final double opacidad;

  const FondoAndino({
    super.key,
    required this.child,
    this.color = Colores.dorado,
    this.opacidad = 0.06,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: PintorPatronAndino(color: color, opacidad: opacidad),
          ),
        ),
        child,
      ],
    );
  }
}
