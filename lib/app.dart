import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:window_manager/window_manager.dart';
import 'config/app_config.dart';
import 'screens/calendar/calendar_screen.dart';
import 'screens/config/about_screen.dart';
import 'screens/config/config_shell.dart';
import 'screens/config/import_screen.dart';
import 'screens/config/security_screen.dart';
import 'screens/config/tags_screen.dart';
import 'screens/diary/diary_screen.dart';
import 'screens/insights/insights_screen.dart';
import 'screens/journal/journal_detail_screen.dart';
import 'screens/journal/journal_form_screen.dart';
import 'screens/letters/letter_editor_screen.dart';
import 'screens/letters/letters_screen.dart';
import 'screens/main_shell.dart';
import 'screens/vault/lock_screen.dart';
import 'theme/app_theme.dart';
import 'utils/platform_utils.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/diary',
    routes: [
      ShellRoute(
        builder: (context, state, child) {
          return MainShell(location: state.uri.path, child: child);
        },
        routes: [
          GoRoute(path: '/', redirect: (_, _) => '/diary'),
          GoRoute(
            path: '/calendar',
            builder: (context, state) => const CalendarScreen(),
          ),
          GoRoute(
            path: '/insights',
            builder: (context, state) => const InsightsScreen(),
          ),
          GoRoute(
            path: '/diary',
            builder: (context, state) => const DiaryScreen(),
          ),
          GoRoute(
            path: '/new',
            builder: (context, state) {
              final quoteId = state.uri.queryParameters['quoteId'];
              final quoteFollowUpId =
                  state.uri.queryParameters['quoteFollowUpId'];
              return JournalFormScreen(
                quoteId: quoteId,
                quoteFollowUpId: quoteFollowUpId,
              );
            },
          ),
          GoRoute(
            path: '/journal/:id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return JournalDetailScreen(journalId: id);
            },
          ),
          GoRoute(
            path: '/journal/:id/edit',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return JournalFormScreen(editJournalId: id);
            },
          ),
          GoRoute(
            path: '/insights',
            builder: (context, state) => const InsightsScreen(),
          ),
          GoRoute(
            path: '/letters',
            builder: (context, state) => const LettersScreen(),
          ),
          GoRoute(
            path: '/letters/new',
            builder: (context, state) =>
                const LetterEditorScreen(letterId: 'new'),
          ),
          GoRoute(
            path: '/letters/:id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return LetterEditorScreen(letterId: id);
            },
          ),
          GoRoute(
            path: '/security',
            builder: (context, state) => const SecurityScreen(),
          ),
          GoRoute(
            path: '/about',
            builder: (context, state) => const AboutScreen(),
          ),
          ShellRoute(
            builder: (context, state, child) {
              return ConfigShell(location: state.uri.path, child: child);
            },
            routes: [
              GoRoute(path: '/config', redirect: (_, _) => '/config/tags'),
              GoRoute(
                path: '/config/tags',
                builder: (context, state) => const TagsScreen(),
              ),
              GoRoute(
                path: '/config/import',
                builder: (context, state) => const ImportScreen(),
              ),
              GoRoute(
                path: '/config/security',
                redirect: (_, _) => '/security',
              ),
              GoRoute(path: '/config/about', redirect: (_, _) => '/about'),
            ],
          ),
        ],
      ),
      GoRoute(path: '/lock', builder: (context, state) => const LockScreen()),
    ],
  );
});

class JournalApp extends ConsumerStatefulWidget {
  const JournalApp({super.key});

  @override
  ConsumerState<JournalApp> createState() => _JournalAppState();
}

class _JournalAppState extends ConsumerState<JournalApp> {
  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: router,
      builder: (context, child) {
        if (AppPlatform.isDesktop) {
          return VirtualWindowFrame(child: child ?? const SizedBox.shrink());
        }
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
