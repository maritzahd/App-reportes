import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../base_datos_local/models/reporte_pendiente.dart';
import '../../base_datos_local/services/almacen_local.dart';
import '../../moderacion/services/moderador.dart';
import '../../moderacion/widgets/aviso_imagen.dart';
import '../../sincronizacion/services/sincronizador.dart';
import '../services/reporte_service.dart';
import '../services/ubicacion_service.dart';
import '../widgets/mapa_selector_screen.dart';
import '../widgets/selector_imagenes.dart';

const _accent = Color(0xFF087F8C);

class ReporteScreen extends StatefulWidget {
  const ReporteScreen({super.key});

  @override
  State<ReporteScreen> createState() => _ReporteScreenState();
}

class _ReporteScreenState extends State<ReporteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descripcionController = TextEditingController();

  final _reporteService = ReporteService();
  final _ubicacionService = UbicacionService();
  final _moderador = Moderador();
  int _analizando = 0;

  final List<File> _imagenes = [];
  UbicacionObtenida? _ubicacion;
  bool _buscandoUbicacion = false;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    _obtenerUbicacionGps(silencioso: true);
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _obtenerUbicacionGps({bool silencioso = false}) async {
    setState(() => _buscandoUbicacion = true);
    try {
      final ubicacion = await _ubicacionService.obtenerUbicacionActual();
      if (!mounted) return;
      setState(() => _ubicacion = ubicacion);
    } catch (e) {
      if (!mounted || silencioso) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() => _buscandoUbicacion = false);
      }
    }
  }

  Future<void> _agregarImagen(File archivo) async {
    setState(() => _analizando++);
    final veredicto = await _moderador.analizar(archivo);
    if (!mounted) return;

    setState(() {
      _analizando--;
      if (veredicto != Veredicto.bloqueada) _imagenes.add(archivo);
    });

    if (veredicto == Veredicto.bloqueada) {
      await showDialog<void>(
        context: context,
        builder: (_) => const AvisoImagen(),
      );
    }
  }

  Future<void> _abrirMapaSelector() async {
    final resultado = await Navigator.of(context).push<UbicacionObtenida>(
      MaterialPageRoute(
        builder: (_) => MapaSelectorScreen(
          latitudInicial: _ubicacion?.latitud,
          longitudInicial: _ubicacion?.longitud,
        ),
      ),
    );

    if (resultado != null && mounted) {
      setState(() => _ubicacion = resultado);
    }
  }

  Future<void> _enviarReporte() async {
    if (!_formKey.currentState!.validate()) return;

    if (_imagenes.isEmpty) {
      _mostrarMensaje('Agrega al menos una fotografía');
      return;
    }

    if (_ubicacion == null) {
      _mostrarMensaje('Selecciona o obtén la ubicación del reporte');
      return;
    }

    final usuario = FirebaseAuth.instance.currentUser;
    if (usuario == null) {
      _mostrarMensaje('Debes iniciar sesión para crear un reporte');
      return;
    }

    setState(() => _enviando = true);

    try {
      final enLinea = !AlmacenLocal.disponible ||
          hayRed(await Connectivity().checkConnectivity());
      var revisado = false;

      // Sin red la búsqueda de duplicados se hace al sincronizar.
      if (enLinea) {
        List<ReporteCercano>? cercanos;
        try {
          cercanos = await _reporteService
              .buscarReportesCercanos(
                latitud: _ubicacion!.latitud,
                longitud: _ubicacion!.longitud,
                radioMetros: 50,
              )
              .timeout(const Duration(seconds: 10));
        } catch (_) {
          if (!AlmacenLocal.disponible) rethrow;
        }

        if (!mounted) return;

        if (cercanos != null) {
          if (cercanos.isNotEmpty) {
            final continuar = await _confirmarPosibleDuplicado(cercanos);
            if (!continuar || !mounted) return;
          }
          revisado = true;
        }
      }

      var mensaje = 'Reporte enviado correctamente';

      if (AlmacenLocal.disponible) {
        // Primero se guarda en el dispositivo para no perderlo si falla la red.
        final pendiente = ReportePendiente(
          id: const Uuid().v4(),
          usuarioId: usuario.uid,
          titulo: _tituloController.text.trim(),
          descripcion: _descripcionController.text.trim(),
          fotos: [for (final imagen in _imagenes) imagen.path],
          latitud: _ubicacion!.latitud,
          longitud: _ubicacion!.longitud,
          direccion: _ubicacion!.direccion,
          fecha: DateTime.now(),
          revisado: revisado,
        );
        final sincronizador = Sincronizador.instancia;
        await sincronizador.almacen.guardar(pendiente);

        if (enLinea) await sincronizador.sincronizar();

        final restantes = await sincronizador.pendientes();
        if (restantes.any((r) => r.id == pendiente.id)) {
          mensaje = 'Reporte guardado. Revísalo en "Sin internet".';
        }
      } else {
        await _reporteService.crearReporte(
          usuarioId: usuario.uid,
          titulo: _tituloController.text,
          descripcion: _descripcionController.text,
          imagenes: _imagenes,
          latitud: _ubicacion!.latitud,
          longitud: _ubicacion!.longitud,
          direccion: _ubicacion!.direccion,
        );
      }

      if (!mounted) return;
      _mostrarMensaje(mensaje);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      _mostrarMensaje('Error al enviar el reporte: $e');
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  Future<bool> _confirmarPosibleDuplicado(List<ReporteCercano> cercanos) async {
    final visibles = cercanos.take(3).toList();

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Posible reporte duplicado'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ya existen reportes activos a menos de 50 metros de esta ubicación:',
              ),
              const SizedBox(height: 12),
              for (final item in visibles)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE1EFF0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.reporte.titulo,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'A ${item.distanciaMetros.round()} m · ${item.reporte.categoria}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              if (cercanos.length > visibles.length)
                Text(
                  'Y ${cercanos.length - visibles.length} reporte(s) más.',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              const SizedBox(height: 4),
              const Text('¿Seguro que deseas enviarlo como un reporte nuevo?'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _accent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Enviar igual'),
          ),
        ],
      ),
    );

    return confirmado == true;
  }

  void _mostrarMensaje(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        title: const Text('Nuevo reporte'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (_enviando) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    controller: _tituloController,
                    enabled: !_enviando,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Título del reporte',
                      hintText: 'Ej. Bache en avenida principal',
                      prefixIcon: const Icon(Icons.title),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (valor) {
                      if (valor == null || valor.trim().length < 4) {
                        return 'Escribe un título de al menos 4 caracteres';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descripcionController,
                    enabled: !_enviando,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: 'Descripción',
                      hintText: 'Describe qué ocurre y puntos de referencia',
                      alignLabelWithHint: true,
                      prefixIcon: const Padding(
                        padding: EdgeInsets.only(bottom: 56),
                        child: Icon(Icons.description_outlined),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (valor) {
                      if (valor == null || valor.trim().isEmpty) {
                        return 'Escribe una descripción';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  SelectorImagenes(
                    imagenes: _imagenes,
                    habilitado: !_enviando,
                    onAgregar: _agregarImagen,
                    onEliminar: (index) =>
                        setState(() => _imagenes.removeAt(index)),
                  ),
                  if (_analizando > 0) ...[
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(
                      semanticsLabel: 'Analizando fotografía',
                    ),
                  ],
                  const SizedBox(height: 16),
                  _TarjetaUbicacion(
                    ubicacion: _ubicacion,
                    buscando: _buscandoUbicacion,
                    habilitado: !_enviando,
                    onUsarGps: _obtenerUbicacionGps,
                    onAbrirMapa: _abrirMapaSelector,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _accent,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed:
                        _enviando || _analizando > 0 ? null : _enviarReporte,
                    icon: _enviando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_outlined),
                    label: Text(_enviando ? 'Enviando...' : 'Enviar reporte'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TarjetaUbicacion extends StatelessWidget {
  final UbicacionObtenida? ubicacion;
  final bool buscando;
  final bool habilitado;
  final VoidCallback onUsarGps;
  final VoidCallback onAbrirMapa;

  const _TarjetaUbicacion({
    required this.ubicacion,
    required this.buscando,
    required this.habilitado,
    required this.onUsarGps,
    required this.onAbrirMapa,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.location_on_outlined, color: _accent),
                SizedBox(width: 8),
                Text(
                  'Ubicación',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE1EFF0),
                borderRadius: BorderRadius.circular(10),
              ),
              child: buscando
                  ? const Text('Obteniendo ubicación por GPS...')
                  : Text(
                      ubicacion?.direccion ??
                          'Aún no se ha seleccionado una ubicación.',
                      style: TextStyle(
                        color: ubicacion == null
                            ? Colors.black54
                            : Colors.black87,
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: habilitado && !buscando ? onUsarGps : null,
                    icon: const Icon(Icons.my_location),
                    label: const Text('Usar GPS'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: habilitado ? onAbrirMapa : null,
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Mapa'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
