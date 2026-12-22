import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../providers/journal_provider.dart';
import '../../providers/letter_provider.dart';
import '../../providers/vault_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/lock_messages.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  static const int _maxAttemptsBeforeLockout = 12;
  static const Duration _lockoutDuration = Duration(seconds: 30);

  final TextEditingController _passphraseController = TextEditingController();
  bool _isProcessing = false;
  String? _errorMessage = _persistedError;
  static String? _persistedError;
  static int _failedAttempts = 0;
  static DateTime? _lockoutUntil;
  Timer? _lockoutTimer;

  bool get _isLockedOut =>
      _lockoutUntil != null && DateTime.now().isBefore(_lockoutUntil!);

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _passphraseController.dispose();
    super.dispose();
  }

  void _startLockoutTimer() {
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (!_isLockedOut) {
        timer.cancel();
        _lockoutUntil = null;
        _persistedError = null;
        setState(() => _errorMessage = null);
      } else {
        final remaining =
            _lockoutUntil!.difference(DateTime.now()).inSeconds + 1;
        final msg = 'Too many failed attempts. Try again in ${remaining}s.';
        _persistedError = msg;
        setState(() => _errorMessage = msg);
      }
    });
  }

  Future<void> _handleUnlock() async {
    if (_isLockedOut) {
      final remaining = _lockoutUntil!.difference(DateTime.now()).inSeconds + 1;
      setState(() {
        _errorMessage = 'Too many failed attempts. Try again in ${remaining}s.';
      });
      return;
    }
    final passphrase = _passphraseController.text;
    if (passphrase.isEmpty) {
      setState(() => _errorMessage = 'Please enter your passphrase');
      return;
    }

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    await Future<void>.delayed(const Duration(milliseconds: 16));

    final success = await ref.read(vaultProvider.notifier).unlock(passphrase);

    if (mounted) {
      setState(() => _isProcessing = false);
      if (success) {
        LockMessages.reset();
        _failedAttempts = 0;
        _lockoutUntil = null;
        _lockoutTimer?.cancel();
        _persistedError = null;
        // Refresh data
        ref.read(journalProvider.notifier).loadJournals();
        ref.read(letterProvider.notifier).loadLetters();
        context.go('/diary');
      } else {
        _failedAttempts++;
        if (_failedAttempts >= _maxAttemptsBeforeLockout) {
          _failedAttempts = 0;
          _lockoutUntil = DateTime.now().add(_lockoutDuration);
          _startLockoutTimer();
          final msg =
              'Too many failed attempts. Try again in ${_lockoutDuration.inSeconds}s.';
          _persistedError = msg;
          setState(() => _errorMessage = msg);
        } else {
          final msg = LockMessages.nextWrongAttempt();
          _persistedError = msg;
          setState(() {
            _errorMessage = msg;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(color: Colors.black.withValues(alpha: 0.9)),
          ),
          Center(
            child: SingleChildScrollView(
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxWidth: 550),
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: AppColors.neutral1,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.neutral3, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.08),
                      blurRadius: 32,
                      spreadRadius: 8,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.neutral4,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.neutral6),
                      ),
                      child: const Center(
                        child: PhosphorIcon(
                          PhosphorIconsFill.lockKey,
                          color: AppColors.primary9,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Vault Locked',
                      style: AppTypography.heading3.copyWith(
                        color: AppColors.neutral12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'This journal is locked. Please enter your passphrase to continue',
                      style: AppTypography.body.copyWith(
                        color: AppColors.neutral10,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xxl),

                    AppTextField(
                      controller: _passphraseController,
                      size: AppTextFieldSize.large,
                      obscureText: true,
                      autofocus: true,
                      textAlign: TextAlign.center,
                      hintText: '••••••••',
                      style: AppTypography.heading6.copyWith(
                        color: AppColors.neutral12,
                        letterSpacing: 8,
                      ),
                      hintStyle: AppTypography.heading6.copyWith(
                        color: AppColors.neutral8,
                        letterSpacing: 8,
                      ),
                      onSubmitted: (_) => _handleUnlock(),
                    ),

                    if (_errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        _errorMessage!,
                        style: AppTypography.body.copyWith(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],

                    const SizedBox(height: AppSpacing.xl),

                    SizedBox(
                      width: double.infinity,
                      child: AppButton(
                        label: 'Unlock Vault',
                        size: AppButtonSize.large,
                        variant: AppButtonVariant.primary,
                        onPressed: _isProcessing ? null : _handleUnlock,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SizedBox(
                      width: double.infinity,
                      child: AppButton(
                        label: 'Close App',
                        size: AppButtonSize.large,
                        variant: AppButtonVariant.ghost,
                        onPressed: () => exit(0),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
