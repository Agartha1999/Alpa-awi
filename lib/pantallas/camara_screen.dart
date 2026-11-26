import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import '../constantes/colores.dart';
import '../servicios/proveedor_analisis.dart';
import 'resultado_deteccion_screen.dart';
import 'resultado_homogeneidad_screen.dart';

class CamaraScreen extends StatefulWidget {
  final List<CameraDescription> camaras;
  final bool esHomogeneidad;
  const CamaraScreen({super.key, required this.camaras, this.esHomogeneidad = false});

  @override
  State<CamaraScreen> createState() => _CamaraScreenState();
}

class _CamaraScreenState extends State<CamaraScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  CameraController? _controlador;
  bool _camaraLista = false;
  bool _capturando = false;
  String? _error;

  int _indiceCamara = 0;
  FlashMode _flashMode = FlashMode.off;

  late AnimationController _scanCtrl;
  late Animation<double> _scanAnim;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _scanCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _scanAnim = CurvedAnimation(parent: _scanCtrl, curve: Curves.easeInOut);

    _indiceCamara = widget.camaras.indexWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
    );
    if (_indiceCamara < 0) _indiceCamara = 0;

    _inicializarCamara();
  }

  Future<void> _inicializarCamara() async {
    if (widget.camaras.isEmpty) {
      setState(() => _error = 'No se encontró cámara en el dispositivo.');
      return;
    }

    final camara = widget.camaras[_indiceCamara];

    _controlador = CameraController(
      camara,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await _controlador!.initialize();
      await _controlador!.setFlashMode(_flashMode);
      if (mounted) setState(() => _camaraLista = true);
    } catch (e) {
      if (mounted) setState(() => _error = 'Error al inicializar la cámara: $e');
    }
  }

  Future<void> _cambiarCamara() async {
    if (widget.camaras.length < 2) return;
    HapticFeedback.lightImpact();

    setState(() {
      _camaraLista = false;
      _indiceCamara = (_indiceCamara + 1) % widget.camaras.length;
    });

    await _controlador?.dispose();
    _inicializarCamara();
  }

  Future<void> _toggleFlash() async {
    if (_controlador == null || !_camaraLista) return;
    HapticFeedback.lightImpact();

    FlashMode nuevo;
    switch (_flashMode) {
      case FlashMode.off:
        nuevo = FlashMode.always;
      case FlashMode.always:
        nuevo = FlashMode.auto;
      case FlashMode.auto:
        nuevo = FlashMode.torch;
      case FlashMode.torch:
        nuevo = FlashMode.off;
    }

    try {
      await _controlador!.setFlashMode(nuevo);
      setState(() => _flashMode = nuevo);
    } catch (_) {}
  }

  IconData _iconoFlash() {
    switch (_flashMode) {
      case FlashMode.off:
        return Icons.flash_off;
      case FlashMode.always:
        return Icons.flash_on;
      case FlashMode.auto:
        return Icons.flash_auto;
      case FlashMode.torch:
        return Icons.highlight;
    }
  }

  Future<void> _capturar() async {
    if (_controlador == null || !_camaraLista || _capturando) return;

    HapticFeedback.heavyImpact();
    setState(() => _capturando = true);

    try {
      final xFile = await _controlador!.takePicture();
      if (!mounted) return;

      final proveedor = context.read<ProveedorAnalisis>();

      if (widget.esHomogeneidad) {
        final resultado = await proveedor.analizarHomogeneidad(File(xFile.path));
        if (resultado != null && mounted) {
          Navigator.of(context).push(PageRouteBuilder(
            transitionDuration: 450.ms,
            pageBuilder: (_, _, _) => ResultadoHomogeneidadScreen(
              imagen: File(xFile.path),
              resultado: resultado,
              mascaraVelo: proveedor.ultimaMascaraVelo,
              grisRoi: proveedor.ultimaGrisRoi,
            ),
            transitionsBuilder: (_, anim, _, child) => SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
                  .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
              child: child,
            ),
          ));
        }
      } else {
        final resultado = await proveedor.analizarDeteccion(File(xFile.path));
        if (resultado != null && mounted) {
          Navigator.of(context).push(PageRouteBuilder(
            transitionDuration: 450.ms,
            pageBuilder: (_, _, _) => ResultadoDeteccionScreen(resultado: resultado),
            transitionsBuilder: (_, anim, _, child) => SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
                  .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
              child: child,
            ),
          ));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al capturar: $e'),
            backgroundColor: Colores.noApta,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _capturando = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controlador == null || !_controlador!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _controlador!.dispose();
      setState(() => _camaraLista = false);
    } else if (state == AppLifecycleState.resumed) {
      _inicializarCamara();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controlador?.dispose();
    _scanCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final analizando = context.watch<ProveedorAnalisis>().analizando;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_error != null)
            _ErrorCamara(mensaje: _error!)
          else if (!_camaraLista)
            const _CargandoCamara()
          else
            _VisorCamara(controlador: _controlador!),

          if (_camaraLista)
            Positioned.fill(
              child: CustomPaint(
                painter: _PintorVisorOverlay(
                  scanValue: _scanAnim.value,
                ),
              ),
            ),

          if (_camaraLista)
            AnimatedBuilder(
              animation: _scanAnim,
              builder: (_, _) {
                final marcoSize = size.width * 0.78;
                final marcoTop = (size.height - marcoSize) / 2 - 40;
                final yLinea = marcoTop + _scanAnim.value * marcoSize;
                return Positioned(
                  top: yLinea,
                  left: size.width * 0.11,
                  right: size.width * 0.11,
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colores.dorado.withValues(alpha: 0.9),
                          Colores.dorado,
                          Colores.dorado.withValues(alpha: 0.9),
                          Colors.transparent,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colores.dorado.withValues(alpha: 0.6),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: _TopBar(
                onVolver: () => Navigator.of(context).pop(),
              ),
            ),
          ),

          if (_camaraLista)
            Positioned(
              top: MediaQuery.of(context).padding.top + 60,
              left: 0,
              right: 0,
              child: _IndicadoresLive(),
            ),

          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _PanelInferior(
              onCapturar: (analizando || _capturando || !_camaraLista)
                  ? null
                  : _capturar,
              capturando: _capturando || analizando,
              camaraLista: _camaraLista,
              onToggleFlash: _toggleFlash,
              onCambiarCamara: widget.camaras.length > 1 ? _cambiarCamara : null,
              flashIcon: _iconoFlash(),
              flashActivo: _flashMode != FlashMode.off,
            ),
          ),
        ],
      ),
    );
  }
}

