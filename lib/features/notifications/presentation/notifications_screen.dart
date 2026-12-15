import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_helper.dart';
import '../../home/presentation/main_navigation_screen.dart';
import '../data/notification_model.dart';
import '../logic/notifications_cubit.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isSendingTestPush = false;
  String _selectedFilter = 'All'; // 'All', 'Unread', 'Tasks', 'Approvals'

  @override
  void initState() {
    super.initState();
    context.read<NotificationsCubit>().loadNotifications();
  }

  Future<void> _triggerTestPush() async {
    setState(() => _isSendingTestPush = true);
    final ok = await NotificationService().sendTestPush();
    if (mounted) {
      setState(() => _isSendingTestPush = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'تم إرسال إشعار تجريبي من الخادم عبر Firebase FCM بنجاح 🚀'
                : 'فشل إرسال الإشعار الاختباري من الخادم',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: ok ? AppColors.emerald : AppColors.rose,
        ),
      );
    }
  }

  void _navigateToNotificationSource(AppNotificationModel notif) {
    final entityType = (notif.entityType ?? '').trim().toLowerCase();
    final typeLower = notif.type.trim().toLowerCase();
    final combined =
        '$entityType $typeLower ${notif.title} ${notif.body}'.toLowerCase();

    int targetTab = 0;

    // Backend 2026-12-14 & 2026-12-15: Route precisely by entityType + type
    if (typeLower == 'approvalrequested' ||
        typeLower == 'overtimesubmitted' ||
        typeLower == 'expensesubmitted') {
      targetTab = 2; // Approvals Center
    } else if (entityType == 'overtimerequest') {
      targetTab = 17; // Attendance & Overtime
    } else if (entityType == 'projectexpense') {
      targetTab = 10; // Accounting & Expenses
    } else if (entityType == 'attendancesheet' ||
        typeLower.contains('attendancesheet')) {
      targetTab = 17; // Attendance Sheets
    } else if (entityType == 'dailysitereport') {
      targetTab = 5; // Daily Reports
    } else if (entityType == 'document') {
      targetTab = 8; // Documents
    } else if (combined.contains('chat') ||
        combined.contains('message') ||
        combined.contains('conversation') ||
        combined.contains('رسالة') ||
        combined.contains('محادثة') ||
        combined.contains('شات')) {
      targetTab = 11; // Conversations
    } else if (combined.contains('ticket') ||
        combined.contains('بلاغ') ||
        combined.contains('عطل') ||
        combined.contains('تذكرة')) {
      targetTab = 16; // Tickets
    } else if (combined.contains('task') ||
        combined.contains('مهم') ||
        combined.contains('تكليف')) {
      targetTab = 6; // Tasks
    } else if (combined.contains('approval') ||
        combined.contains('اعتماد') ||
        combined.contains('موافق')) {
      targetTab = 2; // Approvals Center
    } else if (combined.contains('report') || combined.contains('تقرير')) {
      targetTab = 5; // Daily Reports
    } else if (combined.contains('attendance') ||
        combined.contains('overtime') ||
        combined.contains('حضور') ||
        combined.contains('إضافي') ||
        combined.contains('انصراف')) {
      targetTab = 17; // Attendance
    } else if (combined.contains('expense') ||
        combined.contains('invoice') ||
        combined.contains('مصروف') ||
        combined.contains('مستخلص') ||
        combined.contains('فاتور')) {
      targetTab = 10; // Accounting
    } else if (combined.contains('material') ||
        combined.contains('supply') ||
        combined.contains('توريد') ||
        combined.contains('مواد')) {
      targetTab = 9; // Materials
    } else if (combined.contains('drawing') ||
        combined.contains('boq') ||
        combined.contains('مكتب فني') ||
        combined.contains('مقايس')) {
      targetTab = 7; // Technical Office
    } else if (combined.contains('document') ||
        combined.contains('مستند') ||
        combined.contains('مخطط')) {
      targetTab = 8; // Documents
    } else if (combined.contains('site') || combined.contains('موقع')) {
      targetTab = 4; // Sites
    } else if (combined.contains('project') || combined.contains('مشروع')) {
      targetTab = 3; // Projects
    }

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    MainNavigationScreen.onSwitchTab?.call(targetTab);
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(
              'مسح جميع الإشعارات',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            content: Text(
              'هل تريد مسح جميع الإشعارات من القائمة؟',
              style: GoogleFonts.cairo(fontSize: 13.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  'مسح الكل',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
    );
    if (confirmed == true && mounted) {
      await context.read<NotificationsCubit>().clearAllNotifications();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.currentTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: IconThemeData(color: AppColors.textPrimary),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          toolbarHeight: 60,
          leadingWidth: 54,
          titleSpacing: 4,
          leading: const MtiBackButton(),
          title: const MtiAppBarTitle('الإشعارات والتنبيهات'),
          actions: [
            Center(
              child: MtiHeaderIconButton(
                icon: Icons.done_all_rounded,
                iconColor: AppColors.primaryText,
                tooltip: 'تحديد الكل كمقروء',
                onPressed:
                    () => context.read<NotificationsCubit>().markAllAsRead(),
              ),
            ),
            const SizedBox(width: 6),
            Center(
              child: MtiHeaderIconButton(
                icon: Icons.delete_sweep_outlined,
                iconColor: AppColors.accent,
                tooltip: 'مسح جميع الإشعارات',
                onPressed: _confirmClearAll,
              ),
            ),
            const SizedBox(width: 6),
            Center(
              child: MtiHeaderIconButton(
                icon: Icons.send_to_mobile_rounded,
                tooltip: 'اختبار إشعار فوري',
                onPressed: _isSendingTestPush ? null : _triggerTestPush,
                child:
                    _isSendingTestPush
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                        : null,
              ),
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: CorporateGlassBackground(
          child: RefreshIndicator(
        onRefresh: () => context.read<NotificationsCubit>().loadNotifications(),
        color: AppColors.primary,
        backgroundColor: AppColors.surface,
        child: BlocBuilder<NotificationsCubit, NotificationsState>(
          builder: (context, state) {
            if (state is NotificationsLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (state is NotificationsError) {
              return LayoutBuilder(
                builder:
                    (context, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.notifications_off_outlined,
                                size: 48,
                                color: AppColors.rose,
                              ),
                              const SizedBox(height: 12),
                              Text(state.message, style: GoogleFonts.cairo()),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed:
                                    () =>
                                        context
                                            .read<NotificationsCubit>()
                                            .loadNotifications(),
                                child: Text(
                                  'إعادة المحاولة',
                                  style: GoogleFonts.cairo(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              );
            }

            if (state is NotificationsLoaded) {
              final allNotifs = state.notifications;
              final unreadCount = allNotifs.where((n) => !n.isRead).length;

              final filtered =
                  allNotifs.where((n) {
                    if (_selectedFilter == 'Unread') return !n.isRead;
                    if (_selectedFilter == 'Tasks') {
                      final t = n.type.toLowerCase();
                      return t.contains('task') ||
                          t.contains('ticket') ||
                          t.contains('مهم');
                    }
                    if (_selectedFilter == 'Approvals') {
                      final t = n.type.toLowerCase();
                      return t.contains('approval') ||
                          t.contains('report') ||
                          t.contains('اعتماد');
                    }
                    return true;
                  }).toList();

              return Column(
                children: [
                  // Filter bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('الكل (${allNotifs.length})', 'All'),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            'غير مقروءة ($unreadCount)',
                            'Unread',
                          ),
                          const SizedBox(width: 8),
                          _buildFilterChip('المهام والبلاغات', 'Tasks'),
                          const SizedBox(width: 8),
                          _buildFilterChip('الاعتمادات', 'Approvals'),
                        ],
                      ),
                    ),
                  ),

                  // Notifications List
                  Expanded(
                    child:
                        filtered.isEmpty
                            ? LayoutBuilder(
                              builder:
                                  (
                                    context,
                                    constraints,
                                  ) => SingleChildScrollView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minHeight: constraints.maxHeight,
                                      ),
                                      child: Center(
                                        child: Padding(
                                          padding: const EdgeInsets.all(32),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(
                                                  20,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.card,
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  border: Border.all(
                                                    color: AppColors.cardBorder,
                                                  ),
                                                ),
                                                child: Icon(
                                                  Icons
                                                      .notifications_none_rounded,
                                                  size: 46,
                                                  color: AppColors.primaryText,
                                                ),
                                              ),
                                              const SizedBox(height: 18),
                                              Text(
                                                _selectedFilter == 'Unread'
                                                    ? 'لا توجد إشعارات غير مقروءة'
                                                    : 'لا توجد إشعارات مسجلة حالياً',
                                                style: GoogleFonts.cairo(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                'كافة تنبيهات المهام وبلاغات الأعطال والاعتمادات تظهر هنا لحظياً.',
                                                textAlign: TextAlign.center,
                                                style: GoogleFonts.cairo(
                                                  fontSize: 12,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                            )
                            : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) {
                                final notif = filtered[index];
                                return _buildNotificationCard(notif);
                              },
                            ),
                  ),
                ],
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      showCheckmark: false,
      selectedColor: AppColors.chipActive,
      backgroundColor: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      labelStyle: GoogleFonts.cairo(
        fontSize: 13,
        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
        color: isSelected ? Colors.white : AppColors.tabText,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: isSelected ? AppColors.chipActive : AppColors.outline,
          width: 1.5,
        ),
      ),
      onSelected: (_) => setState(() => _selectedFilter = value),
    );
  }

  Widget _buildNotificationCard(AppNotificationModel notif) {
    final lower = '${notif.entityType ?? ''} ${notif.type}'.toLowerCase();
    final isTaskOverdue = lower.contains('overdue');
    final isTicket = lower.contains('ticket');
    final isApproval = lower.contains('approval');
    final isChat =
        lower.contains('chat') ||
        lower.contains('message') ||
        lower.contains('conversation');

    Color iconBgColor;
    IconData iconData;
    if (isTaskOverdue) {
      iconBgColor = AppColors.accent;
      iconData = Icons.warning_amber_rounded;
    } else if (isChat) {
      iconBgColor = AppColors.emerald;
      iconData = Icons.chat_bubble_rounded;
    } else if (isTicket) {
      iconBgColor = AppColors.primary;
      iconData = Icons.confirmation_number_rounded;
    } else if (isApproval) {
      iconBgColor = AppColors.amber;
      iconData = Icons.rate_review_rounded;
    } else {
      iconBgColor = AppColors.primary;
      iconData = Icons.notifications_active_rounded;
    }

    return Dismissible(
      key: ValueKey('notif_${notif.id}'),
      direction: DismissDirection.horizontal,
      onDismissed: (_) {
        context.read<NotificationsCubit>().deleteNotification(notif.id);
      },
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.delete_outline_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              'مسح الإشعار',
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: AlignmentDirectional.centerEnd,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'مسح الإشعار',
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.delete_outline_rounded, color: Colors.white),
          ],
        ),
      ),
      child: MtiCard(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        borderColor: notif.isRead ? AppColors.cardBorder : AppColors.primary,
        onTap: () {
          if (!notif.isRead) {
            context.read<NotificationsCubit>().markAsRead(notif.id);
          }
          _navigateToNotificationSource(notif);
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBgColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(iconData, color: iconBgColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          notif.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontWeight:
                                notif.isRead
                                    ? FontWeight.w700
                                    : FontWeight.w800,
                            fontSize: 13.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (!notif.isRead) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(top: 5),
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notif.body,
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (notif.createdAt != null &&
                          DateHelper.formatConversationTime(
                            notif.createdAt,
                          ).isNotEmpty)
                        Text(
                          DateHelper.formatConversationTime(notif.createdAt),
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                      Text(
                        'فتح المصدر ←',
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
