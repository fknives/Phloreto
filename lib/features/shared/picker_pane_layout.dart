import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// Shared two-pane layout for the person/face picker screens.
///
/// The left pane is pinned and scrolls internally.
/// The right pane keeps the search fixed and scrolls only [rows].
class PickerPaneLayout extends StatelessWidget {
  const PickerPaneLayout({super.key, required this.left, required this.search, required this.rows});

  final Widget left;
  final Widget search;
  final Widget rows;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    return Padding(
      padding: EdgeInsets.all(layout.pagePadding),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: layout.pickerPaneMaxWidth),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 24,
            children: [
              Flexible(flex: 3, child: SingleChildScrollView(child: left)),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    search,
                    Expanded(child: rows),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
