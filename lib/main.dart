import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'core/api_client.dart';
import 'core/config.dart';
import 'core/router.dart';
import 'repositories/api_catalog_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/catalog_store.dart';
import 'repositories/demo_catalog_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  runApp(const MusicBandApp());
}

CatalogRepository createDefaultRepository() {
  if (useDemoData) return DemoCatalogRepository();
  return ApiCatalogRepository(buildDio());
}

class MusicBandApp extends StatefulWidget {
  const MusicBandApp({super.key, this.store});
  final CatalogStore? store;

  @override
  State<MusicBandApp> createState() => _MusicBandAppState();
}

class _MusicBandAppState extends State<MusicBandApp> {
  late final bool _ownsStore = widget.store == null;
  late final store = widget.store ?? CatalogStore(createDefaultRepository());
  late final router = createRouter(store);

  @override
  void dispose() {
    router.dispose();
    if (_ownsStore) store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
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
    );
  }
}
