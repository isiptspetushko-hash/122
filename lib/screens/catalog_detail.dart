import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/catalog_record.dart';
import '../repositories/catalog_store.dart';
import 'catalog_screen.dart';

class CatalogDetail extends StatefulWidget {
  const CatalogDetail({
    super.key,
    required this.store,
    required this.kind,
    required this.id,
    required this.uri,
  });
  final CatalogStore store;
  final CatalogKind kind;
  final int id;
  final Uri uri;

  @override
  State<CatalogDetail> createState() => _CatalogDetailState();
}

class _CatalogDetailState extends State<CatalogDetail> {
  CatalogStore get store => widget.store;
  CatalogKind get kind => widget.kind;
  int get id => widget.id;
  Uri get uri => widget.uri;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    try {
      await store.loadReferences();
      await store.ensureRecord(kind, id);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _route(String path) => Uri(
    path: path,
    queryParameters: uri.queryParameters.isEmpty ? null : uri.queryParameters,
  ).toString();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final row = store.find(kind, id);
      final fields = catalogFields[kind]!;
      return Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () => context.go(_route(kind.route))),
          title: Text(kind.singular),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : row == null
            ? const Center(child: Text('Запись не найдена'))
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      Text(
                        row.title(kind),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 12),
                      if (row.isDeleted)
                        const Text('Запись в корзине')
                      else
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FilledButton.icon(
                            onPressed: () =>
                                context.go(_route('${kind.route}/$id/edit')),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Редактировать'),
                          ),
                        ),
                      const SizedBox(height: 16),
                      Card(
                        child: Column(
                          children: [
                            for (final field in fields.where(
                              (field) => !profileKeys.contains(field.key),
                            ))
                              _field(context, field, row),
                          ],
                        ),
                      ),
                      if (kind == CatalogKind.members) ...[
                        const SizedBox(height: 24),
                        Text(
                          'Сценический профиль',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Card(
                          child: Column(
                            children: [
                              for (final field in fields.where(
                                (field) => profileKeys.contains(field.key),
                              ))
                                _field(context, field, row),
                            ],
                          ),
                        ),
                      ],
                      for (final entry in store.related(kind, row).entries) ...[
                        const SizedBox(height: 24),
                        Text(
                          entry.key.label,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        _links(context, entry.key, entry.value),
                      ],
                    ],
                  ),
                ),
              ),
      );
    },
  );

  Widget _field(BuildContext context, FieldSpec field, CatalogRecord row) {
    if (field.target case final target?) {
      final ids = field.type == FieldType.links
          ? row.ids(field.key)
          : [if (row[field.key] case final int id) id];
      final related = ids.map((id) => store.find(target, id)).nonNulls;
      return ListTile(
        title: Text(field.label),
        subtitle: _links(context, target, related),
      );
    }
    return ListTile(
      title: Text(field.label),
      subtitle: Text(recordValue(store, field, row)),
    );
  }

  Widget _links(
    BuildContext context,
    CatalogKind kind,
    Iterable<CatalogRecord> rows,
  ) => rows.isEmpty
      ? const Text('Нет связанных записей')
      : Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final row in rows)
              ActionChip(
                label: Text(
                  '${row.title(kind)}${row.isDeleted ? ' (в корзине)' : ''}',
                ),
                onPressed: () => context.go('${kind.route}/${row.id}'),
              ),
          ],
        );
}
