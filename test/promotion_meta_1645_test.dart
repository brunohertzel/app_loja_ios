import 'package:flutter_test/flutter_test.dart';
import 'package:soft_ecommerce_mobile/features/store/store_models.dart';

void main() {
  StoreProduct product(String type, double offer, {double min=1, double paid=0}) => StoreProduct(
    id:'3875', name:'Produto', price:39.98,
    campaign: StoreCampaign(id:1,name:'Campanha',type:type,offerPrice:offer,minimumQuantity:min,paidQuantity:paid),
  );
  test('destaque e oferta zerada mantem o preco base', () {
    for (final p in [product('SIMPLES',0), product('DESTAQUE_PRODUTO',0)]) {
      expect(calculateCampaign(p,0.5).subtotal,closeTo(19.99,0.0001));
      expect(calculateCampaign(p,1).applied,isFalse);
    }
  });
  test('oferta real por KG e porcao', () {
    expect(calculateCampaign(product('SIMPLES',29.98),1.5).subtotal,closeTo(44.97,0.0001));
    expect(calculateCampaign(product('SIMPLES',29.98),1000*0.5).subtotal,closeTo(14990,0.0001));
  });
  test('quantidade minima e leve pague valido', () {
    final p=product('QTDE_MINIMA',29.98,min:2);
    expect(calculateCampaign(p,1).applied,isFalse);
    expect(calculateCampaign(p,2).subtotal,closeTo(59.96,0.0001));
    expect(calculateCampaign(product('LEVE_X_PAGUE_Y',0,min:3,paid:2),4).subtotal,closeTo(119.94,0.0001));
  });
  test('leve pague com quantidade paga zero nunca zera pedido', () {
    expect(calculateCampaign(product('LEVE_X_PAGUE_Y',0,min:3),3).subtotal,closeTo(119.94,0.0001));
    expect(calculateCampaign(product('LEVE_X_PAGUE_Y',0,min:3),3).applied,isFalse);
  });
  test('json com preco invalido e preco normal conhecido', () {
    final p=StoreProduct.fromJson({'id':'1','price':0,'old_price':39.98,'price_display':{'fraction_price':0}});
    expect(p.price,39.98); expect(p.hasOffer,isFalse); expect(p.fractionPrice,isNull);
    expect(StoreProduct.fromJson({'id':'2','price':0}).available,isFalse);
  });
}
