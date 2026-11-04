import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/media_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_helper.dart';
import '../../auth/logic/auth_cubit.dart';
import '../data/chat_model.dart';
import '../logic/chat_cubit.dart';

class ChatRoomScreen extends StatefulWidget {
  final ConversationModel conversation;
  const ChatRoomScreen({super.key, required this.conversation});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthCubit>().currentUser;
    context.read<ChatCubit>().openConversation(
      widget.conversation.id,
      user?.id,
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  bool _shouldShowDateHeader(List<MessageModel> msgs, int index) {
    if (index == 0) return true;
    final currentDate = DateHelper.parseSafeDateTime(msgs[index].createdAt);
    final previousDate = DateHelper.parseSafeDateTime(
      msgs[index - 1].createdAt,
    );
    if (currentDate == null) return false;
    if (previousDate == null) return true;
    return !DateHelper.isSameDay(currentDate, previousDate);
  }

  Widget _buildDateHeader(DateTime date) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.card.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Text(
          DateHelper.formatDateHeader(date),
          style: GoogleFonts.cairo(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  void _sendMessage({List<String> mediaIds = const []}) {
    final text = _messageController.text.trim();
    if (text.isEmpty && mediaIds.isEmpty) return;

    final user = context.read<AuthCubit>().currentUser;
    context.read<ChatCubit>().sendMessage(
      content: text,
      attachmentMediaIds: mediaIds,
      currentUserId: user?.id,
      senderName: user?.fullName,
    );

    _messageController.clear();
    context.read<ChatCubit>().stopTyping();
    _scrollToBottom();
  }

  Future<void> _pickAndSendPhoto() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (ctx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'إرفاق وسائط أو مخططات هندسية',
                    style: GoogleFonts.cairo(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildPickerOption(
                        icon: Icons.camera_alt_rounded,
                        label: 'الكاميرا',
                        color: AppColors.primary,
                        onTap: () {
                          Navigator.pop(ctx);
                          _uploadAndSend(ImageSource.camera);
                        },
                      ),
                      _buildPickerOption(
                        icon: Icons.photo_library_rounded,
                        label: 'المعرض',
                        color: AppColors.secondary,
                        onTap: () {
                          Navigator.pop(ctx);
                          _uploadAndSend(ImageSource.gallery);
                        },
                      ),
                      _buildPickerOption(
                        icon: Icons.description_rounded,
                        label: 'مستند / CAD',
                        color: AppColors.emerald,
                        onTap: () {
                          Navigator.pop(ctx);
                          _uploadAndSendDocument();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildPickerOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 95,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadAndSend(ImageSource source) async {
    try {
      setState(() => _isUploading = true);
      final id = await MediaService().pickAndUploadImage(
        source: source,
        entityType: 'ChatMessage',
      );

      if (id != null) {
        _sendMessage(mediaIds: [id]);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _uploadAndSendDocument() async {
    try {
      setState(() => _isUploading = true);
      final id = await MediaService().pickAndUploadDocument(
        entityType: 'ChatMessage',
      );

      if (id != null) {
        _sendMessage(mediaIds: [id]);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          context.read<ChatCubit>().closeConversation();
        }
      },
      child: Theme(
        data: AppTheme.lightTheme,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.white.withValues(alpha: 0.72),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              context.read<ChatCubit>().closeConversation();
              Navigator.of(context).maybePop();
            },
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.conversation.title,
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              BlocBuilder<ChatCubit, ChatState>(
                builder: (context, state) {
                  if (state is MessagesLoaded && state.isOtherTyping) {
                    return Text(
                      'يكتب الآن...',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  }
                  return Text(
                    widget.conversation.isGroup
                        ? 'قناة ميدانية مشتركة'
                        : 'محادثة مشفرة مع الإدارة',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        body: CorporateGlassBackground(
          child: Column(
            children: [
            // Messages List
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  final user = context.read<AuthCubit>().currentUser;
                  await context.read<ChatCubit>().openConversation(
                    widget.conversation.id,
                    user?.id,
                  );
                },
                color: AppColors.primary,
                backgroundColor: AppColors.surface,
                child: BlocConsumer<ChatCubit, ChatState>(
                  listener: (context, state) {
                    if (state is MessagesLoaded) {
                      _scrollToBottom();
                    }
                  },
                  builder: (context, state) {
                    if (state is ChatLoading) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      );
                    }

                    if (state is MessagesLoaded) {
                      final messages = state.messages;

                      if (messages.isEmpty) {
                        return LayoutBuilder(
                          builder:
                              (context, constraints) => SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: Center(
                                    child: Text(
                                      'لا توجد رسائل سابقة. ابدأ المحادثة الميدانية الآن!',
                                      style: GoogleFonts.cairo(
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                        );
                      }

                      return ListView.builder(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final msg = messages[index];
                          final showDateHeader = _shouldShowDateHeader(
                            messages,
                            index,
                          );
                          final date = DateHelper.parseSafeDateTime(
                            msg.createdAt,
                          );

                          if (showDateHeader && date != null) {
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildDateHeader(date),
                                _buildMessageBubble(msg),
                              ],
                            );
                          }
                          return _buildMessageBubble(msg);
                        },
                      );
                    }

                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),

            if (_isUploading)
              Container(
                color: AppColors.card,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'جاري رفع الصورة الميدانية...',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

            // Message Input Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.78),
                border: const Border(top: BorderSide(color: Color(0xFFCBD5E1), width: 1)),
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.attach_file_rounded,
                        color: AppColors.primary,
                      ),
                      onPressed: _isUploading ? null : _pickAndSendPhoto,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        onChanged: (val) {
                          if (val.isNotEmpty) {
                            context.read<ChatCubit>().startTyping();
                          } else {
                            context.read<ChatCubit>().stopTyping();
                          }
                        },
                        decoration: InputDecoration(
                          hintText: 'اكتب رسالتك الميدانية...',
                          hintStyle: GoogleFonts.cairo(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                          fillColor: AppColors.card,
                          filled: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: const BoxDecoration(
                        color: AppColors.royalBlue,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        onPressed: () => _sendMessage(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
  }

  Widget _buildMessageBubble(MessageModel msg) {
    final isMine = msg.isMine;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMine ? AppColors.royalBlue : Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          border: isMine
              ? null
              : Border.all(color: Colors.white.withValues(alpha: 0.95), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: isMine
                  ? AppColors.royalBlue.withValues(alpha: 0.25)
                  : const Color(0x080F172A),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment:
              isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isMine) ...[
              Text(
                msg.senderName,
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 2),
            ],
            if (msg.content.isNotEmpty)
              Text(
                msg.content,
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  color: isMine ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
            if (msg.attachmentMediaIds.isNotEmpty) ...[
              const SizedBox(height: 6),
              ...msg.attachmentMediaIds.map(
                (mediaId) => Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      ApiConstants.mediaDownload(mediaId),
                      height: 140,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (_, __, ___) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.image,
                                  size: 14,
                                  color: Colors.white70,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'مرفق صورة موقع',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateHelper.formatTime12h(msg.createdAt),
                  style: GoogleFonts.cairo(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: isMine ? Colors.black54 : AppColors.textMuted,
                  ),
                ),
                if (isMine) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.done_all, size: 14, color: Colors.black54),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
