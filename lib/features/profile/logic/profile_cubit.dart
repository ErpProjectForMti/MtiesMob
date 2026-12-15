import 'dart:async';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/signalr_service.dart';
import '../../auth/data/user_model.dart';
import '../../auth/logic/auth_cubit.dart';
import '../data/profile_models.dart';
import '../data/profile_repository.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  void reset() => emit(ProfileInitial());
  final ProfileRepository _repository = ProfileRepository();
  StreamSubscription? _signalRSub;
  DateTime? _lastLocalAvatarUpload;
  DateTime? _lastLocalCoverUpload;
  DateTime? _lastLocalProfileUpdate;

  ProfileCubit() : super(ProfileInitial()) {
    // Section 4: Listen to real-time SignalR profile updates from Web and Backend
    _signalRSub = SignalRService().onProfileUpdated.listen((data) {
      _handleRealtimeProfileEvent(data);
    });
  }

  @override
  Future<void> close() {
    _signalRSub?.cancel();
    return super.close();
  }

  void clearActionMessage() {
    final current = state;
    if (current is ProfileLoaded && current.actionMessage != null) {
      emit(current.copyWith(actionMessage: null));
    }
  }

  void _handleRealtimeProfileEvent(Map<String, dynamic> data) {
    final current = state;
    if (current is! ProfileLoaded) {
      loadProfile();
      return;
    }

    final eventType = data['eventType']?.toString();
    if (eventType == 'ProfileImageChanged') {
      final newUrl =
          data['profileImageUrl']?.toString() ??
          data['profilePictureUrl']?.toString();
      final updated = current.profile.copyWith(
        profilePictureUrl: newUrl,
        lastCachedAt: DateTime.now(),
      );
      final isSelfEcho =
          _lastLocalAvatarUpload != null &&
          DateTime.now().difference(_lastLocalAvatarUpload!).inSeconds < 15;
      emit(
        current.copyWith(
          profile: updated,
          actionMessage: isSelfEcho ? null : 'تم تحديث الصورة الشخصية حياً ⚡',
        ),
      );
    } else if (eventType == 'CoverImageChanged') {
      final newUrl = data['coverImageUrl']?.toString();
      final updated = current.profile.copyWith(
        coverImageUrl: newUrl,
        lastCachedAt: DateTime.now(),
      );
      final isSelfEcho =
          _lastLocalCoverUpload != null &&
          DateTime.now().difference(_lastLocalCoverUpload!).inSeconds < 15;
      emit(
        current.copyWith(
          profile: updated,
          actionMessage: isSelfEcho ? null : 'تم تحديث صورة الغلاف حياً ⚡',
        ),
      );
    } else if (data.containsKey('employeeCode') ||
        data.containsKey('fullName') ||
        data.containsKey('employmentDuration')) {
      // Received complete DetailedUserProfileDto object
      try {
        final profile = UserProfileModel.fromJson(data);
        final isSelfEcho = _lastLocalProfileUpdate != null &&
            DateTime.now().difference(_lastLocalProfileUpdate!).inSeconds < 15;
        emit(
          ProfileLoaded(
            profile: profile,
            isOffline: false,
            lastCachedAt: DateTime.now(),
            actionMessage: isSelfEcho ? null : 'تمت مزامنة الملف الوظيفي حياً ⚡',
          ),
        );
      } catch (_) {
        loadProfile();
      }
    } else {
      loadProfile();
    }
  }

  Future<void> loadProfile({UserModel? fallbackUser}) async {
    try {
      if (state is! ProfileLoaded) {
        emit(ProfileLoading());
      }
      final profile = await _repository.getMyProfile(
        fallbackUser: fallbackUser,
      );
      emit(
        ProfileLoaded(
          profile: profile,
          isOffline: profile.isOffline,
          lastCachedAt: profile.lastCachedAt,
        ),
      );
    } catch (e) {
      emit(
        ProfileError(
          'تعذر تحميل بيانات الملف الشخصي: ${e.toString().replaceAll("Exception: ", "")}',
        ),
      );
    }
  }

  /// Section 2: Update Allowed Self-Service Profile Fields (PUT /api/profile)
  Future<bool> updateSelfProfile({
    String? fullName,
    String? email,
    String? jobTitle,
    String? phoneNumber,
    String? bio,
    List<String>? skills,
    List<String>? specializations,
    String? phoneNumber2,
    String? address,
    String? emergencyContact,
  }) async {
    final current = state;
    if (current is! ProfileLoaded) return false;

    _lastLocalProfileUpdate = DateTime.now();
    emit(current.copyWith(isSaving: true, actionMessage: null));
    final success = await _repository.updateProfile(
      userId: current.profile.userId,
      fullName: fullName,
      email: email,
      jobTitle: jobTitle,
      phoneNumber: phoneNumber,
      bio: bio,
      skills: skills,
      specializations: specializations,
      phoneNumber2: phoneNumber2,
      address: address,
      emergencyContact: emergencyContact,
    );

    final updated = current.profile.copyWith(
      fullName: fullName ?? current.profile.fullName,
      email: email ?? current.profile.email,
      jobTitle: jobTitle ?? current.profile.jobTitle,
      phoneNumber: phoneNumber ?? current.profile.phoneNumber,
      bio: bio ?? current.profile.bio,
      skills: skills ?? current.profile.skills,
      specializations: specializations ?? current.profile.specializations,
      phoneNumber2: phoneNumber2 ?? current.profile.phoneNumber2,
      address: address ?? current.profile.address,
      emergencyContact: emergencyContact ?? current.profile.emergencyContact,
      lastCachedAt: DateTime.now(),
    );

    if (success) {
      emit(
        ProfileLoaded(
          profile: updated,
          isSaving: false,
          actionMessage: 'تم تحديث الملف الشخصي بنجاح ✅',
        ),
      );
      return true;
    } else {
      // Saved to local offline cache
      emit(
        ProfileLoaded(
          profile: updated.copyWith(isOffline: true),
          isSaving: false,
          actionMessage:
              'تم حفظ التعديلات محلياً وسيتم مزامنتها فور توفر الاتصال 📡',
        ),
      );
      return true;
    }
  }

  Future<bool> updateBioAndSkills({
    required String bio,
    required List<String> skills,
    List<String>? specializations,
  }) async {
    return updateSelfProfile(
      bio: bio,
      skills: skills,
      specializations: specializations,
    );
  }

  Future<bool> updateContactDetails({
    String? phoneNumber,
    required String phoneNumber2,
    required String address,
    required String emergencyContact,
  }) async {
    return updateSelfProfile(
      phoneNumber: phoneNumber,
      phoneNumber2: phoneNumber2,
      address: address,
      emergencyContact: emergencyContact,
    );
  }

  /// Section 3: Upload Profile Photo via Backblaze B2 (POST /api/profile/avatar)
  Future<bool> uploadProfilePhoto(File imageFile) async {
    final current = state;
    if (current is! ProfileLoaded) return false;

    _lastLocalAvatarUpload = DateTime.now();
    emit(current.copyWith(isSaving: true, actionMessage: null));
    final newUrl = await _repository.uploadProfilePhoto(
      file: imageFile,
      userId: current.profile.userId,
    );

    if (newUrl != null) {
      final updated = current.profile.copyWith(
        profilePictureUrl: newUrl,
        lastCachedAt: DateTime.now(),
      );
      final authUser = AuthCubit.instance?.currentUser;
      if (authUser != null) {
        AuthCubit.instance?.updateUser(
          authUser.copyWith(profilePictureUrl: newUrl),
        );
      }
      emit(
        ProfileLoaded(
          profile: updated,
          isSaving: false,
          actionMessage: 'تم تحديث الصورة الشخصية بنجاح 📸',
        ),
      );
      return true;
    } else {
      emit(
        current.copyWith(
          isSaving: false,
          actionMessage: 'فشل رفع الصورة الشخصية ❌',
        ),
      );
      return false;
    }
  }

  /// Section 3: Delete Profile Photo (DELETE /api/profile/avatar)
  Future<bool> deleteProfilePhoto() async {
    final current = state;
    if (current is! ProfileLoaded) return false;

    emit(
      current.copyWith(
        isSaving: true,
        actionMessage: 'جاري حذف الصورة الشخصية...',
      ),
    );
    final success = await _repository.deleteProfilePhoto(
      userId: current.profile.userId,
    );

    if (success) {
      final updated = current.profile.copyWith(
        profilePictureUrl: '',
        lastCachedAt: DateTime.now(),
      );
      final authUser = AuthCubit.instance?.currentUser;
      if (authUser != null) {
        AuthCubit.instance?.updateUser(
          authUser.copyWith(profilePictureUrl: ''),
        );
      }
      emit(
        ProfileLoaded(
          profile: updated,
          isSaving: false,
          actionMessage: 'تم حذف الصورة الشخصية بنجاح 🗑️',
        ),
      );
      return true;
    } else {
      emit(
        current.copyWith(isSaving: false, actionMessage: 'فشل حذف الصورة ❌'),
      );
      return false;
    }
  }

  /// Section 3: Upload Cover Photo via Backblaze B2 (POST /api/profile/cover)
  Future<bool> uploadCoverPhoto(File imageFile) async {
    final current = state;
    if (current is! ProfileLoaded) return false;

    _lastLocalCoverUpload = DateTime.now();
    emit(current.copyWith(isSaving: true, actionMessage: null));
    final newUrl = await _repository.uploadCoverImage(
      file: imageFile,
      userId: current.profile.userId,
    );

    if (newUrl != null) {
      final updated = current.profile.copyWith(
        coverImageUrl: newUrl,
        lastCachedAt: DateTime.now(),
      );
      emit(
        ProfileLoaded(
          profile: updated,
          isSaving: false,
          actionMessage: 'تم تحديث صورة الغلاف بنجاح 🖼️',
        ),
      );
      return true;
    } else {
      emit(
        current.copyWith(
          isSaving: false,
          actionMessage: 'فشل رفع صورة الغلاف ❌',
        ),
      );
      return false;
    }
  }

  /// Section 3: Delete Cover Photo (DELETE /api/profile/cover)
  Future<bool> deleteCoverPhoto() async {
    final current = state;
    if (current is! ProfileLoaded) return false;

    emit(
      current.copyWith(
        isSaving: true,
        actionMessage: 'جاري حذف صورة الغلاف...',
      ),
    );
    final success = await _repository.deleteCoverImage(
      userId: current.profile.userId,
    );

    if (success) {
      final updated = current.profile.copyWith(
        coverImageUrl: '',
        lastCachedAt: DateTime.now(),
      );
      emit(
        ProfileLoaded(
          profile: updated,
          isSaving: false,
          actionMessage: 'تم حذف صورة الغلاف بنجاح 🗑️',
        ),
      );
      return true;
    } else {
      emit(
        current.copyWith(
          isSaving: false,
          actionMessage: 'فشل حذف صورة الغلاف ❌',
        ),
      );
      return false;
    }
  }
}
