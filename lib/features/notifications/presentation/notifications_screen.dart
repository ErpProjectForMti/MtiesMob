import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_helper.dart';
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

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.brandNavy,
          iconTheme: const IconThemeData(color: AppColors.brandNavy),
          actionsIconTheme: const IconThemeData(color: AppColors.primary),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'مركز الإشعارات والتنبيهات',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: AppColors.brandNavy,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: AppColors.neonBlue.withValues(alpha: 0.45),
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'اختبار إشعار فوري (FCM Test)',
              onPressed: _isSendingTestPush ? null : _triggerTestPush,
              icon:
                  _isSendingTestPush
                      ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                      : const Icon(
                        Icons.send_to_mobile_rounded,
                        color: AppColors.primary,
                      ),
            ),
            TextButton.icon(
              onPressed: () => context.read<NotificationsCubit>().markAllAsRead(),
              icon: const Icon(Icons.done_all, size: 18, color: AppColors.primary),
              label: Text(
                'تحديد الكل',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const HelpAppBarAction(topicId: 'notifications_overview'),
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
                              const Icon(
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
                                                child: const Icon(
                                                  Icons
                                                      .notifications_none_rounded,
                                                  size: 46,
                                                  color: AppColors.royalBlue,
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
      selectedColor: AppColors.royalBlue,
      backgroundColor: Colors.white.withValues(alpha: 0.8),
      labelStyle: GoogleFonts.cairo(
        fontSize: 11,
        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
        color: isSelected ? Colors.white : const Color(0xFF475569),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isSelected ? AppColors.royalBlue : const Color(0xFFCBD5E1),
          width: 1.2,
        ),
      ),
      onSelected: (_) => setState(() => _selectedFilter = value),
    );
  }

  Widget _buildNotificationCard(AppNotificationModel notif) {
    final isTaskOverdue = notif.type.toLowerCase().contains('overdue');
    final isTicket = notif.type.toLowerCase().contains('ticket');
    final isApproval = notif.type.toLowerCase().contains('approval');

    Color iconBgColor;
    IconData iconData;
    if (isTaskOverdue) {
      iconBgColor = AppColors.rose;
      iconData = Icons.warning_amber_rounded;
    } else if (isTicket) {
      iconBgColor = AppColors.primary;
      iconData = Icons.confirmation_number_rounded;
    } else if (isApproval) {
      iconBgColor = AppColors.secondary;
      iconData = Icons.rate_review_rounded;
    } else {
      iconBgColor = AppColors.teal;
      iconData = Icons.notifications_active_rounded;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: notif.isRead
          ? Colors.white.withValues(alpha: 0.78)
          : Colors.white.withValues(alpha: 0.92),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: notif.isRead
              ? Colors.white.withValues(alpha: 0.9)
              : AppColors.royalBlue.withValues(alpha: 0.45),
          width: notif.isRead ? 1.2 : 1.5,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          if (!notif.isRead) {
            context.read<NotificationsCubit>().markAsRead(notif.id);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: iconBgColor.withValues(alpha: 0.15),
                child: Icon(iconData, color: iconBgColor, size: 18),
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
                                      ? FontWeight.w600
                                      : FontWeight.bold,
                              fontSize: 13,
                              color:
                                  notif.isRead
                                      ? const Color(0xFF334155)
                                      : const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        if (!notif.isRead) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 8,
                            height: 8,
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
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                    if (notif.createdAt != null &&
                        DateHelper.formatConversationTime(
                          notif.createdAt,
                        ).isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        DateHelper.formatConversationTime(notif.createdAt),
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
