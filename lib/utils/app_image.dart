import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// As fotos enviadas pelos usuários ficam no próprio documento do Firestore
/// como data URL (`data:image/jpeg;base64,...`), porque o Firebase Storage
/// exige o plano Blaze. Já as imagens de exemplo continuam sendo URLs http(s).
bool isDataUrl(String url) => url.startsWith('data:image/');

/// Gera o data URL de uma imagem JPEG.
String toDataUrl(Uint8List bytes) =>
    'data:image/jpeg;base64,${base64Encode(bytes)}';

// Decodificar base64 a cada build faria a imagem piscar (o MemoryImage só é
// reaproveitado pelo cache do Flutter se os bytes forem a mesma instância).
final Map<String, Uint8List> _decoded = {};

Uint8List _bytesOf(String dataUrl) {
  final cached = _decoded.remove(dataUrl);
  Uint8List decode() {
    try {
      return base64Decode(dataUrl.substring(dataUrl.indexOf(',') + 1));
    } on FormatException {
      // Bytes vazios fazem a imagem cair no errorBuilder em vez de quebrar a tela.
      return Uint8List(0);
    }
  }

  final bytes = cached ?? decode();
  _decoded[dataUrl] = bytes; // reinsere no fim: mantém os mais recentes
  if (_decoded.length > 40) _decoded.remove(_decoded.keys.first);
  return bytes;
}

ImageProvider imageProviderFor(String url) =>
    isDataUrl(url) ? MemoryImage(_bytesOf(url)) : NetworkImage(url);

/// Substitui `Image.network` aceitando também data URLs.
Widget appImage(
  String url, {
  BoxFit? fit,
  double? width,
  double? height,
  ImageLoadingBuilder? loadingBuilder,
  ImageErrorWidgetBuilder? errorBuilder,
}) {
  return Image(
    image: imageProviderFor(url),
    fit: fit,
    width: width,
    height: height,
    loadingBuilder: loadingBuilder,
    errorBuilder: errorBuilder,
  );
}
