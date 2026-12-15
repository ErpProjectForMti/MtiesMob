import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:open_filex/open_filex.dart';
import '../../../../core/services/media_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fullscreen_image_viewer.dart';
import 'voice_note_player.dart';

class ChatAttachmentPreview extends StatefulWidget {
  final String mediaIdOrUrl;
  final bool isMine;

  const ChatAttachmentPreview({
    super.key,
    required this.mediaIdOrUrl,
    required this.isMine,
  });

  @override
  State<ChatAttachmentPreview> createState() => _ChatAttachmentPreviewState();
}

class _ChatAttachmentPreviewState extends State<ChatAttachmentPreview> {
  String? _localPath;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadFile();
  }

  @override
  void didUpdateWidget(covariant ChatAttachmentPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaIdOrUrl != widget.mediaIdOrUrl) {
      _loadFile();
    }
  }

  Future<void> _loadFile() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final path =
          await MediaService().downloadMediaToCache(widget.mediaIdOrUrl);
      if (mounted) {
        if (path != null && File(path).existsSync()) {
          setState(() {
            _localPath = path;
            _isLoading = false;
          });
        } else {
          setState(() {
            _hasError = true;
            _isLoading = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    }
  }

  bool _isImagePath(String path) {
    final p = path.toLowerCase();
    return p.endsWith('.jpg') ||
        p.endsWith('.jpeg') ||
        p.endsWith('.png') ||
        p.endsWith('.webp') ||
        p.endsWith('.gif') ||
        p.endsWith('.bmp');
  }

  bool _isAudioPath(String path) {
    final p = path.toLowerCase();
    return p.endsWith('.m4a') ||
        p.endsWith('.aac') ||
        p.endsWith('.mp3') ||
        p.endsWith('.wav') ||
        p.endsWith('.ogg');
  }

  String _formatFileSize(int bytes) {
    if (bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        height: 80,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: widget.isMine
              ? Colors.white.withValues(alpha: 0.12)
              : AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: widget.isMine ? Colors.white : AppColors.royalBlue,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'جاري تحميل المرفق...',
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: widget.isMine ? Colors.white70 : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    if (_hasError || _localPath == null) {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: widget.isMine
              ? Colors.white.withValues(alpha: 0.15)
              : const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: widget.isMine ? Colors.white : const Color(0xFFDC2626),
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'تعذر تحميل المرفق',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: widget.isMine ? Colors.white : const Color(0xFFDC2626),
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.refresh_rounded,
                color: widget.isMine ? Colors.white : const Color(0xFFDC2626),
                size: 20,
              ),
              onPressed: _loadFile,
              tooltip: 'إعادة المحاولة',
            ),
          ],
        ),
      );
    }

    final path = _localPath!;

    // 1. Audio Voice Note
    if (_isAudioPath(path)) {
      return VoiceNotePlayer(
        audioUrl: path,
        isMine: widget.isMine,
      );
    }

    // 2. Image Preview (opens in-app with pinch-to-zoom)
    if (_isImagePath(path)) {
      final file = File(path);
      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (_) => FullScreenImageViewer(
                    imagePath: path,
                    title: 'معاينة الصورة',
                  ),
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Image.file(
                file,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _buildDocumentCard(path),
              ),
              Positioned(
                bottom: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.fullscreen_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 3. Document / CAD / Generic File Card
    return _buildDocumentCard(path);
  }

  Widget _buildDocumentCard(String path) {
    final fileName = path.split(Platform.pathSeparator).last;
    final file = File(path);
    int size = 0;
    try {
      if (file.existsSync()) size = file.lengthSync();
    } catch (_) {}

    IconData icon = Icons.insert_drive_file_rounded;
    Color iconColor = widget.isMine ? Colors.white : AppColors.royalBlue;
    final lower = path.toLowerCase();
    if (lower.endsWith('.pdf')) {
      icon = Icons.picture_as_pdf_rounded;
      if (!widget.isMine) iconColor = const Color(0xFFDC2626);
    } else if (lower.endsWith('.dwg') || lower.endsWith('.dxf')) {
      icon = Icons.architecture_rounded;
      if (!widget.isMine) iconColor = AppColors.royalBlue;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: widget.isMine
            ? Colors.white.withValues(alpha: 0.15)
            : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.isMine
              ? Colors.white.withValues(alpha: 0.2)
              : AppColors.cardBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  fileName.replaceFirst(RegExp(r'^cached_'), ''),
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: widget.isMine ? Colors.white : AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (size > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    _formatFileSize(size),
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: widget.isMine ? Colors.white70 : AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(
              Icons.open_in_new_rounded,
              color: widget.isMine ? Colors.white : AppColors.royalBlue,
              size: 20,
            ),
            onPressed: () => OpenFilex.open(path),
            tooltip: 'فتح المستند',
          ),
        ],
      ),
    );
  }
}

