import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/realtime_service.dart';
import '../utils/firebase_errors.dart';

/// Favoritos, lojas seguidas, histórico de produtos vistos e contador de
/// visualizações, todos no Realtime Database (ver [RealtimeService]).
class LibraryProvider extends ChangeNotifier {
  LibraryProvider({RealtimeService? realtime}) : _realtimeOverride = realtime;

  final RealtimeService? _realtimeOverride;
  RealtimeService? _realtime;
  RealtimeService get _rt =>
      _realtime ??= _realtimeOverride ?? RealtimeService();

  final List<StreamSubscription<Map<String, Object?>>> _subs = [];
  String? _uid;

  Map<String, int> _favorites = {};
  Map<String, int> _follows = {};
  Map<String, int> _history = {};
  bool loading = false;
  String? error;

  /// Ids dos favoritos, do mais recente para o mais antigo.
  List<String> get favoriteIds => _sortedKeys(_favorites);

  /// Ids das lojas seguidas, da mais recente para a mais antiga.
  List<String> get followedStoreIds => _sortedKeys(_follows);

  /// Ids dos produtos vistos, do acesso mais recente para o mais antigo.
  List<String> get historyIds => _sortedKeys(_history);

  bool isFavorite(String productId) => _favorites.containsKey(productId);

  bool isFollowing(String storeId) => _follows.containsKey(storeId);

  static List<String> _sortedKeys(Map<String, int> map) =>
      (map.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
          .map((e) => e.key)
          .toList();

  static Map<String, int> _toTimestamps(Map<String, Object?> raw) => {
        for (final e in raw.entries)
          if (e.value is num) e.key: (e.value as num).toInt(),
      };

  /// Chamado pelo ProxyProvider em main.dart quando o usuário muda.
  void bindUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _favorites = {};
    _follows = {};
    _history = {};
    error = null;
    loading = uid != null;
    if (uid != null) {
      var pending = 3;
      void listen(String node, void Function(Map<String, int>) assign) {
        var first = true;
        _subs.add(_rt.watchMap('$node/$uid').listen(
          (raw) {
            assign(_toTimestamps(raw));
            if (first) {
              first = false;
              if (--pending == 0) loading = false;
            }
            notifyListeners();
          },
          onError: (Object e) {
            error = translateError(e);
            loading = false;
            notifyListeners();
          },
        ));
      }

      listen('favorites', (m) => _favorites = m);
      listen('follows', (m) => _follows = m);
      listen('history', (m) => _history = m);
    }
    scheduleMicrotask(notifyListeners);
  }

  /// Alterna o favorito e devolve o novo estado (null em caso de erro).
  Future<bool?> toggleFavorite(String productId) =>
      _toggle('favorites', _favorites, productId);

  Future<bool?> toggleFollow(String storeId) =>
      _toggle('follows', _follows, storeId);

  Future<bool?> _toggle(String node, Map<String, int> map, String id) async {
    final uid = _uid;
    if (uid == null) return null;
    final adding = !map.containsKey(id);
    // Atualização otimista; o listener confirma com o valor do servidor.
    if (adding) {
      map[id] = DateTime.now().millisecondsSinceEpoch;
    } else {
      map.remove(id);
    }
    notifyListeners();
    try {
      final path = '$node/$uid/$id';
      adding ? await _rt.setTimestamp(path) : await _rt.remove(path);
      return adding;
    } catch (e) {
      if (adding) {
        map.remove(id);
      } else {
        map[id] = DateTime.now().millisecondsSinceEpoch;
      }
      error = translateError(e);
      notifyListeners();
      return null;
    }
  }

  /// Registra a abertura de um produto: atualiza o histórico do usuário e
  /// soma 1 no contador público de visualizações. Falhas são ignoradas
  /// (não devem atrapalhar a navegação).
  Future<void> registerView(String productId) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await Future.wait([
        _rt.setTimestamp('history/$uid/$productId'),
        _rt.increment('productViews/$productId'),
      ]);
    } catch (_) {}
  }

  Stream<int> watchViews(String productId) =>
      _rt.watchInt('productViews/$productId');

  Future<bool> clearHistory() async {
    final uid = _uid;
    if (uid == null) return false;
    try {
      await _rt.remove('history/$uid');
      return true;
    } catch (e) {
      error = translateError(e);
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}
