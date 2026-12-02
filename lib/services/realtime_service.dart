import 'package:firebase_database/firebase_database.dart';

/// Acesso ao Firebase Realtime Database.
///
/// O Firestore guarda o catálogo (lojas e produtos). O Realtime Database guarda
/// os dados pessoais e de alta frequência, que mudam a todo momento e precisam
/// sincronizar na hora entre aparelhos:
///
/// ```
/// carts/{uid}/{productId}     = quantidade (int)
/// favorites/{uid}/{productId} = timestamp em ms
/// follows/{uid}/{storeId}     = timestamp em ms
/// history/{uid}/{productId}   = timestamp em ms (último acesso)
/// productViews/{productId}    = contador de visualizações (int)
/// ```
class RealtimeService {
  RealtimeService({FirebaseDatabase? database})
      : _db = database ?? FirebaseDatabase.instance;

  final FirebaseDatabase _db;

  DatabaseReference ref(String path) => _db.ref(path);

  /// Escuta um nó cujos filhos são `chave: valor` e devolve um mapa.
  Stream<Map<String, Object?>> watchMap(String path) =>
      ref(path).onValue.map((event) => _asMap(event.snapshot.value));

  Stream<int> watchInt(String path) => ref(path)
      .onValue
      .map((event) => (event.snapshot.value as num?)?.toInt() ?? 0);

  Future<void> set(String path, Object? value) => ref(path).set(value);

  Future<void> remove(String path) => ref(path).remove();

  /// Grava o horário do servidor (ms desde a época).
  Future<void> setTimestamp(String path) =>
      ref(path).set(ServerValue.timestamp);

  /// Incremento atômico no servidor.
  Future<void> increment(String path) =>
      ref(path).set(ServerValue.increment(1));

  static Map<String, Object?> _asMap(Object? value) {
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    // Chaves numéricas sequenciais podem chegar como lista.
    if (value is List) {
      return {
        for (var i = 0; i < value.length; i++)
          if (value[i] != null) '$i': value[i],
      };
    }
    return {};
  }
}
