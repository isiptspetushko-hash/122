import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/validators.dart';
import '../data/seed_data.dart';
import '../models/catalog_record.dart';

class CatalogException implements Exception {
  const CatalogException(this.message, {this.field});
  final String message;
  final String? field;
  @override
  String toString() => message;
}

class CatalogStore extends ChangeNotifier {
  CatalogStore([this._prefs]) : _rows = _seed() {
    try {
      final raw = _prefs?.getString(storageKey);
      if (raw != null) {
        final snapshot = jsonDecode(raw) as Map<String, dynamic>;
        if (snapshot['version'] != 1) throw const FormatException();
        _rows = {
          for (final kind in CatalogKind.values)
            kind: (snapshot[kind.path] as List)
                .map(
                  (json) => CatalogRecord.fromJson(
                    kind,
                    json as Map<String, dynamic>,
                  ),
                )
                .toList(),
        };
        if (_rows.values.any(
          (rows) =>
              rows.any((row) => row.id <= 0) ||
              rows.map((row) => row.id).toSet().length != rows.length,
        )) {
          throw const FormatException();
        }
      } else if (_prefs?.getKeys().any(
            (key) => key.startsWith('band_desk_v'),
          ) ??
          false) {
        recovered = true;
      }
    } on Exception {
      _rows = _seed();
      recovered = true;
    } on TypeError {
      _rows = _seed();
      recovered = true;
    }
  }

  static const storageKey = 'band_desk_v1';
  final SharedPreferences? _prefs;
  Map<CatalogKind, List<CatalogRecord>> _rows;
  bool recovered = false;
  bool _saving = false;

  List<CatalogRecord> all(CatalogKind kind, {bool includeDeleted = false}) =>
      _rows[kind]!.where((row) => includeDeleted || !row.isDeleted).toList();

