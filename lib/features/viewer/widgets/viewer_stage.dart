import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// The viewer's two-section layout.
///
/// The image always occupies the available stage.
/// The side view is a builder so it is not constructed while hidden,
/// in compact mode it becomes a right-side overlay above a scrim.
class ViewerStage extends StatelessWidget {
  const ViewerStage({
    super.key,
    required this.image,
    required this.sideView,
    required this.sideViewVisible,
    required this.onCloseSideView,
  });

  final Widget image;
  final WidgetBuilder sideView;
  final bool sideViewVisible;
  final VoidCallback onCloseSideView;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < AppViewerMetrics.overlayBreakpoint;
    if (!compact) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: image),
          AnimatedReveal(
            show: sideViewVisible,
            axis: Axis.horizontal,
            child: SizedBox(
              width: AppSizes.viewerSidebar,
              height: double.infinity,
              child: Builder(builder: sideView),
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        Positioned.fill(child: image),
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !sideViewVisible,
            child: AnimatedOpacity(
              opacity: sideViewVisible ? 1.0 : 0.0,
              duration: AppMotion.base,
              curve: AppMotion.standard,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onCloseSideView,
                child: ColoredBox(color: context.colors.scrim),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          child: AnimatedSlideReveal(
            show: sideViewVisible,
            duration: AppMotion.base,
            curve: AppMotion.enter,
            reverseCurve: AppMotion.exit,
            child: SizedBox(
              width: AppSizes.viewerOverlay,
              child: Material(
                color: context.colors.surface,
                elevation: 8,
                child: SafeArea(child: Builder(builder: sideView)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
