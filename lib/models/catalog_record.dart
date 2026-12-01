enum CatalogKind {
  merch('merch', 'Мерч', 'Мерч музыкальной группы', 'Товар'),
  members('members', 'Состав', 'Состав музыкальной группы', 'Участник'),
  albums('albums', 'Альбомы', 'Альбомы группы', 'Альбом'),
  tracks('tracks', 'Треки', 'Треки группы', 'Трек'),
  concerts('concerts', 'Концерты', 'Концерты группы', 'Концерт');

  const CatalogKind(this.path, this.label, this.heading, this.singular);
  final String path, label, heading, singular;
  String get route => '/$path';
  String get titleKey => switch (this) {
    merch => 'name',
    members => 'lastName',
    concerts => 'city',
    _ => 'title',
  };
}

enum FieldType { text, number, choice, link, links, date }

class FieldSpec {
  const FieldSpec(
    this.key,
    this.label, {
    this.type = FieldType.text,
    this.min = 1,
    this.max,
    this.choices = const {},
    this.target,
    this.pattern,
    this.optional = false,
  });
  final String key, label;
  final FieldType type;
  final int min;
  final int? max;
  final Map<String, String> choices;
  final CatalogKind? target;
  final String? pattern;
  final bool optional;
}

const codePattern = r'^[A-Za-z0-9-]+$';
const emailPattern = r'^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)+$';
const roles = {
  'Вокал': 'Вокал',
  'Гитара': 'Гитара',
  'Бас': 'Бас',
  'Ударные': 'Ударные',
  'Клавиши': 'Клавиши',
};
const categories = {
  'Одежда': 'Одежда',
  'Винил': 'Винил',
  'CD': 'CD',
  'Постеры': 'Постеры',
  'Аксессуары': 'Аксессуары',
};
const genres = {
  'Рок': 'Рок',
  'Хард-рок': 'Хард-рок',
  'Хеви-метал': 'Хеви-метал',
  'Поп-рок': 'Поп-рок',
};
const albumField = FieldSpec(
  'albumId',
  'Альбом',
  type: FieldType.link,
  target: CatalogKind.albums,
);
const profileKeys = ['stageName', 'maskCode', 'appointedOn'];

