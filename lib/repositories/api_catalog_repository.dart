import 'dart:async';

import 'package:dio/dio.dart';

import '../core/api_exceptions.dart';
import '../core/config.dart';
import '../models/catalog_record.dart';
import '../models/page_result.dart';
import 'catalog_repository.dart';

class ApiCatalogRepository implements CatalogRepository {
  ApiCatalogRepository(this._dio);
  final Dio _dio;
  final Map<CatalogKind, CancelToken> _pending = {};

  Future<T> _read<T>(Future<T> Function() action) async {
    ApiException? last;
    for (var attempt = 0; attempt < apiRetryCount; attempt++) {
      try {
        return await guard(action);
      } on NetworkException catch (error) {
        last = error;
      } on ServerException catch (error) {
        last = error;
      }
      if (attempt + 1 < apiRetryCount) {
        await Future<void>.delayed(Duration(milliseconds: 250 * (attempt + 1)));
      }
    }
    throw last ?? const ServerException();
  }

  @override
  Future<PageResult<CatalogRecord>> find(
    CatalogKind kind,
    Map<String, String> query,
  ) async {
    cancel(kind);
    final token = CancelToken();
    _pending[kind] = token;
    try {
      return await _read(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          '/${kind.path}',
          queryParameters: query,
          cancelToken: token,
        );
        final data = response.data ?? const {};
        final rawItems = data['items'];
        return PageResult(
          items: rawItems is List
              ? rawItems
                    .whereType<Map>()
                    .map(
                      (item) => CatalogRecord.fromJson(
                        kind,
                        Map<String, dynamic>.from(item),
                      ),
                    )
                    .toList()
              : <CatalogRecord>[],
          page: int.tryParse('${data['page']}') ?? 1,
          size: int.tryParse('${data['size']}') ?? 10,
          total: int.tryParse('${data['total']}') ?? 0,
        );
      });
    } on RequestCancelledException {
      throw const CatalogRequestCancelled();
    } finally {
      if (identical(_pending[kind], token)) _pending.remove(kind);
    }
  }

  @override
  Future<List<CatalogRecord>> lookup(CatalogKind kind) => _read(() async {
    final response = await _dio.get<List<dynamic>>('/${kind.path}/lookup');
    return (response.data ?? const [])
        .whereType<Map>()
        .map(
          (item) =>
              CatalogRecord.fromJson(kind, Map<String, dynamic>.from(item)),
        )
        .toList();
  });

  @override
  Future<CatalogRecord> findById(CatalogKind kind, int id) => _read(() async {
    final response = await _dio.get<Map<String, dynamic>>('/${kind.path}/$id');
    return CatalogRecord.fromJson(kind, response.data ?? const {});
  });

  @override
  Future<CatalogRecord> create(CatalogKind kind, Map<String, Object?> values) =>
      guard(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          '/${kind.path}',
          data: values,
        );
        return CatalogRecord.fromJson(kind, response.data ?? const {});
      });

  @override
  Future<CatalogRecord> update(
    CatalogKind kind,
    int id,
    Map<String, Object?> values,
  ) => guard(() async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/${kind.path}/$id',
      data: values,
    );
    return CatalogRecord.fromJson(kind, response.data ?? const {});
  });

  @override
  Future<void> delete(CatalogKind kind, int id, {bool hard = false}) =>
      guard(() async {
        await _dio.delete<void>(
          '/${kind.path}/$id',
          queryParameters: {if (hard) 'hard': true},
        );
      });

  @override
  Future<int> deleteMany(CatalogKind kind, Set<int> ids) => guard(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/${kind.path}/bulk-delete',
      data: {'ids': ids.toList()},
    );
    return int.tryParse('${response.data?['deleted']}') ?? 0;
  });

  @override
  Future<CatalogRecord> restore(CatalogKind kind, int id) => guard(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/${kind.path}/$id/restore',
    );
    return CatalogRecord.fromJson(kind, response.data ?? const {});
  });

  @override
  void cancel(CatalogKind kind) {
    _pending.remove(kind)?.cancel('Устаревший запрос');
  }

  @override
  void close() {
    for (final token in _pending.values) {
      token.cancel('Репозиторий закрыт');
    }
    _pending.clear();
    _dio.close();
  }
}
