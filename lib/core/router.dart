import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/catalog_record.dart';
import '../repositories/catalog_store.dart';
import '../screens/catalog_detail.dart';
import '../screens/catalog_form.dart';
import '../screens/catalog_screen.dart';

GoRouter createRouter(CatalogStore store) {
  final guard = FormExitGuard();

  GoRoute formRoute(CatalogKind kind, {required bool editing}) => GoRoute(
    path: editing ? ':id/edit' : 'new',
    onExit: (_, state) => guard.mayLeave(state.uri.path),
    builder: (_, state) => CatalogForm(
      key: ValueKey(state.uri.path),
      store: store,
      kind: kind,
      guard: guard,
      path: state.uri.path,
      returnTo: Uri(
        path: kind.route,
        queryParameters: state.uri.queryParameters.isEmpty
            ? null
            : state.uri.queryParameters,
      ).toString(),
      id: editing ? int.tryParse(state.pathParameters['id'] ?? '') ?? 0 : null,
    ),
  );

  return GoRouter(
    initialLocation: '/merch',
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/merch'),
      for (final kind in CatalogKind.values)
        GoRoute(
          path: kind.route,
          builder: (_, state) => CatalogScreen(
            key: ValueKey((kind, state.uri.query)),
            store: store,
            kind: kind,
            uri: state.uri,
          ),
          routes: [
            formRoute(kind, editing: false),
            formRoute(kind, editing: true),
            GoRoute(
              path: ':id',
              builder: (_, state) => CatalogDetail(
                store: store,
                kind: kind,
                id: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
                uri: state.uri,
              ),
            ),
          ],
        ),
    ],
    errorBuilder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Страница не найдена')),
      body: Center(
        child: TextButton(
          onPressed: () => context.go('/merch'),
          child: const Text('Открыть каталог'),
        ),
      ),
    ),
  );
}
