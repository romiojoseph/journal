import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide LoadingIndicator;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/vault_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common/loading_indicator.dart';
import '../widgets/common/onboarding_dialog.dart';
import '../widgets/navigation/side_nav.dart';
import 'vault/lock_screen.dart';

class FocusModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void reset() => state = false;
}

final focusModeProvider = NotifierProvider<FocusModeNotifier, bool>(
  FocusModeNotifier.new,
);

class MainShell extends ConsumerStatefulWidget {
  final Widget child;
  final String location;

  const MainShell({
    super.key,
    required this.child,
    required this.location,
  });

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  bool _checkedOnboarding = false;

  void _checkOnboarding() {
    if (_checkedOnboarding) return;
    _checkedOnboarding = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        OnboardingDialog.checkAndShow(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vaultState = ref.watch(vaultProvider);
    final isFocusMode = ref.watch(focusModeProvider);

    if (vaultState.isLoading) {
      return const LoadingIndicator(fullPage: true, message: 'Opening journal...');
    }

    if (vaultState.isPinEnabled && !vaultState.isUnlocked) {
      return const LockScreen();
    }

    if (!_checkedOnboarding) {
      _checkOnboarding();
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () {
          if (!widget.location.startsWith('/new') && !widget.location.contains('/edit')) {
            context.push('/new');
          }
        },
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true): () {
          if (!widget.location.startsWith('/new') && !widget.location.contains('/edit')) {
            context.push('/new');
          }
        },
        const SingleActivator(LogicalKeyboardKey.keyL, control: true): () {
          if (!widget.location.startsWith('/letters/new')) {
            context.push('/letters/new');
          }
        },
        const SingleActivator(LogicalKeyboardKey.keyL, meta: true): () {
          if (!widget.location.startsWith('/letters/new')) {
            context.push('/letters/new');
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: AppColors.neutral1,
          body: Row(
            children: [
              if (!isFocusMode) SideNav(currentPath: widget.location),
              Expanded(
                child: Container(
                  color: AppColors.neutral1,
                  child: widget.child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
