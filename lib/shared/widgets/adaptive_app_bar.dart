// ============================================================
// lib/shared/widgets/adaptive_app_bar.dart
// ============================================================
// Platform-adaptive AppBar: CupertinoNavigationBar on iOS,
// Material AppBar on Android.
// ============================================================

import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_colors.dart';

class AdaptiveAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Object? title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool? centerTitle;

  const AdaptiveAppBar({
    super.key,
    this.title,
    this.actions,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.backgroundColor,
    this.foregroundColor,
    this.centerTitle,
  });

  @override
  Size get preferredSize => Size.fromHeight(
        (!kIsWeb && Platform.isIOS) ? kMinInteractiveDimensionCupertino : kToolbarHeight,
      );

  Widget? _buildTitleWidget() {
    if (title == null) return null;
    if (title is Widget) {
      final widgetTitle = title as Widget;
      if (!kIsWeb && Platform.isIOS) {
        return DefaultTextStyle(
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: foregroundColor ?? AppColors.textPrimary,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: widgetTitle,
          ),
        );
      }
      return widgetTitle;
    }
    return Text(
      title.toString(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: GoogleFonts.poppins(
        fontSize: (!kIsWeb && Platform.isIOS) ? 17 : 18,
        fontWeight: FontWeight.w600,
        color: foregroundColor ?? AppColors.textPrimary,
      ),
    );
  }

  Widget? _buildCupertinoTrailing(BuildContext context) {
    if (actions == null || actions!.isEmpty) return null;
    final Widget content = actions!.length == 1
        ? actions!.first
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: actions!,
          );
    return Material(
      type: MaterialType.transparency,
      child: Theme(
        data: Theme.of(context).copyWith(
          visualDensity: VisualDensity.compact,
        ),
        child: content,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleWidget = _buildTitleWidget();

    if (!kIsWeb && Platform.isIOS) {
      final navBar = CupertinoNavigationBar(
        middle: titleWidget,
        leading: leading != null
            ? Material(
                type: MaterialType.transparency,
                child: leading,
              )
            : null,
        automaticallyImplyLeading: automaticallyImplyLeading,
        trailing: _buildCupertinoTrailing(context),
        backgroundColor: backgroundColor ?? AppColors.surface.withValues(alpha: 0.9),
        transitionBetweenRoutes: false,
        border: const Border(
          bottom: BorderSide(
            color: AppColors.border,
            width: 0.5,
          ),
        ),
      );

      if (foregroundColor != null) {
        return CupertinoTheme(
          data: CupertinoTheme.of(context).copyWith(
            primaryColor: foregroundColor,
          ),
          child: IconTheme.merge(
            data: IconThemeData(color: foregroundColor),
            child: navBar,
          ),
        );
      }
      return navBar;
    }

    return AppBar(
      title: titleWidget,
      actions: actions,
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      centerTitle: centerTitle,
    );
  }
}
