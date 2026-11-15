import 'package:flutter/material.dart';

class Store {
  final String id;
  final String ownerId;
  final String name;
  final String segment;
  final String address;
  final String slogan;
  final String phone;
  final String imageUrl;
  final Color color;
  final int? salesRank;
  final String? quarterlyOrders;

  const Store({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.segment,
    required this.address,
    required this.slogan,
    this.phone = '',
    this.imageUrl = '',
    required this.color,
    this.salesRank,
    this.quarterlyOrders,
  });

  factory Store.fromMap(String id, Map<String, dynamic> map) {
    return Store(
      id: id,
      ownerId: (map['ownerId'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      segment: (map['segment'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      slogan: (map['slogan'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      imageUrl: (map['imageUrl'] as String?) ?? '',
      color: Color((map['color'] as num?)?.toInt() ?? 0xFFE65100),
      salesRank: (map['salesRank'] as num?)?.toInt(),
      quarterlyOrders: map['quarterlyOrders'] as String?,
    );
  }

  /// Não inclui `createdAt`: o service define o timestamp na criação.
  Map<String, dynamic> toMap() => {
        'ownerId': ownerId,
        'name': name,
        'segment': segment,
        'address': address,
        'slogan': slogan,
        'phone': phone,
        'imageUrl': imageUrl,
        'color': color.toARGB32(),
        'salesRank': salesRank,
        'quarterlyOrders': quarterlyOrders,
      };

  Store copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? segment,
    String? address,
    String? slogan,
    String? phone,
    String? imageUrl,
    Color? color,
    int? salesRank,
    String? quarterlyOrders,
  }) {
    return Store(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      segment: segment ?? this.segment,
      address: address ?? this.address,
      slogan: slogan ?? this.slogan,
      phone: phone ?? this.phone,
      imageUrl: imageUrl ?? this.imageUrl,
      color: color ?? this.color,
      salesRank: salesRank ?? this.salesRank,
      quarterlyOrders: quarterlyOrders ?? this.quarterlyOrders,
    );
  }

  bool get isTopSeller => salesRank != null;

  // Texto do avatar (ex.: "C&A" -> "C&A", "Renner" -> "R", "O Boticário" -> "OB")
  String get initials {
    if (name.isEmpty) return '?';
    if (name.length <= 3) return name;
    final words = name.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.length == 1) return name[0].toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }
}
