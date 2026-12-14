import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../features/drawing/presentation/drawing_screen.dart';
import '../features/editor/presentation/entry_editor_screen.dart';
import '../features/my_lesson/presentation/my_lesson_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/timeline/presentation/timeline_screen.dart';
import '../shared/widgets/app_shell.dart';
import 'design/tokens.dart';

part 'router.g.dart';

class Routes {
  const Routes._();
  static const timeline = '/';
  static const newEntry = '/entry/new';
  static String editEntry(String id) => '/entry/$id';
  static const drawing = '/drawing';
  static const myLesson = '/my-lesson';
  static const settings = '/settings';

  /// A new entry, optionally titled with a prompt or starting straight in a
  /// mode ('draw', 'speak' or 'photo').
  static String newEntryWith({String? prompt, String? start}) => Uri(
    path: newEntry,
    queryParameters: {'prompt': ?prompt, 'start': ?start},
  ).toString();
}

/// Editor-style screens rise into place with Material's emphasized curve.
CustomTransitionPage<T> _risePage<T>(GoRouterState state, Widget child) =>
    CustomTransitionPage<T>(
      key: state.pageKey,
      child: child,
      transitionDuration: Motion.long,
      reverseTransitionDuration: Motion.medium,
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Motion.emphasized,
          reverseCurve: Easing.emphasizedAccelerate,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  return GoRouter(
    initialLocation: Routes.timeline,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.timeline,
                builder: (context, state) => const TimelineScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.myLesson,
                builder: (context, state) => const MyLessonScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Routes.newEntry,
        pageBuilder: (context, state) => _risePage(
          state,
          EntryEditorScreen(
            prompt: state.uri.queryParameters['prompt'],
            startMode: state.uri.queryParameters['start'],
          ),
        ),
      ),
      GoRoute(
        path: '/entry/:id',
        pageBuilder: (context, state) => _risePage(
          state,
          EntryEditorScreen(entryId: state.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: Routes.drawing,
        pageBuilder: (context, state) =>
            _risePage(state, const DrawingScreen()),
      ),
    ],
  );
}
