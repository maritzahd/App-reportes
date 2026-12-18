import 'package:flutter_test/flutter_test.dart';
import 'package:reportes_ciudadanos/prioridades/services/calculo_prioridad.dart';
import 'package:reportes_ciudadanos/reportes/models/reporte_model.dart';

final _hoy = DateTime(2026, 6, 1);

Reporte _reporte({
  double latitud = 19.4,
  String categoria = 'Otro',
  String estatus = 'pendiente',
  int apoyos = 0,
  int dias = 0,
}) =>
    Reporte(
      id: '',
      usuarioId: '',
      titulo: '',
      descripcion: '',
      fotosUrls: const [],
      latitud: latitud,
      longitud: latitud == 0 ? 0 : -99.1,
      direccion: '',
      categoria: categoria,
      estatus: estatus,
      apoyos: List.filled(apoyos, 'u'),
      fechaCreacion: _hoy.subtract(Duration(days: dias)),
    );

void main() {
  test('excluye resueltos, rechazados y sin ubicación', () {
    final r = priorizar([
      _reporte(estatus: 'resuelto'),
      _reporte(estatus: 'rechazado'),
      _reporte(latitud: 0),
    ], ahora: _hoy);
    expect(r, isEmpty);
  });

  test('suma categoría, antigüedad, apoyos y vecinos, con topes', () {
    final solo = priorizar([_reporte()], ahora: _hoy).single;
    expect(solo.puntaje, 10);
    expect(solo.nivel, Prioridad.baja);

    final grave = priorizar([
      _reporte(categoria: 'Seguridad', apoyos: 50, dias: 500),
      _reporte(),
    ], ahora: _hoy).first;
    expect(grave.puntaje, 40 + 20 + 30 + 5);
    expect(grave.nivel, Prioridad.critica);
  });

  test('agrupa por cercanía y toma el nivel más urgente', () {
    final zonas = agrupar(priorizar([
      _reporte(),
      _reporte(categoria: 'Seguridad', apoyos: 10),
      _reporte(latitud: 19.5),
    ], ahora: _hoy));
    expect(zonas.map((z) => z.reportes.length), [2, 1]);
    expect(zonas.first.nivel, Prioridad.critica);
  });
}
