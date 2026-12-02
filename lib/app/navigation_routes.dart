import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phloreto/domain/domain.dart';

/// Named navigation actions for the app's routes.
///
/// Each method owns one route string and the stack operation it needs,
/// so screens never build locations or choose between push, go and replace.
///
/// The `Graph:` doc lines above each action are consumed by `tool/navigation_graph.dart`.
/// Keep them in sync with the method body.
abstract final class NavigationRoutes {
  static GoRouter? _router(BuildContext context) => GoRouter.maybeOf(context);

  /// Switches the shell to Sync.
  ///
  /// Graph: /photos -> /sync (go)
  /// Graph: /people -> /sync (go)
  static void toSync(BuildContext context) => _router(context)?.go('/sync');

  /// Opens a library photo in the viewer.
  ///
  /// Graph: /photos -> /photos/:imageId (push)
  static void fromPhotosToPhoto(BuildContext context, String relativePath) =>
      _router(context)?.push('/photos/${Uri.encodeComponent(relativePath)}');

  /// Opens a person from a library photo.
  ///
  /// Graph: /photos/:imageId -> /people/:personId (push)
  static void fromPhotoToPerson(BuildContext context, int personId) => _router(context)?.push('/people/$personId');

  /// Opens a person from the people list.
  ///
  /// Graph: /people -> /people/:personId (push)
  static void fromPeopleToPerson(BuildContext context, int personId) => _router(context)?.push('/people/$personId');

  /// Opens one of a person's photos.
  ///
  /// Graph: /people/:personId -> /people/:personId/images/:imageId (push)
  static void fromPersonToPhotoOfPerson(
    BuildContext context,
    int personId,
    String relativePath, {
    ImageOrder order = ImageOrder.name,
  }) {
    final path = '/people/$personId/images/${Uri.encodeComponent(relativePath)}';
    _router(context)?.push(order == ImageOrder.name ? path : '$path?order=${order.name}');
  }

  /// Opens the merge screen for a person.
  ///
  /// Graph: /people/:personId -> /people/:personId/merge (push)
  static void fromPersonToMerge(BuildContext context, int personId) =>
      _router(context)?.push('/people/$personId/merge');

  /// Opens a person from their photo, or closes the viewer for the same person.
  ///
  /// Graph: /people/:personId/images/:imageId -> /people/:personId (go)
  /// Graph: /people/:personId/images/:imageId -> (previous) (pop)
  static void fromPhotoOfPersonToPerson(BuildContext context, {required int currentPersonId, required int personId}) {
    final router = _router(context);
    if (router == null) return;
    if (currentPersonId == personId) {
      if (router.canPop()) router.pop();
      return;
    }
    router.go('/people/$personId');
  }

  /// Opens the reassign screen for a face.
  ///
  /// Graph: /photos/:imageId -> /photos/:imageId/faces/:faceId/reassign (push)
  static void fromPhotoToReassign(BuildContext context, String relativePath, int faceId) =>
      _router(context)?.push('/photos/${Uri.encodeComponent(relativePath)}/faces/$faceId/reassign');

  /// Replaces the current viewer photo with a neighbour.
  ///
  /// Graph: /photos/:imageId -> /photos/:imageId (replace)
  /// Graph: /people/:personId/images/:imageId -> /people/:personId/images/:imageId (replace)
  static void replacePhoto(
    BuildContext context, {
    required ViewerScope scope,
    required String relativePath,
  }) {
    final (String location, ImageOrder? order) = switch (scope) {
      LibraryScope() => ('/photos/${Uri.encodeComponent(relativePath)}', null),
      PersonScope(:final personId, :final order) => (
        '/people/$personId/images/${Uri.encodeComponent(relativePath)}',
        order,
      ),
    };
    final query = [if (order != null && order != ImageOrder.name) 'order=${order.name}'];
    _router(context)?.replace(query.isEmpty ? location : '$location?${query.join('&')}');
  }

  /// Replaces the reassign screen with the new-person form.
  ///
  /// Graph: /photos/:imageId/faces/:faceId/reassign -> /photos/:imageId/faces/:faceId/new-person (pushReplacement)
  static void fromReassignToNewPerson(BuildContext context, String relativePath, int faceId) =>
      _router(context)?.pushReplacement('/photos/${Uri.encodeComponent(relativePath)}/faces/$faceId/new-person');

  /// Replaces the new-person form with the created person.
  ///
  /// Graph: /photos/:imageId/faces/:faceId/new-person -> /people/:personId (pushReplacement)
  static void fromNewPersonToPerson(BuildContext context, int personId) {
    final router = _router(context);
    if (router != null) {
      router.pushReplacement('/people/$personId');
      return;
    }
    Navigator.maybePop(context);
  }

  /// Closes the viewer, falling back to Photos or the person page.
  ///
  /// Graph: /photos/:imageId -> /photos (go)
  /// Graph: /photos/:imageId -> (previous) (pop)
  /// Graph: /people/:personId/images/:imageId -> /people/:personId (go)
  /// Graph: /people/:personId/images/:imageId -> (previous) (pop)
  static void backFromPhoto(BuildContext context, ViewerScope scope) {
    final router = _router(context);
    if (router == null) return;
    if (context.canPop()) {
      router.pop();
      return;
    }
    router.go(switch (scope) {
      LibraryScope() => '/photos',
      PersonScope(:final personId) => '/people/$personId',
    });
  }

  /// Closes the person page, falling back to the people list.
  ///
  /// Graph: /people/:personId -> /people (go)
  /// Graph: /people/:personId -> (previous) (pop)
  static void backFromPerson(BuildContext context) {
    final router = _router(context);
    if (router == null) return;
    if (context.canPop()) {
      router.pop();
    } else {
      router.go('/people');
    }
  }

  /// Closes the merge screen, falling back to the person page.
  ///
  /// Graph: /people/:personId/merge -> /people/:personId (go)
  /// Graph: /people/:personId/merge -> (previous) (pop)
  static void backFromMerge(BuildContext context, int personId) {
    final router = _router(context);
    if (router != null) {
      if (context.canPop()) {
        router.pop();
      } else {
        router.go('/people/$personId');
      }
      return;
    }
    Navigator.maybePop(context);
  }

  /// Closes the reassign screen, falling back to the photo.
  ///
  /// Graph: /photos/:imageId/faces/:faceId/reassign -> /photos/:imageId (go)
  /// Graph: /photos/:imageId/faces/:faceId/reassign -> (previous) (pop)
  static void backFromReassign(BuildContext context, String relativePath) => _backToPhoto(context, relativePath);

  /// Closes the new-person form, falling back to the photo.
  ///
  /// Graph: /photos/:imageId/faces/:faceId/new-person -> /photos/:imageId (go)
  /// Graph: /photos/:imageId/faces/:faceId/new-person -> (previous) (pop)
  static void backFromNewPerson(BuildContext context, String relativePath) => _backToPhoto(context, relativePath);

  /// Shows the route fallback.
  ///
  /// Graph: none
  static void retry(BuildContext context, String fallbackLocation) => _router(context)?.go(fallbackLocation);

  static void _backToPhoto(BuildContext context, String relativePath) {
    final router = _router(context);
    if (router != null) {
      if (context.canPop()) {
        router.pop();
      } else {
        router.go('/photos/${Uri.encodeComponent(relativePath)}');
      }
      return;
    }
    Navigator.maybePop(context);
  }
}
