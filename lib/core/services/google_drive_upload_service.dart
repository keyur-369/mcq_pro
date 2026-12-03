import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class DriveUploadResult {
  final String fileId;
  final String fileName;
  final String mimeType;
  final String webViewLink;

  const DriveUploadResult({
    required this.fileId,
    required this.fileName,
    required this.mimeType,
    required this.webViewLink,
  });
}

class GoogleDriveUploadService {
  /// Paste your deployed Google Apps Script Web App URL here.
  /// See `supabase/google_drive_upload_script.gs` for setup instructions.
  static const String scriptWebAppUrl =
      'https://script.google.com/macros/s/AKfycbwVrA2r-HWeFmeZGV_NmUMJVBxBnMkUpUIOQlt60Rqcn9lQg7fCZpl8wxcbSoK15lhCmA/exec';

  /// Apps Script `doPost` has a ~50 MB request payload limit.
  /// Since Base64 adds ~33% overhead, keep raw file size <= 35 MB.
  static const int maxFileSizeBytes = 35 * 1024 * 1024;

  static bool get isConfigured {
    final trimmed = scriptWebAppUrl.trim();
    return trimmed.isNotEmpty &&
        trimmed != 'YOUR_GOOGLE_APPS_SCRIPT_WEB_APP_URL' &&
        (trimmed.startsWith('https://script.google.com/') ||
            trimmed.startsWith('https://script.googleusercontent.com/'));
  }

  /// Uploads a file to the central Google Drive via Google Apps Script Web App.
  static Future<DriveUploadResult> uploadFile({
    required Uint8List bytes,
    required String fileName,
    String? folderName,
  }) async {
    if (!isConfigured) {
      throw Exception(
        'Google Drive uploader is not configured yet. '
        'Deploy supabase/google_drive_upload_script.gs as a Web App and set '
        'scriptWebAppUrl in google_drive_upload_service.dart.',
      );
    }

    if (bytes.isEmpty) {
      throw Exception('Selected file is empty.');
    }

    if (bytes.length > maxFileSizeBytes) {
      throw Exception(
        'File is too large (${formatFileSize(bytes.length)}). '
        'Maximum supported size is 35 MB.',
      );
    }

    final mimeType = detectMimeType(fileName);
    final payload = jsonEncode({
      'fileName': fileName,
      'mimeType': mimeType,
      'base64Data': base64Encode(bytes),
      if (folderName != null && folderName.trim().isNotEmpty)
        'folderName': folderName.trim(),
    });

    // Use text/plain to avoid CORS preflight issues on Flutter Web;
    // Apps Script still receives the raw JSON string in e.postData.contents.
    final uri = Uri.parse(scriptWebAppUrl.trim());
    http.Response response = await http
        .post(
          uri,
          headers: {'Content-Type': 'text/plain; charset=utf-8'},
          body: payload,
        )
        .timeout(const Duration(minutes: 3));

    // Google Apps Script Web Apps respond with a 302 redirect to
    // script.googleusercontent.com containing the actual JSON output.
    if (response.statusCode == 301 ||
        response.statusCode == 302 ||
        response.statusCode == 307 ||
        response.statusCode == 308) {
      final redirectUrl = response.headers['location'];
      if (redirectUrl == null || redirectUrl.isEmpty) {
        throw Exception('Google Apps Script redirect missing Location header.');
      }
      response = await http
          .get(Uri.parse(redirectUrl))
          .timeout(const Duration(minutes: 2));
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Upload failed with HTTP ${response.statusCode}: ${response.reasonPhrase ?? 'Unknown error'}',
      );
    }

    final Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw Exception(
        'Unexpected response from Google Drive script. '
        'Ensure the Web App is deployed with "Who has access: Anyone".',
      );
    }

    if (data['success'] != true) {
      throw Exception(
        data['error']?.toString() ?? 'Google Drive upload failed.',
      );
    }

    final fileId = data['fileId']?.toString() ?? '';
    final webViewLink =
        data['webViewLink']?.toString() ??
        (fileId.isNotEmpty
            ? 'https://drive.google.com/file/d/$fileId/view'
            : data['url']?.toString() ?? '');

    if (webViewLink.isEmpty) {
      throw Exception('Google Drive did not return a valid file link.');
    }

    return DriveUploadResult(
      fileId: fileId,
      fileName: data['fileName']?.toString() ?? fileName,
      mimeType: data['mimeType']?.toString() ?? mimeType,
      webViewLink: webViewLink,
    );
  }

  static String detectMimeType(String fileName) {
    final ext = fileName.contains('.')
        ? fileName.split('.').last.trim().toLowerCase()
        : '';

    const mimeMap = {
      'pdf': 'application/pdf',
      'doc': 'application/msword',
      'docx':
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'ppt': 'application/vnd.ms-powerpoint',
      'pptx':
          'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'xls': 'application/vnd.ms-excel',
      'xlsx':
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'txt': 'text/plain',
      'csv': 'text/csv',
      'rtf': 'application/rtf',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'gif': 'image/gif',
      'webp': 'image/webp',
      'bmp': 'image/bmp',
      'svg': 'image/svg+xml',
      'mp4': 'video/mp4',
      'mp3': 'audio/mpeg',
      'zip': 'application/zip',
    };

    return mimeMap[ext] ?? 'application/octet-stream';
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}
