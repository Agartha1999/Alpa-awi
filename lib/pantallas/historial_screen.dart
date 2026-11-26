import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../constantes/colores.dart';
import '../modelos/deteccion.dart';
import '../modelos/registro_historial.dart';
import '../modelos/tipo_calidad.dart';
import '../servicios/base_datos_servicio.dart';
import '../servicios/exportador_informe_servicio.dart';
import '../widgets/caja_deteccion.dart';

class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  final _db = BaseDatosServicio();
  List<RegistroHistorial> _registros = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarRegistros();
  }

  Future<void> _cargarRegistros() async {
    final registros = await _db.obtenerTodos();
    if (!mounted) return;
    setState(() {
      _registros = registros;
      _cargando = false;
    });
  }

  Future<void> _eliminarRegistro(int id) async {
    await _db.eliminar(id);
    _cargarRegistros();
  }

  Future<void> _eliminarTodo() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Paleta.of(ctx).tarjeta,
        title: Text(
          '¿Eliminar todo el historial?',
          style: TextStyle(color: Paleta.of(ctx).texto, fontSize: 16),
        ),
        content: Text(
          'Esta acción no se puede deshacer.',
          style: TextStyle(color: Paleta.of(ctx).texto3, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(color: Colores.grisMedio)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar', style: TextStyle(color: Colores.noApta)),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      await _db.eliminarTodo();
      _cargarRegistros();
    }
  }

  TipoCalidad _calidadDesdeString(String c) {
    switch (c) {
      case 'apta':
        return TipoCalidad.apta;
      case 'observada':
        return TipoCalidad.observada;
      default:
        return TipoCalidad.noApta;
    }
  }

  void _abrirDetalle(RegistroHistorial registro) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: 400.ms,
        pageBuilder: (_, _, _) => _DetalleRegistroScreen(registro: registro),
        transitionsBuilder: (_, anim, _, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    ).then((_) => _cargarRegistros());
  }

  @override
  Widget build(BuildContext context) {
    final p = Paleta.of(context);

    return Scaffold(
      backgroundColor: p.fondo,
      body: SafeArea(
        child: Column(
          children: [
            _construirHeader(),
            Expanded(
              child: _cargando
                  ? const Center(
                      child: CircularProgressIndicator(color: Colores.dorado),
                    )
                  : _registros.isEmpty
                      ? _construirVacio(p)
                      : _construirLista(p),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
      decoration: const BoxDecoration(
        color: Colores.azulAndino,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(22),
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
              ),
              child: Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 16),
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HISTORIAL',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 2,
                ),
              ),
              Text(
                'Muestras analizadas',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          const Spacer(),
          if (_registros.isNotEmpty)
            GestureDetector(
              onTap: _eliminarTodo,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
                ),
                child: const Text(
                  'BORRAR',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _construirVacio(Paleta p) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_rounded, size: 64, color: p.texto4.withValues(alpha: 0.5)),
          const SizedBox(height: 16),
          Text(
            'Sin registros aún',
            style: TextStyle(fontSize: 16, color: p.texto3),
          ),
          const SizedBox(height: 6),
          Text(
            'Analiza una muestra para verla aquí',
            style: TextStyle(fontSize: 12, color: p.texto4),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _construirLista(Paleta p) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
      itemCount: _registros.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final reg = _registros[index];
        final calidad = _calidadDesdeString(reg.calidad);
        return _TarjetaRegistro(
          registro: reg,
          calidad: calidad,
          onEliminar: () => _eliminarRegistro(reg.id!),
          onAbrir: () => _abrirDetalle(reg),
          p: p,
        ).animate().fadeIn(delay: Duration(milliseconds: index * 60)).slideY(begin: 0.15);
      },
    );
  }
}

class _TarjetaRegistro extends StatelessWidget {
  final RegistroHistorial registro;
  final TipoCalidad calidad;
  final VoidCallback onEliminar;
  final VoidCallback onAbrir;
  final Paleta p;

  const _TarjetaRegistro({
    required this.registro,
    required this.calidad,
    required this.onEliminar,
    required this.onAbrir,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    final fecha = registro.fechaHora;
    final fechaStr =
        '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
    final horaStr =
        '${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';

    return Dismissible(
      key: ValueKey(registro.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onEliminar(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colores.noApta.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colores.noApta),
      ),
      child: GestureDetector(
        onTap: onAbrir,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.tarjeta,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.borde),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: _construirMiniatura(),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: calidad.color,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          calidad.etiqueta,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: calidad.color,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$fechaStr  $horaStr',
                          style: TextStyle(
                            fontSize: 10,
                            color: p.texto4,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (registro.tipoAnalisis == 'deteccion') ...[
                          _ChipConteo(label: 'Paj', valor: registro.pajillas, color: Colores.colorPajilla),
                          const SizedBox(width: 10),
                          _ChipConteo(label: 'Par', valor: registro.particulas, color: Colores.colorParticula),
                        ] else
                          _ChipConteo(label: 'Homog', valor: registro.homogeneidad['votosBaja'] as int? ?? 0, color: calidad.color),
                        const Spacer(),
                        Icon(Icons.chevron_right, color: p.texto4, size: 18),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _construirMiniatura() {
    final archivo = File(registro.rutaImagen);
    return FutureBuilder<bool>(
      future: archivo.exists(),
      builder: (context, snap) {
        if (snap.data == true) {
          return Image.file(
            archivo,
            width: 52,
            height: 52,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _miniaturaVacio(),
          );
        }
        return _miniaturaVacio();
      },
    );
  }

  Widget _miniaturaVacio() {
    return Container(
      width: 52,
      height: 52,
      color: p.elevado,
      child: Icon(Icons.image_not_supported_outlined,
          color: p.texto4, size: 20),
    );
  }
}

class _ChipConteo extends StatelessWidget {
  final String label;
  final int valor;
  final Color color;

  const _ChipConteo({
    required this.label,
    required this.valor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 3),
        Text(
          '$valor $label',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }
}

class _DetalleRegistroScreen extends StatelessWidget {
  final RegistroHistorial registro;

  const _DetalleRegistroScreen({required this.registro});

  TipoCalidad get _calidad {
    switch (registro.calidad) {
      case 'apta':
        return TipoCalidad.apta;
      case 'observada':
        return TipoCalidad.observada;
      default:
        return TipoCalidad.noApta;
    }
  }

  @override
  Widget build(BuildContext context) {
    final calidad = _calidad;
    final p = Paleta.of(context);
    final fecha = registro.fechaHora;
    final fechaStr =
        '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
    final horaStr =
        '${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';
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
                    Positioned.fill(child: _construirImagen()),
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
                child: _PanelDetalleHistorial(
                  registro: registro,
                  calidad: calidad,
                  p: p,
                  fechaStr: fechaStr,
                  horaStr: horaStr,
                  onEditarOpinion: () => _editarOpinion(context),
                  onExportar: () => _exportarInforme(context),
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
            child: Stack(
              fit: StackFit.expand,
              children: [
                _construirImagen(),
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
              ],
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

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: calidad.colorFondo,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: calidad.color.withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: calidad.color.withValues(alpha: 0.15),
                              border: Border.all(
                                  color: calidad.color.withValues(alpha: 0.4), width: 2),
                            ),
                            child: Center(
                              child: Text(
                                calidad.icono,
                                style: TextStyle(fontSize: 22, color: calidad.color),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  calidad.etiqueta,
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                    color: calidad.color,
                                    letterSpacing: 2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  calidad.descripcion,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: p.texto3,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 400.ms),

                    const SizedBox(height: 20),

                    Row(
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
                          registro.tipoAnalisis == 'deteccion'
                              ? 'DETECCIONES'
                              : 'HOMOGENEIDAD',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: p.texto3,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (registro.tipoAnalisis == 'deteccion')
                    Row(
                      children: [
                        Expanded(
                          child: _ChipDetalle(
                            etiqueta: 'Pajillas',
                            valor: registro.pajillas,
                            color: Colores.colorPajilla,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ChipDetalle(
                            etiqueta: 'Partículas',
                            valor: registro.particulas,
                            color: Colores.colorParticula,
                          ),
                        ),
                      ],
                    ).animate().fadeIn(delay: 150.ms)
                    else
                      _BloqueHomogeneidad(datos: registro.homogeneidad, p: p),

                    const SizedBox(height: 20),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: p.tarjeta,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.borde),
                      ),
                      child: Column(
                        children: [
                          _filaMeta('Fecha', '$fechaStr · $horaStr', p),
                          Divider(color: p.borde, height: 16),
                          _filaMeta('Total detecciones', '${registro.totalDetecciones}', p),
                          Divider(color: p.borde, height: 16),
                          _filaMeta('Confianza promedio', '${(registro.confianzaPromedio * 100).toStringAsFixed(1)}%', p),
                        ],
                      ),
                    ).animate().fadeIn(delay: 300.ms),

                    const SizedBox(height: 16),

                    _BloqueEspecialista(registro: registro, p: p),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _editarOpinion(context),
                            icon: const Icon(Icons.edit_note, size: 18),
                            label: const Text('Opinión especialista'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _exportarInforme(context),
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: const Text('Descargar informe'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colores.azulAndino,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.15)),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new,
                            color: Colors.white, size: 16),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: calidad.color.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        calidad.etiqueta,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: calidad.color,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirImagen() {
    final archivo = File(registro.rutaImagen);
    return FutureBuilder<bool>(
      future: archivo.exists(),
      builder: (context, snap) {
        if (snap.data == true) {
          return Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                onTap: () => _abrirInspectorHistorial(context, archivo),
                child: Image.file(
                  archivo,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Container(
                    color: Paleta.oscuro.elevado,
                    child: const Center(
                      child: Icon(Icons.broken_image_outlined,
                          color: Colores.grisOscuro, size: 48),
                    ),
                  ),
                ),
              ),
              if (registro.detecciones.isNotEmpty &&
                  registro.anchoImagen != null &&
                  registro.altoImagen != null)
                CustomPaint(
                  painter: PintorDetecciones(
                    detecciones: registro.detecciones,
                    anchoImagen: registro.anchoImagen!,
                    altoImagen: registro.altoImagen!,
                  ),
                ),
              Positioned(
                top: 16,
                right: 16,
                child: GestureDetector(
                  onTap: () => _abrirInspectorHistorial(context, archivo),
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
            ],
          );
        }
        return Container(
          color: Paleta.oscuro.elevado,
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.image_not_supported_outlined,
                    color: Colores.grisOscuro, size: 48),
                SizedBox(height: 8),
                Text(
                  'Imagen no disponible',
                  style: TextStyle(color: Colores.grisOscuro, fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _abrirInspectorHistorial(BuildContext context, File archivo) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _InspectorHistorialScreen(
          imagen: archivo,
          registro: registro,
        ),
      ),
    );
  }

  Future<void> _editarOpinion(BuildContext context) async {
    if (registro.id == null) return;
    final nombreCtrl = TextEditingController(text: registro.especialistaNombre ?? '');
    final opinionCtrl = TextEditingController(text: registro.especialistaOpinion ?? '');
    final recomendacionCtrl = TextEditingController(text: registro.especialistaRecomendacion ?? '');

    final guardar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Opinión de especialista'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nombreCtrl, decoration: const InputDecoration(labelText: 'Especialista')),
              TextField(controller: opinionCtrl, decoration: const InputDecoration(labelText: 'Opinión'), maxLines: 3),
              TextField(controller: recomendacionCtrl, decoration: const InputDecoration(labelText: 'Recomendación'), maxLines: 3),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
        ],
      ),
    );

    if (guardar == true) {
      await BaseDatosServicio().actualizarOpinionEspecialista(
        id: registro.id!,
        nombre: nombreCtrl.text.trim(),
        opinion: opinionCtrl.text.trim(),
        recomendacion: recomendacionCtrl.text.trim(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Opinión guardada. Reabre el registro para verla actualizada.')),
        );
      }
    }
  }

  Future<void> _exportarInforme(BuildContext context) async {
    try {
      final actualizado = registro.id == null
          ? registro
          : await BaseDatosServicio().obtenerPorId(registro.id!) ?? registro;
      final archivos = await ExportadorInformeServicio.exportar(actualizado);
      if (!context.mounted) return;
      final carpeta = archivos.isEmpty ? 'informes_alpanawi' : archivos.first.parent.path;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Informe descargado'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Se descargó el informe en:'),
                const SizedBox(height: 12),
                SelectableText(carpeta),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Listo'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo exportar: $e')),
        );
      }
    }
  }
}

