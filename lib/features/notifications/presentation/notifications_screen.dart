import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/notification_service.dart';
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
          ),
          backgroundColor: ok ? AppColors.emerald : AppColors.rose,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'مركز الإشعارات والتنبيهات',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'اختبار إشعار فوري (FCM Test)',
            onPressed: _isSendingTestPush ? null : _triggerTestPush,
            icon: _isSendingTestPush
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_to_mobile_rounded,
                    color: AppColors.secondary),
          ),
          TextButton.icon(
            onPressed: () =>
                context.read<NotificationsCubit>().markAllAsRead(),
            icon: const Icon(Icons.done_all, size: 18),
            label: Text(
              'تحديد الكل كمقروء',
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            context.read<NotificationsCubit>().loadNotifications(),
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
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.notifications_off_outlined,
                              size: 48, color: AppColors.rose),
                          const SizedBox(height: 12),
                          Text(state.message, style: GoogleFonts.cairo()),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => context
                                .read<NotificationsCubit>()
                                .loadNotifications(),
                            child: Text('إعادة المحاولة',
                                style: GoogleFonts.cairo()),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            if (state is NotificationsLoaded) {
              final notifs = state.notifications;

              if (notifs.isEmpty) {
                return LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: AppColors.cardBorder),
                                ),
                                child: const Icon(
                                  Icons.notifications_none_rounded,
                                  size: 48,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                'لا توجد إشعارات جديدة حالياً',
                                style: GoogleFonts.cairo(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'كافة تنبيهات المهام والتقارير والاعتمادات الإدارية تظهر هنا لحظياً.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.cairo(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }

              return ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                itemCount: notifs.length,
                itemBuilder: (context, index) {
                  final notif = notifs[index];
                  return _buildNotificationCard(notif);
                },
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildNotificationCard(AppNotificationModel notif) {
    final isTaskOverdue = notif.type.toLowerCase().contains('overdue');

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: notif.isRead ? AppColors.card : AppColors.surface,
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: isTaskOverdue
              ? AppColors.rose.withValues(alpha: 0.15)
              : AppColors.primary.withValues(alpha: 0.15),
          child: Icon(
            isTaskOverdue
                ? Icons.warning_amber_rounded
                : Icons.notifications_active_rounded,
            color: isTaskOverdue ? AppColors.rose : AppColors.primary,
            size: 22,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                notif.title,
                style: GoogleFonts.cairo(
                  fontWeight:
                      notif.isRead ? FontWeight.normal : FontWeight.bold,
                  fontSize: 14,
                  color: notif.isRead
                      ? AppColors.textPrimary
                      : Colors.white,
                ),
              ),
            ),
            if (!notif.isRead)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              notif.body,
              style: GoogleFonts.cairo(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            if (notif.createdAt != null &&
                DateHelper.formatConversationTime(notif.createdAt).isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                DateHelper.formatConversationTime(notif.createdAt),
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
        onTap: () {
          if (!notif.isRead) {
            context.read<NotificationsCubit>().markAsRead(notif.id);
          }
        },
      ),
    );
  }
}
