import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reportes_ciudadanos/moderacion/services/moderador.dart';
import 'package:reportes_ciudadanos/reportes/models/reporte_model.dart';

void main() {
  test('umbrales del veredicto', () {
    expect(veredictoPorPuntaje(0.39), Veredicto.aprobada);
    expect(veredictoPorPuntaje(0.4), Veredicto.revision);
    expect(veredictoPorPuntaje(0.7), Veredicto.bloqueada);
    expect(veredictoPorPuntaje(null), Veredicto.revision);
  });

  test('gana el veredicto más grave y un fallo pasa a revisión', () async {
    final puntajes = {'a': 0.1, 'b': 0.9};
    final m = Moderador(puntaje: (f) async => puntajes[f.path]!);
    expect(await m.analizarTodas([File('a'), File('b')]), Veredicto.bloqueada);
    expect(await m.analizar(File('falta')), Veredicto.revision);
  });

  test('las fotos marcadas no son públicas', () {
    final url = {'fotosUrls': ['x']};
    expect(Reporte.fromMap(url).fotosPublicas, ['x']);
    expect(
      Reporte.fromMap({...url, 'moderacion': 'revision'}).fotosPublicas,
      isEmpty,
    );
  });

  test('sin ubicación se envía null al servidor', () {
    final sin = Reporte.fromMap({'fechaCreacion': DateTime(2026)}).toMap();
    expect(sin['latitud'], isNull);
    expect(sin['longitud'], isNull);
    final con = Reporte.fromMap(
      {'latitud': 1, 'longitud': 0, 'fechaCreacion': DateTime(2026)},
    ).toMap();
    expect(con['latitud'], 1.0);
  });
}
