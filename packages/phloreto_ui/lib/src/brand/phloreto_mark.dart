import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/theme.dart';

/// The Phloreto flower mark.
class PhloretoMark extends StatelessWidget {
  const PhloretoMark({super.key, this.size = 24}) : _asset = null, color = null;

  const PhloretoMark.dark({super.key, this.size = 24}) : _asset = _darkAsset, color = null;

  const PhloretoMark.light({super.key, this.size = 24}) : _asset = _lightAsset, color = null;

  /// Default [color] is [BuildContext.colors.primary]
  const PhloretoMark.monotone({super.key, this.size = 24, this.color}) : _asset = _monoAsset;

  final double size;
  final Color? color;
  final String? _asset;

  static const _darkAsset = 'assets/brand/phloreto.svg';
  static const _lightAsset = 'assets/brand/phloreto_light.svg';
  static const _monoAsset = 'assets/brand/phloreto_mono.svg';

  @override
  Widget build(BuildContext context) {
    final tint = color ?? context.colors.primary;
    final asset = _asset ?? (Theme.of(context).brightness == Brightness.light ? _lightAsset : _darkAsset);
    return SvgPicture.asset(
      asset,
      package: 'phloreto_ui',
      width: size,
      height: size,
      colorFilter: asset == _monoAsset ? ColorFilter.mode(tint, BlendMode.srcIn) : null,
      semanticsLabel: 'Phloreto',
    );
  }
}
