import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'app_sizes.dart';

/// Semantic metrics for component-internal spacing.
///
/// Use [AppLayout] for page, card and grid decisions.
/// Use these when a component has an internal rhythm that does not vary by breakpoint.
abstract final class AppButtonMetrics {
  static const double paddingX = 14;
  static const double smallPaddingX = 10;
  static const double largePaddingX = 20;
  static const double iconGap = 8;
  static const double iconSizeSm = 15;
  static const double iconSizeMd = 16;
  static const double iconSizeLg = 20;
  static const double focusRingWidth = 1.5;
}

abstract final class AppIconButtonMetrics {
  static const double iconSize = 20;
  static const double padding = 10;
  static const double minimumSize = 40;
}

abstract final class AppChipMetrics {
  static const double paddingX = 8;
  static const double paddingY = 3;
  static const double iconGap = 4;
  static const double iconSize = 14;
}

abstract final class AppBadgeMetrics {
  static const double minSize = 20;
  static const double paddingX = 5;
}

abstract final class AppInputMetrics {
  static const double paddingX = 12;
  static const double paddingY = 10;
}

abstract final class AppTextFieldMetrics {
  static const double titlePaddingX = 10;
  static const double titlePaddingY = 8;

  static const int smallChars = 12;
  static const int mediumChars = 24;
  static const int largeChars = 36;

  /// Approximate average character advance in em, used for fixed-width fields.
  static const double characterEm = 0.6;

  /// Border and caret slack added to the character width.
  static const double widthSlack = 8;
}

abstract final class AppSearchFieldMetrics {
  static const double iconSize = 18;
  static const double clearMinSize = 32;
}

abstract final class AppInlineMessageMetrics {
  static const EdgeInsets padding = EdgeInsets.symmetric(horizontal: 12, vertical: 11);
  static const double iconSize = 18;
  static const double iconGap = 8;
  static const double messageMaxWidth = 640;
  static const double messageActionGap = 12;
  static const double messageActionRunGap = 8;
  static const double actionGap = 8;
  static const double actionRunGap = 8;
}

abstract final class AppNumberFieldMetrics {
  /// Width of the editable value field at 1.0 text scale.
  ///
  /// The widget scales this along with the value text, so it never clips as accessibility text grows.
  static const double valueWidth = 60;

  /// Fallback when the active typography omits a font size.
  static const double fallbackFontSize = 13.5;

  static const double fieldPaddingX = 8;
  static const double fieldPaddingY = 6;
  static const double labelGap = 4;
  static const double infoIconSize = 16;

  static const double labelMinWidth = 120;
  static const double labelMaxWidth = 240;

  /// Below this available width the field stacks its control under the label and value.
  ///
  /// Scales with text size so large text still uses the inline layout when there is room.
  static const double compactBreakpoint = 420;

  static const double compactStackGap = 2;
  static const double compactHeaderGap = 12;

  static const double inlineLabelGap = 16;
  static const double inlineValueGap = 8;
  static const double inlinePaddingY = 4;
  static const double compactPaddingY = 6;
  static const double descriptionGap = 2;
}

abstract final class AppStatCardMetrics {
  static const double paddingX = 14;
  static const double paddingY = 12;
  static const double labelGap = 4;
  static const double iconSize = 14;
  static const double labelValueGap = 2;
}

abstract final class AppAvatarMetrics {
  /// Maximum width used when decoding the source image for a cropped avatar.
  ///
  /// Small face crops can need most of the original photo's width to fill the avatar.
  /// Decoding at most 1080 px keeps memory bounded while remaining sharp for the app's largest avatars.
  static const int maxCacheWidth = 720;
}

abstract final class AppPersonCardMetrics {
  static const double avatarSize = 56;
  static const double paddingX = 8;
  static const double paddingY = 12;
  static const double avatarGap = 8;
  static const double pinSize = 18;
  static const double pinIconSize = 10;
  static const double pinBorderWidth = 2;

  /// Upper bound for a person tile in the People grid.
  ///
  /// The compact grid uses a wider bound ([compactMaxGridExtent])
  /// so the same number of columns fits just before the rail expands at 900 px.
  /// The non-compact bound stays above the threshold where the medium → expanded padding step would drop a column.
  static const double maxGridExtent = 170;

  /// Compact variant of [maxGridExtent].
  ///
  /// Wide enough that a sixth column does not appear just before the compact rail is replaced by the full rail.
  static const double compactMaxGridExtent = 188;
}

