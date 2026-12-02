import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// Label for one image ordering option.
String imageOrderLabel(En l, ImageOrder order) {
  return switch (order) {
    ImageOrder.newest => l.newestSort,
    ImageOrder.oldest => l.oldestSort,
    ImageOrder.name => l.nameSort,
  };
}

/// Sort button and menu for image sequences.
class ImageOrderMenu extends StatefulWidget {
  const ImageOrderMenu({
    super.key,
    required this.order,
    required this.onChanged,
    this.size = AppButtonSize.md,
    this.variant = AppButtonVariant.ghost,
    this.iconOnly = false,
  });

  final ImageOrder order;
  final ValueChanged<ImageOrder> onChanged;
  final AppButtonSize size;
  final AppButtonVariant variant;
  final bool iconOnly;

  @override
  State<ImageOrderMenu> createState() => _ImageOrderMenuState();
}

class _ImageOrderMenuState extends State<ImageOrderMenu> {
  final MenuController _controller = MenuController();
  final FocusNode _buttonFocusNode = FocusNode(debugLabel: 'ImageOrderMenu');
  final FocusNode _firstItemFocusNode = FocusNode(debugLabel: 'ImageOrderMenu.firstItem');
  bool _openedFromKeyboard = false;

  @override
  void dispose() {
    _buttonFocusNode.dispose();
    _firstItemFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orders = ImageOrder.values;

    return MenuAnchor(
      controller: _controller,
      onOpen: _handleOpen,
      onClose: _handleClose,
      menuChildren: [
        for (var index = 0; index < orders.length; index++)
          MenuItemButton(
            focusNode: index == 0 ? _firstItemFocusNode : null,
            requestFocusOnHover: false,
            onPressed: () => widget.onChanged(orders[index]),
            leadingIcon: orders[index] == widget.order
                ? const Icon(Symbols.check_rounded, size: AppPhotosMetrics.sortMenuIconSize)
                : const SizedBox(width: AppPhotosMetrics.sortMenuIconSize),
            child: Text(imageOrderLabel(context.l, orders[index])),
          ),
      ],
      builder: (context, controller, child) {
        void toggle() {
          if (controller.isOpen) {
            controller.close();
          } else {
            controller.open();
          }
        }

        if (widget.iconOnly) {
          return AppIconButton(
            icon: Symbols.sort_rounded,
            tooltip: context.l.sortBy(imageOrderLabel(context.l, widget.order)),
            variant: widget.variant,
            focusNode: _buttonFocusNode,
            onPressed: toggle,
          );
        }
        return AppButton(
          label: context.l.sortBy(imageOrderLabel(context.l, widget.order)),
          variant: widget.variant,
          size: widget.size,
          icon: Symbols.sort_rounded,
          focusNode: _buttonFocusNode,
          onPressed: toggle,
        );
      },
    );
  }

  void _handleOpen() {
    // Keyboard activation leaves focus on the anchor.
    // Move it into the menu so Tab and arrow keys can reach the items, matching AppMenuButton.
    _openedFromKeyboard = _buttonFocusNode.hasPrimaryFocus;
    if (!_openedFromKeyboard) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.isOpen) return;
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
