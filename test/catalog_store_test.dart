import 'package:flutter_test/flutter_test.dart';
import 'package:music_band_catalog/core/validators.dart';
import 'package:music_band_catalog/models/catalog_record.dart';
import 'package:music_band_catalog/repositories/catalog_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const albums = CatalogKind.albums;
  const concerts = CatalogKind.concerts;
  const tracks = CatalogKind.tracks;

  test('сохраняет создание и корзину после повторной загрузки', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = CatalogStore(prefs);
    addTearDown(store.dispose);
    await store.save(albums, null, {
      ...store.find(albums, 1)!.values,
      'title': 'Новый альбом',
      'catalogCode': 'ghost-test',
    });
    final inserted = store.all(albums).last;
    await store.remove(albums, {inserted.id});

    await prefs.reload();
    final restarted = CatalogStore(prefs);
    addTearDown(restarted.dispose);
    final saved = restarted.find(albums, inserted.id)!;
    expect(saved.string('catalogCode'), 'GHOST-TEST');
    expect(saved.isDeleted, isTrue);
    await restarted.restore(albums, inserted.id);
    expect(restarted.find(albums, inserted.id)!.isDeleted, isFalse);
  });

  test('повторный код отклоняется без учёта регистра', () async {
    final store = CatalogStore();
    addTearDown(store.dispose);
    final values = {
      ...store.find(concerts, 1)!.values,
      'ticketCode': 'imp-270320',
    };
    await expectLater(
      store.save(concerts, null, values),
      throwsA(
        isA<CatalogException>().having(
          (error) => error.field,
          'field',
          'ticketCode',
        ),
      ),
    );
    await store.save(concerts, 1, values);
    expect(store.find(concerts, 1)!.string('ticketCode'), 'IMP-270320');
  });

  test(
    'проверяет доступный состав концерта и блокирует удаление альбома',
    () async {
      final store = CatalogStore();
      addTearDown(store.dispose);
      final field = catalogFields[concerts]!.firstWhere(
        (field) => field.key == 'memberIds',
      );
      expect(
        store.options(concerts, field, 2).map((row) => row.id),
        contains(2),
      );
      expect(
        store.options(concerts, field, 2).map((row) => row.id),
        isNot(contains(1)),
      );
      await expectLater(
        store.save(concerts, 1, {
          ...store.find(concerts, 1)!.values,
          'albumId': 2,
        }),
        throwsA(
          isA<CatalogException>().having(
            (error) => error.field,
            'field',
            'memberIds',
          ),
        ),
      );
      final count = store
          .related(albums, store.find(albums, 1)!)
          .values
          .fold(0, (count, rows) => count + rows.length);
      await expectLater(
        store.remove(albums, {1}),
        throwsA(
          isA<CatalogException>().having(
            (error) => error.message,
            'message',
            contains('Связанных записей: $count'),
          ),
        ),
      );
      expect(store.find(albums, 1)!.isDeleted, isFalse);
    },
  );

  test('учитывает трек в корзине при физическом удалении альбома', () async {
    final store = CatalogStore();
    addTearDown(store.dispose);
    await store.save(albums, null, {
      ...store.find(albums, 1)!.values,
      'catalogCode': 'GHOST-NEW',
    });
    final albumId = store.all(albums).last.id;
    await store.save(tracks, null, {
      ...store.find(tracks, 1)!.values,
      'albumId': albumId,
    });
    final trackId = store.all(tracks).last.id;
    await store.remove(tracks, {trackId});
    await store.remove(albums, {albumId});
    await expectLater(
      store.remove(albums, {albumId}, permanently: true),
      throwsA(isA<CatalogException>()),
    );
    await expectLater(
      store.restore(tracks, trackId),
      throwsA(isA<CatalogException>()),
    );
  });

  test('проверяет календарную дату', () {
    final field = catalogFields[concerts]!.firstWhere(
      (field) => field.key == 'date',
    );
    expect(validateField(field, '2026-02-29'), isNotNull);
    expect(validateField(field, '2024-02-29'), isNull);
  });
}
