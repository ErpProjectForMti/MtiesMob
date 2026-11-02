import 'package:equatable/equatable.dart';
import '../data/profile_models.dart';

abstract class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

class ProfileInitial extends ProfileState {}

class ProfileLoading extends ProfileState {}

class ProfileLoaded extends ProfileState {
  final UserProfileModel profile;
  final bool isOffline;
  final DateTime? lastCachedAt;
  final bool isSaving;
  final String? actionMessage;

  const ProfileLoaded({
    required this.profile,
    this.isOffline = false,
    this.lastCachedAt,
    this.isSaving = false,
    this.actionMessage,
  });

  ProfileLoaded copyWith({
    UserProfileModel? profile,
    bool? isOffline,
    DateTime? lastCachedAt,
    bool? isSaving,
    String? actionMessage,
  }) {
    return ProfileLoaded(
      profile: profile ?? this.profile,
      isOffline: isOffline ?? this.isOffline,
      lastCachedAt: lastCachedAt ?? this.lastCachedAt,
      isSaving: isSaving ?? this.isSaving,
      actionMessage: actionMessage,
    );
  }

  @override
  List<Object?> get props => [
    profile,
    isOffline,
    lastCachedAt,
    isSaving,
    actionMessage,
  ];
}

class ProfileError extends ProfileState {
  final String message;
  const ProfileError(this.message);

  @override
  List<Object?> get props => [message];
}
