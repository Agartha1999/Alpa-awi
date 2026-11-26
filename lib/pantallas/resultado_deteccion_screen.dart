import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constantes/colores.dart';
import '../constantes/umbrales.dart';
import '../modelos/deteccion.dart';
import '../modelos/resultado_analisis.dart';
import '../modelos/tipo_calidad.dart';
import '../widgets/caja_deteccion.dart';

class ResultadoDeteccionScreen extends StatefulWidget {
  final ResultadoAnalisis resultado;
  const ResultadoDeteccionScreen({super.key, required this.resultado});

  @override
  State<ResultadoDeteccionScreen> createState() => _ResultadoDeteccionScreenState();
}

class _ResultadoDeteccionScreenState extends State<ResultadoDeteccionScreen> {
  bool _mostrarBoxes = true;
  String? _claseSeleccionada;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      switch (widget.resultado.calidad) {
        case TipoCalidad.apta: HapticFeedback.lightImpact();
        case TipoCalidad.observada: HapticFeedback.mediumImpact();
        case TipoCalidad.noApta: HapticFeedback.heavyImpact();
      }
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
                        resultado: r,
                        mostrarBoxes: _mostrarBoxes,
                        claseSeleccionada: _claseSeleccionada,
                        onToggle: () =>
                            setState(() => _mostrarBoxes = !_mostrarBoxes),
                        onAbrirInspector: _abrirInspector,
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
                child: _PanelDeteccion(
                  resultado: r,
                  p: p,
                  claseSeleccionada: _claseSeleccionada,
                  onClase: _alternarClase,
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
          Positioned(top: 0, left: 0, right: 0, height: alturaImagen, child: _AreaImagen(resultado: r, mostrarBoxes: _mostrarBoxes, claseSeleccionada: _claseSeleccionada, onToggle: () => setState(() => _mostrarBoxes = !_mostrarBoxes), onAbrirInspector: _abrirInspector)),

          Positioned(
            top: alturaImagen - 24, left: 0, right: 0, bottom: 0,
            child: Container(
              decoration: BoxDecoration(color: p.fondo, borderRadius: const BorderRadius.only(topLeft: Radius.circular(28), topRight: Radius.circular(28))),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(left: 22, right: 22, top: 20, bottom: MediaQuery.of(context).padding.bottom + 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: p.borde, borderRadius: BorderRadius.circular(2)))),
                  const SizedBox(height: 20),

                  _TarjetaVeredicto(calidad: r.calidad, confianza: r.confianzaPromedio, p: p),
                  const SizedBox(height: 20),

                  _seccionTitulo('DETECCIONES', p),
                  const SizedBox(height: 12),

                  Row(children: [
                    Expanded(child: _ChipConteo(etiqueta: 'Pajillas', valor: r.totalPajillas, color: Colores.colorPajilla, activo: _claseSeleccionada == 'pajilla', onTap: () => _alternarClase('pajilla'))),
                    const SizedBox(width: 10),
                    Expanded(child: _ChipConteo(etiqueta: 'Partículas', valor: r.totalParticulas, color: Colores.colorParticula, activo: _claseSeleccionada == 'particula', onTap: () => _alternarClase('particula'))),
                  ]),

                  const SizedBox(height: 20),

                  _seccionTitulo('UMBRALES', p),
                  const SizedBox(height: 10),
                  Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: p.tarjeta, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.borde)), child: Column(children: [
                    _FilaUmbral(etiqueta: 'Total de imperfecciones', valor: r.totalDetecciones, apta: Umbrales.imperfeccionesApta, noApta: Umbrales.imperfeccionesObservada, color: r.calidad.color, p: p),
                  ])),

                  const SizedBox(height: 28),

                  SizedBox(width: double.infinity, height: 52, child: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: const Text('Nueva Muestra', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(backgroundColor: Colores.azulAndino, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  )),
                ]),
              ),
            ),
          ),

          Positioned(top: 0, left: 0, right: 0, child: SafeArea(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: Row(children: [
            GestureDetector(onTap: () => Navigator.pop(context), child: Container(width: 38, height: 38, decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 16))),
            const Spacer(),
            Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20), border: Border.all(color: r.calidad.color.withValues(alpha: 0.5))), child: Text(r.calidad.etiqueta, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: r.calidad.color, letterSpacing: 1))),
          ])))),
        ],
      ),
    );
  }

  void _abrirInspector() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _InspectorDeteccionScreen(resultado: widget.resultado),
      ),
    );
  }

  void _alternarClase(String clase) {
    setState(() {
      _claseSeleccionada = _claseSeleccionada == clase ? null : clase;
      _mostrarBoxes = true;
    });
  }

  Widget _seccionTitulo(String texto, Paleta p) {
    return Row(children: [
      Container(width: 3, height: 16, decoration: BoxDecoration(color: Colores.dorado, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 10),
      Text(texto, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.texto3, letterSpacing: 2)),
    ]);
  }
}

