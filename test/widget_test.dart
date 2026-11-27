import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_band_catalog/main.dart';

void main() {
  testWidgets('открывается каталог мерча', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    await tester.pumpWidget(const MusicBandApp());
    await tester.pumpAndSettle();
    expect(find.text('Мерч музыкальной группы'), findsOneWidget);
    expect(find.text('Поиск по товару или артикулу'), findsOneWidget);
    await tester.binding.setSurfaceSize(null);
  });
}
