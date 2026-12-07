import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  final String id;
  final String name;
  final String productId;
  final int count;
  final double price;
  final String createdAt;
  final String quantityType;
  final bool cardDiscountExcluded;
  final bool isUnlimitedStock;

  Product({
    required this.id,
    required this.name,
    required this.productId,
    required this.count,
    required this.price,
    required this.createdAt,
    required this.quantityType,
    this.cardDiscountExcluded = false,
    this.isUnlimitedStock = false,
  });

  // ------------------ Firestore → Map ------------------
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'productId': productId,
      'count': isUnlimitedStock ? 0 : count,
      'price': price,
      'totalPrice': isUnlimitedStock ? 0.0 : count * price,
      'createdAt': createdAt,
      'quantityType': quantityType,
      'cardDiscountExcluded': cardDiscountExcluded,
      'isUnlimitedStock': isUnlimitedStock,
    };
  }

  // ------------------ Map → Product ------------------
  factory Product.fromMap(Map<String, dynamic> map) {
    final qtyType = map['quantityType']?.toString() ?? 'Nos';
    final unlimited = (map['isUnlimitedStock'] as bool?) ?? (qtyType == 'Unlimited');
    return Product(
      id: map['id'],
      name: map['name'],
      productId: map['productId'] ?? '',
      count: (map['count'] as num?)?.toInt() ?? 0,
      price: (map['price'] as num).toDouble(),
      createdAt: map['createdAt']?.toString() ?? '',
      quantityType: qtyType,
      cardDiscountExcluded: map['cardDiscountExcluded'] ?? false,
      isUnlimitedStock: unlimited,
    );
  }

  // ------------------ Firestore → Product ------------------
  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final qtyType = data['quantityType']?.toString() ?? 'Nos';
    final unlimited = (data['isUnlimitedStock'] as bool?) ?? (qtyType == 'Unlimited');
    return Product(
      id: doc.id,
      name: data['name'] ?? '',
      productId: data['productId'] ?? '',
      count: (data['count'] as num?)?.toInt() ?? 0,
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      createdAt: data['createdAt']?.toString() ?? '',
      quantityType: qtyType,
      cardDiscountExcluded: data['cardDiscountExcluded'] ?? false,
      isUnlimitedStock: unlimited,
    );
  }

  // ------------------ ✅ REQUIRED FIX ------------------
  Product copyWith({
    String? id,
    String? name,
    String? productId,
    int? count,
    double? price,
    String? createdAt,
    String? quantityType,
    bool? cardDiscountExcluded,
    bool? isUnlimitedStock,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      productId: productId ?? this.productId,
      count: count ?? this.count,
      price: price ?? this.price,
      createdAt: createdAt ?? this.createdAt,
      quantityType: quantityType ?? this.quantityType,
      cardDiscountExcluded: cardDiscountExcluded ?? this.cardDiscountExcluded,
      isUnlimitedStock: isUnlimitedStock ?? this.isUnlimitedStock,
    );
  }

  // ------------------ Helper ------------------
  double get totalPrice => isUnlimitedStock ? 0.0 : count * price;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Product && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
