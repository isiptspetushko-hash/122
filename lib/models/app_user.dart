import 'catalog_record.dart';

enum UserRole {
  fan('fan', 'Фанат', 1),
  manager('manager', 'Менеджер тура', 2),
  admin('admin', 'Администратор', 3);

  const UserRole(this.code, this.label, this.level);
  final String code;
  final String label;
  final int level;

  static UserRole fromCode(String? code) =>
      UserRole.values.where((r) => r.code == code).firstOrNull ?? UserRole.fan;
}

class Permissions {
  const Permissions(this.user);
  final AppUser? user;

  bool get isAuthenticated => user != null;
  UserRole get role => user?.role ?? UserRole.fan;

  bool get canUseFanPortal => isAuthenticated && role == UserRole.fan;
  bool get canUseManagerWorkspace =>
      isAuthenticated && role == UserRole.manager;
  bool get canManageUsers => isAuthenticated && role == UserRole.admin;
  bool get canViewStats => isAuthenticated && role == UserRole.admin;
  bool get canHardDelete => isAuthenticated && role == UserRole.admin;
  bool get canRestore => isAuthenticated && role == UserRole.admin;

  bool canCreateEntity(String collection) {
    if (!isAuthenticated) return false;
    if (role == UserRole.admin) return true;
    if (role == UserRole.manager) return collection == 'concerts';
    return false;
  }

  bool canManageEntity(String collection) => canCreateEntity(collection);

  bool canWriteKind(CatalogKind kind) => canCreateEntity(kind.name);
  bool canSoftDeleteKind(CatalogKind kind) => canCreateEntity(kind.name);
}

class AppUser {
  const AppUser({
    required this.id,
    required this.login,
    required this.name,
    required this.email,
    required this.role,
  });

  final int id;
  final String login;
  final String name;
  final String email;
  final UserRole role;

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: (json['id'] as num?)?.toInt() ?? 0,
    login: json['login'] as String? ?? '',
    name: json['name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    role: UserRole.fromCode(json['role'] as String?),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'login': login,
    'name': name,
    'email': email,
    'role': role.code,
  };
}

/// Route guard helpers used by RBAC tests and auth redirects.
bool isRouteAllowed(String path, Permissions permissions) {
  if (path.startsWith('/my-tickets')) return permissions.canUseFanPortal;
  if (path.startsWith('/manager')) return permissions.canUseManagerWorkspace;
  if (path.startsWith('/admin')) return permissions.canManageUsers;
  if (path.endsWith('/new') || path.contains('/edit')) {
    final segment = path
        .split('/')
        .where((part) => part.isNotEmpty)
        .firstOrNull;
    return segment != null && permissions.canCreateEntity(segment);
  }
  return permissions.isAuthenticated ||
      path == '/' ||
      path.startsWith('/merch');
}

String safeReturnLocation(String? from) {
  if (from == null || from.isEmpty) return '/';
  if (!from.startsWith('/') || from.startsWith('//')) return '/';
  if (from.startsWith('/login') || from.startsWith('/register')) return '/';
  return from;
}
