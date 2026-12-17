import 'package:flutter_test/flutter_test.dart';
import 'package:reportes_ciudadanos/base_datos_local/models/reporte_pendiente.dart';
import 'package:reportes_ciudadanos/base_datos_local/services/almacen_local.dart';
import 'package:reportes_ciudadanos/sincronizacion/services/sincronizador.dart';

ReportePendiente _reporte({
  bool revisado = true,
  bool duplicado = false,
  String? error,
}) =>
    ReportePendiente(
      id: '1',
      usuarioId: 'ana',
      titulo: 'Bache',
      descripcion: 'Grande',
      fotos: const [],
      latitud: 0,
      longitud: 0,
      direccion: 'Centro',
      fecha: DateTime(2026),
      revisado: revisado,
      duplicado: duplicado,
      error: error,
    );

class _Almacen implements AlmacenLocal {
  _Almacen(ReportePendiente r) : filas = [r];

  final List<ReportePendiente> filas;

  @override
  Future<void> guardar(ReportePendiente r) async => filas.add(r);

  @override
  Future<List<ReportePendiente>> listar(String usuarioId) async =>
      filas.where((r) => r.usuarioId == usuarioId).toList();

  @override
  Future<void> actualizar(
    String id, {
    bool? revisado,
    bool? duplicado,
    String? error,
  }) async {
    final r = filas.single;
    filas[0] = _reporte(
      revisado: revisado ?? r.revisado,
      duplicado: duplicado ?? r.duplicado,
      error: error,
    );
  }

  @override
  Future<void> eliminar(String id) async => filas.clear();
}

void main() {
  late int envios;

  Sincronizador crear(
    _Almacen almacen, {
    String usuario = 'ana',
    bool enServidor = false,
    bool cercanos = false,
    bool falla = false,
  }) =>
      Sincronizador(
        almacen: almacen,
        usuarioActual: () => usuario,
        yaEnviado: (_) async => enServidor,
        hayCercanos: (_) async => cercanos,
        enviar: (_) async {
          if (falla) throw Exception('sin red');
          envios++;
        },
      );

  setUp(() => envios = 0);

  test('dos sincronizaciones a la vez envían una sola vez', () async {
    final almacen = _Almacen(_reporte());
    final s = crear(almacen);
    await Future.wait([s.sincronizar(), s.sincronizar()]);
    expect(envios, 1);
    expect(almacen.filas, isEmpty);
  });

  test('si ya está en el servidor no lo reenvía', () async {
    final almacen = _Almacen(_reporte());
    await crear(almacen, enServidor: true).sincronizar();
    expect(envios, 0);
    expect(almacen.filas, isEmpty);
  });

  test('si falla se conserva con su error', () async {
    final almacen = _Almacen(_reporte());
    await crear(almacen, falla: true).sincronizar();
    expect(almacen.filas.single.error, contains('sin red'));
  });

  test('un posible duplicado espera la decisión del usuario', () async {
    final almacen = _Almacen(_reporte(revisado: false));
    final s = crear(almacen, cercanos: true);
    await s.sincronizar();
    expect(envios, 0);
    expect(almacen.filas.single.duplicado, isTrue);

    await s.enviarIgual('1');
    expect(envios, 1);
    expect(almacen.filas, isEmpty);
  });

  test('no envía reportes de otra cuenta', () async {
    final almacen = _Almacen(_reporte());
    await crear(almacen, usuario: 'beto').sincronizar();
    expect(envios, 0);
    expect(almacen.filas, hasLength(1));
  });
}
