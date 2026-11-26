import 'package:flutter/material.dart';

class ProveedorTema extends ChangeNotifier {
  ThemeMode _modo = ThemeMode.system;

  ThemeMode get modo => _modo;
  bool get esOscuro => _modo == ThemeMode.dark;

  void alternar() {
    _modo = esOscuro ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setModo(ThemeMode modo) {
    _modo = modo;
    notifyListeners();
  }
}
