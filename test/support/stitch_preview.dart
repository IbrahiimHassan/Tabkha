import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _previewKey = Key('stitch-preview-boundary');

class StitchPreview extends StatelessWidget {
  const StitchPreview({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(key: _previewKey, child: child);
}

Future<void> loadStitchPreviewFonts() async {
  if (Platform.environment['TABKHA_PREVIEW_DIR'] == null) return;
  final fontPath =
      Platform.environment['TABKHA_PREVIEW_FONT'] ??
      'C:/Windows/Fonts/arial.ttf';
  final bytes = await File(fontPath).readAsBytes();
  await (FontLoader(
    'Roboto',
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  await (FontLoader(
    'Ahem',
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

Future<void> captureStitchPreview(WidgetTester tester, String name) async {
  final directory = Platform.environment['TABKHA_PREVIEW_DIR'];
  if (directory == null) return;
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_previewKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory(directory).create(recursive: true);
    await File('$directory/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
