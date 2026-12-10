import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/breakpoints.dart';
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
      final width = constraints.maxWidth;
      final sideNav = Breakpoints.useSideNav(width);
      final expandedRail = Breakpoints.useExpandedRail(width);
      final content = Column(
        children: [
          Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                const CircleAvatar(child: Icon(Icons.graphic_eq_rounded)),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (sideNav)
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
          Expanded(child: AppContentWidth(child: child)),
        ],
      );
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              if (sideNav)
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: (i) => _go(context, i),
                  extended: expandedRail,
                  labelType: expandedRail
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  destinations: [
                    for (final kind in CatalogKind.values)
                      NavigationRailDestination(
                        icon: Tooltip(
                          message: kind.label,
                          child: Icon(_icons[kind.index]),
                        ),
                        label: Text(kind.label),
                      ),
                  ],
                ),
              Expanded(child: content),
            ],
          ),
        ),
        bottomNavigationBar: sideNav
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
                      tooltip: kind.label,
                    ),
                ],
              ),
      );
    },
  );
}
