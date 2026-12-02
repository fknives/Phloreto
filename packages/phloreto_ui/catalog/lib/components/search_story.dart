import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../story_frame.dart';

Widget searchStory(BuildContext context) {
  return StoryFrame(
    maxWidth: 640,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Search field', style: context.typography.h2.copyWith(color: context.colors.text)),
        const SizedBox(height: 4),
        Text(
          'Leading search glyph, caller-owned controller and copy. The clear action empties the '
          'field and reports an empty query.',
          style: context.typography.body.copyWith(color: context.colors.textMuted),
        ),
        const SizedBox(height: 24),
        const _SearchDemo(),
      ],
    ),
  );
}

class _SearchDemo extends StatefulWidget {
  const _SearchDemo();

  @override
  State<_SearchDemo> createState() => _SearchDemoState();
}

class _SearchDemoState extends State<_SearchDemo> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        AppSearchField(
          controller: _controller,
          hintText: 'Search people',
          clearTooltip: 'Clear search',
          onChanged: (value) => setState(() => _query = value),
        ),
        Text(
          _query.isEmpty ? 'No query yet.' : 'Query: $_query',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
      ],
    );
  }
}
