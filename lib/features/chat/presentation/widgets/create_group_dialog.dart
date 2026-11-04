import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/chat_contact_model.dart';
import '../../data/chat_model.dart';
import '../../logic/chat_cubit.dart';

class CreateGroupDialog extends StatefulWidget {
  final List<ChatContactModel> contacts;
  final Function(ConversationModel) onGroupCreated;

  const CreateGroupDialog({
    super.key,
    required this.contacts,
    required this.onGroupCreated,
  });

  @override
  State<CreateGroupDialog> createState() => _CreateGroupDialogState();
}

class _CreateGroupDialogState extends State<CreateGroupDialog> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedUserIds = {};
  String _searchQuery = '';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _normalizeArabic(String text) {
    var s = text.toLowerCase();
    s = s.replaceAll(RegExp(r'[ً-ٰٟ]'), '');
    s = s.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
    s = s.replaceAll('ى', 'ي');
    s = s.replaceAll('ة', 'ه');
    return s;
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'يرجى إدخال اسم المجموعة أولاً',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.rose,
        ),
      );
      return;
    }

    if (_selectedUserIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'يرجى تحديد عضو واحد على الأقل للمجموعة',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.rose,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final conv = await context.read<ChatCubit>().createGroupChat(
        title: title,
        memberUserIds: _selectedUserIds.toList(),
      );

      if (!mounted) return;
      Navigator.pop(context);
      widget.onGroupCreated(conv);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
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

  @override
  Widget build(BuildContext context) {
    final q = _normalizeArabic(_searchQuery.trim());
    final filteredContacts =
        widget.contacts.where((u) {
          if (q.isEmpty) return true;
          final name = _normalizeArabic(u.fullName);
          final role = _normalizeArabic(u.displayRole);
          final phone = (u.phoneNumber ?? '').replaceAll(RegExp(r'[^\d]'), '');
          return name.contains(q) || role.contains(q) || phone.contains(q);
        }).toList();

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
          maxWidth: 480,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.group_add_rounded,
                      color: AppColors.secondary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'إنشاء مجموعة عمل جديدة',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'اختر المهندسين والفنيين لإضافتهم للمحادثة',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Group Name Input
              TextField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'اسم المجموعة *',
                  hintText: 'مثال: فريق مشروع فندق الماسة - تيار خفيف',
                  labelStyle: GoogleFonts.cairo(fontSize: 13),
                  hintStyle: GoogleFonts.cairo(fontSize: 12, color: Colors.grey),
                  prefixIcon: const Icon(Icons.title_rounded, color: AppColors.secondary),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Selected Members Chips
              if (_selectedUserIds.isNotEmpty) ...[
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: _selectedUserIds.map((uid) {
                      final contact = widget.contacts.firstWhere(
                        (c) => c.id == uid,
                        orElse: () => ChatContactModel(id: uid, fullName: 'عضو'),
                      );
                      return Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Chip(
                          backgroundColor: AppColors.secondary.withValues(alpha: 0.12),
                          side: BorderSide(
                            color: AppColors.secondary.withValues(alpha: 0.3),
                          ),
                          label: Text(
                            contact.fullName,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.secondary,
                            ),
                          ),
                          deleteIcon: const Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: AppColors.secondary,
                          ),
                          onDeleted: () {
                            setState(() => _selectedUserIds.remove(uid));
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // Search members field
              TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'ابحث عن مهندس أو مستخدم لإضافته...',
                  hintStyle: GoogleFonts.cairo(fontSize: 12, color: Colors.grey),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Member count indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'قائمة الأعضاء (${filteredContacts.length})',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF475569),
                    ),
                  ),
                  Text(
                    'المحدد: ${_selectedUserIds.length}',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Contacts List with Checkboxes
              Expanded(
                child: filteredContacts.isEmpty
                    ? Center(
                        child: Text(
                          'لا يوجد مستخدمون مطابقون لبحثك',
                          style: GoogleFonts.cairo(
                            color: const Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: filteredContacts.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final user = filteredContacts[index];
                          final isSelected = _selectedUserIds.contains(user.id);

                          return CheckboxListTile(
                            value: isSelected,
                            activeColor: AppColors.secondary,
                            contentPadding: EdgeInsets.zero,
                            onChanged: (val) {
                              setState(() {
                                if (val == true) {
                                  _selectedUserIds.add(user.id);
                                } else {
                                  _selectedUserIds.remove(user.id);
                                }
                              });
                            },
                            secondary: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: AppColors.secondary
                                      .withValues(alpha: 0.15),
                                  child: Text(
                                    user.fullName.isNotEmpty
                                        ? user.fullName.substring(0, 1).toUpperCase()
                                        : 'M',
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.secondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                if (user.isOnline)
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
                              user.fullName,
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              user.displayRole,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 14),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: Text('إلغاء', style: GoogleFonts.cairo()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _isSubmitting ? null : _submit,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_rounded),
                      label: Text(
                        _isSubmitting ? 'جاري الإنشاء...' : 'إنشاء المجموعة',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

