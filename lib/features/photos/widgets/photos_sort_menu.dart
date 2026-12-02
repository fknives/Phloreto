import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../photos_bloc.dart';

class PhotosSortMenu extends StatefulWidget {
  const PhotosSortMenu({super.key, required this.sort, required this.onChanged});

  final PhotosSort sort;
  final ValueChanged<PhotosSort> onChanged;

  @override
  State<PhotosSortMenu> createState() => _PhotosSortMenuState();
}

class _PhotosSortMenuState extends State<PhotosSortMenu> {
  final MenuController _controller = MenuController();
  final FocusNode _buttonFocusNode = FocusNode(debugLabel: 'PhotosSortMenu');
  final FocusNode _firstItemFocusNode = FocusNode(debugLabel: 'PhotosSortMenu.firstItem');
  bool _openedFromKeyboard = false;

  @override
  void dispose() {
    _buttonFocusNode.dispose();
    _firstItemFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sorts = PhotosSort.values;

    return MenuAnchor(
      controller: _controller,
      onOpen: _handleOpen,
      onClose: _handleClose,
      menuChildren: [
        for (var index = 0; index < sorts.length; index++)
          _menuItem(sorts[index], focusNode: index == 0 ? _firstItemFocusNode : null),
      ],
      builder: (context, controller, child) => AppButton(
        label: context.l.sortBy(widget.sort.label(context.l)),
        variant: AppButtonVariant.ghost,
        icon: Symbols.sort_rounded,
        focusNode: _buttonFocusNode,
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }

  Widget _menuItem(PhotosSort sort, {FocusNode? focusNode}) {
    return MenuItemButton(
      focusNode: focusNode,
      requestFocusOnHover: false,
      onPressed: () => widget.onChanged(sort),
      leadingIcon: sort == widget.sort
          ? const Icon(Symbols.check_rounded, size: AppPhotosMetrics.sortMenuIconSize)
          : const SizedBox(width: AppPhotosMetrics.sortMenuIconSize),
      child: Text(sort.label(context.l)),
    );
  }

  void _handleOpen() {
    // MenuAnchor keeps primary focus on the anchor after keyboard activation.
    // Move it to the first item so Tab and arrow keys can reach the menu.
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
