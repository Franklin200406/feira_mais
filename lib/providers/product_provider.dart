import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/product.dart';
import '../services/product_service.dart';
import '../services/storage_service.dart';
import '../utils/firebase_errors.dart';
import '../utils/offline.dart';
import '../utils/product_filter.dart';

export '../utils/product_filter.dart' show ProductSort;

class ProductProvider extends ChangeNotifier {
  ProductProvider({ProductService? service, StorageService? storage})
      : _service = service ?? ProductService(),
        _storage = storage ?? StorageService();

  final ProductService _service;
  final StorageService _storage;
  StreamSubscription<List<Product>>? _sub;
  String? _uid;

  List<Product> all = [];
  bool loading = false;
  String? error;

  // Filtros
  String query = '';
  String? category;
  double? minPrice;
  double? maxPrice;
  bool onlyOnSale = false;
  ProductSort sort = ProductSort.relevance;

  List<Product> get filtered => filterProducts(
        all,
        query: query,
        category: category,
        minPrice: minPrice,
        maxPrice: maxPrice,
        onlyOnSale: onlyOnSale,
        sort: sort,
      );

  bool get hasActiveFilters =>
      query.isNotEmpty ||
      category != null ||
      minPrice != null ||
      maxPrice != null ||
      onlyOnSale ||
      sort != ProductSort.relevance;

  List<Product> byStore(String storeId) =>
      all.where((p) => p.storeId == storeId).toList();

  /// Produtos das lojas do usuário logado.
  List<Product> get mine =>
      _uid == null ? const [] : all.where((p) => p.ownerId == _uid).toList();

  Product? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  // Atualização de filtros
  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  void setCategory(String? value) {
    category = value;
    notifyListeners();
  }

  void setPriceRange(double? min, double? max) {
    minPrice = min;
    maxPrice = max;
    notifyListeners();
  }

  void setOnlyOnSale(bool value) {
    onlyOnSale = value;
    notifyListeners();
  }

  void setSort(ProductSort value) {
    sort = value;
    notifyListeners();
  }

  void clearFilters() {
    query = '';
    category = null;
    minPrice = null;
    maxPrice = null;
    onlyOnSale = false;
    sort = ProductSort.relevance;
    notifyListeners();
  }

  /// Chamado pelo ProxyProvider em main.dart quando o usuário muda.
  void bindUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _sub?.cancel();
    _sub = null;
    all = [];
    error = null;
    loading = uid != null;
    if (uid != null) _listen();
    scheduleMicrotask(notifyListeners);
  }

  void _listen() {
    _sub = _service.watchAll().listen(
      (list) {
        all = list;
        loading = false;
        error = null;
        notifyListeners();
      },
      onError: (Object e) {
        error = translateError(e);
        loading = false;
        notifyListeners();
      },
    );
  }

  /// Reinicia a escuta (botão "Tentar novamente").
  Future<void> refresh() async {
    _sub?.cancel();
    error = null;
    loading = _uid != null;
    notifyListeners();
    if (_uid != null) _listen();
  }

  /// Aviso para a tela mostrar após uma operação concluída (ex.: offline).
  String? notice;

  /// Devolve e limpa o aviso pendente.
  String? takeNotice() {
    final n = notice;
    notice = null;
    return n;
  }

  Future<bool> _run(Future<void> Function() action) async {
    error = null;
    notice = null;
    try {
      await action();
      return true;
    } on OfflineWriteException {
      // A escrita está na fila do Firestore; não é falha (e reenviar
      // duplicaria o item).
      notice = offlineNotice;
      return true;
    } catch (e) {
      error = translateError(e);
      notifyListeners();
      return false;
    }
  }

  Future<String> _upload(XFile file, String ownerId, String productId, String tag) {
    return _storage.uploadImage(
      file,
      'products/$ownerId/$productId/${tag}_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
  }

  /// `image` = foto de capa; `descriptionFiles` = fotos extras da descrição.
  /// `ownerId` é preenchido com o usuário logado.
  Future<bool> create(
    Product product, {
    XFile? image,
    List<XFile> descriptionFiles = const [],
  }) {
    final uid = _uid;
    if (uid == null) {
      error = 'Faça login para continuar.';
      notifyListeners();
      return Future.value(false);
    }
    return _run(() async {
      final id = _service.newId();
      var toSave = product.copyWith(id: id, ownerId: uid);
      if (image != null) {
        toSave = toSave.copyWith(imageUrl: await _upload(image, uid, id, 'capa'));
      }
      if (descriptionFiles.isNotEmpty) {
        final urls = <String>[...toSave.descriptionImages];
        for (final f in descriptionFiles) {
          urls.add(await _upload(f, uid, id, 'desc'));
        }
        toSave = toSave.copyWith(descriptionImages: urls);
      }
      await _service.create(toSave).orOffline();
    });
  }

  Future<bool> update(
    Product product, {
    XFile? image,
    List<XFile> descriptionFiles = const [],
  }) {
    return _run(() async {
      var toSave = product;
      String? oldCover;
      if (image != null) {
        oldCover = product.imageUrl;
        toSave = toSave.copyWith(
          imageUrl: await _upload(image, product.ownerId, product.id, 'capa'),
        );
      }
      if (descriptionFiles.isNotEmpty) {
        final urls = <String>[...toSave.descriptionImages];
        for (final f in descriptionFiles) {
          urls.add(await _upload(f, product.ownerId, product.id, 'desc'));
        }
        toSave = toSave.copyWith(descriptionImages: urls);
      }
      await _service.update(toSave).orOffline();
      if (oldCover != null) {
        await _storage.deleteByUrl(oldCover).catchError((_) {});
      }
    });
  }

  Future<bool> delete(String id) {
    final product = byId(id);
    return _run(() async {
      await _service.delete(id).orOffline();
      if (product != null) {
        for (final url in [product.imageUrl, ...product.descriptionImages]) {
          await _storage.deleteByUrl(url).catchError((_) {});
        }
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
