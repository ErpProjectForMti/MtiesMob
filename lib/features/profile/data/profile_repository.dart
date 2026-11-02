import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/storage_service.dart';
import '../../auth/data/user_model.dart';
import 'profile_models.dart';

class ProfileRepository {
  final DioClient _dioClient = DioClient();
  final StorageService _storage = StorageService();

  /// Section 5, 6, 11: Get current user profile with offline caching resilience
  Future<UserProfileModel> getMyProfile({UserModel? fallbackUser}) async {
    final cachedData = await _storage.getCachedProfile();
    final lastUpdated = await _storage.getProfileLastUpdated();

    try {
      // 1. Fetch from Auth/me
      Map<String, dynamic>? authMeUser;
      List<dynamic>? assignedProjects;
      List<dynamic>? assignedSites;

      try {
        final meResp = await _dioClient.dio.get(ApiConstants.me);
        if (meResp.statusCode == 200 && meResp.data['data'] != null) {
          authMeUser = meResp.data['data']['user'] as Map<String, dynamic>?;
          assignedProjects = meResp.data['data']['assignedProjects'] as List<dynamic>?;
          assignedSites = meResp.data['data']['assignedSites'] as List<dynamic>?;
        }
      } catch (e) {
        debugPrint('[ProfileRepository] Auth/me error: $e');
      }

      final localUser = await _storage.getUser();
      final effectiveUser = authMeUser != null
          ? UserModel.fromJson(authMeUser, assignedProjects: assignedProjects, assignedSites: assignedSites)
          : (fallbackUser ?? (localUser != null ? UserModel.fromJson(localUser) : null));

      if (effectiveUser == null && cachedData != null) {
        return UserProfileModel.fromJson(cachedData).copyWith(
          isOffline: true,
          lastCachedAt: lastUpdated,
        );
      }

      if (effectiveUser == null) {
        throw Exception('لا توجد بيانات جلسة مستخدم مسجلة.');
      }

      // 2. Fetch User Profile
      Map<String, dynamic>? profileData;
      try {
        final profResp = await _dioClient.dio.get(ApiConstants.userProfile);
        if (profResp.statusCode == 200 && profResp.data['data'] != null) {
          profileData = profResp.data['data'] as Map<String, dynamic>?;
        }
      } catch (e) {
        debugPrint('[ProfileRepository] userProfile API error: $e');
      }

      // 3. Fetch User Detail (hireDate, employeeCode, counts)
      Map<String, dynamic>? userDetailsData;
      try {
        final detResp = await _dioClient.dio.get(ApiConstants.userProfileById(effectiveUser.id));
        if (detResp.statusCode == 200 && detResp.data['data'] != null) {
          userDetailsData = detResp.data['data'] as Map<String, dynamic>?;
        }
      } catch (e) {
        debugPrint('[ProfileRepository] userProfileById error: $e');
      }

      // Combine into unified model
      final profile = UserProfileModel.fromCombined(
        user: effectiveUser,
        profileData: profileData,
        userDetailsData: userDetailsData,
        isOffline: false,
        lastCachedAt: DateTime.now(),
      );

      // Cache locally for offline access
      await _storage.saveCachedProfile(profile.toJson());
      return profile;
    } catch (e) {
      debugPrint('[ProfileRepository] getMyProfile failed, checking offline cache: $e');
      if (cachedData != null) {
        return UserProfileModel.fromJson(cachedData).copyWith(
          isOffline: true,
          lastCachedAt: lastUpdated,
        );
      }
      rethrow;
    }
  }

