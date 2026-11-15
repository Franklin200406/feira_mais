import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../utils/app_image.dart';

/// Imagem maior do que o app consegue guardar no documento do Firestore.
class ImageTooLargeException implements Exception {
  const ImageTooLargeException(this.bytes);
  final int bytes;

  @override
  String toString() => 'ImageTooLargeException($bytes bytes)';
}

/// Escolha e "upload" de imagens.
///
/// O Firebase Storage exige o plano Blaze, então as imagens são reduzidas e
/// guardadas como data URL dentro do próprio documento do Firestore (limite de
/// 1 MiB por documento; um produto pode ter capa + 3 fotos de descrição).
class StorageService {
  StorageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Tamanho máximo de cada imagem já comprimida.
  static const maxImageBytes = 200 * 1024;

  Future<XFile?> pick(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 65,
    );
    if (file == null) return null;
    final size = await file.length();
    if (size > maxImageBytes) throw ImageTooLargeException(size);
    return file;
  }

  /// Converte a imagem em data URL e devolve o texto a ser salvo no documento.
  /// Aceita `File` ou `XFile`. [path] é mantido só por compatibilidade com os
  /// chamadores (antes era o caminho no Storage).
  Future<String> uploadImage(Object file, String path) async {
    final Uint8List bytes;
    if (file is XFile) {
      bytes = await file.readAsBytes();
    } else if (file is File) {
      bytes = await file.readAsBytes();
    } else {
      throw ArgumentError('Use File ou XFile');
    }
    if (bytes.length > maxImageBytes) throw ImageTooLargeException(bytes.length);
    return toDataUrl(bytes);
  }

  /// Nada a apagar: a imagem vive dentro do documento e some junto com ele.
  Future<void> deleteByUrl(String url) async {}
}
