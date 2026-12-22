import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../database/database_service.dart';
import '../../providers/font_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../widgets/common/action_menu.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_toast.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dbService = DatabaseService.instance;
    final currentFont = ref.watch(fontProvider);

    return Scaffold(
      backgroundColor: AppColors.neutral1,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'About',
              style: AppTypography.heading3.copyWith(
                color: AppColors.neutral12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'A local-first, private personal journaling & reflection tool',
              style: AppTypography.body.copyWith(color: AppColors.neutral10),
            ),
            const SizedBox(height: AppSpacing.xxl),

            // Font Selector Section
            Row(
              children: [
                Text(
                  'Application Font',
                  style: AppTypography.subtitle.copyWith(
                    color: AppColors.neutral11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: 480,
              child: ActionMenuButton(
                tooltip: 'Select application font',
                items: [
                  for (final font in AppFontFamily.values)
                    ActionMenuItem(
                      label: font.label,
                      icon: font == currentFont
                          ? PhosphorIconsRegular.check
                          : null,
                      iconColor: AppColors.primary9,
                      onTap: () {
                        ref.read(fontProvider.notifier).setFont(font);
                        AppToast.show(
                          context,
                          message: 'Font updated to ${font.label}',
                          type: ToastType.success,
                        );
                      },
                    ),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  decoration: ShapeDecoration(
                    color: AppColors.neutral4,
                    shape: ContinuousRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: const BorderSide(
                        color: AppColors.neutral5,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          currentFont.label,
                          style: currentFont.getTextStyle(
                            textStyle: AppTypography.caption.copyWith(
                              color: AppColors.neutral12,
                            ),
                          ),
                        ),
                      ),
                      const PhosphorIcon(
                        PhosphorIconsRegular.caretDown,
                        size: 16,
                        color: AppColors.neutral11,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.xxl),

            // Storage Folder Section
            Row(
              children: [
                Text(
                  'Database & Storage Location',
                  style: AppTypography.subtitle.copyWith(
                    color: AppColors.neutral11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            SelectableText(
              dbService.dbPath,
              style: AppTypography.body.copyWith(
                color: AppColors.primary9,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Open Storage Folder in Explorer',
              icon: PhosphorIconsDuotone.folderOpen,
              size: AppButtonSize.medium,
              variant: AppButtonVariant.primary,
              onPressed: () async {
                try {
                  await dbService.openStorageFolder();
                } catch (e) {
                  if (context.mounted) {
                    AppToast.show(
                      context,
                      message: 'Failed to open folder: $e',
                      type: ToastType.error,
                    );
                  }
                }
              },
            ),

            const SizedBox(height: AppSpacing.xxl),

            Text(
              'Keyboard Shortcuts',
              style: AppTypography.subtitle.copyWith(
                color: AppColors.neutral11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const _TechItem('Ctrl + N', 'New journal entry'),
            const _TechItem('Ctrl + L', 'New letter'),
            const _TechItem(
              'Ctrl + S / Ctrl + Enter',
              'Save journal, letter, or submit follow-up',
            ),
            const _TechItem(
              'F11',
              'Toggle focus mode in journal & letter editor',
            ),
            const _TechItem(
              'Esc',
              'Exit focus mode (or read-only mode in letter editor)',
            ),
            const _TechItem(
              'Ctrl + Alt + Enter',
              'Edit journal entry (in diary detail view)',
            ),
            const _TechItem(
              'Ctrl + K',
              'Toggle details panel (in diary detail view)',
            ),

            const SizedBox(height: AppSpacing.xxl),

            // Why this journaling app
            Text(
              'Why this journaling app?',
              style: AppTypography.subtitle.copyWith(
                color: AppColors.neutral11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Honestly, I\'m not sure either. I tried a bunch of journaling apps, but I always felt pressured to write regularly. Every app seems obsessed with returning users, streaks, and push notifications. Eventually, I had enough. That\'s when I switched completely to Obsidian, and I loved it. I still do. But something always felt missing.',
              style: AppTypography.caption.copyWith(
                color: AppColors.neutral10,
                height: 1.6,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Don\'t get me wrong. Obsidian is an incredible tool with unmatched customization options. Still, I wanted something more personal. So I decided to design the kind of app I had in my mind. I explored the journaling and tracking app space and came up with a simple concept. But back then, I was still just a designer. I couldn\'t bring it to life. I even thought of open-sourcing the design, but the pressure to organize it all made me postpone it… and two years just slipped by.',
              style: AppTypography.caption.copyWith(
                color: AppColors.neutral10,
                height: 1.6,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Then large language models started getting really capable, and in just one day, I managed to build the skeleton of this platform.',
              style: AppTypography.caption.copyWith(
                color: AppColors.neutral10,
                height: 1.6,
              ),
            ),

            const SizedBox(height: AppSpacing.sm),
            Text(
              'This app is a local-first, private journaling tool designed for personal use only. All your data is stored in a local SQLite database (sqflite_common_ffi). Individual journals and letters can be exported as .md (Markdown) files, but the main application data stays within the local database. Nothing is ever sent to or stored on any remote server. Your thoughts remain entirely private on your device. The goal of this project is to provide a simple, fast, and customizable journaling experience. By keeping everything local, you have full ownership and control over your data. Oh and another thing. Since you have full database access, you can just create your own version of a journaling app. You are not tied to this UI. This is the freedom of choice. You don\'t need to deploy or host anything. Everything runs on your own computer.',
              style: AppTypography.caption.copyWith(
                color: AppColors.neutral10,
                height: 1.6,
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: const BoxDecoration(
                color: AppColors.neutral3,
                border: Border(
                  left: BorderSide(color: AppColors.moodTired, width: 3),
                ),
              ),
              child: Text(
                'To prevent data corruption and data loss, please back up your database occasionally and save it in a secure location, cloud or local - your choice. Your data, your responsibility.',
                style: AppTypography.body.copyWith(
                  color: AppColors.neutral11,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.xxl),

            Text(
              'Technology Stack',
              style: AppTypography.subtitle.copyWith(
                color: AppColors.neutral11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const _TechItem('Framework', 'Flutter (Windows Desktop)'),
            const _TechItem('Language', 'Dart 3.x'),
            const _TechItem(
              'Database',
              'SQLite via sqflite_common_ffi (Local file-based)',
            ),
            const _TechItem('Icons', 'Phosphor Icons (phosphoricons_flutter)'),
            const _TechItem('State Management', 'Riverpod (flutter_riverpod)'),
            const _TechItem('Routing', 'GoRouter'),
            const _TechItem('Encryption', 'AES-256-GCM + Argon2id (RFC 9106)'),

            const SizedBox(height: AppSpacing.lg),

            Text(
              'Disclaimer',
              style: AppTypography.subtitle.copyWith(
                color: AppColors.neutral11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'I\'m a designer who had an idea and used LLMs to bring it to life. This is a completely vibe-coded app, which means the code was built iteratively through prompting (thanks to Google AI, Claude, DeepSeek, and others). Since I\'ve built multiple projects this way, I know what to expect, what not to expect, and what to change when something goes wrong or when to just restart things. I tested this in multiple ways and even used it for a few months. No issues found so far. If you encounter a bug, the best course of action is to review the code (using any LLM or by yourself) or restart the application. If you suspect data corruption, you can inspect the journal.db file in the storage folder using any DB browser. As a last resort, deleting the journal.db file will reset the application to a clean state but all journal entries will be lost.',
              style: AppTypography.caption.copyWith(
                color: AppColors.neutral10,
                height: 1.6,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            const SizedBox(height: AppSpacing.lg),

            Text(
              'Release',
              style: AppTypography.subtitle.copyWith(
                color: AppColors.neutral11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '0.1.0: Shared the first public version on 4th December 2025. I used it regularly since then and noticed a few issues and other things I wanted to improve.',
              style: AppTypography.caption.copyWith(
                color: AppColors.neutral10,
                height: 1.6,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '2.1.0: Last stable Next JS version. A lot has changed, including layouts, and I\'ve added a feature to write letters. I noticed there\'s demand for this kind of features, browsing forums made one thing clear: people like writing letters to get things off their mind and reflect on them. I also changed PIN-based security to passphrase-based encryption to make the application more secure and private. If you plan to upgrade, please take a backup of your db. I have tried my best to not mess up, but things can go wrong.',
              style: AppTypography.caption.copyWith(
                color: AppColors.neutral10,
                height: 1.6,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '3.0.0: Complete migration to Flutter. Changed the design too while adding more functionalities. Make sure to take backup of the DB before migrating.',
              style: AppTypography.caption.copyWith(
                color: AppColors.neutral10,
                height: 1.6,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'GitHub',
              icon: PhosphorIconsDuotone.githubLogo,
              size: AppButtonSize.medium,
              variant: AppButtonVariant.neutral,
              onPressed: () async {
                await Process.run('rundll32', [
                  'url.dll,FileProtocolHandler',
                  'https://github.com/romiojoseph/journal/releases',
                ]);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TechItem extends StatelessWidget {
  final String label;
  final String value;

  const _TechItem(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 180,
            child: Text(
              '• $label:',
              style: AppTypography.caption.copyWith(
                color: AppColors.neutral9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.caption.copyWith(color: AppColors.neutral11),
            ),
          ),
        ],
      ),
    );
  }
}
