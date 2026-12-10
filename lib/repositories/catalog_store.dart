import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api_exceptions.dart';
import '../core/validators.dart';
import '../models/catalog_record.dart';
import '../models/page_result.dart';
import '../state/load_status.dart';
import 'catalog_repository.dart';

class CatalogException implements Exception {
  const CatalogException(
    this.message, {
    this.field,
    this.fieldErrors = const {},
  });
  final String message;
  final String? field;
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

class CatalogStore extends ChangeNotifier {
  CatalogStore(this._repository);
  final CatalogRepository _repository;

  final Map<CatalogKind, PageResult<CatalogRecord>> _pages = {};
  final Map<CatalogKind, List<CatalogRecord>> _references = {};
  final Map<CatalogKind, Map<int, CatalogRecord>> _details = {};
  final Map<CatalogKind, Map<String, String>> _queries = {};
  final Map<CatalogKind, LoadStatus> _statuses = {};
  final Map<CatalogKind, String?> _errors = {};
  Future<void>? _referenceLoad;
  bool _saving = false;

  bool get recovered => false;
  bool get saving => _saving;
  LoadStatus status(CatalogKind kind) => _statuses[kind] ?? LoadStatus.loading;
  String? error(CatalogKind kind) => _errors[kind];
  PageResult<CatalogRecord> page(CatalogKind kind) =>
      _pages[kind] ?? PageResult.empty();

  List<CatalogRecord> all(CatalogKind kind, {bool includeDeleted = false}) {
    final merged = <int, CatalogRecord>{
      for (final row in _references[kind] ?? const <CatalogRecord>[])
        row.id: row,
      for (final row in _pages[kind]?.items ?? const <CatalogRecord>[])
        row.id: row,
      ...?_details[kind],
    }.values;
    return merged.where((row) => includeDeleted || !row.isDeleted).toList();
  }

  CatalogRecord? find(CatalogKind kind, int? id) {
    if (id == null) return null;
    return all(
      kind,
      includeDeleted: true,
    ).where((row) => row.id == id).firstOrNull;
  }

  Future<void> load(
    CatalogKind kind,
    Map<String, String> query, {
    bool force = false,
  }) async {
    final normalized = {
      ...query,
      'sort': query['sort'] ?? '${kind.titleKey},asc',
      'page': query['page'] ?? '1',
      'size': query['size'] ?? '10',
      if (query['deleted'] == 'true') 'includeDeleted': 'true',
    }..remove('deleted');
    if (!force &&
        mapEquals(_queries[kind], normalized) &&
        _statuses[kind] == LoadStatus.success) {
      return;
    }
    _queries[kind] = normalized;
    _statuses[kind] = LoadStatus.loading;
    _errors[kind] = null;
    notifyListeners();
    try {
      final result = await _repository.find(kind, normalized);
      if (!mapEquals(_queries[kind], normalized)) return;
      _pages[kind] = result;
      _details
          .putIfAbsent(kind, () => {})
          .addEntries(result.items.map((row) => MapEntry(row.id, row)));
      _statuses[kind] = LoadStatus.success;
    } on CatalogRequestCancelled {
      return;
    } on ApiException catch (error) {
      if (!mapEquals(_queries[kind], normalized)) return;
      _errors[kind] = error.message;
      _statuses[kind] = LoadStatus.error;
    } catch (_) {
      if (!mapEquals(_queries[kind], normalized)) return;
      _errors[kind] = 'Не удалось загрузить данные.';
      _statuses[kind] = LoadStatus.error;
    }
    notifyListeners();
  }

  Future<void> loadReferences({bool force = false}) {
    if (!force && _references.length == CatalogKind.values.length) {
      return Future.value();
    }
    if (!force && _referenceLoad != null) return _referenceLoad!;
    final future = Future.wait([
      for (final kind in CatalogKind.values)
        _repository.lookup(kind).then((rows) {
          _references[kind] = rows;
          _details
              .putIfAbsent(kind, () => {})
              .addEntries(rows.map((row) => MapEntry(row.id, row)));
        }),
    ]).then((_) => notifyListeners());
    _referenceLoad = future.whenComplete(() => _referenceLoad = null);
    return _referenceLoad!;
  }

  Future<CatalogRecord?> ensureRecord(CatalogKind kind, int id) async {
    if (find(kind, id) case final existing?) return existing;
    try {
      final row = await _repository.findById(kind, id);
      _details.putIfAbsent(kind, () => {})[row.id] = row;
      notifyListeners();
      return row;
    } on NotFoundException {
      return null;
    }
  }

