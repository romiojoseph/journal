import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../database/database_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import 'app_button.dart';

class OnboardingDialog extends StatelessWidget {
  const OnboardingDialog({super.key});

  static Future<bool> shouldShow() async {
    try {
      final db = DatabaseService.instance.db;
      final rows = await db.query(
        'settings',
        where: 'key = ?',
        whereArgs: ['hasOnboarded'],
      );
      if (rows.isNotEmpty) {
        return rows.first['value'] != 'true';
      }

      // If not marked in settings yet, check if journals already exist
      final countRes = await db.rawQuery(
        'SELECT COUNT(*) as count FROM journals WHERE deletedAt IS NULL',
      );
      final count = countRes.isNotEmpty
          ? (countRes.first['count'] as int? ?? 0)
          : 0;
      if (count > 0) {
        await db.insert('settings', {
          'key': 'hasOnboarded',
          'value': 'true',
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        return false;
      }

      return true;
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      return !(prefs.getBool('hasOnboarded') ?? false);
    }
  }

  static Future<void> checkAndShow(BuildContext context) async {
    final show = await shouldShow();

    if (show && context.mounted) {
      showDialog(
        context: context,
        useRootNavigator: true,
        barrierDismissible: false,
        builder: (context) => const OnboardingDialog(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.neutral3,
      shape: ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(32),
        side: const BorderSide(color: AppColors.neutral6, width: 2),
      ),
      child: Container(
        width: 580,
        padding: AppSpacing.paddingXxl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hey there!',
              style: AppTypography.heading4.copyWith(
                color: AppColors.neutral12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Before we begin, a few things...',
              style: AppTypography.subtitle.copyWith(color: AppColors.neutral9),
            ),
            const Divider(color: AppColors.neutral4, height: AppSpacing.xl),

            _BulletItem('Write whenever it feels right.'),
            _BulletItem(
              'No need to write every day or feel pressured to track emotions daily. There are no streaks or deadlines. It\'s all up to you.',
            ),
            _BulletItem(
              'You have full ownership of your data. It\'s stored locally in a .db format, and you can take it with you anytime you wish. No strings attached, no clauses. Just your data, always yours.',
            ),
            _BulletItem(
              'To prevent data corruption and data loss, please back up your database occasionally and save it in a secure location, cloud or local - your choice. Your data, your responsibility.',
            ),
            _BulletItem(
              'No account or email needed. Nothing gets sent or received, not even anonymous tracking.',
            ),
            _BulletItem(
              'Disclaimer: Please note that this is a vibe coded app. The source code is available publicly, so you or anyone you know can check it out and only use if you\'re comfortable with it.',
            ),

            const SizedBox(height: AppSpacing.xl),
            Align(
              alignment: Alignment.centerRight,
              child: AppButton(
                label: 'I Understand, Let\'s Start',
                size: AppButtonSize.large,
                variant: AppButtonVariant.primary,
                onPressed: () async {
                  try {
                    final db = DatabaseService.instance.db;
                    await db.insert('settings', {
                      'key': 'hasOnboarded',
                      'value': 'true',
                    }, conflictAlgorithm: ConflictAlgorithm.replace);
                  } catch (_) {}
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('hasOnboarded', true);
                  if (context.mounted) {
                    Navigator.of(context, rootNavigator: true).pop();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BulletItem extends StatelessWidget {
  final String text;

  const _BulletItem(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: PhosphorIcon(
              PhosphorIconsFill.checkCircle,
              size: 20,
              color: AppColors.primary9,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: AppTypography.body.copyWith(
                color: AppColors.neutral10,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
