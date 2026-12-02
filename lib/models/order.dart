import 'package:cloud_firestore/cloud_firestore.dart';

/// Item congelado no momento da compra (preço e nome não mudam depois).
class OrderItem {
  final String productId;
  final String storeId;
  final String name;
  final String imageUrl;
  final double price;
  final int quantity;

  const OrderItem({
    required this.productId,
    required this.storeId,
    required this.name,
    required this.imageUrl,
    required this.price,
    required this.quantity,
  });

  double get subtotal => price * quantity;

  factory OrderItem.fromMap(Map<String, dynamic> map) => OrderItem(
        productId: (map['productId'] as String?) ?? '',
        storeId: (map['storeId'] as String?) ?? '',
        name: (map['name'] as String?) ?? '',
        imageUrl: (map['imageUrl'] as String?) ?? '',
        price: (map['price'] as num?)?.toDouble() ?? 0,
        quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'storeId': storeId,
        'name': name,
        // Fotos enviadas pelo app são data URLs grandes; o pedido guarda só
        // links http(s) para não estourar o limite de 1 MiB do documento.
        'imageUrl': imageUrl.startsWith('http') ? imageUrl : '',
        'price': price,
        'quantity': quantity,
      };
}

class Order {
  static const statusReceived = 'recebido';
  static const statusCanceled = 'cancelado';

  final String id;
  final String buyerId;
  final List<OrderItem> items;
  final double total;
  final String status;
  final DateTime? createdAt;

  const Order({
    required this.id,
    required this.buyerId,
    required this.items,
    required this.total,
    required this.status,
    this.createdAt,
  });

  int get itemCount => items.fold(0, (acc, i) => acc + i.quantity);

  bool get canCancel => status == statusReceived;

  factory Order.fromMap(String id, Map<String, dynamic> map) {
    final created = map['createdAt'];
    return Order(
      id: id,
      buyerId: (map['buyerId'] as String?) ?? '',
      items: [
        for (final raw in (map['items'] as List?) ?? const [])
          if (raw is Map) OrderItem.fromMap(Map<String, dynamic>.from(raw)),
      ],
      total: (map['total'] as num?)?.toDouble() ?? 0,
      status: (map['status'] as String?) ?? statusReceived,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
