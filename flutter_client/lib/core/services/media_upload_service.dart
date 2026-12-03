import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'supabase_service.dart';

class PickedMediaFile {
  final Uint8List bytes;
  final String contentType;
  final String fileName;

  const PickedMediaFile({
    required this.bytes,
    required this.contentType,
    required this.fileName,
  });

  double get sizeInKb => bytes.lengthInBytes / 1024.0;
}

class MediaUploadException implements Exception {
  final String message;
  const MediaUploadException(this.message);

  @override
  String toString() => message;
}

class MediaUploadService {
  static final ImagePicker _picker = ImagePicker();

  /// Pick & compress image on-device (max 1024x1024, quality 80%)
  /// Works natively on Android Camera/Gallery and iOS Safari PWA.
  static Future<PickedMediaFile?> pickCompressedImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    final XFile? file = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );

    if (file == null) return null;

    final bytes = await file.readAsBytes();
    final lowerName = file.name.toLowerCase();
    final mime = file.mimeType?.toLowerCase();

    String contentType = 'image/jpeg';
    if (mime == 'image/webp' || lowerName.endsWith('.webp')) {
      contentType = 'image/webp';
    } else if (mime == 'image/png' || lowerName.endsWith('.png')) {
      contentType = 'image/png';
    }

    return PickedMediaFile(
      bytes: bytes,
      contentType: contentType,
      fileName: file.name,
    );
  }

  /// Requests a short-lived S3 Presigned PUT URL from Supabase Edge Function (`r2-media-signer`)
  /// and uploads compressed bytes directly to Cloudflare R2. Returns the public CDN URL.
  static Future<String> uploadProductImage({
    required String productId,
    required PickedMediaFile media,
    String? oldImageUrl,
  }) async {
    final sb = SupabaseService.instance;
    if (!sb.isInitialized || !sb.isAuthenticated) {
      throw const MediaUploadException(
        'Cloud upload requires an authenticated Supabase session & configured R2 secrets. '
        'You can still paste an image URL below or configure R2 keys in Supabase Edge Functions.',
      );
    }

    final signRes = await sb.client.functions.invoke(
      'r2-media-signer',
      body: {
        'action': 'presign_put',
        'productId': productId,
        'fileName': media.fileName,
        'contentType': media.contentType,
        if (oldImageUrl != null && oldImageUrl.isNotEmpty) 'oldPublicUrl': oldImageUrl,
      },
    );

    if (signRes.status == 503) {
      final errMsg = (signRes.data is Map && signRes.data['message'] != null)
          ? signRes.data['message'].toString()
          : 'Cloudflare R2 credentials are not set yet in Supabase Edge Function Secrets.';
      throw MediaUploadException(errMsg);
    }

    if (signRes.status != 200 || signRes.data == null) {
      final errMsg = (signRes.data is Map && signRes.data['error'] != null)
          ? signRes.data['error'].toString()
          : 'Failed to get presigned upload URL (status ${signRes.status}).';
      throw MediaUploadException(errMsg);
    }

    final data = signRes.data as Map<String, dynamic>;
    final uploadUrl = data['uploadUrl'] as String?;
    final publicUrl = data['publicUrl'] as String?;

    if (uploadUrl == null || publicUrl == null) {
      throw const MediaUploadException('Invalid presigner response from server.');
    }

    final putRes = await http.put(
      Uri.parse(uploadUrl),
      headers: {
        'Content-Type': media.contentType,
      },
      body: media.bytes,
    );

    if (putRes.statusCode < 200 || putRes.statusCode >= 300) {
      throw MediaUploadException(
        'R2 upload failed with HTTP ${putRes.statusCode}. Check R2 CORS policy for PUT requests.',
      );
    }

    return publicUrl;
  }

  /// Best-effort cleanup of R2 media when Super Admin deletes a product
  static Future<void> deleteProductMedia(String? imageUrl) async {
    if (imageUrl == null || imageUrl.isEmpty) return;
    final sb = SupabaseService.instance;
    if (!sb.isInitialized || !sb.isAuthenticated) return;

    try {
      await sb.client.functions.invoke(
        'r2-media-signer',
        body: {
          'action': 'delete_object',
          'oldPublicUrl': imageUrl,
        },
      );
    } catch (e) {
      debugPrint('R2 media delete note: $e');
    }
  }
}
