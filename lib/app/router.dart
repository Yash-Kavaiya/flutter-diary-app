import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../features/drawing/presentation/drawing_screen.dart';
import '../features/editor/presentation/entry_editor_screen.dart';
import '../features/my_lesson/presentation/my_lesson_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/timeline/presentation/timeline_screen.dart';

part 'router.g.dart';

class Routes {
  const Routes._();
  static const timeline = '/';
  static const newEntry = '/entry/new';
  static String editEntry(String id) => '/entry/$id';
  static const drawing = '/drawing';
  static const myLesson = '/my-lesson';
  static const settings = '/settings';
}

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  return GoRouter(
    initialLocation: Routes.timeline,
    routes: [
      GoRoute(
        path: Routes.timeline,
        builder: (context, state) => const TimelineScreen(),
      ),
      GoRoute(
        path: Routes.newEntry,
        builder: (context, state) => const EntryEditorScreen(),
      ),
      GoRoute(
        path: '/entry/:id',
        builder: (context, state) =>
            EntryEditorScreen(entryId: state.pathParameters['id']),
      ),
      GoRoute(
        path: Routes.drawing,
        builder: (context, state) => const DrawingScreen(),
      ),
      GoRoute(
        path: Routes.myLesson,
        builder: (context, state) => const MyLessonScreen(),
      ),
      GoRoute(
        path: Routes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}
