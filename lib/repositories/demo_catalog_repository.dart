import '../models/catalog_record.dart';
import '../models/page_result.dart';
import 'catalog_repository.dart';

/// In-memory catalog used for published demos without a live API.
class DemoCatalogRepository implements CatalogRepository {
  DemoCatalogRepository() {
    _rows = {
      for (final entry in _seed.entries)
        entry.key: entry.value
            .map((row) => CatalogRecord(row.id, row.values))
            .toList(),
    };
  }

  late final Map<CatalogKind, List<CatalogRecord>> _rows;

  static final _seed = <CatalogKind, List<CatalogRecord>>{
    CatalogKind.albums: [
      CatalogRecord(1, {
        'title': 'Impera',
        'catalogCode': 'GHOST-IMP',
        'albumType': 'studio',
        'year': 2022,
        'label': 'Loma Vista',
        'coverUrl': '',
      }),
      CatalogRecord(2, {
        'title': 'Prequelle',
        'catalogCode': 'GHOST-PREQ',
        'albumType': 'studio',
        'year': 2018,
        'label': 'Loma Vista',
        'coverUrl': '',
      }),
    ],
    CatalogKind.members: [
      CatalogRecord(1, {
        'firstName': 'Chris',
        'lastName': 'Catalyst',
        'role': 'Гитара',
        'email': 'chris@example.com',
        'joinedYear': 2020,
        'yearsInBand': 6,
        'fee': 85000,
        'photoUrl': '',
        'bio': '',
        'albumIds': <int>[1],
        'stageName': 'Ghoul 1',
        'maskCode': 'MASK-1',
        'appointedOn': '2024-01-01',
      }),
      CatalogRecord(2, {
        'firstName': 'Per',
        'lastName': 'Eriksson',
        'role': 'Гитара',
        'email': 'per@example.com',
        'joinedYear': 2019,
        'yearsInBand': 7,
        'fee': 90000,
        'photoUrl': '',
        'bio': '',
        'albumIds': <int>[2],
        'stageName': 'Ghoul 2',
        'maskCode': 'MASK-2',
        'appointedOn': '2024-01-01',
      }),
    ],
    CatalogKind.tracks: [
      CatalogRecord(1, {
        'title': 'Kaisarion',
        'albumId': 1,
        'trackNumber': 2,
        'durationSeconds': 302,
        'genre': 'Рок',
      }),
    ],
    CatalogKind.concerts: [
      CatalogRecord(1, {
        'city': 'Стокгольм',
        'venue': 'Арена',
        'date': '2027-03-20',
        'albumId': 1,
        'memberIds': <int>[1],
        'ticketCode': 'IMP-270320',
        'ticketPrice': 3500,
        'contactEmail': 'concert@example.com',
        'status': 'plan',
      }),
    ],
    CatalogKind.merch: [
      CatalogRecord(1, {
        'name': 'Футболка Meliora',
        'sku': 'GH-001',
        'category': 'Одежда',
        'albumId': 1,
        'stock': 24,
        'price': 2500,
      }),
      CatalogRecord(2, {
        'name': 'Винил Impera',
        'sku': 'GH-VIN-01',
        'category': 'Винил',
        'albumId': 1,
        'stock': 12,
        'price': 4500,
      }),
    ],
  };

  @override
  Future<PageResult<CatalogRecord>> find(
    CatalogKind kind,
    Map<String, String> query,
  ) async {
    var items = _rows[kind]!
        .where((row) => query['includeDeleted'] == 'true' || !row.isDeleted)
        .toList();
    final search = query['search']?.trim().toLowerCase();
    if (search != null && search.isNotEmpty) {
      items = items
          .where((row) => row.title(kind).toLowerCase().contains(search))
          .toList();
    }
    final page = int.tryParse(query['page'] ?? '') ?? 1;
    final size = int.tryParse(query['size'] ?? '') ?? 10;
    final start = (page - 1) * size;
    final slice = start >= items.length
        ? <CatalogRecord>[]
        : items.skip(start).take(size).toList();
    return PageResult(
      items: slice,
      page: page,
      size: size,
      total: items.length,
    );
  }

  @override
  Future<List<CatalogRecord>> lookup(CatalogKind kind) async =>
      _rows[kind]!.where((row) => !row.isDeleted).toList();

  @override
  Future<CatalogRecord> findById(CatalogKind kind, int id) async =>
      _rows[kind]!.firstWhere((row) => row.id == id);

  @override
  Future<CatalogRecord> create(
    CatalogKind kind,
    Map<String, Object?> values,
  ) async {
    final id =
        _rows[kind]!.fold(0, (max, row) => row.id > max ? row.id : max) + 1;
    final row = CatalogRecord(id, values);
    _rows[kind]!.add(row);
    return row;
  }

  @override
  Future<CatalogRecord> update(
    CatalogKind kind,
    int id,
    Map<String, Object?> values,
  ) async {
    final index = _rows[kind]!.indexWhere((row) => row.id == id);
    final row = CatalogRecord(id, values);
    _rows[kind]![index] = row;
    return row;
  }

  @override
  Future<void> delete(CatalogKind kind, int id, {bool hard = false}) async {
    final index = _rows[kind]!.indexWhere((row) => row.id == id);
    if (hard) {
      _rows[kind]!.removeAt(index);
    } else {
      final row = _rows[kind]![index];
      _rows[kind]![index] = CatalogRecord(
        row.id,
        row.values,
        deletedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<int> deleteMany(CatalogKind kind, Set<int> ids) async {
    for (final id in ids) {
      await delete(kind, id);
    }
    return ids.length;
  }

  @override
  Future<CatalogRecord> restore(CatalogKind kind, int id) async {
    final index = _rows[kind]!.indexWhere((row) => row.id == id);
    final old = _rows[kind]![index];
    final row = CatalogRecord(id, old.values);
    _rows[kind]![index] = row;
    return row;
  }

  @override
  void cancel(CatalogKind kind) {}

  @override
  void close() {}
}
