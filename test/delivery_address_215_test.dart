import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soft_ecommerce_mobile/core/theme/app_theme.dart';
import 'package:soft_ecommerce_mobile/features/store/delivery_address_style.dart';
import 'package:soft_ecommerce_mobile/features/store/store_repository.dart';
import 'customer_care_test.dart' show CareFakeApi;

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
}

void main() {
  test('delivery cards remain readable in both themes', () {
    for (final theme in [AppTheme.lightFromHex('#791d32', '#202124'),
                         AppTheme.darkFromHex('#791d32', '#202124')]) {
      for (final eligible in [true, false]) {
        final colors = DeliveryAddressColors(theme, eligible: eligible);
        expect(contrast(colors.foreground, colors.background), greaterThanOrEqualTo(4.5));
        expect(contrast(colors.status, colors.background), greaterThanOrEqualTo(4.5));
      }
    }
  });
  test('alternate default takes precedence over legacy principal marker', () {
    expect(preferredDeliveryAddress([
      {'id': 'principal', 'is_default': true},
      {'id': '42', 'is_default': true},
    ]), '42');
    expect(preferredDeliveryAddress([{'id': 'principal', 'is_default': true}]), 'principal');
  });
  test('default address is written to authenticated API, not just local UI', () async {
    final api = CareFakeApi({'POST:/address_default.php': {'ok': true, 'address_id': '42'}});
    final repo = StoreRepository(api);
    await repo.setDefaultDeliveryAddress('42');
    expect(api.posts.single, {'path': '/address_default.php', 'action': 'set', 'address_id': '42'});
    expect(await repo.defaultDeliveryAddress(), '42');
    expect(api.posts.last['action'], 'get');
    await expectLater(repo.setDefaultDeliveryAddress('principal'), throwsException);
  });
  test('checkout can defer address choice to server', () async {
    final api = CareFakeApi({'POST:/checkout/prepare.php': {'ok': true}});
    final repo = StoreRepository(api);
    await repo.checkoutPrepare([]);
    expect(api.posts.single.containsKey('address_id'), isFalse);
  });
}
