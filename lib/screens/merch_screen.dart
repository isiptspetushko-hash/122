import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/merch_item.dart';
import '../models/merch_query.dart';
import '../state/load_status.dart';
import '../state/merch_notifier.dart';
import '../widgets/catalog_scaffold.dart';
import '../widgets/catalog_widgets.dart';

class MerchScreen extends StatelessWidget {
  const MerchScreen({super.key});
  static const categories = ['Одежда', 'Винил', 'CD', 'Постеры', 'Аксессуары'];

  void _navigate(BuildContext context, MerchQuery q) => context.go(
    Uri(path: '/merch', queryParameters: q.toQueryParameters()).toString(),
  );
  void _sort(BuildContext context, MerchQuery q, String field) => _navigate(
    context,
    q.copyWith(
      sortField: field,
      sortAscending: q.sortField == field ? !q.sortAscending : true,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MerchNotifier>();
    final q = vm.query;
    return CatalogScaffold(
      index: 0,
      title: 'Мерч музыкальной группы',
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
                          labelText: 'Поиск по товару или артикулу',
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
                        initialValue: q.category,
                        decoration: const InputDecoration(
                          labelText: 'Категория',
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('Все категории'),
                          ),
                          ...categories.map(
                            (x) => DropdownMenuItem(value: x, child: Text(x)),
                          ),
                        ],
                        onChanged: (v) =>
                            _navigate(context, q.copyWith(category: v)),
                      ),
                    ),
                    NumberFilter(
                      label: 'Остаток от',
                      value: q.stockFrom,
                      onSubmitted: (v) =>
                          _navigate(context, q.copyWith(stockFrom: v)),
                    ),
                    NumberFilter(
                      label: 'Остаток до',
                      value: q.stockTo,
                      onSubmitted: (v) =>
                          _navigate(context, q.copyWith(stockTo: v)),
                    ),
                    NumberFilter(
                      label: 'Цена от',
                      value: q.priceFrom,
                      onSubmitted: (v) =>
                          _navigate(context, q.copyWith(priceFrom: v)),
                    ),
                    NumberFilter(
                      label: 'Цена до',
                      value: q.priceTo,
                      onSubmitted: (v) =>
                          _navigate(context, q.copyWith(priceTo: v)),
                    ),
                    FilterChip(
                      label: const Text('Показать удалённые'),
                      selected: q.includeDeleted,
                      onSelected: (v) =>
                          _navigate(context, q.copyWith(includeDeleted: v)),
                    ),
                    TextButton.icon(
                      onPressed: () => _navigate(context, const MerchQuery()),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Сбросить'),
                    ),
                    if (vm.selected.isNotEmpty)
                      FilledButton.tonalIcon(
                        onPressed: () async {
                          if (await confirmAction(
                            context,
                            'Удалить выбранные товары?',
                            'Записи можно будет восстановить.',
                          )) {
                            await vm.deleteSelected();
                          }
                        },
                        icon: const Icon(Icons.delete_outline),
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

  Widget _body(BuildContext context, MerchNotifier vm, MerchQuery q) {
    if (vm.status == LoadStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.status == LoadStatus.error) {
      return Center(child: Text('Ошибка: ${vm.error}'));
    }
    if (vm.result.items.isEmpty) {
      return const Center(
        child: Text('По заданным условиям товары не найдены'),
      );
    }
    return LayoutBuilder(
      builder: (context, c) => Column(
        children: [
          Expanded(
            child: c.maxWidth >= 850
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

  Widget _table(BuildContext context, MerchNotifier vm, MerchQuery q) =>
      SingleChildScrollView(
        child: SizedBox(
          width: double.infinity,
          child: DataTable(
            sortColumnIndex: {
              'name': 1,
              'category': 3,
              'stock': 4,
              'price': 5,
            }[q.sortField],
            sortAscending: q.sortAscending,
            columns: [
              const DataColumn(label: Text('')),
              DataColumn(
                label: const Text('Название'),
                onSort: (columnIndex, ascending) => _sort(context, q, 'name'),
              ),
              const DataColumn(label: Text('Артикул')),
              DataColumn(
                label: const Text('Категория'),
                onSort: (columnIndex, ascending) =>
                    _sort(context, q, 'category'),
              ),
              DataColumn(
                label: const Text('Остаток'),
                numeric: true,
                onSort: (columnIndex, ascending) => _sort(context, q, 'stock'),
              ),
              DataColumn(
                label: const Text('Цена'),
                numeric: true,
                onSort: (columnIndex, ascending) => _sort(context, q, 'price'),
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
                          x.name,
                          style: TextStyle(
                            decoration: x.isDeleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      DataCell(Text(x.sku)),
                      DataCell(Text(x.category)),
                      DataCell(Text('${x.stock} шт.')),
                      DataCell(Text('${x.price} ₽')),
                      DataCell(_actions(context, vm, x)),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      );

  Widget _cards(BuildContext context, MerchNotifier vm) => ListView.separated(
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
          title: Text(x.name),
          subtitle: Text(
            '${x.sku} • ${x.category}\n${x.stock} шт. • ${x.price} ₽',
          ),
          isThreeLine: true,
          trailing: _actions(context, vm, x),
        ),
      );
    },
  );

  Widget _actions(BuildContext context, MerchNotifier vm, MerchItem x) =>
      PopupMenuButton<String>(
        onSelected: (v) async {
          switch (v) {
            case 'restore':
              await vm.restore(x.id);
            case 'soft':
              if (await confirmAction(
                context,
                'Удалить товар?',
                'Товар будет скрыт из основного каталога.',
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
