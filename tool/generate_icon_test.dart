// One-off generator: renders the Tabkha pot logo to PNGs for the app icon.
// Run: flutter test tool/generate_icon_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/widgets/tabkha_logo.dart';

Future<void> _render(String path, {required double logoFraction, required Color? background}) async {
  const size = 1024.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (background != null) canvas.drawRect(const Rect.fromLTWH(0, 0, size, size), Paint()..color = background);
  final logo = size * logoFraction;
  canvas.translate((size - logo) / 2, (size - logo) / 2 + size * 0.02);
  PotPainter().paint(canvas, Size(logo, logo));
  final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  testWidgets('generate app icons', (tester) async {
    await tester.runAsync(() async {
      // Full icon (legacy/iOS): mint background, logo fills ~72%.
      await _render('assets/icon/icon.png', logoFraction: 0.72, background: const Color(0xFFEFFDF3));
      // Adaptive foreground: transparent, logo inside the 66% safe zone.
      await _render('assets/icon/icon_foreground.png', logoFraction: 0.6, background: null);
    });
  });
}
