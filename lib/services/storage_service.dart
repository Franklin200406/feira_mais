import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../utils/app_image.dart';

/// Imagem maior do que o app consegue guardar no documento do Firestore.
class ImageTooLargeException implements Exception {
  const ImageTooLargeException(this.bytes);
  final int bytes;

  @override
  String toString() => 'ImageTooLargeException($bytes bytes)';
}

/// O arquivo escolhido não é uma imagem que o app consiga ler.
class InvalidImageException implements Exception {
  const InvalidImageException();

  @override
  String toString() => 'InvalidImageException';
}

/// Escolha, compressão e "upload" de imagens.
///
/// O Firebase Storage exige o plano Blaze, então as imagens são reduzidas,
/// convertidas para JPEG e guardadas como data URL dentro do próprio documento
/// do Firestore. O limite do documento é 1 MiB e um produto pode ter capa +
/// 3 fotos de descrição: 4 × 180 KB × 4/3 (base64) ≈ 960 KB.
class StorageService {
  StorageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Tamanho máximo de cada imagem já comprimida.
  static const maxImageBytes = 180 * 1024;

  /// Maior lado da imagem salva, em pixels.
  static const maxSide = 800;

  /// Abre a galeria ou a câmera e devolve a imagem já comprimida em JPEG.
  Future<XFile?> pick(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 90,
    );
    if (file == null) return null;
    final compressed = await compute(compressImage, await file.readAsBytes());
    return XFile.fromData(
      compressed,
      mimeType: 'image/jpeg',
      name: 'foto_${DateTime.now().millisecondsSinceEpoch}.jpg',
      length: compressed.length,
    );
  }

  /// Converte a imagem em data URL e devolve o texto a ser salvo no documento.
  /// Aceita `File` ou `XFile`. [path] é mantido só por compatibilidade com os
  /// chamadores (antes era o caminho no Storage).
  Future<String> uploadImage(Object file, String path) async {
    Uint8List bytes;
    if (file is XFile) {
      bytes = await file.readAsBytes();
    } else if (file is File) {
      bytes = await file.readAsBytes();
    } else {
      throw ArgumentError('Use File ou XFile');
    }
    if (bytes.length > maxImageBytes) bytes = await compute(compressImage, bytes);
    return toDataUrl(bytes);
  }

  /// Nada a apagar: a imagem vive dentro do documento e some junto com ele.
  Future<void> deleteByUrl(String url) async {}
}

/// Reduz a imagem (maior lado ≤ [StorageService.maxSide]) e regrava em JPEG,
/// baixando a qualidade e o tamanho até caber em [StorageService.maxImageBytes].
/// Função de nível superior para poder rodar em `compute`.
Uint8List compressImage(Uint8List input) {
  final decoded = img.decodeImage(input);
  if (decoded == null) throw const InvalidImageException();
  var source = img.bakeOrientation(decoded);

  // JPEG não tem transparência: aplica fundo branco em PNG/WebP com alfa.
  if (source.hasAlpha) {
    final background = img.Image(width: source.width, height: source.height)
      ..clear(img.ColorRgb8(255, 255, 255));
    source = img.compositeImage(background, source);
  }

  var side = StorageService.maxSide;
  while (side >= 200) {
    final resized = (source.width > side || source.height > side)
        ? img.copyResize(
            source,
            width: source.width >= source.height ? side : null,
            height: source.height > source.width ? side : null,
            interpolation: img.Interpolation.average,
          )
        : source;
    for (final quality in const [82, 72, 62, 52, 42]) {
      final out = img.encodeJpg(resized, quality: quality);
      if (out.length <= StorageService.maxImageBytes) return out;
    }
    side = (side * 0.75).round();
  }
  throw ImageTooLargeException(input.length);
}
