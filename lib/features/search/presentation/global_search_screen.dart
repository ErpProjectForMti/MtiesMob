import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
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
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _hasSearched = true;
    });

    final res = await _repo.search(query: query, entityType: _selectedType);

    if (mounted) {
      setState(() {
        _results = res.results;
        _totalCount = res.totalResults;
        _isLoading = false;
      });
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
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          style: GoogleFonts.cairo(fontSize: 14, color: AppColors.textPrimary),
          onChanged: _onSearchChanged,
          decoration: InputDecoration(
            hintText: 'ابحث في المشاريع، المواقع، التقارير، التذاكر...',
            hintStyle: GoogleFonts.cairo(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.primary,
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
        ],
      ),
      body: Column(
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
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.card,
                          labelStyle: GoogleFonts.cairo(
                            fontSize: 11,
                            color:
                                isSel
                                    ? Colors.black87
                                    : AppColors.textSecondary,
                            fontWeight:
                                isSel ? FontWeight.bold : FontWeight.normal,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                              color:
                                  isSel
                                      ? AppColors.primary
                                      : AppColors.cardBorder,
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
              color: AppColors.primary,
            ),

          if (_hasSearched && _results.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(
                'إجمالي النتائج: $_totalCount',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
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
                              color: AppColors.primary.withValues(alpha: 0.5),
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
                                color: AppColors.textMuted,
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
                            const Icon(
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
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'تأكد من كتابة الكلمة بشكل صحيح أو غيّر تصنيف البحث.',
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _results.length,
                      itemBuilder: (context, index) {
                        final item = _results[index];
                        final icon = _getTypeIcon(item.type);
                        final color = _getTypeColor(item.type);
                        final label = _getTypeLabel(item.type);

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(color: AppColors.cardBorder),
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
                              ),
                            ),
                            subtitle: Text(
                              '${item.subtitle ?? ""} ${item.createdAt != null ? "• ${DateHelper.formatArabic(item.createdAt)}" : ""}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: AppColors.textMuted,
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
                                  backgroundColor: AppColors.card,
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }
}
