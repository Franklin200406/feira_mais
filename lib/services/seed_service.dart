import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/seed_data.dart';

/// Popula/limpa o Firestore com as lojas e produtos de exemplo.
/// As lojas recebem como `ownerId` o usuário logado, que passa a poder
/// editá-las. Os ids são determinísticos, então `run()` é idempotente.
class SeedService {
  SeedService._();

  static const _productPrefix = 'seed_';

  static String _productId(int index, String storeId) =>
      '$_productPrefix${storeId}_${index.toString().padLeft(3, '0')}';

  static String _requireUid() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw FirebaseAuthException(
        code: 'unauthenticated',
        message: 'Faça login antes de carregar os dados de exemplo.',
      );
    }
    return uid;
  }

  /// Retorna a quantidade de documentos gravados (lojas + produtos).
  /// Lojas de exemplo que já pertencem a outra conta são puladas (as regras
  /// do Firestore não deixam alterar loja alheia), junto com seus produtos.
  static Future<int> run() async {
    final uid = _requireUid();
    final db = FirebaseFirestore.instance;
    final writes = <MapEntry<DocumentReference<Map<String, dynamic>>,
        Map<String, dynamic>>>[];

    final existing = await Future.wait(
      seedStores.map((s) => db.collection('stores').doc(s.id).get()),
    );
    final skipped = <String>{
      for (final doc in existing)
        if (doc.exists && doc.data()?['ownerId'] != uid) doc.id,
    };
    if (skipped.length == seedStores.length) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'already-exists',
        message: 'Os dados de exemplo já foram carregados por outra conta.',
      );
    }

    for (final s in seedStores) {
      if (skipped.contains(s.id)) continue;
      writes.add(MapEntry(db.collection('stores').doc(s.id), {
        'ownerId': uid,
        'name': s.name,
        'segment': s.segment,
        'address': s.address,
        'slogan': s.slogan,
        'phone': '',
        'imageUrl': s.imageUrl,
        'color': s.color.toARGB32(),
        'salesRank': s.salesRank,
        'quarterlyOrders': s.quarterlyOrders,
        'createdAt': FieldValue.serverTimestamp(),
      }));
    }

    for (var i = 0; i < seedProducts.length; i++) {
      final p = seedProducts[i];
      if (skipped.contains(p.storeId)) continue;
      writes.add(MapEntry(db.collection('products').doc(_productId(i, p.storeId)), {
        'storeId': p.storeId,
        'ownerId': uid,
        'name': p.name,
        'nameLower': p.name.toLowerCase(),
        'category': p.category,
        'price': p.price,
        'originalPrice': p.originalPrice,
        'description': p.description,
        'imageUrl': p.imageUrl,
        'descriptionImages': p.descriptionImages,
        'createdAt': FieldValue.serverTimestamp(),
      }));
    }

    await _commit(db, writes.length, (batch, i) {
      batch.set(writes[i].key, writes[i].value);
    });
    return writes.length;
  }

  /// Remove somente os documentos de exemplo do usuário logado.
  static Future<int> clear() async {
    final uid = _requireUid();
    final db = FirebaseFirestore.instance;
    final refs = <DocumentReference<Map<String, dynamic>>>[];

    final products =
        await db.collection('products').where('ownerId', isEqualTo: uid).get();
    for (final d in products.docs) {
      if (d.id.startsWith(_productPrefix)) refs.add(d.reference);
    }
    for (final s in seedStores) {
      final ref = db.collection('stores').doc(s.id);
      final doc = await ref.get();
      if (doc.exists && doc.data()?['ownerId'] == uid) refs.add(ref);
    }

    await _commit(db, refs.length, (batch, i) => batch.delete(refs[i]));
    return refs.length;
  }

  static Future<void> _commit(
    FirebaseFirestore db,
    int total,
    void Function(WriteBatch batch, int index) apply,
  ) async {
    const chunk = 400;
    for (var start = 0; start < total; start += chunk) {
      final batch = db.batch();
      final end = start + chunk < total ? start + chunk : total;
      for (var i = start; i < end; i++) {
        apply(batch, i);
      }
      await batch.commit();
    }
  }
}
