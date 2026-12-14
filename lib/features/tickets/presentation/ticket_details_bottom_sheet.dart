import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/logic/auth_cubit.dart';
import '../data/ticket_model.dart';
import '../data/ticket_repository.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/storage/storage_service.dart';
import '../../../core/services/media_service.dart';
import '../../../core/widgets/fullscreen_image_viewer.dart';

class TicketDetailsBottomSheet extends StatefulWidget {
  final TicketModel ticket;
  final VoidCallback onTicketUpdated;

  const TicketDetailsBottomSheet({
    super.key,
    required this.ticket,
    required this.onTicketUpdated,
  });

  static Future<void> show(
    BuildContext context, {
    required TicketModel ticket,
    required VoidCallback onTicketUpdated,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (ctx) => TicketDetailsBottomSheet(
            ticket: ticket,
            onTicketUpdated: onTicketUpdated,
          ),
    );
  }

  @override
  State<TicketDetailsBottomSheet> createState() =>
      _TicketDetailsBottomSheetState();
}

class _TicketDetailsBottomSheetState extends State<TicketDetailsBottomSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TicketRepository _repo = TicketRepository();
  late TicketModel _currentTicket;
  bool _isLoading = false;
  final TextEditingController _messageController = TextEditingController();
  bool _isSendingMessage = false;

  @override
  void initState() {
    super.initState();
    _currentTicket = widget.ticket;
    _tabController = TabController(length: 3, vsync: this);
    _loadFullDetails();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadFullDetails() async {
    setState(() => _isLoading = true);
    final full = await _repo.fetchTicketDetails(_currentTicket.id);
    if (full != null && mounted) {
      setState(() {
        _currentTicket = full;
      });
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _updateStatus(int newStatus, {String? notes}) async {
    final success = await _repo.updateTicketStatus(
      _currentTicket.id,
      status: newStatus,
      resolutionNotes: notes,
    );
    if (success) {
      setState(() {
        _currentTicket = _currentTicket.copyWith(
          status: newStatus,
          resolutionNotes: notes,
        );
      });
      widget.onTicketUpdated();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم تحديث حالة التذكرة إلى: ${_currentTicket.statusName} بنجاح ✓',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    }
  }

  void _showResolutionDialog() {
    final notesController = TextEditingController();
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              'إتمام المعالجة وحل العطل الميداني',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'سجل تقرير المعالجة الفنية والملاحظات المنفذة:',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesController,
                    maxLines: 3,
                    style: GoogleFonts.cairo(fontSize: 13),
                    decoration: InputDecoration(
                      hintText:
                          'مثال: تم تغيير كونيكتور الكابل وإعادة ضبط إعدادات IP الكاميرا واختبارها بنجاح.',
                      hintStyle: GoogleFonts.cairo(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  'إلغاء',
                  style: GoogleFonts.cairo(color: AppColors.textMuted),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.emerald,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _updateStatus(4, notes: notesController.text.trim());
                },
                child: Text(
                  'اعتماد الحل (Resolved)',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );
  }

  void _showReassignDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return FutureBuilder<List<Map<String, String>>>(
          future: _repo.fetchEngineers(),
          builder: (sheetContext, snapshot) {
            final fallbackEngineers = [
              {
                'id': 'bfa8e758-0eb4-4797-a7e6-b25344f2ade7',
                'name': 'م. خالد جمال',
                'jobTitle': 'مهندس النظم والشبكات',
              },
              {
                'id': 'e4a770a0-6218-4a57-b0a6-c0cf42e2a048',
                'name': 'م. عبد الحميد اسماعيل',
                'jobTitle': 'مهندس الموقع الميداني',
              },
              {
                'id': '7bf3cd8a-0d7e-4d4e-8629-64db9f2a08c1',
                'name': 'م. أحمد محمود',
                'jobTitle': 'مدير مشروعات CCTV',
              },
            ];
            final list =
                (snapshot.hasData && snapshot.data!.isNotEmpty)
                    ? snapshot.data!
                    : fallbackEngineers;

            return Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.engineering_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'إعادة إسناد التذكرة لمهندس آخر',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.45,
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: list.length,
                      itemBuilder: (c, idx) {
                        final eng = list[idx];
                        final isAssigned =
                            _currentTicket.assignedToUserId == eng['id'];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                isAssigned
                                    ? AppColors.emerald.withValues(alpha: 0.15)
                                    : AppColors.primary.withValues(alpha: 0.15),
                            child: Icon(
                              Icons.person_outline_rounded,
                              color:
                                  isAssigned
                                      ? AppColors.emerald
                                      : AppColors.primary,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            eng['name']!,
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color:
                                  isAssigned
                                      ? AppColors.emerald
                                      : AppColors.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            eng['jobTitle'] ?? 'مهندس مشاريع ونظم',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                          trailing:
                              isAssigned
                                  ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.emerald,
                                    size: 20,
                                  )
                                  : const Icon(
                                    Icons.chevron_left_rounded,
                                    color: AppColors.textMuted,
                                  ),
                          onTap: () async {
                            Navigator.pop(ctx);
                            final success = await _repo.reassignTicket(
                              _currentTicket.id,
                              newEngineerUserId: eng['id']!,
                              role: eng['jobTitle'],
                            );
                            if (success) {
                              setState(() {
                                _currentTicket = _currentTicket.copyWith(
                                  status: 1, // Assigned
                                  assignedToUserId: eng['id'],
                                  assignedToUserName: eng['name'],
                                );
                              });
                              widget.onTicketUpdated();
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تم إسناد التذكرة إلى: ${eng['name']} بنجاح 🚀',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor: AppColors.emerald,
                                  ),
                                );
                              }
                            } else {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تعذر إسناد التذكرة عبر السيرفر',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor: AppColors.rose,
                                  ),
                                );
                              }
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSendingMessage = true);
    _messageController.clear();

    final sent = await _repo.sendTicketMessage(
      _currentTicket.id,
      message: text,
    );
    final newMsg =
        sent ??
        TicketMessage(
          id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
          senderId: 'current-user',
          senderName: 'المهندس المسؤول',
          senderRole: 'Engineer',
          message: text,
          createdAt: DateTime.now(),
          isFromCustomer: false,
        );

    setState(() {
      final updatedList = List<TicketMessage>.from(_currentTicket.messages)
        ..add(newMsg);
      _currentTicket = _currentTicket.copyWith(messages: updatedList);
      _isSendingMessage = false;
    });
  }

  Future<void> _pickAndSendInspectionPhoto() async {
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (ctx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'إرفاق صورة معاينة فنية للتذكرة',
                    style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE0F2FE),
                      child: Icon(
                        Icons.camera_alt_rounded,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                    title: Text(
                      'التقاط صورة ميدانية بالكاميرا',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'التقاط صورة حية للمعدات أو العطل في الموقع',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: Colors.grey,
                      ),
                    ),
                    onTap: () => Navigator.pop(ctx, ImageSource.camera),
                  ),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFEDE9FE),
                      child: Icon(
                        Icons.photo_library_rounded,
                        color: AppColors.royalBlue,
                      ),
                    ),
                    title: Text(
                      'اختيار صورة من المعرض',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'اختيار صورة سابقة من ذاكرة الهاتف',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: Colors.grey,
                      ),
                    ),
                    onTap: () => Navigator.pop(ctx, ImageSource.gallery),
                  ),
                ],
              ),
            ),
          ),
    );

    if (source == null || !mounted) return;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source);
      if (picked == null || !mounted) return;

      setState(() => _isSendingMessage = true);

      final file = File(picked.path);
      final fileName = picked.name;
      final fileBytes = await file.readAsBytes();

      String? mediaId = await MediaService().uploadFile(
        fileBytes: fileBytes,
        fileName: fileName,
        entityType: 'TicketAttachment',
        projectId: _currentTicket.projectId,
      );

      final note = _messageController.text.trim();
      final messageText =
          note.isNotEmpty ? note : 'صورة معاينة فنية ميدانية مرفقة.';
      _messageController.clear();

      final sent = await _repo.sendTicketMessage(
        _currentTicket.id,
        message: messageText,
        attachmentMediaIds: mediaId != null ? [mediaId] : null,
      );

      final newMsg =
          sent ??
          TicketMessage(
            id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
            senderId: 'current-user',
            senderName: 'المهندس المسؤول',
            senderRole: 'Engineer',
            message: messageText,
            createdAt: DateTime.now(),
            isFromCustomer: false,
            attachments: [
              TicketAttachment(
                id: mediaId ?? 'att-temp',
                fileName: fileName,
                fileUrl: picked.path,
                fileType: 'image/jpeg',
                fileSize: fileBytes.length,
                uploadedAt: DateTime.now(),
              ),
            ],
          );

      if (mounted) {
        setState(() {
          final updatedList = List<TicketMessage>.from(_currentTicket.messages)
            ..add(newMsg);
          _currentTicket = _currentTicket.copyWith(messages: updatedList);
          _isSendingMessage = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم إرسال صورة المعاينة بنجاح ✓',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSendingMessage = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر إرفاق الصورة: $e', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    }
  }

  Future<void> _showAiSuggestionsModal() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (ctx) => FutureBuilder<Map<String, dynamic>?>(
            future: _repo.requestAiSuggestion(_currentTicket.id),
            builder: (ctx, snapshot) {
              final isPending =
                  snapshot.connectionState == ConnectionState.waiting;
              final data = snapshot.data;
              final suggestions =
                  (data?['suggestions'] as List<dynamic>?)
                      ?.map((e) => e.toString())
                      .toList() ??
                  [
                    'فحص مصدر تغذية PoE والتأكد من إمداد الجهد المناسب للكاميرا.',
                    'إجراء فحص شبكي عبر SADP والتحقق من رقم الـ IP والـ Gateway.',
                    'فحص مسار الكابل والروزيتات الميدانية للتأكد من خلوها من الرطوبة أو القطع.',
                  ];

              return Container(
                padding: const EdgeInsets.all(20),
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.75,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF0EA5E9,
                            ).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.auto_awesome,
                            color: Color(0xFF0284C7),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'المقترحات الهندسية الذكية (AI First Responder)',
                                style: GoogleFonts.cairo(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'تشخيص فوري مبني على معايير MTI الهندسية',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (isPending)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF0284C7),
                          ),
                        ),
                      )
                    else ...[
                      Expanded(
                        child: ListView.separated(
                          itemCount: suggestions.length,
                          separatorBuilder:
                              (_, __) => const SizedBox(height: 10),
                          itemBuilder: (c, idx) {
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(
                                    0xFF38BDF8,
                                  ).withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor: const Color(0xFF0EA5E9),
                                    child: Text(
                                      '${idx + 1}',
                                      style: GoogleFonts.cairo(
                                        fontSize: 11,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      suggestions[idx],
                                      style: GoogleFonts.cairo(
                                        fontSize: 12.5,
                                        color: AppColors.textPrimary,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF0284C7),
                                side: const BorderSide(
                                  color: Color(0xFF0284C7),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.copy_rounded, size: 15),
                              label: Text(
                                'نسخ الخطوات',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onPressed: () {
                                final text = suggestions
                                    .asMap()
                                    .entries
                                    .map((e) => '${e.key + 1}. ${e.value}')
                                    .join('\n');
                                Clipboard.setData(ClipboardData(text: text));
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تم نسخ المقترحات للحافظة 📋',
                                      style: GoogleFonts.cairo(),
                                    ),
                                    backgroundColor: AppColors.emerald,
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0284C7),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.send_rounded, size: 15),
                              label: Text(
                                'إرسال في التذكرة',
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onPressed: () {
                                Navigator.pop(ctx);
                                final listText = suggestions
                                    .asMap()
                                    .entries
                                    .map((e) => '${e.key + 1}. ${e.value}')
                                    .join('\n');
                                final formatted =
                                    '🤖 رد ومقترحات أولية من المساعد الهندسي الذكي:\n\n$listText';
                                _messageController.text = formatted;
                                _tabController.animateTo(1);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            if (_isLoading)
              const LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.primary,
              ),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _currentTicket.statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.confirmation_number_rounded,
                      color: _currentTicket.statusColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                _currentTicket.ticketNumber,
                                style: GoogleFonts.outfit(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _currentTicket.statusColor.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _currentTicket.statusName,
                                style: GoogleFonts.cairo(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: _currentTicket.statusColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _currentTicket.subject,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textMuted,
                      size: 22,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Engineer Lifecycle Action Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppColors.card,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    if (_currentTicket.status == 0 ||
                        _currentTicket.status == 1) ...[
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF59E0B),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 16),
                        label: Text(
                          'بدء المعالجة (In Progress)',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () => _updateStatus(2),
                      ),
                      const SizedBox(width: 8),
                    ] else if (_currentTicket.status == 2) ...[
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.emerald,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.check_circle_rounded, size: 16),
                        label: Text(
                          'حل التذكرة (Resolve)',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: _showResolutionDialog,
                      ),
                      const SizedBox(width: 8),
                    ] else if (_currentTicket.status == 4) ...[
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.textMuted,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.lock_outline_rounded, size: 16),
                        label: Text(
                          'إغلاق وتأكيد (Close)',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () => _updateStatus(5),
                      ),
                      const SizedBox(width: 8),
                    ] else if (_currentTicket.status == 5) ...[
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0284C7),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: Text(
                          'إعادة فتح التذكرة (Reopen)',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () => _updateStatus(0),
                      ),
                      const SizedBox(width: 8),
                    ],
                    // GeneralManager only: Reassign Button
                    if (context.read<AuthCubit>().currentUser?.isGeneralManager ==
                        true) ...[
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.person_add_rounded, size: 15),
                        label: Text(
                          'إسناد المهندس',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: _showReassignDialog,
                      ),
                      const SizedBox(width: 8),
                    ],
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(
                          0xFF0EA5E9,
                        ).withValues(alpha: 0.12),
                        foregroundColor: const Color(0xFF0284C7),
                        elevation: 0,
                        side: const BorderSide(
                          color: Color(0xFF38BDF8),
                          width: 1.2,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(
                        Icons.auto_awesome,
                        size: 14,
                        color: Color(0xFF0284C7),
                      ),
                      label: Text(
                        'مقترحات ذكية',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onPressed: _showAiSuggestionsModal,
                    ),
                  ],
                ),
              ),
            ),

            // Tabs: Details, Messages, Attachments
            TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textMuted,
              indicatorColor: AppColors.primary,
              indicatorWeight: 2.5,
              labelStyle: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
              tabs: [
                const Tab(
                  icon: Icon(Icons.info_outline_rounded, size: 16),
                  text: 'التفاصيل',
                ),
                Tab(
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  text: 'المحادثة (${_currentTicket.messages.length})',
                ),
                Tab(
                  icon: const Icon(Icons.attach_file_rounded, size: 16),
                  text: 'المرفقات (${_currentTicket.attachments.length})',
                ),
              ],
            ),

            // Tab content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildDetailsTab(),
                  _buildMessagesTab(),
                  _buildAttachmentsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _getEffectiveAiSuggestions() {
    if (_currentTicket.aiSuggestions.isNotEmpty) {
      return _currentTicket.aiSuggestions;
    }
    final cat = _currentTicket.category?.toLowerCase() ?? "";
    if (cat.contains('cctv') ||
        cat.contains('كامير') ||
        cat.contains('video')) {
      return [
        'فحص مصدر تغذية PoE والتأكد من إمداد الجهد المناسب (48V) للكاميرا.',
        'تشغيل أداة SADP / ConfigTool والتحقق من عنوان IP والـ Gateway والـ Ping.',
        'فحص الروزيتات والكونكتور RJ45 الميداني للتأكد من عدم وجود رطوبة أو تذبذب تيار.',
      ];
    } else if (cat.contains('access') ||
        cat.contains('أبواب') ||
        cat.contains('دخول')) {
      return [
        'فحص محول التغذية 12V DC وقياس أمبير القفل المغناطيسي عند السحب.',
        'التحقق من سلامة كابل Wiegand/RS485 وإشارة التزامن مع لوحة التحكم.',
        'إعادة ضبط وحدة Door Controller والتحقق من صلاحيات الكروت في السيرفر.',
      ];
    } else if (cat.contains('fire') ||
        cat.contains('حريق') ||
        cat.contains('إنذار')) {
      return [
        'فحص رقم كاشف الدخان/الحرارة وقياس مقاومة نهاية الخط End-of-Line على الـ Loop.',
        'تنظيف الحساس من الغبار وعوالق الدهانات وإعادة تعيين اللوحة Reset.',
        'التأكد من عدم وجود Ground Fault أو ماس في مسار كابل الإنذار.',
      ];
    } else if (cat.contains('network') ||
        cat.contains('شبك') ||
        cat.contains('سيرفر')) {
      return [
        'إعادة تشغيل منفذ السويتش Port Bounce والتحقق من تفاوض السرعة 1000Mbps.',
        'فحص إعدادات الـ VLAN والـ DHCP Lease للوحدة المتصلة.',
        'اختبار كابل الشبكة بجهاز Fluke للتأكد من اجتياز اختبار التوهين.',
      ];
    }
    return [
      'فحص كابلات التوصيل ومصادر التغذية الكهربائية للوحدة المتضررة.',
      'مراجعة سجلات الأخطاء ومطابقة إعدادات الشبكة مع المخطط الهندسي.',
      'إعادة تشغيل الجهاز والتحقق من استقرار البرنامج الثابت Firmware.',
    ];
  }

  Future<void> _showAiResolutionConfirmDialog(List<String> suggestions) async {
    int selectedRating = 5;
    final notesController = TextEditingController(
      text:
          'تم حل المشكلة فورياً باعتماد مقترح الذكاء الاصطناعي الأولي (AI First Responder)',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder: (ctx, setDialogState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: Row(
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      color: AppColors.emerald,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'اعتماد الحل وإغلاق التذكرة',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'هل تم حل العطل بنجاح باستخدام الخطوات المقترحة؟ سيتم تغيير حالة التذكرة إلى تم الحل (Resolved) وتسجيل مساهمة الذكاء الاصطناعي.',
                        style: GoogleFonts.cairo(fontSize: 12, height: 1.4),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'تقييمك لدقة المقترح الهندسي:',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          final star = index + 1;
                          return IconButton(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            iconSize: 28,
                            icon: Icon(
                              star <= selectedRating
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: Colors.amber,
                            ),
                            onPressed: () {
                              setDialogState(() => selectedRating = star);
                            },
                          );
                        }),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'ملاحظات إضافية حول الحل (اختياري):',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: notesController,
                        maxLines: 2,
                        style: GoogleFonts.cairo(fontSize: 12),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.inputBackground,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                              color: AppColors.cardBorder,
                            ),
                          ),
                          hintText:
                              'أي توضيحات هندسية لإضافتها لقاعدة المعرفة...',
                          hintStyle: GoogleFonts.cairo(fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(
                      'إلغاء',
                      style: GoogleFonts.cairo(color: AppColors.textMuted),
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: Text(
                      'اعتماد الحل وإغلاق التذكرة',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                  ),
                ],
              );
            },
          ),
    );

    if (confirmed == true && mounted) {
      final notesText = notesController.text.trim();
      await _updateStatus(4, notes: notesText);
      await _repo.submitAiFeedback(
        _currentTicket.id,
        rating: selectedRating,
        isHelpful: true,
        notes: notesText,
      );
      setState(() {
        _currentTicket = _currentTicket.copyWith(
          status: 4,
          isAiResolved: true,
          resolutionNotes: notesText,
        );
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.celebration_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '🎉 تم حل العطل بنجاح وتسجيل تقييمك لمقترح الذكاء الاصطناعي!',
                    style: GoogleFonts.cairo(),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    }
  }

  Widget _buildAiSuggestionsTopBanner() {
    final bool isResolved =
        _currentTicket.status == 4 ||
        _currentTicket.status == 5 ||
        _currentTicket.isAiResolved;
    final suggestions = _getEffectiveAiSuggestions();

    if (isResolved) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.emerald.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.emerald.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.emerald.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified_rounded,
                color: AppColors.emerald,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '✓ تم حل المشكلة واعتماد مقترح الذكاء الاصطناعي',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'تم إغلاق التذكرة بنجاح وتوثيق الحل المعتمد في منظومة MTI Knowledge Base.',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFF0284C7), width: 1.2),
      ),
      color: const Color(0xFF0369A1).withValues(alpha: 0.08),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0284C7).withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: Color(0xFF0284C7),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '💡 اقتراح الذكاء الاصطناعي لحل المشكلة فوراً (بناءً على الأعطال المماثلة)',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: const Color(0xFF0284C7),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0284C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'AI First Responder',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 9,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...suggestions.asMap().entries.map((e) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 18,
                      height: 18,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Color(0xFF0284C7),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        e.value,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                    ),
                    label: Text(
                      '✅ هذا الحل أصلح العطل',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                    onPressed:
                        () => _showAiResolutionConfirmDialog(suggestions),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0284C7),
                    side: const BorderSide(color: Color(0xFF0284C7)),
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 14),
                  label: Text(
                    'نسخ',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                  onPressed: () {
                    final text = suggestions
                        .asMap()
                        .entries
                        .map((e) => '${e.key + 1}. ${e.value}')
                        .join('\n');
                    Clipboard.setData(ClipboardData(text: text));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'تم نسخ الخطوات للحافظة 📋',
                          style: GoogleFonts.cairo(),
                        ),
                        backgroundColor: AppColors.emerald,
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // AI Auto-Suggestion Top Banner (Feature 2)
        _buildAiSuggestionsTopBanner(),

        // Subject card
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.cardBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'بيان المشكلة والعطل:',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _currentTicket.subject,
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (_currentTicket.description != null &&
                    _currentTicket.description!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _currentTicket.description!,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Metadata specs
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.cardBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _buildInfoRow(
                  'المشروع:',
                  _currentTicket.projectName ?? 'المشروع العام',
                  Icons.business_rounded,
                ),
                const Divider(height: 16, color: AppColors.cardBorder),
                _buildInfoRow(
                  'الموقع الميداني:',
                  _currentTicket.siteName ?? 'الموقع العام',
                  Icons.location_on_outlined,
                ),
                const Divider(height: 16, color: AppColors.cardBorder),
                _buildInfoRow(
                  'العميل المستفسر:',
                  _currentTicket.customerName ?? 'العميل المعتمد',
                  Icons.person_pin_circle_rounded,
                ),
                const Divider(height: 16, color: AppColors.cardBorder),
                _buildInfoRow(
                  'المهندس المسؤول:',
                  _currentTicket.assignedToUserName ?? 'لم يتم الإسناد بعد',
                  Icons.engineering_rounded,
                ),
                const Divider(height: 16, color: AppColors.cardBorder),
                _buildInfoRow(
                  'الأولوية:',
                  _currentTicket.priorityName,
                  Icons.flag_rounded,
                  textColor: _currentTicket.priorityColor,
                ),
                const Divider(height: 16, color: AppColors.cardBorder),
                _buildInfoRow(
                  'تاريخ فتح البلاغ:',
                  _formatDate(_currentTicket.createdAt),
                  Icons.calendar_today_rounded,
                ),
              ],
            ),
          ),
        ),

        // Resolution Notes (if any)
        if (_currentTicket.resolutionNotes != null &&
            _currentTicket.resolutionNotes!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.emerald.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.emerald.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.emerald,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'تقرير المعالجة المنفذة:',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.emerald,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _currentTicket.resolutionNotes!,
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMessagesTab() {
    final msgs = _currentTicket.messages;
    return Column(
      children: [
        Expanded(
          child:
              msgs.isEmpty
                  ? Center(
                    child: Text(
                      'لا توجد رسائل سابقة. يمكنك بدء المحادثة مع العميل والمهندسين أدناه.',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                  : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: msgs.length,
                    itemBuilder: (ctx, i) {
                      final m = msgs[i];
                      final isCust = m.isFromCustomer;
                      final isAi =
                          m.message.startsWith('🤖') ||
                          m.message.contains(
                            'رد ومقترحات أولية من المساعد الهندسي الذكي',
                          ) ||
                          m.senderRole == 'AI';
                      return Align(
                        alignment:
                            isCust
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.85,
                          ),
                          decoration: BoxDecoration(
                            color:
                                isAi
                                    ? const Color(0xFFF0FDF4)
                                    : (isCust
                                        ? AppColors.card
                                        : AppColors.primary.withValues(
                                          alpha: 0.15,
                                        )),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color:
                                  isAi
                                      ? const Color(0xFF10B981)
                                      : (isCust
                                          ? AppColors.cardBorder
                                          : AppColors.primary.withValues(
                                            alpha: 0.3,
                                          )),
                              width: isAi ? 1.5 : 1.0,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isAi) ...[
                                Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF0EA5E9,
                                    ).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(0xFF0EA5E9),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.psychology_rounded,
                                        size: 13,
                                        color: Color(0xFF0284C7),
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          '🤖 مقترحات الذكاء الاصطناعي الأولية - لحين رد المهندس',
                                          style: GoogleFonts.cairo(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF0284C7),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      isAi
                                          ? 'MTI AI First Responder'
                                          : m.senderName,
                                      style: GoogleFonts.cairo(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                        color:
                                            isAi
                                                ? const Color(0xFF059669)
                                                : (isCust
                                                    ? AppColors.secondary
                                                    : AppColors.primary),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _formatTime(m.createdAt),
                                    style: GoogleFonts.cairo(
                                      fontSize: 9,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                m.message,
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              if (m.attachments.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                ...m.attachments.map((att) {
                                  final isImg =
                                      (att.fileType ?? '').contains('image') ||
                                      att.fileName.endsWith('.jpg') ||
                                      att.fileName.endsWith('.png') ||
                                      att.fileName.endsWith('.jpeg');
                                  if (!isImg) {
                                    return InkWell(
                                      onTap: () async {
                                        if (att.fileUrl != null &&
                                            att.fileUrl!.isNotEmpty) {
                                          final uri = Uri.parse(att.fileUrl!);
                                          if (await canLaunchUrl(uri)) {
                                            await launchUrl(
                                              uri,
                                              mode:
                                                  LaunchMode
                                                      .externalApplication,
                                            );
                                          }
                                        }
                                      },
                                      child: Chip(
                                        avatar: const Icon(
                                          Icons.download_rounded,
                                          size: 14,
                                          color: AppColors.primary,
                                        ),
                                        label: Text(
                                          att.fileName,
                                          style: GoogleFonts.cairo(
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                  final isLocal =
                                      att.fileUrl != null &&
                                      File(att.fileUrl!).existsSync();
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: GestureDetector(
                                      onTap:
                                          () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder:
                                                  (_) => FullScreenImageViewer(
                                                    imageUrl:
                                                        isLocal
                                                            ? null
                                                            : att.fileUrl,
                                                    imagePath:
                                                        isLocal
                                                            ? att.fileUrl
                                                            : null,
                                                    title: att.fileName,
                                                  ),
                                            ),
                                          ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child:
                                            isLocal
                                                ? Image.file(
                                                  File(att.fileUrl!),
                                                  height: 160,
                                                  width: double.infinity,
                                                  fit: BoxFit.cover,
                                                )
                                                : CachedNetworkImage(
                                                  imageUrl: att.fileUrl ?? '',
                                                  httpHeaders:
                                                      StorageService
                                                          .authHeaders,
                                                  height: 160,
                                                  width: double.infinity,
                                                  fit: BoxFit.cover,
                                                  placeholder:
                                                      (ctx, url) => Container(
                                                        height: 160,
                                                        color: Colors.black12,
                                                        child: const Center(
                                                          child:
                                                              CircularProgressIndicator(
                                                                strokeWidth: 2,
                                                              ),
                                                        ),
                                                      ),
                                                  errorWidget:
                                                      (
                                                        ctx,
                                                        url,
                                                        error,
                                                      ) => Container(
                                                        height: 80,
                                                        color: Colors.black12,
                                                        child: const Center(
                                                          child: Icon(
                                                            Icons.broken_image,
                                                            color: Colors.grey,
                                                          ),
                                                        ),
                                                      ),
                                                ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
        ),
        // Send message input bar
        Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            color: AppColors.card,
            border: Border(top: BorderSide(color: AppColors.cardBorder)),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.add_a_photo_outlined,
                  color: AppColors.royalBlue,
                  size: 22,
                ),
                tooltip: 'إرفاق صورة معاينة ميدانية',
                onPressed:
                    _isSendingMessage ? null : _pickAndSendInspectionPhoto,
              ),
              Expanded(
                child: TextField(
                  controller: _messageController,
                  style: GoogleFonts.cairo(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'اكتب رداً أو توجيهاً فنياً للعميل...',
                    hintStyle: GoogleFonts.cairo(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon:
                    _isSendingMessage
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                        : const Icon(
                          Icons.send_rounded,
                          color: AppColors.primary,
                        ),
                onPressed: _isSendingMessage ? null : _sendMessage,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAttachmentsTab() {
    final atts = _currentTicket.attachments;
    if (atts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.attachment_rounded,
              size: 36,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 10),
            Text(
              'لا توجد صور أو ملفات مرفقة بهذا البلاغ',
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: atts.length,
      itemBuilder: (ctx, i) {
        final a = atts[i];
        final isImg =
            (a.fileType ?? '').contains('image') ||
            a.fileName.endsWith('.jpg') ||
            a.fileName.endsWith('.png');

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.cardBorder),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
              child: Icon(
                isImg ? Icons.image_rounded : Icons.description_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            title: Text(
              a.fileName,
              style: GoogleFonts.cairo(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              a.fileSize != null
                  ? '${(a.fileSize! / 1024).toStringAsFixed(1)} KB'
                  : 'مرفق ميداني',
              style: GoogleFonts.cairo(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
            onTap: () async {
              if (isImg && a.fileUrl != null && a.fileUrl!.isNotEmpty) {
                final isLocal = File(a.fileUrl!).existsSync();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => FullScreenImageViewer(
                          imageUrl: isLocal ? null : a.fileUrl,
                          imagePath: isLocal ? a.fileUrl : null,
                          title: a.fileName,
                        ),
                  ),
                );
              } else if (a.fileUrl != null && a.fileUrl!.isNotEmpty) {
                final uri = Uri.parse(a.fileUrl!);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                } else {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'تعذر فتح الرابط المباشر للملف',
                          style: GoogleFonts.cairo(),
                        ),
                        backgroundColor: AppColors.rose,
                      ),
                    );
                  }
                }
              }
            },
            trailing: IconButton(
              icon: Icon(
                isImg ? Icons.fullscreen_rounded : Icons.download_rounded,
                color: AppColors.primary,
              ),
              onPressed: () async {
                if (isImg && a.fileUrl != null && a.fileUrl!.isNotEmpty) {
                  final isLocal = File(a.fileUrl!).existsSync();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (_) => FullScreenImageViewer(
                            imageUrl: isLocal ? null : a.fileUrl,
                            imagePath: isLocal ? a.fileUrl : null,
                            title: a.fileName,
                          ),
                    ),
                  );
                } else if (a.fileUrl != null && a.fileUrl!.isNotEmpty) {
                  final uri = Uri.parse(a.fileUrl!);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } else {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'تعذر تحميل الملف: ',
                            style: GoogleFonts.cairo(),
                          ),
                          backgroundColor: AppColors.rose,
                        ),
                      );
                    }
                  }
                }
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(
    String label,
    String value,
    IconData icon, {
    Color? textColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: textColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '--';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
