import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../services/ai_chat_service.dart';
import '../services/ai_security_guard.dart';

class AiChatScreen extends StatefulWidget {
  final String conversationId;
  final AiChatService? chatService;

  const AiChatScreen({
    super.key,
    required this.conversationId,
    this.chatService,
  });

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  late final AiChatService _chatService;
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<File> _selectedImages = [];
  final List<File> _selectedDocs = [];
  bool _isLoading = false;
  String _uploadStatus = '';
  final List<Map<String, dynamic>> _messages = [];
  Map<String, dynamic>? _replyingToMessage;

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? AiChatService();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // اختيار الصور مع قيد 5 صور كحد أقصى
  Future<void> _pickImages() async {
    final remainingSlots = 5 - _selectedImages.length;
    if (remainingSlots <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الحد الأقصى هو 5 صور لكل رسالة')),
      );
      return;
    }
    final picker = ImagePicker();
    final pickedFiles = await picker.pickMultiImage();
    if (pickedFiles.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(
          pickedFiles.take(remainingSlots).map((x) => File(x.path)),
        );
      });
    }
  }

  // اختيار المستندات مع قيد 5 مستندات كحد أقصى
  Future<void> _pickDocs() async {
    final remainingSlots = 5 - _selectedDocs.length;
    if (remainingSlots <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الحد الأقصى هو 5 مستندات لكل رسالة')),
      );
      return;
    }
    final result = await FilePicker.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'txt'],
    );
    if (result != null && result.paths.isNotEmpty) {
      setState(() {
        _selectedDocs.addAll(
          result.paths
              .whereType<String>()
              .take(remainingSlots)
              .map((path) => File(path)),
        );
      });
    }
  }

  // إرسال الرسالة مع رفع المرفقات وحساب العداد
  Future<void> _handleSend() async {
    final text = _textController.text.trim();
    if (text.isEmpty && _selectedImages.isEmpty && _selectedDocs.isEmpty) {
      return;
    }

    // Client-side Security Pre-check
    if (AiSecurityGuard.containsSensitiveKeywords(text)) {
      final bool? proceed = await showDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              backgroundColor: const Color(0xFF1E1014),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Colors.redAccent, width: 1.5),
              ),
              title: Row(
                children: const [
                  Icon(
                    Icons.shield_outlined,
                    color: Colors.redAccent,
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'تنبيه أمان MTI',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: const Text(
                AiSecurityGuard.localWarningMessage,
                style: TextStyle(
                  color: Color(0xFFFCA5A5),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text(
                    'إلغاء وتعديل النص',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
      );
      if (proceed != true) return;
    }
    _textController.clear();
    final replyTarget = _replyingToMessage;
    setState(() {
      _isLoading = true;
      _messages.add({
        'senderType': 'User',
        'content':
            text.isNotEmpty ? text : '[تم إرفاق ملفات للمعاينة الهندسية]',
        if (replyTarget != null) 'replyToContent': replyTarget['content'],
        if (replyTarget != null) 'replyToMessageId': replyTarget['id'],
      });
      _replyingToMessage = null;
    });
    _scrollToBottom();
    final allFiles = [..._selectedImages, ..._selectedDocs];
    final List<String> uploadedAttachmentIds = [];

    // رفع المرفقات مع العداد الرقمي
    if (allFiles.isNotEmpty) {
      for (int i = 0; i < allFiles.length; i++) {
        setState(() {
          _uploadStatus =
              'جاري رفع المرفقات (${i + 1} من ${allFiles.length})...';
        });
        final mediaId = await _chatService.uploadMediaFile(
          file: allFiles[i],
          entityType: 'AiChat',
        );
        if (mediaId != null) {
          uploadedAttachmentIds.add(mediaId);
        }
      }
    }
    setState(() {
      _uploadStatus = 'MTI Intelligence يحلل المشكلة ويكتب الإجابة...';
      _selectedImages.clear();
      _selectedDocs.clear();
    });
    try {
      final response = await _chatService.sendMessage(
        conversationId: widget.conversationId,
        content: text.isNotEmpty ? text : 'تحليل المرفقات الهندسية',
        replyToMessageId: replyTarget?['id']?.toString(),
        mediaAttachmentIds: uploadedAttachmentIds,
      );
      if (response != null) {
        setState(() {
          _messages.add(response);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء معالجة الطلب: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
        _uploadStatus = '';
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF07152B),
        appBar: AppBar(
          toolbarHeight: 60,
          leadingWidth: 54,
          titleSpacing: 4,
          leading: const MtiBackButton(),
          title: const MtiAppBarTitle('MTI Intelligence AI', color: Colors.white),
          backgroundColor: const Color(0xFF07152B),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: Column(
          children: [
            // قائمة الرسائل
            Expanded(
              child: RefreshIndicator(
                color: const Color(0xFF1E3A8A),
                backgroundColor: Colors.white,
                onRefresh: () async {
                  await Future.delayed(const Duration(milliseconds: 500));
                  if (mounted) setState(() {});
                },
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  controller: _scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final msg = _messages[index];
                    final isAssistant = msg['senderType'] == 'Assistant';
                    return _buildMessageBubble(msg, isAssistant);
                  },
                ),
              ),
            ),
            // مؤشر التفكير / التحميل اللحظي
            if (_isLoading)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.cyan.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.cyan,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _uploadStatus.isNotEmpty
                            ? _uploadStatus
                            : 'MTI Intelligence يحلل المشكلة الهندسية...',
                        style: const TextStyle(
                          color: Colors.cyanAccent,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // شريط المرفقات المختارة قبل الإرسال
            if (_selectedImages.isNotEmpty || _selectedDocs.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                color: const Color(0xFF131B2E),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // عدادات الحصة
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '🖼️ ${_selectedImages.length}/5 | 📄 ${_selectedDocs.length}/5',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // معاينة الصور
                      ..._selectedImages.asMap().entries.map(
                        (entry) => Chip(
                          avatar: const Icon(
                            Icons.image,
                            size: 16,
                            color: Colors.cyan,
                          ),
                          label: Text(
                            entry.value.path.split(Platform.pathSeparator).last,
                            style: const TextStyle(fontSize: 10),
                          ),
                          onDeleted:
                              () => setState(
                                () => _selectedImages.removeAt(entry.key),
                              ),
                        ),
                      ),
                      // معاينة المستندات
                      ..._selectedDocs.asMap().entries.map(
                        (entry) => Chip(
                          avatar: const Icon(
                            Icons.description,
                            size: 16,
                            color: Colors.blueAccent,
                          ),
                          label: Text(
                            entry.value.path.split(Platform.pathSeparator).last,
                            style: const TextStyle(fontSize: 10),
                          ),
                          onDeleted:
                              () => setState(
                                () => _selectedDocs.removeAt(entry.key),
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            // شريط الاقتباس والرد
            if (_replyingToMessage != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                color: const Color(0xFF1E293B),
                child: Row(
                  children: [
                    const Icon(
                      Icons.reply_rounded,
                      size: 16,
                      color: Colors.cyanAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'رد على: ${_replyingToMessage!['content']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 16,
                        color: Colors.white38,
                      ),
                      onPressed:
                          () => setState(() => _replyingToMessage = null),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
            // شريط الإدخال والأزرار
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              color: const Color(0xFF0F172A),
              child: Row(
                children: [
                  // زر اختيار الصور (مع العداد)
                  Stack(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.photo_library,
                          color: Colors.cyanAccent,
                        ),
                        onPressed: _isLoading ? null : _pickImages,
                        tooltip: 'إرفاق صور (حد 5)',
                      ),
                      if (_selectedImages.isNotEmpty)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: CircleAvatar(
                            radius: 8,
                            backgroundColor: Colors.cyan,
                            child: Text(
                              '${_selectedImages.length}',
                              style: const TextStyle(
                                fontSize: 9,
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  // زر اختيار المستندات (مع العداد)
                  Stack(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.attach_file,
                          color: Colors.blueAccent,
                        ),
                        onPressed: _isLoading ? null : _pickDocs,
                        tooltip: 'إرفاق مستندات (حد 5)',
                      ),
                      if (_selectedDocs.isNotEmpty)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: CircleAvatar(
                            radius: 8,
                            backgroundColor: Colors.blue,
                            child: Text(
                              '${_selectedDocs.length}',
                              style: const TextStyle(
                                fontSize: 9,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  // حقل الإدخال
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'اكتب سؤالك، أو اطلب شيت أو تقرير...',
                        hintStyle: const TextStyle(
                          color: Colors.white38,
                          fontSize: 12,
                        ),
                        filled: true,
                        fillColor: const Color(0xFF1E293B),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // زر الإرسال
                  IconButton(
                    icon: const Icon(Icons.send_rounded, color: Colors.cyan),
                    onPressed: _isLoading ? null : _handleSend,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // كارت الرسالة مع أزرار تصدير Excel / Word / PowerPoint
  Widget _buildMessageBubble(Map<String, dynamic> msg, bool isAssistant) {
    final content = msg['content']?.toString() ?? '';
    final isSecurityAlert =
        content.contains(
          'تنبيه أمني - سياسة الخصوصية وحماية بيانات شركة MTI',
        ) ||
        content.contains('سياسة أمان MTI') ||
        content.contains('تنبيه أمني');
    final messageId = msg['id'] ?? '';

    return Align(
      alignment: isAssistant ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.88,
        ),
        decoration: BoxDecoration(
          color:
              isSecurityAlert
                  ? const Color(0xFF2A1215)
                  : (isAssistant
                      ? const Color(0xFF131B2E)
                      : Colors.cyan.shade900),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color:
                isSecurityAlert
                    ? Colors.redAccent.withValues(alpha: 0.6)
                    : (isAssistant
                        ? Colors.white12
                        : Colors.cyan.withValues(alpha: 0.4)),
            width: isSecurityAlert ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // شارة الحماية في حالة الرد الأمني
            if (isSecurityAlert)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  children: const [
                    Icon(
                      Icons.shield_outlined,
                      color: Colors.redAccent,
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'سياسة الأمان والسرية المؤسسية',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            if (msg['replyToContent'] != null)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(6),
                  border: const Border(
                    right: BorderSide(color: Colors.cyanAccent, width: 3),
                  ),
                ),
                child: Text(
                  msg['replyToContent']!.toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 10,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            Text(
              content,
              style: TextStyle(
                color: isSecurityAlert ? Colors.red.shade100 : Colors.white,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                InkWell(
                  onTap: () => setState(() => _replyingToMessage = msg),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Icon(
                      Icons.reply_rounded,
                      size: 14,
                      color: Colors.white54,
                    ),
                  ),
                ),
              ],
            ),
            // إظهار أزرار التصدير فقط إذا لم تكن الرسالة تنبيهاً أمنياً
            if (isAssistant &&
                !isSecurityAlert &&
                messageId.toString().isNotEmpty) ...[
              const Divider(color: Colors.white12, height: 16),
              const Text(
                'تصدير التقرير أو الشيت فوراً:',
                style: TextStyle(color: Colors.white54, fontSize: 10),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  ActionChip(
                    avatar: const Icon(
                      Icons.picture_as_pdf,
                      size: 14,
                      color: Colors.redAccent,
                    ),
                    label: const Text(
                      'PDF (.pdf)',
                      style: TextStyle(fontSize: 10, color: Colors.white),
                    ),
                    backgroundColor: Colors.red.shade900.withValues(alpha: 0.4),
                    onPressed: () async {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('جارٍ تنزيل وحفظ مستند PDF...'),
                        ),
                      );
                      await _chatService.exportAndOpenFile(
                        messageId: messageId.toString(),
                        format: 'pdf',
                      );
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.table_chart,
                      size: 14,
                      color: Colors.greenAccent,
                    ),
                    label: const Text(
                      'Excel (.xlsx)',
                      style: TextStyle(fontSize: 10, color: Colors.white),
                    ),
                    backgroundColor: Colors.green.shade900.withValues(
                      alpha: 0.4,
                    ),
                    onPressed:
                        () => _chatService.exportAndOpenFile(
                          messageId: messageId.toString(),
                          format: 'excel',
                        ),
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.article,
                      size: 14,
                      color: Colors.blueAccent,
                    ),
                    label: const Text(
                      'Word (.docx)',
                      style: TextStyle(fontSize: 10, color: Colors.white),
                    ),
                    backgroundColor: Colors.blue.shade900.withValues(
                      alpha: 0.4,
                    ),
                    onPressed:
                        () => _chatService.exportAndOpenFile(
                          messageId: messageId.toString(),
                          format: 'word',
                        ),
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.slideshow,
                      size: 14,
                      color: Colors.purpleAccent,
                    ),
                    label: const Text(
                      'PowerPoint',
                      style: TextStyle(fontSize: 10, color: Colors.white),
                    ),
                    backgroundColor: Colors.purple.shade900.withValues(
                      alpha: 0.4,
                    ),
                    onPressed:
                        () => _chatService.exportAndOpenFile(
                          messageId: messageId.toString(),
                          format: 'powerpoint',
                        ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