class _PanelDetalleHistorial extends StatelessWidget {
  final RegistroHistorial registro;
  final TipoCalidad calidad;
  final Paleta p;
  final String fechaStr;
  final String horaStr;
  final VoidCallback onEditarOpinion;
  final VoidCallback onExportar;

  const _PanelDetalleHistorial({
    required this.registro,
    required this.calidad,
    required this.p,
    required this.fechaStr,
    required this.horaStr,
    required this.onEditarOpinion,
    required this.onExportar,
  });

  @override
  Widget build(BuildContext context) {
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
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: calidad.colorFondo,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: calidad.color.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Text(calidad.icono, style: TextStyle(fontSize: 24, color: calidad.color)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      calidad.etiqueta,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: calidad.color,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.tarjeta,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.borde),
              ),
              child: Column(
                children: [
                  _filaMeta('Fecha', fechaStr, p),
                  Divider(color: p.borde, height: 16),
                  _filaMeta('Hora', horaStr, p),
                  Divider(color: p.borde, height: 16),
                  _filaMeta('Pajillas', '${registro.pajillas}', p),
                  Divider(color: p.borde, height: 16),
                  _filaMeta('Partículas', '${registro.particulas}', p),
                  Divider(color: p.borde, height: 16),
                  _filaMeta('Confianza promedio', '${(registro.confianzaPromedio * 100).toStringAsFixed(1)}%', p),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (registro.tipoAnalisis == 'homogeneidad')
              _BloqueHomogeneidad(datos: registro.homogeneidad, p: p),
            if (registro.tipoAnalisis == 'homogeneidad')
              const SizedBox(height: 14),
            _BloqueEspecialista(registro: registro, p: p),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEditarOpinion,
                    icon: const Icon(Icons.edit_note, size: 18),
                    label: const Text('Opinión'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onExportar,
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Descargar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colores.azulAndino,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Widget _filaMeta(String label, String valor, Paleta p) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: TextStyle(fontSize: 11, color: p.texto3)),
      Text(valor,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w700, color: p.texto2)),
    ],
  );
}

