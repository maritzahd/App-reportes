import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../../base_datos_local/services/almacen_local.dart';
import '../services/sincronizador.dart';

/// Avisa cuando no hay red y sincroniza al abrir la app y al recuperarla.
class BannerConexion extends StatefulWidget {
  const BannerConexion({super.key});

  @override
  State<BannerConexion> createState() => _BannerConexionState();
}

class _BannerConexionState extends State<BannerConexion> {
  StreamSubscription<List<ConnectivityResult>>? _suscripcion;
  bool _sinRed = false;

  @override
  void initState() {
    super.initState();
    if (!AlmacenLocal.disponible) return;

    final conexion = Connectivity();
    conexion.checkConnectivity().then(_actualizar);
    _suscripcion = conexion.onConnectivityChanged.listen(_actualizar);
  }

  void _actualizar(List<ConnectivityResult> redes) {
    if (!mounted) return;
    setState(() => _sinRed = !hayRed(redes));
    if (!_sinRed) Sincronizador.instancia.sincronizar();
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_sinRed) return const SizedBox.shrink();

    return const Material(
      color: Color(0xFF5F6B72),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.cloud_off_outlined, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Sin conexión. Los reportes se guardan en este dispositivo.',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
