import 'dart:async';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/signalr_service.dart';
import '../../auth/data/user_model.dart';
import '../data/profile_repository.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepository _repository = ProfileRepository();
  StreamSubscription? _signalRSub;

  ProfileCubit() : super(ProfileInitial()) {
    // Listen to real-time profile updates from Web and Backend
    _signalRSub = SignalRService().onProfileUpdated.listen((data) {
      loadProfile();
    });
  }

  @override
  Future<void> close() {
    _signalRSub?.cancel();
    return super.close();
  }

  Future<void> loadProfile({UserModel? fallbackUser}) async {
    try {
      if (state is! ProfileLoaded) {
        emit(ProfileLoading());
      }
      final profile = await _repository.getMyProfile(fallbackUser: fallbackUser);
      emit(ProfileLoaded(
        profile: profile,
        isOffline: profile.isOffline,
        lastCachedAt: profile.lastCachedAt,
      ));
    } catch (e) {
      emit(ProfileError('تعذر تحميل بيانات الملف الشخصي: ${e.toString().replaceAll("Exception: ", "")}'));
    }
  }

  Future<bool> updateBioAndSkills({
    required String bio,
    required List<String> skills,
  }) async {
    final current = state;
    if (current is! ProfileLoaded) return false;

    emit(current.copyWith(isSaving: true));
    final success = await _repository.updateProfile(
      userId: current.profile.userId,
      bio: bio,
      skills: skills,
    );

    if (success) {
      final updated = current.profile.copyWith(
        bio: bio,
        skills: skills,
        lastCachedAt: DateTime.now(),
      );
      emit(ProfileLoaded(
        profile: updated,
        isSaving: false,
        actionMessage: 'تم تحديث النبذة التعريفية والمهارات بنجاح ✅',
      ));
      return true;
    } else {
      emit(current.copyWith(
        isSaving: false,
        actionMessage: 'فشل حفظ التعديلات، يرجى المحاولة لاحقاً ❌',
      ));
      return false;
    }
  }

  Future<bool> updateContactDetails({
    required String phoneNumber2,
    required String address,
    required String emergencyContact,
  }) async {
    final current = state;
    if (current is! ProfileLoaded) return false;

    emit(current.copyWith(isSaving: true));
    final success = await _repository.updateProfile(
      userId: current.profile.userId,
      phoneNumber2: phoneNumber2,
      address: address,
      emergencyContact: emergencyContact,
    );

    if (success) {
      final updated = current.profile.copyWith(
        phoneNumber2: phoneNumber2,
        address: address,
        emergencyContact: emergencyContact,
        lastCachedAt: DateTime.now(),
      );
      emit(ProfileLoaded(
        profile: updated,
        isSaving: false,
        actionMessage: 'تم تحديث بيانات الاتصال والعنوان بنجاح ✅',
      ));
      return true;
    } else {
      emit(current.copyWith(
        isSaving: false,
        actionMessage: 'فشل حفظ بيانات الاتصال ❌',
      ));
      return false;
    }
  }

  Future<bool> uploadProfilePhoto(File imageFile) async {
    final current = state;
    if (current is! ProfileLoaded) return false;

    emit(current.copyWith(isSaving: true, actionMessage: 'جاري رفع الصورة الشخصية إلى السحابة...'));
    final newUrl = await _repository.uploadProfilePhoto(
      file: imageFile,
      userId: current.profile.userId,
    );

    if (newUrl != null) {
      final updated = current.profile.copyWith(
        profilePictureUrl: newUrl,
        lastCachedAt: DateTime.now(),
      );
      emit(ProfileLoaded(
        profile: updated,
        isSaving: false,
        actionMessage: 'تم تحديث الصورة الشخصية بنجاح 📸',
      ));
      return true;
    } else {
      emit(current.copyWith(
        isSaving: false,
        actionMessage: 'فشل رفع الصورة الشخصية ❌',
      ));
      return false;
    }
  }

  Future<bool> uploadCoverPhoto(File imageFile) async {
    final current = state;
    if (current is! ProfileLoaded) return false;

    emit(current.copyWith(isSaving: true, actionMessage: 'جاري رفع صورة الغلاف...'));
    final newUrl = await _repository.uploadCoverImage(
      file: imageFile,
      userId: current.profile.userId,
    );

    if (newUrl != null) {
      final updated = current.profile.copyWith(
        coverImageUrl: newUrl,
        lastCachedAt: DateTime.now(),
      );
      emit(ProfileLoaded(
        profile: updated,
        isSaving: false,
        actionMessage: 'تم تحديث صورة الغلاف بنجاح 🖼️',
      ));
      return true;
    } else {
      emit(current.copyWith(
        isSaving: false,
        actionMessage: 'فشل رفع صورة الغلاف ❌',
      ));
      return false;
    }
  }

  Future<bool> deleteProfilePhoto() async {
    final current = state;
    if (current is! ProfileLoaded) return false;

    emit(current.copyWith(isSaving: true));
    final success = await _repository.updateProfile(
      userId: current.profile.userId,
      profilePictureUrl: '',
    );

    if (success) {
      final updated = current.profile.copyWith(
        profilePictureUrl: null,
        lastCachedAt: DateTime.now(),
      );
      emit(ProfileLoaded(
        profile: updated,
        isSaving: false,
        actionMessage: 'تم حذف الصورة الشخصية بنجاح 🗑️',
      ));
      return true;
    } else {
      emit(current.copyWith(
        isSaving: false,
        actionMessage: 'فشل حذف الصورة ❌',
      ));
      return false;
    }
  }
}
