import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/breakpoints.dart';
import '../models/app_user.dart';
import '../models/catalog_record.dart';
import '../repositories/catalog_store.dart';
import '../state/load_status.dart';
import '../widgets/catalog_scaffold.dart';
import '../widgets/catalog_widgets.dart';

const listFields = {
  CatalogKind.merch: ['name', 'sku', 'category', 'stock', 'price'],
  CatalogKind.members: ['lastName', 'firstName', 'role', 'yearsInBand', 'fee'],
  CatalogKind.albums: ['title', 'catalogCode', 'albumType', 'year', 'label'],
  CatalogKind.tracks: [
    'title',
    'albumId',
    'trackNumber',
    'durationSeconds',
    'genre',
  ],
  CatalogKind.concerts: ['city', 'venue', 'date', 'ticketCode', 'status'],
};

String recordValue(CatalogStore store, FieldSpec field, CatalogRecord row) {
  final value = row[field.key];
  if (value == null || value == '') return '—';
  if (field.type == FieldType.link) {
    return store.find(field.target!, value as int)?.title(field.target!) ??
        'Недоступно';
  }
  return field.choices[value] ?? value.toString();
}

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    required this.store,
    required this.kind,
    required this.uri,
    this.permissions = const Permissions(
      AppUser(
        id: 0,
        login: 'admin',
        name: 'Admin',
        email: 'admin@band.desk',
        role: UserRole.admin,
      ),
    ),
  });
  final CatalogStore store;
  final CatalogKind kind;
  final Uri uri;
  final Permissions permissions;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _selected = <int>{};
  bool _busy = false;
  Timer? _searchTimer;
  CatalogStore get store => widget.store;
  CatalogKind get kind => widget.kind;
  Map<String, String> get q => widget.uri.queryParameters;
  List<FieldSpec> get fields => catalogFields[kind]!;
  Permissions get _perm => widget.permissions;
  bool get _canWrite => _perm.canWriteKind(kind);
  bool get _canSoftDelete => _perm.canSoftDeleteKind(kind);
  bool get _canHardDelete => _perm.canHardDelete;
  bool get _canRestore => _perm.canRestore;

  @override
  void initState() {
    super.initState();
    _scheduleLoad();
  }

  @override
  void didUpdateWidget(covariant CatalogScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind || oldWidget.uri != widget.uri) {
      _scheduleLoad();
    }
  }

  void _scheduleLoad({bool force = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load(force: force);
    });
  }

  void _load({bool force = false}) {
    unawaited(store.loadReferences().catchError((_) {}));
    unawaited(store.load(kind, q, force: force));
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    super.dispose();
  }

  String _route(String suffix) => Uri(
    path: '${kind.route}$suffix',
    queryParameters: q.isEmpty ? null : q,
  ).toString();

  void _update(Map<String, String?> changes) {
    final params = {...q, if (!changes.containsKey('page')) 'page': '1'};
    for (final entry in changes.entries) {
      if (entry.value == null || entry.value!.isEmpty) {
        params.remove(entry.key);
      } else {
        params[entry.key] = entry.value!;
      }
    }
    context.go(Uri(path: kind.route, queryParameters: params).toString());
  }

  Future<void> _act(Set<int> ids, String action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (action == 'restore') {
        await store.restore(kind, ids.single);
      } else {
        final hard = action == 'hard';
        final ok = await confirmAction(
          context,
          hard ? 'Удалить навсегда?' : 'Переместить в корзину?',
          hard
              ? 'Запись нельзя будет восстановить.'
              : 'Записи можно будет восстановить.',
        );
        if (!ok || !mounted) return;
        await store.remove(kind, ids, permanently: hard);
      }
      if (!mounted) return;
      setState(() => _selected.removeAll(ids));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Изменения сохранены')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is CatalogException
                  ? error.message
                  : 'Не удалось сохранить изменения',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final deleted = q['deleted'] == 'true';
      final visibleFields = listFields[kind]!
          .map((key) => fields.firstWhere((field) => field.key == key))
          .toList();
      final sort = (q['sort'] ?? '${kind.titleKey},asc').split(',');
      final sortField =
          visibleFields.where((field) => field.key == sort.first).firstOrNull ??
          visibleFields.first;
      final ascending = sort.last != 'desc';
      final choiceFields = fields.where(
        (field) =>
            field.type == FieldType.choice || field.type == FieldType.link,
      );
      final ranges = switch (kind) {
        CatalogKind.merch => {'stock': 'stock', 'price': 'price'},
        CatalogKind.members => {'yearsInBand': 'years'},
        CatalogKind.albums => {'year': 'year'},
        CatalogKind.tracks => {'durationSeconds': 'duration'},
        CatalogKind.concerts => {'ticketPrice': 'price'},
      };
      final result = store.page(kind);
      final rows = result.items;
      final size = result.size;
      final pages = result.totalPages;
      final page = result.page;
      final selected = rows
          .where((row) => !row.isDeleted && _selected.contains(row.id))
          .map((row) => row.id)
          .toSet();
      return CatalogScaffold(
        index: kind.index,
        title: kind.heading,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Card(
            child: Column(
              children: [
                if (store.recovered)
                  const ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text(
                      'Сохранённый формат не удалось прочитать. Загружены демонстрационные записи.',
                    ),
                  ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .32,
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(14),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (_canWrite)
                          FilledButton.icon(
                            onPressed: () => context.go(_route('/new')),
                            icon: const Icon(Icons.add),
                            label: const Text('Добавить'),
                          ),
                        IconButton(
                          tooltip: 'Обновить с сервера',
                          onPressed: () => _load(force: true),
                          icon: const Icon(Icons.refresh),
                        ),
                        SizedBox(
                          width: 235,
                          child: TextFormField(
                            initialValue: q['search'],
                            decoration: InputDecoration(
                              labelText: kind == CatalogKind.merch
                                  ? 'Поиск по товару или артикулу'
                                  : 'Поиск',
                              prefixIcon: const Icon(Icons.search),
                              isDense: true,
                            ),
                            textInputAction: TextInputAction.search,
                            onChanged: (value) {
                              _searchTimer?.cancel();
                              _searchTimer = Timer(
                                const Duration(milliseconds: 350),
                                () {
                                  if (mounted) {
                                    _update({'search': value.trim()});
                                  }
                                },
                              );
                            },
                            onFieldSubmitted: (value) =>
                                _update({'search': value.trim()}),
                          ),
                        ),
                        for (final field in choiceFields) _filter(field),
                        for (final entry in ranges.entries)
                          for (final end in ['From', 'To'])
                            NumberFilter(
                              label:
                                  '${fields.firstWhere((field) => field.key == entry.key).label} ${end == 'From' ? 'от' : 'до'}',
                              value: int.tryParse(
                                q['${entry.value}$end'] ?? '',
                              ),
                              onSubmitted: (value) => _update({
                                '${entry.value}$end': value?.toString(),
                              }),
                            ),
                        FilterChip(
                          label: const Text('Показать удалённые'),
                          selected: deleted,
                          onSelected: (active) =>
                              _update({'deleted': active ? 'true' : null}),
                        ),
                        if (MediaQuery.sizeOf(context).width <
                            Breakpoints.expanded)
                          PopupMenuButton<String>(
                            tooltip: 'Сортировка',
                            icon: const Icon(Icons.sort),
                            onSelected: (value) => _update({'sort': value}),
                            itemBuilder: (_) => [
                              for (final field in visibleFields)
                                for (final dir in ['asc', 'desc'])
                                  PopupMenuItem(
                                    value: '${field.key},$dir',
                                    child: Text(
                                      '${field.label} ${dir == 'asc' ? '↑' : '↓'}',
                                    ),
                                  ),
                            ],
                          ),
                        TextButton(
                          onPressed: () => context.go(kind.route),
                          child: const Text('Сбросить'),
                        ),
                        if (selected.isNotEmpty && _canSoftDelete)
                          FilledButton.tonal(
                            onPressed: _busy
                                ? null
                                : () => _act(selected, 'soft'),
                            child: Text('Удалить (${selected.length})'),
                          ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: store.status(kind) == LoadStatus.loading
                      ? const Center(child: CircularProgressIndicator())
                      : store.status(kind) == LoadStatus.error
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.cloud_off_outlined, size: 48),
                              const SizedBox(height: 12),
                              Text(
                                store.error(kind) ??
                                    'Не удалось загрузить данные',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: () => _load(force: true),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Повторить'),
                              ),
                            ],
                          ),
                        )
                      : rows.isEmpty
                      ? const Center(
                          child: Text('По заданным условиям записи не найдены'),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            if (!Breakpoints.useTable(constraints.maxWidth)) {
                              final twoColumns = Breakpoints.useTwoColumnCards(
                                constraints.maxWidth,
                              );
                              if (twoColumns) {
                                return GridView.builder(
                                  padding: const EdgeInsets.all(8),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        mainAxisExtent: 104,
                                        crossAxisSpacing: 8,
                                        mainAxisSpacing: 8,
                                      ),
                                  itemCount: rows.length,
                                  itemBuilder: (context, index) =>
                                      _card(rows[index], visibleFields),
                                );
                              }
                              return ListView(
                                padding: const EdgeInsets.all(8),
                                children: [
                                  for (final row in rows)
                                    _card(row, visibleFields),
                                ],
                              );
                            }
                            return Scrollbar(
                              thumbVisibility: true,
                              child: SingleChildScrollView(
                                scrollDirection: Axis.vertical,
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minWidth: constraints.maxWidth,
                                    ),
                                    child: DataTable(
                                      columnSpacing: 16,
                                      showCheckboxColumn: false,
                                      sortColumnIndex:
                                          visibleFields.indexOf(sortField) + 1,
                                      sortAscending: ascending,
                                      columns: [
                                        const DataColumn(label: Text('')),
                                        for (final field in visibleFields)
                                          DataColumn(
                                            label: Text(field.label),
                                            onSort: (_, asc) => _update({
                                              'sort':
                                                  '${field.key},${asc ? 'asc' : 'desc'}',
                                            }),
                                          ),
                                        const DataColumn(
                                          label: Text('Действия'),
                                        ),
                                      ],
                                      rows: [
                                        for (final row in rows)
                                          DataRow(
                                            cells: [
                                              DataCell(
                                                row.isDeleted
                                                    ? const Icon(
                                                        Icons.delete_outline,
                                                      )
                                                    : Checkbox(
                                                        value: _selected
                                                            .contains(row.id),
                                                        onChanged: (value) =>
                                                            _select(
                                                              row.id,
                                                              value,
                                                            ),
                                                      ),
                                              ),
                                              for (final field in visibleFields)
                                                DataCell(
                                                  ConstrainedBox(
                                                    constraints:
                                                        const BoxConstraints(
                                                          maxWidth: 180,
                                                        ),
                                                    child: Text(
                                                      recordValue(
                                                        store,
                                                        field,
                                                        row,
                                                      ),
                                                      style: _style(row),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  onTap: () => context.go(
                                                    _route('/${row.id}'),
                                                  ),
                                                ),
                                              DataCell(_actions(row)),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                Pager(
                  page: page,
                  totalPages: pages,
                  total: result.total,
                  size: size,
                  onPage: (value) => _update({'page': '$value'}),
                  onSize: (value) => _update({'size': '$value'}),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _card(CatalogRecord row, List<FieldSpec> visibleFields) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: row.isDeleted
            ? const Icon(Icons.delete_outline)
            : Checkbox(
                value: _selected.contains(row.id),
                onChanged: (value) => _select(row.id, value),
              ),
        title: Text(
          row.title(kind),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _style(row),
        ),
        subtitle: Text(
          visibleFields
              .skip(1)
              .map((field) => recordValue(store, field, row))
              .join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: () => context.go(_route('/${row.id}')),
        trailing: _actions(row),
      ),
    );
  }

  TextStyle? _style(CatalogRecord row) => row.isDeleted
      ? const TextStyle(decoration: TextDecoration.lineThrough)
      : null;

  void _select(int id, bool? selected) => setState(() {
    selected == true ? _selected.add(id) : _selected.remove(id);
  });

  Widget _filter(FieldSpec field) {
    final options = field.target == null
        ? store.choices(kind, field)
        : {
            for (final row in store.all(
              field.target!,
              includeDeleted: q['deleted'] == 'true',
            ))
              '${row.id}': row.title(field.target!),
          };
    final active = q[field.key];
    return SizedBox(
      width: 174,
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: options.containsKey(active) ? active : null,
        decoration: InputDecoration(labelText: field.label, isDense: true),
        items: [
          const DropdownMenuItem(value: '', child: Text('Все')),
          for (final entry in options.entries)
            DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        ],
        onChanged: (value) => _update({field.key: value}),
      ),
    );
  }

  Widget _actions(CatalogRecord row) => PopupMenuButton<String>(
    enabled: !_busy,
    tooltip: 'Действия',
    onSelected: (action) {
      switch (action) {
        case 'open':
          context.go(_route('/${row.id}'));
        case 'edit':
          context.go(_route('/${row.id}/edit'));
        default:
          _act({row.id}, action);
      }
    },
    itemBuilder: (_) => [
      const PopupMenuItem(value: 'open', child: Text('Открыть карточку')),
      if (!row.isDeleted) ...[
        if (_canWrite)
          const PopupMenuItem(value: 'edit', child: Text('Редактировать')),
        if (_canSoftDelete)
          const PopupMenuItem(value: 'soft', child: Text('В корзину')),
      ] else if (_canRestore)
        const PopupMenuItem(value: 'restore', child: Text('Восстановить')),
      if (_canHardDelete)
        const PopupMenuItem(value: 'hard', child: Text('Удалить навсегда')),
    ],
  );
}
