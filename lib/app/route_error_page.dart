import 'package:flutter/material.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/app/navigation_routes.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// The page shown when a route cannot be matched.
class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({super.key, this.error, this.fallbackLocation = '/photos'});

  final Object? error;
  final String fallbackLocation;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: AppErrorState(
        title: context.l.screenNotFoundTitle,
        message: error?.toString() ?? context.l.routeMissingMessage,
        onRetry: () => NavigationRoutes.retry(context, fallbackLocation),
        retryLabel: context.l.goToPhotos,
      ),
    );
  }
}
