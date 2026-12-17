import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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
import '../widgets/tarjeta_ubicacion.dart';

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
  bool _hayInternet = true;
  bool _gpsFallo = false;
  // Descarta una respuesta del GPS que llegue después de elegir en el mapa.
  int _peticionUbicacion = 0;
  StreamSubscription<List<ConnectivityResult>>? _conexion;

  @override
  void initState() {
    super.initState();
    // shortcut: "hay red" no garantiza que haya internet; si molesta,
    // comprobar con una petición real.
    Connectivity().checkConnectivity().then(_actualizarConexion);
    _conexion =
        Connectivity().onConnectivityChanged.listen(_actualizarConexion);
    _obtenerUbicacionGps(silencioso: true);
  }

  void _actualizarConexion(List<ConnectivityResult> redes) {
    if (mounted) setState(() => _hayInternet = hayRed(redes));
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    _conexion?.cancel();
    super.dispose();
  }

  Future<void> _obtenerUbicacionGps({bool silencioso = false}) async {
    final peticion = ++_peticionUbicacion;
    setState(() => _buscandoUbicacion = true);
    try {
      // Sin red el GPS tarda más en encontrar la posición.
      final conRed = hayRed(await Connectivity().checkConnectivity());
      final ubicacion = await _ubicacionService.obtenerUbicacionActual(
        espera: Duration(seconds: conRed ? 15 : 60),
      );
      if (!mounted || peticion != _peticionUbicacion) return;
      setState(() => _ubicacion = ubicacion);
    } catch (e) {
      if (!mounted || silencioso || peticion != _peticionUbicacion) return;
      if (await _ofrecerUltimaUbicacion(peticion)) return;
      if (!mounted) return;
      _gpsFallo = true;
      _mostrarMensaje(e is TimeoutException
          ? 'No se pudo obtener tu ubicación. Intenta en un lugar abierto.'
          : e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted && peticion == _peticionUbicacion) {
        setState(() => _buscandoUbicacion = false);
      }
    }
  }

  Future<bool> _ofrecerUltimaUbicacion(int peticion) async {
    final ultima = await _ubicacionService.obtenerUltimaConocida();
    if (ultima == null || !mounted || peticion != _peticionUbicacion) {
      return false;
    }

    final (ubicacion, fecha) = ultima;
    final usar = await _confirmar(
      titulo: 'Ubicación aproximada',
      mensaje: 'No se pudo obtener tu ubicación actual. La última conocida es '
          'del ${DateFormat('dd/MM/yyyy HH:mm').format(fecha)}:\n\n'
          '${ubicacion.direccion}',
      accion: 'Usar esta',
    );
    if (!usar || !mounted || peticion != _peticionUbicacion) return false;

    setState(() => _ubicacion = ubicacion);
    return true;
  }

  Future<bool> _confirmar({
    required String titulo,
    required String mensaje,
    required String accion,
  }) async {
    final respuesta = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _accent),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(accion),
          ),
        ],
      ),
    );
    return respuesta == true;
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
      setState(() {
        _peticionUbicacion++;
        _buscandoUbicacion = false;
        _ubicacion = resultado;
      });
    }
  }

  Future<void> _enviarReporte() async {
    if (!_formKey.currentState!.validate()) return;

    if (_imagenes.isEmpty) {
      _mostrarMensaje('Agrega al menos una fotografía');
      return;
    }

    final usuario = FirebaseAuth.instance.currentUser;
    if (usuario == null) {
      _mostrarMensaje('Debes iniciar sesión para crear un reporte');
      return;
    }

    var ubicacion = _ubicacion;
    if (ubicacion == null) {
      // Solo se envía sin ubicación si el GPS falló y no hay mapa.
      final conRed = hayRed(await Connectivity().checkConnectivity());
      if (!mounted) return;

      if (conRed || !_gpsFallo) {
        _mostrarMensaje(conRed
            ? 'Usa tu ubicación actual o selecciónala en el mapa'
            : 'Toca "Usar ubicación actual" para obtener tu posición');
        return;
      }

      final enviar = await _confirmar(
        titulo: 'Enviar sin ubicación',
        mensaje: 'No se pudo obtener tu ubicación y el mapa necesita '
            'internet. El reporte no aparecerá en el mapa: indica en la '
            'descripción dónde está el problema.',
        accion: 'Enviar así',
      );
      if (!enviar || !mounted) return;

      ubicacion = const UbicacionObtenida(
        latitud: 0,
        longitud: 0,
        direccion: 'Sin ubicación',
      );
    }

    setState(() => _enviando = true);

    try {
      final enLinea = !AlmacenLocal.disponible ||
          hayRed(await Connectivity().checkConnectivity());
      // Sin ubicación no hay con qué buscar duplicados.
      var revisado = _ubicacion == null;

      // Sin red la búsqueda de duplicados se hace al sincronizar.
      if (enLinea && _ubicacion != null) {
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
          latitud: ubicacion.latitud,
          longitud: ubicacion.longitud,
          direccion: ubicacion.direccion,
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
          latitud: ubicacion.latitud,
          longitud: ubicacion.longitud,
          direccion: ubicacion.direccion,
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
                  TarjetaUbicacion(
                    direccion: _ubicacion?.direccion,
                    buscando: _buscandoUbicacion,
                    habilitado: !_enviando,
                    hayInternet: _hayInternet,
                    onUsarActual: _obtenerUbicacionGps,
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
