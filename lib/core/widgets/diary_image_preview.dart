import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class DiaryImagePreview extends StatelessWidget {
  const DiaryImagePreview({
    super.key,
    this.imageUrl,
    this.imageBytes,
    this.height = 180,
  });

  final String? imageUrl;
  final Uint8List? imageBytes;
  final double height;

  @override
  Widget build(BuildContext context) {
    final provider = _resolveProvider();
    if (provider == null) {
      return const SizedBox.shrink();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Image(
        image: provider,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _FallbackBox(height: height),
      ),
    );
  }

  ImageProvider<Object>? _resolveProvider() {
    if (imageBytes != null && imageBytes!.isNotEmpty) {
      return MemoryImage(imageBytes!);
    }

    final value = imageUrl?.trim();
    if (value == null || value.isEmpty) return null;

    if (value.startsWith('data:image')) {
      final uriData = UriData.parse(value);
      return MemoryImage(uriData.contentAsBytes());
    }

    return NetworkImage(value);
  }
}

class _FallbackBox extends StatelessWidget {
  const _FallbackBox({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      color: const Color(0xFFFFE6EC),
      alignment: Alignment.center,
      child: const Icon(Icons.image_not_supported_outlined),
    );
  }
}
