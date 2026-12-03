import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:music_band_catalog/main.dart';
import 'package:music_band_catalog/repositories/catalog_store.dart';

import 'support/fake_catalog_repository.dart';

MusicBandApp testApp() =>
    MusicBandApp(store: CatalogStore(FakeCatalogRepository()));

void main() {
  testWidgets('смена альбома исключает прежних участников из формы концерта', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.text('Добавить'))).go('/concerts/1/edit');
    await tester.pumpAndSettle();

    final oldMember = find.widgetWithText(FilterChip, 'Catalyst Chris');
    expect(tester.widget<FilterChip>(oldMember).selected, isTrue);
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prequelle').last);
    await tester.pumpAndSettle();

    expect(oldMember, findsNothing);
    final newMember = find.widgetWithText(FilterChip, 'Eriksson Per');
    expect(tester.widget<FilterChip>(newMember).selected, isFalse);
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Выберите хотя бы один вариант'), findsOneWidget);
  });

  testWidgets('открывается каталог мерча', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    expect(find.text('Мерч музыкальной группы'), findsOneWidget);
    expect(find.text('Поиск по товару или артикулу'), findsOneWidget);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('форма показывает ошибки и предупреждает при выходе', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Добавить'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Создать'));
    await tester.tap(find.text('Создать'));
    await tester.pumpAndSettle();
    expect(find.text('Заполните поле'), findsWidgets);
    expect(find.text('Выберите значение'), findsWidgets);
    final field = find.byType(TextFormField).first;
    await tester.ensureVisible(field);
    await tester.enterText(field, 'Тестовый мерч');
    await tester.ensureVisible(find.text('Отмена'));
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(find.text('Есть несохранённые изменения'), findsOneWidget);
    await tester.tap(find.text('Остаться'));
    await tester.pumpAndSettle();
    expect(find.text('Тестовый мерч'), findsOneWidget);
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Выйти без сохранения'));
    await tester.pumpAndSettle();
    expect(find.text('Мерч музыкальной группы'), findsOneWidget);
  });
}
