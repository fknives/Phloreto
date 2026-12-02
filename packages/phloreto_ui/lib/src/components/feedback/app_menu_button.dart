import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_styles.dart';
import 'app_menu_button_styles.dart';

/// One item in an [AppMenuButton] menu.
@immutable
class AppMenuItem {
  const AppMenuItem({required this.label, required this.icon, required this.onSelected, this.enabled = true});

  final String label;
  final IconData icon;
  final VoidCallback onSelected;
  final bool enabled;
}

/// A dots overflow button with a caller-supplied menu.
///
/// The caller owns the [controller] so it can also open the same menu from a row context menu.
/// The menu stays anchored to this button.
class AppMenuButton extends StatefulWidget {
  const AppMenuButton({super.key, required this.controller, required this.tooltip, required this.items});

  final MenuController controller;
  final String tooltip;
  final List<AppMenuItem> items;

  @override
  State<AppMenuButton> createState() => _AppMenuButtonState();
}

class _AppMenuButtonState extends State<AppMenuButton> {
  final FocusNode _buttonFocusNode = FocusNode(debugLabel: 'AppMenuButton');
  final FocusNode _firstItemFocusNode = FocusNode(debugLabel: 'AppMenuButton.firstItem');
  bool _openedFromKeyboard = false;

  @override
  void dispose() {
    _buttonFocusNode.dispose();
    _firstItemFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spec = AppMenuButtonStyles.of(context).spec;
    final firstEnabled = widget.items.indexWhere((item) => item.enabled);

    return MenuAnchor(
      controller: widget.controller,
      style: spec.menuStyle,
      alignmentOffset: spec.alignmentOffset,
      onOpen: _handleOpen,
      onClose: _handleClose,
      menuChildren: [
        for (var index = 0; index < widget.items.length; index++)
          _item(widget.items[index], spec: spec, focusNode: index == firstEnabled ? _firstItemFocusNode : null),
      ],
      child: AppIconButton(
        focusNode: _buttonFocusNode,
        icon: AppIcons.moreHoriz,
        tooltip: widget.tooltip,
        variant: AppButtonVariant.ghost,
        onPressed: _toggle,
      ),
    );
  }

  Widget _item(AppMenuItem item, {required AppMenuButtonSpec spec, FocusNode? focusNode}) {
    return MenuItemButton(
      focusNode: focusNode,
      requestFocusOnHover: false,
      onPressed: item.enabled ? item.onSelected : null,
      style: spec.itemStyle,
      leadingIcon: Icon(item.icon, size: spec.iconSize, color: spec.iconColor),
      child: Text(item.label, style: spec.labelStyle),
    );
  }

  void _toggle() => widget.controller.isOpen ? widget.controller.close() : widget.controller.open();

  void _handleOpen() {
    // Pointer activation does not focus the button.
    // Keyboard activation (Enter or Space) leaves primary focus on it.
    // Without moving it, MenuAnchor keeps focus on the anchor and Tab never reaches the menu.
    _openedFromKeyboard = _buttonFocusNode.hasPrimaryFocus;
    if (!_openedFromKeyboard || !widget.items.any((item) => item.enabled)) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.controller.isOpen) return;
      _firstItemFocusNode.requestFocus();
    });
  }

  void _handleClose() {
    if (!_openedFromKeyboard) return;
    _openedFromKeyboard = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _buttonFocusNode.requestFocus();
    });
  }
}
