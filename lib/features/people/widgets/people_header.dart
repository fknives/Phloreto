import 'package:flutter/material.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

class PeopleHeader extends StatelessWidget {
  const PeopleHeader({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(context.l.peopleTitle, style: context.typography.h2.copyWith(color: context.colors.text)),
        Text(context.l.personCount(count), style: context.typography.bodySm.copyWith(color: context.colors.textMuted)),
      ],
    );
  }
}
