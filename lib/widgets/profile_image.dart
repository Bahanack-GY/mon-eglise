import 'dart:convert';
import 'package:flutter/material.dart';

/// A widget that displays a profile image from either a base64 data URL or network URL
class ProfileImage extends StatelessWidget {
  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;

  const ProfileImage({
    super.key,
    this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
  });

  /// Checks if the URL is a base64 data URL
  bool _isBase64DataUrl(String url) {
    return url.startsWith('data:image/');
  }

  /// Extracts base64 string from data URL
  String? _extractBase64(String dataUrl) {
    try {
      final commaIndex = dataUrl.indexOf(',');
      if (commaIndex == -1) return null;
      final base64String = dataUrl.substring(commaIndex + 1);
      // Remove any whitespace
      return base64String.trim();
    } catch (e) {
      debugPrint('Error extracting base64: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return placeholder ?? _buildDefaultPlaceholder();
    }

    // Check if it's a base64 data URL
    if (_isBase64DataUrl(imageUrl!)) {
      final base64String = _extractBase64(imageUrl!);
      if (base64String == null) {
        return errorWidget ?? _buildDefaultPlaceholder();
      }

      try {
        // Handle both standard and URL-safe base64
        final imageBytes = base64Decode(
          base64String
              .replaceAll(' ', '')
              .replaceAll('\n', '')
              .replaceAll('\r', ''),
        );
        return Image.memory(
          imageBytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (context, error, stackTrace) {
            debugPrint('Error displaying base64 image: $error');
            return errorWidget ?? _buildDefaultPlaceholder();
          },
        );
      } catch (e) {
        debugPrint('Error decoding base64 image: $e');
        return errorWidget ?? _buildDefaultPlaceholder();
      }
    }

    // It's a network URL
    return Image.network(
      imageUrl!,
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return placeholder ??
            Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                    : null,
              ),
            );
      },
      errorBuilder: (context, error, stackTrace) {
        return errorWidget ?? _buildDefaultPlaceholder();
      },
    );
  }

  Widget _buildDefaultPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[300],
      child: Icon(
        Icons.person,
        size: (width != null && height != null)
            ? (width! < height! ? width! * 0.6 : height! * 0.6)
            : 40,
        color: Colors.grey[600],
      ),
    );
  }
}
