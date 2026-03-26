import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

class PickedDiaryImage {
  const PickedDiaryImage({
    required this.bytes,
    required this.mimeType,
    required this.name,
  });

  final Uint8List bytes;
  final String mimeType;
  final String name;
}

Future<PickedDiaryImage?> pickDiaryImage() async {
  const typeGroup = XTypeGroup(
    label: 'images',
    extensions: ['jpg', 'jpeg', 'png', 'webp'],
    mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
  );

  final file = await openFile(acceptedTypeGroups: [typeGroup]);
  if (file == null) return null;

  final bytes = await file.readAsBytes();
  final mimeType =
      file.mimeType ??
      (file.name.toLowerCase().endsWith('.png')
          ? 'image/png'
          : file.name.toLowerCase().endsWith('.webp')
          ? 'image/webp'
          : 'image/jpeg');

  return PickedDiaryImage(bytes: bytes, mimeType: mimeType, name: file.name);
}
