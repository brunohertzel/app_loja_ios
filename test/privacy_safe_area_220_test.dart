import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soft_ecommerce_mobile/core/widgets/app_safe_viewport.dart';
import 'package:soft_ecommerce_mobile/core/widgets/keyboard_dismiss.dart';
import 'package:flutter/foundation.dart';
import 'package:http/testing.dart';
import 'package:soft_ecommerce_mobile/core/storage/secure_session_store.dart';
import 'package:soft_ecommerce_mobile/core/device/device_service.dart';
import 'package:soft_ecommerce_mobile/core/network/api_client.dart';
import 'package:soft_ecommerce_mobile/core/notifications/notification_permission_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soft_ecommerce_mobile/core/models/bootstrap_config.dart';
import 'package:soft_ecommerce_mobile/features/auth/auth_repository.dart';
import 'package:soft_ecommerce_mobile/features/auth/biometric_service.dart';
import 'package:soft_ecommerce_mobile/features/store/local_security_page.dart';
import 'package:soft_ecommerce_mobile/features/store/customer_care_pages.dart';
import 'package:soft_ecommerce_mobile/features/store/store_repository.dart';
import 'customer_care_test.dart' show careTestApp;

// The geometry test must never wait for the native secure storage,
// a Windows keychain, a permission dialog, or an HTTP connection.
class _LayoutSessionStore extends SecureSessionStore {
  @override
  Future<String?> get sessionAccountId => SynchronousFuture<String?>('17');

  @override
  Future<bool> orderConfirmationRequired(String accountId) =>
      SynchronousFuture<bool>(false);

  @override
  Future<bool> get biometricEnabled => SynchronousFuture<bool>(false);
}

class _LayoutApi extends ApiClient {
  _LayoutApi(_LayoutSessionStore store)
      : super(store: store, device: DeviceService(store),
          httpClient: MockClient((request) async {
            throw StateError('Unexpected network request: ${request.url}');
          }));

  int profiles = 0;
  int privacyReads = 0;

  @override
  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body,
      {bool authenticated = true, Duration timeout = const Duration(seconds: 25)}) {
    if (path != '/profile.php' || body['resource'] != 'notification_preference') {
      throw StateError('Unexpected test POST: $path');
    }
    profiles++;
    return SynchronousFuture<Map<String, dynamic>>({'enabled': false});
  }

  @override
  Future<Map<String, dynamic>> get(String path,
      {bool authenticated = true, Duration timeout = const Duration(seconds: 25)}) {
    if (path != '/account/privacy.php') {
      throw StateError('Unexpected test GET: $path');
    }
    privacyReads++;
    return SynchronousFuture<Map<String, dynamic>>({
      'requests': [], 'store_contact': {},
    });
  }
}

Future<void> _finishLoad(WidgetTester tester, Finder loading) async {
  // Fail quickly and meaningfully if the page has not completed its mocked
  // initial load. An indeterminate animation otherwise keeps pumpAndSettle
  // running until its ten-minute fake-clock timeout.
  for (var i = 0; i < 20 && loading.evaluate().isNotEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(loading, findsNothing, reason: 'Mocked screen did not finish loading');
  await tester.pumpAndSettle();
}


void main() {
  setUp(() {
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

      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        NotificationPermissionService.channel,
        (call) => SynchronousFuture<Object?>('granted'),
      );
      addTearDown(() => messenger.setMockMethodCallHandler(
        NotificationPermissionService.channel, null,
      ));
      final api = _LayoutApi(_LayoutSessionStore());
      final repository=StoreRepository(api);
      final page=LocalSecurityPage(
        auth: AuthRepository(api:api,store:api.store,device:api.device),
        store:api.store,
        biometrics:BiometricService(),
        bootstrap: AppBootstrap.fromJson({
          'customer_care': {'enabled': true},
          'security': {'biometrics': false},
        }),
        repository:repository,
      );
      await tester.pumpWidget(careTestApp(home:page));
      await _finishLoad(tester, find.byType(LinearProgressIndicator));
      expect(api.profiles, 1);
      final list=find.byType(ListView);
      expect(list, findsOneWidget);
      expect(tester.getRect(list).bottom, closeTo(740-inset,0.1));
      final privacy=find.text('Privacidade e meus dados');
      await tester.scrollUntilVisible(privacy, 180, scrollable:find.byType(Scrollable));
      await tester.ensureVisible(privacy);
      await tester.pumpAndSettle();
      expect(tester.getRect(privacy).bottom, lessThanOrEqualTo(740-inset));
      await tester.tap(privacy);
      await tester.pump(const Duration(milliseconds: 400));
      await _finishLoad(tester, find.byType(CircularProgressIndicator));
      expect(api.privacyReads, 1);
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
