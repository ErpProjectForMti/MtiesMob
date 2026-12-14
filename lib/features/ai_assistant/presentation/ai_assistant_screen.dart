import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../auth/logic/auth_cubit.dart';
import '../data/ai_models.dart';
import '../logic/ai_chat_cubit.dart';
import '../logic/ai_chat_state.dart';
import 'ai_usage_screen.dart';
import 'knowledge_contribution_screen.dart';
import '../services/ai_document_export_service.dart';
import '../services/ai_security_guard.dart';
import 'widgets/ai_typing_indicator.dart';
import 'widgets/ai_generating_image_card.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/widgets/fullscreen_image_viewer.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/storage/storage_service.dart';
import '../services/ai_access_manager.dart';
import '../../home/presentation/main_navigation_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../attendance/logic/attendance_cubit.dart';
import '../../attendance/presentation/attendance_screen.dart';
import '../../daily_reports/presentation/create_report_screen.dart';
import '../../tasks/presentation/tasks_screen.dart';
import '../../tickets/presentation/tickets_screen.dart';
import '../../sync/data/offline_sync_service.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String _selectedCategory = 'CCTV';
  final List<String> _categories = [
    'CCTV',
    'NVR/DVR',
    'VMS',
    'Access Control',
    'Network',
    'Server',
    'Storage',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthCubit>().currentUser;
      context.read<AiChatCubit>().init(user);
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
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

  Future<void> _pickImages() async {
    final pending = context.read<AiChatCubit>().state.pendingAttachments;
    final imagesCount =
        pending
            .where(
              (a) => [
                'jpg',
                'jpeg',
                'png',
                'webp',
                'heic',
              ].contains(a.extension.toLowerCase()),
            )
            .length;
    final remainingSlots = 5 - imagesCount;

    if (remainingSlots <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'الحد الأقصى هو 5 صور لكل رسالة',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.orange.shade800,
        ),
      );
      return;
    }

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
                    'اختيار مصدر الصورة للذكاء الاصطناعي',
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
                      'التقاط بالكاميرا (موقع العمل)',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'التقاط صورة حية للمعدات أو المشكلة الهندسية',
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
                      'اختيار من المعرض (صور متعددة)',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'اختيار صورة أو عدة صور سابقة من الهاتف',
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
      if (source == ImageSource.camera) {
        final pickedFile = await picker.pickImage(source: ImageSource.camera);
        if (pickedFile != null && mounted) {
          await context.read<AiChatCubit>().uploadAttachments([
            File(pickedFile.path),
          ]);
        }
      } else {
        final pickedFiles = await picker.pickMultiImage();
        if (pickedFiles.isNotEmpty && mounted) {
          final files =
              pickedFiles
                  .take(remainingSlots)
                  .map((x) => File(x.path))
                  .toList();
          await context.read<AiChatCubit>().uploadAttachments(files);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر اختيار الصور: $e', style: GoogleFonts.cairo()),
          ),
        );
      }
    }
  }

  Future<void> _pickDocs() async {
    final pending = context.read<AiChatCubit>().state.pendingAttachments;
    final docsCount =
        pending
            .where(
              (a) =>
                  ![
                    'jpg',
                    'jpeg',
                    'png',
                    'webp',
                    'heic',
                    'gif',
                  ].contains(a.extension.toLowerCase()),
            )
            .length;
    final remainingSlots = 5 - docsCount;

    if (remainingSlots <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'الحد الأقصى هو 5 مستندات لكل رسالة',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.orange.shade800,
        ),
      );
      return;
    }

    try {
      final result = await FilePicker.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'doc',
          'docx',
          'xls',
          'xlsx',
          'txt',
          'ppt',
          'pptx',
          'csv',
          'dwg',
        ],
      );

      if (result != null && mounted) {
        final List<File> files = [];
        for (final pf in result.files.take(remainingSlots)) {
          if (pf.path != null && pf.path!.isNotEmpty) {
            files.add(File(pf.path!));
          } else if (pf.bytes != null) {
            final tempDir = await getTemporaryDirectory();
            final f = File('${tempDir.path}/${pf.name}');
            await f.writeAsBytes(pf.bytes!);
            files.add(f);
          }
        }
        if (files.isNotEmpty && mounted) {
          await context.read<AiChatCubit>().uploadAttachments(files);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تعذر اختيار المستندات: $e',
              style: GoogleFonts.cairo(),
            ),
          ),
        );
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _inputController.text.trim();
    if (text.isNotEmpty && AiSecurityGuard.containsSensitiveKeywords(text)) {
      final bool? proceed = await showDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.rose, width: 1.5),
              ),
              title: Row(
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    color: AppColors.rose,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'تنبيه أمان MTI المؤسسي',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.rose,
                    ),
                  ),
                ],
              ),
              content: Text(
                AiSecurityGuard.localWarningMessage,
                style: GoogleFonts.cairo(
                  fontSize: 12.5,
                  height: 1.5,
                  color: const Color(0xFF334155),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(
                    'إلغاء وتعديل النص',
                    style: GoogleFonts.cairo(color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
      );
      if (proceed != true) return;
      if (!mounted) return;
    }
    if (text.isEmpty &&
        context.read<AiChatCubit>().state.pendingAttachments.isEmpty) {
      return;
    }

    _inputController.clear();
    context.read<AiChatCubit>().sendMessage(text, category: _selectedCategory);
    _scrollToBottom();
  }

  void _showQuotaExceededDialog(AiChatState state) {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  color: AppColors.rose,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'الحصة اليومية مستهلكة',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.errorMessage ??
                      'عفواً، لقد تجاوزت الحصة اليومية المخصصة لك من الذكاء الاصطناعي (50,000 توكن).\n\n'
                          'سيتم تجديد رصيدك تلقائياً خلال ${state.dailyResetHoursRemaining} ساعة دون أي تكلفة مالية.',
                  style: GoogleFonts.cairo(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'الخدمة مجانية تماماً لكافة مهندسي وفنيي MTI وتتجدد الحصص دورياً.',
                          style: GoogleFonts.cairo(
                            color: AppColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  'حسناً، فهمت',
                  style: GoogleFonts.cairo(color: AppColors.primary),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AiUsageScreen()),
                  );
                },
                child: Text(
                  'عرض التفاصيل',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AiChatCubit, AiChatState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!, style: GoogleFonts.cairo()),
              backgroundColor: AppColors.rose,
              duration: const Duration(seconds: 4),
            ),
          );
          if (!AiAccessManager.isAiFeatureVisible) {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              MainNavigationScreen.onSwitchTab?.call(0);
            }
          }
        }
        if (state.isStreaming || state.isLoading) {
          _scrollToBottom();
        }
      },
      builder: (context, state) {
        if (!AiAccessManager.isAiFeatureVisible) {
          return Theme(
            data: AppTheme.lightTheme,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.white.withValues(alpha: 0.75),
                elevation: 0,
                scrolledUnderElevation: 0,
                surfaceTintColor: Colors.transparent,
                title: Text(
                  'المساعد الذكي (MTI Intelligence)',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                    fontSize: 16,
                  ),
                ),
                centerTitle: true,
              ),
              body: CorporateGlassBackground(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryDark.withValues(
                              alpha: 0.08,
                            ),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.rose.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.lock_person_rounded,
                              color: AppColors.rose,
                              size: 54,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'الصلاحية غير مفعلة',
                            style: GoogleFonts.cairo(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'منظومة الذكاء الاصطناعي معطلة حالياً لحسابك أو على مستوى الشركة.\nيرجى التواصل مع إدارة النظام في لوحة التحكم لتفعيل الصلاحية.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              color: const Color(0xFF475569),
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.royalBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.arrow_back_rounded),
                            label: Text(
                              'العودة للرئيسية',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onPressed: () {
                              if (Navigator.canPop(context)) {
                                Navigator.pop(context);
                              } else {
                                MainNavigationScreen.onSwitchTab?.call(0);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return Theme(
          data: AppTheme.lightTheme,
          child: Scaffold(
            key: _scaffoldKey,
            backgroundColor: Colors.transparent,
            drawer: _buildConversationsDrawer(state),
            appBar: _buildAppBar(state),
            body: CorporateGlassBackground(
              child: Column(
                children: [
                  _buildQuotaHeaderBar(state),
                  if (state.quotaWarning != null)
                    _buildQuotaWarningBanner(state.quotaWarning!),
                  _buildCategorySelector(),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                  Expanded(
                    child:
                        state.messages.isEmpty && !state.isLoading
                            ? _buildEmptyState()
                            : _buildMessagesList(state),
                  ),
                  if (state.pendingAttachments.isNotEmpty)
                    _buildPendingAttachmentsBar(state),
                  _buildInputComposer(state),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(AiChatState state) {
    return AppBar(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textPrimary,
      iconTheme: const IconThemeData(color: AppColors.textPrimary),
      actionsIconTheme: const IconThemeData(color: AppColors.textPrimary),
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 64,
      leading: IconButton(
        icon: const Icon(Icons.history_rounded, color: AppColors.textPrimary),
        tooltip: 'المحادثات السابقة',
        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.royalBlue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.psychology_rounded,
              color: AppColors.royalBlue,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'MTI Intelligence 2.0',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  state.currentConversation?.title ??
                      'استشارات وحلول هندسية فورية',
                  style: GoogleFonts.cairo(
                    color: const Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(
            Icons.pie_chart_outline_rounded,
            color: AppColors.secondary,
          ),
          tooltip: 'الحصص والاستهلاك',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AiUsageScreen()),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.school_outlined, color: AppColors.emerald),
          tooltip: 'مساهمة معرفية',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const KnowledgeContributionScreen(),
              ),
            );
          },
        ),
        IconButton(
          icon: const Icon(
            Icons.add_comment_rounded,
            color: AppColors.royalBlue,
          ),
          tooltip: 'محادثة جديدة',
          onPressed: () {
            context.read<AiChatCubit>().startNewConversation(
              title: 'محادثة هندسية جديدة',
              category: _selectedCategory,
            );
          },
        ),
        const HelpAppBarAction(topicId: 'ai_assistant_overview'),
      ],
    );
  }

  Widget _buildQuotaHeaderBar(AiChatState state) {
    if (state.quota == null) return const SizedBox.shrink();

    if (state.quota?.isUnlimited == true) {
      return InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AiUsageScreen()),
          );
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.emerald.withValues(alpha: 0.12),
            border: Border(
              bottom: BorderSide(color: Colors.white.withValues(alpha: 0.85)),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.verified_rounded,
                color: AppColors.emerald,
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'حساب غير محدود (VIP / Admin) 👑 • بدون قيود على التوكنز',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.emerald,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 10,
                color: Color(0xFF64748B),
              ),
            ],
          ),
        ),
      );
    }

    final remaining = state.dailyTokensRemaining;
    final limit = state.dailyTokenLimit;
    final hours = state.dailyResetHoursRemaining;
    final ratio =
        limit > 0 ? ((limit - remaining) / limit).clamp(0.0, 1.0) : 0.0;
    final numberFmt = NumberFormat('#,###');

    Color statusColor;
    if (ratio >= 0.9 || state.isDailyQuotaExceeded) {
      statusColor = AppColors.rose;
    } else if (ratio >= 0.7) {
      statusColor = Colors.orange;
    } else {
      statusColor = AppColors.emerald;
    }

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AiUsageScreen()),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.65),
          border: Border(
            bottom: BorderSide(color: Colors.white.withValues(alpha: 0.85)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    state.isDailyQuotaExceeded
                        ? 'تم استهلاك الحصة اليومية بالكامل • يتجدد بعد $hours س'
                        : '${numberFmt.format(remaining)} توكن متبقي • يتجدد خلال $hours س',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color:
                          state.isDailyQuotaExceeded
                              ? AppColors.rose
                              : const Color(0xFF0F172A),
                    ),
                  ),
                ),
                Text(
                  '${(ratio * 100).toInt()}% مستهلك',
                  style: GoogleFonts.cairo(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 10,
                  color: Color(0xFF64748B),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 5,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversationsDrawer(AiChatState state) {
    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.psychology_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'سجل المحادثات الهندسية',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.add_circle_outline_rounded,
                      color: AppColors.primary,
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      context.read<AiChatCubit>().startNewConversation(
                        title: 'محادثة جديدة',
                        category: _selectedCategory,
                      );
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child:
                  state.conversations.isEmpty
                      ? Center(
                        child: Text(
                          'لا توجد محادثات سابقة',
                          style: GoogleFonts.cairo(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                      )
                      : RefreshIndicator(
                        color: AppColors.royalBlue,
                        backgroundColor: Colors.white,
                        onRefresh: () async {
                          final user = context.read<AuthCubit>().currentUser;
                          await context.read<AiChatCubit>().init(user);
                        },
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: state.conversations.length,
                          separatorBuilder:
                              (_, __) => const Divider(
                                height: 1,
                                color: AppColors.cardBorder,
                              ),
                          itemBuilder: (ctx, idx) {
                            final conv = state.conversations[idx];
                            final isSelected =
                                conv.id == state.currentConversation?.id;
                            return Dismissible(
                              key: ValueKey(conv.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                color: AppColors.rose,
                                child: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              confirmDismiss: (direction) async {
                                return await _showDeleteConversationDialog(
                                  conv,
                                );
                              },
                              onDismissed: (direction) {
                                context.read<AiChatCubit>().deleteConversation(
                                  conv.id,
                                );
                              },
                              child: ListTile(
                                selected: isSelected,
                                selectedTileColor: AppColors.primary.withValues(
                                  alpha: 0.1,
                                ),
                                leading: Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  color:
                                      isSelected
                                          ? AppColors.primary
                                          : AppColors.textMuted,
                                  size: 18,
                                ),
                                title: Text(
                                  conv.title,
                                  style: GoogleFonts.cairo(
                                    color:
                                        isSelected
                                            ? AppColors.primary
                                            : AppColors.textPrimary,
                                    fontWeight:
                                        isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  conv.category,
                                  style: GoogleFonts.cairo(
                                    color: AppColors.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      DateFormat(
                                        'MM/dd',
                                      ).format(conv.createdAt),
                                      style: GoogleFonts.cairo(
                                        color: AppColors.textMuted,
                                        fontSize: 10,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 16,
                                        color: AppColors.textMuted,
                                      ),
                                      tooltip: 'حذف المحادثة',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () async {
                                        final confirmed =
                                            await _showDeleteConversationDialog(
                                              conv,
                                            );
                                        if (confirmed == true && mounted) {
                                          context
                                              .read<AiChatCubit>()
                                              .deleteConversation(conv.id);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  Navigator.pop(context);
                                  context
                                      .read<AiChatCubit>()
                                      .switchConversation(conv);
                                },
                              ),
                            );
                          },
                        ),
                      ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _showDeleteConversationDialog(AiConversationModel conv) {
    return showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.rose,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  'حذف المحادثة',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            content: Text(
              'هل أنت متأكد من حذف محادثة "${conv.title}" نهائياً من السيرفر؟\nلا يمكن استرجاع الرسائل بعد الحذف.',
              style: GoogleFonts.cairo(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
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
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.rose,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  'تأكيد الحذف',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );
  }

  Widget _buildQuotaWarningBanner(String warning) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.rose.withValues(alpha: 0.15),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.rose,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              warning,
              style: GoogleFonts.cairo(
                color: AppColors.rose,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySelector() {
    return Container(
      height: 48,
      color: Colors.white.withValues(alpha: 0.55),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, idx) {
          final cat = _categories[idx];
          final isSelected = cat == _selectedCategory;
          return FilterChip(
            label: Text(cat),
            selected: isSelected,
            labelStyle: GoogleFonts.cairo(
              color: isSelected ? Colors.white : const Color(0xFF334155),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              fontSize: 11,
            ),
            backgroundColor: Colors.white.withValues(alpha: 0.8),
            selectedColor: AppColors.royalBlue,
            showCheckmark: false,
            side: BorderSide(
              color:
                  isSelected
                      ? AppColors.royalBlue
                      : Colors.white.withValues(alpha: 0.9),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onSelected: (val) {
              setState(() => _selectedCategory = cat);
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    final suggestions = [
      'فحص انقطاع بث كاميرات IP وسويتشات PoE',
      'إجراءات فحص مصفوفة RAID في أجهزة NVR والتسجيل',
      'تشخيص أعطال كاميرات قراءة اللوحات ARH / LPR',
      'ضبط إعدادات مسار RTSP وبروتوكول ضغط H.265+',
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.royalBlue.withValues(alpha: 0.3),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.psychology_rounded,
              size: 54,
              color: AppColors.royalBlue,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'مرحباً بك في MTI Intelligence 2.0',
            style: GoogleFonts.cairo(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'مساعدك الهندسي الذكي المدرب على المعايير القياسية لشركة MTI لحل أعطال الأنظمة الأمنية والشبكات ومحطات المراقبة مع توثيق المصادر المعتمدة.',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 12,
              color: const Color(0xFF475569),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'استفسارات فنية شائعة:',
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF334155),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ...suggestions.map((prompt) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () {
                  _inputController.text = prompt;
                  _sendMessage();
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryDark.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lightbulb_outline_rounded,
                        color: AppColors.royalBlue,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          prompt,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Color(0xFF64748B),
                        size: 12,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMessagesList(AiChatState state) {
    return RefreshIndicator(
      color: AppColors.royalBlue,
      backgroundColor: Colors.white,
      onRefresh: () async {
        final conv = state.currentConversation;
        if (conv != null) {
          await context.read<AiChatCubit>().selectConversation(conv);
        } else {
          final user = context.read<AuthCubit>().currentUser;
          await context.read<AiChatCubit>().init(user);
        }
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount:
            state.messages.length +
            ((state.isLoading ||
                        state.isGenerating ||
                        state.isUploadingAttachment) &&
                    !state.isStreaming
                ? 1
                : 0),
        itemBuilder: (ctx, idx) {
          if (idx == state.messages.length) {
            if (state.isUploadingAttachment) {
              return _buildLoadingBubble(state);
            }
            final isImage = state.isGeneratingImage;
            return Align(
              alignment: Alignment.centerRight,
              child: AiGeneratingImageCard(
                message:
                    isImage
                        ? "جاري معالجة وتعديل الصورة بالذكاء الاصطناعي..."
                        : "جاري تحليل الاستفسار وإعداد الرد الهندسي...",
              ),
            );
          }
          final msg = state.messages[idx];
          return _buildMessageItem(msg);
        },
      ),
    );
  }

  Widget _buildLoadingBubble(AiChatState state) {
    return Align(
      alignment: Alignment.centerRight,
      child: AiTypingIndicator(
        isUploading: state.isUploadingAttachment,
        uploadStatus: state.attachmentUploadProgress,
      ),
    );
  }

  Widget _buildMessageItem(AiMessageModel msg) {
    final isUser = msg.role == 'user';
    final isAssistant = !isUser;

    return Align(
      alignment: isUser ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.90,
        ),
        decoration: BoxDecoration(
          color: isUser ? null : Colors.white.withValues(alpha: 0.88),
          gradient:
              isUser
                  ? const LinearGradient(
                    colors: [AppColors.royalBlue, Color(0xFF1E40AF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                  : null,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomRight: Radius.circular(isUser ? 16 : 4),
            bottomLeft: Radius.circular(isUser ? 4 : 16),
          ),
          border: Border.all(
            color:
                isUser
                    ? Colors.transparent
                    : Colors.white.withValues(alpha: 0.95),
          ),
          boxShadow: [
            BoxShadow(
              color:
                  isUser
                      ? AppColors.royalBlue.withValues(alpha: 0.22)
                      : AppColors.primaryDark.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isAssistant) _buildResponseBadge(msg),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (msg.replyToContent != null &&
                      msg.replyToContent!.isNotEmpty) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color:
                            isUser
                                ? Colors.white.withValues(alpha: 0.15)
                                : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border(
                          right: BorderSide(
                            color:
                                isUser ? Colors.white70 : AppColors.royalBlue,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.reply_rounded,
                            size: 13,
                            color:
                                isUser ? Colors.white70 : AppColors.royalBlue,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              msg.replyToContent!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                                color:
                                    isUser
                                        ? Colors.white70
                                        : const Color(0xFF475569),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  // 1. User & Assistant Images display inside bubble
                  if (msg.localImagePath != null &&
                      msg.localImagePath!.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GestureDetector(
                        onTap:
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => FullScreenImageViewer(
                                      imagePath: msg.localImagePath,
                                      title:
                                          isUser
                                              ? 'صورتك المرفقة'
                                              : 'صورة المساعد الذكي',
                                    ),
                              ),
                            ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child:
                              File(msg.localImagePath!).existsSync()
                                  ? Image.file(
                                    File(msg.localImagePath!),
                                    height: 200,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  )
                                  : Container(
                                    height: 120,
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
                  ] else if (msg.imageAttachments.isNotEmpty) ...[
                    ...msg.imageAttachments.map((imgAtt) {
                      final directUrl = imgAtt.effectiveUrl;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GestureDetector(
                          onTap:
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (_) => FullScreenImageViewer(
                                        imageUrl: directUrl,
                                        title: imgAtt.fileName,
                                        fileName: imgAtt.fileName,
                                      ),
                                ),
                              ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: CachedNetworkImage(
                              imageUrl: directUrl,
                              httpHeaders: StorageService.authHeaders,
                              height: 200,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              placeholder:
                                  (ctx, url) => Container(
                                    height: 200,
                                    color: Colors.black12,
                                    child: const Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                              errorWidget:
                                  (ctx, url, error) => Container(
                                    height: 120,
                                    color: Colors.black12,
                                    padding: const EdgeInsets.all(12),
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.broken_image,
                                            color: Colors.grey,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'تعذر تحميل الصورة (${imgAtt.fileName})',
                                            style: GoogleFonts.cairo(
                                              fontSize: 11,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                  // 2. Markdown text body with Markdown images support (Cleaned from raw SVG & duplicate images)
                  if (msg.displayContent.isNotEmpty)
                    MarkdownBody(
                      data: msg.displayContent.replaceAll('\t', ' | '),
                      selectable: true,
                      sizedImageBuilder: (config) {
                        final rawUri = config.uri.toString();
                        final effectiveUri =
                            rawUri.startsWith('http')
                                ? rawUri
                                : '${ApiConstants.baseUrl}${rawUri.startsWith('/') ? '' : '/'}$rawUri';
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: GestureDetector(
                            onTap:
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (_) => FullScreenImageViewer(
                                          imageUrl: effectiveUri,
                                          title:
                                              config.alt ??
                                              config.title ??
                                              'صورة المساعد الذكي',
                                        ),
                                  ),
                                ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: CachedNetworkImage(
                                imageUrl: effectiveUri,
                                httpHeaders: StorageService.authHeaders,
                                width: config.width,
                                height: config.height,
                                fit: BoxFit.cover,
                                placeholder:
                                    (ctx, url) => Container(
                                      height: config.height ?? 200,
                                      color: Colors.black12,
                                      child: const Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ),
                                errorWidget:
                                    (ctx, url, error) => Container(
                                      height: 100,
                                      color: Colors.black12,
                                      padding: const EdgeInsets.all(8),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.broken_image,
                                            color: Colors.grey,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'تعذر تحميل الصورة',
                                            style: GoogleFonts.cairo(
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                              ),
                            ),
                          ),
                        );
                      },
                      styleSheet: MarkdownStyleSheet(
                        p: GoogleFonts.cairo(
                          color:
                              isUser ? Colors.white : const Color(0xFF0F172A),
                          fontSize: 13,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                        ),
                        h1: GoogleFonts.cairo(
                          color: isUser ? Colors.white : AppColors.royalBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        h2: GoogleFonts.cairo(
                          color: isUser ? Colors.white : AppColors.royalBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                        h3: GoogleFonts.cairo(
                          color: isUser ? Colors.white : AppColors.royalBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        h4: GoogleFonts.cairo(
                          color:
                              isUser ? Colors.white : const Color(0xFF0F172A),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        strong: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          color:
                              isUser ? Colors.white : const Color(0xFF0F172A),
                        ),
                        tableHead: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isUser ? Colors.white : AppColors.royalBlue,
                        ),
                        tableBody: GoogleFonts.cairo(
                          fontSize: 12,
                          color:
                              isUser ? Colors.white70 : const Color(0xFF334155),
                        ),
                        tableBorder: TableBorder.all(
                          color:
                              isUser ? Colors.white24 : const Color(0xFFCBD5E1),
                          width: 0.8,
                        ),
                        tableColumnWidth: const IntrinsicColumnWidth(),
                        tableCellsPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        code: GoogleFonts.firaCode(
                          color:
                              isUser ? Colors.white : const Color(0xFF0F172A),
                          backgroundColor:
                              isUser
                                  ? Colors.white.withValues(alpha: 0.2)
                                  : const Color(0xFFE2E8F0),
                          fontSize: 12,
                        ),
                        codeblockDecoration: BoxDecoration(
                          color:
                              isUser
                                  ? Colors.black.withValues(alpha: 0.2)
                                  : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color:
                                isUser
                                    ? Colors.white.withValues(alpha: 0.2)
                                    : const Color(0xFFCBD5E1),
                          ),
                        ),
                        listBullet: GoogleFonts.cairo(
                          color: isUser ? Colors.white : AppColors.royalBlue,
                        ),
                        blockquote: GoogleFonts.cairo(
                          color:
                              isUser ? Colors.white70 : const Color(0xFF334155),
                          fontStyle: FontStyle.italic,
                        ),
                        blockquoteDecoration: BoxDecoration(
                          color:
                              isUser
                                  ? Colors.white.withValues(alpha: 0.1)
                                  : Colors.white.withValues(alpha: 0.7),
                          border: Border(
                            right: BorderSide(
                              color:
                                  isUser ? Colors.white : AppColors.royalBlue,
                              width: 4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (msg.attachments.where((a) => !a.isImage).isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildMessageAttachments(
                      msg.attachments.where((a) => !a.isImage).toList(),
                    ),
                  ],
                  if (isAssistant && msg.citations.isNotEmpty) ...[
                    Divider(
                      height: 20,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                    _buildCitationsSection(msg.citations),
                  ] else if (isAssistant && msg.references.isNotEmpty) ...[
                    Divider(
                      height: 20,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                    _buildSourceReferencesSection(msg.references),
                  ],
                  if (isAssistant &&
                      (msg.hasAction ||
                          _detectInferredAction(msg) != null)) ...[
                    const SizedBox(height: 10),
                    _buildAiActionCard(
                      msg.hasAction
                          ? msg
                          : msg.copyWith(
                            actionPayload: {
                              'action': _detectInferredAction(msg)!,
                              'data': <String, dynamic>{},
                            },
                          ),
                    ),
                  ],
                ],
              ),
            ),
            if (isAssistant) _buildMessageActions(msg),
            if (isUser) _buildUserMessageActions(msg),
          ],
        ),
      ),
    );
  }

  Widget _buildResponseBadge(AiMessageModel msg) {
    if (msg.isSecurityRestricted) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.red.shade900.withValues(alpha: 0.2),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          border: const Border(
            bottom: BorderSide(color: Colors.redAccent, width: 1.5),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.gpp_bad_rounded,
              color: Colors.redAccent,
              size: 16,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'حظر أمني - تم تقييد الإجراء بناءً على سياسة الصلاحيات والأدوار',
                style: GoogleFonts.cairo(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final bool isSecurityAlert =
        msg.content.contains(
          'تنبيه أمني - سياسة الخصوصية وحماية بيانات شركة MTI',
        ) ||
        msg.content.contains('سياسة أمان MTI') ||
        msg.content.contains('تنبيه أمني');
    if (isSecurityAlert) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF2A1215),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          border: const Border(
            bottom: BorderSide(color: Colors.redAccent, width: 1.5),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.shield_outlined,
              color: Colors.redAccent,
              size: 16,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'سياسة الأمان والسرية المؤسسية لشركة MTI',
                style: GoogleFonts.cairo(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final bool isVerified = msg.isHumanVerified;
    final Color badgeColor = isVerified ? AppColors.emerald : Colors.orange;
    final String badgeLabel =
        isVerified
            ? '✓ حل فني معتمد من MTI'
            : '⚠ اقتراح صادر عن الذكاء الاصطناعي';
    final IconData badgeIcon =
        isVerified ? Icons.verified_rounded : Icons.auto_awesome_rounded;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.12),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        border: Border(
          bottom: BorderSide(color: badgeColor.withValues(alpha: 0.25)),
        ),
      ),
      child: Row(
        children: [
          Icon(badgeIcon, color: badgeColor, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              badgeLabel,
              style: GoogleFonts.cairo(
                color: badgeColor,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
          if (msg.isKnowledgeGrounded) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.teal.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.menu_book_rounded,
                    color: AppColors.teal,
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'قاعدة المعرفة MTI',
                    style: GoogleFonts.cairo(
                      color: AppColors.teal,
                      fontWeight: FontWeight.bold,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWebGroundingCitationCard(AiCitation cite) {
    final target = cite.targetUrl;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0284C7).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF0284C7).withValues(alpha: 0.35),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () async {
            if (target.isNotEmpty) {
              final uri = Uri.tryParse(target);
              if (uri != null && await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0284C7).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.language_rounded,
                        color: Color(0xFF0284C7),
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        cite.title.isNotEmpty
                            ? cite.title
                            : 'مصدر ويب حي (Google Grounding)',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          fontSize: 11,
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
                        color: const Color(0xFF0284C7).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.open_in_new_rounded,
                            color: Color(0xFF0284C7),
                            size: 10,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'المصدر',
                            style: GoogleFonts.cairo(
                              color: const Color(0xFF0284C7),
                              fontWeight: FontWeight.bold,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (cite.snippet.isNotEmpty &&
                    !cite.snippet.startsWith('http')) ...[
                  const SizedBox(height: 6),
                  Text(
                    cite.snippet,
                    style: GoogleFonts.cairo(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      height: 1.4,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (target.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.link_rounded,
                        size: 11,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          target,
                          style: GoogleFonts.cairo(
                            color: const Color(0xFF0284C7),
                            fontSize: 9,
                            decoration: TextDecoration.underline,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _detectInferredAction(AiMessageModel msg) {
    if (msg.hasAction) return msg.action;
    final text = msg.content;
    if (text.contains('تسجيل الانصراف') ||
        text.contains('تسجيل انصراف') ||
        text.contains('حساب ساعات العمل') ||
        text.contains('ساعات عملك اليوم') ||
        text.contains('تأكيد الانصراف')) {
      return 'ATTENDANCE_CHECKOUT';
    }
    if (text.contains('تسجيل الحضور') ||
        text.contains('تسجيل حضور') ||
        text.contains('حضورك اليوم') ||
        text.contains('بدء الدوام')) {
      return 'ATTENDANCE_CHECKIN';
    }
    if (text.contains('إنشاء تقرير يومي') || text.contains('رفع تقرير')) {
      return 'CREATE_DAILY_REPORT';
    }
    return null;
  }

  Widget _buildAiActionCard(AiMessageModel msg) {
    final rawAction = msg.action ?? '';
    final action = rawAction
        .toUpperCase()
        .replaceAll('_', '')
        .replaceAll(' ', '');
    final data = msg.actionData ?? const {};

    String actionTitle = 'إجراء نظامي تفاعلي';
    IconData actionIcon = Icons.bolt_rounded;
    Color actionColor = AppColors.royalBlue;

    final isCheckIn =
        action.contains('CHECKIN') ||
        action.contains('PUNCHIN') ||
        action == 'ATTENDANCE';
    final isCheckOut =
        action.contains('CHECKOUT') ||
        action.contains('PUNCHOUT') ||
        action.contains('LEAVE') ||
        action.contains('DEPARTURE');
    final isDailyReport = action.contains('REPORT');
    final isTasks = action.contains('TASK');
    final isTicket = action.contains('TICKET');
    final isSync = action.contains('SYNC');

    if (isCheckIn) {
      actionTitle = 'تسجيل حضور ميداني';
      actionIcon = Icons.login_rounded;
      actionColor = AppColors.emerald;
    } else if (isCheckOut) {
      actionTitle = 'تسجيل انصراف وحساب الساعات';
      actionIcon = Icons.logout_rounded;
      actionColor = Colors.orangeAccent;
    } else if (isDailyReport) {
      actionTitle = 'إنشاء ورفع تقرير يومي';
      actionIcon = Icons.post_add_rounded;
      actionColor = AppColors.royalBlue;
    } else if (isTasks) {
      actionTitle = 'عرض قائمة المهام الميدانية';
      actionIcon = Icons.task_alt_rounded;
      actionColor = AppColors.teal;
    } else if (isTicket) {
      actionTitle = 'فتح تذكرة دعم فني جديدة';
      actionIcon = Icons.confirmation_number_outlined;
      actionColor = Colors.purpleAccent;
    } else if (isSync) {
      actionTitle = 'مزامنة البيانات والسجلات';
      actionIcon = Icons.sync_rounded;
      actionColor = AppColors.teal;
    }

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: actionColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: actionColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: actionColor.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(actionIcon, color: actionColor, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      actionTitle,
                      style: GoogleFonts.cairo(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      'أمر تشغيلي مهيكل موثق بالصلاحيات',
                      style: GoogleFonts.cairo(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (data.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children:
                    data.entries.map((e) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Text(
                              '${e.key}: ',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '${e.value}',
                                style: GoogleFonts.cairo(
                                  color: AppColors.textPrimary,
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 10),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: actionColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
            icon: const Icon(Icons.bolt_rounded, size: 16),
            label: Text(
              'تنفيذ الإجراء الآن ⚡',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            onPressed: () => _executeInAppAction(msg),
          ),
        ],
      ),
    );
  }

  Future<void> _executeInAppAction(AiMessageModel msg) async {
    final rawAction = msg.action ?? '';
    final action = rawAction
        .toUpperCase()
        .replaceAll('_', '')
        .replaceAll(' ', '');
    final data = msg.actionData ?? const {};
    final user = context.read<AuthCubit>().currentUser;

    final isCheckIn =
        action.contains('CHECKIN') ||
        action.contains('PUNCHIN') ||
        action == 'ATTENDANCE';
    final isCheckOut =
        action.contains('CHECKOUT') ||
        action.contains('PUNCHOUT') ||
        action.contains('LEAVE') ||
        action.contains('DEPARTURE');
    final isDailyReport = action.contains('REPORT');

    // 1. Role-based Security Guard Check
    if (isCheckIn || isCheckOut) {
      if (user != null && user.isCustomer) {
        _showRoleRejectionDialog(
          'تسجيل الحضور والانصراف مقتصر على الموظفين والمهندسين فقط.',
        );
        return;
      }
    } else if (isDailyReport) {
      final canReport =
          user?.isAdmin == true ||
          user?.isProjectManager == true ||
          user?.isEngineer == true ||
          (user?.hasAnyRole(['Engineer', 'SiteEngineer', 'ProjectManager']) ??
              false);
      if (!canReport) {
        _showRoleRejectionDialog(
          'رفع التقارير اليومية يتطلب صلاحية مهندس موقع أو مدير مشروع.',
        );
        return;
      }
    }

    // 2. Execution
    try {
      if (isCheckIn) {
        final success = await context.read<AttendanceCubit>().checkIn(
          projectId: data['projectId']?.toString(),
          siteId: data['siteId']?.toString(),
          notes:
              data['notes']?.toString() ??
              'تسجيل حضور تلقائي عبر المساعد الذكي MTI AI',
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      success
                          ? 'تم تسجيل حضورك بنجاح 🟢'
                          : 'فشل تسجيل الحضور، يرجى مراجعة الموقع الجغرافي أو الشبكة',
                      style: GoogleFonts.cairo(),
                    ),
                  ),
                ],
              ),
              backgroundColor: success ? AppColors.emerald : Colors.redAccent,
              action: SnackBarAction(
                label: 'عرض السجل',
                textColor: Colors.white,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AttendanceScreen()),
                  );
                },
              ),
            ),
          );
        }
      } else if (isCheckOut) {
        final success = await context.read<AttendanceCubit>().checkOut(
          notes:
              data['notes']?.toString() ??
              'تسجيل انصراف تلقائي عبر المساعد الذكي MTI AI',
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                success
                    ? 'تم تسجيل الانصراف وحساب الساعات بنجاح 🔴'
                    : 'فشل تسجيل الانصراف',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: success ? Colors.orangeAccent : Colors.redAccent,
            ),
          );
        }
      } else if (isDailyReport) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                (_) => CreateReportScreen(
                  initialProjectId: data['projectId']?.toString(),
                  initialSiteId: data['siteId']?.toString(),
                ),
          ),
        );
      } else if (action == 'VIEW_MY_TASKS' || action == 'NAVIGATE_TO_TASKS') {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TasksScreen()),
        );
      } else if (action == 'CREATE_TICKET' || action == 'NAVIGATE_TO_TICKETS') {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TicketsScreen()),
        );
      } else if (action == 'SYNC_DATA') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'جارٍ مزامنة البيانات مع السيرفر...',
              style: GoogleFonts.cairo(),
            ),
            duration: const Duration(seconds: 1),
          ),
        );
        await OfflineSyncService().reconnectionSync();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تمت مزامنة كافة البيانات والسجلات مع السيرفر المركزي بنجاح 🔄',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: AppColors.emerald,
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم استلام الأمر: $action',
              style: GoogleFonts.cairo(),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ أثناء تنفيذ الإجراء: $e',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _showRoleRejectionDialog(String reason) {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                const Icon(Icons.gpp_bad_rounded, color: Colors.redAccent),
                const SizedBox(width: 8),
                Text(
                  'عدم كفاية الصلاحيات',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            content: Text(
              'عفواً، حسابك لا يمتلك صلاحية تنفيذ هذا الإجراء بناءً على دورك الوظيفي الحالي.\n\nالسبب: $reason',
              style: GoogleFonts.cairo(fontSize: 13, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  'حسناً فهمت',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );
  }

  Widget _buildCitationsSection(List<AiCitation> citations) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.menu_book_rounded,
              color: AppColors.teal,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              'المصادر والمراجع المعتمدة (${citations.length}):',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: AppColors.teal,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...citations.map((cite) {
          if (cite.isWebSource) {
            return _buildWebGroundingCitationCard(cite);
          }
          final matchPercent = ((cite.relevanceScore ?? 0.85) * 100).toInt();
          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        cite.title,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.teal.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$matchPercent% مطابقة',
                        style: GoogleFonts.cairo(
                          color: AppColors.teal,
                          fontWeight: FontWeight.bold,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (cite.isVerifiedSolution) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emerald.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '✓ معتمد',
                          style: GoogleFonts.cairo(
                            color: AppColors.emerald,
                            fontWeight: FontWeight.bold,
                            fontSize: 8,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        [
                              cite.categoryName,
                              cite.articleType,
                              if (cite.versionNumber != null)
                                'إصدار ${cite.versionNumber}',
                            ]
                            .whereType<String>()
                            .where((s) => s.isNotEmpty)
                            .join(' • '),
                        style: GoogleFonts.cairo(
                          color: AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                if (cite.snippet.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.inputBackground,
                      borderRadius: BorderRadius.circular(6),
                      border: const Border(
                        right: BorderSide(color: AppColors.teal, width: 3),
                      ),
                    ),
                    child: Text(
                      cite.snippet,
                      style: GoogleFonts.cairo(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSourceReferencesSection(
    List<AiSourceReferenceModel> references,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.menu_book_rounded,
              color: AppColors.teal,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              'المراجع والأدلة الهندسية:',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: AppColors.teal,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...references.map((ref) {
          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ref.title,
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    fontSize: 11,
                  ),
                ),
                if (ref.sourceType.isNotEmpty ||
                    (ref.pageOrSection != null &&
                        ref.pageOrSection!.isNotEmpty))
                  Text(
                    [
                      ref.sourceType,
                      ref.pageOrSection,
                    ].whereType<String>().join(' • '),
                    style: GoogleFonts.cairo(
                      color: AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildMessageAttachments(List<AiAttachmentModel> attachments) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children:
          attachments.map((att) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.inputBackground,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.attachment_rounded,
                    size: 14,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    att.fileName,
                    style: GoogleFonts.cairo(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
    );
  }

  Widget _buildMessageActions(AiMessageModel msg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          if (msg.id.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ActionChip(
                    avatar: const Icon(
                      Icons.picture_as_pdf,
                      size: 14,
                      color: AppColors.rose,
                    ),
                    label: Text(
                      'PDF (.pdf)',
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    backgroundColor: AppColors.rose.withValues(alpha: 0.10),
                    side: BorderSide(
                      color: AppColors.rose.withValues(alpha: 0.3),
                    ),
                    onPressed: () => _exportMessageDocument(msg.id, 'pdf'),
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.table_chart,
                      size: 14,
                      color: AppColors.emerald,
                    ),
                    label: Text(
                      'Excel (.xlsx)',
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    backgroundColor: AppColors.emerald.withValues(alpha: 0.10),
                    side: BorderSide(
                      color: AppColors.emerald.withValues(alpha: 0.3),
                    ),
                    onPressed: () => _exportMessageDocument(msg.id, 'excel'),
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.article,
                      size: 14,
                      color: AppColors.royalBlue,
                    ),
                    label: Text(
                      'Word (.docx)',
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    backgroundColor: AppColors.royalBlue.withValues(
                      alpha: 0.10,
                    ),
                    side: BorderSide(
                      color: AppColors.royalBlue.withValues(alpha: 0.3),
                    ),
                    onPressed: () => _exportMessageDocument(msg.id, 'word'),
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.slideshow,
                      size: 14,
                      color: Color(0xFFD97706),
                    ),
                    label: Text(
                      'PowerPoint',
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    backgroundColor: const Color(
                      0xFFD97706,
                    ).withValues(alpha: 0.10),
                    side: BorderSide(
                      color: const Color(0xFFD97706).withValues(alpha: 0.3),
                    ),
                    onPressed:
                        () => _exportMessageDocument(msg.id, 'powerpoint'),
                  ),
                ],
              ),
            ),
          ],
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.reply_rounded,
                  size: 16,
                  color: AppColors.royalBlue,
                ),
                tooltip: 'اقتباس ورد',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => context.read<AiChatCubit>().setReplyingTo(msg),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(
                  Icons.copy_rounded,
                  size: 15,
                  color: AppColors.textMuted,
                ),
                tooltip: 'نسخ الإجابة',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: msg.content));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'تم نسخ الرد الهندسي إلى الحافظة',
                        style: GoogleFonts.cairo(),
                      ),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(
                  msg.isHelpful
                      ? Icons.thumb_up_alt_rounded
                      : Icons.thumb_up_alt_outlined,
                  size: 15,
                  color:
                      msg.isHelpful ? AppColors.emerald : AppColors.textMuted,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: 'نعم، مفيد',
                onPressed: () {
                  context.read<AiChatCubit>().submitFeedback(msg.id, true);
                },
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(
                  msg.isUnhelpful
                      ? Icons.thumb_down_alt_rounded
                      : Icons.thumb_down_alt_outlined,
                  size: 15,
                  color: msg.isUnhelpful ? AppColors.rose : AppColors.textMuted,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: 'غير مفيد',
                onPressed: () {
                  context.read<AiChatCubit>().submitFeedback(msg.id, false);
                },
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                tooltip: 'تصدير المستند (Excel / Word / PowerPoint)',
                icon: const Icon(
                  Icons.file_download_outlined,
                  size: 16,
                  color: AppColors.royalBlue,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                onSelected: (format) => _exportMessageDocument(msg.id, format),
                itemBuilder:
                    (ctx) => [
                      PopupMenuItem(
                        value: 'excel',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.table_chart_rounded,
                              color: AppColors.emerald,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'تصدير كـ Excel (.xlsx)',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'word',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.description_rounded,
                              color: AppColors.secondary,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'تصدير كـ Word (.docx)',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'powerpoint',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.slideshow_rounded,
                              color: Color(0xFFD97706),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'تصدير كـ PowerPoint (.pptx)',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (msg.totalTokens > 0) ...[
                Text(
                  '${msg.totalTokens} توكن • ',
                  style: GoogleFonts.cairo(
                    color: AppColors.textMuted,
                    fontSize: 10,
                  ),
                ),
              ],
              Text(
                DateFormat('hh:mm a').format(msg.createdAt),
                style: GoogleFonts.cairo(
                  color: AppColors.textMuted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPendingAttachmentsBar(AiChatState state) {
    final images =
        state.pendingAttachments
            .where(
              (a) => [
                'jpg',
                'jpeg',
                'png',
                'webp',
              ].contains(a.extension.toLowerCase()),
            )
            .toList();
    final docs =
        state.pendingAttachments
            .where(
              (a) =>
                  ![
                    'jpg',
                    'jpeg',
                    'png',
                    'webp',
                  ].contains(a.extension.toLowerCase()),
            )
            .toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: Colors.white.withValues(alpha: 0.8),
      child: SizedBox(
        height: 38,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              margin: const EdgeInsets.only(left: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  '🖼️ ${images.length}/5 | 📄 ${docs.length}/5',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            ...images.map(
              (att) => Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Chip(
                  avatar: const Icon(
                    Icons.image_outlined,
                    size: 16,
                    color: Color(0xFF0284C7),
                  ),
                  backgroundColor: Colors.white.withValues(alpha: 0.9),
                  side: const BorderSide(color: Color(0xFFBAE6FD)),
                  label: Text(
                    att.fileName,
                    style: GoogleFonts.cairo(
                      color: const Color(0xFF0F172A),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  deleteIcon: const Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: AppColors.rose,
                  ),
                  onDeleted: () {
                    context.read<AiChatCubit>().removeAttachment(att.id);
                  },
                ),
              ),
            ),
            ...docs.map(
              (att) => Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Chip(
                  avatar: const Icon(
                    Icons.description_outlined,
                    size: 16,
                    color: AppColors.royalBlue,
                  ),
                  backgroundColor: Colors.white.withValues(alpha: 0.9),
                  side: const BorderSide(color: Color(0xFFDDD6FE)),
                  label: Text(
                    att.fileName,
                    style: GoogleFonts.cairo(
                      color: const Color(0xFF0F172A),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  deleteIcon: const Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: AppColors.rose,
                  ),
                  onDeleted: () {
                    context.read<AiChatCubit>().removeAttachment(att.id);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputComposer(AiChatState state) {
    final isExceeded = state.isDailyQuotaExceeded;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.95)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.replyingToMessage != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: const Border(
                    right: BorderSide(color: AppColors.royalBlue, width: 4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.reply_rounded,
                      size: 16,
                      color: AppColors.royalBlue,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'رد على ${state.replyingToMessage!.isUser ? "رسالتك" : "المساعد الذكي"}:',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.royalBlue,
                            ),
                          ),
                          Text(
                            state.replyingToMessage!.content.replaceAll(
                              '\n',
                              ' ',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: Color(0xFF64748B),
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed:
                          () => context.read<AiChatCubit>().setReplyingTo(null),
                    ),
                  ],
                ),
              ),
            ],
            if (state.isUploadingAttachment) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.royalBlue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.attachmentUploadProgress ??
                            'جارٍ رفع المرفقات إلى السحابة...',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.royalBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Image Picker Button (Max 5)
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.photo_library_outlined,
                        color: Color(0xFF0284C7),
                        size: 22,
                      ),
                      tooltip: 'إرفاق صور (حد 5)',
                      onPressed:
                          (state.isLoading ||
                                  state.isUploadingAttachment ||
                                  isExceeded)
                              ? null
                              : _pickImages,
                    ),
                    if (state.pendingAttachments
                        .where(
                          (a) => [
                            'jpg',
                            'jpeg',
                            'png',
                            'webp',
                          ].contains(a.extension.toLowerCase()),
                        )
                        .isNotEmpty)
                      Positioned(
                        right: 4,
                        top: 4,
                        child: CircleAvatar(
                          radius: 8,
                          backgroundColor: const Color(0xFF0284C7),
                          child: Text(
                            '${state.pendingAttachments.where((a) => ['jpg', 'jpeg', 'png', 'webp'].contains(a.extension.toLowerCase())).length}',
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
                // Document Picker Button (Max 5)
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      icon:
                          state.isUploadingAttachment
                              ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.royalBlue,
                                ),
                              )
                              : const Icon(
                                Icons.attach_file_rounded,
                                color: AppColors.royalBlue,
                                size: 22,
                              ),
                      tooltip: 'إرفاق مستندات (حد 5)',
                      onPressed:
                          (state.isLoading ||
                                  state.isUploadingAttachment ||
                                  isExceeded)
                              ? null
                              : _pickDocs,
                    ),
                    if (state.pendingAttachments
                        .where(
                          (a) =>
                              ![
                                'jpg',
                                'jpeg',
                                'png',
                                'webp',
                              ].contains(a.extension.toLowerCase()),
                        )
                        .isNotEmpty)
                      Positioned(
                        right: 4,
                        top: 4,
                        child: CircleAvatar(
                          radius: 8,
                          backgroundColor: AppColors.royalBlue,
                          child: Text(
                            '${state.pendingAttachments.where((a) => !['jpg', 'jpeg', 'png', 'webp'].contains(a.extension.toLowerCase())).length}',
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
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(maxHeight: 120),
                    decoration: BoxDecoration(
                      color:
                          isExceeded
                              ? Colors.white.withValues(alpha: 0.5)
                              : Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color:
                            isExceeded
                                ? AppColors.rose.withValues(alpha: 0.5)
                                : Colors.white.withValues(alpha: 0.95),
                      ),
                    ),
                    child: TextField(
                      controller: _inputController,
                      maxLines: null,
                      enabled: !isExceeded && !state.isLoading,
                      style: GoogleFonts.cairo(
                        color: const Color(0xFF0F172A),
                        fontSize: 13,
                      ),
                      decoration: InputDecoration(
                        hintText:
                            isExceeded
                                ? 'تم استهلاك الحصة اليومية. يتجدد بعد ${state.dailyResetHoursRemaining} ساعة.'
                                : 'اكتب استفسارك الهندسي هنا...',
                        hintStyle: GoogleFonts.cairo(
                          color:
                              isExceeded
                                  ? AppColors.rose.withValues(alpha: 0.7)
                                  : const Color(0xFF64748B),
                          fontSize: 12,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color:
                        isExceeded
                            ? const Color(0xFFCBD5E1)
                            : AppColors.royalBlue,
                    shape: BoxShape.circle,
                    boxShadow:
                        isExceeded
                            ? null
                            : [
                              BoxShadow(
                                color: AppColors.royalBlue.withValues(
                                  alpha: 0.3,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                  ),
                  child: IconButton(
                    icon:
                        state.isGenerating
                            ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : Icon(
                              isExceeded
                                  ? Icons.lock_outline_rounded
                                  : Icons.send_rounded,
                              color:
                                  isExceeded
                                      ? const Color(0xFF64748B)
                                      : Colors.white,
                              size: 20,
                            ),
                    tooltip:
                        isExceeded
                            ? 'الحصة اليومية مستهلكة'
                            : (state.isGenerating
                                ? 'جارٍ المعالجة والتفكير...'
                                : 'إرسال'),
                    onPressed:
                        (state.isLoading || state.isGenerating || isExceeded)
                            ? (isExceeded
                                ? () => _showQuotaExceededDialog(state)
                                : null)
                            : _sendMessage,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserMessageActions(AiMessageModel msg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.12),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Reply button
          InkWell(
            onTap: () => context.read<AiChatCubit>().setReplyingTo(msg),
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.reply_rounded,
                    size: 14,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'رد',
                    style: GoogleFonts.cairo(
                      fontSize: 10,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Edit & Resend button
          InkWell(
            onTap: () => _showEditMessageDialog(msg),
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.edit_outlined,
                    size: 13,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'تعديل',
                    style: GoogleFonts.cairo(
                      fontSize: 10,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Copy button
          InkWell(
            onTap: () {
              Clipboard.setData(ClipboardData(text: msg.content));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'تم نسخ نص الرسالة',
                    style: GoogleFonts.cairo(),
                  ),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            borderRadius: BorderRadius.circular(6),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Icon(Icons.copy_rounded, size: 13, color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditMessageDialog(AiMessageModel msg) {
    final editController = TextEditingController(text: msg.content);
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.edit_note_rounded,
                  color: AppColors.royalBlue,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  'تعديل وإعادة إرسال الاستفسار',
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'سيؤدي تعديل الرسالة إلى تفريع المحادثة وتوليد إجابة جديدة بدلاً من السابقة:',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: editController,
                  maxLines: 4,
                  style: GoogleFonts.cairo(fontSize: 13),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    contentPadding: const EdgeInsets.all(10),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  'إلغاء',
                  style: GoogleFonts.cairo(color: AppColors.textMuted),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.royalBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.send_rounded, size: 14),
                label: Text(
                  'تحديث وتوليد الرد',
                  style: GoogleFonts.cairo(fontSize: 12),
                ),
                onPressed: () {
                  final newText = editController.text.trim();
                  if (newText.isNotEmpty) {
                    Navigator.pop(ctx);
                    context.read<AiChatCubit>().editAndResendMessage(
                      messageId: msg.id,
                      newContent: newText,
                    );
                  }
                },
              ),
            ],
          ),
    );
  }

  Future<void> _exportMessageDocument(String messageId, String format) async {
    final formatName =
        format == 'pdf'
            ? 'PDF'
            : (format == 'excel'
                ? 'Excel'
                : (format == 'word' ? 'Word' : 'PowerPoint'));

    final titleController = TextEditingController(
      text:
          'تقرير MTI الهندسي - ${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
    );

    final bool? shouldExport = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.file_download_outlined,
                  color: AppColors.royalBlue,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  'تصدير مستند $formatName',
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'أدخل عنوان المستند المخصص (customTitle):',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: titleController,
                  style: GoogleFonts.cairo(fontSize: 13),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(
                  'إلغاء',
                  style: GoogleFonts.cairo(color: AppColors.textMuted),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.royalBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('تصدير وحفظ', style: GoogleFonts.cairo()),
              ),
            ],
          ),
    );

    if (shouldExport != true) return;
    if (!mounted) return;

    final customTitle = titleController.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.royalBlue,
        content: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'جارٍ تصدير وحفظ مستند $formatName...',
                style: GoogleFonts.cairo(),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );

    try {
      final exportService = AiDocumentExportService();
      final filePath = await exportService.exportAndDownloadAiMessage(
        messageId: messageId,
        format: format,
        customTitle: customTitle,
        onProgress: (received, total) {
          if (total > 0 && mounted) {
            final pct = ((received / total) * 100).toInt();
            debugPrint('[AiExport] Download progress: $pct%');
          }
        },
      );

      if (mounted && filePath != null) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            backgroundColor: AppColors.emerald,
            content: Text(
              'تم تنزيل وفتح مستند $formatName بنجاح 📄',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            backgroundColor: AppColors.rose,
            content: Text('تعذر تصدير المستند: $e', style: GoogleFonts.cairo()),
          ),
        );
      }
    }
  }
}
