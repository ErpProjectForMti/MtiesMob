import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/help/app_help_bottom_sheet.dart';
import '../../../core/utils/date_helper.dart';
import '../data/search_model.dart';
import '../data/search_repository.dart';

class GlobalSearchScreen extends StatefulWidget {
  final String? initialQuery;
  const GlobalSearchScreen({super.key, this.initialQuery});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  final SearchRepository _repo = SearchRepository();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  String _selectedType = 'All';
  bool _isLoading = false;
  List<SearchResultItemModel> _results = [];
  int _totalCount = 0;
  bool _hasSearched = false;
  String? _errorMessage;

  final List<Map<String, String>> _categories = const [
    {'key': 'All', 'label': 'الكل'},
    {'key': 'Project', 'label': 'المشاريع'},
    {'key': 'Site', 'label': 'المواقع'},
    {'key': 'Task', 'label': 'المهام'},
    {'key': 'DailySiteReport', 'label': 'التقارير اليومية'},
    {'key': 'Document', 'label': 'المستندات'},
    {'key': 'Ticket', 'label': 'تذاكر الدعم'},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _searchController.text = widget.initialQuery!;
      _performSearch(widget.initialQuery!);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        _performSearch(query);
      }
    });
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _results = [];
        _totalCount = 0;
        _isLoading = false;
        _hasSearched = false;
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _hasSearched = true;
      _errorMessage = null;
    });

    try {
      final res = await _repo.search(query: query, entityType: _selectedType);
      if (mounted) {
        setState(() {
          _results = res.results;
          _totalCount = res.totalResults;
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _results = [];
          _totalCount = 0;
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  IconData _getTypeIcon(String type) {
    final t = type.toLowerCase();
    if (t.contains('project')) return Icons.apartment_rounded;
    if (t.contains('site')) return Icons.pin_drop_rounded;
    if (t.contains('task')) return Icons.assignment_turned_in_rounded;
    if (t.contains('report')) return Icons.description_rounded;
    if (t.contains('document') || t.contains('drawing')) {
      return Icons.folder_shared_rounded;
    }
    if (t.contains('ticket')) return Icons.support_agent_rounded;
    return Icons.search_rounded;
  }

  Color _getTypeColor(String type) {
    final t = type.toLowerCase();
    if (t.contains('project')) return AppColors.primary;
    if (t.contains('site')) return AppColors.teal;
    if (t.contains('task')) return AppColors.purple;
    if (t.contains('report')) return AppColors.emerald;
    if (t.contains('document')) return AppColors.secondary;
    if (t.contains('ticket')) return AppColors.rose;
    return AppColors.textSecondary;
  }

  String _getTypeLabel(String type) {
    final t = type.toLowerCase();
    if (t.contains('project')) return 'مشروع';
    if (t.contains('site')) return 'موقع ميداني';
    if (t.contains('task')) return 'مهمة';
    if (t.contains('report')) return 'تقرير يومي';
    if (t.contains('document')) return 'مستند';
    if (t.contains('drawing')) return 'مخطط CAD';
    if (t.contains('ticket')) return 'تذكرة دعم';
    return type;
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.currentTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 60,
          leadingWidth: 54,
          titleSpacing: 4,
          leading: const MtiBackButton(),
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          title: TextField(
            controller: _searchController,
            autofocus: true,
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'ابحث في المشاريع، المواقع، التقارير، التذاكر...',
              hintStyle: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppColors.primaryText,
                size: 22,
              ),
              suffixIcon:
                  _searchController.text.isNotEmpty
                      ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _performSearch('');
                        },
                      )
                      : null,
            ),
          ),
          actions: const [
            HelpAppBarAction(topicId: 'global_search_overview'),
            SizedBox(width: 10),
          ],
        ),
        body: CorporateGlassBackground(
          child: Column(
            children: [
              // Filter Chips Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: AppColors.surface,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children:
                        _categories.map((c) {
                          final isSel = _selectedType == c['key'];
                          return Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: ChoiceChip(
                              label: Text(c['label']!),
                              selected: isSel,
                              selectedColor: AppColors.royalBlue,
                              backgroundColor: AppColors.surface,
                              labelStyle: GoogleFonts.cairo(
                                fontSize: 11,
                                color:
                                    isSel
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                fontWeight:
                                    isSel ? FontWeight.bold : FontWeight.w600,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: BorderSide(
                                  color:
                                      isSel
                                          ? AppColors.royalBlue
                                          : AppColors.surface,
                                ),
                              ),
                              onSelected: (val) {
                                setState(() => _selectedType = c['key']!);
                                _performSearch(_searchController.text);
                              },
                            ),
                          );
                        }).toList(),
                  ),
                ),
              ),
              if (_isLoading)
                const LinearProgressIndicator(
                  minHeight: 2,
                  color: AppColors.royalBlue,
                ),

              if (_hasSearched && _results.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Text(
                    'إجمالي النتائج: $_totalCount',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),

              // Results List
              Expanded(
                child:
                    !_hasSearched
                        ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.manage_search_rounded,
                                  size: 64,
                                  color: AppColors.primaryText.withValues(alpha: 0.5),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'البحث الشامل والمطابقة المباشرة',
                                  style: GoogleFonts.cairo(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'ابحث باسم المشروع أو كود الموقع أو رقم التذكرة أو كود المخطط الهندسي.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        : _errorMessage != null && !_isLoading
                        ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.cloud_off_rounded,
                                  size: 48,
                                  color: AppColors.rose,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                ElevatedButton.icon(
                                  onPressed:
                                      () => _performSearch(
                                        _searchController.text,
                                      ),
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: Text(
                                    'إعادة المحاولة',
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.royalBlue,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        : _results.isEmpty && !_isLoading
                        ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_off_rounded,
                                  size: 48,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'لا توجد نتائج مطابقة للبحث',
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'تأكد من كتابة الكلمة بشكل صحيح أو غيّر تصنيف البحث.',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        : RefreshIndicator(
                            color: AppColors.royalBlue,
                            backgroundColor: AppColors.surface,
                            onRefresh: () => _performSearch(_searchController.text),
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: _results.length,
                      itemBuilder: (context, index) {
                        final item = _results[index];
                        final icon = _getTypeIcon(item.type);
                        final color = _getTypeColor(item.type);
                        final label = _getTypeLabel(item.type);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.cardBorder,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: color.withValues(alpha: 0.15),
                              child: Icon(icon, color: color, size: 20),
                            ),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              '${item.subtitle ?? ""} ${item.createdAt != null ? "• ${DateHelper.formatArabic(item.createdAt)}" : ""}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: color.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Text(
                                label,
                                style: GoogleFonts.cairo(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: color,
                                ),
                              ),
                            ),
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'الانتقال إلى: ${item.title}',
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor: AppColors.royalBlue,
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    ),
  ),
);
  }
}
