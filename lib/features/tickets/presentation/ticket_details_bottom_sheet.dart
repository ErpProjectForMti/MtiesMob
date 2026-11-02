import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../data/ticket_model.dart';
import '../data/ticket_repository.dart';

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
    final engineers = [
      {'id': 'eng-01', 'name': 'م. عبد الحميد اسماعيل (مهندس الموقع)'},
      {'id': 'eng-02', 'name': 'م. خالد جمال (مهندس النظم والشبكات)'},
      {'id': 'eng-03', 'name': 'م. أحمد محمود (مدير مشروعات CCTV)'},
      {'id': 'eng-04', 'name': 'م. حسام الدين (مدير العمليات والصيانة)'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (ctx) => Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'إعادة إسناد التذكرة لمهندس آخر',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                ...engineers.map(
                  (eng) => ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primary.withValues(
                        alpha: 0.15,
                      ),
                      child: const Icon(
                        Icons.person_outline_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      eng['name']!,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_left_rounded,
                      color: AppColors.textMuted,
                    ),
                    onTap: () async {
                      Navigator.pop(ctx);
                      final success = await _repo.reassignTicket(
                        _currentTicket.id,
                        newEngineerUserId: eng['id']!,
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
                                'تم إسناد التذكرة إلى: ${eng['name']} وإرسال إشعار فوري 🚀',
                                style: GoogleFonts.cairo(),
                              ),
                              backgroundColor: AppColors.emerald,
                            ),
                          );
                        }
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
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

  @override
  Widget build(BuildContext context) {
    return Container(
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
                    children: [
                      Text(
                        _currentTicket.ticketNumber,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _currentTicket.statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _currentTicket.statusName,
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _currentTicket.statusColor,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textMuted,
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
            child: Row(
              children: [
                if (_currentTicket.status == 0 ||
                    _currentTicket.status == 1) ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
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
                  ),
                  const SizedBox(width: 8),
                ] else if (_currentTicket.status == 2) ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emerald,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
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
                  ),
                  const SizedBox(width: 8),
                ] else if (_currentTicket.status == 4) ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.textMuted,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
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
                  ),
                  const SizedBox(width: 8),
                ],
                // Admin / Reassign Button
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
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
              ],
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
                text: 'التفاصيل والموقع',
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
    );
  }

  Widget _buildDetailsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
                      return Align(
                        alignment:
                            isCust
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.78,
                          ),
                          decoration: BoxDecoration(
                            color:
                                isCust
                                    ? AppColors.card
                                    : AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color:
                                  isCust
                                      ? AppColors.cardBorder
                                      : AppColors.primary.withValues(
                                        alpha: 0.3,
                                      ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    m.senderName,
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                      color:
                                          isCust
                                              ? AppColors.secondary
                                              : AppColors.primary,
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
                                  color: AppColors.textPrimary,
                                ),
                              ),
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
            trailing: IconButton(
              icon: const Icon(
                Icons.download_rounded,
                color: AppColors.primary,
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'جاري فتح / تحميل المرفق: ${a.fileName}',
                      style: GoogleFonts.cairo(),
                    ),
                    backgroundColor: AppColors.card,
                  ),
                );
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
        const Spacer(),
        Text(
          value,
          style: GoogleFonts.cairo(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: textColor ?? AppColors.textPrimary,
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
