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



  /// Section 1, 5, 6, 11: Get current user profile with offline caching resilience

  Future<UserProfileModel> getMyProfile({UserModel? fallbackUser}) async {

    final cachedData = await _storage.getCachedProfile();

    final lastUpdated = await _storage.getProfileLastUpdated();



    // 1. Primary Strategy: Call GET /api/profile directly

    try {

      final response = await _dioClient.dio.get(ApiConstants.profile);

      if (response.statusCode == 200 && response.data != null) {

        final data = response.data is Map ? (response.data['data'] ?? response.data) : null;

        if (data is Map<String, dynamic>) {

          final profile = UserProfileModel.fromJson(data);

          await _storage.saveCachedProfile(profile.toJson());

          return profile;

        }

      }

    } catch (e) {

      debugPrint('[ProfileRepository] GET /api/profile error: $e -> falling back to Auth/me & cache');

    }



    // 2. Secondary Strategy: Fetch from Auth/me + details

    try {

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



      if (effectiveUser != null) {

        Map<String, dynamic>? userDetailsData;

        try {

          final detResp = await _dioClient.dio.get(ApiConstants.userProfileById(effectiveUser.id));

          if (detResp.statusCode == 200 && detResp.data['data'] != null) {

            userDetailsData = detResp.data['data'] as Map<String, dynamic>?;

          }

        } catch (_) {}



        final profile = UserProfileModel.fromCombined(

          user: effectiveUser,

          userDetailsData: userDetailsData,

          isOffline: false,

          lastCachedAt: DateTime.now(),

        );



        await _storage.saveCachedProfile(profile.toJson());

        return profile;

      }

    } catch (e) {

      debugPrint('[ProfileRepository] Auth/me fallback failed: $e');

    }



    // 3. Offline Strategy: Return cached profile

    if (cachedData != null) {

      return UserProfileModel.fromJson(cachedData).copyWith(

        isOffline: true,

        lastCachedAt: lastUpdated,

      );

    }



    throw Exception('لا توجد بيانات جلسة مستخدم مسجلة ولا اتصال بالشبكة.');

  }



  /// Section 2, 8: Update allowed profile fields on backend (PUT /api/profile)

  Future<bool> updateProfile({

    String? userId,

    String? phoneNumber,

    String? bio,

    List<String>? skills,

    List<String>? specializations,

    String? phoneNumber2,

    String? address,

    String? emergencyContact,

    String? profilePictureUrl,

    String? coverImageUrl,

  }) async {

    final payload = <String, dynamic>{};

    if (phoneNumber != null) payload['phoneNumber'] = phoneNumber;

    if (bio != null) payload['bio'] = bio;

    if (skills != null) payload['skills'] = skills;

    if (specializations != null) payload['specializations'] = specializations;

    if (phoneNumber2 != null) payload['phoneNumber2'] = phoneNumber2;

    if (address != null) payload['address'] = address;

    if (emergencyContact != null) payload['emergencyContact'] = emergencyContact;



    try {

      final response = await _dioClient.dio.put(

        ApiConstants.profile,

        data: payload,

      );



      if (response.statusCode == 200 || response.statusCode == 204) {

        // Update local cache

        final cached = await _storage.getCachedProfile();

        if (cached != null) {

          final updated = UserProfileModel.fromJson(cached).copyWith(

            phoneNumber: phoneNumber,

            bio: bio,

            skills: skills,

            specializations: specializations,

            phoneNumber2: phoneNumber2,

            address: address,

            emergencyContact: emergencyContact,

            profilePictureUrl: profilePictureUrl,

            coverImageUrl: coverImageUrl,

            lastCachedAt: DateTime.now(),

          );

          await _storage.saveCachedProfile(updated.toJson());

        }

        return true;

      }

      return false;

    } catch (e) {

      debugPrint('[ProfileRepository] updateProfile PUT /api/profile error: $e');



      // Update local cache anyway so the user sees immediate feedback offline

      final cached = await _storage.getCachedProfile();

      if (cached != null) {

        final updated = UserProfileModel.fromJson(cached).copyWith(

          phoneNumber: phoneNumber,

          bio: bio,

          skills: skills,

          specializations: specializations,

          phoneNumber2: phoneNumber2,

          address: address,

          emergencyContact: emergencyContact,

          isOffline: true,

          lastCachedAt: DateTime.now(),

        );

        await _storage.saveCachedProfile(updated.toJson());

      }

      return false;

    }

  }



  /// Section 3, 9: Profile Photo upload via Backblaze B2 (POST /api/profile/avatar)

  Future<String?> uploadProfilePhoto({

    required File file,

    required String userId,

  }) async {

    final fileName = file.path.split(Platform.pathSeparator).last;



    // 1. Try dedicated avatar endpoint: POST /api/profile/avatar

    try {

      final formData = FormData.fromMap({

        'file': await MultipartFile.fromFile(file.path, filename: fileName),

      });



      final response = await _dioClient.dio.post(

        ApiConstants.profileAvatar,

        data: formData,

        options: Options(contentType: 'multipart/form-data'),

      );



      if (response.statusCode == 200) {

        final dynamic rawData = response.data is Map ? (response.data['data'] ?? response.data) : response.data;

        String? uploadedUrl;

        if (rawData is String && rawData.isNotEmpty) {

          uploadedUrl = rawData;

        } else if (rawData is Map) {

          uploadedUrl = rawData['url']?.toString() ?? rawData['mediaUrl']?.toString() ?? rawData['profileImageUrl']?.toString();

        }



        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {

          final cached = await _storage.getCachedProfile();

          if (cached != null) {

            final updated = UserProfileModel.fromJson(cached).copyWith(

              profilePictureUrl: uploadedUrl,

              lastCachedAt: DateTime.now(),

            );

            await _storage.saveCachedProfile(updated.toJson());

          }

          return uploadedUrl;

        }

      }

    } catch (e) {

      debugPrint('[ProfileRepository] POST /api/profile/avatar error: $e -> trying fallback Media upload');

    }



    // 2. Fallback to /api/Media/upload

    try {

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

        final data = response.data is Map ? (response.data['data'] ?? response.data) : null;

        final uploadedUrl = data['url']?.toString() ??

            data['mediaUrl']?.toString() ??

            data['fileUrl']?.toString() ??

            (data['id'] != null ? '${ApiConstants.baseUrl}/api/Media/${data["id"]}/view' : null);



        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {

          await updateProfile(

            userId: userId,

            profilePictureUrl: uploadedUrl,

          );

          return uploadedUrl;

        }

      }

    } catch (e) {

      debugPrint('[ProfileRepository] Fallback media upload error: $e');

    }

    return null;

  }



  /// Section 3: Delete Profile Photo (DELETE /api/profile/avatar)

  Future<bool> deleteProfilePhoto({String? userId}) async {

    try {

      final response = await _dioClient.dio.delete(ApiConstants.profileAvatar);

      if (response.statusCode == 200 || response.statusCode == 204) {

        final cached = await _storage.getCachedProfile();

        if (cached != null) {

          final updated = UserProfileModel.fromJson(cached).copyWith(

            profilePictureUrl: '',

            lastCachedAt: DateTime.now(),

          );

          await _storage.saveCachedProfile(updated.toJson());

        }

        return true;

      }

    } catch (e) {

      debugPrint('[ProfileRepository] DELETE /api/profile/avatar error: $e');

    }

    return false;

  }



  /// Section 3, 10: Cover Photo upload via Backblaze B2 (POST /api/profile/cover)

  Future<String?> uploadCoverImage({

    required File file,

    required String userId,

  }) async {

    final fileName = file.path.split(Platform.pathSeparator).last;



    // 1. Try dedicated cover endpoint: POST /api/profile/cover

    try {

      final formData = FormData.fromMap({

        'file': await MultipartFile.fromFile(file.path, filename: fileName),

      });



      final response = await _dioClient.dio.post(

        ApiConstants.profileCover,

        data: formData,

        options: Options(contentType: 'multipart/form-data'),

      );



      if (response.statusCode == 200) {

        final dynamic rawData = response.data is Map ? (response.data['data'] ?? response.data) : response.data;

        String? uploadedUrl;

        if (rawData is String && rawData.isNotEmpty) {

          uploadedUrl = rawData;

        } else if (rawData is Map) {

          uploadedUrl = rawData['url']?.toString() ?? rawData['mediaUrl']?.toString() ?? rawData['coverImageUrl']?.toString();

        }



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

    } catch (e) {

      debugPrint('[ProfileRepository] POST /api/profile/cover error: $e -> trying fallback Media upload');

    }



    // 2. Fallback to /api/Media/upload

    try {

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

        final data = response.data is Map ? (response.data['data'] ?? response.data) : null;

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

    } catch (e) {

      debugPrint('[ProfileRepository] uploadCoverImage fallback error: $e');

    }

    return null;

  }



  /// Section 3: Delete Cover Photo (DELETE /api/profile/cover)

  Future<bool> deleteCoverImage({String? userId}) async {

    try {

      final response = await _dioClient.dio.delete(ApiConstants.profileCover);

      if (response.statusCode == 200 || response.statusCode == 204) {

        final cached = await _storage.getCachedProfile();

        if (cached != null) {

          final updated = UserProfileModel.fromJson(cached).copyWith(

            coverImageUrl: '',

            lastCachedAt: DateTime.now(),

          );

          await _storage.saveCachedProfile(updated.toJson());

        }

        return true;

      }

    } catch (e) {

      debugPrint('[ProfileRepository] DELETE /api/profile/cover error: $e');

    }

    return false;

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



      if (response.statusCode == 200 && response.data != null) {

        final dynamic data = response.data;

        List<dynamic> items = [];

        if (data is List) {

          items = data;

        } else if (data is Map) {

          if (data['data'] is List) {

            items = data['data'] as List<dynamic>;

          } else if (data['data'] is Map && data['data']['items'] is List) {

            items = data['data']['items'] as List<dynamic>;

          } else if (data['items'] is List) {

            items = data['items'] as List<dynamic>;

          }

        }

        return items

            .whereType<Map<String, dynamic>>()

            .map((item) => EmployeeSummaryModel.fromJson(item))

            .toList();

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

        final data = response.data is Map ? (response.data['data'] ?? response.data) : null;

        if (data is Map<String, dynamic>) {

          return UserProfileModel.fromJson(data);

        }

      }

      return null;

    } catch (e) {

      debugPrint('[ProfileRepository] getEmployeeProfile error: $e');

      return null;

    }

  }

}

