import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/network/signalr_service.dart';
import '../../../core/services/media_service.dart';
import '../../../core/storage/storage_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../home/presentation/main_navigation_screen.dart';
import '../data/ticket_model.dart';
import '../data/ticket_repository.dart';
import 'ticket_details_bottom_sheet.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TicketRepository _repo = TicketRepository();
  final StorageService _storage = StorageService();
  final TextEditingController _searchController = TextEditingController();

  List<TicketModel> _tickets = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _currentUserId;

  // Advanced Filters
  int? _filterStatus;
  int? _filterPriority;
  String? _filterProjectId;
  bool? _filterUnassignedOnly;
  DateTime? _fromDate;
  DateTime? _toDate;

  StreamSubscription? _ticketSignalRSub;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _loadCurrentUserAndTickets();

    // Subscribe to realtime Ticket events from SignalR Hub
    _ticketSignalRSub = SignalRService().onTicketUpdated.listen((_) {
      _loadTickets();
    });
  }

  @override
  void dispose() {
    _ticketSignalRSub?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUserAndTickets() async {
    final user = await _storage.getUser();
    if (user != null && mounted) {
      _currentUserId = user['id']?.toString() ?? user['userId']?.toString();
    }
    await _loadTickets();
  }

  Future<void> _loadTickets() async {
    setState(() => _isLoading = true);
    final tickets = await _repo.fetchTickets(
      searchTerm: _searchQuery.isNotEmpty ? _searchQuery : null,
      status: _filterStatus,
      priority: _filterPriority,
      projectId: _filterProjectId,
      unassignedOnly: _filterUnassignedOnly,
      fromDate: _fromDate?.toIso8601String().split('T').first,
      toDate: _toDate?.toIso8601String().split('T').first,
    );
    if (mounted) {
      setState(() {
        _tickets = tickets;
        _isLoading = false;
      });
    }
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (ctx) => StatefulBuilder(
            builder: (modalCtx, setModalState) {
              return Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'الفلاتر المتقدمة للتذاكر (Admin / PM)',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _filterStatus = null;
                              _filterPriority = null;
                              _filterProjectId = null;
                              _filterUnassignedOnly = null;
                              _fromDate = null;
                              _toDate = null;
                            });
                            Navigator.pop(modalCtx);
                            _loadTickets();
                          },
                          child: Text(
                            'إعادة ضبط',
                            style: GoogleFonts.cairo(
                              color: AppColors.rose,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: AppColors.cardBorder),
                    const SizedBox(height: 8),

                    // Priority Filter
                    Text(
                      'حسب درجة الأولوية:',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        _buildFilterChoiceChip(
                          'الكل',
                          _filterPriority == null,
                          () {
                            setModalState(() => _filterPriority = null);
                          },
                        ),
                        _buildFilterChoiceChip(
                          'عاجل وطارئ',
                          _filterPriority == 3,
                          () {
                            setModalState(() => _filterPriority = 3);
                          },
                          color: AppColors.rose,
                        ),
                        _buildFilterChoiceChip(
                          'مرتفعة',
                          _filterPriority == 2,
                          () {
                            setModalState(() => _filterPriority = 2);
                          },
                          color: AppColors.primary,
                        ),
                        _buildFilterChoiceChip(
                          'متوسطة',
                          _filterPriority == 1,
                          () {
                            setModalState(() => _filterPriority = 1);
                          },
                          color: AppColors.secondary,
                        ),
                        _buildFilterChoiceChip(
                          'منخفضة',
                          _filterPriority == 0,
                          () {
                            setModalState(() => _filterPriority = 0);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Status Filter
                    Text(
                      'حسب حالة التذكرة:',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        _buildFilterChoiceChip(
                          'الكل',
                          _filterStatus == null,
                          () {
                            setModalState(() => _filterStatus = null);
                          },
                        ),
                        _buildFilterChoiceChip(
                          'مفتوحة',
                          _filterStatus == 0,
                          () {
                            setModalState(() => _filterStatus = 0);
                          },
                        ),
                        _buildFilterChoiceChip(
                          'قيد المعالجة',
                          _filterStatus == 2,
                          () {
                            setModalState(() => _filterStatus = 2);
                          },
                          color: const Color(0xFFF59E0B),
                        ),
                        _buildFilterChoiceChip(
                          'تم الحل',
                          _filterStatus == 4,
                          () {
                            setModalState(() => _filterStatus = 4);
                          },
                          color: AppColors.emerald,
                        ),
                        _buildFilterChoiceChip('مغلقة', _filterStatus == 5, () {
                          setModalState(() => _filterStatus = 5);
                        }),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Apply button
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        setState(() {});
                        Navigator.pop(modalCtx);
                        _loadTickets();
                      },
                      child: Text(
                        'تطبيق الفلاتر',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
    );
  }

  Widget _buildFilterChoiceChip(
    String label,
    bool isSelected,
    VoidCallback onSelected, {
    Color? color,
  }) {
    final effectiveColor = color ?? AppColors.primary;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: effectiveColor.withValues(alpha: 0.2),
      backgroundColor: AppColors.background,
      labelStyle: GoogleFonts.cairo(
        fontSize: 11,
        color: isSelected ? effectiveColor : AppColors.textPrimary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? effectiveColor : AppColors.cardBorder,
      ),
      onSelected: (_) => onSelected(),
    );
  }

  void _showNewTicketModal() {
    final formKey = GlobalKey<FormState>();
    final subjectController = TextEditingController();
    final descController = TextEditingController();
    final projectController = TextEditingController(
      text: 'مشروع العاصمة الإدارية R7',
    );
    final siteController = TextEditingController(
      text: 'بوابة الحراسة المركزية',
    );
    int priority = 2; // High
    String category = 'CCTV Cameras';
    List<String> mediaIds = [];
    bool isUploading = false;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (modalContext) => StatefulBuilder(
            builder: (ctx, setModalState) {
              return Padding(
                padding: EdgeInsets.only(
                  left: 18,
                  right: 18,
                  top: 12,
                  bottom: MediaQuery.of(modalContext).viewInsets.bottom + 24,
                ),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 44,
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
                                color: AppColors.primary.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.confirmation_number_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'فتح تذكرة وبلاغ عطل جديد',
                                    style: GoogleFonts.cairo(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'سيتم إشعار المهندس المسؤول ومدير المشروع فورياً عبر الإشعارات',
                                    style: GoogleFonts.cairo(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                color: AppColors.textMuted,
                              ),
                              onPressed: () => Navigator.pop(modalContext),
                            ),
                          ],
                        ),
                        const Divider(color: AppColors.cardBorder),
                        const SizedBox(height: 10),

                        // Subject
                        TextFormField(
                          controller: subjectController,
                          style: GoogleFonts.cairo(fontSize: 13),
                          decoration: InputDecoration(
                            labelText: 'عنوان البلاغ أو العطل *',
                            hintText:
                                'مثال: انقطاع البث عن كاميرات البوابة 3 و 4',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            prefixIcon: const Icon(
                              Icons.title_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                          validator:
                              (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'يرجى كتابة عنوان التذكرة'
                                      : null,
                        ),
                        const SizedBox(height: 12),

                        // Category
                        DropdownButtonFormField<String>(
                          value: category,
                          isExpanded: true,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            labelText: 'تصنيف النظام الأمني',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            prefixIcon: const Icon(
                              Icons.category_rounded,
                              color: AppColors.secondary,
                              size: 20,
                            ),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'CCTV Cameras',
                              child: Text(
                                'كاميرات مراقبة (CCTV)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'NVR & Storage',
                              child: Text(
                                'أجهزة تسجيل NVR وسيرفرات التخزين',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Access Control',
                              child: Text(
                                'أنظمة التحكم بالدخول والأبواب',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Networking',
                              child: Text(
                                'سويتشات وبنية تحتية شبكية',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'VMS Software',
                              child: Text(
                                'برمجيات إدارة الفيديو VMS',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Maintenance',
                              child: Text(
                                'صيانة دورية وقائية',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(() => category = val);
                            }
                          },
                        ),
                        const SizedBox(height: 12),

                        // Priority
                        Text(
                          'درجة الأهمية والأولوية:',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _buildPriorityChip(
                              'عاجل وطارئ',
                              3,
                              priority == 3,
                              AppColors.rose,
                              () => setModalState(() => priority = 3),
                            ),
                            const SizedBox(width: 6),
                            _buildPriorityChip(
                              'مرتفعة',
                              2,
                              priority == 2,
                              const Color(0xFFF97316),
                              () => setModalState(() => priority = 2),
                            ),
                            const SizedBox(width: 6),
                            _buildPriorityChip(
                              'متوسطة',
                              1,
                              priority == 1,
                              AppColors.secondary,
                              () => setModalState(() => priority = 1),
                            ),
                            const SizedBox(width: 6),
                            _buildPriorityChip(
                              'منخفضة',
                              0,
                              priority == 0,
                              AppColors.textMuted,
                              () => setModalState(() => priority = 0),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Project & site
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: projectController,
                                style: GoogleFonts.cairo(fontSize: 12),
                                decoration: InputDecoration(
                                  labelText: 'المشروع',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                controller: siteController,
                                style: GoogleFonts.cairo(fontSize: 12),
                                decoration: InputDecoration(
                                  labelText: 'الموقع الميداني',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Description
                        TextFormField(
                          controller: descController,
                          maxLines: 2,
                          style: GoogleFonts.cairo(fontSize: 13),
                          decoration: InputDecoration(
                            labelText: 'الوصف وملاحظات العطل (اختياري)',
                            hintText:
                                'أعراض المشكلة، رقم الكاميرا أو رقم اللوحة...',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            prefixIcon: const Icon(
                              Icons.notes_rounded,
                              color: AppColors.textMuted,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Photo attachment
                        InkWell(
                          onTap:
                              isUploading
                                  ? null
                                  : () async {
                                    final picker = ImagePicker();
                                    final photo = await picker.pickImage(
                                      source: ImageSource.camera,
                                      imageQuality: 80,
                                    );
                                    if (photo != null) {
                                      setModalState(() => isUploading = true);
                                      try {
                                        final bytes = await photo.readAsBytes();
                                        final id = await MediaService()
                                            .uploadFile(
                                              fileBytes: bytes,
                                              fileName: photo.name,
                                              entityType: 'Ticket',
                                            );
                                        if (id != null) {
                                          setModalState(() => mediaIds.add(id));
                                        }
                                      } catch (_) {}
                                      setModalState(() => isUploading = false);
                                    }
                                  },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 14,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  mediaIds.isNotEmpty
                                      ? AppColors.emerald.withValues(alpha: 0.1)
                                      : AppColors.card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color:
                                    mediaIds.isNotEmpty
                                        ? AppColors.emerald
                                        : AppColors.cardBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (isUploading) ...[
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'جاري رفع صورة العطل لسحابة B2...',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ] else ...[
                                  Icon(
                                    mediaIds.isNotEmpty
                                        ? Icons.check_circle_rounded
                                        : Icons.add_a_photo_rounded,
                                    size: 18,
                                    color:
                                        mediaIds.isNotEmpty
                                            ? AppColors.emerald
                                            : AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    mediaIds.isNotEmpty
                                        ? 'تم إرفاق ${mediaIds.length} صورة بنجاح ✓'
                                        : 'تصوير العطل الميداني بالكاميرا',
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color:
                                          mediaIds.isNotEmpty
                                              ? AppColors.emerald
                                              : AppColors.primary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Submit
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed:
                              isSaving
                                  ? null
                                  : () async {
                                    if (formKey.currentState?.validate() ??
                                        false) {
                                      final messenger = ScaffoldMessenger.of(
                                        context,
                                      );
                                      final navigator = Navigator.of(
                                        modalContext,
                                      );
                                      setModalState(() => isSaving = true);

                                      await _repo.createTicket(
                                        subject: subjectController.text.trim(),
                                        category: category,
                                        priority: priority,
                                        description: descController.text.trim(),
                                        projectId:
                                            projectController.text.trim(),
                                        siteId: siteController.text.trim(),
                                        attachmentMediaIds: mediaIds,
                                      );

                                      await _loadTickets();

                                      if (mounted) {
                                        navigator.pop();
                                        messenger.showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'تم تسجيل التذكرة بنجاح وإرسال إشعار فوري للمهندس المسؤول 🚀',
                                            ),
                                            backgroundColor: AppColors.emerald,
                                          ),
                                        );
                                      }
                                    }
                                  },
                          child:
                              isSaving
                                  ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                  : Text(
                                    'إرسال التذكرة للمهندس المسؤول',
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
    );
  }

  Widget _buildPriorityChip(
    String label,
    int value,
    bool selected,
    Color color,
    VoidCallback onSelect,
  ) {
    return Expanded(
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.18) : AppColors.card,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: selected ? color : AppColors.cardBorder),
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                fontSize: 10,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                color: selected ? color : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Counts
    final totalCount = _tickets.length;
    final myAssignedCount =
        _tickets
            .where(
              (t) =>
                  _currentUserId != null &&
                  t.assignedToUserId == _currentUserId,
            )
            .length;
    final inProgressCount = _tickets.where((t) => t.status == 2).length;
    final unassignedCount =
        _tickets
            .where(
              (t) => t.assignedToUserId == null || t.assignedToUserId!.isEmpty,
            )
            .length;
    final resolvedCount =
        _tickets.where((t) => t.status == 4 || t.status == 5).length;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'العودة للرئيسية',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              MainNavigationScreen.onSwitchTab?.call(0);
            }
          },
        ),
        title: Text(
          'تذاكر الدعم وبلاغات الأعطال',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'فلاتر متقدمة',
            icon: const Icon(Icons.filter_list_rounded),
            onPressed: _showFilterBottomSheet,
          ),
          const HelpAppBarAction(topicId: 'tickets_overview'),
          IconButton(
            tooltip: 'تحديث التذاكر',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadTickets,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelStyle: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          tabs: [
            Tab(text: 'جميع التذاكر ($totalCount)'),
            Tab(text: 'مسندة إليّ ($myAssignedCount)'),
            Tab(text: 'قيد المعالجة ($inProgressCount)'),
            Tab(text: 'غير مسندة ($unassignedCount)'),
            Tab(text: 'تم الحل ($resolvedCount)'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'tickets_create_fab',
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_task_rounded, size: 20),
        label: Text(
          'فتح تذكرة عطل',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        onPressed: _showNewTicketModal,
      ),
      body:
          _isLoading
              ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
              : Column(
                children: [
                  // Search Bar
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                    color: AppColors.surface,
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: GoogleFonts.cairo(fontSize: 13),
                        onChanged: (val) {
                          setState(
                            () => _searchQuery = val.trim().toLowerCase(),
                          );
                        },
                        onSubmitted: (_) => _loadTickets(),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          hintText:
                              'بحث شامل (رقم التذكرة، العطل، المشروع، العميل، المهندس)...',
                          hintStyle: GoogleFonts.cairo(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          suffixIcon:
                              _searchQuery.isNotEmpty
                                  ? IconButton(
                                    icon: const Icon(
                                      Icons.clear_rounded,
                                      size: 16,
                                      color: AppColors.textMuted,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                      _loadTickets();
                                    },
                                  )
                                  : null,
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),

                  // Active Filters Chip Row (if any)
                  if (_filterStatus != null || _filterPriority != null) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Text(
                              'فلاتر مفعلة:',
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (_filterStatus != null)
                              Chip(
                                label: Text(
                                  'الحالة: $_filterStatus',
                                  style: GoogleFonts.cairo(fontSize: 10),
                                ),
                                onDeleted: () {
                                  setState(() => _filterStatus = null);
                                  _loadTickets();
                                },
                              ),
                            const SizedBox(width: 6),
                            if (_filterPriority != null)
                              Chip(
                                label: Text(
                                  'الأولوية: $_filterPriority',
                                  style: GoogleFonts.cairo(fontSize: 10),
                                ),
                                onDeleted: () {
                                  setState(() => _filterPriority = null);
                                  _loadTickets();
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Tickets Lists View
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildTicketsList(null), // All
                        _buildTicketsList('my_assigned'), // My Assigned
                        _buildTicketsList('in_progress'), // In Progress
                        _buildTicketsList('unassigned'), // Unassigned
                        _buildTicketsList('resolved'), // Resolved
                      ],
                    ),
                  ),
                ],
              ),
    );
  }

  Widget _buildTicketsList(String? mode) {
    final filtered =
        _tickets.where((t) {
          if (mode == 'my_assigned') {
            if (_currentUserId != null &&
                t.assignedToUserId != _currentUserId) {
              // If assigned to current user or sample matching
              if (t.assignedToUserName?.contains('عبد الحميد') != true) {
                return false;
              }
            }
          } else if (mode == 'in_progress') {
            if (t.status != 2) return false;
          } else if (mode == 'unassigned') {
            if (t.assignedToUserId != null && t.assignedToUserId!.isNotEmpty) {
              return false;
            }
          } else if (mode == 'resolved') {
            if (t.status != 4 && t.status != 5) return false;
          }

          if (_searchQuery.isNotEmpty) {
            final subj = t.subject.toLowerCase();
            final num = t.ticketNumber.toLowerCase();
            final proj = (t.projectName ?? '').toLowerCase();
            final site = (t.siteName ?? '').toLowerCase();
            final cust = (t.customerName ?? '').toLowerCase();
            final eng = (t.assignedToUserName ?? '').toLowerCase();
            return subj.contains(_searchQuery) ||
                num.contains(_searchQuery) ||
                proj.contains(_searchQuery) ||
                site.contains(_searchQuery) ||
                cust.contains(_searchQuery) ||
                eng.contains(_searchQuery);
          }
          return true;
        }).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: const Icon(
                  Icons.assignment_turned_in_outlined,
                  size: 36,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'لا توجد تذاكر تطابق هذا التصنيف',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'يمكنك فتح تذكرة جديدة بنقرة واحدة بالأسفل',
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadTickets,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 80),
        itemCount: filtered.length,
        itemBuilder: (context, idx) {
          final t = filtered[idx];

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color:
                    t.priority == 3
                        ? AppColors.rose.withValues(alpha: 0.6)
                        : AppColors.cardBorder,
                width: t.priority == 3 ? 1.5 : 1.0,
              ),
            ),
            child: InkWell(
              onTap: () {
                TicketDetailsBottomSheet.show(
                  context,
                  ticket: t,
                  onTicketUpdated: _loadTickets,
                );
              },
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top: Code + Priority + Status
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: t.statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.confirmation_number_rounded,
                            color: t.statusColor,
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.ticketNumber,
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                t.category ?? 'أنظمة أمنية',
                                style: GoogleFonts.cairo(
                                  fontSize: 10,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: t.priorityColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            t.priorityName,
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: t.priorityColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: t.statusColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            t.statusName,
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: t.statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Subject
                    Text(
                      t.subject,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Project & Site
                    Row(
                      children: [
                        const Icon(
                          Icons.business_rounded,
                          size: 13,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${t.projectName ?? 'المشروع العام'} • ${t.siteName ?? 'الموقع الميداني'}',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),

                    // Customer & Engineer
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (t.customerName != null) ...[
                          const Icon(
                            Icons.person_outline_rounded,
                            size: 13,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'العميل: ${t.customerName}',
                              style: GoogleFonts.cairo(
                                fontSize: 10,
                                color: AppColors.textMuted,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        if (t.assignedToUserName != null) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.engineering_rounded,
                            size: 13,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            t.assignedToUserName!,
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ] else ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.rose.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'غير مسندة بعد',
                              style: GoogleFonts.cairo(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: AppColors.rose,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
