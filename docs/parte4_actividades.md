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
- [x] Entrar sin conexión con sesión ya iniciada (`UsuarioServicio.guardarUsuario` ya no bloquea).
- [x] Acordado: se pueden modificar los archivos del Integrante 2 (`ReporteService.crearReporte`).
- [x] Agregar `sqflite` (solo Android e iOS, no web ni Windows), `path_provider`, `path` y `connectivity_plus`.
- [ ] Pendiente para después: compilar en Android y probar la entrada en modo avión.

### Fase 1: reporte sin internet (2 pts)
- [x] `almacen_local.dart`: tabla de SQLite con los reportes pendientes (id, usuario, título, descripción, rutas de fotos, latitud, longitud, dirección, fecha de captura, estado, último error).
- [x] Copiar las fotos a la carpeta de documentos (se comprimen al subirlas).
- [x] Sin conexión, guardar en local desde "Nuevo reporte" y omitir la búsqueda de duplicados.
- [x] GPS sin red: guardar coordenadas y resolver la dirección al sincronizar.
- [x] `sincronizador.dart`: enviar al recuperar conexión y al abrir la app.
- [x] No duplicar: generar el id al capturar y usarlo como id del documento y en el nombre de las fotos.
- [x] Conservar la fecha de captura como `fechaCreacion`.
- [x] Al sincronizar, buscar duplicados cercanos y dejar que el usuario decida.
- [x] Borrar el pendiente local solo cuando el servidor confirme.
- [x] Widgets: `BannerConexion`, `TarjetaPendiente`, `BotonSincronizar` (manual y reintentos).
- [x] Conectar el apartado "Sin internet" del inicio con `PendientesScreen`.
- [ ] Prueba: modo avión, crear reporte, cerrar la app, reconectar y verificar que llega una sola vez.

### Fase 2: moderación de imágenes
- [x] Elegir un modelo NSFW local: `nsfw_detector_flutter` (Yahoo open_nsfw, incluido, 23.6 MB, Android e iOS).
- [ ] Medir su precisión y el tiempo de análisis en un celular real.
- [x] `moderador.dart`: aprobada, en revisión (puntaje desde 0.4 o sin poder analizar) o bloqueada (desde 0.7).
- [x] Analizar al agregar la foto y otra vez antes de subir.
- [x] Widgets: `AvisoImagen` y `TarjetaRevision` (solo administrador).
- [x] Guardar `moderacion` en el reporte y ocultar las fotos marcadas.
- [ ] Que las reglas de Firestore solo dejen cambiar `moderacion` al administrador.

### Fase 3: priorización por zonas
- [x] `calculo_prioridad.dart`: puntaje por categoría, antigüedad, apoyos y cercanía; niveles crítica, alta, media y baja. Excluir resueltos y rechazados.
- [x] Agrupar por cuadrícula geográfica.
- [x] Prueba unitaria del cálculo.
- [x] Widgets: `ChipPrioridad`, `FiltroPrioridad`, `CapaZonas` (capa para `flutter_map`).
- [x] `ZonasPrioritariasScreen` y su acceso desde el inicio.

### Cierre
- [ ] Revisar reglas de Firestore y Supabase (no están en el repo): permisos de administrador validados en el servidor y reintentos de subida permitidos.
- [ ] Integrar `main`, probar en un dispositivo real y abrir el pull request.
