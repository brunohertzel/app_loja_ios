import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soft_ecommerce_mobile/core/config/mobile_vitrine_config.dart';
import 'package:soft_ecommerce_mobile/core/device/device_service.dart';
import 'package:soft_ecommerce_mobile/core/network/api_client.dart';
import 'package:soft_ecommerce_mobile/core/storage/secure_session_store.dart';
import 'package:soft_ecommerce_mobile/features/cart/cart_controller.dart';
import 'package:soft_ecommerce_mobile/features/store/cart_recommendations.dart';
import 'package:soft_ecommerce_mobile/features/store/store_models.dart';
import 'package:soft_ecommerce_mobile/features/store/store_repository.dart';
import 'customer_care_test.dart' show careTestApp;

const _rules = QuantityRules(customerType: 'B2C', unit: 'UN',
  defaultVisual: 1, defaultReal: 1, step: 1, minimum: 1,
  decimals: 0, hasQuantityVariation: false);
const _coal = StoreProduct(id:'2', name:'Carvão', price:30, unit:'UN',
  quantityRules:_rules, cardPurchase:{'action':'direct','variation_id':0,'multiplier':1});
const _salt = StoreProduct(id:'3', name:'Sal grosso', price:8);
const _unavailable = StoreProduct(id:'4', name:'Indisponível', price:10, available:false);
const _main = StoreProduct(id:'1', name:'Carne', price:50,
  recommendations:[_coal,_coal,_salt,_unavailable,StoreProduct(id:'1', name:'Carne', price:50)]);
const _noRecommendations = StoreProduct(id:'1',name:'Carne',price:50);

class _Repo extends StoreRepository {
  _Repo(SecureSessionStore storage, {MobileVitrineConfig vitrine = const MobileVitrineConfig()})
    : super(ApiClient(store:storage,device:DeviceService(storage)), vitrine:vitrine);
  int reads=0;
  int additions=0;
  @override
  Future<StoreProduct> productForCard(String id) async {
    reads++;
    if (id != _coal.id) throw StateError('Unexpected product $id');
    return _coal;
  }
  @override
  Future<void> trackMarketingEvent(String event, {Map<String,dynamic> payload=const {}}) async {
    if(event=='cart_item_added') additions++;
  }
}

void _add(CartController cart, StoreProduct p) {
  cart.addConfigured(product:p, quantityVisual:1, quantityReal:1,
    selectedVariationIds: const [], numberValues: const {},
    observation:'', observationSummary:'');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('sem relacionados, indisponíveis, repetidos ou já presentes no carrinho', () {
    final cart=CartController();
    final repo=_Repo(SecureSessionStore());
    _add(cart,_coal);
    expect(eligibleCartSuggestions(_noRecommendations,cart,repo,quick:false),isEmpty);
    expect(eligibleCartSuggestions(_main,cart,repo,quick:true).map((p)=>p.id),['3']);
  });
  test('configuração de modal é independente do tipo de vitrine', () {
    final cart=CartController();
    final repo=_Repo(SecureSessionStore(),vitrine:const MobileVitrineConfig({
      'source':'LEGACY','recommendations_enabled':true,'recommendations_quick':false,
      'recommendations_limit':1,
    }));
    expect(eligibleCartSuggestions(_main,cart,repo,quick:true),isEmpty);
    expect(eligibleCartSuggestions(_main,cart,repo,quick:false).single.id,'2');
    repo.vitrine=const MobileVitrineConfig({'source':'CUSTOM','recommendations_enabled':false});
    expect(eligibleCartSuggestions(_main,cart,repo,quick:false),isEmpty);
  });
  testWidgets('sem sugestão não abre modal nem consulta adicional', (tester) async {
    final cart=CartController();final repo=_Repo(SecureSessionStore());
    AfterCartAddition? result;
    await tester.pumpWidget(careTestApp(home:Scaffold(body:Builder(builder:(context) {
      return TextButton(onPressed:() async {
        _add(cart,_noRecommendations);
        result=await showCartRecommendations(context,added:_noRecommendations,
          cart:cart,repository:repo,quick:true);
      },child:const Text('Comprar'));
    }))));
    await tester.tap(find.text('Comprar'));
    await tester.pumpAndSettle();
    expect(result,AfterCartAddition.noSuggestions);
    expect(cart.itemCount,1);
    expect(repo.reads,0);
    expect(find.text('Leve também'),findsNothing);
  });
  testWidgets('Leve também permite adicionar direto dois produtos sem opcionais', (tester) async {
    final cart=CartController();final repo=_Repo(SecureSessionStore());
    const source=StoreProduct(id:'1',name:'Carne',price:50,recommendations:[_coal]);
    await tester.pumpWidget(careTestApp(home:Scaffold(body:Builder(builder:(context) {
      return TextButton(onPressed:() async {
        _add(cart,source);
        await showCartRecommendations(context,added:source,cart:cart,repository:repo,quick:false);
      },child:const Text('Comprar'));
    }))));
    await tester.tap(find.text('Comprar'));
    await tester.pumpAndSettle();
    expect(find.text('Leve também'),findsOneWidget);
    expect(cart.itemCount,1);
    final plus=find.byTooltip('Aumentar quantidade');
    await tester.tap(plus);await tester.pump();
    await tester.tap(plus);await tester.pump();
    await tester.tap(find.text('Adicionar'));await tester.pumpAndSettle();
    expect(cart.items.singleWhere((l)=>l.product.id=='2').quantityReal,2);
    expect(repo.reads,1);expect(repo.additions,1);
    expect(find.text('Carvão'),findsNothing);
    await tester.tap(find.text('Continuar comprando'));await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
  });
}
