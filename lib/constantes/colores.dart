import 'package:flutter/material.dart';

class Colores {
  Colores._();

  static const Color azulAndino   = Color(0xFF0F5B8C);
  static const Color azulOscuro   = Color(0xFF0A3A5A);
  static const Color azulProfundo = Color(0xFF062A44);
  static const Color azulMedio    = Color(0xFF17232D);
  static const Color azulCard     = Color(0xFF1E2C36);
  static const Color azulElevado  = Color(0xFF263944);
  static const Color azulBorde    = Color(0xFF3A4B55);
  static const Color azulBrillo   = Color(0xFF1E88C8);

  static const Color dorado       = Color(0xFFB48A3C);
  static const Color doradoClaro  = Color(0xFFD3B06A);
  static const Color doradoOscuro = Color(0xFF7D622B);

  static const Color blanco       = Color(0xFFFFFFFF);
  static const Color grisClaro    = Color(0xFFEAF2F8);
  static const Color grisMedio    = Color(0xFF6B7F90);
  static const Color grisOscuro   = Color(0xFF2B4054);

  static const Color apta         = Color(0xFF27AE60);
  static const Color aptaBg       = Color(0xFF0B2E1A);
  static const Color noApta       = Color(0xFFE74C3C);
  static const Color noAptaBg     = Color(0xFF3D0D0D);
  static const Color observada    = Color(0xFFF39C12);
  static const Color observadaBg  = Color(0xFF3D2800);

  static const Color colorPajilla   = Color(0xFFFFD93D);
  static const Color colorParticula = Color(0xFF6BCB77);
}

class Paleta {
  final Color fondo;
  final Color fondo2;
  final Color tarjeta;
  final Color borde;
  final Color elevado;
  final Color texto;
  final Color texto2;
  final Color texto3;
  final Color texto4;
  final Color aptaBgT;
  final Color noAptaBgT;
  final Color observadaBgT;
  final Color doradoBg;
  final Color overlay;
  final Color sombra;
  final Color activo;
  final Color inactivo;

  const Paleta({
    required this.fondo,
    required this.fondo2,
    required this.tarjeta,
    required this.borde,
    required this.elevado,
    required this.texto,
    required this.texto2,
    required this.texto3,
    required this.texto4,
    required this.aptaBgT,
    required this.noAptaBgT,
    required this.observadaBgT,
    required this.doradoBg,
    required this.overlay,
    required this.sombra,
    required this.activo,
    required this.inactivo,
  });

  static const oscuro = Paleta(
    fondo: Color(0xFF101820),
    fondo2: Color(0xFF14212A),
    tarjeta: Color(0xFF182630),
    borde: Color(0xFF2C3B44),
    elevado: Color(0xFF20333D),
    texto: Color(0xFFF4F1EA),
    texto2: Color(0xFFD2D7D8),
    texto3: Color(0xFF9AA7AA),
    texto4: Color(0xFF6D7A7D),
    aptaBgT: Color(0xFF0D2A1A),
    noAptaBgT: Color(0xFF2A0D0D),
    observadaBgT: Color(0xFF2A1E00),
    doradoBg: Color(0xFF1A1A08),
    overlay: Color(0xFF0E1621),
    sombra: Color(0xFF060A10),
    activo: Color(0xFFC9A84C),
    inactivo: Color(0xFF4A5568),
  );

  static const claro = Paleta(
    fondo: Color(0xFFF4F8FC),
    fondo2: Color(0xFFEAF2F8),
    tarjeta: Color(0xFFFFFFFF),
    borde: Color(0xFFD5E4EF),
    elevado: Color(0xFFF8FBFD),
    texto: Color(0xFF102A3C),
    texto2: Color(0xFF304B61),
    texto3: Color(0xFF6B7F90),
    texto4: Color(0xFF9BAAB6),
    aptaBgT: Color(0xFFE8F5E9),
    noAptaBgT: Color(0xFFFDECEA),
    observadaBgT: Color(0xFFFFF8E1),
    doradoBg: Color(0xFFFFF7E0),
    overlay: Color(0xFFF7FBFE),
    sombra: Color(0xFFC8D9E6),
    activo: Color(0xFF0F5B8C),
    inactivo: Color(0xFFB8C7D3),
  );

  static Paleta of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? oscuro : claro;
  }
}