class _BloqueEspecialista extends StatelessWidget {
  final RegistroHistorial registro;
  final Paleta p;

  const _BloqueEspecialista({required this.registro, required this.p});

  @override
  Widget build(BuildContext context) {
    final nombre = registro.especialistaNombre?.trim();
    final opinion = registro.especialistaOpinion?.trim();
    final recomendacion = registro.especialistaRecomendacion?.trim();
    final vacio = (nombre == null || nombre.isEmpty) &&
        (opinion == null || opinion.isEmpty) &&
        (recomendacion == null || recomendacion.isEmpty);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.tarjeta,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.borde),
      ),
      child: vacio
          ? Text(
              'Sin opinión de especialista registrada.',
              style: TextStyle(fontSize: 12, color: p.texto4),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _textoEspecialista('Especialista', nombre ?? '', p),
                const SizedBox(height: 8),
                _textoEspecialista('Opinión', opinion ?? '', p),
                const SizedBox(height: 8),
                _textoEspecialista('Recomendación', recomendacion ?? '', p),
              ],
            ),
    );
  }

  Widget _textoEspecialista(String label, String valor, Paleta p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: p.texto4, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(valor.isEmpty ? '-' : valor, style: TextStyle(fontSize: 12, color: p.texto2, height: 1.35)),
      ],
    );
  }
}