abstract final class AppPersonMetrics {
  static const double titleAvatarSize = AppSizes.avatarLg;
  static const double titleBarPaddingY = 16;
  static const double titleNameMaxWidth = 420;
  static const double titleSpinnerGap = 8;
  static const double titleSpinnerSize = 16;
  static const double titleTextGap = 2;

  static const double galleryTopGap = 22;

  static const double emptyMaxWidth = 460;
  static const double emptyPadding = 16;
  static const double emptyIconBoxSize = 48;
  static const double emptyIconSize = 24;
  static const double emptyIconTitleGap = 16;
  static const double emptyTitleMessageGap = 8;
}

abstract final class AppMergePreviewMetrics {
  static const double targetAvatarSize = AppSizes.avatarMd;
  static const double sourceAvatarSize = AppSizes.avatarSm;
  static const double sourceOverlap = 10;
  static const double avatarRingWidth = 2;
  static const double mergeIconSize = 18;
  static const double blockGap = 12;
  static const double avatarNameGap = 6;
  static const double stackNamesGap = 10;

  /// Source names wrap once the line reaches roughly this many characters.
  static const int sourceNamesCharacters = 64;
  static const double sourceNamesCharacterEm = 0.6;
  static const double sourceNamesFallbackFontSize = 12.5;

  /// Maximum avatar circles before the last one becomes a count.
  static const int maxVisibleAvatars = 3;

  /// Avatars shown alongside the count circle.
  static const int avatarsBeforeCount = 2;
}

abstract final class AppGalleryMetrics {
  static const double tileMinHeight = 140;
  static const double compactTileMinHeight = 180;
  static const double portraitHeightRatio = 1.8;
  static const double compactViewportFraction = 0.9;
  static const int cacheBucket = 128;
  static const int cacheMin = 256;
  static const int cacheMax = 2048;
  static const double tileBorderWidth = 1;
  static const double mutedOpacity = 0.55;
  static const double brokenIconSize = 24;
  static const double brokenGap = 8;
  static const double headerBottomGap = 18;

  /// Quantizes the decoded width so a window resize does not create a new `ResizeImage` key,
  /// and therefore a full re-decode, on every frame.
  static int cacheWidth(double cellWidth, double devicePixelRatio) {
    final physical = cellWidth * devicePixelRatio;
    if (!physical.isFinite || physical <= 0) return cacheMin;
    return ((physical / cacheBucket).ceil() * cacheBucket).clamp(cacheMin, cacheMax).toInt();
  }

  static double tileHeight({
    required double cellWidth,
    required double aspectRatio,
    required bool compact,
    required double viewportHeight,
  }) {
    final ratio = aspectRatio > 0 ? aspectRatio : 1.0;
    final minHeight = compact ? compactTileMinHeight : tileMinHeight;
    final relativeMax = cellWidth * portraitHeightRatio;
    final maxHeight = compact
        ? math.max(minHeight, math.min(relativeMax, viewportHeight * compactViewportFraction))
        : math.max(minHeight, relativeMax);
    return (cellWidth / ratio).clamp(minHeight, maxHeight).toDouble();
  }
}

abstract final class AppMenuButtonMetrics {
  static const double menuPadding = 4;
  static const double itemPaddingX = 8;
  static const double itemPaddingY = 6;
  static const double itemMinHeight = 32;
  static const double iconSize = 16;
  static const Offset alignmentOffset = Offset(0, 4);
}

abstract final class AppPersonPickerRowMetrics {
  static const double selectionIconSize = 18;
}

abstract final class AppMediaRowMetrics {
  static const double padding = 8;
  static const double gap = 10;
  static const double avatarSize = 32;
}

abstract final class AppFaceBoxMetrics {
  static const double borderWidth = 1.5;
  static const double radius = 6;
  static const double labelOffset = 26;
  static const double labelPaddingX = 8;
  static const double labelPaddingY = 3;
  static const double labelRadius = 6;

  static const BorderRadius radiusAll = BorderRadius.all(Radius.circular(radius));
  static const BorderRadius labelRadiusAll = BorderRadius.all(Radius.circular(labelRadius));
}

