import '../models/catalog_record.dart';

String? validateField(FieldSpec field, Object? value) {
  final input = value?.toString().trim() ?? '';
  if (field.type == FieldType.link) {
    return value is int ? null : 'Выберите значение';
  }
  if (field.type == FieldType.links) {
    return value is List<int> && value.isNotEmpty
        ? null
        : 'Выберите хотя бы один вариант';
  }
  if (input.isEmpty) return field.optional ? null : 'Заполните поле';
  if (field.type == FieldType.number) {
    final number = int.tryParse(input);
    final max = field.key == 'joinedYear' ? DateTime.now().year : field.max;
    if (number == null || number < field.min || (max != null && number > max)) {
      return max == null
          ? 'Введите целое число от ${field.min}'
          : 'Введите целое число от ${field.min} до $max';
    }
    return null;
  }
  if (field.type == FieldType.date) {
    final date = DateTime.tryParse(input);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(input) ||
        date == null ||
        !date.toIso8601String().startsWith('${input}T') ||
        date.year == 0) {
      return 'Введите реальную дату в формате ГГГГ-ММ-ДД';
    }
    if (field.key == 'appointedOn' &&
        (date.year < 1960 || date.isAfter(DateTime.now()))) {
      return 'Дата должна быть между 1960 годом и сегодняшним днём';
    }
    return null;
  }
  if (input.runes.length < field.min) return 'Минимум ${field.min} символов';
  if (field.max case final max? when input.runes.length > max) {
    return 'Максимум $max символов';
  }
  if (field.pattern case final pattern? when !RegExp(pattern).hasMatch(input)) {
    return pattern == emailPattern
        ? 'Введите корректный адрес почты'
        : 'Используйте латиницу, цифры и дефис';
  }
  return null;
}
