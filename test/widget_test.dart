import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:music_band_catalog/core/api_exceptions.dart';
import 'package:music_band_catalog/main.dart';
import 'package:music_band_catalog/models/app_user.dart';
import 'package:music_band_catalog/models/catalog_record.dart';
import 'package:music_band_catalog/repositories/catalog_store.dart';
import 'package:music_band_catalog/screens/catalog_screen.dart';

import 'support/fake_catalog_repository.dart';

MusicBandApp testApp({CatalogStore? store}) =>
    MusicBandApp(store: store ?? CatalogStore(FakeCatalogRepository()));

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
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    expect(find.text('Мерч музыкальной группы'), findsOneWidget);
    expect(find.text('Поиск по товару или артикулу'), findsOneWidget);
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

  testWidgets('список показывает индикатор загрузки', (tester) async {
    final repo = FakeCatalogRepository(
      delay: const Duration(milliseconds: 400),
    );
    final store = CatalogStore(repo);
    await tester.pumpWidget(testApp(store: store));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('список показывает сообщение при пустом результате', (
    tester,
  ) async {
    final repo = FakeCatalogRepository(
      rows: {for (final kind in CatalogKind.values) kind: <CatalogRecord>[]},
    );
    await tester.pumpWidget(testApp(store: CatalogStore(repo)));
    await tester.pumpAndSettle();
    expect(find.text('По заданным условиям записи не найдены'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('список показывает ошибку и кнопку повтора', (tester) async {
    final repo = FakeCatalogRepository(
      failWith: const NetworkException('Нет соединения с сервером'),
    );
    await tester.pumpWidget(testApp(store: CatalogStore(repo)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Нет соединения'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
    repo.failWith = null;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('Футболка Meliora'), findsOneWidget);
  });

  testWidgets('кнопка Добавить скрыта при недостаточной роли', (tester) async {
    const fan = Permissions(
      AppUser(
        id: 1,
        login: 'fan',
        name: 'Fan',
        email: 'fan@band.desk',
        role: UserRole.fan,
      ),
    );
    final store = CatalogStore(FakeCatalogRepository());
    await tester.pumpWidget(
      MaterialApp(
        home: CatalogScreen(
          store: store,
          kind: CatalogKind.merch,
          uri: Uri.parse('/merch'),
          permissions: fan,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Добавить'), findsNothing);
    expect(find.text('Мерч музыкальной группы'), findsOneWidget);
  });
}
