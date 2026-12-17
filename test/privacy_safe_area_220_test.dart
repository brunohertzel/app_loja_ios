import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soft_ecommerce_mobile/core/widgets/app_safe_viewport.dart';
import 'package:soft_ecommerce_mobile/core/widgets/keyboard_dismiss.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soft_ecommerce_mobile/core/models/bootstrap_config.dart';
import 'package:soft_ecommerce_mobile/features/auth/auth_repository.dart';
import 'package:soft_ecommerce_mobile/features/auth/biometric_service.dart';
import 'package:soft_ecommerce_mobile/features/store/local_security_page.dart';
import 'package:soft_ecommerce_mobile/features/store/customer_care_pages.dart';
import 'package:soft_ecommerce_mobile/features/store/store_repository.dart';
import 'customer_care_test.dart' show CareFakeApi, careTestApp;

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'soft_session_account_id':'17'});
    SharedPreferences.setMockInitialValues({});
  });

  // Test the real logged-in settings route with three different OS bottom insets:
  // Android three-button navigation, gesture navigation and iOS home indicator.
  for(final inset in <double>[48,24,34]) {
    testWidgets('settings and privacy stay above system navigation ($inset)', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 740);
      tester.view.viewPadding = FakeViewPadding(bottom: inset);
      tester.view.padding = FakeViewPadding(bottom: inset);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetPadding);

      final api=CareFakeApi({
        'POST:/profile.php': {'enabled': false},
        '/account/privacy.php': {'requests': [], 'store_contact': {}},
      });
      final repository=StoreRepository(api);
      final page=LocalSecurityPage(
        auth: AuthRepository(api:api,store:api.store,device:api.device),
        store:api.store,
        biometrics:BiometricService(),
        bootstrap: AppBootstrap.fromJson({'customer_care':{'enabled':true}}),
        repository:repository,
      );
      await tester.pumpWidget(careTestApp(home:page));
      await tester.pumpAndSettle();
      final list=find.byType(ListView);
      expect(list, findsOneWidget);
      expect(tester.getRect(list).bottom, closeTo(740-inset,0.1));
      final privacy=find.text('Privacidade e meus dados');
      await tester.scrollUntilVisible(privacy, 180, scrollable:find.byType(Scrollable));
      await tester.ensureVisible(privacy);
      await tester.pumpAndSettle();
      expect(tester.getRect(privacy).bottom, lessThanOrEqualTo(740-inset));
      await tester.tap(privacy);
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyPage), findsOneWidget);
      expect(tester.getRect(find.byType(ListView)).bottom,closeTo(740-inset,0.1));

      // Keyboard: when the system removes the navigation padding and reports a
      // keyboard inset, the Scaffold shrinks normally, without extra fixed space.
      tester.view.viewInsets = const FakeViewPadding(bottom:300);
      tester.view.padding = const FakeViewPadding();
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(ListView)).bottom, closeTo(440,0.1));
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('global viewport protects pushed routes, fixed buttons and sheet with side insets', (tester) async {
    tester.view.devicePixelRatio=1;
    tester.view.physicalSize=const Size(740,400);
    tester.view.viewPadding=const FakeViewPadding(left:28,right:48,top:20,bottom:24);
    tester.view.padding=const FakeViewPadding(left:28,right:48,top:20,bottom:24);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPadding);

    const nestedKey=Key('nested_safe_area');
    const fixedKey=Key('fixed_action');
    const sheetKey=Key('sheet_action');
    await tester.pumpWidget(MaterialApp(
      builder:(_,child)=>AppSafeViewport(child:child!),
      home:Scaffold(body:Builder(builder:(context)=>TextButton(
        onPressed:()=>Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>Scaffold(
          appBar:AppBar(title:const Text('Next')),
          body:const SafeArea(child:SizedBox.expand(key:nestedKey)),
          bottomNavigationBar:SafeArea(
            child:Builder(builder:(context)=>SizedBox(key:fixedKey,height:48,
              child:FilledButton(onPressed:()=>showModalBottomSheet<void>(
                context:context,isScrollControlled:true,
                builder:(_)=>const SizedBox(key:sheetKey,height:100,width:double.infinity),
              ),child:const Text('Open sheet')),
            )),
          ),
        ))),
        child:const Text('Open page'),
      ))),
    ));
    await tester.tap(find.text('Open page'));
    await tester.pumpAndSettle();
    final fixed=tester.getRect(find.byKey(fixedKey));
    expect(fixed.left,closeTo(28,0.1));
    expect(fixed.right,closeTo(740-48,0.1));
    expect(fixed.bottom,closeTo(400-24,0.1));
    expect(tester.getRect(find.byKey(nestedKey)).left,closeTo(28,0.1));
    await tester.tap(find.text('Open sheet'));
    await tester.pumpAndSettle();
    final sheet=tester.getRect(find.byKey(sheetKey));
    expect(sheet.bottom,closeTo(400-24,0.1));
    expect(sheet.left,greaterThanOrEqualTo(28-0.1));
    expect(sheet.right,lessThanOrEqualTo(740-48+0.1));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('global viewport preserves keyboard insets and the iOS Done bar', (tester) async {
    tester.view.devicePixelRatio=1;
    tester.view.physicalSize=const Size(400,740);
    tester.view.viewPadding=const FakeViewPadding(top:24,bottom:34);
    tester.view.padding=const FakeViewPadding(top:24,bottom:34);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewInsets);
    const bodyKey=Key('keyboard_body');
    await tester.pumpWidget(MaterialApp(
      theme:ThemeData(platform:TargetPlatform.iOS),
      builder:(_,child)=>AppSafeViewport(
        child:IosKeyboardDismissBar(child:child!),
      ),
      home:Scaffold(body:ListView(key:bodyKey,children:const [TextField()])),
    ));
    expect(tester.getRect(find.byKey(bodyKey)).bottom,closeTo(706,0.1));
    tester.view.viewInsets=const FakeViewPadding(bottom:300);
    tester.view.padding=const FakeViewPadding(top:24);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(bodyKey)).bottom,closeTo(740-300-48,0.1));
    expect(find.byKey(IosKeyboardDismissBar.doneKey),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