  Map<String, String> choices(CatalogKind kind, FieldSpec field) => {
    ...field.choices,
    if (const ['role', 'category', 'genre'].contains(field.key))
      for (final row in all(kind, includeDeleted: true))
        if (row.string(field.key).isNotEmpty)
          row.string(field.key): row.string(field.key),
  };

  List<CatalogRecord> options(CatalogKind kind, FieldSpec field, int? albumId) {
    final rows = all(field.target!);
    if (kind == CatalogKind.concerts && field.key == 'memberIds') {
      return rows
          .where((row) => row.ids('albumIds').contains(albumId))
          .toList();
    }
    return rows;
  }

  Map<CatalogKind, List<CatalogRecord>> related(
    CatalogKind kind,
    CatalogRecord row,
  ) => switch (kind) {
    CatalogKind.albums => {
      CatalogKind.members: all(
        CatalogKind.members,
      ).where((member) => member.ids('albumIds').contains(row.id)).toList(),
      for (final child in [
        CatalogKind.tracks,
        CatalogKind.concerts,
        CatalogKind.merch,
      ])
        child: all(child).where((item) => item['albumId'] == row.id).toList(),
    },
    CatalogKind.members => {
      CatalogKind.concerts: all(
        CatalogKind.concerts,
      ).where((concert) => concert.ids('memberIds').contains(row.id)).toList(),
    },
    _ => {},
  };

  Future<void> save(
    CatalogKind kind,
    int? id,
    Map<String, Object?> input,
  ) async {
    if (_saving) {
      throw const CatalogException('Дождитесь завершения сохранения');
    }
    final values = _normalizeAndValidate(kind, input);
    _saving = true;
    notifyListeners();
    try {
      final row = id == null
          ? await _repository.create(kind, values)
          : await _repository.update(kind, id, values);
      _upsert(kind, row);
      await _refresh(kind);
    } on ValidationException catch (error) {
      throw CatalogException(error.message, fieldErrors: error.errors);
    } on ApiException catch (error) {
      throw CatalogException(error.message);
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Map<String, Object?> _normalizeAndValidate(
    CatalogKind kind,
    Map<String, Object?> input,
  ) {
    final values = <String, Object?>{};
    for (final field in catalogFields[kind]!) {
      final value = input[field.key];
      final error = validateField(field, value);
      if (error != null) throw CatalogException(error, field: field.key);
      values[field.key] = switch (field.type) {
        FieldType.number => int.parse(value.toString().trim()),
        FieldType.link => value,
        FieldType.links => (value as List<int>).toSet().toList(),
        _ when field.pattern == codePattern =>
          value.toString().trim().toUpperCase(),
        _ => value?.toString().trim() ?? '',
      };
    }
    return values;
  }

  Future<void> remove(
    CatalogKind kind,
    Set<int> ids, {
    bool permanently = false,
  }) async {
    try {
      if (!permanently && ids.length > 1) {
        await _repository.deleteMany(kind, ids);
      } else {
        for (final id in ids) {
          await _repository.delete(kind, id, hard: permanently);
        }
      }
      if (permanently) {
        _references[kind]?.removeWhere((row) => ids.contains(row.id));
        _details[kind]?.removeWhere((id, _) => ids.contains(id));
      } else {
        final now = DateTime.now();
        for (final id in ids) {
          if (find(kind, id) case final row?) {
            _upsert(kind, CatalogRecord(row.id, row.values, deletedAt: now));
          }
        }
      }
      await _refresh(kind);
    } on ApiException catch (error) {
      throw CatalogException(error.message);
    }
  }

  Future<void> restore(CatalogKind kind, int id) async {
    try {
      _upsert(kind, await _repository.restore(kind, id));
      await _refresh(kind);
    } on ApiException catch (error) {
      throw CatalogException(error.message);
    }
  }

  void _upsert(CatalogKind kind, CatalogRecord row) {
    _details.putIfAbsent(kind, () => {})[row.id] = row;
    final refs = _references[kind];
    if (refs != null) {
      refs.removeWhere((item) => item.id == row.id);
      refs.add(row);
    }
  }

  Future<void> _refresh(CatalogKind kind) async {
    final query = _queries[kind];
    if (query != null) await load(kind, query, force: true);
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }
}
