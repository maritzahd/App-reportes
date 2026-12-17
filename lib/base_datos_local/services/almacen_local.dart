import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/reporte_pendiente.dart';

class AlmacenLocal {
  /// sqflite no existe en web, Windows ni Linux.
  static bool get disponible =>
      Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  static const _tabla = 'pendientes';
  static Future<Database>? _db;

  Future<Database> get _base => _db ??= _abrir();

  static Future<Database> _abrir() async => openDatabase(
        p.join(await getDatabasesPath(), 'reportes.db'),
        version: 1,
        onCreate: (db, _) => db.execute('''
          CREATE TABLE $_tabla (
            id TEXT PRIMARY KEY,
            usuarioId TEXT NOT NULL,
            titulo TEXT NOT NULL,
            descripcion TEXT NOT NULL,
            fotos TEXT NOT NULL,
            latitud REAL NOT NULL,
            longitud REAL NOT NULL,
            direccion TEXT NOT NULL,
            fecha INTEGER NOT NULL,
            revisado INTEGER NOT NULL,
            duplicado INTEGER NOT NULL,
            error TEXT
          )
        '''),
      );

  /// Copia las fotos a la carpeta de la app y registra el reporte.
  Future<void> guardar(ReportePendiente r) async {
    final base = (await getApplicationDocumentsDirectory()).path;
    // Se guardan rutas relativas: en iOS la carpeta de la app puede cambiar.
    final fotos = <String>[];

    await Directory(p.join(base, _tabla, r.id)).create(recursive: true);

    for (var i = 0; i < r.fotos.length; i++) {
      final relativa = p.join(_tabla, r.id, '$i${p.extension(r.fotos[i])}');
      await File(r.fotos[i]).copy(p.join(base, relativa));
      fotos.add(relativa);
    }

    await (await _base).insert(_tabla, {
      'id': r.id,
      'usuarioId': r.usuarioId,
      'titulo': r.titulo,
      'descripcion': r.descripcion,
      'fotos': jsonEncode(fotos),
      'latitud': r.latitud,
      'longitud': r.longitud,
      'direccion': r.direccion,
      'fecha': r.fecha.millisecondsSinceEpoch,
      'revisado': r.revisado ? 1 : 0,
      'duplicado': r.duplicado ? 1 : 0,
    });
  }

  Future<List<ReportePendiente>> listar(String usuarioId) async {
    final base = (await getApplicationDocumentsDirectory()).path;
    final filas = await (await _base).query(
      _tabla,
      where: 'usuarioId = ?',
      whereArgs: [usuarioId],
      orderBy: 'fecha',
    );

    return [
      for (final f in filas)
        ReportePendiente(
          id: f['id'] as String,
          usuarioId: f['usuarioId'] as String,
          titulo: f['titulo'] as String,
          descripcion: f['descripcion'] as String,
          fotos: [
            for (final foto in jsonDecode(f['fotos'] as String) as List)
              p.join(base, foto as String),
          ],
          latitud: f['latitud'] as double,
          longitud: f['longitud'] as double,
          direccion: f['direccion'] as String,
          fecha: DateTime.fromMillisecondsSinceEpoch(f['fecha'] as int),
          revisado: f['revisado'] == 1,
          duplicado: f['duplicado'] == 1,
          error: f['error'] as String?,
        ),
    ];
  }

  Future<void> actualizar(
    String id, {
    bool? revisado,
    bool? duplicado,
    String? error,
  }) async {
    await (await _base).update(
      _tabla,
      {
        if (revisado != null) 'revisado': revisado ? 1 : 0,
        if (duplicado != null) 'duplicado': duplicado ? 1 : 0,
        'error': error,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> eliminar(String id) async {
    await (await _base).delete(_tabla, where: 'id = ?', whereArgs: [id]);

    final base = (await getApplicationDocumentsDirectory()).path;
    final carpeta = Directory(p.join(base, _tabla, id));
    if (await carpeta.exists()) await carpeta.delete(recursive: true);
  }
}
