import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import '../storage/storage_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher_string.dart';

class FullScreenImageViewer extends StatefulWidget {
  final String? imageUrl;
  final String? imagePath;
  final String? title;
  final String? fileName;

  const FullScreenImageViewer({
    super.key,
    this.imageUrl,
    this.imagePath,
    this.title,
    this.fileName,
  });

  @override
  State<FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<FullScreenImageViewer> {
  bool _isSaving = false;

  Future<void> _saveImage() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final isLocal =
          widget.imagePath != null &&
          widget.imagePath!.isNotEmpty &&
          File(widget.imagePath!).existsSync();

      // Determine extension
      String ext = 'png';
      final sourceName = widget.fileName ?? widget.title ?? '';
      if (sourceName.contains('.')) {
        ext = sourceName.split('.').last.toLowerCase();
      } else if (widget.imageUrl != null && widget.imageUrl!.contains('.')) {
        final clean = widget.imageUrl!.split('?').first;
        final candidate = clean.split('.').last.toLowerCase();
        if (['png', 'jpg', 'jpeg', 'webp'].contains(candidate)) {
          ext = candidate;
        }
      }

      final outFileName =
          sourceName.isNotEmpty && sourceName.endsWith('.$ext')
              ? sourceName
              : 'mti_ai_${DateTime.now().millisecondsSinceEpoch}.$ext';

      final dir = await getApplicationDocumentsDirectory();
      final targetPath = '${dir.path}/$outFileName';

      if (isLocal) {
        await File(widget.imagePath!).copy(targetPath);
      } else if (widget.imageUrl != null && widget.imageUrl!.isNotEmpty) {
        final dio = Dio();
        await dio.download(widget.imageUrl!, targetPath);
      } else {
        throw Exception('لا يوجد مسار صورة صالح للحفظ.');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF059669),
            content: Text(
              'تم حفظ الصورة بنجاح: $outFileName 💾',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            action: SnackBarAction(
              label: 'فتح',
              textColor: Colors.white,
              onPressed: () {
                OpenFilex.open(targetPath);
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFE11D48),
            content: Text('تعذر حفظ الصورة: $e', style: GoogleFonts.cairo()),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isLocalFile =
        widget.imagePath != null &&
        widget.imagePath!.isNotEmpty &&
        File(widget.imagePath!).existsSync();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        actionsIconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        title: Text(
          widget.title ?? widget.fileName ?? 'معاينة الصورة',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon:
                _isSaving
                    ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                    : const Icon(Icons.download_rounded, color: Colors.white),
            tooltip: 'حفظ الصورة بالجهاز',
            onPressed: _isSaving ? null : _saveImage,
          ),
          if (widget.imageUrl != null && widget.imageUrl!.startsWith('http'))
            IconButton(
              icon: const Icon(
                Icons.open_in_browser_rounded,
                color: Colors.white,
              ),
              tooltip: 'فتح في المتصفح',
              onPressed:
                  () => launchUrlString(
                    widget.imageUrl!,
                    mode: LaunchMode.externalApplication,
                  ),
            ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          panEnabled: true,
          boundaryMargin: const EdgeInsets.all(20),
          minScale: 0.5,
          maxScale: 4.0,
          child:
              isLocalFile
                  ? Image.file(File(widget.imagePath!), fit: BoxFit.contain)
                  : (widget.imageUrl != null && widget.imageUrl!.isNotEmpty)
                  ? CachedNetworkImage(
                    imageUrl: widget.imageUrl!,
                    httpHeaders: StorageService.authHeaders,
                    fit: BoxFit.contain,
                    placeholder:
                        (ctx, url) => const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                    errorWidget:
                        (ctx, url, error) => Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.broken_image_rounded,
                                color: Colors.white54,
                                size: 48,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'تعذر تحميل الصورة من الخادم',
                                style: GoogleFonts.cairo(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                  )
                  : const Center(
                    child: Icon(
                      Icons.image_not_supported_rounded,
                      color: Colors.white54,
                      size: 48,
                    ),
                  ),
        ),
      ),
    );
  }
}
