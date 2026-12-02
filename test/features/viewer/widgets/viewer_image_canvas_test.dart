import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/features/viewer/widgets/viewer_image_canvas.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

void main() {
  testWidgets('known dimensions render the overlay builder', (tester) async {
    var overlays = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 400,
            child: ViewerImageCanvas(
              imageSize: const Size(200, 100),
              imageBuilder: (context, fit, cacheWidth) => const ColoredBox(color: Colors.black),
              overlayBuilder: (context, geometry) {
                overlays++;
                return Text('scale ${geometry.scale}');
              },
            ),
          ),
        ),
      ),
    );

    expect(overlays, 1);
    expect(find.textContaining('scale '), findsOneWidget);
  });

  testWidgets('unknown dimensions skip the overlay builder', (tester) async {
    var overlays = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 400,
            child: ViewerImageCanvas(
              imageSize: null,
              imageBuilder: (context, fit, cacheWidth) => const ColoredBox(color: Colors.black),
              overlayBuilder: (context, geometry) {
                overlays++;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );

    expect(overlays, 0);
  });
}
