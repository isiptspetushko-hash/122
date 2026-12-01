import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/catalog_record.dart';

class CatalogScaffold extends StatelessWidget {
  const CatalogScaffold({
    super.key,
    required this.index,
    required this.title,
    required this.child,
  });
  final int index;
  final String title;
  final Widget child;

  static const _icons = [
    Icons.storefront_outlined,
    Icons.groups_outlined,
    Icons.album_outlined,
    Icons.library_music_outlined,
    Icons.event_outlined,
  ];

  void _go(BuildContext context, int i) =>
      context.go(CatalogKind.values[i].route);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 760;
      final content = Column(
        children: [
          Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                const CircleAvatar(child: Icon(Icons.graphic_eq_rounded)),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (wide)
                  const Text(
                    'BAND DESK',
                    style: TextStyle(
                      letterSpacing: 2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      );
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              if (wide)
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: (i) => _go(context, i),
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final kind in CatalogKind.values)
                      NavigationRailDestination(
                        icon: Icon(_icons[kind.index]),
                        label: Text(kind.label),
                      ),
                  ],
                ),
              Expanded(child: content),
            ],
          ),
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: index,
                onDestinationSelected: (i) => _go(context, i),
                labelBehavior:
                    NavigationDestinationLabelBehavior.onlyShowSelected,
                destinations: [
                  for (final kind in CatalogKind.values)
                    NavigationDestination(
                      icon: Icon(_icons[kind.index]),
                      label: kind.label,
                    ),
                ],
              ),
      );
    },
  );
}
