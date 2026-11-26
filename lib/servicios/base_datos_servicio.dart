import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import '../modelos/registro_historial.dart';

class BaseDatosServicio {
  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _iniciar();
    return _db!;
  }

  Future<Database> _iniciar() async {
    final dir = await getDatabasesPath();
    final ruta = join(dir, 'alpanawi.db');
    return openDatabase(
      ruta,
      version: 4,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE historial (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            tipo_analisis TEXT NOT NULL DEFAULT 'deteccion',
            ruta_imagen TEXT NOT NULL,
            calidad TEXT NOT NULL,
            pajillas INTEGER NOT NULL,
            particulas INTEGER NOT NULL,
            confianza_promedio REAL NOT NULL,
            fecha_hora TEXT NOT NULL,
            ancho_imagen INTEGER,
            alto_imagen INTEGER,
            detecciones_json TEXT,
            homogeneidad_json TEXT,
            especialista_nombre TEXT,
            especialista_opinion TEXT,
            especialista_recomendacion TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('DROP TABLE IF EXISTS historial');
          await db.execute('''
            CREATE TABLE historial (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ruta_imagen TEXT NOT NULL,
            calidad TEXT NOT NULL,
            pajillas INTEGER NOT NULL,
            particulas INTEGER NOT NULL,
            confianza_promedio REAL NOT NULL,
            fecha_hora TEXT NOT NULL
          )
        ''');
        }
        if (oldVersion < 3) {
          await _agregarColumnasAnalisis(db);
        }
        if (oldVersion < 4) {
          await _agregarColumnasEspecialista(db);
        }
      },
    );
  }

  Future<void> _agregarColumnasAnalisis(Database db) async {
    final columnas = await db.rawQuery('PRAGMA table_info(historial)');
    final existentes = columnas.map((c) => c['name'] as String).toSet();

    Future<void> agregar(String nombre, String definicion) async {
      if (!existentes.contains(nombre)) {
        await db.execute('ALTER TABLE historial ADD COLUMN $definicion');
      }
    }

    await agregar('tipo_analisis', "tipo_analisis TEXT NOT NULL DEFAULT 'deteccion'");
    await agregar('ancho_imagen', 'ancho_imagen INTEGER');
    await agregar('alto_imagen', 'alto_imagen INTEGER');
    await agregar('detecciones_json', 'detecciones_json TEXT');
    await agregar('homogeneidad_json', 'homogeneidad_json TEXT');
  }

  Future<void> _agregarColumnasEspecialista(Database db) async {
    final columnas = await db.rawQuery('PRAGMA table_info(historial)');
    final existentes = columnas.map((c) => c['name'] as String).toSet();

    Future<void> agregar(String nombre, String definicion) async {
      if (!existentes.contains(nombre)) {
        await db.execute('ALTER TABLE historial ADD COLUMN $definicion');
      }
    }

    await agregar('especialista_nombre', 'especialista_nombre TEXT');
    await agregar('especialista_opinion', 'especialista_opinion TEXT');
    await agregar('especialista_recomendacion', 'especialista_recomendacion TEXT');
  }

  Future<int> guardar(RegistroHistorial registro) async {
    final db = await database;
    return db.insert('historial', registro.toMap());
  }

  Future<List<RegistroHistorial>> obtenerTodos() async {
    final db = await database;
    final mapas = await db.query('historial', orderBy: 'fecha_hora DESC');
    return mapas.map((m) => RegistroHistorial.fromMap(m)).toList();
  }

  Future<RegistroHistorial?> obtenerPorId(int id) async {
    final db = await database;
    final mapas = await db.query(
      'historial',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (mapas.isEmpty) return null;
    return RegistroHistorial.fromMap(mapas.first);
  }

  Future<int> eliminar(int id) async {
    final db = await database;
    return db.delete('historial', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> eliminarTodo() async {
    final db = await database;
    return db.delete('historial');
  }

  Future<int> actualizarOpinionEspecialista({
    required int id,
    required String nombre,
    required String opinion,
    required String recomendacion,
  }) async {
    final db = await database;
    return db.update(
      'historial',
      {
        'especialista_nombre': nombre,
        'especialista_opinion': opinion,
        'especialista_recomendacion': recomendacion,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<String> copiarImagen(File origen) async {
    final dir = await getApplicationDocumentsDirectory();
    final nombre = 'muestra_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final destino = join(dir.path, nombre);
    await origen.copy(destino);
    return destino;
  }
}
