import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/task_model.dart';

class UpdateTaskDialog extends StatefulWidget {
  final TaskModel task;
  final Function(String status, int progress, String notes) onSave;

  const UpdateTaskDialog({super.key, required this.task, required this.onSave});

  @override
  State<UpdateTaskDialog> createState() => _UpdateTaskDialogState();
}

class _UpdateTaskDialogState extends State<UpdateTaskDialog> {
  static const List<Map<String, String>> _statusOptions = [
    {'value': 'Backlog', 'label': 'قائمة الانتظار (Backlog)'},
    {'value': 'ToDo', 'label': 'مطلوب تنفيذها (ToDo)'},
    {'value': 'InProgress', 'label': 'قيد التنفيذ (InProgress)'},
    {'value': 'Blocked', 'label': 'متوقفة / عائق (Blocked)'},
    {'value': 'Review', 'label': 'قيد المراجعة (Review)'},
    {'value': 'Completed', 'label': 'مكتملة (Completed)'},
    {'value': 'Cancelled', 'label': 'ملغاة (Cancelled)'},
  ];

  late String _status;
  late double _progress;
  late TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    final rawStatus = widget.task.status.trim();
    final matched = _statusOptions.firstWhere(
      (opt) => opt['value']!.toLowerCase() == rawStatus.toLowerCase(),
      orElse: () => const {'value': 'ToDo', 'label': ''},
    );
    _status = matched['value']!;
    _progress = widget.task.progressPercentage;
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'تحديث حالة المهمة الميدانية',
                style: GoogleFonts.cairo(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF475569),
                ),
              ),
              const Divider(color: Color(0xFFF1F5F9), height: 24),

              // Status Dropdown
              Text(
                'حالة الإنجاز',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _status,
                    dropdownColor: Colors.white,
                    isExpanded: true,
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0F172A),
                    ),
                    items:
                        _statusOptions
                            .map(
                              (opt) => DropdownMenuItem<String>(
                                value: opt['value'],
                                child: Text(opt['label']!),
                              ),
                            )
                            .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _status = val;
                          if (val == 'Completed') _progress = 100;
                        });
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Progress Slider
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'نسبة الإنجاز المئوية',
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF475569),
                    ),
                  ),
                  Text(
                    '${_progress.toInt()}%',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.royalBlue,
                    ),
                  ),
                ],
              ),
              Slider(
                value: _progress,
                min: 0,
                max: 100,
                divisions: 20,
                activeColor: AppColors.royalBlue,
                inactiveColor: const Color(0xFFE2E8F0),
                onChanged: (val) {
                  setState(() {
                    _progress = val;
                    if (val == 100) {
                      _status = 'Completed';
                    } else if (val > 0 && _status == 'Pending') {
                      _status = 'InProgress';
                    }
                  });
                },
              ),
              const SizedBox(height: 12),

              // Notes Input
              Text(
                'ملاحظات المهندس الميداني',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _notesController,
                maxLines: 3,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  hintText: 'اكتب مستجدات الأعمال هنا...',
                  hintStyle: GoogleFonts.cairo(
                    fontSize: 12,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'إلغاء',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.royalBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        widget.onSave(
                          _status,
                          _progress.toInt(),
                          _notesController.text.trim(),
                        );
                        Navigator.pop(context);
                      },
                      child: Text(
                        'حفظ التحديث',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                        ),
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
