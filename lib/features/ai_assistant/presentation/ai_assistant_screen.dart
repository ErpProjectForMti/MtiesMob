import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/logic/auth_cubit.dart';
import '../data/ai_models.dart';
import '../logic/ai_chat_cubit.dart';
import '../logic/ai_chat_state.dart';
import 'ai_usage_screen.dart';
import 'knowledge_contribution_screen.dart';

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

  Future<void> _pickAttachment() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx', 'xlsx', 'csv', 'txt', 'png', 'jpg', 'jpeg', 'log'],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        if (mounted) {
          await context.read<AiChatCubit>().uploadAttachment(file);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر اختيار الملف: $e', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    }
  }

  void _sendMessage() {
    final text = _inputController.text.trim();
    if (text.isEmpty && context.read<AiChatCubit>().state.pendingAttachments.isEmpty) {
      return;
    }

    _inputController.clear();
    context.read<AiChatCubit>().sendMessage(
      text,
      category: _selectedCategory,
    );
    _scrollToBottom();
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
            ),
          );
        }
        if (state.isStreaming || state.isLoading) {
          _scrollToBottom();
        }
      },
      builder: (context, state) {
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.background,
          drawer: _buildConversationsDrawer(state),
          appBar: _buildAppBar(state),
          body: Column(
            children: [
              if (state.quotaWarning != null) _buildQuotaWarningBanner(state.quotaWarning!),
              _buildCategorySelector(),
              const Divider(height: 1, thickness: 1, color: AppColors.cardBorder),
              Expanded(
                child: state.messages.isEmpty && !state.isLoading
                    ? _buildEmptyState()
                    : _buildMessagesList(state),
              ),
              if (state.pendingAttachments.isNotEmpty) _buildPendingAttachmentsBar(state),
              _buildInputComposer(state),
            ],
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(AiChatState state) {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.history_rounded, color: AppColors.primary),
        tooltip: 'المحادثات السابقة',
        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.psychology_rounded, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'MTI Intelligence',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  state.currentConversation?.title ?? 'استشارات وحلول هندسية فورية',
                  style: GoogleFonts.cairo(
                    color: AppColors.textMuted,
                    fontSize: 10,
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
          icon: const Icon(Icons.pie_chart_outline_rounded, color: AppColors.secondary),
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
              MaterialPageRoute(builder: (_) => const KnowledgeContributionScreen()),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.add_comment_rounded, color: AppColors.primary),
          tooltip: 'محادثة جديدة',
          onPressed: () {
            context.read<AiChatCubit>().startNewConversation(
              title: 'محادثة هندسية جديدة',
              category: _selectedCategory,
            );
          },
        ),
      ],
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
                  const Icon(Icons.psychology_rounded, color: AppColors.primary, size: 24),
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
                    icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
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
              child: state.conversations.isEmpty
                  ? Center(
                      child: Text(
                        'لا توجد محادثات سابقة',
                        style: GoogleFonts.cairo(color: AppColors.textMuted, fontSize: 13),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: state.conversations.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.cardBorder),
                      itemBuilder: (ctx, idx) {
                        final conv = state.conversations[idx];
                        final isSelected = conv.id == state.currentConversation?.id;
                        return ListTile(
                          selected: isSelected,
                          selectedTileColor: AppColors.primary.withValues(alpha: 0.1),
                          leading: Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: isSelected ? AppColors.primary : AppColors.textMuted,
                            size: 18,
                          ),
                          title: Text(
                            conv.title,
                            style: GoogleFonts.cairo(
                              color: isSelected ? AppColors.primary : AppColors.textPrimary,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            conv.category,
                            style: GoogleFonts.cairo(color: AppColors.textMuted, fontSize: 11),
                          ),
                          trailing: Text(
                            DateFormat('MM/dd').format(conv.createdAt),
                            style: GoogleFonts.cairo(color: AppColors.textMuted, fontSize: 10),
                          ),
                          onTap: () {
                            Navigator.pop(context);
                            context.read<AiChatCubit>().switchConversation(conv);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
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
          const Icon(Icons.warning_amber_rounded, color: AppColors.rose, size: 18),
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
      color: AppColors.surface,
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
              color: isSelected ? Colors.black : AppColors.textSecondary,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 11,
            ),
            backgroundColor: AppColors.card,
            selectedColor: AppColors.primary,
            showCheckmark: false,
            side: BorderSide(
              color: isSelected ? AppColors.primary : AppColors.cardBorder,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
      'فحص انقطاع بث كاميرات IP وحساب استهلاك الباندويث',
      'إجراءات فحص مصفوفة RAID في أجهزة NVR والتسجيل',
      'تشخيص أعطال سويتشات الـ PoE وانخفاض الجهد الميداني',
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
              color: AppColors.card,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: const Icon(Icons.psychology_rounded, size: 54, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            'مرحباً بك في MTI Intelligence',
            style: GoogleFonts.cairo(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'مساعدك الهندسي الذكي المدرب على المعايير القياسية لشركة MTI لحل أعطال الأنظمة الأمنية والشبكات ومحطات المراقبة.',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 12,
              color: AppColors.textSecondary,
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
                color: AppColors.textMuted,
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
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          prompt,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, color: AppColors.textMuted, size: 12),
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
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: state.messages.length + (state.isLoading && !state.isStreaming ? 1 : 0),
      itemBuilder: (ctx, idx) {
        if (idx == state.messages.length) {
          return _buildLoadingBubble();
        }
        final msg = state.messages[idx];
        return _buildMessageItem(msg);
      },
    );
  }

  Widget _buildLoadingBubble() {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Text(
              'جارٍ استرجاع التوصيات الهندسية المعتمدة...',
              style: GoogleFonts.cairo(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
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
          maxWidth: MediaQuery.of(context).size.width * 0.88,
        ),
        decoration: BoxDecoration(
          color: isUser ? AppColors.surface : AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isUser ? AppColors.cardBorder : AppColors.cardBorder.withValues(alpha: 0.8),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isAssistant) _buildResponseTypeHeader(msg.responseType),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MarkdownBody(
                    data: msg.content,
                    selectable: true,
                    styleSheet: MarkdownStyleSheet(
                      p: GoogleFonts.cairo(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        height: 1.5,
                      ),
                      h1: GoogleFonts.cairo(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      h2: GoogleFonts.cairo(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                      h3: GoogleFonts.cairo(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      h4: GoogleFonts.cairo(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      code: GoogleFonts.firaCode(
                        color: AppColors.primary,
                        backgroundColor: AppColors.inputBackground,
                        fontSize: 12,
                      ),
                      codeblockDecoration: BoxDecoration(
                        color: AppColors.inputBackground,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      listBullet: GoogleFonts.cairo(color: AppColors.primary),
                      blockquote: GoogleFonts.cairo(
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                      blockquoteDecoration: const BoxDecoration(
                        color: AppColors.surface,
                        border: Border(
                          right: BorderSide(color: AppColors.primary, width: 4),
                        ),
                      ),
                    ),
                  ),
                  if (msg.attachments.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildMessageAttachments(msg.attachments),
                  ],
                  if (isAssistant && msg.references.isNotEmpty) ...[
                    const Divider(height: 20, color: AppColors.cardBorder),
                    _buildSourceReferencesSection(msg.references),
                  ],
                ],
              ),
            ),
            if (isAssistant) _buildMessageActions(msg),
          ],
        ),
      ),
    );
  }

  Widget _buildResponseTypeHeader(AiResponseType type) {
    Color color;
    String label;
    IconData icon;

    switch (type) {
      case AiResponseType.approvedSolution:
        color = AppColors.emerald;
        label = 'حل معتمد لدى MTI';
        icon = Icons.verified_rounded;
        break;
      case AiResponseType.historicalCase:
        color = AppColors.secondary;
        label = 'حالة تاريخية مشابهة';
        icon = Icons.history_rounded;
        break;
      case AiResponseType.aiSuggestion:
        color = AppColors.primary;
        label = 'اقتراح ذكاء اصطناعي';
        icon = Icons.auto_awesome_rounded;
        break;
      case AiResponseType.unverifiedRecommendation:
        color = AppColors.statusPending;
        label = 'توصية قيد التحقق الميداني';
        icon = Icons.warning_amber_rounded;
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        border: Border(bottom: BorderSide(color: color.withValues(alpha: 0.2))),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.cairo(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSourceReferencesSection(List<AiSourceReferenceModel> references) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.menu_book_rounded, color: AppColors.teal, size: 16),
            const SizedBox(width: 6),
            Text(
              'المراجع والأدلة الهندسية المعتمدة:',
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
                if (ref.sourceType.isNotEmpty || (ref.pageOrSection != null && ref.pageOrSection!.isNotEmpty))
                  Text(
                    [ref.sourceType, ref.pageOrSection].whereType<String>().join(' • '),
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
      children: attachments.map((att) {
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
              const Icon(Icons.attachment_rounded, size: 14, color: AppColors.secondary),
              const SizedBox(width: 4),
              Text(
                att.fileName,
                style: GoogleFonts.cairo(color: AppColors.textSecondary, fontSize: 10),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMessageActions(AiMessageModel msg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.copy_rounded, size: 16, color: AppColors.textMuted),
            tooltip: 'نسخ الإجابة',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: msg.content));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('تم نسخ الرد الهندسي إلى الحافظة', style: GoogleFonts.cairo()),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
          ),
          const SizedBox(width: 14),
          Text(
            'هل كان الرد مفيداً؟',
            style: GoogleFonts.cairo(color: AppColors.textMuted, fontSize: 10),
          ),
          const SizedBox(width: 6),
          IconButton(
            icon: Icon(
              msg.feedback == 'helpful' ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
              size: 16,
              color: msg.feedback == 'helpful' ? AppColors.emerald : AppColors.textMuted,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: 'نعم، مفيد',
            onPressed: () {
              context.read<AiChatCubit>().submitFeedback(msg.id, true);
            },
          ),
          const SizedBox(width: 10),
          IconButton(
            icon: Icon(
              msg.feedback == 'not_helpful' ? Icons.thumb_down_alt_rounded : Icons.thumb_down_alt_outlined,
              size: 16,
              color: msg.feedback == 'not_helpful' ? AppColors.rose : AppColors.textMuted,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: 'غير مفيد',
            onPressed: () {
              context.read<AiChatCubit>().submitFeedback(msg.id, false);
            },
          ),
          const Spacer(),
          Text(
            DateFormat('hh:mm a').format(msg.createdAt),
            style: GoogleFonts.cairo(color: AppColors.textMuted, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingAttachmentsBar(AiChatState state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      color: AppColors.surface,
      child: SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: state.pendingAttachments.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (ctx, idx) {
            final att = state.pendingAttachments[idx];
            return Chip(
              backgroundColor: AppColors.card,
              label: Text(
                att.fileName,
                style: GoogleFonts.cairo(color: AppColors.textPrimary, fontSize: 10),
              ),
              deleteIcon: const Icon(Icons.close_rounded, size: 14, color: AppColors.rose),
              onDeleted: () {
                context.read<AiChatCubit>().removeAttachment(att.id);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildInputComposer(AiChatState state) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              icon: state.isUploadingAttachment
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                    )
                  : const Icon(Icons.attach_file_rounded, color: AppColors.primary),
              tooltip: 'إرفاق ملف أو صورة',
              onPressed: (state.isLoading || state.isUploadingAttachment) ? null : _pickAttachment,
            ),
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: TextField(
                  controller: _inputController,
                  maxLines: null,
                  style: GoogleFonts.cairo(color: AppColors.textPrimary, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'اكتب استفسارك الهندسي هنا...',
                    hintStyle: GoogleFonts.cairo(color: AppColors.textMuted, fontSize: 12),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.send_rounded, color: Colors.black, size: 20),
                onPressed: state.isLoading ? null : _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
