import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/error_mapper.dart';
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
  static const int maxFileSizeBytes = 2 * 1024 * 1024; // 2 MB cap
  static const String _draftPrefix = 'pending_media_draft_';

  /// Pick & compress image on-device (max 1024x1024, quality 80%)
  /// Works on Android Camera/Gallery and iOS Safari PWA.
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
    if (bytes.lengthInBytes > maxFileSizeBytes) {
      throw const MediaUploadException('Photo is too large. Please select an image under 2 MB.');
    }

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

  /// Persists an unsaved/failed photo draft in SharedPreferences (Android native / Web localStorage)
  /// so the user never loses their selected image on upload failure or screen reopen.
  static Future<void> savePendingDraft(String draftKey, PickedMediaFile media) async {
    try {
      if (media.bytes.lengthInBytes > maxFileSizeBytes) return;
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'bytes': base64Encode(media.bytes),
        'contentType': media.contentType,
        'fileName': media.fileName,
      });
      await prefs.setString('$_draftPrefix$draftKey', payload);
    } catch (e) {
      debugPrint('Draft save note: $e');
    }
  }

  static Future<PickedMediaFile?> loadPendingDraft(String draftKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_draftPrefix$draftKey');
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final bytes = base64Decode(decoded['bytes'] as String);
      return PickedMediaFile(
        bytes: bytes,
        contentType: decoded['contentType'] as String? ?? 'image/jpeg',
        fileName: decoded['fileName'] as String? ?? 'draft.jpg',
      );
    } catch (e) {
      debugPrint('Draft load note: $e');
      return null;
    }
  }

  static Future<void> clearPendingDraft(String draftKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_draftPrefix$draftKey');
    } catch (e) {
      debugPrint('Draft clear note: $e');
    }
  }

  /// Step 1 of safe media flow: Presign & Upload ONLY (never deletes old image before DB commit).
  static Future<String> uploadProductImage({
    required String productId,
    required PickedMediaFile media,
  }) async {
    if (media.bytes.lengthInBytes > maxFileSizeBytes) {
      throw const MediaUploadException('Photo is too large. Please select an image under 2 MB.');
    }

    final sb = SupabaseService.instance;
    if (!sb.isInitialized || !sb.isAuthenticated) {
      throw const MediaUploadException(
        'Sign in with an active Staff or Admin account to upload photos, or paste a photo link below.',
      );
    }

    try {
      final signRes = await sb.client.functions.invoke(
        'r2-media-signer',
        body: {
          'action': 'presign_put',
          'productId': productId,
          'fileName': media.fileName,
          'contentType': media.contentType,
          'fileSizeBytes': media.bytes.lengthInBytes,
        },
      );

      if (signRes.status != 200 || signRes.data == null) {
        final serverErr = (signRes.data is Map && signRes.data['error'] != null)
            ? signRes.data['error'].toString()
            : 'HTTP_${signRes.status}';
        throw MediaUploadException(ErrorMapper.mapMediaError(serverErr));
      }

      final data = signRes.data as Map<String, dynamic>;
      final uploadUrl = data['uploadUrl'] as String?;
      final publicUrl = data['publicUrl'] as String?;

      if (uploadUrl == null || publicUrl == null) {
        throw const MediaUploadException('Could not upload the photo right now. Please tap Retry.');
      }

      final putRes = await http
          .put(
            Uri.parse(uploadUrl),
            headers: {'Content-Type': media.contentType},
            body: media.bytes,
          )
          .timeout(const Duration(seconds: 30));

      if (putRes.statusCode < 200 || putRes.statusCode >= 300) {
        debugPrint('Upload PUT failed with status ${putRes.statusCode}');
        throw MediaUploadException(ErrorMapper.mapMediaError('HTTP_${putRes.statusCode}'));
      }

      return publicUrl;
    } on MediaUploadException {
      rethrow;
    } catch (e) {
      debugPrint('Internal media upload error: $e');
      throw MediaUploadException(ErrorMapper.mapMediaError(e));
    }
  }

  /// Step 3 of safe media flow: Called ONLY AFTER Postgres products.image_url update succeeds.
  static Future<void> confirmMediaReplace({
    required String productId,
    required String? oldImageUrl,
  }) async {
    if (oldImageUrl == null || oldImageUrl.isEmpty) return;
    final sb = SupabaseService.instance;
    if (!sb.isInitialized || !sb.isAuthenticated) return;

    try {
      await sb.client.functions.invoke(
        'r2-media-signer',
        body: {
          'action': 'confirm_replace',
          'productId': productId,
          'oldPublicUrl': oldImageUrl,
        },
      );
    } catch (e) {
      debugPrint('Post-save media replace cleanup note: $e');
    }
  }

  /// Super Admin permanent media cleanup when deleting a product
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
      debugPrint('Media delete note: $e');
    }
  }
}
