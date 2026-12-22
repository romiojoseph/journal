import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_config.dart';
import '../../providers/vault_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_text_field.dart';

class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  final TextEditingController _passphrase1Controller = TextEditingController();
  final TextEditingController _passphrase2Controller = TextEditingController();
  final TextEditingController _disablePassphraseController =
      TextEditingController();
  bool _isConfirmingDisable = false;
  bool _isProcessing = false;

  @override
  void dispose() {
    _passphrase1Controller.dispose();
    _passphrase2Controller.dispose();
    _disablePassphraseController.dispose();
    super.dispose();
  }

  Future<void> _handleEnable() async {
    final p1 = _passphrase1Controller.text;
    final p2 = _passphrase2Controller.text;

    if (p1.isEmpty) {
      AppDialog.showAlert(
        context: context,
        title: 'Passphrase Required',
        message: 'Passphrase cannot be empty.',
      );
      return;
    }

    if (p1.length < AppConfig.minimumPassphraseLength) {
      AppDialog.showAlert(
        context: context,
        title: 'Passphrase Too Short',
        message:
            'Passphrase must be at least ${AppConfig.minimumPassphraseLength} characters long for secure encryption.',
      );
      return;
    }

    if (p1 != p2) {
      AppDialog.showAlert(
        context: context,
        title: 'Mismatch',
        message: 'Passphrases do not match. Please verify and try again.',
      );
      return;
    }

    setState(() => _isProcessing = true);
    final success = await ref.read(vaultProvider.notifier).enableEncryption(p1);

    if (mounted) {
      setState(() => _isProcessing = false);
      if (success) {
        _passphrase1Controller.clear();
        _passphrase2Controller.clear();
        AppDialog.showAlert(
          context: context,
          title: 'Encryption Enabled',
          message:
              'All your entries and letters have been securely encrypted with AES-256-GCM and Argon2id.',
        );
      } else {
        AppDialog.showAlert(
          context: context,
          title: 'Error',
          message: 'Failed to enable encryption.',
        );
      }
    }
  }

  Future<void> _handleDisable() async {
    final passphrase = _disablePassphraseController.text;
    if (passphrase.isEmpty) {
      AppDialog.showAlert(
        context: context,
        title: 'Passphrase Required',
        message:
            'Please enter your passphrase to confirm disabling encryption.',
      );
      return;
    }

    setState(() => _isProcessing = true);
    final success = await ref
        .read(vaultProvider.notifier)
        .disableEncryption(passphrase);

    if (mounted) {
      setState(() {
        _isProcessing = false;
        _isConfirmingDisable = false;
      });
      if (success) {
        _disablePassphraseController.clear();
        AppDialog.showAlert(
          context: context,
          title: 'Encryption Disabled',
          message:
              'Encryption has been removed and all entries decrypted to plain text.',
        );
      } else {
        AppDialog.showAlert(
          context: context,
          title: 'Error',
          message: 'Incorrect passphrase. Failed to disable encryption.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vaultState = ref.watch(vaultProvider);
    final isEnabled = vaultState.isPinEnabled;

    return Scaffold(
      backgroundColor: AppColors.neutral1,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Security & Vault Lock',
              style: AppTypography.heading3.copyWith(
                color: AppColors.neutral12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Local AES-256-GCM authenticated encryption with Argon2id key derivation',
              style: AppTypography.body.copyWith(color: AppColors.neutral10),
            ),
            const SizedBox(height: AppSpacing.xl),

            Row(
              children: [
                Text(
                  isEnabled
                      ? 'Encryption is currently enabled'
                      : 'Encryption is currently disabled',
                  style: AppTypography.heading6.copyWith(
                    color: isEnabled
                        ? AppColors.neutral12
                        : AppColors.neutral11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),

            if (isEnabled) ...[
              if (!_isConfirmingDisable) ...[
                Text(
                  'Your journal is encrypted with AES-256-GCM and Argon2id. To change or remove your passphrase, you must disable encryption first, which decrypts all existing entries.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.neutral10,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'Disable Encryption',
                  size: AppButtonSize.large,
                  variant: AppButtonVariant.danger,
                  onPressed: () => setState(() => _isConfirmingDisable = true),
                ),
              ] else ...[
                Text(
                  'Enter your current passphrase to confirm disabling encryption:',
                  style: AppTypography.body.copyWith(
                    color: AppColors.neutral10,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: 720,
                  child: AppTextField(
                    controller: _disablePassphraseController,
                    size: AppTextFieldSize.large,
                    obscureText: true,
                    textAlign: TextAlign.center,
                    hintText: 'Enter passphrase...',
                    style: AppTypography.heading6.copyWith(
                      color: AppColors.neutral12,
                      letterSpacing: 8,
                    ),
                    hintStyle: AppTypography.body.copyWith(
                      color: AppColors.neutral8,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    AppButton(
                      label: 'Cancel',
                      size: AppButtonSize.large,
                      variant: AppButtonVariant.outline,
                      onPressed: () =>
                          setState(() => _isConfirmingDisable = false),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppButton(
                      label: 'Confirm & Disable',
                      size: AppButtonSize.large,
                      variant: AppButtonVariant.danger,
                      isLoading: _isProcessing,
                      onPressed: _isProcessing ? null : _handleDisable,
                    ),
                  ],
                ),
              ],
            ] else ...[
              Text(
                'Use a passphrase to encrypt your entries. There is no "Forgot Passphrase" option. If you lose it, all encrypted data is permanently unreadable with no way to recover it. Store your passphrase in a password manager like Bitwarden. Your data and privacy are entirely in your hands. If you are confident no one else has access to your device, you can skip encryption entirely.',
                style: AppTypography.caption.copyWith(
                  color: AppColors.neutral10,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: 720,
                child: AppTextField(
                  controller: _passphrase1Controller,
                  size: AppTextFieldSize.large,
                  obscureText: true,
                  textAlign: TextAlign.center,
                  hintText: 'Enter new passphrase...',
                  style: AppTypography.heading6.copyWith(
                    color: AppColors.neutral12,
                    letterSpacing: 8,
                  ),
                  hintStyle: AppTypography.body.copyWith(
                    color: AppColors.neutral8,
                    letterSpacing: 0,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: 720,
                child: AppTextField(
                  controller: _passphrase2Controller,
                  size: AppTextFieldSize.large,
                  obscureText: true,
                  textAlign: TextAlign.center,
                  hintText: 'Confirm passphrase...',
                  style: AppTypography.heading6.copyWith(
                    color: AppColors.neutral12,
                    letterSpacing: 8,
                  ),
                  hintStyle: AppTypography.body.copyWith(
                    color: AppColors.neutral8,
                    letterSpacing: 0,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: 720,
                child: AppButton(
                  label: 'Enable Encryption',
                  size: AppButtonSize.large,
                  variant: AppButtonVariant.primary,
                  isLoading: _isProcessing,
                  onPressed: _isProcessing ? null : _handleEnable,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),

            Text(
              'Note: Journal entries, letters, follow-ups, and drafts are encrypted with AES-256-GCM. Tag names, timestamps, and entry counts remain unencrypted in the local database for fast filtering and stats.',
              style: AppTypography.caption.copyWith(
                color: AppColors.neutral10,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
