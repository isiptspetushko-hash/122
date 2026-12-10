import 'package:dio/dio.dart';

import '../models/catalog_record.dart';
import '../models/page_result.dart';

abstract interface class CatalogRepository {
  Future<PageResult<CatalogRecord>> find(
    CatalogKind kind,
    Map<String, String> query,
  );
  Future<List<CatalogRecord>> lookup(CatalogKind kind);
  Future<CatalogRecord> findById(CatalogKind kind, int id);
  Future<CatalogRecord> create(CatalogKind kind, Map<String, Object?> values);
  Future<CatalogRecord> update(
    CatalogKind kind,
    int id,
    Map<String, Object?> values,
  );
  Future<void> delete(CatalogKind kind, int id, {bool hard = false});
  Future<int> deleteMany(CatalogKind kind, Set<int> ids);
  Future<CatalogRecord> restore(CatalogKind kind, int id);
  void cancel(CatalogKind kind);
  void close();
}

class CatalogRequestCancelled implements Exception {
  const CatalogRequestCancelled();
}

typedef CancelTokenFactory = CancelToken Function();