class _AreaImagen extends StatelessWidget {
  final ResultadoAnalisis resultado;
  final bool mostrarBoxes;
  final String? claseSeleccionada;
  final VoidCallback onToggle;
  final VoidCallback onAbrirInspector;
  const _AreaImagen({required this.resultado, required this.mostrarBoxes, required this.claseSeleccionada, required this.onToggle, required this.onAbrirInspector});

  @override
  Widget build(BuildContext context) {
    final p = Paleta.of(context);
    return Stack(fit: StackFit.expand, children: [
      GestureDetector(
        onTap: onAbrirInspector,
        child: Image.file(resultado.imagen, fit: BoxFit.contain),
      ),
      Positioned(bottom: 0, left: 0, right: 0, height: 80, child: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, p.fondo.withValues(alpha: 0.8)])))),
      if (mostrarBoxes) CustomPaint(painter: PintorDetecciones(detecciones: _deteccionesFiltradas(), anchoImagen: resultado.anchoImagen, altoImagen: resultado.altoImagen)),
      Positioned(top: 16, right: 16, child: GestureDetector(onTap: onAbrirInspector, child: Container(width: 38, height: 38, decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.open_in_full, color: Colors.white, size: 16)))),
      Positioned(bottom: 32, right: 16, child: GestureDetector(onTap: onToggle, child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(mostrarBoxes ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 14, color: mostrarBoxes ? Colores.dorado : Colors.white38), const SizedBox(width: 5), Text(mostrarBoxes ? 'Ocultar' : 'Ver boxes', style: TextStyle(fontSize: 10, color: mostrarBoxes ? Colores.dorado : Colors.white38, fontWeight: FontWeight.w600))])))),
    ]);
  }

  List<Deteccion> _deteccionesFiltradas() {
    if (claseSeleccionada == null) return resultado.detecciones;
    return resultado.detecciones
        .where((d) => _coincideClase(d.clase, claseSeleccionada!))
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

class _PanelDeteccion extends StatelessWidget {
  final ResultadoAnalisis resultado;
  final Paleta p;
  final String? claseSeleccionada;
  final void Function(String clase) onClase;
  final Widget Function(String texto, Paleta p) seccionTitulo;

  const _PanelDeteccion({
    required this.resultado,
    required this.p,
    required this.claseSeleccionada,
    required this.onClase,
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
            _TarjetaVeredicto(calidad: r.calidad, confianza: r.confianzaPromedio, p: p),
            const SizedBox(height: 16),
            seccionTitulo('DETECCIONES', p),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _ChipConteo(etiqueta: 'Pajillas', valor: r.totalPajillas, color: Colores.colorPajilla, activo: claseSeleccionada == 'pajilla', onTap: () => onClase('pajilla'))),
              const SizedBox(width: 10),
              Expanded(child: _ChipConteo(etiqueta: 'Partículas', valor: r.totalParticulas, color: Colores.colorParticula, activo: claseSeleccionada == 'particula', onTap: () => onClase('particula'))),
            ]),
            const SizedBox(height: 16),
            seccionTitulo('UMBRALES', p),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.tarjeta,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.borde),
              ),
              child: _FilaUmbral(
                etiqueta: 'Total de imperfecciones',
                valor: r.totalDetecciones,
                apta: Umbrales.imperfeccionesApta,
                noApta: Umbrales.imperfeccionesObservada,
                color: r.calidad.color,
                p: p,
              ),
            ),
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

class _InspectorDeteccionScreen extends StatefulWidget {
  final ResultadoAnalisis resultado;
  const _InspectorDeteccionScreen({required this.resultado});

