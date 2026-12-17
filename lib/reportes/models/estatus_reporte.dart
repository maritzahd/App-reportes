import 'package:flutter/material.dart';

/// Estatus oficiales definidos para el ciclo de vida de un reporte.
enum EstatusReporte {
  pendiente(
    'pendiente',
    'Pendiente',
    'Reporte recién registrado.',
    Color(0xFFD97706),
  ),
  enRevision(
    'en_revision',
    'En revisión',
    'El personal está verificando el problema.',
    Color(0xFF0284C7),
  ),
  aceptado(
    'aceptado',
    'Aceptado',
    'Se confirmó que el reporte es válido.',
    Color(0xFF087F8C),
  ),
  enProceso(
    'en_proceso',
    'En proceso',
    'Se está atendiendo el problema.',
    Color(0xFF7C3AED),
  ),
  resuelto(
    'resuelto',
    'Resuelto',
    'El problema fue solucionado.',
    Color(0xFF16A34A),
  ),
  rechazado(
    'rechazado',
    'Rechazado',
    'El reporte fue rechazado por el personal.',
    Color(0xFFDC2626),
  );

  const EstatusReporte(
    this.clave,
    this.etiqueta,
    this.descripcion,
    this.color,
  );

  /// Valor guardado en Firestore (en minúsculas, acorde a las reglas).
  final String clave;
  final String etiqueta;
  final String descripcion;
  final Color color;

  /// Convierte el texto guardado en Firestore al enum correspondiente.
  static EstatusReporte desdeTexto(String? valor) {
    final normalizado = (valor ?? '').trim().toLowerCase();
    for (final estatus in EstatusReporte.values) {
      if (estatus.clave == normalizado ||
          estatus.etiqueta.toLowerCase() == normalizado ||
          estatus.name.toLowerCase() == normalizado) {
        return estatus;
      }
    }
    return EstatusReporte.pendiente;
  }
}