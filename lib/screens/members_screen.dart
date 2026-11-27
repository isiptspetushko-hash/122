import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/band_member.dart';
import '../models/band_member_query.dart';
import '../state/load_status.dart';
import '../state/members_notifier.dart';
import '../widgets/catalog_scaffold.dart';
import '../widgets/catalog_widgets.dart';

class MembersScreen extends StatelessWidget {
  const MembersScreen({super.key});
  static const roles = ['Вокал', 'Гитара', 'Бас', 'Ударные', 'Клавиши'];

  void _navigate(BuildContext context, BandMemberQuery q) => context.go(
    Uri(path: '/members', queryParameters: q.toQueryParameters()).toString(),
  );
  void _sort(BuildContext context, BandMemberQuery q, String field) =>
      _navigate(
        context,
        q.copyWith(
          sortField: field,
          sortAscending: q.sortField == field ? !q.sortAscending : true,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MembersNotifier>();
    final q = vm.query;
    return CatalogScaffold(
      index: 1,
      title: 'Состав музыкальной группы',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Card(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 235,
                      child: TextFormField(
                        initialValue: q.search,
                        decoration: const InputDecoration(
                          labelText: 'Поиск по имени, фамилии или роли',
                          prefixIcon: Icon(Icons.search),
                          isDense: true,
                        ),
                        onFieldSubmitted: (v) =>
                            _navigate(context, q.copyWith(search: v)),
                      ),
                    ),
                    SizedBox(
                      width: 170,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: q.role,
                        decoration: const InputDecoration(
                          labelText: 'Роль',
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('Все роли'),
                          ),
                          ...roles.map(
                            (x) => DropdownMenuItem(value: x, child: Text(x)),
                          ),
                        ],
                        onChanged: (v) =>
                            _navigate(context, q.copyWith(role: v)),
                      ),
                    ),
                    NumberFilter(
                      label: 'Стаж от',
                      value: q.yearsFrom,
                      onSubmitted: (v) =>
                          _navigate(context, q.copyWith(yearsFrom: v)),
                    ),
                    NumberFilter(
                      label: 'Стаж до',
                      value: q.yearsTo,
                      onSubmitted: (v) =>
                          _navigate(context, q.copyWith(yearsTo: v)),
                    ),
                    FilterChip(
                      label: const Text('Показать удалённых'),
                      selected: q.includeDeleted,
                      onSelected: (v) =>
                          _navigate(context, q.copyWith(includeDeleted: v)),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          _navigate(context, const BandMemberQuery()),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Сбросить'),
                    ),
                    if (vm.selected.isNotEmpty)
                      FilledButton.tonalIcon(
                        onPressed: () async {
                          if (await confirmAction(
                            context,
                            'Удалить выбранных участников?',
                            'Записи можно будет восстановить.',
                          )) {
                            await vm.deleteSelected();
                          }
                        },
                        icon: const Icon(Icons.person_remove_outlined),
                        label: Text('Удалить (${vm.selected.length})'),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(child: _body(context, vm, q)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, MembersNotifier vm, BandMemberQuery q) {
    if (vm.status == LoadStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.status == LoadStatus.error) {
      return Center(child: Text('Ошибка: ${vm.error}'));
    }
    if (vm.result.items.isEmpty) {
      return const Center(child: Text('Участники не найдены'));
    }
    return LayoutBuilder(
      builder: (context, c) => Column(
        children: [
          Expanded(
            child: c.maxWidth >= 760
                ? _table(context, vm, q)
                : _cards(context, vm),
          ),
          Pager(
            page: vm.result.page,
            totalPages: vm.result.totalPages,
            total: vm.result.total,
            size: vm.result.size,
            onPage: (p) => _navigate(context, q.copyWith(page: p)),
            onSize: (s) => _navigate(context, q.copyWith(size: s)),
          ),
        ],
      ),
    );
  }

  Widget _table(BuildContext context, MembersNotifier vm, BandMemberQuery q) =>
      SingleChildScrollView(
        child: SizedBox(
          width: double.infinity,
          child: DataTable(
            sortColumnIndex: {
              'lastName': 1,
              'role': 3,
              'yearsInBand': 4,
              'fee': 5,
            }[q.sortField],
            sortAscending: q.sortAscending,
            columns: [
              const DataColumn(label: Text('')),
              DataColumn(
                label: const Text('Фамилия'),
                onSort: (columnIndex, ascending) =>
                    _sort(context, q, 'lastName'),
              ),
              const DataColumn(label: Text('Имя')),
              DataColumn(
                label: const Text('Роль'),
                onSort: (columnIndex, ascending) => _sort(context, q, 'role'),
              ),
              DataColumn(
                label: const Text('Лет в группе'),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _sort(context, q, 'yearsInBand'),
              ),
              DataColumn(
                label: const Text('Гонорар'),
                numeric: true,
                onSort: (columnIndex, ascending) => _sort(context, q, 'fee'),
              ),
              const DataColumn(label: Text('Действия')),
            ],
            rows: vm.result.items
                .map(
                  (x) => DataRow(
                    selected: vm.selected.contains(x.id),
                    cells: [
                      DataCell(
                        Checkbox(
                          value: vm.selected.contains(x.id),
                          onChanged: (v) => vm.toggle(x.id, v ?? false),
                        ),
                      ),
                      DataCell(
                        Text(
                          x.lastName,
                          style: TextStyle(
                            decoration: x.isDeleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      DataCell(Text(x.firstName)),
                      DataCell(Text(x.role)),
                      DataCell(Text('${x.yearsInBand}')),
                      DataCell(Text('${x.fee} ₽')),
                      DataCell(_actions(context, vm, x)),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      );

  Widget _cards(BuildContext context, MembersNotifier vm) => ListView.separated(
    padding: const EdgeInsets.all(12),
    itemCount: vm.result.items.length,
    separatorBuilder: (context, index) => const SizedBox(height: 8),
    itemBuilder: (context, i) {
      final x = vm.result.items[i];
      return Card(
        color: const Color(0xFFF4F7EF),
        child: ListTile(
          leading: Checkbox(
            value: vm.selected.contains(x.id),
            onChanged: (v) => vm.toggle(x.id, v ?? false),
          ),
          title: Text(x.fullName),
          subtitle: Text(
            '${x.role} • ${x.yearsInBand} лет в группе\nГонорар: ${x.fee} ₽',
          ),
          isThreeLine: true,
          trailing: _actions(context, vm, x),
        ),
      );
    },
  );

  Widget _actions(BuildContext context, MembersNotifier vm, BandMember x) =>
      PopupMenuButton<String>(
        onSelected: (v) async {
          switch (v) {
            case 'restore':
              await vm.restore(x.id);
            case 'soft':
              if (await confirmAction(
                context,
                'Удалить участника?',
                'Запись можно будет восстановить.',
              )) {
                await vm.softDelete(x.id);
              }
            case 'hard':
              if (await confirmAction(
                context,
                'Удалить безвозвратно?',
                'Восстановить запись будет невозможно.',
              )) {
                await vm.hardDelete(x.id);
              }
          }
        },
        itemBuilder: (_) => [
          if (x.isDeleted)
            const PopupMenuItem(value: 'restore', child: Text('Восстановить'))
          else
            const PopupMenuItem(
              value: 'soft',
              child: Text('Логически удалить'),
            ),
          const PopupMenuItem(value: 'hard', child: Text('Удалить навсегда')),
        ],
      );
}
