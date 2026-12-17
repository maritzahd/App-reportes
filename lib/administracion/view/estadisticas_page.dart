import 'package:flutter/material.dart';

import '../../reportes/models/estatus_reporte.dart';
import '../../reportes/models/reporte_model.dart';
import '../repository/reportes_repository.dart';
import 'reporte_detalle_page.dart';
import 'reportes_page.dart';

const _accent = Color(0xFF087F8C);

class EstadisticasPage extends StatelessWidget {
  const EstadisticasPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = ReportesRepository();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        title: const Text('Estadísticas de reportes'),
      ),
      body: StreamBuilder<List<Reporte>>(
        stream: repository.observarReportes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('No se pudieron cargar las estadísticas.'),
            );
          }

          final reportes = snapshot.data ?? const <Reporte>[];
          final total = reportes.length;

          if (total == 0) {
            return const Center(
              child: Text(
                'Aún no hay reportes registrados para generar estadísticas.',
                style: TextStyle(color: Colors.black54),
              ),
            );
          }

          // Conteo por estatus.
          final porEstatus = <EstatusReporte, int>{
            for (final est in EstatusReporte.values) est: 0,
          };
          // Conteo por categoría.
          final porCategoria = <String, int>{};

          var totalApoyos = 0;

          for (final r in reportes) {
            final est = EstatusReporte.desdeTexto(r.estatus);
            porEstatus[est] = (porEstatus[est] ?? 0) + 1;

            final cat = r.categoria.trim().isEmpty
                ? 'Sin clasificar'
                : r.categoria.trim();
            porCategoria[cat] = (porCategoria[cat] ?? 0) + 1;

            totalApoyos += r.totalApoyos;
          }

          final resueltos = porEstatus[EstatusReporte.resuelto] ?? 0;
          final pendientes = porEstatus[EstatusReporte.pendiente] ?? 0;
          final porcentajeResolucion = (resueltos * 100 / total).round();

          final categoriasOrdenadas = porCategoria.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          final masApoyados = reportes
              .where(
                (r) =>
                    EstatusReporte.desdeTexto(r.estatus) !=
                    EstatusReporte.rechazado,
              )
              .toList()
            ..sort((a, b) => b.totalApoyos.compareTo(a.totalApoyos));

          final topApoyados = masApoyados.take(5).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Tarjetas de resumen general.
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.65,
                children: [
                  _TarjetaKpi(
                    titulo: 'Total de reportes',
                    valor: '$total',
                    icono: Icons.description_outlined,
                    color: _accent,
                  ),
                  _TarjetaKpi(
                    titulo: 'Tasa de resolución',
                    valor: '$porcentajeResolucion%',
                    icono: Icons.check_circle_outline,
                    color: EstatusReporte.resuelto.color,
                  ),
                  _TarjetaKpi(
                    titulo: 'Pendientes',
                    valor: '$pendientes',
                    icono: Icons.schedule_outlined,
                    color: EstatusReporte.pendiente.color,
                  ),
                  _TarjetaKpi(
                    titulo: 'Apoyos recibidos',
                    valor: '$totalApoyos',
                    icono: Icons.thumb_up_outlined,
                    color: const Color(0xFF0284C7),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Distribución por estatus.
              const Text(
                'Reportes por estatus',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFFE5ECEC)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      for (final est in EstatusReporte.values) ...[
                        _BarraEstadistica(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ReportesPage(estatusInicial: est),
                            ),
                          ),
                          etiqueta: est.etiqueta,
                          cantidad: porEstatus[est] ?? 0,
                          total: total,
                          color: est.color,
                        ),
                        if (est != EstatusReporte.values.last)
                          const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Distribución por categoría.
              const Text(
                'Reportes por categoría',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFFE5ECEC)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      for (var i = 0; i < categoriasOrdenadas.length; i++) ...[
                        _BarraEstadistica(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ReportesPage(
                                categoriaInicial: categoriasOrdenadas[i].key,
                              ),
                            ),
                          ),
                          etiqueta: categoriasOrdenadas[i].key,
                          cantidad: categoriasOrdenadas[i].value,
                          total: total,
                          color: _accent,
                        ),
                        if (i < categoriasOrdenadas.length - 1)
                          const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Reportes más apoyados.
              const Text(
                'Reportes más apoyados',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              if (topApoyados.isEmpty)
                const Text(
                  'Aún no hay reportes activos.',
                  style: TextStyle(color: Colors.black54),
                )
              else
                ...topApoyados.map((r) {
                  final est = EstatusReporte.desdeTexto(r.estatus);
                  return Card(
                    elevation: 0,
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFFE5ECEC)),
                    ),
                    child: ListTile(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ReporteDetallePage(
                              reporteInicial: r,
                              repository: repository,
                            ),
                          ),
                        );
                      },
                      title: Text(
                        r.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${r.categoria} · ${est.etiqueta}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE1EFF0),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.thumb_up_outlined,
                              size: 14,
                              color: _accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${r.totalApoyos}',
                              style: const TextStyle(
                                color: _accent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _TarjetaKpi extends StatelessWidget {
  const _TarjetaKpi({
    required this.titulo,
    required this.valor,
    required this.icono,
    required this.color,
  });

  final String titulo;
  final String valor;
  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5ECEC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icono, size: 20, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ),
            ],
          ),
          Text(
            valor,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarraEstadistica extends StatelessWidget {
  const _BarraEstadistica({
    required this.etiqueta,
    required this.cantidad,
    required this.total,
    required this.color,
    this.onTap,
  });

  final String etiqueta;
  final int cantidad;
  final int total;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final proporcion = total > 0 ? cantidad / total : 0.0;
    final porcentaje = (proporcion * 100).round();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    etiqueta,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '$cantidad ($porcentaje%)',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: Colors.black38,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: proporcion,
                minHeight: 8,
                backgroundColor: const Color(0xFFF0F4F4),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
