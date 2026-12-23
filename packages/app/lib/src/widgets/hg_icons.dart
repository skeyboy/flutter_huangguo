import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 基于 SVG 的统一图标体系（配色/造型参考 refe 中黄果项目：暖金圆角线性 + 播放黄果品牌）。
/// 所有 SVG 位于 `packages/app/assets/icons/`，通过 [colorFilter] 支持主题色与选中态着色。
class HgIcons {
  const HgIcons._();

  static const String _dir = 'assets/icons/';

  static const String home = '${_dir}ic_home.svg';
  static const String discover = '${_dir}ic_discover.svg';
  static const String drama = '${_dir}ic_drama.svg';
  static const String swipe = '${_dir}ic_swipe.svg';
  static const String mine = '${_dir}ic_mine.svg';
  static const String search = '${_dir}ic_search.svg';
  static const String message = '${_dir}ic_message.svg';
  static const String back = '${_dir}ic_back.svg';
  static const String chevronRight = '${_dir}ic_chevron_right.svg';
  static const String play = '${_dir}ic_play.svg';
  static const String pause = '${_dir}ic_pause.svg';
  static const String rotate = '${_dir}ic_rotate.svg';
  static const String error = '${_dir}ic_error.svg';
  static const String empty = '${_dir}ic_empty.svg';
  static const String logo = '${_dir}ic_hg_logo.svg';

  static const String placeholderCover = '${_dir}placeholder_cover.svg';
  static const String placeholderCoverDark = '${_dir}placeholder_cover_dark.svg';
  static const String placeholderAvatar = '${_dir}placeholder_avatar.svg';
}

/// 可着色的 SVG 图标（单色线性图标用 [color] 着色，品牌彩色图标请传 null）。
class HgIcon extends StatelessWidget {
  const HgIcon(
    this.asset, {
    this.size = 24,
    this.color,
    this.semanticLabel,
    super.key,
  });

  final String asset;
  final double size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      semanticsLabel: semanticLabel,
      colorFilter:
          color == null ? null : ColorFilter.mode(color!, BlendMode.srcIn),
    );
  }
}

/// 图片加载灰色占位图（提供 SVG 与导出的 PNG 两种资源）。
///
/// 默认按当前主题选择浅灰/深灰占位；[tint] 可用于叠加 URL 稳定的垫底色。
class HgPlaceholder extends StatelessWidget {
  const HgPlaceholder.cover({
    this.tint,
    this.showError = false,
    super.key,
  })  : _asset = null,
        _isCover = true;

  const HgPlaceholder.avatar({this.tint, super.key})
      : _asset = HgIcons.placeholderAvatar,
        _isCover = false,
        showError = false;

  const HgPlaceholder.asset(this._asset, {this.tint, super.key})
      : _isCover = false,
        showError = false;

  final String? _asset;
  final bool _isCover;
  final Color? tint;
  final bool showError;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final asset = _asset ??
        (_isCover
            ? (isDark
                ? HgIcons.placeholderCoverDark
                : HgIcons.placeholderCover)
            : HgIcons.placeholderAvatar);
    final bg = tint == null
        ? (isDark ? const Color(0xFF2B2B31) : const Color(0xFFE9EAEE))
        : Color.alphaBlend(tint!.withValues(alpha: 0.12), Colors.grey.shade200);
    return Container(
      color: bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset(
            asset,
            fit: _isCover ? BoxFit.cover : BoxFit.contain,
          ),
          if (showError)
            const Center(
              child: HgIcon(
                HgIcons.error,
                size: 28,
                color: Colors.white70,
              ),
            ),
        ],
      ),
    );
  }
}
