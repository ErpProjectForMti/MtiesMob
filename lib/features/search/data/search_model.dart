class GlobalSearchResultModel {
  final String query;
  final int totalResults;
  final List<SearchResultItemModel> results;

  GlobalSearchResultModel({
    this.query = '',
    this.totalResults = 0,
    this.results = const [],
  });

  factory GlobalSearchResultModel.fromJson(Map<String, dynamic> json) {
    return GlobalSearchResultModel(
      query: json['query']?.toString() ?? '',
      totalResults: (json['totalResults'] as num?)?.toInt() ?? 0,
      results:
          (json['results'] as List?)
              ?.map(
                (e) =>
                    SearchResultItemModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
    );
  }
}

class SearchResultItemModel {
  final String type;
  final String id;
  final String title;
  final String? subtitle;
  final String? status;
  final DateTime? createdAt;
  final String? url;

  SearchResultItemModel({
    required this.type,
    required this.id,
    required this.title,
    this.subtitle,
    this.status,
    this.createdAt,
    this.url,
  });

  factory SearchResultItemModel.fromJson(Map<String, dynamic> json) {
    return SearchResultItemModel(
      type: json['type']?.toString() ?? 'Entity',
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'عنصر',
      subtitle: json['subtitle']?.toString(),
      status: json['status']?.toString(),
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
      url: json['url']?.toString(),
    );
  }
}
