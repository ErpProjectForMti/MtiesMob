import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../core/utils/date_helper.dart';
import '../data/chat_contact_model.dart';
import '../data/chat_model.dart';
import '../logic/chat_cubit.dart';
import '../../auth/logic/auth_cubit.dart';
import 'chat_room_screen.dart';
import 'widgets/chat_profile_navigation.dart';
import 'widgets/create_group_dialog.dart';

class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<ChatContactModel> _contacts = [];
  bool _isLoadingContacts = false;
  bool _isOpeningChat = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthCubit>().currentUser;
    context.read<ChatCubit>().setCurrentUserId(user?.id);
    context.read<ChatCubit>().loadConversations(currentUserId: user?.id);
    _fetchContacts();
  }

  String _normalizeArabic(String text) {
    var s = text.toLowerCase();
    s = s.replaceAll(RegExp(r'[ً-ٰٟ]'), '');
    s = s.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
    s = s.replaceAll('ى', 'ي');
    s = s.replaceAll('ة', 'ه');
    return s;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchContacts() async {
    setState(() => _isLoadingContacts = true);
    final list = await context.read<ChatCubit>().loadContacts();
    if (mounted) {
      setState(() {
        _contacts = list;
        _isLoadingContacts = false;
      });
    }
  }

  Future<void> _openDirectChat(ChatContactModel contact) async {
    setState(() => _isOpeningChat = true);
    try {
      final conv = await context.read<ChatCubit>().startDirectChat(
        contact.id,
        defaultTitle: contact.fullName,
      );
      if (!mounted) return;
      setState(() => _isOpeningChat = false);

      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ChatRoomScreen(conversation: conv)),
      );

      if (mounted) {
        context.read<ChatCubit>().loadConversations();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isOpeningChat = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceAll('Exception: ', ''),
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.rose,
        ),
      );
    }
  }

  void _showNewGroupModal(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => CreateGroupDialog(
        contacts: _contacts,
        onGroupCreated: (newConv) async {
          final authCubit = context.read<AuthCubit>();
          final chatCubit = context.read<ChatCubit>();
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatRoomScreen(conversation: newConv),
            ),
          );
          if (mounted) {
            chatCubit.loadConversations(
              currentUserId: authCubit.currentUser?.id,
            );
          }
        },
      ),
    );
  }

  void _showNewChatModal(BuildContext context) {
    final modalSearchController = TextEditingController();
    List<ChatContactModel> filtered = List.from(_contacts);
    String modalQuery = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.85,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              expand: false,
              builder: (_, scrollController) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(
                            Icons.person_add_alt_1_rounded,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'بدء محادثة جديدة',
                            style: GoogleFonts.cairo(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Search inside modal
                      TextField(
                        controller: modalSearchController,
                        onChanged: (val) {
                          setModalState(() {
                            modalQuery = val;
                            final q = _normalizeArabic(val.trim());
                            final qDigits = val.replaceAll(
                              RegExp(r'[^\d]'),
                              '',
                            );
                            if (q.isEmpty) {
                              filtered = List.from(_contacts);
                            } else {
                              filtered =
                                  _contacts.where((u) {
                                    final name = _normalizeArabic(u.fullName);
                                    final phone = (u.phoneNumber ?? '')
                                        .replaceAll(RegExp(r'[^\d]'), '');
                                    final email = _normalizeArabic(
                                      u.email ?? '',
                                    );
                                    final role = _normalizeArabic(
                                      u.displayRole,
                                    );
                                    final nameMatch = name.contains(q);
                                    final roleMatch = role.contains(q);
                                    final emailMatch = email.contains(q);
                                    final phoneMatch =
                                        qDigits.isNotEmpty &&
                                        phone.contains(qDigits);
                                    return nameMatch ||
                                        roleMatch ||
                                        emailMatch ||
                                        phoneMatch;
                                  }).toList();
                            }
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'ابحث بالاسم، الوظيفة، أو رقم الموبايل...',
                          hintStyle: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: AppColors.primary,
                          ),
                          suffixIcon:
                              modalQuery.isNotEmpty
                                  ? IconButton(
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () {
                                      modalSearchController.clear();
                                      setModalState(() {
                                        modalQuery = '';
                                        filtered = List.from(_contacts);
                                      });
                                    },
                                  )
                                  : null,
                          filled: true,
                          fillColor: AppColors.card,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.cardBorder,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child:
                            _isLoadingContacts
                                ? const Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                  ),
                                )
                                : filtered.isEmpty
                                ? Center(
                                  child: Text(
                                    'لا توجد نتائج مطابقة',
                                    style: GoogleFonts.cairo(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                )
                                : ListView.separated(
                                  controller: scrollController,
                                  itemCount: filtered.length,
                                  separatorBuilder:
                                      (_, __) => const Divider(height: 1),
                                  itemBuilder: (_, idx) {
                                    final user = filtered[idx];
                                    return _buildContactTile(user, () {
                                      Navigator.pop(ctx);
                                      _openDirectChat(user);
                                    });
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
      },
    ).whenComplete(() {
      modalSearchController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.white.withValues(alpha: 0.72),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'المحادثات والشات الميداني',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: const Color(0xFF0F172A),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        actions: [
          IconButton(
            tooltip: 'إنشاء مجموعة عمل جديدة',
            icon: const Icon(Icons.group_add_rounded, color: AppColors.secondary),
            onPressed: () => _showNewGroupModal(context),
          ),
          IconButton(
            tooltip: 'تحديث المحادثات ودليل المستخدمين',
            icon: const Icon(Icons.sync_rounded),
            onPressed: () {
              final user = context.read<AuthCubit>().currentUser;
              context.read<ChatCubit>().loadConversations(currentUserId: user?.id);
              _fetchContacts();
            },
          ),
          const HelpAppBarAction(topicId: 'chat_overview'),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: 'conversations_new_group_fab',
            backgroundColor: AppColors.secondary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.group_add_rounded, size: 20),
            label: Text(
              'مجموعة جديدة',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            onPressed: () => _showNewGroupModal(context),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: 'conversations_new_chat_fab',
            backgroundColor: AppColors.royalBlue,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
            label: Text(
              'محادثة جديدة',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            onPressed: () => _showNewChatModal(context),
          ),
        ],
      ),
      body: CorporateGlassBackground(
        child: Stack(
          children: [
          Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'ابحث بالاسم، رقم الموبايل، أو المحادثات...',
                    hintStyle: GoogleFonts.cairo(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.primary,
                    ),
                    suffixIcon:
                        _searchQuery.isNotEmpty
                            ? IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                            : null,
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.85),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),

              // Content Area
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await context.read<ChatCubit>().loadConversations();
                    await _fetchContacts();
                  },
                  color: AppColors.primary,
                  backgroundColor: AppColors.surface,
                  child: BlocBuilder<ChatCubit, ChatState>(
                    builder: (context, state) {
                      if (state is ChatLoading && _searchQuery.isEmpty) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        );
                      }

                      if (state is ChatError && _searchQuery.isEmpty) {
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
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.chat_bubble_outline,
                                          size: 48,
                                          color: AppColors.rose,
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          state.message,
                                          style: GoogleFonts.cairo(),
                                        ),
                                        const SizedBox(height: 16),
                                        ElevatedButton(
                                          onPressed: () {
                                            context
                                                .read<ChatCubit>()
                                                .loadConversations();
                                            _fetchContacts();
                                          },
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

                      final allConversations =
                          state is ConversationsLoaded
                              ? state.conversations
                              : <ConversationModel>[];

                      if (_searchQuery.isNotEmpty) {
                        return _buildSearchResults(allConversations);
                      }

                      // Empty Conversations State
                      if (allConversations.isEmpty) {
                        return ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 30),
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.forum_outlined,
                                  size: 48,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'لا توجد محادثات نشطة حالياً',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'يمكنك البحث عن أي مهندس أو مستخدم بالاسم أو رقم الموبايل لبدء محادثة مباشرة الآن.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Center(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.black87,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 12,
                                  ),
                                ),
                                icon: const Icon(Icons.person_search_rounded),
                                label: Text(
                                  'تصفح المهندسين والمستخدمين',
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                onPressed: () => _showNewChatModal(context),
                              ),
                            ),
                          ],
                        );
                      }

                      // Default Active Conversations List
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 80),
                        itemCount: allConversations.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final conv = allConversations[index];
                          return _buildConversationItem(conv);
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),

          if (_isOpeningChat)
            Container(
              color: Colors.black54,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'جاري فتح وتجهيز غرفة المحادثة...',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }

  Widget _buildSearchResults(List<ConversationModel> conversations) {
    final q = _normalizeArabic(_searchQuery.trim());
    final qDigits = _searchQuery.replaceAll(RegExp(r'[^\d]'), '');

    final matchedConvs =
        conversations.where((c) {
          final titleMatch = _normalizeArabic(c.title).contains(q);
          final msgMatch = _normalizeArabic(
            c.lastMessageText ?? '',
          ).contains(q);
          final projMatch = _normalizeArabic(c.projectName ?? '').contains(q);
          return titleMatch || msgMatch || projMatch;
        }).toList();

    final matchedUsers =
        _contacts.where((u) {
          final name = _normalizeArabic(u.fullName);
          final phone = (u.phoneNumber ?? '').replaceAll(RegExp(r'[^\d]'), '');
          final email = _normalizeArabic(u.email ?? '');
          final role = _normalizeArabic(u.displayRole);
          final nameMatch = name.contains(q);
          final phoneMatch = qDigits.isNotEmpty && phone.contains(qDigits);
          final emailMatch = email.contains(q);
          final roleMatch = role.contains(q);
          return nameMatch || phoneMatch || emailMatch || roleMatch;
        }).toList();

    if (matchedConvs.isEmpty && matchedUsers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 54,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 14),
              Text(
                'لم يتم العثور على أي نتائج',
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'لم يتم العثور على محادثات أو مستخدمين برقم أو اسم: "$_searchQuery"',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 80),
      children: [
        if (matchedConvs.isNotEmpty) ...[
          _buildSectionHeader(
            'المحادثات السابقة',
            matchedConvs.length,
            Icons.chat_bubble_outline_rounded,
          ),
          ...matchedConvs.map(
            (conv) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildConversationItem(conv),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (matchedUsers.isNotEmpty) ...[
          _buildSectionHeader(
            'المستخدمين والمهندسين (دليل النظام)',
            matchedUsers.length,
            Icons.people_alt_outlined,
          ),
          ...matchedUsers.map(
            (user) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: _buildContactTile(user, () => _openDirectChat(user)),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSectionHeader(String title, int count, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactTile(ChatContactModel user, VoidCallback onTap) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: GestureDetector(
        onTap: () {
          ChatProfileNavigation.openProfile(
            context,
            userId: user.id,
            fullName: user.fullName,
            email: user.email,
            phoneNumber: user.phoneNumber,
            role: user.displayRole,
          );
        },
        child: Stack(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.royalBlue.withValues(alpha: 0.12),
              child: Text(
                user.fullName.trim().isNotEmpty
                    ? user.fullName.trim().substring(0, 1).toUpperCase()
                    : 'M',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  color: AppColors.royalBlue,
                  fontSize: 16,
                ),
              ),
            ),
            if (user.isOnline)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.emerald,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              user.fullName,
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Text(
              user.displayRole,
              style: GoogleFonts.cairo(
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 3),
          if (user.isOnline)
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.emerald,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  'متصل الآن',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.emerald,
                  ),
                ),
              ],
            )
          else if (user.lastSeenAt != null)
            Text(
              'آخر ظهور: ${DateHelper.formatConversationTime(user.lastSeenAt)}',
              style: GoogleFonts.cairo(
                fontSize: 11,
                color: const Color(0xFF64748B),
              ),
            )
          else if (user.phoneNumber != null && user.phoneNumber!.isNotEmpty)
            Row(
              children: [
                const Icon(
                  Icons.phone_rounded,
                  size: 13,
                  color: AppColors.emerald,
                ),
                const SizedBox(width: 4),
                Text(
                  user.phoneNumber!,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: AppColors.emerald,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            )
          else if (user.email != null && user.email!.isNotEmpty)
            Text(
              user.email!,
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
        ],
      ),
      trailing: const Icon(
        Icons.chat_bubble_outline_rounded,
        color: AppColors.primary,
        size: 20,
      ),
      onTap: onTap,
    );
  }

  Widget _buildTickStatus(bool isRead, bool isDelivered) {
    if (isRead) {
      return const Icon(
        Icons.done_all_rounded,
        size: 16,
        color: Color(0xFF0284C7), // Vibrant Read Blue
      );
    }
    if (isDelivered) {
      return const Icon(
        Icons.done_all_rounded,
        size: 16,
        color: Color(0xFF94A3B8), // Delivered Gray
      );
    }
    return const Icon(
      Icons.done_rounded,
      size: 16,
      color: Color(0xFF94A3B8), // Sent Gray
    );
  }

  String _formatMessagePreview(ConversationModel conv) {
    var txt = conv.lastMessageText?.trim() ?? '';
    if (txt.isEmpty) {
      return 'لا توجد رسائل سابقة بعد';
    }
    if (txt.startsWith('[VOICE_NOTE:') || txt.endsWith('.m4a')) {
      return '🎤 رسالة صوتية';
    }
    if (txt.startsWith('[IMAGE:') ||
        txt.toLowerCase().contains('.jpg') ||
        txt.toLowerCase().contains('.png')) {
      return '📷 صورة مرفقة';
    }
    if (txt.startsWith('[DOC:') ||
        txt.toLowerCase().contains('.pdf') ||
        txt.toLowerCase().contains('.dwg')) {
      return '📎 مستند / مخطط هندسي';
    }

    if (conv.isGroup &&
        conv.lastMessageSenderName != null &&
        !conv.isLastMessageMine) {
      return '${conv.lastMessageSenderName}: $txt';
    }
    return txt;
  }

  Widget _buildConversationItem(ConversationModel conv) {
    final previewText = _formatMessagePreview(conv);
    final hasTime = conv.lastMessageTime != null &&
        DateHelper.formatConversationTime(conv.lastMessageTime).isNotEmpty;
    final timeStr =
        hasTime ? DateHelper.formatConversationTime(conv.lastMessageTime) : '';

    return Card(
      color: Colors.white.withValues(alpha: 0.85),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Colors.white.withValues(alpha: 0.9),
          width: 1.2,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: GestureDetector(
          onTap: () {
            if (conv.otherUserId != null && conv.otherUserId!.isNotEmpty) {
              ChatProfileNavigation.openProfile(
                context,
                userId: conv.otherUserId!,
                fullName: conv.otherUserName ?? conv.title,
                role: conv.otherUserRole,
                profilePictureUrl: conv.otherUserAvatar,
              );
            }
          },
          child: Stack(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: conv.isGroup
                    ? AppColors.secondary.withValues(alpha: 0.15)
                    : AppColors.royalBlue.withValues(alpha: 0.12),
                child: Icon(
                  conv.isGroup ? Icons.groups_rounded : Icons.person_rounded,
                  color: conv.isGroup ? AppColors.secondary : AppColors.royalBlue,
                  size: 26,
                ),
              ),
              if (conv.isOnline)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: AppColors.emerald,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x3310B981),
                          blurRadius: 4,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                conv.title,
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.5,
                  color: const Color(0xFF0F172A),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (timeStr.isNotEmpty)
              Text(
                timeStr,
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: conv.unreadCount > 0
                      ? AppColors.royalBlue
                      : const Color(0xFF64748B),
                ),
              ),
            if (conv.unreadCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.royalBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${conv.unreadCount}',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 3),
            if (!conv.isGroup && (conv.isOnline || conv.lastSeenAt != null)) ...[
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: conv.isOnline
                          ? AppColors.emerald
                          : const Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    conv.isOnline
                        ? 'متصل الآن'
                        : 'آخر ظهور: ${DateHelper.formatConversationTime(conv.lastSeenAt)}',
                    style: GoogleFonts.cairo(
                      fontSize: 10.5,
                      fontWeight: conv.isOnline ? FontWeight.bold : FontWeight.w500,
                      color: conv.isOnline
                          ? AppColors.emerald
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
            ],
            Row(
              children: [
                if (conv.isLastMessageMine) ...[
                  _buildTickStatus(
                    conv.isLastMessageRead,
                    conv.isLastMessageDelivered,
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    previewText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      color: conv.unreadCount > 0
                          ? const Color(0xFF0F172A)
                          : const Color(0xFF475569),
                      fontWeight: conv.unreadCount > 0
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatRoomScreen(conversation: conv),
            ),
          ).then((_) {
            if (mounted) {
              final user = context.read<AuthCubit>().currentUser;
              context.read<ChatCubit>().loadConversations(
                currentUserId: user?.id,
              );
            }
          });
        },
      ),
    );
  }
}
