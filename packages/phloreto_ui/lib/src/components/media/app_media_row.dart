import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';
import 'app_media_row_styles.dart';

/// Generic row layout used by media/person/face lists.
///
/// Owns padding, hover/focus highlighting and slot positioning only.
class AppMediaRow extends StatefulWidget {
  const AppMediaRow({
    super.key,
    required this.leading,
    required this.title,
    this.trailing,
    this.highlighted = false,
    this.onHighlightChanged,
    this.onTap,
    this.onSecondaryTapDown,
    this.highlightOnTrailingFocus = false,
  });

  final Widget leading;
  final Widget title;
  final Widget? trailing;
  final bool highlighted;
  final ValueChanged<bool>? onHighlightChanged;
  final VoidCallback? onTap;
  final GestureTapDownCallback? onSecondaryTapDown;

  /// Whether keyboard focus inside the trailing slot should also report the row as highlighted.
  ///
  /// Rows with a primary trailing action (create, menu) enable this so focus on that action keeps the row's selection visible.
  /// Menu items opt out of hover-focus, so pointer hover cannot accidentally select the row.
  final bool highlightOnTrailingFocus;

  @override
  State<AppMediaRow> createState() => _AppMediaRowState();
}

class _AppMediaRowState extends State<AppMediaRow> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'AppMediaRow');
  bool _hovered = false;
  bool _focused = false;
  bool _trailingFocused = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_handlePrimaryFocusChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_handlePrimaryFocusChanged);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final styles = AppMediaRowStyles.of(context);

    return MouseRegion(
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadii.smAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          focusNode: _focusNode,
          onTap: widget.onTap,
          onSecondaryTapDown: widget.onSecondaryTapDown,
          hoverColor: styles.hoverColor,
          // Focus anywhere inside the row must not tint the whole row.
          // Only the row's own focus paints below.
          focusColor: Colors.transparent,
          child: AnimatedContainer(
            duration: AppMotion.fast,
            padding: const EdgeInsets.all(AppMediaRowMetrics.padding),
            decoration: BoxDecoration(
              borderRadius: AppRadii.smAll,
              color: _focused ? styles.focusColor : Colors.transparent,
              border: Border.all(color: widget.highlighted ? styles.highlightedBorder : Colors.transparent),
            ),
            child: Row(
              spacing: AppMediaRowMetrics.gap,
              children: [
                widget.leading,
                Expanded(child: widget.title),
                ?widget.trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _setHovered(bool hovered) {
    if (_hovered == hovered) return;
    _hovered = hovered;
    _syncHighlight();
  }

  void _handlePrimaryFocusChanged() {
    // Focus inside a descendant (e.g. the trailing menu button) leaves the row's node in the focus chain, so hasFocus stays true.
    // Only the row's own primary focus may tint the row,
    // a trailing action can opt in to reporting the row as highlighted without painting the row.
    final focused = _focusNode.hasPrimaryFocus;
    final trailingFocused = widget.highlightOnTrailingFocus && !focused && _focusNode.hasFocus;
    if (_focused == focused && _trailingFocused == trailingFocused) return;
    setState(() {
      _focused = focused;
      _trailingFocused = trailingFocused;
    });
    _syncHighlight();
  }

  void _syncHighlight() => widget.onHighlightChanged?.call(_hovered || _focused || _trailingFocused);
}