class _VisorCamara extends StatelessWidget {
  final CameraController controlador;
  const _VisorCamara({required this.controlador});

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: controlador.value.previewSize?.height ?? 1,
          height: controlador.value.previewSize?.width ?? 1,
          child: CameraPreview(controlador),
        ),
      ),
    );
  }
}

class _PintorVisorOverlay extends CustomPainter {
  final double scanValue;
  const _PintorVisorOverlay({required this.scanValue});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - 40;
    final marcoSize = size.width * 0.78;
    final marcoRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: marcoSize,
      height: marcoSize,
    );

    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(marcoRect, const Radius.circular(16)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      path,
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );

    final pincelMarco = Paint()
      ..color = Colores.dorado.withValues(alpha: 0.7)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    const esqL = 24.0;

    canvas.drawArc(
        Rect.fromLTWH(marcoRect.left, marcoRect.top, esqL * 2, esqL * 2),
        3.14159, 0.5, false, pincelMarco);
    canvas.drawLine(marcoRect.topLeft + const Offset(0, esqL),
        marcoRect.topLeft + const Offset(0, esqL * 2.2), pincelMarco);
    canvas.drawLine(marcoRect.topLeft + const Offset(esqL, 0),
        marcoRect.topLeft + const Offset(esqL * 2.2, 0), pincelMarco);

    canvas.drawLine(marcoRect.topRight - const Offset(esqL * 2.2, 0),
        marcoRect.topRight - const Offset(esqL, 0), pincelMarco);
    canvas.drawLine(marcoRect.topRight + const Offset(0, esqL),
        marcoRect.topRight + const Offset(0, esqL * 2.2), pincelMarco);

    canvas.drawLine(marcoRect.bottomLeft - const Offset(0, esqL * 2.2),
        marcoRect.bottomLeft - const Offset(0, esqL), pincelMarco);
    canvas.drawLine(marcoRect.bottomLeft + const Offset(esqL, 0),
        marcoRect.bottomLeft + const Offset(esqL * 2.2, 0), pincelMarco);

    canvas.drawLine(marcoRect.bottomRight - const Offset(esqL * 2.2, 0),
        marcoRect.bottomRight - const Offset(esqL, 0), pincelMarco);
    canvas.drawLine(marcoRect.bottomRight - const Offset(0, esqL * 2.2),
        marcoRect.bottomRight - const Offset(0, esqL), pincelMarco);
  }

  @override
  bool shouldRepaint(_PintorVisorOverlay old) => old.scanValue != scanValue;
}

