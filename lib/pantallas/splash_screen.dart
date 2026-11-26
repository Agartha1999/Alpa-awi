import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../constantes/colores.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  final List<CameraDescription> camaras;
  const SplashScreen({super.key, required this.camaras});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(1300.ms, () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: 350.ms,
          pageBuilder: (_, _, _) => HomeScreen(camaras: widget.camaras),
          transitionsBuilder: (_, anim, _, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colores.azulProfundo,
      body: SafeArea(
        child: Center(
          child: _MarcaSplash(),
        ),
      ),
    );
  }
}

class _MarcaSplash extends StatelessWidget {
  const _MarcaSplash();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _AlpacaEntrada(),
        const SizedBox(height: 18),
        const Text(
          'AlpaNawi',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: Colores.blanco,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Control de calidad de fibra',
          style: TextStyle(
            fontSize: 13,
            color: Colores.grisMedio.withValues(alpha: 0.9),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 24),
        const SizedBox(
          width: 120,
          child: LinearProgressIndicator(
            minHeight: 2,
            backgroundColor: Colores.azulBorde,
            color: Colores.dorado,
          ),
        ),
      ],
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.03);
  }
}

class _AlpacaEntrada extends StatefulWidget {
  const _AlpacaEntrada();

  @override
  State<_AlpacaEntrada> createState() => _AlpacaEntradaState();
}

class _AlpacaEntradaState extends State<_AlpacaEntrada>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _movimiento;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: 900.ms)
      ..repeat(reverse: true);
    _movimiento = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _movimiento,
      builder: (_, child) {
        return Transform.translate(
          offset: Offset(0, -3 + (_movimiento.value * 6)),
          child: child,
        );
      },
      child: Container(
        width: 74,
        height: 74,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colores.dorado.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colores.dorado.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
            'assets/imagenes/alpaca.jfif',
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
