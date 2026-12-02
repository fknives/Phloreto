import 'package:flutter/material.dart';
import 'package:phloreto_ui/src/components/surfaces/app_meter.dart';

import '../../brand/brand.dart';
import '../../theme/theme.dart';
import '../../tokens/tokens.dart';
import '../feedback/app_badge.dart';
import '../feedback/app_tooltip.dart';
import 'app_theme_mode.dart';

class AppRailItem {
  const AppRailItem({required this.icon, required this.label, this.badgeLabel});

  final IconData icon;
  final String label;
  final String? badgeLabel;
}

class AppRail extends StatelessWidget {
  const AppRail({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    required this.width,
    this.progress,
    this.progressLabel,
    this.version,
    this.compact = false,
    this.themeMode = ThemeMode.system,
    this.themeModeLabel,
    this.onCycleTheme,
    this.languageLabel,
    this.onCycleLanguage,
  });

  final List<AppRailItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final double width;
  final double? progress;

  /// Tooltip for the progress meter. When null the meter has no tooltip.
  final String? progressLabel;

  /// Version shown in the footer. When null the footer is hidden.
  final String? version;

  final bool compact;
  final ThemeMode themeMode;

  /// Tooltip for the theme-mode button. When null the button has no tooltip.
  final String Function(ThemeMode mode)? themeModeLabel;

  final VoidCallback? onCycleTheme;

  /// Tooltip for the language button. When null the button has no tooltip.
  final String? languageLabel;

  final VoidCallback? onCycleLanguage;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        border: Border(right: BorderSide(color: colors.border)),
      ),
      padding: EdgeInsets.fromLTRB(
        compact ? AppRailMetrics.compactPaddingX : AppRailMetrics.fullPaddingX,
        compact ? AppRailMetrics.compactPaddingTop : AppRailMetrics.fullPaddingTop,
        compact ? AppRailMetrics.compactPaddingX : AppRailMetrics.fullPaddingX,
        compact ? AppRailMetrics.compactPaddingBottom : AppRailMetrics.fullPaddingBottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? AppRailMetrics.brandInsetCompact : AppRailMetrics.brandInsetFull,
            ),
            child: Align(
              alignment: compact ? Alignment.center : Alignment.centerLeft,
              child: PhloretoBrand(markSize: compact ? 26 : 22, showWordmark: !compact),
            ),
          ),
          SizedBox(height: compact ? AppRailMetrics.brandGapCompact : AppRailMetrics.brandGapFull),
          for (var index = 0; index < items.length; index++) ...[
            _RailItem(
              item: items[index],
              selected: index == selectedIndex,
              compact: compact,
              onTap: () => onSelect(index),
            ),
            if (index != items.length - 1) const SizedBox(height: AppRailMetrics.itemGap),
          ],
          if (progress != null) ...[
            SizedBox(height: compact ? AppRailMetrics.progressGapCompact : AppRailMetrics.progressGapFull),
            _ProgressMeter(progress: progress!, label: progressLabel),
          ],
          const Spacer(),
          Align(
            alignment: compact ? Alignment.center : Alignment.centerLeft,
            child: compact
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppRailMetrics.itemGap,
                    children: [
                      _LanguageButton(label: languageLabel, onPressed: onCycleLanguage),
                      _ThemeModeButton(
                        mode: themeMode,
                        label: themeModeLabel?.call(themeMode),
                        onPressed: onCycleTheme,
                      ),
                    ],
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppRailMetrics.itemGap,
                    children: [
                      _LanguageButton(label: languageLabel, onPressed: onCycleLanguage),
                      _ThemeModeButton(
                        mode: themeMode,
                        label: themeModeLabel?.call(themeMode),
                        onPressed: onCycleTheme,
                      ),
                    ],
                  ),
          ),
          if (!compact && version != null) ...[
            const SizedBox(height: AppRailMetrics.footerGap),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppRailMetrics.versionPaddingX),
              child: Text(version!, style: context.typography.bodySm.copyWith(color: colors.textDim)),
            ),
          ],
        ],
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({required this.item, required this.selected, required this.compact, required this.onTap});

  final AppRailItem item;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = selected ? colors.text : colors.textMuted;

    final content = Container(
      height: compact ? AppRailMetrics.itemHeightCompact : AppRailMetrics.itemHeightFull,
      padding: EdgeInsets.symmetric(horizontal: compact ? 0 : AppRailMetrics.itemPaddingX),
      decoration: BoxDecoration(
        color: selected ? colors.primaryWash : Colors.transparent,
        borderRadius: AppRadii.smAll,
        border: Border.all(color: selected ? colors.primaryBorderSubtle : Colors.transparent),
      ),
      child: Row(
        mainAxisAlignment: compact ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          Icon(item.icon, size: 18, color: selected ? colors.primary : foreground),
          if (!compact) ...[
            const SizedBox(width: AppRailMetrics.iconGap),
            Expanded(
              child: Text(
                item.label,
                style: context.typography.body.copyWith(
                  color: foreground,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (item.badgeLabel != null) AppBadge(label: item.badgeLabel!),
          ],
        ],
      ),
    );

    final railItem = Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.transparent,
          borderRadius: AppRadii.smAll,
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, hoverColor: colors.hover, child: content),
        ),
        if (compact && item.badgeLabel != null)
          Positioned(
            top: AppRailMetrics.badgeDotTop,
            right: AppRailMetrics.badgeDotRight,
            child: Container(
              width: AppRailMetrics.badgeDotSize,
              height: AppRailMetrics.badgeDotSize,
              decoration: BoxDecoration(color: colors.danger, shape: BoxShape.circle),
            ),
          ),
      ],
    );

    if (!compact) return railItem;

    return AppTooltip(
      message: item.badgeLabel != null ? '${item.label} (${item.badgeLabel!})' : item.label,
      child: railItem,
    );
  }
}

class _LanguageButton extends StatelessWidget {
  const _LanguageButton({required this.label, required this.onPressed});

  final String? label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final button = IconButton(
      onPressed: onPressed,
      icon: const Icon(AppIcons.translate, size: 18),
      style: IconButton.styleFrom(
        foregroundColor: context.colors.textDim,
        minimumSize: const Size(AppSizes.controlSm, AppSizes.controlSm),
        shape: RoundedRectangleBorder(borderRadius: AppRadii.smAll),
      ),
    );

    final label = this.label;
    if (label == null) return button;
    return AppTooltip(message: label, child: button);
  }
}

class _ProgressMeter extends StatelessWidget {
  const _ProgressMeter({required this.progress, required this.label});

  final double progress;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final meter = AppMeter(value: progress, height: 3);
    final label = this.label;
    if (label == null) return meter;
    return AppTooltip(message: label, child: meter);
  }
}

class _ThemeModeButton extends StatelessWidget {
  const _ThemeModeButton({required this.mode, required this.label, required this.onPressed});

  final ThemeMode mode;
  final String? label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final button = IconButton(
      onPressed: onPressed,
      icon: Icon(AppThemeMode.icon(mode), size: 18),
      style: IconButton.styleFrom(
        foregroundColor: context.colors.textDim,
        minimumSize: const Size(AppSizes.controlSm, AppSizes.controlSm),
        shape: RoundedRectangleBorder(borderRadius: AppRadii.smAll),
      ),
    );

    final label = this.label;
    if (label == null) return button;
    return AppTooltip(message: label, child: button);
  }
}
