import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// Always-editable, content-width name field for the person title bar.
class PersonNameInput extends StatefulWidget {
  const PersonNameInput({
    super.key,
    required this.name,
    required this.controller,
    required this.onRename,
    this.onEditingEnded,
    this.saving = false,
    this.enabled = true,
  });

  final String? name;
  final PersonNameInputController controller;
  final ValueChanged<String?> onRename;
  final VoidCallback? onEditingEnded;
  final bool saving;
  final bool enabled;

  @override
  State<PersonNameInput> createState() => _PersonNameInputState();
}

class _PersonNameInputState extends State<PersonNameInput> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _ignoreNextBlur = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.name ?? '');
    _focusNode = FocusNode(onKeyEvent: _onKeyEvent)..addListener(_onFocusChanged);
    widget.controller._commit = _submit;
  }

  @override
  void didUpdateWidget(covariant PersonNameInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller._commit == _submit) oldWidget.controller._commit = null;
      widget.controller._commit = _submit;
    }
    if (oldWidget.saving != widget.saving || oldWidget.enabled != widget.enabled) {
      setState(() {}); // rebuild as saving has changed
    }

    if (widget.saving) return;

    final name = widget.name ?? '';
    if (!_focusNode.hasFocus && _controller.text != name) {
      _controller.value = TextEditingValue(
        text: name,
        selection: TextSelection.collapsed(offset: name.length),
      );
    }
  }

  @override
  void dispose() {
    if (widget.controller._commit == _submit) widget.controller._commit = null;
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unnamed = widget.name == null;

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppPersonMetrics.titleSpinnerGap,
      children: [
        Flexible(
          child: AppTextField(
            controller: _controller,
            focusNode: _focusNode,
            labelText: context.l.nameLabel,
            hintText: widget.enabled ? context.l.unnamedHint : null,
            size: AppTextFieldSize.title,
            width: AppTextFieldWidth.medium,
            muted: unnamed,
            enabled: widget.enabled,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _submit(),
            onTapOutside: (_) => _focusNode.unfocus(),
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: widget.saving
              ? SizedBox.square(
                  key: const ValueKey('saving-spinner'),
                  dimension: AppPersonMetrics.titleSpinnerSize,
                  child: PetalSpinner(
                    size: AppPersonMetrics.titleSpinnerSize,
                    semanticLabel: context.l.savingName,
                    scaleWithText: true,
                  ),
                )
              : SizedBox.square(key: const ValueKey('idle-spinner'), dimension: AppPersonMetrics.titleSpinnerSize),
        ),
      ],
    );
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
      _cancel();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _onFocusChanged() {
    if (_focusNode.hasFocus) return;
    if (_ignoreNextBlur) {
      _ignoreNextBlur = false;
      return;
    }
    _save();
  }

  void _submit() {
    if (!_focusNode.hasFocus) {
      _save();
      return;
    }
    _ignoreNextBlur = true;
    _save();
    _focusNode.unfocus();
    widget.onEditingEnded?.call();
  }

  void _save() {
    final name = _controller.text.trim();
    final current = widget.name?.trim() ?? '';

    if (name == current) {
      _resetToCurrent();
      return;
    }

    widget.onRename(name.isEmpty ? null : name);
  }

  void _cancel() {
    _resetToCurrent();
    _focusNode.unfocus();
    widget.onEditingEnded?.call();
  }

  void _resetToCurrent() {
    final name = widget.name ?? '';
    _controller.value = TextEditingValue(
      text: name,
      selection: TextSelection.collapsed(offset: name.length),
    );
  }
}

/// Lets the title bar commit a pending name edit before another action runs.
class PersonNameInputController {
  VoidCallback? _commit;

  void commit() => _commit?.call();
}
