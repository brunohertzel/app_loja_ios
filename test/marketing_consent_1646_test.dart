import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soft_ecommerce_mobile/core/analytics/mobile_meta_events.dart';
import 'package:soft_ecommerce_mobile/core/models/bootstrap_config.dart';
import 'package:soft_ecommerce_mobile/core/storage/secure_session_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('sem escolha, recusa e aceite sao distintos', () async {
    expect(await MobileMetaEvents.hasDecision(), isFalse);
    expect(await MobileMetaEvents.hasConsent(), isFalse);
    await MobileMetaEvents.setConsent(false);
    expect(await MobileMetaEvents.hasDecision(), isTrue);
    expect(await MobileMetaEvents.hasConsent(), isFalse);
    await MobileMetaEvents.setConsent(true);
    expect(await MobileMetaEvents.hasConsent(), isTrue);
    await MobileMetaEvents.clearDecision();
    expect(await MobileMetaEvents.hasDecision(), isFalse);
  });
  test('nova conta nao herda autorizacao', () async {
    final store = SecureSessionStore();
    await store.bindMarketingAccount('1');
    await MobileMetaEvents.setConsent(true);
    await store.bindMarketingAccount('1');
    expect(await MobileMetaEvents.hasConsent(), isTrue);
    await store.bindMarketingAccount('2');
    expect(await MobileMetaEvents.hasDecision(), isFalse);
  });
  test('depende de modulo Meta realmente ativo', () {
    final old = FeatureConfig.fromJson({'ads':true,'ads_attribution':true});
    final active = FeatureConfig.fromJson({'ads':true,'ads_attribution':true,'meta_ads_active':true});
    final disabled = FeatureConfig.fromJson({'ads':false,'ads_attribution':true,'meta_ads_active':true});
    expect(old.marketingEnabled,isFalse);
    expect(active.marketingEnabled,isTrue);
    expect(disabled.marketingEnabled,isFalse);
  });
}
