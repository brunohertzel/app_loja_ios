import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Single safe viewport for the complete Navigator, including pushed pages,
/// dialogs, bottom sheets, popups and nested Scaffolds.
/// Consume system padding once; descendants may still use SafeArea for their
/// own margins. Do not consume viewInsets (keyboard) or alter text scaling.
class AppSafeViewport extends StatelessWidget {
  const AppSafeViewport({super.key, required this.child});
  final Widget child;

  Brightness _iconBrightness(Color background) =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
          ? Brightness.light
          : Brightness.dark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final topColor = theme.appBarTheme.backgroundColor ?? theme.colorScheme.surface;
    final bottomColor = theme.navigationBarTheme.backgroundColor ?? theme.colorScheme.surface;
    final topIcons = _iconBrightness(topColor);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: topColor,
        statusBarIconBrightness: topIcons,
        statusBarBrightness: topIcons == Brightness.light ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: bottomColor,
        systemNavigationBarIconBrightness: _iconBrightness(bottomColor),
      ),
      child: ColoredBox(
        color: bottomColor,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (media.padding.top > 0)
              Positioned(
                top: 0, left: 0, right: 0, height: media.padding.top,
                child: ColoredBox(color: topColor),
              ),
            SafeArea(
              // Padding is zero on edges occupied by the keyboard; Scaffold
              // and the iOS keyboard accessory remain responsible for it.
              child: ClipRect(
                child: LayoutBuilder(
                  builder: (context, constraints) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      size: constraints.biggest,
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
