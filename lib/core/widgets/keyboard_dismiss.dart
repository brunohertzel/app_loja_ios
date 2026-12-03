import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../localization/localized_widgets.dart';

/// Explicit dismissal on touch: Flutter defaults to keeping mobile input focused.
void dismissKeyboardOnTapOutside(PointerDownEvent event) {
  FocusManager.instance.primaryFocus?.unfocus();
}

class SoftKeyboardScrollBehavior extends MaterialScrollBehavior {
  const SoftKeyboardScrollBehavior();

  @override
  ScrollViewKeyboardDismissBehavior getKeyboardDismissBehavior(BuildContext context) =>
      ScrollViewKeyboardDismissBehavior.onDrag;
}

/// Provides a Done button even for iOS number/decimal/phone keyboards.
/// Preserve the Navigator subtree and reserve space using MediaQuery insets.
class IosKeyboardDismissBar extends StatelessWidget {
  const IosKeyboardDismissBar({super.key, required this.child});
  final Widget child;
  static const double barHeight = 48;
  static const Key doneKey = ValueKey('ios_keyboard_done');

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottom = media.viewInsets.bottom;
    final show = Theme.of(context).platform == TargetPlatform.iOS && bottom > 0;
    return Stack(
      fit: StackFit.expand,
      children: [
        MediaQuery(
          data: show
              ? media.copyWith(viewInsets: media.viewInsets.copyWith(bottom: bottom + barHeight))
              : media,
          child: child,
        ),
        if (show)
          Positioned(
            left: 0,
            right: 0,
            bottom: bottom,
            height: barHeight,
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              elevation: 3,
              child: TextFieldTapRegion(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: TextButton.icon(
                      key: doneKey,
                      onPressed: () => FocusManager.instance.primaryFocus?.unfocus(),
                      icon: const Icon(Icons.keyboard_hide_outlined),
                      label: const LText('Concluir teclado'),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