  @override
  State<_InspectorDeteccionScreen> createState() => _InspectorDeteccionScreenState();
}

class _InspectorDeteccionScreenState extends State<_InspectorDeteccionScreen> {
  bool _mostrarBoxes = true;

  @override
  Widget build(BuildContext context) {
    final r = widget.resultado;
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
                    Image.file(r.imagen, fit: BoxFit.contain),
                    if (_mostrarBoxes)
                      CustomPaint(
                        painter: PintorDetecciones(
                          detecciones: r.detecciones,
                          anchoImagen: r.anchoImagen,
                          altoImagen: r.altoImagen,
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
                  decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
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
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${r.totalDetecciones} defectos detectados',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => setState(() => _mostrarBoxes = !_mostrarBoxes),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _mostrarBoxes ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: _mostrarBoxes ? Colores.dorado : Colors.white54,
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

class _TarjetaVeredicto extends StatelessWidget {
  final TipoCalidad calidad;
  final double confianza;
  final Paleta p;
  const _TarjetaVeredicto({required this.calidad, required this.confianza, required this.p});

  @override
  Widget build(BuildContext context) {
    return Container(width: double.infinity, padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: calidad.colorFondo, borderRadius: BorderRadius.circular(18), border: Border.all(color: calidad.color.withValues(alpha: 0.35), width: 1.5)), child: Row(children: [
      Container(width: 52, height: 52, decoration: BoxDecoration(shape: BoxShape.circle, color: calidad.color.withValues(alpha: 0.15), border: Border.all(color: calidad.color.withValues(alpha: 0.4), width: 2)), child: Center(child: Text(calidad.icono, style: TextStyle(fontSize: 24, color: calidad.color)))),
      const SizedBox(width: 16),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(calidad.etiqueta, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: calidad.color, letterSpacing: 2)),
        const SizedBox(height: 2),
        Text(calidad.descripcion, style: TextStyle(fontSize: 11, color: p.texto3, height: 1.4)),
      ])),
    ]));
  }
}

class _ChipConteo extends StatelessWidget {
  final String etiqueta;
  final int valor;
  final Color color;
  final bool activo;
  final VoidCallback? onTap;
  const _ChipConteo({required this.etiqueta, required this.valor, required this.color, this.activo = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Paleta.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8), decoration: BoxDecoration(color: color.withValues(alpha: activo ? 0.16 : 0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withValues(alpha: activo ? 0.75 : 0.25), width: activo ? 1.5 : 1)), child: Column(children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(height: 6),
        Text('$valor', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 3),
        Text(etiqueta, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: activo ? color : p.texto3)),
      ])),
    );
  }
}

class _FilaUmbral extends StatelessWidget {
  final String etiqueta;
  final int valor;
  final int apta;
  final int noApta;
  final Color color;
  final Paleta p;
  const _FilaUmbral({required this.etiqueta, required this.valor, required this.apta, required this.noApta, required this.color, required this.p});

  @override
  Widget build(BuildContext context) {
    final estado = valor <= apta ? 'OK' : valor <= noApta ? 'OBSERVADA' : 'EXCEDIDO';
    final colorEstado = valor <= apta ? Colores.apta : valor <= noApta ? Colores.observada : Colores.noApta;
    final progreso = (valor / (noApta * 1.5).ceil()).clamp(0.0, 1.0);
    return Column(children: [
      Row(children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 8),
        Expanded(child: Text(etiqueta, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.texto2))),
        Text('$valor detectados', style: TextStyle(fontSize: 11, color: p.texto3)),
        const SizedBox(width: 8),
        Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: colorEstado.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(5), border: Border.all(color: colorEstado.withValues(alpha: 0.3))), child: Text(estado, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: colorEstado))),
      ]),
      const SizedBox(height: 6),
      ClipRRect(borderRadius: BorderRadius.circular(3), child: TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: progreso), duration: const Duration(milliseconds: 800), curve: Curves.easeOutCubic, builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 5, backgroundColor: p.borde, valueColor: AlwaysStoppedAnimation(colorEstado)))),
      const SizedBox(height: 3),
      Row(children: [Text('Apta hasta $apta', style: TextStyle(fontSize: 9, color: p.texto4)), const Spacer(), Text('No apta > $noApta', style: TextStyle(fontSize: 9, color: p.texto4))]),
    ]);
  }
}