class _InspectorHistorialScreen extends StatefulWidget {
  final File imagen;
  final RegistroHistorial registro;

  const _InspectorHistorialScreen({
    required this.imagen,
    required this.registro,
  });

  @override
  State<_InspectorHistorialScreen> createState() =>
      _InspectorHistorialScreenState();
}

class _InspectorHistorialScreenState extends State<_InspectorHistorialScreen> {
  bool _mostrarAnalisis = true;
  String? _claseSeleccionada;

  @override
  Widget build(BuildContext context) {
    final registro = widget.registro;
    final esDeteccion = registro.tipoAnalisis == 'deteccion';
    final detecciones = _deteccionesFiltradas();

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(widget.imagen, fit: BoxFit.contain),
                    if (_mostrarAnalisis &&
                        esDeteccion &&
                        detecciones.isNotEmpty &&
                        registro.anchoImagen != null &&
                        registro.altoImagen != null)
                      CustomPaint(
                        painter: PintorDetecciones(
                          detecciones: detecciones,
                          anchoImagen: registro.anchoImagen!,
                          altoImagen: registro.altoImagen!,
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
              child: esDeteccion
                  ? _barraDeteccion(registro)
                  : _barraHomogeneidad(registro),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barraDeteccion(RegistroHistorial registro) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.64),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _FiltroClase(
                  texto: 'Paj ${registro.pajillas}',
                  activo: _claseSeleccionada == 'pajilla',
                  color: Colores.colorPajilla,
                  onTap: () => _alternarClase('pajilla'),
                ),
                const SizedBox(width: 8),
                _FiltroClase(
                  texto: 'Par ${registro.particulas}',
                  activo: _claseSeleccionada == 'particula',
                  color: Colores.colorParticula,
                  onTap: () => _alternarClase('particula'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _BotonInspector(
          activo: _mostrarAnalisis,
          onTap: () => setState(() => _mostrarAnalisis = !_mostrarAnalisis),
        ),
      ],
    );
  }

  Widget _barraHomogeneidad(RegistroHistorial registro) {
    final decision = registro.homogeneidad['decision'] as String? ?? registro.calidad;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.64),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        decision,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
    );
  }

  void _alternarClase(String clase) {
    setState(() {
      _claseSeleccionada = _claseSeleccionada == clase ? null : clase;
      _mostrarAnalisis = true;
    });
  }

  List<Deteccion> _deteccionesFiltradas() {
    final detecciones = widget.registro.detecciones;
    if (_claseSeleccionada == null) return detecciones;
    return detecciones
        .where((d) => _coincideClase(d.clase, _claseSeleccionada!))
        .toList();
  }

  bool _coincideClase(String clase, String filtro) {
    final normalizada = clase.toLowerCase();
    if (filtro == 'particula') {
      return normalizada == 'particula' || normalizada == 'partícula';
    }
    return normalizada == filtro;
  }
}

