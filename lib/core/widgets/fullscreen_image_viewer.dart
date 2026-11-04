import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher_string.dart';

class FullScreenImageViewer extends StatelessWidget {
  final String? imageUrl;
  final String? imagePath;
  final String? title;

  const FullScreenImageViewer({
    super.key,
    this.imageUrl,
    this.imagePath,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    final bool isLocalFile = imagePath != null &&
        imagePath!.isNotEmpty &&
        File(imagePath!).existsSync();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          title ?? 'معاينة الصورة',
          style: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        actions: [
          if (imageUrl != null && imageUrl!.startsWith('http'))
            IconButton(
              icon: const Icon(Icons.open_in_browser_rounded, color: Colors.white),
              tooltip: 'فتح في المتصفح',
              onPressed: () => launchUrlString(
                imageUrl!,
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
          child: isLocalFile
              ? Image.file(
                  File(imagePath!),
                  fit: BoxFit.contain,
                )
              : (imageUrl != null && imageUrl!.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: imageUrl!,
                      fit: BoxFit.contain,
                      placeholder: (ctx, url) => const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      errorWidget: (ctx, url, error) => Center(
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

