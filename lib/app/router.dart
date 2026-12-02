import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../domain/domain.dart';
import '../features/faces/new_person_page.dart';
import '../features/faces/reassign_page.dart';
import '../features/library/library_cubit.dart';
import '../features/merge/merge_page.dart';
import '../features/people/people_page.dart';
import '../features/person/person_page.dart';
import '../features/photos/photos_page.dart';
import '../features/picker/picker_page.dart';
import '../features/shell/app_shell.dart';
import '../features/shell/cross_fade_branch_container.dart';
import '../features/sync/sync_page.dart';
import '../features/viewer/viewer_page.dart';
import 'route_error_page.dart';

GoRouter buildRouter({required LibraryCubit library}) {
  return GoRouter(
    initialLocation: '/picker',
    refreshListenable: GoRouterRefreshStream(library.stream),
    redirect: _libraryRedirect(library),
    errorBuilder: (context, state) => RouteErrorPage(error: state.error),
    routes: [
      GoRoute(path: '/picker', pageBuilder: (context, state) => _page(state, const PickerPage())),
      StatefulShellRoute(
        pageBuilder: (context, state, navigationShell) => _page(state, AppShell(navigationShell: navigationShell)),
        navigatorContainerBuilder: (context, navigationShell, children) =>
            CrossFadeBranchContainer(currentIndex: navigationShell.currentIndex, children: children),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/photos', pageBuilder: (context, state) => _page(state, const PhotosPage()))],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/people', pageBuilder: (context, state) => _page(state, const PeoplePage()))],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/sync', pageBuilder: (context, state) => _page(state, const SyncPage()))],
          ),
        ],
      ),
      GoRoute(
        path: '/photos/:imageId',
        pageBuilder: (context, state) {
          final relativePath = state.pathParameters['imageId']!;
          return _viewerPage(
            pageKey: const ValueKey('library-viewer'),
            child: ViewerPage(
              key: ValueKey('library:$relativePath'),
              relativePath: relativePath,
            ),
          );
        },
      ),
      GoRoute(
        path: '/people/:personId/images/:imageId',
        pageBuilder: (context, state) {
          final personId = int.parse(state.pathParameters['personId']!);
          final relativePath = state.pathParameters['imageId']!;
          final order = imageOrderFromName(state.uri.queryParameters['order']);
          return _viewerPage(
            pageKey: ValueKey('person-viewer:$personId'),
            child: ViewerPage(
              key: ValueKey('person:$personId:$relativePath:${order.name}'),
              relativePath: relativePath,
              scope: PersonScope(personId, order: order),
            ),
          );
        },
      ),
      GoRoute(
        path: '/people/:personId',
        pageBuilder: (context, state) {
          final personId = int.parse(state.pathParameters['personId']!);
          return _page(state, PersonPage(key: ValueKey('person:$personId'), personId: personId));
        },
      ),
      GoRoute(
        path: '/people/:personId/merge',
        pageBuilder: (context, state) {
          final personId = int.parse(state.pathParameters['personId']!);
          return _page(state, MergePage(key: ValueKey('merge:$personId'), personId: personId));
        },
      ),
      GoRoute(
        path: '/photos/:imageId/faces/:faceId/reassign',
        pageBuilder: (context, state) {
          final relativePath = state.pathParameters['imageId']!;
          final faceId = int.parse(state.pathParameters['faceId']!);
          return _page(
            state,
            ReassignPage(key: ValueKey('reassign:$relativePath:$faceId'), relativePath: relativePath, faceId: faceId),
          );
        },
      ),
      GoRoute(
        path: '/photos/:imageId/faces/:faceId/new-person',
        pageBuilder: (context, state) {
          final relativePath = state.pathParameters['imageId']!;
          final faceId = int.parse(state.pathParameters['faceId']!);
          return _page(
            state,
            NewPersonPage(
              key: ValueKey('new-person:$relativePath:$faceId'),
              relativePath: relativePath,
              faceId: faceId,
            ),
          );
        },
      ),
    ],
  );
}

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

Page<void> _page(GoRouterState state, Widget child) {
  return MaterialPage<void>(key: state.pageKey, child: child);
}

/// The viewer keeps one page per scope so
/// image navigation can cross-fade its content without rebuilding the route transition.
Page<void> _viewerPage({required LocalKey pageKey, required Widget child}) {
  return MaterialPage<void>(
    key: pageKey,
    child: AnimatedSwitcher(
      duration: AppMotion.base,
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.exit,
      layoutBuilder: (currentChild, previousChildren) =>
          Stack(fit: StackFit.expand, children: [...previousChildren, ?currentChild]),
      child: child,
    ),
  );
}

GoRouterRedirect _libraryRedirect(LibraryCubit library) {
  return (_, state) {
    final open = library.state.isOpen;
    final location = state.matchedLocation;
    if (!open && location != '/picker') return '/picker';
    if (open && location == '/picker') return '/photos';
    return null;
  };
}

ImageOrder imageOrderFromName(String? name) {
  for (final order in ImageOrder.values) {
    if (order.name == name) return order;
  }
  return ImageOrder.name;
}
