import 'package:flutter/material.dart';

/// Estatus definidos para el ciclo de vida de un reporte. puedo cambiarlos en cualquier momento.
enum EstatusReporte {
  pendiente('Pendiente', 'Reporte recién registrado.', Color(0xFFD97706)),
  enRevision('En revisión', 'El personal está verificando el problema.', Color.fromARGB(255, 78, 96, 105)),
  aceptado('Aceptado', 'Se confirmó que el reporte es válido.', Color.fromARGB(255, 12, 148, 163)),
  enProceso('En proceso', 'Se está atendiendo el problema.', Color.fromARGB(207, 148, 33, 163)),
  resuelto('Resuelto', 'El problema fue solucionado.', Color(0xFF16A34A)),
  rechazado('Rechazado', 'El reporte fue rechazado por el personal.', Color(0xFFDC2626));

  const EstatusReporte(this.etiqueta, this.descripcion, this.color);

  final String etiqueta;
  final String descripcion;
  final Color color;

  /// Convierte el texto guardado en Firestore al enum correspondiente.
  static EstatusReporte desdeTexto(String? valor) {
    final normalizado = (valor ?? '').trim().toLowerCase();
    for (final estatus in EstatusReporte.values) {
      if (estatus.etiqueta.toLowerCase() == normalizado ||
          estatus.name.toLowerCase() == normalizado) {
        return estatus;
      }
    }
    return EstatusReporte.pendiente;
  }
}