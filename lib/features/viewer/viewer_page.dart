import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/app/navigation_routes.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/platform/reveal_path.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'viewer_bloc.dart';
import 'widgets/viewer_image_section.dart';
import 'widgets/viewer_interactions.dart';
import 'widgets/viewer_sidebar.dart';
import 'widgets/viewer_stage.dart';

class ViewerPage extends StatelessWidget {
  const ViewerPage({super.key, required this.relativePath, this.scope = const LibraryScope()});

  final String relativePath;
  final ViewerScope scope;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ViewerBloc>(
      create: (context) => ViewerBloc(
        relativePath: relativePath,
        scope: scope,
        details: context.read(),
        images: context.read(),
        people: context.read(),
        preferences: context.read(),
      )..add(const ViewerStarted()),
      child: _ViewerView(scope: scope),
    );
  }
}

class _ViewerView extends StatefulWidget {
  const _ViewerView({required this.scope});

  final ViewerScope scope;

  @override
  State<_ViewerView> createState() => _ViewerViewState();
}

class _ViewerViewState extends State<_ViewerView> {
  final GlobalKey _stageKey = GlobalKey();
  final TransformationController _zoom = TransformationController();
  final ValueNotifier<bool> _zoomed = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_onZoomChanged);
  }

  @override
  void dispose() {
    _zoom.removeListener(_onZoomChanged);
    _zoom.dispose();
    _zoomed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ViewerBloc, ViewerState>(
      listenWhen: (previous, current) =>
          current.actionFailure != null && current.actionFailure != previous.actionFailure,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.actionFailure!.message(context.l))));
        context.read<ViewerBloc>().add(const ViewerActionErrorShown());
      },
      child: _BlocViewerInteractions(
        onClose: () => _back(context),
        toggleDetails: () => _toggleDetails(context),
        selectImage: _selectImage,
        child: Scaffold(
          backgroundColor: context.colors.background,
          body: Column(
            children: [
              ImageTitleBar(
                onBack: () => _back(context),
                actions: [
                  BlocSelector<ViewerBloc, ViewerState, String?>(
                    selector: (state) => state.previousPath,
                    builder: (context, previous) => AppIconButton(
                      icon: Symbols.chevron_left_rounded,
                      tooltip: context.l.previousImageTooltip,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onPressed: previous == null ? null : () => _selectImage(context, previous),
                    ),
                  ),
                  BlocSelector<ViewerBloc, ViewerState, String?>(
                    selector: (state) => state.nextPath,
                    builder: (context, next) => AppIconButton(
                      icon: Symbols.chevron_right_rounded,
                      tooltip: context.l.nextImageTooltip,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onPressed: next == null ? null : () => _selectImage(context, next),
                    ),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: _zoomed,
                    builder: (context, zoomed, _) => AppIconButton(
                      icon: zoomed ? Symbols.zoom_out_rounded : Symbols.zoom_in_rounded,
                      tooltip: zoomed ? context.l.zoomOutTooltip : context.l.zoomInTooltip,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onPressed: zoomed ? _resetZoom : () => _zoomBy(AppViewerMetrics.zoomStep),
                    ),
                  ),
                  BlocSelector<ViewerBloc, ViewerState, bool>(
                    selector: (state) => state.detailsOpen,
                    builder: (context, open) => AppIconButton(
                      icon: Symbols.info_rounded,
                      tooltip: open ? context.l.hideDetailsTooltip : context.l.showDetailsTooltip,
                      variant: open ? AppButtonVariant.secondary : AppButtonVariant.ghost,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onPressed: () => _toggleDetails(context),
                    ),
                  ),
                ],
              ),
              Expanded(child: BlocBuilder<ViewerBloc, ViewerState>(builder: _body)),
            ],
          ),
        ),
      ),
    );
  }

  void _onZoomChanged() {
    _zoomed.value = _zoom.value.getMaxScaleOnAxis() > 1.001;
  }

  void _toggleDetails(BuildContext context) {
    context.read<ViewerBloc>().add(ViewerToggleDetails());
  }

  void _highlightFace(int faceId, bool highlighted) {
    context.read<ViewerBloc>().add(highlighted ? ViewerFaceHighlighted(faceId) : ViewerFaceUnhighlighted(faceId));
  }

  Widget _body(BuildContext context, ViewerState state) {
    if (state.loading && state.image == null) {
      return Center(child: PetalSpinner(size: 32, semanticLabel: context.l.loading));
    }

    final failure = state.failure;
    final image = state.image;
    if (image == null) {
      return Center(
        child: AppErrorState(
          title: context.l.couldNotOpenImageTitle,
          message: failure?.message(context.l) ?? context.l.imageNoLongerInLibrary,
          onRetry: () => context.read<ViewerBloc>().add(const ViewerRetryRequested()),
          retryLabel: context.l.tryAgain,
        ),
      );
    }

    final resolver = context.read<ImageResolver>();
    return BlocSelector<ViewerBloc, ViewerState, bool>(
      selector: (state) => state.detailsOpen,
      builder: (context, open) => ViewerStage(
        image: ViewerImageSection(
          key: _stageKey,
          image: image,
          faces: state.faces,
          highlightedFaceId: state.highlightedFaceId,
          onFaceHighlightChanged: _highlightFace,
          onFaceTap: (faceId) => _openFace(context, state.faces, faceId),
          onDoubleTap: _toggleZoom,
          resolver: resolver,
          zoom: _zoom,
        ),
        sideView: (context) => ViewerSidebar(
          image: image,
          faces: state.faces,
          facesLoading: state.facesLoading,
          facesFailure: state.facesFailure,
          highlightedFaceId: state.highlightedFaceId,
          onFaceHighlightChanged: _highlightFace,
          resolver: resolver,
          onSetAvatar: (faceId) => context.read<ViewerBloc>().add(ViewerSetAvatarRequested(faceId)),
          onReassign: (faceId) => _reassign(context, state.relativePath, faceId),
          onSeePerson: (personId) => _seePerson(context, personId),
          onReveal: (path) => _reveal(context, path),
        ),
        sideViewVisible: open,
        onCloseSideView: () => _toggleDetails(context),
      ),
    );
  }

  void _toggleZoom(Offset focal) {
    final current = _zoom.value.getMaxScaleOnAxis();
    if (current > AppViewerMetrics.minZoom + 0.001) {
      _resetZoom();
      return;
    }
    _zoomAt(AppViewerMetrics.zoomStep, focal);
  }

  void _resetZoom() {
    _zoom.value = Matrix4.identity();
  }

  void _zoomBy(double factor) {
    final stage = _stageKey.currentContext?.findRenderObject() as RenderBox?;
    final center = stage == null ? Offset.zero : stage.size.center(Offset.zero);
    _zoomAt(factor, center);
  }

  void _zoomAt(double factor, Offset focal) {
    final current = _zoom.value.getMaxScaleOnAxis();
    if (!current.isFinite || current <= 0) return;

    final target = (current * factor).clamp(AppViewerMetrics.minZoom, AppViewerMetrics.maxZoom);
    if ((target - current).abs() < 0.001) return;

    if (target <= AppViewerMetrics.minZoom) {
      _zoom.value = Matrix4.identity();
      return;
    }

    final scale = target / current;
    _zoom.value = Matrix4.identity()
      ..translateByDouble(focal.dx, focal.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-focal.dx, -focal.dy, 0, 1)
      ..multiply(_zoom.value);
  }

  void _back(BuildContext context) => NavigationRoutes.backFromPhoto(context, widget.scope);

  void _selectImage(BuildContext context, String path) {
    NavigationRoutes.replacePhoto(context, scope: widget.scope, relativePath: path);
  }

  void _reassign(BuildContext context, String path, int faceId) =>
      NavigationRoutes.fromPhotoToReassign(context, path, faceId);

  void _seePerson(BuildContext context, int personId) {
    final scope = widget.scope;
    if (scope is PersonScope) {
      NavigationRoutes.fromPhotoOfPersonToPerson(context, currentPersonId: scope.personId, personId: personId);
      return;
    }
    NavigationRoutes.fromPhotoToPerson(context, personId);
  }

  void _openFace(BuildContext context, List<FaceDetails> faces, int faceId) {
    for (final face in faces) {
      if (face.id != faceId) continue;
      final person = face.person;
      if (person != null) {
        _seePerson(context, person.id);
      } else {
        _reassign(context, face.imageRelativePath, face.id);
      }
      return;
    }
  }

  Future<void> _reveal(BuildContext context, String relativePath) async {
    final folder = context.read<LibraryRepository>().snapshot?.folderPath;
    if (folder == null) return;
    final separator = folder.endsWith('/') || folder.endsWith(r'\') ? '' : '/';
    await context.read<RevealPathAction>()('$folder$separator$relativePath');
  }
}

