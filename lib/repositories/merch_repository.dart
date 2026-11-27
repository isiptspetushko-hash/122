import '../data/seed_data.dart';
import '../models/merch_item.dart';
import '../models/merch_query.dart';
import '../models/page_result.dart';

abstract interface class MerchRepository {
  Future<PageResult<MerchItem>> find(MerchQuery query);
  Future<void> softDelete(int id);
  Future<void> hardDelete(int id);
  Future<void> restore(int id);
  Future<int> softDeleteMany(Set<int> ids);
}

class InMemoryMerchRepository implements MerchRepository {
  final List<MerchItem> _items = [...seedMerch];

  @override
  Future<PageResult<MerchItem>> find(MerchQuery q) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    var rows = _items.where((x) => q.includeDeleted || !x.isDeleted).toList();
    final needle = q.search.trim().toLowerCase();
    if (needle.isNotEmpty) {
      rows = rows
          .where(
            (x) =>
                x.name.toLowerCase().contains(needle) ||
                x.sku.toLowerCase().contains(needle),
          )
          .toList();
    }
    if (q.category != null) {
      rows = rows.where((x) => x.category == q.category).toList();
    }
    if (q.stockFrom != null) {
      rows = rows.where((x) => x.stock >= q.stockFrom!).toList();
    }
    if (q.stockTo != null) {
      rows = rows.where((x) => x.stock <= q.stockTo!).toList();
    }
    if (q.priceFrom != null) {
      rows = rows.where((x) => x.price >= q.priceFrom!).toList();
    }
    if (q.priceTo != null) {
      rows = rows.where((x) => x.price <= q.priceTo!).toList();
    }
    rows.sort((a, b) {
      final result = switch (q.sortField) {
        'category' => a.category.compareTo(b.category),
        'stock' => a.stock.compareTo(b.stock),
        'price' => a.price.compareTo(b.price),
        _ => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      };
      return q.sortAscending ? result : -result;
    });
    final total = rows.length;
    final from = (q.page - 1) * q.size;
    final to = (from + q.size) > total ? total : from + q.size;
    return PageResult(
      items: from >= total ? [] : rows.sublist(from, to),
      page: q.page,
      size: q.size,
      total: total,
    );
  }

  int _index(int id) => _items.indexWhere((x) => x.id == id);

  @override
  Future<void> softDelete(int id) async {
    final i = _index(id);
    if (i < 0) throw StateError('Товар не найден');
    _items[i] = _items[i].copyWith(deletedAt: DateTime.now());
  }

  @override
  Future<void> restore(int id) async {
    final i = _index(id);
    if (i < 0) throw StateError('Товар не найден');
    _items[i] = _items[i].copyWith(clearDeletedAt: true);
  }

  @override
  Future<void> hardDelete(int id) async =>
      _items.removeWhere((x) => x.id == id);

  @override
  Future<int> softDeleteMany(Set<int> ids) async {
    var count = 0;
    for (final id in ids) {
      final i = _index(id);
      if (i >= 0 && !_items[i].isDeleted) {
        _items[i] = _items[i].copyWith(deletedAt: DateTime.now());
        count++;
      }
    }
    return count;
  }
}
