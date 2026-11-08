import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../projects/data/projects_repository.dart';
import '../../../projects/data/project_model.dart';
import '../../data/customer_portal_models.dart';
import '../../data/customer_portal_repository.dart';

class CreateCustomerDialog extends StatefulWidget {
  final VoidCallback? onCustomerCreated;

  const CreateCustomerDialog({super.key, this.onCustomerCreated});

  static Future<UnifiedCustomerModel?> show(
    BuildContext context, {
    VoidCallback? onCustomerCreated,
  }) {
    return showDialog<UnifiedCustomerModel>(
      context: context,
      barrierDismissible: false,
      builder:
          (_) => CreateCustomerDialog(onCustomerCreated: onCustomerCreated),
    );
  }

  @override
  State<CreateCustomerDialog> createState() => _CreateCustomerDialogState();
}

class _CreateCustomerDialogState extends State<CreateCustomerDialog> {
  final _formKey = GlobalKey<FormState>();
  final _contactPersonController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _jobTitleController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _addressController = TextEditingController();

  final CustomerPortalRepository _repo = CustomerPortalRepository();
  final ProjectsRepository _projectsRepo = ProjectsRepository();

  List<ProjectModel> _projects = [];
  String? _selectedProjectId;
  File? _avatarFile;
  bool _isLoading = false;
  bool _isLoadingProjects = true;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  @override
  void dispose() {
    _contactPersonController.dispose();
    _companyNameController.dispose();
    _jobTitleController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    try {
      final projects = await _projectsRepo.getProjects();
      if (mounted) {
        setState(() {
          _projects = projects;
          if (_projects.isNotEmpty) {
            _selectedProjectId = _projects.first.id;
          }
          _isLoadingProjects = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingProjects = false);
    }
  }

  Future<void> _pickAvatar() async {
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
                    'اختيار صورة البروفايل للعميل',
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
                      'التقاط بالكاميرا',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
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
                      'اختيار من المعرض',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                    ),
                    onTap: () => Navigator.pop(ctx, ImageSource.gallery),
                  ),
                ],
              ),
            ),
          ),
    );

    if (source == null) return;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source);
      if (picked != null && mounted) {
        setState(() => _avatarFile = File(picked.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر اختيار الصورة: $e', style: GoogleFonts.cairo()),
          ),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final customer = await _repo.createUnifiedCustomer(
        contactPerson: _contactPersonController.text.trim(),
        companyName: _companyNameController.text.trim(),
        jobTitle: _jobTitleController.text.trim(),
        projectId: _selectedProjectId,
        email: _emailController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        username: _usernameController.text.trim(),
        password: _passwordController.text.trim(),
        address: _addressController.text.trim(),
        avatarImage: _avatarFile,
      );

      if (!mounted) return;

      if (customer != null) {
        widget.onCustomerCreated?.call();
        Navigator.pop(context, customer);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.emerald,
            duration: const Duration(seconds: 4),
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'تم إنشاء حساب العميل (${customer.contactPerson}) وربط مشروعه بنجاح ✓',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.rose,
            content: Text(
              'تعذر إنشاء حساب العميل، يرجى مراجعة البيانات.',
              style: GoogleFonts.cairo(),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.rose,
            content: Text('خطأ أثناء الإنشاء: $e', style: GoogleFonts.cairo()),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
          maxWidth: 520,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.royalBlue.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_add_alt_1_rounded,
                      color: AppColors.royalBlue,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تسجيل عميل جديد (Unified Customer)',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'إنشاء حساب دخول العميل مع الصورة والمسمى الوظيفي',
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
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 14),

              // Form fields
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    children: [
                      // Avatar Picker
                      Center(
                        child: Stack(
                          children: [
                            GestureDetector(
                              onTap: _pickAvatar,
                              child: CircleAvatar(
                                radius: 40,
                                backgroundColor: Colors.indigo.shade50,
                                backgroundImage:
                                    _avatarFile != null
                                        ? FileImage(_avatarFile!)
                                        : null,
                                child:
                                    _avatarFile == null
                                        ? const Icon(
                                          Icons.person_outline_rounded,
                                          size: 40,
                                          color: AppColors.royalBlue,
                                        )
                                        : null,
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: _pickAvatar,
                                child: CircleAvatar(
                                  radius: 14,
                                  backgroundColor: AppColors.royalBlue,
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
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          'الصورة الشخصية للعميل (Avatar)',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: const Color(0xFF64748B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Contact Person
                      TextFormField(
                        controller: _contactPersonController,
                        decoration: InputDecoration(
                          labelText: 'اسم جهة الاتصال / الشخص المسؤول *',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          hintText: 'مثال: م. أحمد فؤاد',
                          hintStyle: GoogleFonts.cairo(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                          prefixIcon: const Icon(
                            Icons.badge_outlined,
                            size: 20,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'مطلوب إدخال الاسم'
                                    : null,
                      ),
                      const SizedBox(height: 12),

                      // Company Name
                      TextFormField(
                        controller: _companyNameController,
                        decoration: InputDecoration(
                          labelText: 'اسم الشركة / المؤسسة *',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          hintText: 'مثال: شركة أوراسكوم للإنشاءات',
                          hintStyle: GoogleFonts.cairo(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                          prefixIcon: const Icon(
                            Icons.business_outlined,
                            size: 20,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        validator:
                            (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'مطلوب إدخال اسم الشركة'
                                    : null,
                      ),
                      const SizedBox(height: 12),

                      // Job Title (Point 2 from Backend)
                      TextFormField(
                        controller: _jobTitleController,
                        decoration: InputDecoration(
                          labelText: 'المسمى الوظيفي / المهنة (jobTitle)',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          hintText: 'مثال: استشاري معماري / مدير مشروعات',
                          hintStyle: GoogleFonts.cairo(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                          prefixIcon: const Icon(
                            Icons.work_outline_rounded,
                            size: 20,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Project Selection
                      if (_isLoadingProjects)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      else if (_projects.isNotEmpty)
                        DropdownButtonFormField<String>(
                          value: _selectedProjectId,
                          decoration: InputDecoration(
                            labelText: 'المشروع المرتبط بالعميل',
                            labelStyle: GoogleFonts.cairo(fontSize: 12),
                            prefixIcon: const Icon(
                              Icons.apartment_rounded,
                              size: 20,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          items:
                              _projects
                                  .map(
                                    (p) => DropdownMenuItem(
                                      value: p.id,
                                      child: Text(
                                        p.name,
                                        style: GoogleFonts.cairo(fontSize: 12),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                          onChanged:
                              (val) => setState(() => _selectedProjectId = val),
                        ),
                      const SizedBox(height: 12),

                      // Email & Phone
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: 'البريد الإلكتروني',
                                labelStyle: GoogleFonts.cairo(fontSize: 11),
                                prefixIcon: const Icon(
                                  Icons.email_outlined,
                                  size: 18,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText: 'رقم الهاتف',
                                labelStyle: GoogleFonts.cairo(fontSize: 11),
                                prefixIcon: const Icon(
                                  Icons.phone_outlined,
                                  size: 18,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Username & Password
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _usernameController,
                              decoration: InputDecoration(
                                labelText: 'اسم المستخدم للعميل *',
                                labelStyle: GoogleFonts.cairo(fontSize: 11),
                                hintText: 'مثال: ahmed.fouad',
                                prefixIcon: const Icon(
                                  Icons.account_circle_outlined,
                                  size: 18,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
                                ),
                              ),
                              validator:
                                  (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'مطلوب'
                                          : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                labelText: 'كلمة المرور *',
                                labelStyle: GoogleFonts.cairo(fontSize: 11),
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                  size: 18,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                    size: 18,
                                  ),
                                  onPressed:
                                      () => setState(
                                        () =>
                                            _obscurePassword =
                                                !_obscurePassword,
                                      ),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
                                ),
                              ),
                              validator:
                                  (v) =>
                                      (v == null || v.length < 6)
                                          ? '6 خانات على الأقل'
                                          : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Address
                      TextFormField(
                        controller: _addressController,
                        decoration: InputDecoration(
                          labelText: 'العنوان / المقر',
                          labelStyle: GoogleFonts.cairo(fontSize: 12),
                          hintText: 'مثال: التجمع الخامس، القاهرة',
                          prefixIcon: const Icon(
                            Icons.location_on_outlined,
                            size: 20,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed:
                          _isLoading ? null : () => Navigator.pop(context),
                      child: Text(
                        'إلغاء',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.royalBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _isLoading ? null : _submit,
                      icon:
                          _isLoading
                              ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                              : const Icon(Icons.check_rounded, size: 18),
                      label: Text(
                        _isLoading ? 'جاري الإنشاء...' : 'إنشاء وتفعيل الحساب',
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