class _BlocViewerInteractions extends StatelessWidget {
  const _BlocViewerInteractions({
    required this.onClose,
    required this.toggleDetails,
    required this.child,
    required this.selectImage,
  });

  final Widget child;
  final VoidCallback onClose;
  final VoidCallback toggleDetails;
  final void Function(BuildContext context, String path) selectImage;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<ViewerBloc, ViewerState, ({String? previousPath, String? nextPath})>(
        selector: (state) => (previousPath: state.previousPath, nextPath: state.nextPath),
        builder: (context, paths) {
          return ViewerInteractions(
            onPrevious: () {
              if (paths.previousPath != null) selectImage(context, paths.previousPath!);
            },
            onNext: () {
              if (paths.nextPath != null) selectImage(context, paths.nextPath!);
            },
            onClose: onClose,
            onToggleDetails: toggleDetails,
            child: child,
          );
        },
      );
}

class ImageTitleBar extends StatelessWidget {
  const ImageTitleBar({super.key, required this.onBack, required this.actions});

  final VoidCallback onBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => BlocSelector<ViewerBloc, ViewerState, String>(
    selector: (state) => state.image?.name ?? _fileName(state.relativePath),
    builder: (context, title) =>
        AppTitleBar(title: title, onBack: onBack, backTooltip: context.l.back, actions: actions),
  );

  static String _fileName(String relativePath) {
    final separator = relativePath.lastIndexOf('/');
    return separator < 0 ? relativePath : relativePath.substring(separator + 1);
  }
}
