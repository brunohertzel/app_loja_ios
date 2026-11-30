import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soft_ecommerce_mobile/features/cart/cart_controller.dart';
import 'package:soft_ecommerce_mobile/features/store/store_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final p = StoreProduct.fromJson({'id':'3875','name':'Músculo','price':39.98,'unit':'KG',
    'option_blocks':[{'id':1,'name':'Porção','required':true,'type':'radio','options':[
      {'id':11,'name':'500 g','affects_quantity':true,'quantity_multiplier':0.5},
      {'id':12,'name':'1 kg','affects_quantity':true,'quantity_multiplier':1.0}]},
      {'id':2,'name':'Corte','required':true,'type':'number','options':[{'id':21,'name':'Espessura','number_min':1}]}]});
  CartLine line(String id, int opt, double multiplier, double qty) => CartLine(lineId:id,product:p,quantityVisual:qty,quantityReal:qty*multiplier,quantityMultiplier:multiplier,selectedVariationIds:[opt],numberValues:{'21':2},observation:'Sem gordura',observationSummary:'Porção',selected:true);
  test('login preserva duas configurações distintas do mesmo produto', () async {
    final c=CartController(); await c.load();
    final local=line('local',11,0.5,3);
    c.addConfigured(product:p,quantityVisual:local.quantityVisual,quantityReal:local.quantityReal,quantityMultiplier:local.quantityMultiplier,selectedVariationIds:local.selectedVariationIds,numberValues:local.numberValues,observation:local.observation,observationSummary:local.observationSummary);
    await c.replaceFromServer([line('server:1',12,1,2).toJson()],mergeLocal:true);
    expect(c.itemCount,2); expect(c.items.where((l)=>l.selectedVariationIds.contains(11)).single.quantityReal,1.5);
    expect(c.items.every((l)=>!c.needsReview(l)),isTrue);
  });
  test('snapshot do servidor mantém opções, peso e quantidade visual', () async {
    final c=CartController(); await c.load();
    await c.replaceFromServer([line('server:5',11,0.5,3).toJson()]);
    expect(c.items.single.quantityVisual,3); expect(c.items.single.quantityReal,1.5);
    expect(c.items.single.numberValues['21'],2); expect(c.items.single.selectedVariationIds,[11]);
    expect(c.checkoutPayload().single['quantity_real'],1.5);
  });
  test('sincronizar novamente não duplica quantidade da mesma configuração', () async {
    final c=CartController(); await c.load(); final item=line('server:1',11,0.5,3);
    await c.replaceFromServer([item.toJson()]);
    await c.replaceFromServer([item.toJson()],mergeLocal:true);
    expect(c.itemCount,1); expect(c.items.single.quantityReal,1.5);
  });
  test('item antigo sem dado obrigatório exige edição', () async {
    final c=CartController(); await c.load();
    final raw=line('server:1',11,0.5,3).toJson()..['selected_variation_ids']=[]..['number_values']={}..['options_saved']=false;
    await c.replaceFromServer([raw]); expect(c.needsReview(c.items.single),isTrue);
  });
  test('contrato de sincronização inclui configuração e seleção', () {
    final item=line('server:1',11,0.5,3)..selected=false;
    final data=item.toServerJson(); expect(data['selected'],false); expect(data['quantity_multiplier'],0.5); expect(data['number_values'],{'21':2.0});
  });
}