abstract final class AppViewerMetrics {
  /// Below this width the information sidebar becomes an overlay.
  static const double overlayBreakpoint = 1000;
  static const double stagePadding = 24;
  static const double imageRadius = 8;
  static const double sidebarPadding = 20;
  static const double sidebarSectionGap = 16;
  static const double metadataRowGap = 4;
  static const double metadataValueGap = 12;
  static const double sectionTitleGap = 8;
  static const double faceListGap = 4;
  static const double minZoom = 1;
  static const double maxZoom = 6;
  static const double zoomStep = 1.5;
  static const double imageCacheBucket = 256;
}

abstract final class AppTooltipMetrics {
  /// Advance width of 'M' as a fraction of the font size in the bundled Inter regular face.
  ///
  /// Inter's 'M' advances 1850 units at 2048 units per em: 1850 / 2048 = 0.9033203125.
  /// Multiply by the rendered font size to get a conservative character width.
  static const double emScale = 1850 / 2048;

  /// Font size matching `typography.bodySm`, used when the tooltip style omits one.
  static const double fallbackFontSize = 12.5;

  /// Target line length, in characters.
  static const int maxCharacters = 52;
}

abstract final class AppStateMetrics {
  static const double maxWidth = 480;
  static const double iconBoxSize = 56;
  static const double iconSize = 26;
  static const double iconTitleGap = 16;
  static const double titleMessageGap = 8;
  static const double actionGap = 16;
  static const double actionSpacing = 8;
  static const double actionRunSpacing = 8;
  static const double inlineIconBoxSize = 32;
  static const double inlineIconSize = 18;
  static const double inlineIconGap = 10;
  static const double inlineTitleMessageGap = 6;
  static const double inlineActionGap = 12;
}

abstract final class AppTitleBarMetrics {
  static const double horizontalPadding = 20;
  static const double horizontalGap = 12;
  static const double leadingGap = 8;
  static const double actionSpacing = 8;

  /// Visual size of a title-bar action control.
  static const double controlSize = AppSizes.controlTitleBar;

  /// Slot height that reproduces the back button's Material tap-target padding.
  static const double actionSize = AppSizes.controlLg;

  /// Padding around an action inside its slot.
  static const double actionPadding = (actionSize - controlSize) / 2;

  /// Top offset that centers the 48 px action slot in a 56 px title bar.
  ///
  /// The 4 px internal action padding then puts the visible 40 px control at 8.
  static const double chromeTopInset = (AppSizes.titleBarHeight - actionSize) / 2;
}

abstract final class AppRailMetrics {
  static const double fullPaddingX = 14;
  static const double fullPaddingTop = 22;
  static const double fullPaddingBottom = 18;
  static const double compactPaddingX = 8;
  static const double compactPaddingTop = 16;
  static const double compactPaddingBottom = 18;
  static const double brandInsetCompact = 4;
  static const double brandInsetFull = 10;
  static const double brandGapCompact = 22;
  static const double brandGapFull = 26;
  static const double itemGap = 4;
  static const double itemHeightCompact = 42;
  static const double itemHeightFull = 40;
  static const double itemPaddingX = 12;
  static const double iconGap = 12;
  static const double progressGapCompact = 10;
  static const double progressGapFull = 12;
  static const double footerGap = 4;
  static const double versionPaddingX = 10;
  static const double badgeDotTop = 8;
  static const double badgeDotRight = 10;
  static const double badgeDotSize = 6;
}

abstract final class AppPickerMetrics {
  static const double panelMaxWidth = 520;
  static const double panelPadding = 32;
  static const double compactPanelPadding = 16;
  static const double markSize = 44;
  static const double markGap = 24;
  static const double headlineGap = 12;
  static const double ctaGap = 28;
  static const double footerGap = 16;
  static const double footerIconGap = 6;
  static const double footerIconSize = 14;
}

abstract final class AppPhotosMetrics {
  static const double tileChipInset = 10;
  static const double sortMenuIconSize = 16;
  static const double headerSpacing = 16;
  static const double headerRunSpacing = 12;
  static const double headerTitleSubtitleGap = 2;
  static const double headerActionSpacing = 8;
  static const double headerActionRunSpacing = 8;
  static const double emptyMaxWidth = 460;
  static const double emptyMarkSize = 48;
  static const double emptyMarkTitleGap = 16;
  static const double emptyTitleMessageGap = 8;
}

abstract final class AppPlaceholderMetrics {
  static const double pagePadding = 24;
  static const double maxWidth = 460;
  static const double iconSize = 64;
  static const double iconTitleGap = 16;
  static const double titleMessageGap = 8;
  static const double roundGap = 12;
}
