class ChatContactModel {
  final String id;
  final String fullName;
  final String? email;
  final String? phoneNumber;
  final String? jobTitle;
  final String? role;
  final bool isOnline;
  final String? lastSeenAt;

  ChatContactModel({
    required this.id,
    required this.fullName,
    this.email,
    this.phoneNumber,
    this.jobTitle,
    this.role,
    this.isOnline = false,
    this.lastSeenAt,
  });

  factory ChatContactModel.fromJson(Map<String, dynamic> json) {
    final firstName = json['firstName']?.toString() ?? '';
    final lastName = json['lastName']?.toString() ?? '';
    var name =
        json['fullName']?.toString() ??
        json['userName']?.toString() ??
        json['name']?.toString();
    if (name == null || name.trim().isEmpty) {
      name = '$firstName $lastName'.trim();
    }
    if (name.isEmpty) {
      name = json['email']?.toString() ?? 'مستخدم MTI';
    }

    String? role;
    if (json['role'] != null) {
      role = json['role'].toString();
    } else if (json['roles'] is List && (json['roles'] as List).isNotEmpty) {
      role = (json['roles'] as List).first.toString();
    }

    var phone = json['phoneNumber']?.toString();
    if (phone != null && phone.trim().isEmpty) {
      phone = null;
    }

    return ChatContactModel(
      id: json['id']?.toString() ?? '',
      fullName: name,
      email: json['email']?.toString(),
      phoneNumber: phone,
      jobTitle: json['jobTitle']?.toString(),
      role: role,
      isOnline: json['isOnline'] == true,
      lastSeenAt: json['lastSeenAt']?.toString(),
    );
  }

  ChatContactModel copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phoneNumber,
    String? jobTitle,
    String? role,
    bool? isOnline,
    String? lastSeenAt,
  }) {
    return ChatContactModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      jobTitle: jobTitle ?? this.jobTitle,
      role: role ?? this.role,
      isOnline: isOnline ?? this.isOnline,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
    );
  }

  /// Returns translated Arabic role title
  String get displayRole {
    if (jobTitle != null && jobTitle!.trim().isNotEmpty) {
      return jobTitle!;
    }
    switch (role?.toLowerCase()) {
      case 'systemadmin':
      case 'admin':
        return 'إدارة النظام';
      case 'projectmanager':
        return 'مدير مشروع';
      case 'engineer':
        return 'مهندس موقع';
      case 'technicaloffice':
        return 'المكتب الفني';
      default:
        return role ?? 'فريق العمل';
    }
  }
}
