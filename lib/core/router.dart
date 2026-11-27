import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/band_member_query.dart';
import '../models/merch_query.dart';
import '../repositories/band_member_repository.dart';
import '../repositories/merch_repository.dart';
import '../screens/members_screen.dart';
import '../screens/merch_screen.dart';
import '../state/members_notifier.dart';
import '../state/merch_notifier.dart';

GoRouter createRouter() => GoRouter(
  initialLocation: '/merch',
  routes: [
    GoRoute(path: '/', redirect: (context, state) => '/merch'),
    GoRoute(
      path: '/merch',
      builder: (context, state) => ChangeNotifierProvider(
        key: ValueKey(state.uri.toString()),
        create: (_) => MerchNotifier(
          context.read<MerchRepository>(),
          MerchQuery.fromUri(state.uri),
        )..load(),
        child: const MerchScreen(),
      ),
    ),
    GoRoute(
      path: '/members',
      builder: (context, state) => ChangeNotifierProvider(
        key: ValueKey(state.uri.toString()),
        create: (_) => MembersNotifier(
          context.read<BandMemberRepository>(),
          BandMemberQuery.fromUri(state.uri),
        )..load(),
        child: const MembersScreen(),
      ),
    ),
  ],
  errorBuilder: (_, state) =>
      Scaffold(body: Center(child: Text('Страница не найдена: ${state.uri}'))),
);
