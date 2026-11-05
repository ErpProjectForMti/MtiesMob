import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/customer_portal_models.dart';
import '../../logic/customer_portal_cubit.dart';

class CreateCustomerTicketDialog extends StatefulWidget {
  final List<CustomerProjectModel> projects;
  final List<CustomerSiteModel> sites;
  final CustomerPortalCubit? cubit;

  const CreateCustomerTicketDialog({
    super.key,
    required this.projects,
    required this.sites,
    this.cubit,
  });

  @override
  State<CreateCustomerTicketDialog> createState() =>
      _CreateCustomerTicketDialogState();
}

class _CreateCustomerTicketDialogState
    extends State<CreateCustomerTicketDialog> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _selectedProjectId;
  String? _selectedSiteId;
  String _selectedPriority = 'Medium';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.projects.isNotEmpty) {
      _selectedProjectId = widget.projects.first.id;
    }
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProjectId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('برجاء اختيار المشروع', style: GoogleFonts.cairo()),
          backgroundColor: AppColors.rose,
        ),
      );
      return;
    }

    final projectSites =
        widget.sites.where((s) => s.projectId == _selectedProjectId).toList();
    final siteId =
        _selectedSiteId ??
        (projectSites.isNotEmpty ? projectSites.first.id : null);

    setState(() => _isSubmitting = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    final portalCubit = widget.cubit ?? context.read<CustomerPortalCubit>();
    final ok = await portalCubit.createTicket(
      projectId: _selectedProjectId!,
      siteId: siteId,
      priority: _selectedPriority,
      subject: _subjectController.text.trim(),
      description: _descriptionController.text.trim(),
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (ok) {
        nav.pop(true);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'تم إرسال تذكرة الدعم الفني بنجاح، جاري المتابعة من فريق الموقع ✅',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ أثناء إرسال التذكرة',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableSites =
        widget.sites.where((s) => s.projectId == _selectedProjectId).toList();

    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.support_agent_rounded, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'فتح تذكرة دعم فني جديدة',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'اختر المشروع والموقع لوصف الطلب أو الاستفسار:',
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),

              // Project
              DropdownButtonFormField<String>(
                value: _selectedProjectId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'المشروع *',
                  labelStyle: GoogleFonts.cairo(fontSize: 12),
                  prefixIcon: const Icon(Icons.apartment_rounded, size: 18),
                ),
                items:
                    widget.projects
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
                onChanged: (val) {
                  setState(() {
                    _selectedProjectId = val;
                    _selectedSiteId = null;
                  });
                },
              ),
              const SizedBox(height: 12),

              // Site
              if (availableSites.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  value: _selectedSiteId ?? availableSites.first.id,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'الموقع الميداني المحدد',
                    labelStyle: GoogleFonts.cairo(fontSize: 12),
                    prefixIcon: const Icon(Icons.pin_drop_rounded, size: 18),
                  ),
                  items:
                      availableSites
                          .map(
                            (s) => DropdownMenuItem(
                              value: s.id,
                              child: Text(
                                s.name,
                                style: GoogleFonts.cairo(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                  onChanged: (val) => setState(() => _selectedSiteId = val),
                ),
                const SizedBox(height: 12),
              ],

              // Priority
              DropdownButtonFormField<String>(
                value: _selectedPriority,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'الأولوية والأهمية',
                  labelStyle: GoogleFonts.cairo(fontSize: 12),
                  prefixIcon: const Icon(Icons.flag_outlined, size: 18),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'Low',
                    child: Text(
                      'منخفض',
                      style: GoogleFonts.cairo(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Medium',
                    child: Text(
                      'متوسط (عادي)',
                      style: GoogleFonts.cairo(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'High',
                    child: Text(
                      'مرتفع (هام)',
                      style: GoogleFonts.cairo(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Urgent',
                    child: Text(
                      'عاجل طارئ',
                      style: GoogleFonts.cairo(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedPriority = val);
                },
              ),
              const SizedBox(height: 12),

              // Subject
              TextFormField(
                controller: _subjectController,
                validator:
                    (v) =>
                        (v == null || v.trim().isEmpty)
                            ? 'عنوان المشكلة مطلوب'
                            : null,
                style: GoogleFonts.cairo(fontSize: 12),
                decoration: InputDecoration(
                  labelText: 'موضوع التذكرة *',
                  hintText: 'e.g. استفسار بخصوص موعد توريد كاميرات المبنى',
                  labelStyle: GoogleFonts.cairo(fontSize: 12),
                ),
              ),
              const SizedBox(height: 12),

              // Description
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                style: GoogleFonts.cairo(fontSize: 12),
                decoration: InputDecoration(
                  labelText: 'شرح وتفاصيل الطلب',
                  labelStyle: GoogleFonts.cairo(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: Text('إلغاء', style: GoogleFonts.cairo()),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.black87,
          ),
          onPressed: _isSubmitting ? null : _submit,
          child: Text(
            _isSubmitting ? 'جاري الإرسال...' : 'إرسال التذكرة',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
