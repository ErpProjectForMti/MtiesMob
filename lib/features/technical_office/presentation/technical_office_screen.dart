import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/presentation/main_navigation_screen.dart';

class TechnicalOfficeScreen extends StatefulWidget {
  const TechnicalOfficeScreen({super.key});

  @override
  State<TechnicalOfficeScreen> createState() => _TechnicalOfficeScreenState();
}

class _TechnicalOfficeScreenState extends State<TechnicalOfficeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DioClient _dio = DioClient();
  List<dynamic> _drawings = [];
  bool _isLoading = false;
  String _selectedDiscipline = 'All';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadDrawings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadDrawings() async {
    setState(() => _isLoading = true);
    try {
      final res = await _dio.dio.get(ApiConstants.drawings);
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        if (d is List) {
          _drawings = d;
        } else if (d is Map && d['data'] is List) {
          _drawings = d['data'];
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'العودة للرئيسية',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              MainNavigationScreen.onSwitchTab?.call(0);
            }
          },
        ),
        title: Text(
          'المكتب الفني والـ CAD',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث المخططات',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadDrawings,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 12),
          tabs: const [
            Tab(icon: Icon(Icons.layers_outlined, size: 20), text: 'المخططات الهندسية'),
            Tab(icon: Icon(Icons.description_outlined, size: 20), text: 'المواصفات الفنية'),
            Tab(icon: Icon(Icons.calculate_outlined, size: 20), text: 'جداول الكميات BOQ'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDrawingsTab(),
          _buildDataSheetsTab(),
          _buildBoqTab(),
        ],
      ),
    );
  }

  Widget _buildDrawingsTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    final disciplines = [
      {'key': 'All', 'label': 'الكل'},
      {'key': 'Architectural', 'label': 'معماري'},
      {'key': 'Structural', 'label': 'إنشائي'},
      {'key': 'Mechanical', 'label': 'ميكانيك'},
      {'key': 'Electrical', 'label': 'كهرباء'},
      {'key': 'Plumbing', 'label': 'صحي'},
    ];

    // Mock data for initial presentation if backend returns empty
    final mockDrawings = [
      {'number': 'STR-DWG-001', 'title': 'مخطط تسليح اللبشة المسلحة والأساسات', 'discipline': 'Structural', 'rev': 'Rev 2.0', 'status': 'Approved'},
      {'number': 'ARC-DWG-102', 'title': 'المسقط الأفقي للدور الأرضي والواجهات الرئيسية', 'discipline': 'Architectural', 'rev': 'Rev 1.1', 'status': 'Approved'},
      {'number': 'MEP-DWG-201', 'title': 'شبكة إطفاء الحريق وتغذية المياه الرئيسية', 'discipline': 'Plumbing', 'rev': 'Rev 1.0', 'status': 'PendingReview'},
      {'number': 'ELE-DWG-305', 'title': 'لوحات التوزيع الرئيسية ومسارات الكابلات', 'discipline': 'Electrical', 'rev': 'Rev 2.1', 'status': 'Approved'},
      {'number': 'STR-DWG-008', 'title': 'تفاصيل تسليح الأعمدة والكمرات الساقطة', 'discipline': 'Structural', 'rev': 'Rev 1.0', 'status': 'Approved'},
    ];

    final displayList = _drawings.isNotEmpty ? _drawings : mockDrawings;
    final filtered = displayList.where((d) {
      if (_selectedDiscipline == 'All') return true;
      return d['discipline'] == _selectedDiscipline;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Discipline Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: disciplines.map((disc) {
              final isSel = _selectedDiscipline == disc['key'];
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: Text(disc['label']!),
                  selected: isSel,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.card,
                  labelStyle: GoogleFonts.cairo(
                    color: isSel ? Colors.black87 : AppColors.textPrimary,
                    fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
                  onSelected: (val) =>
                      setState(() => _selectedDiscipline = disc['key']!),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),

        ...filtered.map((item) {
          final isApproved = item['status'] == 'Approved';
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.cardBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item['number'] ?? 'DWG',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (isApproved ? AppColors.emerald : AppColors.primary)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item['rev'] ?? 'Rev 1.0',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            color: isApproved ? AppColors.emerald : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    item['title'] ?? 'مخطط تنفيذي',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'التخصص: ${item['discipline']}',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.card,
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: const BorderSide(color: AppColors.cardBorder),
                          ),
                        ),
                        icon: const Icon(Icons.visibility_outlined, size: 16),
                        label: Text('معاينة المخطط', style: GoogleFonts.cairo(fontSize: 12)),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('فتح عارض الـ CAD والمخططات الهندسية: ${item['number']}',
                                  style: GoogleFonts.cairo()),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDataSheetsTab() {
    final datasheets = [
      {'title': 'اعتماد كابلات السويدي للمشروع الرئيسي', 'consultant': 'الاستشاري الهندسي العام', 'code': 'DS-ELEC-01', 'date': '2026-10-15'},
      {'title': 'مواصفات الخرسانة الجاهزة C35 المقاومة للكبريتات', 'consultant': 'مختبر جودة المواد', 'code': 'DS-CIV-04', 'date': '2026-10-20'},
      {'title': 'عزل الرطوبة والحرارة للأسطح المعتمد (ديرمابيت)', 'consultant': 'مكتب التصميم المعماري', 'code': 'DS-ARC-09', 'date': '2026-10-22'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'لوائح المواصفات الفنية والمواد المعتمدة من الاستشاري:',
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...datasheets.map((ds) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.cardBorder,
                  child: Icon(Icons.verified_user_rounded, color: AppColors.emerald, size: 20),
                ),
                title: Text(ds['title']!, style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('الاستشاري: ${ds['consultant']} | الكود: ${ds['code']}', style: GoogleFonts.cairo(fontSize: 11)),
                trailing: const Icon(Icons.file_download_outlined, color: AppColors.primary),
              ),
            )),
      ],
    );
  }

  Widget _buildBoqTab() {
    final boqItems = [
      {'item': 'أعمال الحفر في التربة العادية والصخرية', 'unit': 'م³', 'planned': '12,500', 'executed': '11,800', 'progress': 0.94},
      {'item': 'خرسانة مسلحة للأساسات واللبشة', 'unit': 'م³', 'planned': '4,200', 'executed': '3,950', 'progress': 0.94},
      {'item': 'حديد تسليح عالي المقاومة فيونكة وعز', 'unit': 'طن', 'planned': '680', 'executed': '610', 'progress': 0.89},
      {'item': 'أعمال المباني الداخلية طوب أسمنتي مصمت', 'unit': 'م²', 'planned': '18,000', 'executed': '9,500', 'progress': 0.52},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'مطابقة جداول الكميات (BOQ) بالتنفيذ الفعلي بالموقع:',
          style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...boqItems.map((b) {
          final progress = b['progress'] as double;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          b['item'] as String,
                          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                      Text(
                        '${(progress * 100).toInt()}%',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress,
                    backgroundColor: AppColors.cardBorder,
                    valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'المنفذ: ${b['executed']} من إجمالي مخطط: ${b['planned']} ${b['unit']}',
                    style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
