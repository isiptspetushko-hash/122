import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_band_catalog/core/api_exceptions.dart';
import 'package:music_band_catalog/models/catalog_record.dart';
import 'package:music_band_catalog/repositories/api_catalog_repository.dart';

typedef Responder = Future<ResponseBody> Function(RequestOptions options);

class StubAdapter implements HttpClientAdapter {
  StubAdapter(this.responder);
  final Responder responder;
  int calls = 0;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    calls++;
    lastRequest = options;
    return responder(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

ApiCatalogRepository repositoryWith(StubAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test/api'))
    ..httpClientAdapter = adapter;
  return ApiCatalogRepository(dio);
}

void main() {
  test('разбирает серверную страницу и передаёт параметры поиска', () async {
    final adapter = StubAdapter(
      (_) async => jsonResponse(200, {
        'items': [
          {
            'id': 7,
            'name': 'Футболка',
            'sku': 'GH-007',
            'category': 'Одежда',
            'albumId': 1,
            'stock': 5,
            'price': 2500,
          },
        ],
        'page': 2,
        'size': 10,
        'total': 14,
      }),
    );
    final repo = repositoryWith(adapter);
    addTearDown(repo.close);

    final page = await repo.find(CatalogKind.merch, {
      'search': 'футболка',
      'page': '2',
      'size': '10',
    });

    expect(page.items.single.id, 7);
    expect(page.page, 2);
    expect(page.total, 14);
    expect(adapter.lastRequest!.queryParameters['search'], 'футболка');
  });

  test('создаёт запись POST-запросом', () async {
    final adapter = StubAdapter(
      (options) async => jsonResponse(201, {
        ...options.data as Map<String, dynamic>,
        'id': 15,
      }),
    );
    final repo = repositoryWith(adapter);
    addTearDown(repo.close);

    final row = await repo.create(CatalogKind.albums, {
      'title': 'Новый альбом',
      'catalogCode': 'NEW-1',
      'albumType': 'studio',
      'year': 2026,
      'label': 'Band Desk',
    });

    expect(row.id, 15);
    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, '/albums');
  });

  test('преобразует 422 в ошибки полей', () async {
    final adapter = StubAdapter(
      (_) async => jsonResponse(422, {
        'message': 'Проверьте поля формы',
        'errors': {'sku': 'Это значение уже используется'},
      }),
    );
    final repo = repositoryWith(adapter);
    addTearDown(repo.close);

    await expectLater(
      repo.create(CatalogKind.merch, const {}),
      throwsA(
        isA<ValidationException>().having(
          (error) => error.errors['sku'],
          'sku',
          'Это значение уже используется',
        ),
      ),
    );
  });

  test('преобразует 409 в понятный конфликт', () async {
    final adapter = StubAdapter(
      (_) async => jsonResponse(409, {
        'message': 'Удаление невозможно. Связанных записей: 2',
      }),
    );
    final repo = repositoryWith(adapter);
    addTearDown(repo.close);

    await expectLater(
      repo.delete(CatalogKind.albums, 1),
      throwsA(
        isA<ConflictException>().having(
          (error) => error.message,
          'message',
          contains('Связанных записей: 2'),
        ),
      ),
    );
  });

  test('повторяет только чтение при сетевом сбое', () async {
    final adapter = StubAdapter(
      (options) async => throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      ),
    );
    final repo = repositoryWith(adapter);
    addTearDown(repo.close);

    await expectLater(
      repo.lookup(CatalogKind.albums),
      throwsA(isA<NetworkException>()),
    );
    expect(adapter.calls, 3);
  });

  test('не повторяет создание при сетевом сбое', () async {
    final adapter = StubAdapter(
      (options) async => throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      ),
    );
    final repo = repositoryWith(adapter);
    addTearDown(repo.close);

    await expectLater(
      repo.create(CatalogKind.albums, const {}),
      throwsA(isA<NetworkException>()),
    );
    expect(adapter.calls, 1);
  });
}
