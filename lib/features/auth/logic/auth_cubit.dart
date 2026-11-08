import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/signalr_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/sync_service.dart';
import '../../ai_assistant/logic/ai_chat_cubit.dart';
import '../../ai_assistant/services/ai_access_manager.dart';
import '../../chat/logic/chat_cubit.dart';
import '../../tickets/logic/tickets_cubit.dart';
import '../data/auth_repository.dart';
import '../data/user_model.dart';
import '../services/app_lock_manager.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  static AuthCubit? instance;

  final AuthRepository _authRepository = AuthRepository();
  final SignalRService _signalRService = SignalRService();
  final SyncService _syncService = SyncService();
  StreamSubscription? _profileSub;
  StreamSubscription? _realtimeSub;

  AuthCubit() : super(AuthInitial()) {
    instance = this;
    DioClient.onSessionExpired = () {
      logout();
    };
  }

  UserModel? get currentUser {
    if (state is Authenticated) {
      return (state as Authenticated).user;
    }
    return null;
  }

  Future<void> checkAuth() async {
    try {
      final user = await _authRepository.checkAuth();
      if (user != null) {
        await AppLockManager().checkInitialLock();
        emit(Authenticated(user));
        _onAuthenticated();
      } else {
        emit(Unauthenticated());
      }
    } catch (_) {
      emit(Unauthenticated());
    }
  }

  Future<void> login(String email, String password) async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.login(
        email: email,
        password: password,
      );
      AppLockManager().notifyAuthenticated();
      emit(Authenticated(user));
      _onAuthenticated();
    } catch (e) {
      emit(AuthError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> loginWithBiometrics() async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.loginWithBiometrics();
      if (user != null) {
        AppLockManager().notifyAuthenticated();
        emit(Authenticated(user));
        _onAuthenticated();
      } else {
        // User cancelled or dismissed prompt - stay unauthenticated without error banner
        emit(Unauthenticated());
      }
    } catch (e) {
      emit(AuthError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  void _onAuthenticated() {
    _signalRService.connect();
    _syncService.syncDelta();
    NotificationService().registerDeviceWithBackend(force: true);
    AiAccessManager.checkUserAiAccess();
    TicketsCubit.instance?.resetAndReload();

    _profileSub?.cancel();
    _realtimeSub?.cancel();
    _profileSub = _signalRService.onProfileUpdated.listen((data) {
      _handleRealtimeUserUpdate(data);
    });
    _realtimeSub = _signalRService.onRealtimeSync.listen((data) {
      final type = data['type']?.toString().toLowerCase();
      if (type == 'profile' || type == 'user' || type == 'reconnected') {
        _handleRealtimeUserUpdate(data);
      }
    });
  }

  Future<void> _handleRealtimeUserUpdate(Map<String, dynamic> data) async {
    final active = currentUser;
    if (active == null) return;

    final targetUserId = data['userId']?.toString() ?? data['id']?.toString();
    if (targetUserId != null &&
        targetUserId.isNotEmpty &&
        targetUserId.toLowerCase() != active.id.toLowerCase()) {
      return;
    }

    await refreshCurrentUser(silent: true);
  }

  Future<void> refreshCurrentUser({bool silent = true}) async {
    try {
      final freshUser = await _authRepository.checkAuth();
      if (freshUser != null) {
        emit(Authenticated(freshUser));
        AiAccessManager.checkUserAiAccess();
      }
    } catch (_) {}
  }

  Future<void> logout() async {
    emit(AuthLoading());
    _profileSub?.cancel();
    _realtimeSub?.cancel();
    AiAccessManager.isAiFeatureVisible = false;
    AiChatCubit.instance?.resetState();
    ChatCubit.instance?.resetState();
    TicketsCubit.instance?.reset();
    await NotificationService().unregisterDeviceFromBackend();
    await _signalRService.disconnect();
    await _authRepository.logout();
    AppLockManager().reset();
    emit(Unauthenticated());
  }

  void updateUser(UserModel updatedUser) {
    if (state is Authenticated) {
      emit(Authenticated(updatedUser));
    }
  }

  @override
  Future<void> close() {
    if (instance == this) instance = null;
    DioClient.onSessionExpired = null;
    _profileSub?.cancel();
    _realtimeSub?.cancel();
    return super.close();
  }
}
