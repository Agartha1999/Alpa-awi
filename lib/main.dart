import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'constantes/colores.dart';
import 'pantallas/splash_screen.dart';
import 'servicios/proveedor_analisis.dart';
import 'servicios/proveedor_tema.dart';

List<CameraDescription> camarasDisponibles = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    camarasDisponibles = await availableCameras();
  } catch (_) {
    camarasDisponibles = [];
  }

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(AppAlpaNawi(camaras: camarasDisponibles));
}

class AppAlpaNawi extends StatelessWidget {
  final List<CameraDescription> camaras;
  const AppAlpaNawi({super.key, required this.camaras});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProveedorAnalisis()),
        ChangeNotifierProvider(create: (_) => ProveedorTema()),
      ],
      child: Consumer<ProveedorTema>(
        builder: (_, tema, _) => MaterialApp(
          title: 'AlpaÑawi',
          debugShowCheckedModeBanner: false,
          theme: _temaClaro(),
          darkTheme: _temaOscuro(),
          themeMode: tema.modo,
          home: SplashScreen(camaras: camaras),
        ),
      ),
    );
  }

  ThemeData _temaOscuro() {
    final textBase = GoogleFonts.poppinsTextTheme(
      ThemeData.dark().textTheme,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: Colores.azulAndino,
        secondary: Colores.dorado,
        surface: Colores.azulCard,
      ),
      scaffoldBackgroundColor: Colores.azulProfundo,
      textTheme: textBase,
      splashColor: Colores.dorado.withValues(alpha: 0.08),
      highlightColor: Colors.transparent,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }

  ThemeData _temaClaro() {
    final textBase = GoogleFonts.poppinsTextTheme(
      ThemeData.light().textTheme,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: Colores.azulAndino,
        secondary: Colores.dorado,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFFF4F8FC),
      textTheme: textBase,
      splashColor: Colores.dorado.withValues(alpha: 0.08),
      highlightColor: Colors.transparent,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
