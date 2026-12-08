import 'dart:math';
import 'dart:ui' show PlatformDispatcher;
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../config/platform_info.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';

/// Eventos publicitarios opcionais: por padrao DESLIGADOS.
/// Envia somente eventos aprovados e apenas apos consentimento explicito.
/// Nao coleta IDFA/GAID, GPS, e-mail, telefone nem dados de pagamento.
class MobileMetaEvents {
  static const String _consentKey = 'soft_mobile_marketing_consent_v2';
  static const String _installKey = 'soft_mobile_marketing_install_v1';
  static bool _featureEnabled = false;
  static final Random _random = Random.secure();

  static void configure({required bool mobileAds, required bool attribution}) {
    _featureEnabled = mobileAds && attribution;
  }

  static bool get featureEnabled => _featureEnabled;

  static Future<bool> hasDecision() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.containsKey(_consentKey);
    } catch (_) { return false; }
  }

  static Future<void> clearDecision() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_consentKey);
    await p.remove(_installKey);
  }

  static Future<void> reportDecision(ApiClient api, bool enabled) async {
    try {
      await api.post('/metrics/event.php', {
        'event': 'marketing_consent_changed',
        'payload': {'marketing_consent': enabled, 'consent_version': 2},
      }, timeout: const Duration(seconds: 5));
    } catch (_) { /* Local choice remains effective; do not block purchase. */ }
  }

  static Future<bool> hasConsent() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (p.getBool(_consentKey) != true) return false;
      if (PlatformInfo.isIOS) {
        return await AppTrackingTransparency.trackingAuthorizationStatus ==
            TrackingStatus.authorized;
      }
      return true;
    } catch (_) { return false; }
  }

  static Future<bool> setConsent(bool enabled) async {
    if (enabled && PlatformInfo.isIOS) {
      try {
        var status = await AppTrackingTransparency.trackingAuthorizationStatus;
        if (status == TrackingStatus.notDetermined) {
          status = await AppTrackingTransparency.requestTrackingAuthorization();
        }
        enabled = status == TrackingStatus.authorized;
      } catch (_) { enabled = false; }
    }
    final p = await SharedPreferences.getInstance();
    if (!await p.setBool(_consentKey, enabled)) {
      throw StateError('Não foi possível salvar a preferência.');
    }
    // Ao revogar, a proxima autorizacao cria uma identidade aleatoria nova.
    if (!enabled) await p.remove(_installKey);
    return enabled;
  }

  static String _id([int size = 20]) =>
      List<int>.generate(size, (_) => _random.nextInt(256))
          .map((v) => v.toRadixString(16).padLeft(2, '0')).join();

  static Future<void> track(ApiClient api, String event, {
    Map<String, dynamic> payload = const <String, dynamic>{},
  }) async {
    if (!api.sessionEnabled || !_featureEnabled || !await hasConsent()) return;
    const allowed = {'product_viewed', 'search_performed', 'cart_item_added', 'checkout_started'};
    if (!allowed.contains(event)) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      var install = prefs.getString(_installKey) ?? '';
      if (install.isEmpty) {
        install = _id();
        await prefs.setString(_installKey, install);
      }
      List<dynamic>? extinfo;
      try {
        if (PlatformInfo.isIOS) {
          final app = await PackageInfo.fromPlatform();
          final device = await DeviceInfoPlugin().iosInfo;
          final dispatcher = PlatformDispatcher.instance;
          final view = dispatcher.views.isNotEmpty ? dispatcher.views.first : null;
          // Meta's 16-position i2 array; optional values not collected remain empty.
          // No IDFA, device serial, IDFV, disk usage, carrier or fingerprint is collected.
          extinfo = <dynamic>[
            'i2', app.packageName, app.buildNumber, app.version,
            device.systemVersion, device.utsname.machine,
            dispatcher.locale.toString(), DateTime.now().timeZoneName, '',
            view?.physicalSize.width.round() ?? '',
            view?.physicalSize.height.round() ?? '',
            view?.devicePixelRatio.toString() ?? '', '', '', '', '',
          ];
        } else {
          extinfo = await const MethodChannel('br.com.softsistemas.mobile/meta_device')
              .invokeListMethod<dynamic>('extinfo');
        }
      } catch (_) { /* Server logs missing device info, never fabricates it. */ }
      final valid = extinfo != null && extinfo.length == 16 && extinfo[0] == (PlatformInfo.isIOS ? 'i2' : 'a2') &&
          (extinfo[4]?.toString().trim() ?? '').isNotEmpty;
      if (!await hasConsent() || !_featureEnabled) return;
      await api.post('/metrics/event.php', <String, dynamic>{
        'event': event,
        'payload': <String, dynamic>{
          ...payload,
          'marketing_consent': true,
          'event_id': _id(),
          'install_id': install,
          if (valid) 'extinfo': extinfo,
        },
      }, timeout: const Duration(seconds: 5));
    } catch (_) {
      // Analytics nao deve travar o app nem interferir no checkout.
    }
  }
}
