import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

class ImagenService {
  ImagenService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  final Uuid _uuid = const Uuid();

  /// Toma una fotografía con la cámara del dispositivo.
  Future<File?> tomarFoto() => seleccionarImagen(ImageSource.camera);

  /// Selecciona una fotografía desde la galería del dispositivo.
  Future<File?> elegirDeGaleria() => seleccionarImagen(ImageSource.gallery);

  /// Selecciona una fotografía desde [origen] sin comprimir aún.
  Future<File?> seleccionarImagen(ImageSource origen) async {
    final XFile? seleccionada = await _picker.pickImage(source: origen);
    if (seleccionada == null) return null;
    return File(seleccionada.path);
  }

  /// Comprime [archivo] a JPEG antes de subirlo para reducir peso y datos.
  Future<File> comprimirImagen(
    File archivo, {
    int calidad = 75,
    int maxDimension = 1280,
  }) async {
    final rutaDestino = '${Directory.systemTemp.path}/${_uuid.v4()}.jpg';

    final XFile? comprimida = await FlutterImageCompress.compressAndGetFile(
      archivo.absolute.path,
      rutaDestino,
      quality: calidad,
      minWidth: maxDimension,
      minHeight: maxDimension,
      format: CompressFormat.jpeg,
    );

    if (comprimida == null) {
      return archivo;
    }

    return File(comprimida.path);
  }
}
