import 'package:widgetbook/widgetbook.dart';

import 'screens/screens.dart';

List<WidgetbookNode> buildDirectories() {
  return [WidgetbookCategory(name: 'Screens', children: screenComponents())];
}
