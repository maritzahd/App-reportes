# Parte 4: modo offline e innovación (Integrante 4)

Rama: `offline-innovacion`. Rúbrica: reporte sin internet (2 pts) y desafíos (1 pt).

## Regla de modularidad

- Cada pieza visual es un widget propio en `lib/<módulo>/widgets/`, recibe datos por constructor y avisa con callbacks.
- La lógica (SQLite, red, cálculo) va en `services/`, nunca dentro de un widget.
- En los archivos de otros integrantes solo se conecta el widget o servicio (1 a 3 líneas), para evitar conflictos.

## Estructura

```
lib/
  base_datos_local/   services/almacen_local.dart   models/reporte_pendiente.dart
  sincronizacion/     services/sincronizador.dart
                      screens/pendientes_screen.dart
                      widgets/banner_conexion.dart, tarjeta_pendiente.dart, boton_sincronizar.dart
  moderacion/         services/moderador.dart
                      screens/revision_imagenes_screen.dart
                      widgets/aviso_imagen.dart, tarjeta_revision.dart
  prioridades/        services/calculo_prioridad.dart
                      screens/zonas_prioritarias_screen.dart
                      widgets/chip_prioridad.dart, capa_zonas.dart, filtro_prioridad.dart
```

Los archivos se crean cuando les toque su fase, no antes.

## Actividades

### Fase 0: acuerdos y base
- [ ] Confirmar con el equipo qué pide la rúbrica en "Desafíos" (la planeación lo cubre con moderación y priorización; en el inicio hay un apartado "Desafíos" de "Metas y participación", que es otra cosa).
- [ ] Confirmar que la rúbrica no exija SQLite (se usará `hive_ce`).
- [x] Entrar sin conexión con sesión ya iniciada (`UsuarioServicio.guardarUsuario` ya no bloquea).
- [x] Acordado: se pueden modificar los archivos del Integrante 2 (`ReporteService.crearReporte`).
- [x] Agregar `hive_ce`, `hive_ce_flutter`, `path_provider`, `path` y `connectivity_plus`.
- [ ] Pendiente para después: compilar en Android y probar la entrada en modo avión.

### Fase 1: reporte sin internet (2 pts)
- [ ] `almacen_local.dart`: caja de Hive con los reportes pendientes (id, usuario, título, descripción, rutas de fotos, latitud, longitud, dirección, fecha de captura, estado, último error).
- [ ] Copiar las fotos comprimidas a la carpeta de documentos (hoy quedan en la temporal, que el sistema puede borrar).
- [ ] Sin conexión, guardar en local desde "Nuevo reporte" y omitir la búsqueda de duplicados.
- [ ] GPS sin red: guardar coordenadas y resolver la dirección al sincronizar.
- [ ] `sincronizador.dart`: enviar al recuperar conexión y al abrir la app.
- [ ] No duplicar: generar el id al capturar y usarlo como id del documento y en el nombre de las fotos.
- [ ] Conservar la fecha de captura como `fechaCreacion`.
- [ ] Al sincronizar, buscar duplicados cercanos y dejar que el usuario decida.
- [ ] Borrar el pendiente local solo cuando el servidor confirme.
- [ ] Widgets: `BannerConexion`, `TarjetaPendiente`, `BotonSincronizar` (manual y reintentos).
- [ ] Conectar el apartado "Sin internet" del inicio con `PendientesScreen`.
- [ ] Prueba: modo avión, crear reporte, cerrar la app, reconectar y verificar que llega una sola vez.

### Fase 2: moderación de imágenes
- [ ] Probar un modelo NSFW local con TensorFlow Lite (tamaño, licencia y precisión) antes de integrarlo.
- [ ] `moderador.dart`: clasificar en aprobada, en revisión o bloqueada.
- [ ] Analizar antes de subir, tanto en línea como al sincronizar.
- [ ] Widgets: `AvisoImagen` y `TarjetaRevision` (solo administrador).
- [ ] Guardar el estado de moderación en el reporte y ocultar los marcados (coordinar con Integrantes 2 y 3).

### Fase 3: priorización por zonas
- [ ] `calculo_prioridad.dart`: puntaje por categoría, antigüedad, apoyos y cercanía; niveles crítica, alta, media y baja. Excluir resueltos y rechazados.
- [ ] Agrupar por cuadrícula geográfica.
- [ ] Prueba unitaria del cálculo.
- [ ] Widgets: `ChipPrioridad`, `FiltroPrioridad`, `CapaZonas` (capa para `flutter_map`).
- [ ] `ZonasPrioritariasScreen` y su acceso desde el inicio.

### Cierre
- [ ] Revisar reglas de Firestore y Supabase (no están en el repo): permisos de administrador validados en el servidor y reintentos de subida permitidos.
- [ ] Integrar `main`, probar en un dispositivo real y abrir el pull request.
