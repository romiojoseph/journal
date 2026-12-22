import 'package:material_ui/material_ui.dart' hide LoadingIndicator;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../providers/letter_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/action_pill_button.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../widgets/letters/letter_card.dart';

class LettersScreen extends ConsumerWidget {
  const LettersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final letterState = ref.watch(letterProvider);

    return Scaffold(
      backgroundColor: AppColors.neutral1,
      floatingActionButton: ActionPillButton(
        label: 'New Letter',
        icon: PhosphorIconsFill.feather,
        onTap: () => context.push('/letters/new'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Sticky Header
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 32, 32, 0),
            child: Container(
              padding: const EdgeInsets.only(bottom: 24),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.neutral5, width: 3),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Letters',
                        style: AppTypography.heading3.copyWith(
                          color: AppColors.neutral12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Long-form writing and reflection across multiple sessions',
                        style: AppTypography.body.copyWith(
                          color: AppColors.neutral10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Scrollable Content Grid
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(32, 24, 32, 120),
              child: letterState.isLoading
                  ? const LoadingIndicator(message: 'Loading letters...')
                  : letterState.letters.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 80),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const PhosphorIcon(
                              PhosphorIconsDuotone.mailbox,
                              size: 48,
                              color: AppColors.neutral9,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'No letters yet. Take your time and write a thought.',
                              style: AppTypography.body.copyWith(
                                color: AppColors.neutral9,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxxxl),
                            AppButton(
                              label: 'Write your first letter',
                              size: AppButtonSize.large,
                              variant: AppButtonVariant.primary,
                              onPressed: () => context.push('/letters/new'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 20,
                            mainAxisSpacing: 20,
                            mainAxisExtent: 290,
                          ),
                      itemCount: letterState.letters.length,
                      itemBuilder: (context, index) {
                        final letter = letterState.letters[index];
                        return LetterCard(
                          key: ValueKey(letter.id),
                          letter: letter,
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
