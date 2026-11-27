import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';

import 'core/router.dart';
import 'repositories/band_member_repository.dart';
import 'repositories/merch_repository.dart';

void main() {
  usePathUrlStrategy();
  runApp(const MusicBandApp());
}

class MusicBandApp extends StatefulWidget {
  const MusicBandApp({super.key});

  @override
  State<MusicBandApp> createState() => _MusicBandAppState();
}

class _MusicBandAppState extends State<MusicBandApp> {
  late final InMemoryBandMemberRepository membersRepository;
  late final InMemoryMerchRepository merchRepository;
  late final router = createRouter();

  @override
  void initState() {
    super.initState();
    membersRepository = InMemoryBandMemberRepository();
    merchRepository = InMemoryMerchRepository();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<BandMemberRepository>.value(value: membersRepository),
        Provider<MerchRepository>.value(value: merchRepository),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'Band Desk',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF355E3B)),
          scaffoldBackgroundColor: const Color(0xFFF7F8F3),
          useMaterial3: true,
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
          cardTheme: const CardThemeData(
            elevation: 0,
            color: Colors.white,
            margin: EdgeInsets.zero,
          ),
        ),
        routerConfig: router,
      ),
    );
  }
}
