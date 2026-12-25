import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';

Future<String?> pickBackgroundImage() async {
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'Images',
        extensions: ['png', 'jpg', 'jpeg', 'webp'],
        mimeTypes: ['image/png', 'image/jpeg', 'image/webp'],
        uniformTypeIdentifiers: [
          'public.png',
          'public.jpeg',
          'org.webmproject.webp',
        ],
      ),
    ],
  );
  if (file == null) return null;
  if (await file.length() > 25 * 1024 * 1024) {
    throw const FormatException('Choose an image under 25 MB.');
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(
    await file.readAsBytes(),
  );
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (width, height) {
      final scale = min(1.0, 2048 / max(width, height));
      return ui.TargetImageSize(
        width: max(1, (width * scale).round()),
        height: max(1, (height * scale).round()),
      );
    },
  );
  try {
    final frame = await codec.getNextFrame();
    try {
      final bytes = await frame.image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (bytes == null) {
        throw const FormatException('Could not convert the image.');
      }
      final directory = Directory(
        '${(await getApplicationSupportDirectory()).path}/page_backgrounds',
      );
      await directory.create(recursive: true);
      final copy = File(
        '${directory.path}/${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await copy.writeAsBytes(bytes.buffer.asUint8List());
      return copy.path;
    } finally {
      frame.image.dispose();
    }
  } finally {
    codec.dispose();
  }
}
