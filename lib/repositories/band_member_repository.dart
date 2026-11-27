import '../data/seed_data.dart';
import '../models/band_member.dart';
import '../models/band_member_query.dart';
import '../models/page_result.dart';

abstract interface class BandMemberRepository {
  Future<PageResult<BandMember>> find(BandMemberQuery query);
  Future<void> softDelete(int id);
  Future<void> hardDelete(int id);
  Future<void> restore(int id);
  Future<int> softDeleteMany(Set<int> ids);
}

class InMemoryBandMemberRepository implements BandMemberRepository {
  final List<BandMember> _items = [...seedMembers];

  @override
  Future<PageResult<BandMember>> find(BandMemberQuery q) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    var rows = _items.where((x) => q.includeDeleted || !x.isDeleted).toList();
    final needle = q.search.trim().toLowerCase();
    if (needle.isNotEmpty) {
      rows = rows
          .where(
            (x) =>
                x.fullName.toLowerCase().contains(needle) ||
                x.role.toLowerCase().contains(needle),
          )
          .toList();
    }
    if (q.role != null) rows = rows.where((x) => x.role == q.role).toList();
    if (q.yearsFrom != null) {
      rows = rows.where((x) => x.yearsInBand >= q.yearsFrom!).toList();
    }
    if (q.yearsTo != null) {
      rows = rows.where((x) => x.yearsInBand <= q.yearsTo!).toList();
    }
    rows.sort((a, b) {
      final result = switch (q.sortField) {
        'role' => a.role.compareTo(b.role),
        'yearsInBand' => a.yearsInBand.compareTo(b.yearsInBand),
        'fee' => a.fee.compareTo(b.fee),
        _ => a.lastName.toLowerCase().compareTo(b.lastName.toLowerCase()),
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
    if (i < 0) throw StateError('Участник не найден');
    _items[i] = _items[i].copyWith(deletedAt: DateTime.now());
  }

  @override
  Future<void> restore(int id) async {
    final i = _index(id);
    if (i < 0) throw StateError('Участник не найден');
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
