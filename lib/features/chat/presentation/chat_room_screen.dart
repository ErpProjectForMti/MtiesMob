import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../../../core/network/signalr_service.dart';
import '../../../core/services/media_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../auth/logic/auth_cubit.dart';
import '../data/chat_model.dart';
import '../logic/chat_cubit.dart';
import 'widgets/chat_attachment_preview.dart';
import 'widgets/chat_profile_navigation.dart';
import 'widgets/voice_note_player.dart';

class ChatRoomScreen extends StatefulWidget {
  final ConversationModel conversation;
  const ChatRoomScreen({super.key, required this.conversation});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final AudioRecorder _audioRecorder;

  bool _isUploading = false;
  bool _isRecordingAudio = false;
  int _recordingSeconds = 0;
  Timer? _recordTimer;
  MessageModel? _editingMessage;

  late bool _isOtherUserOnline;
  String? _otherUserLastSeen;
  StreamSubscription? _userPresenceSub;
  Timer? _typingThrottleTimer;
  bool _isCurrentlyTyping = false;

  @override
  void initState() {
    super.initState();
    _audioRecorder = AudioRecorder();
    _isOtherUserOnline = widget.conversation.isOnline;
    _otherUserLastSeen = widget.conversation.lastSeenAt;

    final otherUid = widget.conversation.otherUserId?.toLowerCase();
    if (otherUid != null && otherUid.isNotEmpty) {
      _userPresenceSub = SignalRService().onUserStatus.listen((data) {
        final uId = (data['userId'] ?? data['id'])?.toString().toLowerCase();
        if (uId != null && uId == otherUid) {
          if (mounted) {
            setState(() {
              _isOtherUserOnline = data['isOnline'] == true;
              final seen = data['lastSeenAt'] ?? data['timestamp'];
              if (seen != null) {
                _otherUserLastSeen = seen.toString();
              }
            });
          }
        }
      });
    }

    final user = context.read<AuthCubit>().currentUser;
    context.read<ChatCubit>().openConversation(
      widget.conversation.id,
      user?.id,
    );
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _typingThrottleTimer?.cancel();
    _userPresenceSub?.cancel();
    _audioRecorder.dispose();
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
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06000000),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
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

  void _onTextChanged(String val) {
    if (val.trim().isNotEmpty) {
      if (!_isCurrentlyTyping) {
        _isCurrentlyTyping = true;
        context.read<ChatCubit>().startTyping();
      }
      _typingThrottleTimer?.cancel();
      _typingThrottleTimer = Timer(const Duration(milliseconds: 2500), () {
        if (_isCurrentlyTyping) {
          _isCurrentlyTyping = false;
          if (mounted) context.read<ChatCubit>().stopTyping();
        }
      });
    } else {
      _typingThrottleTimer?.cancel();
      if (_isCurrentlyTyping) {
        _isCurrentlyTyping = false;
        context.read<ChatCubit>().stopTyping();
      }
    }
  }

  void _sendMessage({
    String? customContent,
    List<String> mediaIds = const [],
  }) {
    final text = customContent ?? _messageController.text.trim();
    if (text.isEmpty && mediaIds.isEmpty) return;

    _typingThrottleTimer?.cancel();
    _isCurrentlyTyping = false;

    final user = context.read<AuthCubit>().currentUser;
    context.read<ChatCubit>().sendMessage(
      content: text,
      attachmentMediaIds: mediaIds,
      currentUserId: user?.id,
      senderName: user?.fullName,
      conversationId: widget.conversation.id,
    );

    if (customContent == null) {
      _messageController.clear();
      context.read<ChatCubit>().stopTyping();
    }
    _scrollToBottom();
  }

