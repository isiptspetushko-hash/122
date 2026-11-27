class MerchItem {
  const MerchItem({
    required this.id,
    required this.name,
    required this.sku,
    required this.category,
    required this.stock,
    required this.price,
    this.deletedAt,
  });

  final int id;
  final String name;
  final String sku;
  final String category;
  final int stock;
  final int price;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  MerchItem copyWith({
    String? name,
    String? sku,
    String? category,
    int? stock,
    int? price,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) => MerchItem(
    id: id,
    name: name ?? this.name,
    sku: sku ?? this.sku,
    category: category ?? this.category,
    stock: stock ?? this.stock,
    price: price ?? this.price,
    deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
  );
}
