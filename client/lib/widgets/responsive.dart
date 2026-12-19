import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme.dart';
import 'brand.dart';

/// Material 3 window size classes.
class Breakpoints {
  static const medium = 600.0;
  static const expanded = 840.0;
  static const large = 1200.0;
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  bool get isCompact => screenWidth < Breakpoints.medium;
  bool get isExpanded => screenWidth >= Breakpoints.expanded;
  bool get isLarge => screenWidth >= Breakpoints.large;

  /// Width in "text units": shrinks as the user's text size grows, so layouts that
  /// depend on how much text fits (labels next to icons, side-by-side fields) adapt too.
  double get textWidth => screenWidth / MediaQuery.textScalerOf(this).scale(1);
}

/// Mouse and keyboard platforms, where pull-to-refresh is not available.
bool get isDesktopPlatform =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux);

/// Fills the available height when the content fits (so Spacers can push things apart),
/// and scrolls when it does not: landscape phones, large text, small screens.
class FillScroll extends StatelessWidget {
  const FillScroll({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      padding: padding,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: (constraints.maxHeight - padding.vertical).clamp(
            0,
            double.infinity,
          ),
        ),
        child: IntrinsicHeight(child: child),
      ),
    ),
  );
}

/// Centres its content vertically when it fits and scrolls when it does not. Unlike
/// [FillScroll] it works with children that use LayoutBuilder (such as [ResponsiveGrid]).
class CenteredScroll extends StatelessWidget {
  const CenteredScroll({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      padding: padding,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: (constraints.maxHeight - padding.vertical).clamp(
            0,
            double.infinity,
          ),
        ),
        child: Center(child: child),
      ),
    ),
  );
}

/// Grid whose column count follows the available width, and whose rows grow to fit their
/// content (no fixed aspect ratio, so larger text never clips).
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minTileWidth = 150,
    this.maxColumns = 6,
    this.spacing = 10,
  });

  final List<Widget> children;
  final double minTileWidth;
  final int maxColumns;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final tileWidth = MediaQuery.textScalerOf(context)
          .scale(minTileWidth)
          .clamp(minTileWidth, 400.0);
      final columns = ((constraints.maxWidth + spacing) / (tileWidth + spacing))
          .floor()
          .clamp(1, maxColumns);
      final rows = <Widget>[];
      for (var i = 0; i < children.length; i += columns) {
        final cells = <Widget>[];
        for (var c = 0; c < columns; c++) {
          if (c > 0) cells.add(SizedBox(width: spacing));
          final index = i + c;
          cells.add(
            Expanded(
              child: index < children.length
                  ? children[index]
                  : const SizedBox(),
            ),
          );
        }
        if (rows.isNotEmpty) rows.add(SizedBox(height: spacing));
        rows.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: cells,
            ),
          ),
        );
      }
      return Column(mainAxisSize: MainAxisSize.min, children: rows);
    },
  );
}

/// On wide screens, a navy brand panel on the left and [child] centred on the right.
/// On phones and narrow windows, just [child].
class BrandSplit extends StatelessWidget {
  const BrandSplit({super.key, required this.child, this.headline});

  final Widget child;
  final String? headline;

  @override
  Widget build(BuildContext context) {
    if (!context.isExpanded) return child;
    // Sits outside the page's Scaffold, so it brings its own Material for text styles and ink.
    return Material(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: context.isLarge ? 420 : 320,
            child: NavyBackground(
              child: SafeArea(
                right: false,
                child: FillScroll(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const AgLogo(size: 64),
                      if (headline != null) ...[
                        const SizedBox(height: 28),
                        Text(
                          headline!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// "Change language": icon and label when there is room, icon only otherwise.
class LanguageButton extends StatelessWidget {
  const LanguageButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
  });

  final String label;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) => context.textWidth >= 420
      ? TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: color),
          onPressed: onPressed,
          icon: const Icon(Icons.translate, size: 18),
          label: Text(label, overflow: TextOverflow.ellipsis),
        )
      : IconButton(
          tooltip: label,
          color: color,
          onPressed: onPressed,
          icon: const Icon(Icons.translate),
        );
}

/// Leading icon, title and subtitle, with a status shown on the right when it fits and
/// below the text when it does not.
class StatusTile extends StatelessWidget {
  const StatusTile({
    super.key,
    required this.leading,
    required this.title,
    required this.status,
    this.subtitle,
    this.subtitleColor,
    this.onTap,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final inline = context.textWidth >= 400;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: subtitleColor ?? AppColors.muted,
              fontSize: 13,
            ),
          ),
        ],
        if (!inline) ...[const SizedBox(height: 8), status],
      ],
    );
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 14),
            Expanded(child: text),
            if (inline) ...[const SizedBox(width: 10), status],
          ],
        ),
      ),
    );
  }
}