  void _submitMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    if (_editingMessage != null) {
      final msgId = _editingMessage!.id;
      _cancelEditing();
      context.read<ChatCubit>().editMessage(
        messageId: msgId,
        newContent: text,
      );
    } else {
      _sendMessage();
    }
  }

  void _startEditing(MessageModel msg) {
    setState(() {
      _editingMessage = msg;
      _messageController.text = msg.content;
    });
  }

  void _cancelEditing() {
    setState(() {
      _editingMessage = null;
      _messageController.clear();
    });
  }

  void _confirmDelete(MessageModel msg) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'حذف الرسالة',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'هل تريد حذف هذه الرسالة لدى الجميع؟',
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: GoogleFonts.cairo()),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.rose),
            onPressed: () {
              Navigator.pop(ctx);
              context.read<ChatCubit>().deleteMessage(msg.id);
            },
            child: Text(
              'حذف',
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMessageMenu(MessageModel msg) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (msg.content.isNotEmpty)
                ListTile(
                  leading: Icon(
                    Icons.copy_rounded,
                    color: AppColors.primaryText,
                  ),
                  title: Text(
                    'نسخ النص',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: msg.content));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'تم نسخ النص إلى الحافظة',
                          style: GoogleFonts.cairo(),
                        ),
                      ),
                    );
                  },
                ),
              if (msg.isMine) ...[
                ListTile(
                  leading: Icon(
                    Icons.edit_rounded,
                    color: AppColors.primaryText,
                  ),
                  title: Text(
                    'تعديل الرسالة',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _startEditing(msg);
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.delete_forever_rounded,
                    color: AppColors.rose,
                  ),
                  title: Text(
                    'حذف الرسالة',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      color: AppColors.rose,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmDelete(msg);
                  },
                ),
              ] else if (widget.conversation.isGroup &&
                  msg.senderUserId.isNotEmpty) ...[
                ListTile(
                  leading: Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primaryText,
                  ),
                  title: Text(
                    'عرض الملف الشخصي للمرسل',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    ChatProfileNavigation.openProfile(
                      context,
                      userId: msg.senderUserId,
                      fullName: msg.senderName,
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Voice recording
  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        final tempDir = await getTemporaryDirectory();
        final path =
            '${tempDir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _audioRecorder.start(
          const RecordConfig(encoder: AudioEncoder.aacLc),
          path: path,
        );
        setState(() {
          _isRecordingAudio = true;
          _recordingSeconds = 0;
        });
        _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _recordingSeconds++);
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'يرجى منح إذن استخدام الميكروفون لتسجيل الصوت',
                style: GoogleFonts.cairo(),
              ),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('[ChatRoomScreen] Error starting voice record: $e');
    }
  }

  Future<void> _stopAndSendRecording() async {
    _recordTimer?.cancel();
    try {
      final path = await _audioRecorder.stop();
      setState(() => _isRecordingAudio = false);
      if (path != null && _recordingSeconds >= 1) {
        setState(() => _isUploading = true);
        final mediaId = await MediaService().uploadAudioFile(filePath: path);
        if (mediaId != null) {
          _sendMessage(
            customContent: '[VOICE_NOTE:$mediaId]',
            mediaIds: [mediaId],
          );
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تعذر رفع الرسالة الصوتية، يرجى المحاولة مرة أخرى',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: AppColors.accent,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('[ChatRoomScreen] Error stopping voice record: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ أثناء إرسال الرسالة الصوتية',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.accent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    try {
      await _audioRecorder.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isRecordingAudio = false;
        _recordingSeconds = 0;
      });
    }
  }

  Future<void> _pickAndSendPhoto() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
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
                    color: AppColors.royalBlue,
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
          color: AppColors.surfaceSubtle,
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

      if (id != null && mounted) {
        _sendMessage(mediaIds: [id]);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تعذر رفع الصورة، تأكد من الاتصال بالإنترنت وحاول مرة أخرى',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.accent,
          ),
        );
      }
    } catch (e) {
      debugPrint('[ChatRoomScreen] _uploadAndSend error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'فشل رفع الصورة',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.accent,
          ),
        );
      }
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

      if (id != null && mounted) {
        _sendMessage(mediaIds: [id]);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تعذر رفع المستند، تأكد من الاتصال بالإنترنت وحاول مرة أخرى',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.accent,
          ),
        );
      }
    } catch (e) {
      debugPrint('[ChatRoomScreen] _uploadAndSendDocument error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'فشل رفع المستند',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.accent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  String _formatRecordTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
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
        data: AppTheme.currentTheme,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            foregroundColor: AppColors.textPrimary,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            toolbarHeight: 62,
            leadingWidth: 54,
            titleSpacing: 4,
            leading: Center(
              child: MtiHeaderIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'رجوع للمحادثات',
                onPressed: () {
                  context.read<ChatCubit>().closeConversation();
                  Navigator.of(context).maybePop();
                },
              ),
            ),
            title: InkWell(
              onTap: () {
                if (!widget.conversation.isGroup &&
                    widget.conversation.otherUserId != null) {
                  ChatProfileNavigation.openProfile(
                    context,
                    userId: widget.conversation.otherUserId!,
                    fullName: widget.conversation.otherUserName ??
                        widget.conversation.title,
                    role: widget.conversation.otherUserRole,
                    profilePictureUrl: widget.conversation.otherUserAvatar,
                  );
                } else if (widget.conversation.isGroup) {
                  _showGroupMembersSheet();
                }
              },
              child: Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 19,
                        backgroundColor: widget.conversation.isGroup
                            ? AppColors.secondary.withValues(alpha: 0.15)
                            : AppColors.royalBlue.withValues(alpha: 0.12),
                        child: Icon(
                          widget.conversation.isGroup
                              ? Icons.groups_rounded
                              : Icons.person_rounded,
                          color: widget.conversation.isGroup
                              ? AppColors.secondary
                              : AppColors.royalBlue,
                          size: 20,
                        ),
                      ),
                      if (_isOtherUserOnline)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: AppColors.emerald,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.conversation.title,
                          style: GoogleFonts.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        BlocBuilder<ChatCubit, ChatState>(
                          builder: (context, state) {
                            if (state is MessagesLoaded && state.isOtherTyping) {
                              final typer = state.typingUserName != null
                                  ? '${state.typingUserName} يكتب الآن...'
                                  : 'يكتب الآن...';
                              return Text(
                                typer,
                                style: GoogleFonts.cairo(
                                  fontSize: 11,
                                  color: AppColors.primaryText,
                                  fontWeight: FontWeight.bold,
                                ),
                              );
                            }

                            if (!widget.conversation.isGroup) {
                              if (_isOtherUserOnline) {
                                return Row(
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.emerald,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'متصل الآن',
                                      style: GoogleFonts.cairo(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.emerald,
                                      ),
                                    ),
                                  ],
                                );
                              } else if (_otherUserLastSeen != null) {
                                return Text(
                                  'آخر ظهور: ${DateHelper.formatConversationTime(_otherUserLastSeen)}',
                                  style: GoogleFonts.cairo(
                                    fontSize: 10.5,
                                    color: AppColors.textSecondary,
                                  ),
                                );
                              }
                            }

                            return Text(
                              widget.conversation.isGroup
                                  ? 'مجموعة عمل ميدانية • اضغط للتفاصيل'
                                  : 'محادثة مباشرة • اضغط للبروفايل',
                              style: GoogleFonts.cairo(
                                fontSize: 10.5,
                                color: AppColors.textSecondary,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
                    color: AppColors.royalBlue,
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
                              color: AppColors.royalBlue,
                            ),
                          );
                        }

                        if (state is MessagesLoaded) {
                          final messages = state.messages;

                          if (messages.isEmpty) {
                            return LayoutBuilder(
                              builder: (context, constraints) =>
                                  SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(18),
                                            decoration: BoxDecoration(
                                              color: AppColors.surface
                                                  .withValues(alpha: 0.85),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppColors.cardBorder,
                                              ),
                                            ),
                                            child: Icon(
                                              Icons.chat_bubble_outline_rounded,
                                              size: 40,
                                              color: AppColors.primaryText,
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          Text(
                                            'لا توجد رسائل سابقة',
                                            style: GoogleFonts.cairo(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'ابدأ المحادثة الميدانية الآن بإرسال رسالة أو صورة أو فويس!',
                                            textAlign: TextAlign.center,
                                            style: GoogleFonts.cairo(
                                              fontSize: 12,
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
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            itemCount: messages.length +
                                (state.isOtherTyping ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index == messages.length) {
                                return _buildTypingBubble(
                                  state.typingUserName,
                                );
                              }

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
                    color: AppColors.surface,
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
                          'جاري رفع ومعالجة الوسائط الميدانية...',
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Editing banner if active
                if (_editingMessage != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    color: AppColors.primarySoft,
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_rounded,
                          size: 16,
                          color: AppColors.primaryText,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'تعديل الرسالة: ${_editingMessage!.content}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: AppColors.primaryText,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: AppColors.primaryText,
                          ),
                          onPressed: _cancelEditing,
                        ),
                      ],
                    ),
                  ),

                // Message Input Bar
                _buildInputBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        border: Border(
          top: BorderSide(color: AppColors.cardBorder, width: 1),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 6,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: _isRecordingAudio
            ? Row(
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.rose,
                    ),
                    onPressed: _cancelRecording,
                  ),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.rose,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'تسجيل صوتي: ${_formatRecordTime(_recordingSeconds)}',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      color: AppColors.rose,
                      fontSize: 14,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.arrow_upward_rounded),
                    onPressed: _stopAndSendRecording,
                  ),
                ],
              )
            : Row(
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.attach_file_rounded,
                      color: AppColors.primaryText,
                      size: 22,
                    ),
                    onPressed: _isUploading ? null : _pickAndSendPhoto,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: GoogleFonts.cairo(
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                      ),
                      onChanged: (val) {
                        setState(() {});
                        _onTextChanged(val);
                      },
                      decoration: InputDecoration(
                        hintText: _editingMessage != null
                            ? 'اكتب التعديل الجديد...'
                            : 'اكتب رسالتك الميدانية...',
                        hintStyle: GoogleFonts.cairo(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                        fillColor: AppColors.inputBackground,
                        filled: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(
                            color: AppColors.outline,
                            width: 1,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(
                            color: AppColors.outline,
                            width: 1,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Mic button or Send button
                  if (_messageController.text.trim().isEmpty &&
                      _editingMessage == null)
                    IconButton(
                      icon: Icon(
                        Icons.mic_rounded,
                        color: AppColors.primaryText,
                        size: 24,
                      ),
                      onPressed: _startRecording,
                    )
                  else
                    Container(
                      decoration: const BoxDecoration(
                        color: AppColors.royalBlue,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          _editingMessage != null
                              ? Icons.check_rounded
                              : Icons.send_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                        onPressed: _submitMessage,
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _buildTypingBubble(String? userName) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.royalBlue,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              userName != null
                  ? '$userName يكتب الآن...'
                  : 'جاري الكتابة...',
              style: GoogleFonts.cairo(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageTicks(MessageModel msg) {
    if (msg.isRead) {
      return const Icon(
        Icons.done_all_rounded,
        size: 15,
        color: Color(0xFF38BDF8), // Blue double check (Read)
      );
    }
    if (msg.isDelivered) {
      return const Icon(
        Icons.done_all_rounded,
        size: 15,
        color: Colors.white70, // White/Gray double check (Delivered)
      );
    }
    return const Icon(
      Icons.done_rounded,
      size: 15,
      color: Colors.white70, // Single check (Sent)
    );
  }

  Widget _buildMessageBubble(MessageModel msg) {
    final isMine = msg.isMine;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () => _showMessageMenu(msg),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.80,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: isMine
                ? const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  )
                : null,
            color: isMine ? null : AppColors.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isMine ? 18 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 18),
            ),
            border: isMine
                ? null
                : Border.all(color: AppColors.cardBorder, width: 1),
            boxShadow: AppColors.isDark
                ? const []
                : [
                    BoxShadow(
                      color: isMine
                          ? const Color(0x261F4FD8)
                          : const Color(0x0D101828),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment:
                isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              // Sender name in group chats
              if (!isMine && widget.conversation.isGroup) ...[
                GestureDetector(
                  onTap: () {
                    ChatProfileNavigation.openProfile(
                      context,
                      userId: msg.senderUserId,
                      fullName: msg.senderName,
                    );
                  },
                  child: Text(
                    msg.senderName,
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryText,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
              ],

              // Voice Note Player if audio message
              if (msg.hasAudio) ...[
                VoiceNotePlayer(
                  audioUrl: msg.audioUrl,
                  isMine: isMine,
                ),
                const SizedBox(height: 4),
              ],
              if (msg.displayContent.isNotEmpty) ...[
                Text(
                  msg.displayContent,
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    height: 1.4,
                    color: isMine ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ],

              // Attachments rendering (Images, Audio, or Documents)
              if (msg.attachmentMediaIds.isNotEmpty && !msg.hasAudio) ...[
                const SizedBox(height: 6),
                ...msg.attachmentMediaIds.map((mediaId) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: ChatAttachmentPreview(
                      mediaIdOrUrl: mediaId,
                      isMine: isMine,
                    ),
                  );
                }),
              ],

              const SizedBox(height: 4),

              // Timestamp & Status Ticks & Edited indicator
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (msg.isEdited) ...[
                    Text(
                      'معدلة ',
                      style: GoogleFonts.cairo(
                        fontSize: 9.5,
                        fontStyle: FontStyle.italic,
                        color: isMine ? Colors.white70 : AppColors.textSecondary,
                      ),
                    ),
                  ],
                  Text(
                    DateHelper.formatTime12h(msg.createdAt),
                    style: GoogleFonts.cairo(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: isMine ? Colors.white70 : AppColors.textSecondary,
                    ),
                  ),
                  if (isMine) ...[
                    const SizedBox(width: 4),
                    _buildMessageTicks(msg),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showGroupMembersSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.groups_rounded, color: AppColors.primaryText),
                  const SizedBox(width: 8),
                  Text(
                    'أعضاء المجموعة (${widget.conversation.members.length})',
                    style: GoogleFonts.cairo(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: widget.conversation.members.isEmpty
                    ? Center(
                        child: Text(
                          'قائمة الأعضاء مسجلة بالمشروع تلقائياً',
                          style: GoogleFonts.cairo(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: widget.conversation.members.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final m = widget.conversation.members[index];
                          final uId = m['userId']?.toString() ??
                              m['id']?.toString() ??
                              '';
                          final uName = m['userName']?.toString() ??
                              m['fullName']?.toString() ??
                              'عضو';
                          final uRole = m['role']?.toString() ?? 'مهندس ميداني';
                          final isOnline = m['isOnline'] == true;

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Stack(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppColors.secondary
                                      .withValues(alpha: 0.15),
                                  child: Text(
                                    uName.isNotEmpty
                                        ? uName.substring(0, 1).toUpperCase()
                                        : 'M',
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryText,
                                    ),
                                  ),
                                ),
                                if (isOnline)
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: AppColors.emerald,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            title: Text(
                              uName,
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              uRole,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            trailing: TextButton.icon(
                              icon: const Icon(Icons.person_rounded, size: 16),
                              label: Text(
                                'البروفايل',
                                style: GoogleFonts.cairo(fontSize: 11),
                              ),
                              onPressed: () {
                                Navigator.pop(ctx);
                                ChatProfileNavigation.openProfile(
                                  context,
                                  userId: uId,
                                  fullName: uName,
                                  role: uRole,
                                );
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