  CatalogRecord? find(CatalogKind kind, int? id) =>
      _rows[kind]!.where((row) => row.id == id).firstOrNull;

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
    final old = find(kind, id);
    if (id != null && (old == null || old.isDeleted)) {
      throw const CatalogException('Запись недоступна для редактирования');
    }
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
    if (kind == CatalogKind.merch) {
      values['sizeIds'] = old?.ids('sizeIds') ?? <int>[];
    }
    final record = CatalogRecord(
      id ?? _rows[kind]!.fold(0, (max, row) => row.id > max ? row.id : max) + 1,
      values,
    );
    _check(kind, record);
    await _replace(kind, [
      for (final row in _rows[kind]!)
        if (row.id != id) row,
      record,
    ]);
  }

  void _check(CatalogKind kind, CatalogRecord record) {
    for (final field in catalogFields[kind]!) {
      final value = record[field.key];
      if (field.type == FieldType.choice &&
          !choices(kind, field).containsKey(value)) {
        throw CatalogException('Выберите значение из списка', field: field.key);
      }
      if (field.target == null) continue;
      final allowed = options(
        kind,
        field,
        record['albumId'] as int?,
      ).map((row) => row.id).toSet();
      final valid = field.type == FieldType.link
          ? allowed.contains(value)
          : record.ids(field.key).isNotEmpty &&
                record.ids(field.key).every(allowed.contains);
      if (!valid) {
        throw CatalogException(
          'Выберите доступную связанную запись',
          field: field.key,
        );
      }
    }
    final uniqueKeys = switch (kind) {
      CatalogKind.albums => ['catalogCode'],
      CatalogKind.members => ['email', 'maskCode'],
      CatalogKind.tracks => ['trackNumber'],
      CatalogKind.concerts => ['ticketCode'],
      CatalogKind.merch => ['sku'],
    };
    for (final key in uniqueKeys) {
      final duplicate = all(kind).any(
        (row) =>
            row.id != record.id &&
            row.string(key).toLowerCase() == record.string(key).toLowerCase() &&
            (kind != CatalogKind.tracks || row['albumId'] == record['albumId']),
      );
      if (duplicate) {
        throw CatalogException('Это значение уже используется', field: key);
      }
    }
    if (kind == CatalogKind.members &&
        all(CatalogKind.concerts).any(
          (concert) =>
              concert.ids('memberIds').contains(record.id) &&
              !record.ids('albumIds').contains(concert['albumId']),
        )) {
      throw const CatalogException(
        'Участник заявлен на концерт этого альбома',
        field: 'albumIds',
      );
    }
  }

  Future<void> remove(
    CatalogKind kind,
    Set<int> ids, {
    bool permanently = false,
  }) async {
    int count = 0;
    if (kind == CatalogKind.albums) {
      for (final child in [
        CatalogKind.tracks,
        CatalogKind.concerts,
        CatalogKind.merch,
        CatalogKind.members,
      ]) {
        count += all(child, includeDeleted: permanently)
            .where(
              (row) => child == CatalogKind.members
                  ? row.ids('albumIds').any(ids.contains)
                  : ids.contains(row['albumId']),
            )
            .length;
      }
    } else if (kind == CatalogKind.members) {
      count = all(
        CatalogKind.concerts,
        includeDeleted: permanently,
      ).where((row) => row.ids('memberIds').any(ids.contains)).length;
    }
    if (count > 0) {
      throw CatalogException('Удаление невозможно. Связанных записей: $count');
    }
    final now = DateTime.now();
    await _replace(kind, [
      for (final row in _rows[kind]!)
        if (!ids.contains(row.id))
          row
        else if (!permanently)
          CatalogRecord(row.id, row.values, deletedAt: row.deletedAt ?? now),
    ]);
  }

  Future<void> restore(CatalogKind kind, int id) async {
    final old = find(kind, id);
    if (old == null || !old.isDeleted) return;
    final record = CatalogRecord(id, old.values);
    _check(kind, record);
    await _replace(kind, [
      for (final row in _rows[kind]!) row.id == id ? record : row,
    ]);
  }

  Future<void> _replace(CatalogKind kind, List<CatalogRecord> rows) async {
    if (_saving) {
      throw const CatalogException('Дождитесь завершения сохранения');
    }
    _saving = true;
    try {
      final next = {..._rows, kind: rows};
      if (_prefs case final prefs?) {
        final ok = await prefs.setString(
          storageKey,
          jsonEncode({
            'version': 1,
            for (final entry in next.entries)
              entry.key.path: entry.value.map((row) => row.toJson()).toList(),
          }),
        );
        if (!ok) {
          throw const CatalogException(
            'Не удалось записать данные в хранилище',
          );
        }
      }
      _rows = next;
      notifyListeners();
    } finally {
      _saving = false;
    }
  }

  static Map<CatalogKind, List<CatalogRecord>> _seed() => {
    CatalogKind.albums: [
      CatalogRecord(1, {
        'title': 'Impera',
        'catalogCode': 'GHOST-IMP',
        'albumType': 'studio',
        'year': 2022,
        'label': 'Loma Vista',
      }),
      CatalogRecord(2, {
        'title': 'Prequelle',
        'catalogCode': 'GHOST-PREQ',
        'albumType': 'studio',
        'year': 2018,
        'label': 'Loma Vista',
      }),
      CatalogRecord(3, {
        'title': 'Meliora',
        'catalogCode': 'GHOST-MEL',
        'albumType': 'studio',
        'year': 2015,
        'label': 'Loma Vista',
      }),
    ],
    CatalogKind.members: [
      for (final member in seedMembers)
        CatalogRecord(member.id, {
          'firstName': member.firstName,
          'lastName': member.lastName,
          'role': member.role,
          'yearsInBand': member.yearsInBand,
          'fee': member.fee,
          'email': 'member${member.id}@example.com',
          'joinedYear': 2026 - member.yearsInBand,
          'albumIds': <int>[1 + (member.id - 1) % 3],
          'stageName': 'Ghoul ${member.id}',
          'maskCode': 'MASK-${member.id}',
          'appointedOn': '2024-01-01',
        }, deletedAt: member.deletedAt),
    ],
    CatalogKind.merch: [
      for (final item in seedMerch)
        CatalogRecord(item.id, {
          'name': item.name,
          'sku': item.sku,
          'category': item.category,
          'stock': item.stock,
          'price': item.price,
          'sizeIds': <int>[],
          'albumId': item.name.contains('Prequelle')
              ? 2
              : item.name.contains('Meliora')
              ? 3
              : 1,
        }, deletedAt: item.deletedAt),
    ],
    CatalogKind.tracks: [
      CatalogRecord(1, {
        'title': 'Kaisarion',
        'albumId': 1,
        'trackNumber': 2,
        'durationSeconds': 302,
        'genre': 'Рок',
      }),
      CatalogRecord(2, {
        'title': 'Rats',
        'albumId': 2,
        'trackNumber': 2,
        'durationSeconds': 261,
        'genre': 'Хард-рок',
      }),
      CatalogRecord(3, {
        'title': 'Cirice',
        'albumId': 3,
        'trackNumber': 4,
        'durationSeconds': 362,
        'genre': 'Хеви-метал',
      }),
    ],
    CatalogKind.concerts: [
      CatalogRecord(1, {
        'city': 'Стокгольм',
        'venue': 'Зал «Арена»',
        'date': '2027-03-20',
        'albumId': 1,
        'memberIds': <int>[1, 4],
        'ticketCode': 'IMP-270320',
        'ticketPrice': 3500,
        'contactEmail': 'concert@example.com',
        'status': 'plan',
      }),
    ],
  };
}
