import 'package:flutter_test/flutter_test.dart';
import 'package:music_band_catalog/models/app_user.dart';
import 'package:music_band_catalog/models/catalog_record.dart';

void main() {
  group('Матрица прав доступа по ролям (Permissions)', () {
    test('Фанат имеет доступ только к личному кабинету билетов', () {
      const p = Permissions(
        AppUser(
          id: 1,
          login: 'fan',
          name: 'Fan',
          email: 'f@g.b',
          role: UserRole.fan,
        ),
      );
      expect(p.canUseFanPortal, isTrue);
      expect(p.canUseManagerWorkspace, isFalse);
      expect(p.canManageUsers, isFalse);
      expect(p.canCreateEntity('concerts'), isFalse);
      expect(p.canCreateEntity('albums'), isFalse);
      expect(p.canHardDelete, isFalse);
    });

    test('Менеджер тура управляет только концертами', () {
      const p = Permissions(
        AppUser(
          id: 2,
          login: 'manager',
          name: 'Mgr',
          email: 'm@g.b',
          role: UserRole.manager,
        ),
      );
      expect(p.canUseManagerWorkspace, isTrue);
      expect(p.canUseFanPortal, isFalse);
      expect(p.canCreateEntity('concerts'), isTrue);
      expect(p.canManageEntity('concerts'), isTrue);
      expect(p.canCreateEntity('albums'), isFalse);
      expect(p.canCreateEntity('merch'), isFalse);
      expect(p.canHardDelete, isFalse);
      expect(p.canRestore, isFalse);
      expect(p.canWriteKind(CatalogKind.concerts), isTrue);
      expect(p.canWriteKind(CatalogKind.albums), isFalse);
    });

    test('Администратор имеет доступ ко всем справочникам', () {
      const p = Permissions(
        AppUser(
          id: 3,
          login: 'admin',
          name: 'Admin',
          email: 'a@g.b',
          role: UserRole.admin,
        ),
      );
      expect(p.canManageUsers, isTrue);
      expect(p.canViewStats, isTrue);
      expect(p.canCreateEntity('albums'), isTrue);
      expect(p.canCreateEntity('merch'), isTrue);
      expect(p.canHardDelete, isTrue);
      expect(p.canRestore, isTrue);
    });

    test('Проверка защиты маршрутов isRouteAllowed', () {
      const fan = Permissions(
        AppUser(
          id: 1,
          login: 'fan',
          name: 'Fan',
          email: 'f@g.b',
          role: UserRole.fan,
        ),
      );
      const manager = Permissions(
        AppUser(
          id: 2,
          login: 'manager',
          name: 'Mgr',
          email: 'm@g.b',
          role: UserRole.manager,
        ),
      );

      expect(isRouteAllowed('/my-tickets', fan), isTrue);
      expect(isRouteAllowed('/manager', fan), isFalse);
      expect(isRouteAllowed('/albums/new', fan), isFalse);
      expect(isRouteAllowed('/concerts/new', manager), isTrue);
      expect(isRouteAllowed('/albums/new', manager), isFalse);
      expect(isRouteAllowed('/admin/users', manager), isFalse);
    });

    test('Безопасный возврат safeReturnLocation отклоняет внешние ссылки', () {
      expect(safeReturnLocation('/albums'), '/albums');
      expect(safeReturnLocation('https://evil.example'), '/');
      expect(safeReturnLocation('//evil.example'), '/');
      expect(safeReturnLocation('/login'), '/');
    });

    test('AppUser.fromJson устойчив к неполным данным', () {
      final user = AppUser.fromJson({'id': 7, 'role': 'manager'});
      expect(user.id, 7);
      expect(user.login, '');
      expect(user.role, UserRole.manager);
    });
  });
}
