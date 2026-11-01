class RegisteredDeviceModel {
  final String deviceId;
  final String deviceName;
  final String platform;
  final String? platformVersion;
  final String? appVersion;
  final String? biometricType;
  final DateTime? createdAt;
  final DateTime? lastActiveAt;
  final bool isActive;
  final bool isCurrentDevice;

  RegisteredDeviceModel({
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    this.platformVersion,
    this.appVersion,
    this.biometricType,
    this.createdAt,
    this.lastActiveAt,
    this.isActive = true,
    this.isCurrentDevice = false,
  });

  factory RegisteredDeviceModel.fromJson(
    Map<String, dynamic> json, {
    String? currentDeviceId,
  }) {
    final devId = json['deviceId']?.toString() ?? json['id']?.toString() ?? '';
    final isCurrent = currentDeviceId != null && devId == currentDeviceId
        ? true
        : (json['isCurrentDevice'] == true);

    return RegisteredDeviceModel(
      deviceId: devId,
      deviceName: json['deviceName']?.toString() ?? 'جهاز غير معروف',
      platform: json['platform']?.toString() ?? 'Android/iOS',
      platformVersion: json['platformVersion']?.toString(),
      appVersion: json['appVersion']?.toString(),
      biometricType: json['biometricType']?.toString() ?? 'Biometric',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      lastActiveAt: json['lastActiveAt'] != null
          ? DateTime.tryParse(json['lastActiveAt'].toString())
          : null,
      isActive: json['isActive'] ?? true,
      isCurrentDevice: isCurrent,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'deviceName': deviceName,
      'platform': platform,
      'platformVersion': platformVersion,
      'appVersion': appVersion,
      'biometricType': biometricType,
      'createdAt': createdAt?.toIso8601String(),
      'lastActiveAt': lastActiveAt?.toIso8601String(),
      'isActive': isActive,
      'isCurrentDevice': isCurrentDevice,
    };
  }
}

