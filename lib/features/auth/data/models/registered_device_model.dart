class RegisteredDeviceModel {
  final String? id;
  final String deviceId;
  final String deviceName;
  final String platform;
  final String? platformVersion;
  final String? appVersion;
  final String? biometricType;
  final bool biometricEnabled;
  final DateTime? createdAt;
  final DateTime? lastActiveAt;
  final DateTime? revokedAt;
  final bool isActive;
  final bool isCurrentDevice;

  RegisteredDeviceModel({
    this.id,
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    this.platformVersion,
    this.appVersion,
    this.biometricType,
    this.biometricEnabled = true,
    this.createdAt,
    this.lastActiveAt,
    this.revokedAt,
    this.isActive = true,
    this.isCurrentDevice = false,
  });

  factory RegisteredDeviceModel.fromJson(
    Map<String, dynamic> json, {
    String? currentDeviceId,
  }) {
    final rawDeviceId = json['deviceId']?.toString();
    final rawId = json['id']?.toString();
    final devId =
        (rawDeviceId != null && rawDeviceId.isNotEmpty)
            ? rawDeviceId
            : (rawId ?? '');
    final isCurrent =
        currentDeviceId != null &&
        (currentDeviceId == rawDeviceId ||
            (rawDeviceId == null && currentDeviceId == rawId));

    return RegisteredDeviceModel(
      id: rawId,
      deviceId: devId,
      deviceName: json['deviceName']?.toString() ?? 'جهاز غير معروف',
      platform: json['platform']?.toString() ?? 'Android/iOS',
      platformVersion: json['platformVersion']?.toString(),
      appVersion: json['appVersion']?.toString(),
      biometricType: json['biometricType']?.toString() ?? 'Biometric',
      biometricEnabled: json['biometricEnabled'] == true,
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
      lastActiveAt:
          json['lastUsedAt'] != null
              ? DateTime.tryParse(json['lastUsedAt'].toString())
              : (json['lastActiveAt'] != null
                  ? DateTime.tryParse(json['lastActiveAt'].toString())
                  : null),
      revokedAt:
          json['revokedAt'] != null
              ? DateTime.tryParse(json['revokedAt'].toString())
              : null,
      isActive: (json['isActive'] ?? true) && json['revokedAt'] == null,
      isCurrentDevice: isCurrent,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'deviceId': deviceId,
      'deviceName': deviceName,
      'platform': platform,
      'platformVersion': platformVersion,
      'appVersion': appVersion,
      'biometricType': biometricType,
      'biometricEnabled': biometricEnabled,
      'createdAt': createdAt?.toIso8601String(),
      'lastActiveAt': lastActiveAt?.toIso8601String(),
      'revokedAt': revokedAt?.toIso8601String(),
      'isActive': isActive,
      'isCurrentDevice': isCurrentDevice,
    };
  }
}
