import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  StorageService({FirebaseStorage? storage, ImagePicker? picker})
      : _storage = storage ?? FirebaseStorage.instance,
        _picker = picker ?? ImagePicker();

  final FirebaseStorage _storage;
  final ImagePicker _picker;

  Future<XFile?> pick(ImageSource source) {
    return _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
  }

  /// Envia a imagem para `path` (ex.: `products/{ownerId}/{productId}/capa.jpg`)
  /// e devolve a URL de download. Aceita `File` ou `XFile`.
  Future<String> uploadImage(Object file, String path) async {
    final ref = _storage.ref(path);
    final metadata = SettableMetadata(contentType: 'image/jpeg');
    if (file is XFile) {
      final bytes = await file.readAsBytes();
      await ref.putData(bytes, metadata);
    } else if (file is File) {
      await ref.putFile(file, metadata);
    } else {
      throw ArgumentError('Use File ou XFile');
    }
    return ref.getDownloadURL();
  }

  /// Ignora URLs que não são do Firebase Storage ou arquivos inexistentes.
  Future<void> deleteByUrl(String url) async {
    if (url.isEmpty) return;
    try {
      await _storage.refFromURL(url).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    } on ArgumentError {
      // URL externa (ex.: imagens de exemplo): nada a apagar.
    }
  }
}
