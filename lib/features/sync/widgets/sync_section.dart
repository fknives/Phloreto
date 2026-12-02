import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

class SyncSection extends StatelessWidget {
  const SyncSection({
    super.key,
    required this.title,
    required this.child,
    this.description,
    this.trailing,
    this.first = false,
  });

  final String title;
  final String? description;
  final Widget? trailing;
  final Widget child;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: first ? 0 : 24),
      padding: const EdgeInsets.only(top: 20),
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: context.colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: context.typography.caps.copyWith(color: context.colors.textMuted),
                ),
              ),
              if (trailing != null) ...[trailing!],
            ],
          ),
          if (description != null) ...[
            SizedBox(height: 4),
            Text(description!, style: context.typography.bodySm.copyWith(color: context.colors.textDim)),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
