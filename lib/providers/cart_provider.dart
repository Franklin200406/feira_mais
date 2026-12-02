import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/product.dart';
import '../services/realtime_service.dart';
import '../utils/firebase_errors.dart';

class CartItem {
  final Product product;
  final int quantity;

  const CartItem({required this.product, required this.quantity});

  double get subtotal => product.price * quantity;

  CartItem copyWith({int? quantity}) =>
      CartItem(product: product, quantity: quantity ?? this.quantity);
}

/// Carrinho do usuário, persistido no Realtime Database em
/// `carts/{uid}/{productId} = quantidade`. Sincroniza em tempo real entre
/// aparelhos e sobrevive a fechar o app. Sem usuário logado, fica só em
/// memória (útil nos testes).
///
/// Os dados dos produtos (nome, preço, foto) vêm do catálogo do Firestore,
/// então o carrinho sempre mostra o preço atual. Produtos excluídos somem
/// do carrinho automaticamente.
class CartProvider extends ChangeNotifier {
  CartProvider({RealtimeService? realtime}) : _realtimeOverride = realtime;

  final RealtimeService? _realtimeOverride;
  RealtimeService? _realtime;
  RealtimeService get _rt =>
      _realtime ??= _realtimeOverride ?? RealtimeService();

  StreamSubscription<Map<String, Object?>>? _sub;
  String? _uid;

  final Map<String, int> _quantities = {};
  final Map<String, Product> _catalog = {};

  String? error;

  /// Limite por produto (o mesmo das regras do Realtime Database).
  static const maxQuantity = 99;

  /// Chamado pelo ProxyProvider em main.dart quando o usuário ou o catálogo
  /// mudam.
  void bind(String? uid, List<Product> catalog) {
    _catalog
      ..clear()
      ..addAll({for (final p in catalog) p.id: p});
    if (uid != _uid) {
      _uid = uid;
      _sub?.cancel();
      _sub = null;
      _quantities.clear();
      error = null;
      if (uid != null) {
        _sub = _rt.watchMap('carts/$uid').listen(
          (map) {
            _quantities
              ..clear()
              ..addAll({
                for (final e in map.entries)
                  if (e.value is num && (e.value as num) > 0)
                    e.key: (e.value as num).toInt(),
              });
            error = null;
            notifyListeners();
          },
          onError: (Object e) {
            error = translateError(e);
            notifyListeners();
          },
        );
      }
    }
    scheduleMicrotask(notifyListeners);
  }

  /// Usado sem Firebase (testes): adiciona produtos ao catálogo local.
  @visibleForTesting
  void registerProducts(Iterable<Product> products) {
    for (final p in products) {
      _catalog[p.id] = p;
    }
  }

  List<CartItem> get items => [
        for (final e in _quantities.entries)
          if (_catalog[e.key] != null)
            CartItem(product: _catalog[e.key]!, quantity: e.value),
      ];

  bool get isEmpty => items.isEmpty;

  /// Quantidade total de unidades no carrinho.
  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);

  double get total => items.fold(0, (sum, i) => sum + i.subtotal);

  int quantityOf(String productId) => _quantities[productId] ?? 0;

  void add(Product product, {int quantity = 1}) {
    if (quantity < 1) return;
    _catalog.putIfAbsent(product.id, () => product);
    _write(product.id, quantityOf(product.id) + quantity);
  }

  void remove(String productId) => _write(productId, 0);

  /// Quantidade menor que 1 remove o item.
  void setQuantity(String productId, int quantity) {
    if (!_quantities.containsKey(productId)) return;
    _write(productId, quantity);
  }

  void clear() {
    if (_quantities.isEmpty) return;
    _quantities.clear();
    notifyListeners();
    final uid = _uid;
    if (uid != null) _guard(_rt.remove('carts/$uid'));
  }

  void _write(String productId, int quantity) {
    if (quantity > maxQuantity) quantity = maxQuantity;
    if (quantity < 1) {
      _quantities.remove(productId);
    } else {
      _quantities[productId] = quantity;
    }
    notifyListeners();
    final uid = _uid;
    if (uid == null) return;
    final path = 'carts/$uid/$productId';
    _guard(quantity < 1 ? _rt.remove(path) : _rt.set(path, quantity));
  }

  void _guard(Future<void> write) {
    write.catchError((Object e) {
      error = translateError(e);
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
