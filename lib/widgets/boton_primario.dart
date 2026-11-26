import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constantes/colores.dart';

class BotonPrimario extends StatefulWidget {
  final String texto;
  final IconData? icono;
  final VoidCallback? alPresionar;
  final bool cargando;
  final bool esSecundario;
  final double? ancho;

  const BotonPrimario({
    super.key,
    required this.texto,
    this.icono,
    this.alPresionar,
    this.cargando = false,
    this.esSecundario = false,
    this.ancho,
  });

  @override
  State<BotonPrimario> createState() => _BotonPrimarioState();
}

class _BotonPrimarioState extends State<BotonPrimario>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _escala;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.0,
      upperBound: 0.04,
    );
    _escala = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _alTocar() {
    HapticFeedback.lightImpact();
    _ctrl.forward().then((_) => _ctrl.reverse());
    widget.alPresionar?.call();
  }

  @override
  Widget build(BuildContext context) {
    final p = Paleta.of(context);

    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        _alTocar();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _escala,
        builder: (_, child) => Transform.scale(
          scale: _escala.value,
          child: child,
        ),
        child: Container(
          width: widget.ancho ?? double.infinity,
          height: 56,
          decoration: BoxDecoration(
            gradient: widget.esSecundario
                ? null
                : const LinearGradient(
                    colors: [Colores.azulAndino, Color(0xFF2463A8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            color: widget.esSecundario ? Colors.transparent : null,
            border: widget.esSecundario
                ? Border.all(color: Colores.dorado.withValues(alpha: 0.5), width: 1.5)
                : null,
            borderRadius: BorderRadius.circular(16),
            boxShadow: widget.esSecundario
                ? null
                : [
                    BoxShadow(
                      color: Colores.azulAndino.withValues(alpha: 0.5),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: widget.cargando
              ? const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colores.blanco,
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icono != null) ...[
                      Icon(
                        widget.icono,
                        color: widget.esSecundario
                            ? Colores.dorado
                            : Colores.blanco,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                    ],
                    Text(
                      widget.texto,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: widget.esSecundario
                            ? Colores.doradoClaro
                            : p.texto,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
