import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/store.dart';
import '../services/storage_service.dart';
import '../services/store_service.dart';
import '../utils/firebase_errors.dart';
import '../utils/offline.dart';

class StoreProvider extends ChangeNotifier {
  StoreProvider({StoreService? service, StorageService? storage})
      : _service = service ?? StoreService(),
        _storage = storage ?? StorageService();

  final StoreService _service;
  final StorageService _storage;
  StreamSubscription<List<Store>>? _sub;
  String? _uid;

  List<Store> all = [];
  bool loading = false;
  String? error;

  List<Store> get mine =>
      _uid == null ? const [] : all.where((s) => s.ownerId == _uid).toList();

  /// Lojas com ranking, da melhor para a pior.
  List<Store> get topSellers =>
      all.where((s) => s.isTopSeller).toList()
        ..sort((a, b) => a.salesRank!.compareTo(b.salesRank!));

  Store? byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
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

  /// `ownerId` é preenchido com o usuário logado. `image` é a foto da fachada.
  Future<bool> create(Store store, {XFile? image}) {
    final uid = _uid;
    if (uid == null) {
      error = 'Faça login para continuar.';
      notifyListeners();
      return Future.value(false);
    }
    return _run(() async {
      final id = _service.newId();
      var toSave = store.copyWith(id: id, ownerId: uid);
      if (image != null) {
        final url = await _storage.uploadImage(
          image,
          'stores/$uid/$id/fachada_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        toSave = toSave.copyWith(imageUrl: url);
      }
      await _service.create(toSave).orOffline();
    });
  }

  Future<bool> update(Store store, {XFile? image}) {
    return _run(() async {
      var toSave = store;
      if (image != null) {
        final url = await _storage.uploadImage(
          image,
          'stores/${store.ownerId}/${store.id}/fachada_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        final old = store.imageUrl;
        toSave = store.copyWith(imageUrl: url);
        await _service.update(toSave).orOffline();
        await _storage.deleteByUrl(old).catchError((_) {});
        return;
      }
      await _service.update(toSave).orOffline();
    });
  }

  /// Apaga a loja e os produtos dela.
  Future<bool> delete(String id) {
    final store = byId(id);
    return _run(() async {
      await _service.delete(id).orOffline();
      if (store != null) {
        await _storage.deleteByUrl(store.imageUrl).catchError((_) {});
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
