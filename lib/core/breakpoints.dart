import 'package:flutter/material.dart';

/// Breakpoints from practice brief: 360 / 768 / 1280 / 1920.
abstract final class Breakpoints {
  static const compact = 600.0;
  static const medium = 768.0;
  static const expanded = 1280.0;
  static const contentMax = 1400.0;

  static bool useBottomNav(double width) => width < compact;
  static bool useSideNav(double width) => width >= compact;
  static bool useExpandedRail(double width) => width >= expanded;
  static bool useTable(double width) => width >= expanded;
  static bool useTwoColumnCards(double width) =>
      width >= medium && width < expanded;
}

class AppContentWidth extends StatelessWidget {
  const AppContentWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Breakpoints.contentMax),
        child: child,
      ),
    );
  }
}