class _FiltroClase extends StatelessWidget {
  final String texto;
  final bool activo;
  final Color color;
  final VoidCallback onTap;

  const _FiltroClase({
    required this.texto,
    required this.activo,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: activo ? 0.26 : 0.12),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: color.withValues(alpha: activo ? 0.85 : 0.35)),
        ),
        child: Text(
          texto,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _BotonInspector extends StatelessWidget {
  final bool activo;
  final VoidCallback onTap;

  const _BotonInspector({required this.activo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.64),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          activo ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: activo ? Colores.dorado : Colors.white54,
        ),
      ),
    );
  }
}

class _BloqueHomogeneidad extends StatelessWidget {
  final Map<String, dynamic> datos;
  final Paleta p;

  const _BloqueHomogeneidad({required this.datos, required this.p});

  @override
  Widget build(BuildContext context) {
    if (datos.isEmpty) {
      return Text(
        'Sin detalle de homogeneidad guardado.',
        style: TextStyle(fontSize: 12, color: p.texto4),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.tarjeta,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.borde),
      ),
      child: Column(
        children: [
          _filaMeta('Método 1', '${datos['metodo1']} · CV ${(datos['cv1'] as num).toStringAsFixed(3)}', p),
          Divider(color: p.borde, height: 16),
          _filaMeta('Método 2', '${datos['metodo2']} · CV ${(datos['cv2'] as num).toStringAsFixed(3)}', p),
          Divider(color: p.borde, height: 16),
          _filaMeta('Método 3', '${datos['metodo3']} · H ${(datos['homogeneidad3'] as num).toStringAsFixed(3)}', p),
          Divider(color: p.borde, height: 16),
          _filaMeta('Método 4', '${datos['metodo4']} · CV ${(datos['cv4'] as num).toStringAsFixed(3)}', p),
        ],
      ),
    ).animate().fadeIn(delay: 150.ms);
  }
}

class _ChipDetalle extends StatelessWidget {
  final String etiqueta;
  final int valor;
  final Color color;

  const _ChipDetalle({
    required this.etiqueta,
    required this.valor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1),
      ),
      child: Column(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$valor',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: color,
              height: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            etiqueta,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: Colores.grisMedio,
              letterSpacing: 0.3,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
