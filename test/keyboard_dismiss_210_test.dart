import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soft_ecommerce_mobile/core/widgets/keyboard_dismiss.dart';

void main() {
  Widget screen(FocusNode focus) => MaterialApp(
    theme: ThemeData(platform: TargetPlatform.iOS),
    scrollBehavior: const SoftKeyboardScrollBehavior(),
    builder: (_, child) => IosKeyboardDismissBar(child: child!),
    home: Scaffold(body: ListView(children: [
      TextField(focusNode: focus, keyboardType: TextInputType.number,
        onTapOutside: dismissKeyboardOnTapOutside),
      const SizedBox(height: 80, child: Center(child: Text('Outside'))),
      const SizedBox(height: 1200),
    ])),
  );

  testWidgets('tap outside dismisses numeric input without leaving the page', (tester) async {
    final focus = FocusNode();
    await tester.pumpWidget(screen(focus));
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), '123');
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    await tester.tap(find.text('Outside'));
    await tester.pump();
    expect(focus.hasFocus, isFalse);
    expect(find.text('123'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    focus.dispose();
  });

  testWidgets('iOS Done bar reserves space and dismisses keyboard', (tester) async {
    final focus = FocusNode();
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(screen(focus));
    expect(find.byKey(IosKeyboardDismissBar.doneKey), findsNothing);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), '123');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(find.byKey(IosKeyboardDismissBar.doneKey), findsOneWidget);
    final context = tester.element(find.byType(Scaffold));
    expect(MediaQuery.viewInsetsOf(context).bottom, 348);
    await tester.tap(find.byKey(IosKeyboardDismissBar.doneKey));
    await tester.pump();
    expect(focus.hasFocus, isFalse);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.byKey(IosKeyboardDismissBar.doneKey), findsNothing);
    expect(find.text('123'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    focus.dispose();
  });
}
