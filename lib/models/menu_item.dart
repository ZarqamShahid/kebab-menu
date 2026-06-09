class MenuItem {
  final String? id;
  final String name;
  final double price;
  final String category;
  final String imageUrl;
  final bool hasDiscount;
  final double? discountPrice;

  MenuItem({
    this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.imageUrl,
    this.hasDiscount = false,
    this.discountPrice,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'category': category,
      'imageUrl': imageUrl,
      'hasDiscount': hasDiscount,
      'discountPrice': discountPrice,
      'createdAt': DateTime.now(), // Only used on creation
    };
  }

  factory MenuItem.fromMap(Map<String, dynamic> map, String documentId) {
    double safeParseDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0.0;
      return 0.0;
    }

    return MenuItem(
      id: documentId,
      name: map['name'] ?? '',
      price: safeParseDouble(map['price']),
      category: map['category'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      hasDiscount: map['hasDiscount'] ?? false,
      discountPrice: map['discountPrice'] != null ? safeParseDouble(map['discountPrice']) : null,
    );
  }
}