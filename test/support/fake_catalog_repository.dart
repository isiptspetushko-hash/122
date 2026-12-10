import 'package:music_band_catalog/models/catalog_record.dart';
import 'package:music_band_catalog/models/page_result.dart';
import 'package:music_band_catalog/repositories/catalog_repository.dart';

class FakeCatalogRepository implements CatalogRepository {
  FakeCatalogRepository({
    this.delay = Duration.zero,
    this.failWith,
    Map<CatalogKind, List<CatalogRecord>>? rows,
  }) : rows = rows ?? _defaultRows();

  Duration delay;
  Object? failWith;
  final Map<CatalogKind, List<CatalogRecord>> rows;

  static Map<CatalogKind, List<CatalogRecord>> _defaultRows() => {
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
    ],
  };

  Future<T> _maybeFail<T>(Future<T> Function() action) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (failWith != null) throw failWith!;
    return action();
  }

  @override
  Future<PageResult<CatalogRecord>> find(
    CatalogKind kind,
    Map<String, String> query,
  ) => _maybeFail(() async {
    final items = rows[kind]!
        .where((row) => query['includeDeleted'] == 'true' || !row.isDeleted)
        .toList();
    return PageResult(
      items: items,
      page: int.tryParse(query['page'] ?? '') ?? 1,
      size: int.tryParse(query['size'] ?? '') ?? 10,
      total: items.length,
    );
  });

  @override
  Future<List<CatalogRecord>> lookup(CatalogKind kind) => _maybeFail(
    () async => rows[kind]!.where((row) => !row.isDeleted).toList(),
  );

  @override
  Future<CatalogRecord> findById(CatalogKind kind, int id) =>
      _maybeFail(() async => rows[kind]!.firstWhere((row) => row.id == id));

  @override
  Future<CatalogRecord> create(CatalogKind kind, Map<String, Object?> values) =>
      _maybeFail(() async {
        final id =
            rows[kind]!.fold(0, (max, row) => row.id > max ? row.id : max) + 1;
        final row = CatalogRecord(id, values);
        rows[kind]!.add(row);
        return row;
      });

  @override
  Future<CatalogRecord> update(
    CatalogKind kind,
    int id,
    Map<String, Object?> values,
  ) => _maybeFail(() async {
    final index = rows[kind]!.indexWhere((row) => row.id == id);
    final row = CatalogRecord(id, values);
    rows[kind]![index] = row;
    return row;
  });

  @override
  Future<void> delete(CatalogKind kind, int id, {bool hard = false}) =>
      _maybeFail(() async {
        final index = rows[kind]!.indexWhere((row) => row.id == id);
        if (hard) {
          rows[kind]!.removeAt(index);
        } else {
          final row = rows[kind]![index];
          rows[kind]![index] = CatalogRecord(
            row.id,
            row.values,
            deletedAt: DateTime.now(),
          );
        }
      });

  @override
  Future<int> deleteMany(CatalogKind kind, Set<int> ids) =>
      _maybeFail(() async {
        for (final id in ids) {
          await delete(kind, id);
        }
        return ids.length;
      });

  @override
  Future<CatalogRecord> restore(CatalogKind kind, int id) =>
      _maybeFail(() async {
        final index = rows[kind]!.indexWhere((row) => row.id == id);
        final old = rows[kind]![index];
        final row = CatalogRecord(id, old.values);
        rows[kind]![index] = row;
        return row;
      });

  @override
  void cancel(CatalogKind kind) {}

  @override
  void close() {}
}
