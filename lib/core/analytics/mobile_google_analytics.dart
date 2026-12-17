import 'dart:async';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/google_ads_config.dart';
import '../config/platform_info.dart';

/// A separate Google opt-in. Existing Meta consent is never treated as Google consent.
/// Native collection defaults to off. The app requests Firebase initialization only when permitted.
/// No personal identifiers, search text, payment information or ad ID requested.
class MobileGoogleAnalytics {
  static const _prefix='soft_google_analytics_consent_v1_';
  static String get _key => _prefix+GeneratedGoogleAdsConfig.appId;
  static bool _enabled=false,_ready=false;
  static FirebaseAnalytics? _analytics;
  static Future<void> _tail=Future<void>.value();
  static final _observer=_GoogleLifecycle();
  static bool _observing=false;
  static bool get featureEnabled=>_enabled;
  static bool get configured=>GeneratedGoogleAdsConfig.appId.isNotEmpty;
  static Future<void> _serial(Future<void> Function() fn){
    final task=_tail.then((_)=>fn());
    _tail=task.catchError((Object _){});
    return task;
  }
  static Future<void> configure(GoogleAdsAppConfig cfg) async {
    _enabled=(PlatformInfo.isAndroid||PlatformInfo.isIOS)&&cfg.matches(GeneratedGoogleAdsConfig.appId);
    _ready=false;
    if((PlatformInfo.isAndroid||PlatformInfo.isIOS)&&!_observing){
      WidgetsBinding.instance.addObserver(_observer);_observing=true;
    }
    await refresh();
  }
  static Future<bool> hasDecision() async {
    if(!configured)return false;
    try{return (await SharedPreferences.getInstance()).containsKey(_key);}catch(_){return false;}
  }
  static Future<bool> hasConsent() async {
    if(!configured)return false;
    try{
      if((await SharedPreferences.getInstance()).getBool(_key)!=true)return false;
      if(PlatformInfo.isIOS)return await AppTrackingTransparency.trackingAuthorizationStatus==TrackingStatus.authorized;
      return PlatformInfo.isAndroid;
    }catch(_){return false;}
  }
  static Future<bool> setConsent(bool enabled) async {
    if(!configured)return false;
    // Stop application events immediately, before any asynchronous native calls.
    if(!enabled)_ready=false;
    var accepted=enabled&&_enabled;
    if(accepted&&PlatformInfo.isIOS){
      try{
        var s=await AppTrackingTransparency.trackingAuthorizationStatus;
        if(s==TrackingStatus.notDetermined)s=await AppTrackingTransparency.requestTrackingAuthorization();
        accepted=s==TrackingStatus.authorized;
      }catch(_){accepted=false;}
    }
    try{
      final p=await SharedPreferences.getInstance();
      if(!await p.setBool(_key,accepted))throw StateError('Consentimento não salvo.');
      await refresh(reset:!accepted);
      return accepted;
    }catch(_){_ready=false;await _disable();return false;}
  }
  static Future<void> _disable({bool reset=false}) async {
    _ready=false;
    final a=_analytics;
    if(a==null)return;
    try{await a.setAnalyticsCollectionEnabled(false);}catch(_){}
    try{await a.setConsent(analyticsStorageConsentGranted:false,adStorageConsentGranted:false,
      adUserDataConsentGranted:false,adPersonalizationSignalsConsentGranted:false);}catch(_){}
    if(reset){try{await a.resetAnalyticsData();}catch(_){}}
  }
  static Future<void> refresh({bool reset=false}) => _serial(()async{
    try{
      if(!_enabled||!await hasConsent()){await _disable(reset:reset);return;}
      final pkg=(await PackageInfo.fromPlatform()).packageName;
      if(pkg!=GeneratedGoogleAdsConfig.packageId){await _disable();return;}
      if(_analytics==null){
        final options=FirebaseOptions(apiKey:GeneratedGoogleAdsConfig.apiKey,
          appId:GeneratedGoogleAdsConfig.appId, messagingSenderId:GeneratedGoogleAdsConfig.senderId,
          projectId:GeneratedGoogleAdsConfig.projectId,
          iosBundleId:PlatformInfo.isIOS?pkg:null);
        final app=await Firebase.initializeApp(options:options);
        if(app.options.appId!=GeneratedGoogleAdsConfig.appId){await _disable();return;}
        _analytics=FirebaseAnalytics.instance;
        await _analytics!.setAnalyticsCollectionEnabled(false);
      }
      if(!_enabled||!await hasConsent()){await _disable();return;}
      final a=_analytics!;
      // Measurement with consent; no personalized ads and no advertising storage.
      await a.setConsent(analyticsStorageConsentGranted:true,adStorageConsentGranted:false,
        adUserDataConsentGranted:true,adPersonalizationSignalsConsentGranted:false);
      if(!_enabled||!await hasConsent()){await _disable();return;}
      await a.setAnalyticsCollectionEnabled(true);
      _ready=true;
    }catch(_){await _disable();}
  });
  static double? validValue(dynamic raw){
    final n=raw is num?raw.toDouble():double.tryParse(raw?.toString()??'');
    return n!=null&&n.isFinite&&n>=0?n:null;
  }
  static String? validId(dynamic raw){
    final s=raw?.toString()??'';
    return RegExp(r'^[1-9][0-9]{0,18}$').hasMatch(s)?s:null;
  }
  static Future<void> track(String event,{Map<String,dynamic> payload=const {}})async{
    if(!_enabled||!_ready)return;
    await _serial(()async{
      try{
        final a=_analytics;
        if(a==null||!_enabled||!_ready||!await hasConsent())return;
        final id=validId(payload['product_id']);final value=validValue(payload['value']);
        final items=id==null?null:[AnalyticsEventItem(itemId:id)];
        if(event=='product_viewed'&&items!=null){
          await a.logViewItem(items:items,value:value,currency:value==null?null:'BRL');
        }else if(event=='cart_item_added'&&items!=null){
          final qty=validValue(payload['quantity']);
          await a.logAddToCart(items:items,value:value,currency:value==null?null:'BRL',
            parameters:{if(qty!=null)'quantity_real':qty});
        }else if(event=='checkout_started'){
          await a.logBeginCheckout(value:value,currency:value==null?null:'BRL');
        }else if(event=='registration_completed'){
          await a.logSignUp(signUpMethod:payload['method']=='google'?'google':'email');
        }else if(event=='order_created'){
          final order=validId(payload['order_id']);
          if(order==null||value==null)return;
          // Order created is NOT payment captured. Persist a bounded local deduplication list.
          final p=await SharedPreferences.getInstance();
          final key='soft_google_orders_v1_'+GeneratedGoogleAdsConfig.appId;
          final sent=p.getStringList(key)??<String>[];
          if(sent.contains(order))return;
          if(!_enabled||!_ready||!await hasConsent())return;
          await a.logEvent(name:'order_created',parameters:{'transaction_id':order,'currency':'BRL','value':value});
          sent.add(order);if(sent.length>500)sent.removeRange(0,sent.length-500);
          await p.setStringList(key,sent);
        }
      }catch(_){/* Analytics cannot prevent registration, shopping or checkout. */}
    });
  }
}
class _GoogleLifecycle with WidgetsBindingObserver {
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    if(state==AppLifecycleState.resumed)unawaited(MobileGoogleAnalytics.refresh());
  }
}
