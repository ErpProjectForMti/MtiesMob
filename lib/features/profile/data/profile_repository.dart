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

  /// Section 1, 5, 6, 11: Get current user profile with offline caching resilience

  Future<UserProfileModel> getMyProfile({UserModel? fallbackUser}) async {
    final cachedData = await _storage.getCachedProfile();

    final lastUpdated = await _storage.getProfileLastUpdated();

    // 1. Primary Strategy: Call GET /api/profile directly

    try {
      final response = await _dioClient.dio.get(ApiConstants.profile);

      if (response.statusCode == 200 && response.data != null) {
        final data =
            response.data is Map
                ? (response.data['data'] ?? response.data)
                : null;

        if (data is Map<String, dynamic>) {
          // Merge extended contact details from /api/user/profile
          try {
            final upResp = await _dioClient.dio.get('/api/user/profile');
            if (upResp.statusCode == 200 && upResp.data != null) {
              final upData =
                  upResp.data is Map
                      ? (upResp.data['data'] ?? upResp.data)
                      : null;
              if (upData is Map<String, dynamic>) {
                if (upData['phoneNumber2'] != null) {
                  data['phoneNumber2'] = upData['phoneNumber2'];
                }
                if (upData['address'] != null) {
                  data['address'] = upData['address'];
                }
                if (upData['emergencyContact'] != null) {
                  data['emergencyContact'] = upData['emergencyContact'];
                }
                if (upData['nationalId'] != null) {
                  data['nationalId'] = upData['nationalId'];
                }
                if (upData['birthDate'] != null) {
                  data['birthDate'] = upData['birthDate'];
                }
                if ((data['bio'] == null || data['bio'].toString().isEmpty) &&
                    upData['bio'] != null) {
                  data['bio'] = upData['bio'];
                }
                if ((data['skills'] == null ||
                        (data['skills'] is List &&
                            (data['skills'] as List).isEmpty)) &&
                    upData['skillsJson'] != null) {
                  data['skillsJson'] = upData['skillsJson'];
                }
              }
            }
          } catch (_) {}

          final profile = UserProfileModel.fromJson(data);

          await _storage.saveCachedProfile(profile.toJson());

          return profile;
        }
      }
    } catch (e) {
      debugPrint(
        '[ProfileRepository] GET /api/profile error: $e -> falling back to Auth/me & cache',
      );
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

          assignedProjects =
              meResp.data['data']['assignedProjects'] as List<dynamic>?;

          assignedSites =
              meResp.data['data']['assignedSites'] as List<dynamic>?;
        }
      } catch (e) {
        debugPrint('[ProfileRepository] Auth/me error: $e');
      }

      final localUser = await _storage.getUser();

      final effectiveUser =
          authMeUser != null
              ? UserModel.fromJson(
                authMeUser,
                assignedProjects: assignedProjects,
                assignedSites: assignedSites,
              )
              : (fallbackUser ??
                  (localUser != null ? UserModel.fromJson(localUser) : null));

      if (effectiveUser != null) {
        Map<String, dynamic>? userDetailsData;

        try {
          final detResp = await _dioClient.dio.get(
            ApiConstants.userProfileById(effectiveUser.id),
          );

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
      return UserProfileModel.fromJson(
        cachedData,
      ).copyWith(isOffline: true, lastCachedAt: lastUpdated);
    }

    throw Exception('لا توجد بيانات جلسة مستخدم مسجلة ولا اتصال بالشبكة.');
  }

  /// Section 2, 8: Update allowed profile fields on backend (PUT /api/profile)
  Future<bool> updateProfile({
    String? userId,
    String? fullName,
    String? firstName,
    String? lastName,
    String? email,
    String? jobTitle,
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

    String? resolvedFirst = firstName;
    String? resolvedLast = lastName;
    if (fullName != null && fullName.trim().isNotEmpty) {
      payload['fullName'] = fullName.trim();
      final parts = fullName.trim().split(RegExp(r'\s+'));
      resolvedFirst = parts.first;
      if (parts.length > 1) {
        resolvedLast = parts.sublist(1).join(' ');
      }
      payload['firstName'] = resolvedFirst;
      if (resolvedLast != null) payload['lastName'] = resolvedLast;
    } else {
      if (firstName != null) payload['firstName'] = firstName;
      if (lastName != null) payload['lastName'] = lastName;
    }

    if (email != null && email.isNotEmpty) payload['email'] = email.trim();
    if (jobTitle != null && jobTitle.isNotEmpty) {
      payload['jobTitle'] = jobTitle.trim();
    }
    if (phoneNumber != null) payload['phoneNumber'] = phoneNumber;
    if (bio != null) {
      payload['bio'] = bio;
      payload['professionalSummary'] = bio;
    }
    if (skills != null) payload['skills'] = skills;
    if (specializations != null) payload['specializations'] = specializations;
    if (phoneNumber2 != null) payload['phoneNumber2'] = phoneNumber2;
    if (address != null) payload['address'] = address;
    if (emergencyContact != null) {
      payload['emergencyContact'] = emergencyContact;
    }
    if (profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
      payload['profileImageUrl'] = profilePictureUrl;
      payload['profilePictureUrl'] = profilePictureUrl;
    }
    if (coverImageUrl != null && coverImageUrl.isNotEmpty) {
      payload['coverImageUrl'] = coverImageUrl;
    }

    bool serverUpdated = false;

    // 1. Primary Profile Update (PUT /api/profile)
    try {
      final response = await _dioClient.dio.put(
        ApiConstants.profile,
        data: payload,
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        serverUpdated = true;
      }
    } catch (e) {
      debugPrint(
        '[ProfileRepository] updateProfile PUT /api/profile error: $e',
      );
    }

    // 2. Personal & Extended Contact Update (PUT /api/user/profile)
    // Always call this so phoneNumber2, address, and emergencyContact are saved to DB
    final userProfilePayload = <String, dynamic>{
      if (bio != null) 'bio': bio,
      if (profilePictureUrl != null) 'profilePictureUrl': profilePictureUrl,
      if (phoneNumber2 != null) 'phoneNumber2': phoneNumber2,
      if (address != null) 'address': address,
      if (emergencyContact != null) 'emergencyContact': emergencyContact,
      if (skills != null) 'skillsJson': jsonEncode(skills),
    };
    if (userProfilePayload.isNotEmpty) {
      try {
        final upResponse = await _dioClient.dio.put(
          '/api/user/profile',
          data: userProfilePayload,
        );
        if (upResponse.statusCode == 200 || upResponse.statusCode == 204) {
          serverUpdated = true;
        }
      } catch (err) {
        debugPrint('[ProfileRepository] /api/user/profile error: $err');
      }
    }

    // 3. Update User Profile Entity (PUT /api/Users/$effectiveUserId/profile)
    // Saves jobTitle, firstName, and lastName persistently across the system
    final cached = await _storage.getCachedProfile();
    final effectiveUserId = userId ?? cached?['id'] ?? cached?['userId'];
    if (effectiveUserId != null && effectiveUserId.toString().isNotEmpty) {
      try {
        final userAdminPayload = <String, dynamic>{
          'firstName': resolvedFirst ?? '',
          'lastName': resolvedLast ?? '',
          'isActive': true,
          if (jobTitle != null && jobTitle.isNotEmpty) 'jobTitle': jobTitle,
          if (phoneNumber != null) 'phoneNumber': phoneNumber,
          if (bio != null) 'bio': bio,
          if (skills != null) 'skills': skills,
          if (specializations != null) 'specializations': specializations,
          if (bio != null) 'professionalSummary': bio,
        };
        final upAdminResp = await _dioClient.dio.put(
          ApiConstants.userProfileById(effectiveUserId.toString()),
          data: userAdminPayload,
        );
        if (upAdminResp.statusCode == 200 || upAdminResp.statusCode == 204) {
          serverUpdated = true;
        }
      } catch (err) {
        debugPrint('[ProfileRepository] userProfileById error: $err');
      }
    }

    // Update local cache
    if (cached != null) {
      final updated = UserProfileModel.fromJson(cached).copyWith(
        fullName: fullName,
        firstName: resolvedFirst,
        lastName: resolvedLast,
        email: email,
        jobTitle: jobTitle,
        phoneNumber: phoneNumber,
        bio: bio,
        skills: skills,
        specializations: specializations,
        phoneNumber2: phoneNumber2,
        address: address,
        emergencyContact: emergencyContact,
        profilePictureUrl: profilePictureUrl,
        coverImageUrl: coverImageUrl,
        isOffline: !serverUpdated,
        lastCachedAt: DateTime.now(),
      );
      await _storage.saveCachedProfile(updated.toJson());
    }

    // Update local UserModel as well so that the entire app immediately sees the new name/phone
    final localUserMap = await _storage.getUser();
    if (localUserMap != null) {
      if (resolvedFirst != null) localUserMap['firstName'] = resolvedFirst;
      if (resolvedLast != null) localUserMap['lastName'] = resolvedLast;
      if (fullName != null) localUserMap['fullName'] = fullName;
      if (email != null) localUserMap['email'] = email;
      if (phoneNumber != null) {
        localUserMap['phone'] = phoneNumber;
        localUserMap['phoneNumber'] = phoneNumber;
      }
      if (jobTitle != null && jobTitle.isNotEmpty) {
        localUserMap['jobTitle'] = jobTitle;
      }
      await _storage.saveUser(localUserMap);
    }

    return true;
  }

  String _getContentType(String fileName) {
    final ext = fileName.toLowerCase().split('.').last;
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'bmp':
        return 'image/bmp';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  /// Section 3, 9: Profile Photo upload (POST /api/profile/avatar)
  Future<String?> uploadProfilePhoto({
    required File file,
    required String userId,
  }) async {
    final fileName = file.path.split(Platform.pathSeparator).last;

    // 1. Primary Strategy: Direct avatar endpoint (POST /api/profile/avatar)
    try {
      final multipart = await MultipartFile.fromFile(
        file.path,
        filename: fileName,
      );
      final formData = FormData.fromMap({'File': multipart});

      final response = await _dioClient.dio.post(
        ApiConstants.profileAvatar,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      if (response.statusCode == 200 && response.data != null) {
        final dynamic rawData =
            response.data is Map
                ? (response.data['data'] ?? response.data)
                : response.data;

        String? uploadedUrl;
        if (rawData is String && rawData.isNotEmpty) {
          uploadedUrl = rawData;
        } else if (rawData is Map) {
          uploadedUrl =
              rawData['profileImageUrl']?.toString() ??
              rawData['url']?.toString() ??
              rawData['mediaUrl']?.toString();
        }

        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
          if (!uploadedUrl.startsWith('http')) {
            final base = ApiConstants.baseUrl.replaceAll(RegExp(r'/+$'), '');
            final path =
                uploadedUrl.startsWith('/') ? uploadedUrl : '/$uploadedUrl';
            uploadedUrl = '$base$path';
          }

          uploadedUrl =
              uploadedUrl.contains('?')
                  ? '$uploadedUrl&t=${DateTime.now().millisecondsSinceEpoch}'
                  : '$uploadedUrl?t=${DateTime.now().millisecondsSinceEpoch}';

          final cached = await _storage.getCachedProfile();
          if (cached != null) {
            final updated = UserProfileModel.fromJson(cached).copyWith(
              profilePictureUrl: uploadedUrl,
              lastCachedAt: DateTime.now(),
            );
            await _storage.saveCachedProfile(updated.toJson());
          }

          final localUser = await _storage.getUser();
          if (localUser != null) {
            localUser['profilePictureUrl'] = uploadedUrl;
            await _storage.saveUser(localUser);
          }

          return uploadedUrl;
        }
      }
    } catch (e) {
      debugPrint(
        '[ProfileRepository] Direct POST /api/profile/avatar error: $e -> trying B2 fallback',
      );
    }

    // 2. Secondary Strategy: Presigned Backblaze B2 Direct Upload (Prompt 08)
    try {
      final fileBytes = await file.readAsBytes();
      final contentType = _getContentType(fileName);
      final urlResponse = await _dioClient.dio.post(
        ApiConstants.mediaUploadUrl,
        data: {
          'entityType': 'UserProfile',
          'fileName': fileName,
          'contentType': contentType,
          'fileSize': fileBytes.length,
        },
      );

      if (urlResponse.statusCode == 200 && urlResponse.data != null) {
        final raw =
            urlResponse.data is Map
                ? (urlResponse.data['data'] ?? urlResponse.data)
                : null;
        final uploadUrl = raw?['uploadUrl']?.toString();
        final downloadUrl = raw?['downloadUrl']?.toString();

        if (uploadUrl != null && downloadUrl != null) {
          final b2Dio = Dio();
          final putResponse = await b2Dio.put(
            uploadUrl,
            data: fileBytes,
            options: Options(
              headers: {
                Headers.contentLengthHeader: fileBytes.length,
                Headers.contentTypeHeader: contentType,
              },
            ),
          );

          if (putResponse.statusCode == 200 || putResponse.statusCode == 204) {
            String? resolvedAvatarUrl = downloadUrl;
            try {
              final avatarResponse = await _dioClient.dio.post(
                ApiConstants.profileAvatar,
                data: FormData.fromMap({'ImageUrl': downloadUrl}),
                options: Options(contentType: 'multipart/form-data'),
              );
              if (avatarResponse.statusCode == 200 &&
                  avatarResponse.data != null) {
                final aData =
                    avatarResponse.data is Map
                        ? (avatarResponse.data['data'] ?? avatarResponse.data)
                        : avatarResponse.data;
                if (aData is Map && aData['profileImageUrl'] != null) {
                  resolvedAvatarUrl = aData['profileImageUrl'].toString();
                }
              }
            } catch (_) {}

            final cached = await _storage.getCachedProfile();
            if (cached != null) {
              final updated = UserProfileModel.fromJson(cached).copyWith(
                profilePictureUrl: resolvedAvatarUrl,
                lastCachedAt: DateTime.now(),
              );
              await _storage.saveCachedProfile(updated.toJson());
            }

            final localUser = await _storage.getUser();
            if (localUser != null) {
              localUser['profilePictureUrl'] = resolvedAvatarUrl;
              await _storage.saveUser(localUser);
            }

            return resolvedAvatarUrl;
          }
        }
      }
    } catch (e) {
      debugPrint('[ProfileRepository] B2 presigned avatar upload error: $e');
    }

    // 3. Fallback to /api/Media/upload with single file
    try {
      final multipart = await MultipartFile.fromFile(
        file.path,
        filename: fileName,
      );
      final formData = FormData.fromMap({
        'File': multipart,
        'EntityType': 'UserProfile',
        'EntityId': userId,
      });

      final response = await _dioClient.dio.post(
        ApiConstants.mediaUpload,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      if (response.statusCode == 200) {
        final data =
            response.data is Map
                ? (response.data['data'] ?? response.data)
                : null;

        final uploadedUrl =
            data['url']?.toString() ??
            data['mediaUrl']?.toString() ??
            data['fileUrl']?.toString() ??
            (data['id'] != null
                ? '${ApiConstants.baseUrl}/api/Media/${data["id"]}/view'
                : null);

        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
          await updateProfile(userId: userId, profilePictureUrl: uploadedUrl);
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
          final updated = UserProfileModel.fromJson(
            cached,
          ).copyWith(profilePictureUrl: '', lastCachedAt: DateTime.now());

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
    final fileBytes = await file.readAsBytes();
    final contentType = _getContentType(fileName);

    // 1. Primary Strategy: Presigned Backblaze B2 Direct Upload (Prompt 08)
    try {
      final urlResponse = await _dioClient.dio.post(
        ApiConstants.mediaUploadUrl,
        data: {
          'entityType': 'UserProfileCover',
          'fileName': fileName,
          'contentType': contentType,
          'fileSize': fileBytes.length,
        },
      );

      if (urlResponse.statusCode == 200 && urlResponse.data != null) {
        final raw =
            urlResponse.data is Map
                ? (urlResponse.data['data'] ?? urlResponse.data)
                : null;
        final uploadUrl = raw?['uploadUrl']?.toString();
        final downloadUrl = raw?['downloadUrl']?.toString();

        if (uploadUrl != null && downloadUrl != null) {
          // Direct HTTP PUT to B2 S3 storage using clean Dio instance
          final b2Dio = Dio();
          final putResponse = await b2Dio.put(
            uploadUrl,
            data: fileBytes,
            options: Options(
              headers: {
                Headers.contentLengthHeader: fileBytes.length,
                Headers.contentTypeHeader: contentType,
              },
            ),
          );

          if (putResponse.statusCode == 200 || putResponse.statusCode == 204) {
            // Register download URL with cover endpoint
            String? resolvedCoverUrl = downloadUrl;
            try {
              final coverResponse = await _dioClient.dio.post(
                ApiConstants.profileCover,
                data: FormData.fromMap({'CoverUrl': downloadUrl}),
                options: Options(contentType: 'multipart/form-data'),
              );
              if (coverResponse.statusCode == 200 &&
                  coverResponse.data != null) {
                final cData =
                    coverResponse.data is Map
                        ? (coverResponse.data['data'] ?? coverResponse.data)
                        : coverResponse.data;
                if (cData is Map && cData['coverImageUrl'] != null) {
                  resolvedCoverUrl = cData['coverImageUrl'].toString();
                }
              }
            } catch (e) {
              debugPrint(
                '[ProfileRepository] Note: POST /api/profile/cover registered via fallback: $e',
              );
            }

            final cached = await _storage.getCachedProfile();
            if (cached != null) {
              final updated = UserProfileModel.fromJson(cached).copyWith(
                coverImageUrl: resolvedCoverUrl,
                lastCachedAt: DateTime.now(),
              );
              await _storage.saveCachedProfile(updated.toJson());
            }

            return resolvedCoverUrl;
          }
        }
      }
    } catch (e) {
      debugPrint(
        '[ProfileRepository] B2 presigned cover upload error: $e -> trying multipart fallback',
      );
    }

    // 2. Secondary Strategy: Direct cover endpoint with single file multipart
    try {
      final multipart = await MultipartFile.fromFile(
        file.path,
        filename: fileName,
      );
      final formData = FormData.fromMap({'File': multipart});

      final response = await _dioClient.dio.post(
        ApiConstants.profileCover,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      if (response.statusCode == 200) {
        final dynamic rawData =
            response.data is Map
                ? (response.data['data'] ?? response.data)
                : response.data;

        String? uploadedUrl;
        if (rawData is String && rawData.isNotEmpty) {
          uploadedUrl = rawData;
        } else if (rawData is Map) {
          uploadedUrl =
              rawData['url']?.toString() ??
              rawData['mediaUrl']?.toString() ??
              rawData['coverImageUrl']?.toString();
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
      debugPrint(
        '[ProfileRepository] POST /api/profile/cover error: $e -> trying fallback Media upload',
      );
    }

    // 3. Fallback to /api/Media/upload with single file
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
        final data =
            response.data is Map
                ? (response.data['data'] ?? response.data)
                : null;

        final uploadedUrl =
            data['url']?.toString() ??
            data['mediaUrl']?.toString() ??
            data['fileUrl']?.toString() ??
            (data['id'] != null
                ? '${ApiConstants.baseUrl}/api/Media/${data["id"]}/view'
                : null);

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
      debugPrint('[ProfileRepository] Fallback cover media upload error: $e');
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
          final updated = UserProfileModel.fromJson(
            cached,
          ).copyWith(coverImageUrl: '', lastCachedAt: DateTime.now());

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
      final response = await _dioClient.dio.get(
        ApiConstants.profileById(userId),
      );

      if (response.statusCode == 200) {
        final data =
            response.data is Map
                ? (response.data['data'] ?? response.data)
                : null;

        if (data is Map<String, dynamic>) {
          return UserProfileModel.fromJson(data);
        }
      }

      return null;
    } catch (e) {
      debugPrint(
        '[ProfileRepository] GET /api/Profile/$userId error: $e, trying fallback...',
      );
      try {
        final fallbackResponse = await _dioClient.dio.get(
          ApiConstants.userProfileById(userId),
        );
        if (fallbackResponse.statusCode == 200 &&
            fallbackResponse.data != null) {
          final data =
              fallbackResponse.data is Map
                  ? (fallbackResponse.data['data'] ?? fallbackResponse.data)
                  : null;
          if (data is Map<String, dynamic>) {
            return UserProfileModel.fromJson(data);
          }
        }
      } catch (e2) {
        debugPrint(
          '[ProfileRepository] Fallback getEmployeeProfile error: $e2',
        );
      }

      return null;
    }
  }
}
