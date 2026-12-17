import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../base_datos_local/models/reporte_pendiente.dart';
import '../../base_datos_local/services/almacen_local.dart';
import '../../reportes/services/reporte_service.dart';
import '../../reportes/services/ubicacion_service.dart';

bool hayRed(List<ConnectivityResult> redes) =>
    redes.any((r) => r != ConnectivityResult.none);

/// Envía al servidor los reportes guardados en el dispositivo.
class Sincronizador extends ChangeNotifier {
  Sincronizador({
    AlmacenLocal? almacen,
    String? Function()? usuarioActual,
    Future<bool> Function(String id)? yaEnviado,
    Future<bool> Function(ReportePendiente r)? hayCercanos,
    Future<void> Function(ReportePendiente r)? enviar,
  })  : almacen = almacen ?? AlmacenLocal(),
        usuarioActual =
            usuarioActual ?? (() => FirebaseAuth.instance.currentUser?.uid),
        _yaEnviado = yaEnviado ?? _existeEnServidor,
        _hayCercanos = hayCercanos ?? _buscarCercanos,
        _enviar = enviar ?? _subir;

  static final instancia = Sincronizador();

  final AlmacenLocal almacen;
  final String? Function() usuarioActual;
  final Future<bool> Function(String id) _yaEnviado;
  final Future<bool> Function(ReportePendiente r) _hayCercanos;
  final Future<void> Function(ReportePendiente r) _enviar;

  Future<void> _cola = Future.value();
  int _activas = 0;

  bool get ocupado => _activas > 0;

  Future<List<ReportePendiente>> pendientes() async {
    final uid = usuarioActual();
    return uid == null ? [] : almacen.listar(uid);
  }

  /// Las llamadas se encadenan para que nunca haya dos envíos a la vez.
  Future<void> sincronizar() {
    _activas++;
    notifyListeners();

    return _cola = _cola
        .then((_) => _procesar())
        .catchError((Object e) => debugPrint('Sincronización: $e'))
        .whenComplete(() {
      _activas--;
      notifyListeners();
    });
  }

  Future<void> enviarIgual(String id) async {
    await almacen.actualizar(id, revisado: true, duplicado: false);
    await sincronizar();
  }

  Future<void> descartar(String id) async {
    await almacen.eliminar(id);
    notifyListeners();
  }

  Future<void> _procesar() async {
    for (final r in await pendientes()) {
      if (usuarioActual() != r.usuarioId) return;
      if (r.duplicado) continue;

      try {
        if (!await _yaEnviado(r.id)) {
          if (!r.revisado && await _hayCercanos(r)) {
            await almacen.actualizar(r.id, duplicado: true);
            notifyListeners();
            continue;
          }
          await _enviar(r);
        }
        await almacen.eliminar(r.id);
      } catch (e) {
        await almacen.actualizar(r.id, error: '$e');
      }
      notifyListeners();
    }
  }

  static const _espera = Duration(seconds: 20);

  static Future<bool> _existeEnServidor(String id) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('reportes')
          .doc(id)
          .get(const GetOptions(source: Source.server))
          .timeout(_espera);
      return doc.exists;
    } on FirebaseException catch (e) {
      // Hay reglas que niegan leer un documento que no existe.
      if (e.code == 'permission-denied') return false;
      rethrow;
    }
  }

  static Future<bool> _buscarCercanos(ReportePendiente r) async {
    final cercanos = await ReporteService()
        .buscarReportesCercanos(latitud: r.latitud, longitud: r.longitud)
        .timeout(_espera);
    return cercanos.isNotEmpty;
  }

  static Future<void> _subir(ReportePendiente r) async {
    var direccion = r.direccion;

    // Sin red solo se guardaron las coordenadas.
    if (RegExp(r'^-?\d+\.\d+, -?\d+\.\d+$').hasMatch(direccion)) {
      direccion = await UbicacionService()
          .obtenerDireccion(r.latitud, r.longitud)
          .timeout(_espera, onTimeout: () => r.direccion);
    }

    await ReporteService()
        .crearReporte(
          id: r.id,
          fechaCreacion: r.fecha,
          usuarioId: r.usuarioId,
          titulo: r.titulo,
          descripcion: r.descripcion,
          imagenes: [for (final foto in r.fotos) File(foto)],
          latitud: r.latitud,
          longitud: r.longitud,
          direccion: direccion,
        )
        .timeout(const Duration(seconds: 90));
  }
}
