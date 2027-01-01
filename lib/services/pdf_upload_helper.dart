import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/admin_theme.dart';

/// مساعد اختيار ورفع ملفات PDF مباشرة من ذاكرة الهاتف إلى Cloudflare R2
/// عبر العامل الموحّد maktabati-push (مجاني حتى 10GB وبدون VPN).
class PdfUploadHelper {
  static const String uploadEndpoint = 'https://maktabati-push.y01588442.workers.dev/upload-pdf';

  static Future<String?> pickAndUpload(
    BuildContext context, {
    String folder = 'subjects',
  }) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return null;
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذّرت قراءة ملف PDF. تأكد من صلاحية الوصول للملف.')),
          );
        }
        return null;
      }
      if (bytes.length > 25 * 1024 * 1024) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('حجم الملف أكبر من 25MB.')),
          );
        }
        return null;
      }

      if (!context.mounted) return null;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: AdminColors.glass,
            content: Row(
              children: [
                CircularProgressIndicator(color: AdminColors.gold),
                SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'جارٍ رفع ملف PDF من الهاتف...',
                    style: TextStyle(color: AdminColors.ink, fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final res = await http
          .post(
            Uri.parse(uploadEndpoint),
            headers: {
              'Content-Type': 'application/pdf',
              'X-Filename': Uri.encodeComponent(file.name),
              'X-Folder': folder,
            },
            body: bytes,
          )
          .timeout(const Duration(seconds: 90));

      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();

      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (res.statusCode == 200 && data is Map && data['ok'] == true && (data['url'] ?? '').toString().isNotEmpty) {
        final url = data['url'].toString();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم رفع ملف PDF بنجاح وربطه تلقائياً!')),
          );
        }
        return url;
      }

      final err = (data is Map ? (data['error'] ?? res.statusCode) : res.statusCode).toString();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر رفع الملف: $err')),
        );
      }
      return null;
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).maybePop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ أثناء الرفع: $e')),
        );
      }
      return null;
    }
  }
}
