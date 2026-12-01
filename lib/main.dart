import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/router.dart';
import 'repositories/catalog_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  final prefs = await SharedPreferences.getInstance();
  runApp(MusicBandApp(preferences: prefs));
}

class MusicBandApp extends StatefulWidget {
  const MusicBandApp({super.key, this.preferences});
  final SharedPreferences? preferences;

  @override
  State<MusicBandApp> createState() => _MusicBandAppState();
}

class _MusicBandAppState extends State<MusicBandApp> {
  late final store = CatalogStore(widget.preferences);
  late final router = createRouter(store);

  @override
  void dispose() {
    router.dispose();
    store.dispose();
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
