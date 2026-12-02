import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:feiramais_pi/models/order.dart';
import 'package:feiramais_pi/models/product.dart';
import 'package:feiramais_pi/providers/cart_provider.dart';
import 'package:feiramais_pi/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Product _p(String id, double price) => Product(
      id: id,
      storeId: 's1',
      ownerId: 'o1',
      name: 'Produto $id',
      category: 'Moda',
      price: price,
    );

/// Imagem "ruidosa" (comprime mal), para forçar a redução.
Uint8List _noisyPng(int w, int h, {bool alpha = false}) {
  final image = img.Image(width: w, height: h, numChannels: alpha ? 4 : 3);
  var seed = 7;
  for (final px in image) {
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    px
      ..r = seed & 0xff
      ..g = (seed >> 8) & 0xff
      ..b = (seed >> 16) & 0xff;
    if (alpha) px.a = (seed >> 4) & 0xff;
  }
  return img.encodePng(image);
}

void main() {
  group('CartProvider (sem usuário: só memória)', () {
    test('adiciona, soma quantidades, total e remove', () {
      final cart = CartProvider();
      final a = _p('a', 10), b = _p('b', 2.5);
      cart.add(a);
      cart.add(a, quantity: 2);
      cart.add(b, quantity: 4);
      expect(cart.quantityOf('a'), 3);
      expect(cart.itemCount, 7);
      expect(cart.total, 40);
      cart.setQuantity('a', 0);
      expect(cart.quantityOf('a'), 0);
      expect(cart.items.single.product.id, 'b');
      cart.clear();
      expect(cart.isEmpty, isTrue);
    });

    test('respeita o limite de quantidade', () {
      final cart = CartProvider()..add(_p('a', 1), quantity: 150);
      expect(cart.quantityOf('a'), CartProvider.maxQuantity);
    });

    test('produto excluído do catálogo some do carrinho', () {
      final cart = CartProvider()..add(_p('a', 1));
      cart.bind(null, const []); // catálogo novo, sem o produto
      expect(cart.items, isEmpty);
    });
  });

  group('compressImage', () {
    test('reduz imagem grande para JPEG dentro do limite', () {
      final input = _noisyPng(2400, 1800);
      expect(input.length, greaterThan(StorageService.maxImageBytes));
      final out = compressImage(input);
      expect(out.length, lessThanOrEqualTo(StorageService.maxImageBytes));
      final decoded = img.decodeJpg(out)!;
      expect(decoded.width, lessThanOrEqualTo(StorageService.maxSide));
      expect(decoded.height, lessThanOrEqualTo(StorageService.maxSide));
    });

    test('PNG com transparência vira JPEG válido', () {
      final out = compressImage(_noisyPng(300, 300, alpha: true));
      expect(img.decodeJpg(out), isNotNull);
    });

    test('arquivo que não é imagem', () {
      expect(
        () => compressImage(Uint8List.fromList('não sou imagem'.codeUnits)),
        throwsA(isA<InvalidImageException>()),
      );
    });

    test('capa + 3 fotos cabem em um documento do Firestore (1 MiB)', () {
      // base64 aumenta 4/3; sobra margem para os demais campos.
      const perImage = (StorageService.maxImageBytes * 4) ~/ 3;
      expect(perImage * 4, lessThan(1024 * 1024 - 40 * 1024));
    });
  });

  group('Order', () {
    test('fromMap e totais', () {
      final order = Order.fromMap('abc123', {
        'buyerId': 'u1',
        'status': 'recebido',
        'total': 25.0,
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, 2)),
        'items': [
          {'productId': 'p1', 'name': 'X', 'price': 10, 'quantity': 2},
          {'productId': 'p2', 'name': 'Y', 'price': 5, 'quantity': 1},
        ],
      });
      expect(order.itemCount, 3);
      expect(order.items.first.subtotal, 20);
      expect(order.canCancel, isTrue);
      expect(order.createdAt, DateTime(2026, 1, 2));
    });

    test('item não guarda data URL (limite do documento)', () {
      const item = OrderItem(
        productId: 'p',
        storeId: 's',
        name: 'n',
        imageUrl: 'data:image/jpeg;base64,AAAA',
        price: 1,
        quantity: 1,
      );
      expect(item.toMap()['imageUrl'], '');
    });
  });
}
