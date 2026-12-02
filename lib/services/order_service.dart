import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../models/order.dart';

/// Pedidos ficam no Firestore em `orders/{orderId}`.
class OrderService {
  OrderService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('orders');

  /// Pedidos do comprador, do mais recente para o mais antigo. A ordenação é
  /// feita no app para dispensar índice composto no Firestore.
  Stream<List<Order>> watchMine(String uid) => _col
      .where('buyerId', isEqualTo: uid)
      .snapshots()
      .map((snap) => snap.docs.map((d) => Order.fromMap(d.id, d.data())).toList()
        ..sort((a, b) {
          final da = a.createdAt, db = b.createdAt;
          if (da == null) return -1; // recém-criado (timestamp pendente)
          if (db == null) return 1;
          return db.compareTo(da);
        }));

  Future<String> create(String uid, List<OrderItem> items) async {
    final total = items.fold<double>(0, (acc, i) => acc + i.subtotal);
    final ref = await _col.add({
      'buyerId': uid,
      'items': items.map((i) => i.toMap()).toList(),
      'storeIds': items.map((i) => i.storeId).toSet().toList(),
      'total': double.parse(total.toStringAsFixed(2)),
      'status': Order.statusReceived,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> cancel(String orderId) =>
      _col.doc(orderId).update({'status': Order.statusCanceled});
}
