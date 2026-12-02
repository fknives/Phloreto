import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import '../story_frame.dart';

Widget statCardStory(BuildContext context) {
  final label = context.knobs.string(label: 'Label', initialValue: 'database');
  final value = context.knobs.string(label: 'Value', initialValue: '12.4 MB');
  final description = context.knobs.string(label: 'Description', initialValue: 'phloreto.db');
  final tooltip = context.knobs.string(
    label: 'Tooltip',
    initialValue: 'SQLite database file. Stores image paths and dimensions, detected faces, embeddings and people.',
  );

  return StoryFrame(
    maxWidth: 420,
    child: AppStatCard(
      label: label,
      value: value,
      description: description.isEmpty ? null : description,
      tooltip: tooltip.isEmpty ? null : tooltip,
    ),
  );
}
