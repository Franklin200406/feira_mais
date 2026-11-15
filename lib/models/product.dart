import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  final String id;
  final String storeId;
  final String ownerId;
  final String name;
  final String category;
  final double price;
  final double? originalPrice;
  final String description;
  final String imageUrl;
  final List<String> descriptionImages;
  final DateTime? createdAt;

  const Product({
    required this.id,
    required this.storeId,
    required this.ownerId,
    required this.name,
    required this.category,
    required this.price,
    this.originalPrice,
    this.description = '',
    this.imageUrl = '',
    this.descriptionImages = const [],
    this.createdAt,
  });

  factory Product.fromMap(String id, Map<String, dynamic> map) {
    final created = map['createdAt'];
    return Product(
      id: id,
      storeId: (map['storeId'] as String?) ?? '',
      ownerId: (map['ownerId'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      category: (map['category'] as String?) ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      originalPrice: (map['originalPrice'] as num?)?.toDouble(),
      description: (map['description'] as String?) ?? '',
      imageUrl: (map['imageUrl'] as String?) ?? '',
      descriptionImages:
          List<String>.from((map['descriptionImages'] as List?) ?? const []),
      createdAt: created is Timestamp
          ? created.toDate()
          : (created is DateTime ? created : null),
    );
  }

  /// Inclui `nameLower`. `createdAt` é definido pelo service na criação.
  Map<String, dynamic> toMap() => {
        'storeId': storeId,
        'ownerId': ownerId,
        'name': name,
        'nameLower': name.toLowerCase(),
        'category': category,
        'price': price,
        'originalPrice': originalPrice,
        'description': description,
        'imageUrl': imageUrl,
        'descriptionImages': descriptionImages,
      };

  /// Use `clearOriginalPrice: true` para remover a promoção.
  Product copyWith({
    String? id,
    String? storeId,
    String? ownerId,
    String? name,
    String? category,
    double? price,
    double? originalPrice,
    bool clearOriginalPrice = false,
    String? description,
    String? imageUrl,
    List<String>? descriptionImages,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      originalPrice:
          clearOriginalPrice ? null : (originalPrice ?? this.originalPrice),
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      descriptionImages: descriptionImages ?? this.descriptionImages,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  bool get isOnSale => originalPrice != null && originalPrice! > price;
}
