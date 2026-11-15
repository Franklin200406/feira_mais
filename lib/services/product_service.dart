import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/product.dart';

class ProductService {
  ProductService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('products');

  List<Product> _toList(QuerySnapshot<Map<String, dynamic>> snap) =>
      snap.docs.map((d) => Product.fromMap(d.id, d.data())).toList();

  Stream<List<Product>> watchAll() => _col.snapshots().map(_toList);

  Stream<List<Product>> watchByStore(String storeId) =>
      _col.where('storeId', isEqualTo: storeId).snapshots().map(_toList);

  /// Gera o id antecipadamente (útil para montar o caminho de upload da foto).
  String newId() => _col.doc().id;

  Future<String> create(Product product) async {
    final ref = product.id.isEmpty ? _col.doc() : _col.doc(product.id);
    await ref.set({
      ...product.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> update(Product product) =>
      _col.doc(product.id).update(product.toMap());

  Future<void> delete(String id) => _col.doc(id).delete();
}
