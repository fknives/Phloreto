import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/fixes/prefer_flex_spacing_fix.dart';
import 'src/rules/prefer_flex_spacing.dart';

final plugin = FnivesFlutterLintsPlugin();

class FnivesFlutterLintsPlugin extends Plugin {
  @override
  String get name => 'fnives_flutter_lints';

  @override
  void register(PluginRegistry registry) {
    registry.registerLintRule(PreferFlexSpacingRule());
    registry.registerFixForRule(
      PreferFlexSpacingRule.code,
      PreferFlexSpacingFix.new,
    );
  }
}
