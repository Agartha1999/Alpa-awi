import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constantes/colores.dart';
import '../servicios/servicio_homogeneidad.dart';

class ResultadoHomogeneidadScreen extends StatefulWidget {
  final File imagen;
  final ResultadoHomogeneidad resultado;
  final Float32List? mascaraVelo;
  final Float32List? grisRoi;
  const ResultadoHomogeneidadScreen({
    super.key,
    required this.imagen,
    required this.resultado,
    this.mascaraVelo,
    this.grisRoi,
  });

  @override
  State<ResultadoHomogeneidadScreen> createState() =>
      _ResultadoHomogeneidadScreenState();
}

class _ResultadoHomogeneidadScreenState
    extends State<ResultadoHomogeneidadScreen> {
  bool _mostrarMascara = false;
  Size? _tamanoImagen;

  @override
  void initState() {
    super.initState();
    _cargarTamanoImagen();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final d = widget.resultado.decision;
      if (d.contains('ALTA') || d.contains('HOMOG')) {
        HapticFeedback.lightImpact();
      } else if (d.contains('MEDIA')) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.heavyImpact();
      }
    });
  }

  Future<void> _cargarTamanoImagen() async {
    final bytes = await widget.imagen.readAsBytes();
    final descriptor = await ui.ImageDescriptor.encoded(
      await ui.ImmutableBuffer.fromUint8List(bytes),
    );
    if (!mounted) return;
    setState(() {
      _tamanoImagen = Size(
        descriptor.width.toDouble(),
        descriptor.height.toDouble(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.resultado;
    final p = Paleta.of(context);
    final size = MediaQuery.of(context).size;
    final esHorizontal = size.width > size.height;
    final alturaImagen = size.height * 0.58;

    if (esHorizontal) {
      final anchoPanel = size.width * 0.40 > 430 ? 430.0 : size.width * 0.40;
      return Scaffold(
        backgroundColor: p.fondo,
        body: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: _AreaImagen(
                        imagen: widget.imagen,
                        tamanoImagen: _tamanoImagen,
                        mascaraVelo: widget.mascaraVelo,
                        mostrarMascara: _mostrarMascara,
                        onToggle: () =>
                            setState(() => _mostrarMascara = !_mostrarMascara),
                        onAbrirInspector: _abrirInspector,
                        p: p,
                      ),
                    ),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_back_ios_new,
                              color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: anchoPanel,
                child: _PanelHomogeneidad(
                  resultado: r,
                  p: p,
                  seccionTitulo: _seccionTitulo,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: p.fondo,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: alturaImagen,
            child: _AreaImagen(
              imagen: widget.imagen,
              tamanoImagen: _tamanoImagen,
              mascaraVelo: widget.mascaraVelo,
              mostrarMascara: _mostrarMascara,
              onToggle: () =>
                  setState(() => _mostrarMascara = !_mostrarMascara),
              onAbrirInspector: _abrirInspector,
              p: p,
            ),
          ),

          Positioned(
            top: alturaImagen - 24,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: p.fondo,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(
                  left: 22,
                  right: 22,
                  top: 20,
                  bottom: MediaQuery.of(context).padding.bottom + 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.borde,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    _TarjetaDecision(resultado: r, p: p),
                    const SizedBox(height: 20),

                    _seccionTitulo('VOTACION', p),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ChipVoto(
                            label: 'Alta',
                            valor: r.votosAlta,
                            color: Colores.apta,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ChipVoto(
                            label: 'Media',
                            valor: r.votosMedia,
                            color: Colores.observada,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ChipVoto(
                            label: 'Baja',
                            valor: r.votosBaja,
                            color: Colores.noApta,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    _seccionTitulo('METODOS', p),
                    const SizedBox(height: 12),
                    _MetodoCard(
                      numero: 1,
                      nombre: 'Intensidad + Entropía',
                      resultado: r.metodo1,
                      metrica: 'CV: ${r.cv1.toStringAsFixed(3)} · E: ${r.entropia1.toStringAsFixed(2)}',
                      p: p,
                    ),
                    const SizedBox(height: 8),
                    _MetodoCard(
                      numero: 2,
                      nombre: 'Perfil del velo',
                      resultado: r.metodo2,
                      metrica: 'CV perfil: ${r.cv2.toStringAsFixed(3)}',
                      p: p,
                    ),
                    const SizedBox(height: 8),
                    _MetodoCard(
                      numero: 3,
                      nombre: 'GLCM',
                      resultado: r.metodo3,
                      metrica: 'Homogeneidad: ${r.homogeneidad3.toStringAsFixed(3)}',
                      p: p,
                    ),
                    const SizedBox(height: 8),
                    _MetodoCard(
                      numero: 4,
                      nombre: 'Bloques 4×4',
                      resultado: r.metodo4,
                      metrica: 'CV bloques: ${r.cv4.toStringAsFixed(3)}',
                      p: p,
                    ),

                    const SizedBox(height: 28),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                        label: const Text(
                          'Nueva Muestra',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colores.azulAndino,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_back_ios_new,
                            color: Colors.white, size: 16),
                      ),
                    ),
                    const Spacer(),
                    _EtiquetaDecision(decision: r.decision),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _abrirInspector() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _InspectorHomogeneidadScreen(
          imagen: widget.imagen,
          tamanoImagen: _tamanoImagen,
          mascaraVelo: widget.mascaraVelo,
          decision: widget.resultado.decision,
        ),
      ),
    );
  }

  Widget _seccionTitulo(String texto, Paleta p) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
            color: Colores.dorado,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          texto,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: p.texto3,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }
}

Color _colorDecision(String decision) {
  if (decision.contains('HOMOG') || decision.contains('ALTA')) {
    return Colores.apta;
  } else if (decision.contains('MEDIA')) {
    return Colores.observada;
  }
  return Colores.noApta;
}

String _iconoDecision(String decision) {
  if (decision.contains('HOMOG') || decision.contains('ALTA')) return '\u2713';
  if (decision.contains('MEDIA')) return '\u26A0';
  return '\u2717';
}

class _AreaImagen extends StatelessWidget {
  final File imagen;
  final Size? tamanoImagen;
  final Float32List? mascaraVelo;
  final bool mostrarMascara;
  final VoidCallback onToggle;
  final VoidCallback onAbrirInspector;
  final Paleta p;

  const _AreaImagen({
    required this.imagen,
    required this.tamanoImagen,
    required this.mascaraVelo,
    required this.mostrarMascara,
    required this.onToggle,
    required this.onAbrirInspector,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onTap: onAbrirInspector,
          child: Image.file(imagen, fit: BoxFit.contain),
        ),
        if (mostrarMascara && mascaraVelo != null)
          CustomPaint(
            painter: _PintorMascaraVelo(
              mascara: mascaraVelo!,
              tamanoImagen: tamanoImagen,
            ),
          ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: 80,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  p.fondo.withValues(alpha: 0.8),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 16,
          right: 16,
          child: GestureDetector(
            onTap: onAbrirInspector,
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.open_in_full,
                  color: Colors.white, size: 16),
            ),
          ),
        ),
        Positioned(
          bottom: 32,
          right: 16,
          child: GestureDetector(
            onTap: onToggle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    mostrarMascara
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 14,
                    color:
                        mostrarMascara ? Colores.dorado : Colors.white38,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    mostrarMascara ? 'Máscara' : 'Original',
                    style: TextStyle(
                      fontSize: 10,
                      color:
                          mostrarMascara ? Colores.dorado : Colors.white38,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PanelHomogeneidad extends StatelessWidget {
  final ResultadoHomogeneidad resultado;
  final Paleta p;
  final Widget Function(String texto, Paleta p) seccionTitulo;

  const _PanelHomogeneidad({
    required this.resultado,
    required this.p,
    required this.seccionTitulo,
  });

  @override
  Widget build(BuildContext context) {
    final r = resultado;
    return Container(
      color: p.fondo,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          18,
          16,
          18,
          MediaQuery.of(context).padding.bottom + 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TarjetaDecision(resultado: r, p: p),
            const SizedBox(height: 16),
            seccionTitulo('VOTACION', p),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _ChipVoto(label: 'Alta', valor: r.votosAlta, color: Colores.apta)),
                const SizedBox(width: 8),
                Expanded(child: _ChipVoto(label: 'Media', valor: r.votosMedia, color: Colores.observada)),
                const SizedBox(width: 8),
                Expanded(child: _ChipVoto(label: 'Baja', valor: r.votosBaja, color: Colores.noApta)),
              ],
            ),
            const SizedBox(height: 16),
            seccionTitulo('METODOS', p),
            const SizedBox(height: 10),
            _MetodoCard(numero: 1, nombre: 'Intensidad + Entropía', resultado: r.metodo1, metrica: 'CV: ${r.cv1.toStringAsFixed(3)} · E: ${r.entropia1.toStringAsFixed(2)}', p: p),
            const SizedBox(height: 8),
            _MetodoCard(numero: 2, nombre: 'Perfil del velo', resultado: r.metodo2, metrica: 'CV perfil: ${r.cv2.toStringAsFixed(3)}', p: p),
            const SizedBox(height: 8),
            _MetodoCard(numero: 3, nombre: 'GLCM', resultado: r.metodo3, metrica: 'Homogeneidad: ${r.homogeneidad3.toStringAsFixed(3)}', p: p),
            const SizedBox(height: 8),
            _MetodoCard(numero: 4, nombre: 'Bloques 4x4', resultado: r.metodo4, metrica: 'CV bloques: ${r.cv4.toStringAsFixed(3)}', p: p),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                label: const Text('Nueva muestra'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colores.azulAndino,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PintorMascaraVelo extends CustomPainter {
  final Float32List mascara;
  final Size? tamanoImagen;

  const _PintorMascaraVelo({
    required this.mascara,
    required this.tamanoImagen,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (mascara.length != 640 * 640) return;

    final rectImagen = _rectImagen(size);
    final escalaX = rectImagen.width / 640;
    final escalaY = rectImagen.height / 640;
    final paint = Paint()
      ..color = const Color(0xFFFF38D8)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final paintPunto = Paint()
      ..color = const Color(0xFFFF38D8)
      ..style = PaintingStyle.fill;

    const paso = 2;
    for (int y = paso; y < 640 - paso; y += paso) {
      Offset? anterior;
      for (int x = paso; x < 640 - paso; x += paso) {
        if (!_esBorde(x, y)) {
          anterior = null;
          continue;
        }

        final punto = Offset(
          rectImagen.left + x * escalaX,
          rectImagen.top + y * escalaY,
        );
        canvas.drawCircle(punto, 0.85, paintPunto);

        if (anterior != null) {
          final distancia = (punto - anterior).distance;
          final escalaMax = escalaX > escalaY ? escalaX : escalaY;
          if (distancia <= paso * escalaMax * 2.4) {
            canvas.drawLine(anterior, punto, paint);
          }
        }
        anterior = punto;
      }
    }
  }

  Rect _rectImagen(Size size) {
    final imgW = tamanoImagen?.width ?? 640;
    final imgH = tamanoImagen?.height ?? 640;
    final escala = imgW > 0 && imgH > 0
        ? (size.width / imgW < size.height / imgH
            ? size.width / imgW
            : size.height / imgH)
        : (size.width < size.height ? size.width / 640 : size.height / 640);
    final displayW = imgW * escala;
    final displayH = imgH * escala;
    return Rect.fromLTWH(
      (size.width - displayW) / 2,
      (size.height - displayH) / 2,
      displayW,
      displayH,
    );
  }

  bool _esBorde(int x, int y) {
    if (mascara[y * 640 + x] <= 0.5) return false;
    return mascara[y * 640 + x - 1] <= 0.5 ||
        mascara[y * 640 + x + 1] <= 0.5 ||
        mascara[(y - 1) * 640 + x] <= 0.5 ||
        mascara[(y + 1) * 640 + x] <= 0.5;
  }

  @override
  bool shouldRepaint(_PintorMascaraVelo oldDelegate) =>
      oldDelegate.mascara != mascara ||
      oldDelegate.tamanoImagen != tamanoImagen;
}

class _InspectorHomogeneidadScreen extends StatefulWidget {
  final File imagen;
  final Size? tamanoImagen;
  final Float32List? mascaraVelo;
  final String decision;

  const _InspectorHomogeneidadScreen({
    required this.imagen,
    required this.tamanoImagen,
    required this.mascaraVelo,
    required this.decision,
  });

  @override
  State<_InspectorHomogeneidadScreen> createState() =>
      _InspectorHomogeneidadScreenState();
}

class _InspectorHomogeneidadScreenState
    extends State<_InspectorHomogeneidadScreen> {
  bool _mostrarMascara = true;

  @override
  Widget build(BuildContext context) {
    final color = _colorDecision(widget.decision);
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(widget.imagen, fit: BoxFit.contain),
                    if (_mostrarMascara && widget.mascaraVelo != null)
                      CustomPaint(
                        painter: _PintorMascaraVelo(
                          mascara: widget.mascaraVelo!,
                          tamanoImagen: widget.tamanoImagen,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 20),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 18,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: color.withValues(alpha: 0.45)),
                      ),
                      child: Text(
                        widget.decision,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () =>
                        setState(() => _mostrarMascara = !_mostrarMascara),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _mostrarMascara
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: _mostrarMascara ? Colores.dorado : Colors.white54,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaDecision extends StatelessWidget {
  final ResultadoHomogeneidad resultado;
  final Paleta p;

  const _TarjetaDecision({required this.resultado, required this.p});

  @override
  Widget build(BuildContext context) {
    final color = _colorDecision(resultado.decision);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.15),
              border: Border.all(color: color.withValues(alpha: 0.4), width: 2),
            ),
            child: Center(
              child: Text(
                _iconoDecision(resultado.decision),
                style: TextStyle(fontSize: 24, color: color),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resultado.decision,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: color,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Decisión por votación de 4 métodos',
                  style: TextStyle(fontSize: 11, color: p.texto3, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipVoto extends StatelessWidget {
  final String label;
  final int valor;
  final Color color;

  const _ChipVoto({
    required this.label,
    required this.valor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = Paleta.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(height: 6),
          Text(
            '$valor',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: p.texto3,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetodoCard extends StatelessWidget {
  final int numero;
  final String nombre;
  final String resultado;
  final String metrica;
  final Paleta p;

  const _MetodoCard({
    required this.numero,
    required this.nombre,
    required this.resultado,
    required this.metrica,
    required this.p,
  });

  Color _colorResultado() {
    if (resultado.contains('ALTA') || resultado.contains('HOMOG')) {
      return Colores.apta;
    }
    if (resultado.contains('MEDIA')) return Colores.observada;
    return Colores.noApta;
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorResultado();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.tarjeta,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.borde),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                '$numero',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nombre,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.texto2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  metrica,
                  style: TextStyle(fontSize: 10, color: p.texto4),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: color.withValues(alpha: 0.25)),
            ),
            child: Text(
              resultado.replaceAll(' HOMOGENEIDAD', ''),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EtiquetaDecision extends StatelessWidget {
  final String decision;

  const _EtiquetaDecision({required this.decision});

  @override
  Widget build(BuildContext context) {
    final color = _colorDecision(decision);
    final corta = decision.length > 18
        ? '${decision.substring(0, 18)}…'
        : decision;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        corta,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 1,
        ),
      ),
    );
  }
}
