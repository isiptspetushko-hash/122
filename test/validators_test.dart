import 'package:flutter_test/flutter_test.dart';
import 'package:music_band_catalog/core/validators.dart';
import 'package:music_band_catalog/models/catalog_record.dart';

void main() {
  group('Валидатор обязательного текстового поля', () {
    const field = FieldSpec('title', 'Название', min: 2, max: 80);

    test('пустая строка отклоняется', () {
      expect(validateField(field, ''), isNotNull);
      expect(validateField(field, '   '), isNotNull);
    });

    test('непустая строка принимается', () {
      expect(validateField(field, 'Impera'), isNull);
    });

    test('слишком короткое значение отклоняется', () {
      expect(validateField(field, 'A'), 'Минимум 2 символов');
    });
  });

  group('Валидатор числа и даты', () {
    const year = FieldSpec(
      'year',
      'Год выпуска',
      type: FieldType.number,
      min: 1960,
      max: 2100,
    );
    const date = FieldSpec('date', 'Дата', type: FieldType.date);

    test('год вне диапазона отклоняется', () {
      expect(validateField(year, '1800'), isNotNull);
      expect(validateField(year, '2022'), isNull);
    });

    test('некорректная дата отклоняется', () {
      expect(validateField(date, '2024-13-40'), isNotNull);
      expect(validateField(date, '2024-03-20'), isNull);
    });
  });

  group('Валидатор связей', () {
    const album = FieldSpec(
      'albumId',
      'Альбом',
      type: FieldType.link,
      target: CatalogKind.albums,
    );
    const members = FieldSpec(
      'memberIds',
      'Участники',
      type: FieldType.links,
      target: CatalogKind.members,
    );

    test('связь требует выбранный id', () {
      expect(validateField(album, null), 'Выберите значение');
      expect(validateField(album, 1), isNull);
    });

    test('множественная связь требует хотя бы один id', () {
      expect(validateField(members, <int>[]), 'Выберите хотя бы один вариант');
      expect(validateField(members, <int>[1, 2]), isNull);
    });
  });
}
