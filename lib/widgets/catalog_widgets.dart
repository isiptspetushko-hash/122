import 'package:flutter/material.dart';

class NumberFilter extends StatelessWidget {
  const NumberFilter({
    super.key,
    required this.label,
    required this.value,
    required this.onSubmitted,
    this.width = 125,
  });
  final String label;
  final int? value;
  final ValueChanged<int?> onSubmitted;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: TextFormField(
      initialValue: value?.toString(),
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label, isDense: true),
      onFieldSubmitted: (v) => onSubmitted(int.tryParse(v)),
    ),
  );
}

class Pager extends StatelessWidget {
  const Pager({
    super.key,
    required this.page,
    required this.totalPages,
    required this.total,
    required this.size,
    required this.onPage,
    required this.onSize,
  });
  final int page;
  final int totalPages;
  final int total;
  final int size;
  final ValueChanged<int> onPage;
  final ValueChanged<int> onSize;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    child: Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Text('Всего: $total'),
        DropdownButton<int>(
          value: size,
          items: const [
            10,
            25,
            50,
          ].map((e) => DropdownMenuItem(value: e, child: Text('$e'))).toList(),
          onChanged: (v) {
            if (v != null) onSize(v);
          },
        ),
        IconButton(
          tooltip: 'Предыдущая страница',
          onPressed: page > 1 ? () => onPage(page - 1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text('$page / $totalPages'),
        IconButton(
          tooltip: 'Следующая страница',
          onPressed: page < totalPages ? () => onPage(page + 1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    ),
  );
}

Future<bool> confirmAction(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        constraints: const BoxConstraints(maxWidth: 420),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Продолжить'),
          ),
        ],
      ),
    ) ??
    false;
