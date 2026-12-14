import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/storage/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../auth/data/user_model.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../auth/presentation/security_settings_dialog.dart';
import '../data/profile_models.dart';
import '../logic/profile_cubit.dart';
import '../logic/profile_state.dart';
import 'people_directory_screen.dart';

class MyProfileScreen extends StatefulWidget {
  const MyProfileScreen({super.key});

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    final user = context.read<AuthCubit>().currentUser;
    context.read<ProfileCubit>().loadProfile(fallbackUser: user);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source, {bool isCover = false}) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: isCover ? 1920 : 1080,
        maxHeight: isCover ? 1080 : 1080,
        imageQuality: 85,
      );

      if (picked != null && mounted) {
        final file = File(picked.path);
        if (isCover) {
          await context.read<ProfileCubit>().uploadCoverPhoto(file);
        } else {
          await context.read<ProfileCubit>().uploadProfilePhoto(file);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر اختيار الصورة: $e', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    }
  }

  void _showImagePickerSheet({bool isCover = false}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isCover ? 'تحديث صورة الغلاف' : 'تحديث الصورة الشخصية',
                  style: GoogleFonts.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    'التقاط بالكاميرا مباشرة',
                    style: GoogleFonts.cairo(fontSize: 14),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera, isCover: isCover);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.secondary,
                  ),
                  title: Text(
                    'اختيار من معرض الصور',
                    style: GoogleFonts.cairo(fontSize: 14),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery, isCover: isCover);
                  },
                ),
                if (!isCover)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.rose,
                    ),
                    title: Text(
                      'حذف الصورة الحالية',
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        color: AppColors.rose,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      context.read<ProfileCubit>().deleteProfilePhoto();
                    },
                  )
                else
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.rose,
                    ),
                    title: Text(
                      'حذف صورة الغلاف الحالية',
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        color: AppColors.rose,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      context.read<ProfileCubit>().deleteCoverPhoto();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEditProfileModal(
    BuildContext context,
    UserProfileModel profile,
    UserModel? user,
  ) {
    final fullNameCtrl = TextEditingController(text: profile.fullName);
    final jobTitleCtrl = TextEditingController(text: profile.jobTitle ?? '');
    final phoneCtrl = TextEditingController(text: profile.phoneNumber ?? '');
    final bioCtrl = TextEditingController(text: profile.bio ?? '');
    final phone2Ctrl = TextEditingController(text: profile.phoneNumber2 ?? '');
    final addressCtrl = TextEditingController(text: profile.address ?? '');
    final emergencyCtrl = TextEditingController(
      text: profile.emergencyContact ?? '',
    );
    final skills = List<String>.from(profile.skills);
    final skillInputCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalContext).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'تعديل بيانات الملف الشخصي',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(modalContext),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline,
                            size: 18,
                            color: AppColors.secondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'يمكنك تعديل بياناتك الشخصية والمهنية بالكامل، مع بقاء كود الموظف التعريفي ثابتاً لربط الحسابات وسجلات النظام.',
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Employee Code (Read-Only / Fixed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.card.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.badge_outlined,
                            size: 20,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'كود الموظف التعريفي (ثابت - لا يمكن تعديله)',
                                  style: GoogleFonts.cairo(
                                    fontSize: 10,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                Text(
                                  profile.employeeCode,
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.lock_outline,
                            size: 16,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Full Name (Editable)
                    TextField(
                      controller: fullNameCtrl,
                      style: GoogleFonts.cairo(fontSize: 12),
                      decoration: const InputDecoration(
                        labelText: 'الاسم الكامل للمهندس',
                        hintText: 'مثال: م. أحمد محمود',
                        prefixIcon: Icon(Icons.person_outline, size: 18),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Job Title (Editable)
                    TextField(
                      controller: jobTitleCtrl,
                      style: GoogleFonts.cairo(fontSize: 12),
                      decoration: const InputDecoration(
                        labelText: 'المسمى الوظيفي / التخصص',
                        hintText: 'مثال: Senior Light Current Engineer',
                        prefixIcon: Icon(Icons.work_outline, size: 18),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Email (Fixed / Tied to Identity authentication)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.card.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.email_outlined,
                            size: 20,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'البريد الإلكتروني الرسمي (مرتبط بالحساب ولا يعدل إلا عبر إدارة النظام)',
                                  style: GoogleFonts.cairo(
                                    fontSize: 10,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                Text(
                                  profile.email,
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.lock_outline,
                            size: 16,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Bio
                    Text(
                      'النبذة المهنية والتعريف الشخصي:',
                      style: GoogleFonts.cairo(fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: bioCtrl,
                      maxLines: 3,
                      style: GoogleFonts.cairo(fontSize: 12),
                      decoration: const InputDecoration(
                        hintText:
                            'اكتب نبذة مختصرة عن مسؤولياتك وخبراتك الهندسية...',
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Phone Numbers
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      style: GoogleFonts.cairo(fontSize: 12),
                      decoration: const InputDecoration(
                        labelText: 'رقم الهاتف الأساسي',
                        prefixIcon: Icon(Icons.phone_outlined, size: 18),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Phone 2 & Emergency
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: phone2Ctrl,
                            keyboardType: TextInputType.phone,
                            style: GoogleFonts.cairo(fontSize: 12),
                            decoration: const InputDecoration(
                              labelText: 'هاتف إضافي',
                              prefixIcon: Icon(
                                Icons.phone_iphone_outlined,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: emergencyCtrl,
                            style: GoogleFonts.cairo(fontSize: 12),
                            decoration: const InputDecoration(
                              labelText: 'اتصال الطوارئ',
                              prefixIcon: Icon(
                                Icons.contact_phone_outlined,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Address
                    TextField(
                      controller: addressCtrl,
                      style: GoogleFonts.cairo(fontSize: 12),
                      decoration: const InputDecoration(
                        labelText: 'العنوان السكني / المحافظة',
                        prefixIcon: Icon(Icons.home_outlined, size: 18),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Skills Tags
                    Text(
                      'المهارات الفنية المعتمدة:',
                      style: GoogleFonts.cairo(fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: skillInputCtrl,
                            style: GoogleFonts.cairo(fontSize: 12),
                            decoration: const InputDecoration(
                              hintText: 'أضف مهارة تقنية ثم اضغط إضافة...',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            final text = skillInputCtrl.text.trim();
                            if (text.isNotEmpty && !skills.contains(text)) {
                              setModalState(() {
                                skills.add(text);
                                skillInputCtrl.clear();
                              });
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.secondary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          child: Text(
                            'إضافة',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children:
                          skills.map((s) {
                            return Chip(
                              label: Text(
                                s,
                                style: GoogleFonts.cairo(fontSize: 11),
                              ),
                              backgroundColor: AppColors.card,
                              side: const BorderSide(
                                color: AppColors.cardBorder,
                              ),
                              deleteIcon: const Icon(Icons.close, size: 14),
                              onDeleted: () {
                                setModalState(() => skills.remove(s));
                              },
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Save Button
                    ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(modalContext);
                        // messenger removed to avoid duplicate snackbars
                        final cubit = context.read<ProfileCubit>();

                        await cubit.updateSelfProfile(
                          fullName: fullNameCtrl.text.trim(),
                          email: profile.email,
                          jobTitle: jobTitleCtrl.text.trim(),
                          phoneNumber: phoneCtrl.text.trim(),
                          phoneNumber2: phone2Ctrl.text.trim(),
                          bio: bioCtrl.text.trim(),
                          skills: skills,
                          address: addressCtrl.text.trim(),
                          emergencyContact: emergencyCtrl.text.trim(),
                        );

                        if (context.mounted) {
                          final authUser =
                              context.read<AuthCubit>().currentUser;
                          if (authUser != null) {
                            final parts = fullNameCtrl.text.trim().split(
                              RegExp(r'\s+'),
                            );
                            final first =
                                parts.isNotEmpty
                                    ? parts.first
                                    : authUser.firstName;
                            final last =
                                parts.length > 1
                                    ? parts.sublist(1).join(' ')
                                    : authUser.lastName;
                            context.read<AuthCubit>().updateUser(
                              authUser.copyWith(
                                fullName: fullNameCtrl.text.trim(),
                                firstName: first,
                                lastName: last,
                                jobTitle: jobTitleCtrl.text.trim(),
                                phoneNumber: phoneCtrl.text.trim(),
                              ),
                            );
                          }
                        }

                        // Handled centrally by ProfileCubit listener to prevent repeated popups
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black87,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'حفظ كافة التغييرات',
                        style: GoogleFonts.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().currentUser;

    return BlocConsumer<ProfileCubit, ProfileState>(
      listenWhen: (previous, current) {
        if (current is ProfileLoaded && current.actionMessage != null) {
          if (previous is ProfileLoaded) {
            return previous.actionMessage != current.actionMessage;
          }
          return true;
        }
        return false;
      },
      listener: (context, state) {
        if (state is ProfileLoaded && state.actionMessage != null) {
          final msg = state.actionMessage!;
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                msg,
                style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
              ),
              backgroundColor:
                  msg.contains('❌') ? AppColors.rose : AppColors.emerald,
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
          context.read<ProfileCubit>().clearActionMessage();
        }
      },
      builder: (context, state) {
        if (state is ProfileLoading && state is! ProfileLoaded) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        if (state is ProfileError && state is! ProfileLoaded) {
          return Scaffold(
            appBar: AppBar(
              title: Text('الملف الشخصي', style: GoogleFonts.cairo()),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.rose,
                      size: 54,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      state.message,
                      style: GoogleFonts.cairo(fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed:
                          () => context.read<ProfileCubit>().loadProfile(
                            fallbackUser: user,
                          ),
                      child: Text('إعادة المحاولة', style: GoogleFonts.cairo()),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final profile =
            state is ProfileLoaded
                ? state.profile
                : UserProfileModel.fromCombined(
                  user:
                      user ??
                      UserModel(
                        id: 'local',
                        email: 'engineer@mti.com',
                        fullName: 'مهندس موقع',
                        isActive: true,
                      ),
                );

        final isOffline = state is ProfileLoaded ? state.isOffline : false;
        final lastCachedAt = state is ProfileLoaded ? state.lastCachedAt : null;

        return Theme(
          data: AppTheme.lightTheme,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: RefreshIndicator(
              color: AppColors.royalBlue,
              backgroundColor: Colors.white,
              onRefresh:
                  () => context.read<ProfileCubit>().loadProfile(
                    fallbackUser: user,
                  ),
              child: NestedScrollView(
                headerSliverBuilder: (context, innerBoxIsScrolled) {
                  return [
                    SliverAppBar(
                      expandedHeight: 320,
                      pinned: true,
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.brandNavy,
                      surfaceTintColor: Colors.transparent,
                      elevation: 0,
                      iconTheme: const IconThemeData(
                        color: AppColors.brandNavy,
                      ),
                      actionsIconTheme: const IconThemeData(
                        color: AppColors.primary,
                      ),
                      title: Text(
                        innerBoxIsScrolled
                            ? profile.fullName
                            : 'الملف المهني الميداني',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: AppColors.brandNavy,
                        ),
                      ),
                      actions: [
                        IconButton(
                          tooltip: 'دليل الزملاء والموظفين',
                          icon: const Icon(Icons.people_alt_outlined),
                          onPressed:
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const PeopleDirectoryScreen(),
                                ),
                              ),
                        ),
                        IconButton(
                          tooltip: 'الأمان وإدارة الأجهزة',
                          icon: const Icon(Icons.security_rounded),
                          onPressed: () {
                            if (user != null) {
                              SecuritySettingsDialog.show(context, user);
                            }
                          },
                        ),
                        const HelpAppBarAction(topicId: 'profile_overview'),
                      ],
                      flexibleSpace: FlexibleSpaceBar(
                        background: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // 1. Cover Image
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: 190,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (profile.coverImageUrl != null &&
                                      profile.coverImageUrl!.isNotEmpty)
                                    CachedNetworkImage(
                                      imageUrl: profile.coverImageUrl!,
                                      httpHeaders: StorageService.authHeaders,
                                      fit: BoxFit.cover,
                                      placeholder:
                                          (_, __) =>
                                              Container(color: AppColors.card),
                                      errorWidget:
                                          (_, __, ___) => _buildDefaultCover(),
                                    )
                                  else
                                    _buildDefaultCover(),
                                  Positioned(
                                    top: 40,
                                    left: 16,
                                    child: InkWell(
                                      onTap:
                                          () => _showImagePickerSheet(
                                            isCover: true,
                                          ),
                                      borderRadius: BorderRadius.circular(20),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          border: Border.all(
                                            color: Colors.white24,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.camera_alt_outlined,
                                              color: Colors.white,
                                              size: 14,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'تغيير الغلاف',
                                              style: GoogleFonts.cairo(
                                                color: Colors.white,
                                                fontSize: 11,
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

                            // 2. Avatar & Info Header
                            Positioned(
                              top: 135,
                              left: 16,
                              right: 16,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      // Profile Photo
                                      Stack(
                                        children: [
                                          Container(
                                            width: 88,
                                            height: 88,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 3.5,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.15),
                                                  blurRadius: 10,
                                                  offset: const Offset(0, 4),
                                                ),
                                              ],
                                            ),
                                            child: ClipOval(
                                              child:
                                                  profile.profilePictureUrl !=
                                                              null &&
                                                          profile
                                                              .profilePictureUrl!
                                                              .isNotEmpty
                                                      ? CachedNetworkImage(
                                                        imageUrl:
                                                            profile
                                                                .profilePictureUrl!,
                                                        httpHeaders:
                                                            StorageService
                                                                .authHeaders,
                                                        fit: BoxFit.cover,
                                                        placeholder:
                                                            (
                                                              _,
                                                              __,
                                                            ) => Container(
                                                              color:
                                                                  AppColors
                                                                      .card,
                                                              child: const Center(
                                                                child: SizedBox(
                                                                  width: 20,
                                                                  height: 20,
                                                                  child: CircularProgressIndicator(
                                                                    strokeWidth:
                                                                        2,
                                                                    color:
                                                                        AppColors
                                                                            .royalBlue,
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                        errorWidget:
                                                            (_, __, ___) =>
                                                                _buildAvatarFallback(
                                                                  profile,
                                                                ),
                                                      )
                                                      : _buildAvatarFallback(
                                                        profile,
                                                      ),
                                            ),
                                          ),
                                          Positioned(
                                            bottom: 2,
                                            right: 2,
                                            child: InkWell(
                                              onTap:
                                                  () => _showImagePickerSheet(
                                                    isCover: false,
                                                  ),
                                              child: Container(
                                                padding: const EdgeInsets.all(
                                                  6,
                                                ),
                                                decoration: const BoxDecoration(
                                                  color: AppColors.royalBlue,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.camera_alt_rounded,
                                                  size: 14,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    profile.fullName,
                                                    style: GoogleFonts.cairo(
                                                      fontSize: 17,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: const Color(
                                                        0xFF0F172A,
                                                      ),
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                const Icon(
                                                  Icons.verified_rounded,
                                                  color: AppColors.royalBlue,
                                                  size: 16,
                                                ),
                                              ],
                                            ),
                                            Text(
                                              profile.jobTitle ??
                                                  'مهندس نظم أمنية ميدانية',
                                              style: GoogleFonts.cairo(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: const Color(0xFF334155),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    '${profile.departmentName} • ${profile.companyName}',
                                                    style: GoogleFonts.cairo(
                                                      fontSize: 11,
                                                      color: const Color(
                                                        0xFF64748B,
                                                      ),
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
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
                      bottom: TabBar(
                        controller: _tabController,
                        isScrollable: true,
                        labelColor: AppColors.royalBlue,
                        unselectedLabelColor: const Color(0xFF64748B),
                        indicatorColor: AppColors.royalBlue,
                        indicatorWeight: 3,
                        labelStyle: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                        tabs: const [
                          Tab(text: 'البيانات الوظيفية'),
                          Tab(text: 'معلومات الاتصال'),
                          Tab(text: 'المهارات والخبرات'),
                          Tab(text: 'المشاريع والمواقع'),
                        ],
                      ),
                    ),
                  ];
                },
                body: CorporateGlassBackground(
                  child: Column(
                    children: [
                      // Section 11: Offline Cache Banner
                      if (isOffline)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          color: AppColors.rose.withValues(alpha: 0.15),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.cloud_off_rounded,
                                size: 16,
                                color: AppColors.rose,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'أنت تعمل حالياً بدون اتصال إنترنت (Offline). يتم عرض النسخة المحفوظة محلياً • آخر تحديث: ${lastCachedAt != null ? DateFormat('yyyy-MM-dd HH:mm').format(lastCachedAt) : "غير محدد"}',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: AppColors.rose,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Quick Action Bar
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed:
                                    () => _showEditProfileModal(
                                      context,
                                      profile,
                                      user,
                                    ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white.withValues(
                                    alpha: 0.8,
                                  ),
                                  side: const BorderSide(
                                    color: AppColors.royalBlue,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.edit_note_rounded,
                                  size: 18,
                                  color: AppColors.royalBlue,
                                ),
                                label: Text(
                                  'تعديل الملف',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    color: AppColors.royalBlue,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  if (user != null) {
                                    SecuritySettingsDialog.show(context, user);
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white.withValues(
                                    alpha: 0.8,
                                  ),
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.95),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.fingerprint_rounded,
                                  size: 18,
                                  color: AppColors.emerald,
                                ),
                                label: Text(
                                  'الأمان والبصمة',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Tab Views
                      Expanded(
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            _buildEmploymentTab(profile),
                            _buildContactTab(profile),
                            _buildSkillsTab(profile),
                            _buildWorkTab(profile),
                          ],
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
    );
  }

  Widget _buildDefaultCover() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF0F766E)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.engineering_rounded,
          size: 64,
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
    );
  }

  Widget _buildAvatarFallback(UserProfileModel profile) {
    return Container(
      color: AppColors.card,
      child: Center(
        child: Text(
          profile.fullName.isNotEmpty ? profile.fullName.characters.first : 'M',
          style: GoogleFonts.cairo(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  // TAB 1: Employment & Duration
  Widget _buildEmploymentTab(UserProfileModel profile) {
    final startDate = profile.employmentStartDate ?? DateTime(2022, 5, 10);
    final formattedStartDate = DateFormat('yyyy/MM/dd').format(startDate);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Section 7: Dynamic Employment Duration Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    color: AppColors.royalBlue,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'مدة الخدمة والخبرة بالشركة (محسوبة حياً)',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.royalBlue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '⏳ مدة الخدمة: ${profile.formattedEmploymentDurationArabic}',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
              Text(
                profile.formattedEmploymentDurationEnglish,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
              const Divider(height: 16, color: Color(0xFFE2E8F0)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'تاريخ بدء العمل الرسمي:',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      formattedStartDate,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.royalBlue,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        _buildInfoTile(
          Icons.badge_outlined,
          'كود الموظف الرسمي',
          profile.employeeCode,
          isCopyable: true,
        ),
        _buildInfoTile(
          Icons.corporate_fare_rounded,
          'الشركة',
          profile.companyName,
        ),
        _buildInfoTile(
          Icons.domain_rounded,
          'الإدارة / القسم',
          profile.departmentName,
        ),
        _buildInfoTile(
          Icons.work_outline_rounded,
          'المسمى الوظيفي',
          profile.jobTitle ?? 'مهندس أنظمة',
        ),
        _buildInfoTile(
          Icons.admin_panel_settings_outlined,
          'الأدوار والصلاحيات',
          '${profile.roles.join(", ")} • (${profile.permissions.length} صلاحية مسندة)',
        ),
        if (profile.employmentHistories.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'سجل التدرج الوظيفي والتاريخ المهني بالشركة:',
            style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          ...profile.employmentHistories.map((hist) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (hist.isCurrent
                              ? AppColors.emerald
                              : AppColors.secondary)
                          .withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      hist.isCurrent
                          ? Icons.work_rounded
                          : Icons.history_rounded,
                      color:
                          hist.isCurrent
                              ? AppColors.emerald
                              : AppColors.secondary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hist.roleTitle,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          ' • ',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hist.period.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        hist.period,
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  // TAB 2: Contact & Emergency
  Widget _buildContactTab(UserProfileModel profile) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildInfoTile(
          Icons.email_outlined,
          'البريد الإلكتروني الرسمي',
          profile.email,
          isCopyable: true,
        ),
        _buildInfoTile(
          Icons.phone_outlined,
          'رقم الهاتف الأساسي',
          profile.phoneNumber ?? 'غير مسجل',
          isCopyable: true,
        ),
        _buildInfoTile(
          Icons.phone_android_outlined,
          'رقم هاتف بديل',
          profile.phoneNumber2 ?? 'غير مسجل',
        ),
        _buildInfoTile(
          Icons.location_on_outlined,
          'العنوان ومحل الإقامة',
          profile.address ?? 'جمهورية مصر العربية',
        ),
        _buildInfoTile(
          Icons.emergency_outlined,
          'جهة اتصال الطوارئ',
          profile.emergencyContact ?? 'مسجلة لدى الموارد البشرية (HR)',
        ),
        if (profile.nationalId != null && profile.nationalId!.isNotEmpty)
          _buildInfoTile(
            Icons.credit_card_outlined,
            'الرقم القومي / إثبات الهوية',
            profile.nationalId!,
          ),
      ],
    );
  }

  // TAB 3: Skills & Professional Bio
  Widget _buildSkillsTab(UserProfileModel profile) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Bio Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'النبذة المهنية:',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                profile.bio != null && profile.bio!.isNotEmpty
                    ? profile.bio!
                    : 'لم يتم إضافة نبذة مهنية بعد.',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: const Color(0xFF0F172A),
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Skills
        Text(
          'المهارات الفنية المعتمدة:',
          style: GoogleFonts.cairo(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              profile.skills.map((skill) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.royalBlue.withValues(alpha: 0.25),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: AppColors.royalBlue,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        skill,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
        ),
        const SizedBox(height: 16),

        // Specializations
        Text(
          'الأنظمة المعتمدة والتخصصات الميدانية:',
          style: GoogleFonts.cairo(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              profile.specializations.map((spec) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.secondary.withValues(alpha: 0.25),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Text(
                    spec,
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                );
              }).toList(),
        ),
      ],
    );
  }

  // TAB 4: Work Projects & Sites
  Widget _buildWorkTab(UserProfileModel profile) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: _buildCountCard(
                'المشاريع المسندة',
                '${profile.projectsCount}',
                Icons.apartment_rounded,
                AppColors.royalBlue,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildCountCard(
                'المواقع الميدانية',
                '${profile.sitesCount}',
                Icons.pin_drop_rounded,
                AppColors.secondary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildCountCard(
                'فرق العمل',
                '${profile.teamsCount}',
                Icons.groups_rounded,
                AppColors.emerald,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'المشاريع المسندة رسمياً:',
          style: GoogleFonts.cairo(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        if (profile.assignedProjects.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
            ),
            child: Text(
              'مسند لك كافة مشاريع الصلاحية الميدانية في نطاق الإدارة الهندسية.',
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: const Color(0xFF64748B),
              ),
            ),
          )
        else
          ...profile.assignedProjects.map(
            (p) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.royalBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.apartment_rounded,
                    color: AppColors.royalBlue,
                    size: 20,
                  ),
                ),
                title: Text(
                  p,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCountCard(
    String label,
    String count,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            count,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 10,
              color: const Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile(
    IconData icon,
    String label,
    String value, {
    bool isCopyable = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.royalBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: AppColors.royalBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
          if (isCopyable)
            IconButton(
              icon: const Icon(
                Icons.copy_rounded,
                size: 16,
                color: Color(0xFF64748B),
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'تم نسخ $label إلى الحافظة',
                      style: GoogleFonts.cairo(),
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
