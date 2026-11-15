import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/store.dart';

class StoreService {
  StoreService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('stores');

  List<Store> _toList(QuerySnapshot<Map<String, dynamic>> snap) =>
      snap.docs.map((d) => Store.fromMap(d.id, d.data())).toList();

  Stream<List<Store>> watchAll() => _col.snapshots().map(_toList);

  Stream<List<Store>> watchByOwner(String uid) =>
      _col.where('ownerId', isEqualTo: uid).snapshots().map(_toList);

  /// Gera o id antecipadamente (útil para montar o caminho de upload da foto).
  String newId() => _col.doc().id;

  Future<String> create(Store store) async {
    final ref = store.id.isEmpty ? _col.doc() : _col.doc(store.id);
    await ref.set({
      ...store.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> update(Store store) => _col.doc(store.id).update(store.toMap());

  /// Apaga a loja e todos os produtos dela.
  Future<void> delete(String id) async {
    final products =
        await _db.collection('products').where('storeId', isEqualTo: id).get();
    final batch = _db.batch();
    for (final doc in products.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_col.doc(id));
    await batch.commit();
  }
}
