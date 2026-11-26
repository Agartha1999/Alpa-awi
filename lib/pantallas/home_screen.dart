import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../constantes/colores.dart';
import '../servicios/proveedor_analisis.dart';
import '../servicios/proveedor_tema.dart';
import 'camara_screen.dart';
import 'historial_screen.dart';
import 'resultado_deteccion_screen.dart';
import 'resultado_homogeneidad_screen.dart';

class HomeScreen extends StatefulWidget {
  final List<CameraDescription> camaras;
  const HomeScreen({super.key, required this.camaras});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _picker = ImagePicker();

  Future<void> _abrirGaleria(bool esHomogeneidad) async {
    final xFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 92);
    if (xFile == null || !mounted) return;
    _analizar(File(xFile.path), esHomogeneidad);
  }

  void _abrirCamara(bool esHomogeneidad) {
    if (widget.camaras.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se encontro camara disponible'), backgroundColor: Colores.noApta),
      );
      return;
    }

    Navigator.of(context).push(_rutaSlide(
      CamaraScreen(camaras: widget.camaras, esHomogeneidad: esHomogeneidad),
    ));
  }

  Future<void> _analizar(File imagen, bool esHomogeneidad) async {
    final proveedor = context.read<ProveedorAnalisis>();
    if (esHomogeneidad) {
      final resultado = await proveedor.analizarHomogeneidad(imagen);
      if (resultado != null && mounted) {
        Navigator.of(context).push(_rutaSlide(ResultadoHomogeneidadScreen(
          imagen: imagen,
          resultado: resultado,
          mascaraVelo: proveedor.ultimaMascaraVelo,
          grisRoi: proveedor.ultimaGrisRoi,
        )));
      }
      return;
    }

    final resultado = await proveedor.analizarDeteccion(imagen);
    if (resultado != null && mounted) {
      Navigator.of(context).push(_rutaSlide(ResultadoDeteccionScreen(resultado: resultado)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Paleta.of(context);
    final proveedor = context.watch<ProveedorAnalisis>();

    return Scaffold(
      backgroundColor: p.fondo,
      body: Stack(
        children: [
          Column(
            children: [
              _Header(camaras: widget.camaras.length),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                    children: [
                      _ResumenOperativo(camaras: widget.camaras.length),
                      const SizedBox(height: 18),
                      _ModuloAnalisis(
                        titulo: 'Deteccion de impurezas',
                        subtitulo: 'Identifica pajillas y particulas con cajas de evidencia.',
                        icono: Icons.center_focus_strong_outlined,
                        primario: 'Usar camara',
                        secundario: 'Subir imagen',
                        onPrimario: () => _abrirCamara(false),
                        onSecundario: () => _abrirGaleria(false),
                      ),
                      const SizedBox(height: 14),
                      _ModuloAnalisis(
                        titulo: 'Homogeneidad de cinta',
                        subtitulo: 'Segmenta la cinta y calcula metricas de uniformidad.',
                        icono: Icons.timeline_outlined,
                        primario: 'Usar camara',
                        secundario: 'Subir imagen',
                        onPrimario: () => _abrirCamara(true),
                        onSecundario: () => _abrirGaleria(true),
                      ),
                      const SizedBox(height: 14),
                      _HistorialCard(
                        onTap: () => Navigator.of(context).push(_rutaSlide(const HistorialScreen())),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (proveedor.analizando) _CapaProcesando(mensaje: proveedor.mensajeProgreso),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int camaras;
  const _Header({required this.camaras});

  @override
  Widget build(BuildContext context) {
    final tema = context.watch<ProveedorTema>();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 14,
        20,
        18,
      ),
      decoration: const BoxDecoration(
        color: Colores.azulAndino,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(22),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x330A3A5A),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Image.asset(
                'assets/imagenes/alpaca.jfif',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('AlpaNawi', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 2),
                Text('Control de calidad de fibra', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.82))),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cambiar tema',
            onPressed: tema.alternar,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              foregroundColor: Colors.white,
            ),
            icon: Icon(tema.esOscuro ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
        ],
      ),
    );
  }
}

class _ResumenOperativo extends StatelessWidget {
  final int camaras;
  const _ResumenOperativo({required this.camaras});

  @override
  Widget build(BuildContext context) {
    final p = Paleta.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.tarjeta,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.borde),
        boxShadow: [
          BoxShadow(
            color: p.sombra.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Panel de analisis', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.texto)),
                const SizedBox(height: 6),
                Text('Selecciona el tipo de evaluacion y conserva evidencia para informes.', style: TextStyle(fontSize: 13, height: 1.35, color: p.texto2)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _EstadoChip(texto: camaras > 0 ? 'Camara lista' : 'Sin camara', activo: camaras > 0),
        ],
      ),
    ).animate().fadeIn(duration: 250.ms).slideY(begin: 0.04);
  }
}

class _EstadoChip extends StatelessWidget {
  final String texto;
  final bool activo;
  const _EstadoChip({required this.texto, required this.activo});

  @override
  Widget build(BuildContext context) {
    final color = activo ? Colores.apta : Colores.observada;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(texto, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

class _ModuloAnalisis extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final IconData icono;
  final String primario;
  final String secundario;
  final VoidCallback onPrimario;
  final VoidCallback onSecundario;

  const _ModuloAnalisis({
    required this.titulo,
    required this.subtitulo,
    required this.icono,
    required this.primario,
    required this.secundario,
    required this.onPrimario,
    required this.onSecundario,
  });

  @override
  Widget build(BuildContext context) {
    final p = Paleta.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.tarjeta,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.borde),
        boxShadow: [
          BoxShadow(
            color: p.sombra.withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colores.grisClaro,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icono, color: Colores.azulAndino, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.texto)),
                    const SizedBox(height: 4),
                    Text(subtitulo, style: TextStyle(fontSize: 12, height: 1.35, color: p.texto2)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onPrimario,
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: Text(primario),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colores.azulAndino,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    minimumSize: const Size(0, 46),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onSecundario,
                  icon: const Icon(Icons.upload_file_outlined, size: 18),
                  label: Text(secundario),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colores.azulAndino,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Colores.azulAndino),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    minimumSize: const Size(0, 46),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 250.ms).slideY(begin: 0.04);
  }
}

class _HistorialCard extends StatelessWidget {
  final VoidCallback onTap;
  const _HistorialCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Paleta.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colores.azulAndino,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.borde),
            boxShadow: [
              BoxShadow(
                color: Colores.azulOscuro.withValues(alpha: 0.18),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.folder_open_outlined, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Historial e informes', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
                    const SizedBox(height: 2),
                    Text('Revisa evidencias, opiniones y exportaciones.', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.82))),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.white.withValues(alpha: 0.8)),
            ],
          ),
        ),
      ),
    );
  }
}

class _CapaProcesando extends StatelessWidget {
  final String mensaje;
  const _CapaProcesando({required this.mensaje});

  @override
  Widget build(BuildContext context) {
    final p = Paleta.of(context);
    return Positioned.fill(
      child: Container(
        color: p.fondo.withValues(alpha: 0.9),
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: p.tarjeta,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.borde),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 42, height: 42, child: CircularProgressIndicator(strokeWidth: 3, color: Colores.azulAndino)),
                const SizedBox(height: 14),
                Text(mensaje, style: TextStyle(fontSize: 14, color: p.texto2, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

PageRoute _rutaSlide(Widget destino) => PageRouteBuilder(
      transitionDuration: 260.ms,
      pageBuilder: (_, _, _) => destino,
      transitionsBuilder: (_, anim, _, child) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0.03, 0), end: Offset.zero)
              .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    );
