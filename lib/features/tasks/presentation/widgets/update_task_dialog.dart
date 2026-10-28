import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/task_model.dart';

class UpdateTaskDialog extends StatefulWidget {
  final TaskModel task;
  final Function(String status, int progress, String notes) onSave;

  const UpdateTaskDialog({
    super.key,
    required this.task,
    required this.onSave,
  });

  @override
  State<UpdateTaskDialog> createState() => _UpdateTaskDialogState();
}

class _UpdateTaskDialogState extends State<UpdateTaskDialog> {
  late String _status;
  late double _progress;
  late TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _status = widget.task.status;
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
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.cardBorder),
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
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const Divider(color: AppColors.cardBorder, height: 24),

              // Status Dropdown
              Text(
                'حالة الإنجاز',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _status,
                    dropdownColor: AppColors.surface,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(
                        value: 'Pending',
                        child: Text('معلقة (Pending)'),
                      ),
                      DropdownMenuItem(
                        value: 'InProgress',
                        child: Text('قيد التنفيذ (InProgress)'),
                      ),
                      DropdownMenuItem(
                        value: 'Completed',
                        child: Text('مكتملة (Completed)'),
                      ),
                      DropdownMenuItem(
                        value: 'Cancelled',
                        child: Text('ملغاة (Cancelled)'),
                      ),
                    ],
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
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${_progress.toInt()}%',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              Slider(
                value: _progress,
                min: 0,
                max: 100,
                divisions: 20,
                activeColor: AppColors.primary,
                inactiveColor: AppColors.inputBackground,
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
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'اكتب مستجدات الأعمال هنا...',
                ),
              ),
              const SizedBox(height: 22),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('إلغاء', style: GoogleFonts.cairo()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        widget.onSave(
                          _status,
                          _progress.toInt(),
                          _notesController.text.trim(),
                        );
                        Navigator.pop(context);
                      },
                      child: Text('حفظ التحديث', style: GoogleFonts.cairo()),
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
