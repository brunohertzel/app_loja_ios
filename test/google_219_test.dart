import 'package:flutter_test/flutter_test.dart';
import 'package:soft_ecommerce_mobile/core/config/google_ads_config.dart';
import 'package:soft_ecommerce_mobile/core/analytics/mobile_google_analytics.dart';

void main() {
  test('bootstrap antigo ou incompleto não habilita Google', () {
    expect(GoogleAdsAppConfig.fromJson(null).enabled,isFalse);
    expect(GoogleAdsAppConfig.fromJson({'enabled':true,'app_id':'id'}).enabled,isFalse);
    expect(GoogleAdsAppConfig.fromJson({'enabled':true,'configured':true,'app_id':'id'}).matches(''),isFalse);
  });
  test('somente a identidade Firebase compilada pode ser ativada', () {
    final c=GoogleAdsAppConfig.fromJson({'enabled':true,'configured':true,'app_id':'id'});
    expect(c.matches('id'),isTrue);
    expect(c.matches('outro'),isFalse);
    expect(const GoogleAdsAppConfig(appId:'id').matches('id'),isFalse);
  });
  test('eventos rejeitam IDs e valores inválidos', () {
    expect(MobileGoogleAnalytics.validId('17'),'17');
    expect(MobileGoogleAnalytics.validId('email@example.com'),isNull);
    expect(MobileGoogleAnalytics.validId(0),isNull);
    expect(MobileGoogleAnalytics.validValue('15.5'),15.5);
    expect(MobileGoogleAnalytics.validValue(-1),isNull);
    expect(MobileGoogleAnalytics.validValue(double.nan),isNull);
  });
}
