import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../config/app_config.dart';
import 'database_providers.dart';

class VaultState {
  final bool isPinEnabled;
  final bool isUnlocked;
  final bool isLoading;
  final String? error;
  final DateTime? sessionExpiry;

  const VaultState({
    this.isPinEnabled = false,
    this.isUnlocked = true,
    this.isLoading = true,
    this.error,
    this.sessionExpiry,
  });

  Duration get remainingTime {
    if (sessionExpiry == null) return Duration.zero;
    final diff = sessionExpiry!.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  bool get isAlert => remainingTime.inSeconds > 0 && remainingTime.inSeconds <= 60;

  VaultState copyWith({
    bool? isPinEnabled,
    bool? isUnlocked,
    bool? isLoading,
    String? error,
    DateTime? sessionExpiry,
    bool clearExpiry = false,
  }) {
    return VaultState(
      isPinEnabled: isPinEnabled ?? this.isPinEnabled,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      sessionExpiry: clearExpiry ? null : (sessionExpiry ?? this.sessionExpiry),
    );
  }
}

class VaultNotifier extends StateNotifier<VaultState> {
  final Ref _ref;
  Timer? _sessionTimer;

  VaultNotifier(this._ref) : super(const VaultState()) {
    checkStatus();
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    super.dispose();
  }

  void _startSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!state.isUnlocked || state.sessionExpiry == null) {
        _sessionTimer?.cancel();
        return;
      }

      if (state.remainingTime <= Duration.zero) {
        lock();
      } else {
        // Trigger state refresh for remainingTime countdown
        state = state.copyWith();
      }
    });
  }

  Future<void> checkStatus() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final settingsRepo = _ref.read(settingsRepositoryProvider);
      final isPinEnabled = await settingsRepo.isPinEnabled();

      if (!isPinEnabled) {
        state = state.copyWith(
          isPinEnabled: false,
          isUnlocked: true,
          isLoading: false,
          clearExpiry: true,
        );
        return;
      }

      final crypto = _ref.read(encryptionServiceProvider);
      final isUnlocked = crypto.hasKey;

      if (isUnlocked) {
        final expiry = DateTime.now().add(AppConfig.sessionTimeout);
        state = state.copyWith(
          isPinEnabled: true,
          isUnlocked: true,
          isLoading: false,
          sessionExpiry: expiry,
        );
        _startSessionTimer();
      } else {
        state = state.copyWith(
          isPinEnabled: true,
          isUnlocked: false,
          isLoading: false,
          clearExpiry: true,
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<bool> unlock(String passphrase) async {
    try {
      final settingsRepo = _ref.read(settingsRepositoryProvider);
      final success = await settingsRepo.verifyPassphrase(passphrase);

      if (success) {
        final expiry = DateTime.now().add(AppConfig.sessionTimeout);
        state = state.copyWith(
          isUnlocked: true,
          isLoading: false,
          error: null,
          sessionExpiry: expiry,
        );
        _startSessionTimer();
        return true;
      } else {
        state = state.copyWith(
          isUnlocked: false,
          isLoading: false,
          error: 'Incorrect passphrase. Please try again.',
          clearExpiry: true,
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  void extendSession(int minutes) {
    if (!state.isUnlocked) return;
    final base = state.sessionExpiry != null && state.sessionExpiry!.isAfter(DateTime.now())
        ? state.sessionExpiry!
        : DateTime.now();
    final newExpiry = base.add(Duration(minutes: minutes));
    state = state.copyWith(sessionExpiry: newExpiry);
    _startSessionTimer();
  }

  void lock() {
    _sessionTimer?.cancel();
    final crypto = _ref.read(encryptionServiceProvider);
    crypto.clearKey();
    state = state.copyWith(
      isUnlocked: false,
      clearExpiry: true,
    );
  }

  Future<bool> enableEncryption(String passphrase) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final settingsRepo = _ref.read(settingsRepositoryProvider);
      await settingsRepo.enableEncryption(passphrase);
      final expiry = DateTime.now().add(AppConfig.sessionTimeout);
      state = state.copyWith(
        isPinEnabled: true,
        isUnlocked: true,
        isLoading: false,
        sessionExpiry: expiry,
      );
      _startSessionTimer();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<bool> disableEncryption(String passphrase) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final settingsRepo = _ref.read(settingsRepositoryProvider);
      final success = await settingsRepo.disableEncryption(passphrase);
      if (success) {
        _sessionTimer?.cancel();
        state = state.copyWith(
          isPinEnabled: false,
          isUnlocked: true,
          isLoading: false,
          clearExpiry: true,
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Incorrect passphrase. Failed to disable encryption.',
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }
}

final vaultProvider = StateNotifierProvider<VaultNotifier, VaultState>((ref) {
  return VaultNotifier(ref);
});
