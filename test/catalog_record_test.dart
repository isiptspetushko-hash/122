import 'package:flutter_test/flutter_test.dart';
import 'package:music_band_catalog/models/catalog_record.dart';

void main() {
  group('Разбор модели CatalogRecord', () {
    test('отсутствующие поля не приводят к исключению', () {
      final album = CatalogRecord.fromJson(CatalogKind.albums, {'id': 1});
      expect(album.id, 1);
      expect(album.string('title'), '');
      expect(album['year'], 0);
    });

    test('разбирает числа и списки id', () {
      final track = CatalogRecord.fromJson(CatalogKind.tracks, {
        'id': 3,
        'title': 'Kaisarion',
        'albumId': '1',
        'trackNumber': 2,
        'durationSeconds': 302,
        'genre': 'Рок',
      });
      expect(track['albumId'], 1);
      expect(track['trackNumber'], 2);
      expect(track.title(CatalogKind.tracks), 'Kaisarion');
    });

    test('разбирает участников с albumIds', () {
      final member = CatalogRecord.fromJson(CatalogKind.members, {
        'id': 5,
        'firstName': 'Mia',
        'lastName': 'Karlsson',
        'role': 'Вокал',
        'email': 'mia@example.com',
        'joinedYear': 2018,
        'yearsInBand': 5,
        'fee': 100000,
        'albumIds': [1, 2],
        'stageName': 'Papa',
        'maskCode': 'MASK-X',
        'appointedOn': '2020-01-01',
      });
      expect(member.ids('albumIds'), [1, 2]);
      expect(member.title(CatalogKind.members), 'Karlsson Mia');
    });

    test('deletedAt помечает запись удалённой', () {
      final row = CatalogRecord.fromJson(CatalogKind.merch, {
        'id': 9,
        'name': 'Значок',
        'sku': 'PIN-1',
        'category': 'Аксессуары',
        'albumId': 1,
        'stock': 1,
        'price': 500,
        'deletedAt': '2026-01-01T00:00:00.000',
      });
      expect(row.isDeleted, isTrue);
    });
  });
}