  /// Section 8: Update allowed profile fields on backend
  Future<bool> updateProfile({
    required String userId,
    String? bio,
    String? profilePictureUrl,
    String? phoneNumber2,
    String? address,
    String? emergencyContact,
    List<String>? skills,
  }) async {
    try {
      final payload = <String, dynamic>{
        'bio': bio,
        'profilePictureUrl': profilePictureUrl,
        'phoneNumber2': phoneNumber2,
        'address': address,
        'emergencyContact': emergencyContact,
        'skillsJson': skills != null ? jsonEncode(skills) : null,
      };

      final response = await _dioClient.dio.put(
        ApiConstants.userProfile,
        data: payload,
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        // Update local cache
        final cached = await _storage.getCachedProfile();
        if (cached != null) {
          final updated = UserProfileModel.fromJson(cached).copyWith(
            bio: bio,
            profilePictureUrl: profilePictureUrl,
            phoneNumber2: phoneNumber2,
            address: address,
            emergencyContact: emergencyContact,
            skills: skills,
            lastCachedAt: DateTime.now(),
          );
          await _storage.saveCachedProfile(updated.toJson());
        }
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[ProfileRepository] updateProfile error: $e');
      return false;
    }
  }

  /// Section 9: Profile Photo upload via Backblaze B2/Media pipeline
  Future<String?> uploadProfilePhoto({
    required File file,
    required String userId,
  }) async {
    try {
      final fileName = file.path.split(Platform.pathSeparator).last;
      final formData = FormData.fromMap({
        'File': await MultipartFile.fromFile(file.path, filename: fileName),
        'EntityType': 'UserProfile',
        'EntityId': userId,
      });

      final response = await _dioClient.dio.post(
        ApiConstants.mediaUpload,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        final uploadedUrl = data['url']?.toString() ??
            data['mediaUrl']?.toString() ??
            data['fileUrl']?.toString() ??
            (data['id'] != null ? '${ApiConstants.baseUrl}/api/Media/${data["id"]}/view' : null);

        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
          // Persist URL in user profile on backend
          await updateProfile(
            userId: userId,
            profilePictureUrl: uploadedUrl,
          );
          return uploadedUrl;
        }
      }
      return null;
    } catch (e) {
      debugPrint('[ProfileRepository] uploadProfilePhoto error: $e');
      return null;
    }
  }

  /// Section 10: Cover Photo upload via Backblaze B2/Media pipeline
  Future<String?> uploadCoverImage({
    required File file,
    required String userId,
  }) async {
    try {
      final fileName = file.path.split(Platform.pathSeparator).last;
      final formData = FormData.fromMap({
        'File': await MultipartFile.fromFile(file.path, filename: fileName),
        'EntityType': 'UserProfileCover',
        'EntityId': userId,
      });

      final response = await _dioClient.dio.post(
        ApiConstants.mediaUpload,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        final uploadedUrl = data['url']?.toString() ??
            data['mediaUrl']?.toString() ??
            data['fileUrl']?.toString() ??
            (data['id'] != null ? '${ApiConstants.baseUrl}/api/Media/${data["id"]}/view' : null);

        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
          final cached = await _storage.getCachedProfile();
          if (cached != null) {
            final updated = UserProfileModel.fromJson(cached).copyWith(
              coverImageUrl: uploadedUrl,
              lastCachedAt: DateTime.now(),
            );
            await _storage.saveCachedProfile(updated.toJson());
          }
          return uploadedUrl;
        }
      }
      return null;
    } catch (e) {
      debugPrint('[ProfileRepository] uploadCoverImage error: $e');
      return null;
    }
  }

  /// Section 12, 14: People Directory / Employees with search and filters
  Future<List<EmployeeSummaryModel>> getEmployees({
    String? search,
    String? role,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (search != null && search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }
      if (role != null && role.isNotEmpty && role != 'all') {
        queryParams['role'] = role;
      }

      final response = await _dioClient.dio.get(
        ApiConstants.users,
        queryParameters: queryParams,
      );

      if (response.statusCode == 200) {
        final dynamic raw = response.data['data'] ?? response.data;
        if (raw is List) {
          return raw
              .map((item) => EmployeeSummaryModel.fromJson(item as Map<String, dynamic>))
              .toList();
        }
      }
      return [];
    } catch (e) {
      debugPrint('[ProfileRepository] getEmployees error: $e');
      return [];
    }
  }

  /// Section 13: View another employee's complete profile
  Future<UserProfileModel?> getEmployeeProfile(String userId) async {
    try {
      final response = await _dioClient.dio.get(ApiConstants.userProfileById(userId));
      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        if (data is Map<String, dynamic>) {
          final user = UserModel.fromJson(data);
          return UserProfileModel.fromCombined(
            user: user,
            userDetailsData: data,
          );
        }
      }
      return null;
    } catch (e) {
      debugPrint('[ProfileRepository] getEmployeeProfile error: $e');
      return null;
    }
  }
}
