import 'package:flutter/material.dart';

import '../../base_datos_local/models/reporte_pendiente.dart';
import '../../base_datos_local/services/almacen_local.dart';
import '../services/sincronizador.dart';
import '../widgets/boton_sincronizar.dart';
import '../widgets/tarjeta_pendiente.dart';

class PendientesScreen extends StatelessWidget {
  const PendientesScreen({super.key});

  Future<void> _descartar(BuildContext context, ReportePendiente r) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Descartar reporte'),
        content: Text('"${r.titulo}" se borrará y no se podrá recuperar.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );

    if (confirmado == true) await Sincronizador.instancia.descartar(r.id);
  }

  @override
  Widget build(BuildContext context) {
    final sincronizador = Sincronizador.instancia;

    return Scaffold(
      appBar: AppBar(title: const Text('Reportes sin enviar')),
      body: !AlmacenLocal.disponible
          ? const Center(
              child: Text('El modo sin internet solo funciona en el celular.'),
            )
          : ListenableBuilder(
              listenable: sincronizador,
              builder: (context, _) => FutureBuilder<List<ReportePendiente>>(
                future: sincronizador.pendientes(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('${snapshot.error}'));
                  }

                  final pendientes = snapshot.data;

                  if (pendientes == null) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (pendientes.isEmpty) {
                    return const Center(
                      child: Text('No hay reportes pendientes.'),
                    );
                  }

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      BotonSincronizar(
                        ocupado: sincronizador.ocupado,
                        onPressed: sincronizador.sincronizar,
                      ),
                      const SizedBox(height: 12),
                      for (final r in pendientes)
                        TarjetaPendiente(
                          reporte: r,
                          onEnviarIgual: () => sincronizador.enviarIgual(r.id),
                          onDescartar: () => _descartar(context, r),
                        ),
                    ],
                  );
                },
              ),
            ),
    );
  }
}