const catalogFields = {
  CatalogKind.albums: [
    FieldSpec('title', 'Название', min: 2, max: 80),
    FieldSpec(
      'catalogCode',
      'Код альбома',
      min: 4,
      max: 20,
      pattern: codePattern,
    ),
    FieldSpec(
      'albumType',
      'Тип альбома',
      type: FieldType.choice,
      choices: {
        'studio': 'Студийный',
        'live': 'Концертный',
        'EP': 'EP',
        'single': 'Сингл',
      },
    ),
    FieldSpec(
      'year',
      'Год выпуска',
      type: FieldType.number,
      min: 1960,
      max: 2100,
    ),
    FieldSpec('label', 'Лейбл', min: 2, max: 80),
    FieldSpec('coverUrl', 'Ссылка на обложку', max: 200, optional: true),
  ],
  CatalogKind.members: [
    FieldSpec('firstName', 'Имя', min: 2, max: 40),
    FieldSpec('lastName', 'Фамилия', min: 2, max: 40),
    FieldSpec(
      'role',
      'Роль',
      type: FieldType.choice,
      choices: roles,
      min: 2,
      max: 40,
    ),
    FieldSpec('email', 'Почта', max: 254, pattern: emailPattern),
    FieldSpec(
      'joinedYear',
      'Год вступления',
      type: FieldType.number,
      min: 1960,
    ),
    FieldSpec(
      'yearsInBand',
      'Стаж в группе',
      type: FieldType.number,
      min: 0,
      max: 60,
    ),
    FieldSpec('fee', 'Гонорар, ₽', type: FieldType.number),
    FieldSpec('photoUrl', 'Ссылка на фото', max: 200, optional: true),
    FieldSpec('bio', 'Биография', max: 500, optional: true),
    FieldSpec(
      'albumIds',
      'Альбомы',
      type: FieldType.links,
      target: CatalogKind.albums,
    ),
    FieldSpec('stageName', 'Сценическое имя', min: 2, max: 40),
    FieldSpec('maskCode', 'Код маски', min: 3, max: 20, pattern: codePattern),
    FieldSpec('appointedOn', 'Дата назначения', type: FieldType.date),
  ],
  CatalogKind.tracks: [
    FieldSpec('title', 'Название', max: 120),
    albumField,
    FieldSpec('trackNumber', 'Номер трека', type: FieldType.number, max: 40),
    FieldSpec(
      'durationSeconds',
      'Длительность, сек.',
      type: FieldType.number,
      min: 10,
      max: 1200,
    ),
    FieldSpec(
      'genre',
      'Жанр',
      type: FieldType.choice,
      choices: genres,
      min: 2,
      max: 40,
    ),
  ],
  CatalogKind.concerts: [
    FieldSpec('city', 'Город', min: 2, max: 60),
    FieldSpec('venue', 'Площадка', min: 2, max: 80),
    FieldSpec('date', 'Дата концерта', type: FieldType.date),
    albumField,
    FieldSpec(
      'memberIds',
      'Участники концерта',
      type: FieldType.links,
      target: CatalogKind.members,
    ),
    FieldSpec(
      'ticketCode',
      'Код билета',
      min: 6,
      max: 20,
      pattern: codePattern,
    ),
    FieldSpec(
      'ticketPrice',
      'Цена билета, ₽',
      type: FieldType.number,
      min: 0,
      max: 1000000,
    ),
    FieldSpec(
      'contactEmail',
      'Контактная почта',
      max: 254,
      pattern: emailPattern,
    ),
    FieldSpec(
      'status',
      'Статус',
      type: FieldType.choice,
      choices: {
        'plan': 'Запланирован',
        'done': 'Завершён',
        'cancelled': 'Отменён',
      },
    ),
  ],
  CatalogKind.merch: [
    FieldSpec('name', 'Название', min: 2, max: 80),
    FieldSpec('sku', 'Артикул', min: 3, max: 20, pattern: codePattern),
    FieldSpec(
      'category',
      'Категория',
      type: FieldType.choice,
      choices: categories,
      min: 2,
      max: 40,
    ),
    albumField,
    FieldSpec('stock', 'Остаток', type: FieldType.number, min: 0, max: 100000),
    FieldSpec('price', 'Цена, ₽', type: FieldType.number),
  ],
};

class CatalogRecord {
  CatalogRecord(this.id, Map<String, Object?> values, {this.deletedAt})
    : values = Map.unmodifiable(
        values.map(
          (key, value) => MapEntry(
            key,
            value is List<int> ? List<int>.unmodifiable(value) : value,
          ),
        ),
      );

  final int id;
  final Map<String, Object?> values;
  final DateTime? deletedAt;
  bool get isDeleted => deletedAt != null;
  Object? operator [](String key) => values[key];
  String string(String key) => this[key]?.toString() ?? '';
  List<int> ids(String key) =>
      this[key] is List<int> ? this[key] as List<int> : const [];

  String title(CatalogKind kind) => switch (kind) {
    CatalogKind.members => '${string('lastName')} ${string('firstName')}',
    CatalogKind.concerts => '${string('city')} · ${string('venue')}',
    _ => string(kind.titleKey),
  };

  Map<String, Object?> toJson() => {
    ...values,
    'id': id,
    'deletedAt': deletedAt?.toIso8601String(),
  };

  factory CatalogRecord.fromJson(CatalogKind kind, Map<String, dynamic> json) {
    final values = <String, Object?>{};
    for (final field in catalogFields[kind]!) {
      final value = json[field.key];
      values[field.key] = switch (field.type) {
        FieldType.number => int.tryParse('$value') ?? 0,
        FieldType.link => int.tryParse('$value'),
        FieldType.links =>
          value is List ? value.whereType<int>().toList() : <int>[],
        _ => value is String ? value : '',
      };
    }
    if (kind == CatalogKind.merch) {
      final sizes = json['sizeIds'];
      values['sizeIds'] = sizes is List
          ? sizes.whereType<int>().toList()
          : <int>[];
    }
    return CatalogRecord(
      int.tryParse('${json['id']}') ?? 0,
      values,
      deletedAt: DateTime.tryParse('${json['deletedAt']}'),
    );
  }
}