class _TopBar extends StatelessWidget {
  final VoidCallback onVolver;
  const _TopBar({required this.onVolver});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: onVolver,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 18),
            ),
          ),

          const Spacer(),

          const Text(
            'ANÁLISIS EN VIVO',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: 2,
            ),
          ),

          const Spacer(),

          _IndicadorREC(),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.2);
  }
}

class _IndicadorREC extends StatefulWidget {
  @override
  State<_IndicadorREC> createState() => _IndicadorRECState();
}

class _IndicadorRECState extends State<_IndicadorREC>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: 900.ms)..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colores.noApta.withValues(alpha: 0.5 + _ctrl.value * 0.5),
              ),
            ),
            const SizedBox(width: 5),
            Text(
              'EN VIVO',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.7),
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IndicadoresLive extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _ChipInfo(texto: 'YOLO · TFLite'),
          const SizedBox(width: 8),
          _ChipInfo(texto: '640 × 640'),
          const SizedBox(width: 8),
          _ChipInfo(texto: 'En dispositivo'),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms);
  }
}

class _ChipInfo extends StatelessWidget {
  final String texto;
  const _ChipInfo({required this.texto});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 9,
          color: Colors.white60,
          letterSpacing: 0.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PanelInferior extends StatelessWidget {
  final VoidCallback? onCapturar;
  final bool capturando;
  final bool camaraLista;
  final VoidCallback onToggleFlash;
  final VoidCallback? onCambiarCamara;
  final IconData flashIcon;
  final bool flashActivo;

  const _PanelInferior({
    required this.onCapturar,
    required this.capturando,
    required this.camaraLista,
    required this.onToggleFlash,
    required this.onCambiarCamara,
    required this.flashIcon,
    required this.flashActivo,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 32,
        right: 32,
        top: 28,
        bottom: MediaQuery.of(context).padding.bottom + 28,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.7),
            Colors.black.withValues(alpha: 0.92),
          ],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            camaraLista
                ? 'Posiciona la muestra dentro del marco'
                : 'Iniciando cámara…',
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.65),
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _BotonControl(
                icono: flashIcon,
                activo: flashActivo,
                onTap: onToggleFlash,
              ),
              GestureDetector(
                onTap: onCapturar,
                child: AnimatedContainer(
                  duration: 200.ms,
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: capturando
                        ? Colors.white.withValues(alpha: 0.3)
                        : Colors.white,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.4),
                      width: 4,
                    ),
                    boxShadow: capturando
                        ? []
                        : [
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.3),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                  ),
                  child: capturando
                      ? const Padding(
                          padding: EdgeInsets.all(22),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const SizedBox(),
                ),
              ),
              _BotonControl(
                icono: Icons.flip_camera_ios_outlined,
                activo: false,
                onTap: onCambiarCamara,
                deshabilitado: onCambiarCamara == null,
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.3);
  }
}

class _BotonControl extends StatelessWidget {
  final IconData icono;
  final bool activo;
  final VoidCallback? onTap;
  final bool deshabilitado;

  const _BotonControl({
    required this.icono,
    required this.activo,
    required this.onTap,
    this.deshabilitado = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: deshabilitado ? null : onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: activo
              ? Colores.dorado.withValues(alpha: 0.25)
              : Colors.white.withValues(alpha: 0.1),
          border: Border.all(
            color: activo
                ? Colores.dorado.withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.2),
            width: 1.5,
          ),
        ),
        child: Icon(
          icono,
          color: activo ? Colores.dorado : Colors.white.withValues(alpha: 0.7),
          size: 22,
        ),
      ),
    );
  }
}

class _CargandoCamara extends StatelessWidget {
  const _CargandoCamara();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Colores.dorado, strokeWidth: 2),
          SizedBox(height: 16),
          Text('Iniciando cámara…',
              style: TextStyle(color: Colors.white60, fontSize: 14)),
        ],
      ),
    );
  }
}

class _ErrorCamara extends StatelessWidget {
  final String mensaje;
  const _ErrorCamara({required this.mensaje});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.camera_alt_outlined, color: Colors.white38, size: 56),
            const SizedBox(height: 16),
            Text(mensaje,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54, fontSize: 14)),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Volver', style: TextStyle(color: Colores.dorado)),
            ),
          ],
        ),
      ),
    );
  }
}
