import 'package:widgetbook/widgetbook.dart';

import 'components/animated_reveal_story.dart';
import 'components/animated_slide_story.dart';
import 'components/buttons_story.dart';
import 'components/feedback_story.dart';
import 'components/inputs_story.dart';
import 'components/media_story.dart';
import 'components/merge_story.dart';
import 'components/navigation_story.dart';
import 'components/person_picker_row_story.dart';
import 'components/search_story.dart';
import 'components/spinner_story.dart';
import 'components/stats_story.dart';
import 'components/surfaces_story.dart';
import 'components/text_field_story.dart';
import 'foundations/brand_story.dart';
import 'foundations/colors_story.dart';
import 'foundations/icons_story.dart';
import 'foundations/layout_story.dart';
import 'foundations/typography_story.dart';

List<WidgetbookNode> buildDirectories() {
  return [
    WidgetbookCategory(
      name: 'Foundations',
      children: [
        WidgetbookComponent(
          name: 'Colors',
          useCases: [WidgetbookUseCase(name: 'Palette', builder: colorsStory)],
        ),
        WidgetbookComponent(
          name: 'Typography',
          useCases: [WidgetbookUseCase(name: 'Scale', builder: typographyStory)],
        ),
        WidgetbookComponent(
          name: 'Layout & radii',
          useCases: [WidgetbookUseCase(name: 'Responsive metrics', builder: layoutStory)],
        ),
        WidgetbookComponent(
          name: 'Icons',
          useCases: [WidgetbookUseCase(name: 'Set', builder: iconsStory)],
        ),
        WidgetbookComponent(
          name: 'Brand',
          useCases: [WidgetbookUseCase(name: 'Mark', builder: brandStory)],
        ),
      ],
    ),
    WidgetbookCategory(
      name: 'Components',
      children: [
        WidgetbookComponent(
          name: 'Buttons',
          useCases: [WidgetbookUseCase(name: 'All states', builder: buttonsStory)],
        ),
        WidgetbookComponent(
          name: 'Animated reveal',
          useCases: [WidgetbookUseCase(name: 'Show and hide', builder: animatedRevealStory)],
        ),
        WidgetbookComponent(
          name: 'Animated slide',
          useCases: [WidgetbookUseCase(name: 'Show and hide', builder: animatedSlideStory)],
        ),
        WidgetbookComponent(
          name: 'Navigation',
          useCases: [WidgetbookUseCase(name: 'Rail and title bar', builder: navigationStory)],
        ),
        WidgetbookComponent(
          name: 'Surfaces',
          useCases: [WidgetbookUseCase(name: 'Panels and meters', builder: surfacesStory)],
        ),
        WidgetbookComponent(
          name: 'Text field',
          useCases: [WidgetbookUseCase(name: 'Interactive', builder: textFieldStory)],
        ),
        WidgetbookComponent(
          name: 'Number field',
          useCases: [WidgetbookUseCase(name: 'Interactive', builder: numberFieldStory)],
        ),
        WidgetbookComponent(
          name: 'Search field',
          useCases: [WidgetbookUseCase(name: 'Interactive', builder: searchStory)],
        ),
        WidgetbookComponent(
          name: 'Stat card',
          useCases: [WidgetbookUseCase(name: 'Interactive', builder: statCardStory)],
        ),
        WidgetbookComponent(
          name: 'Media',
          useCases: [WidgetbookUseCase(name: 'Avatars and person cards', builder: mediaStory)],
        ),
        WidgetbookComponent(
          name: 'Merge preview',
          useCases: [WidgetbookUseCase(name: 'States', builder: mergePreviewStory)],
        ),
        WidgetbookComponent(
          name: 'Person picker row',
          useCases: [WidgetbookUseCase(name: 'Interactive', builder: personPickerRowStory)],
        ),
        WidgetbookComponent(
          name: 'Feedback',
          useCases: [WidgetbookUseCase(name: 'Chips, badges, errors', builder: feedbackStory)],
        ),
        WidgetbookComponent(
          name: 'Spinner',
          useCases: [WidgetbookUseCase(name: 'Petal spinner', builder: spinnerStory)],
        ),
      ],
    ),
  ];
}
