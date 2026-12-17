import 'package:flutter_test/flutter_test.dart';
import 'package:soft_ecommerce_mobile/core/config/mobile_vitrine_config.dart';
import 'package:soft_ecommerce_mobile/features/store/store_models.dart';
import 'package:soft_ecommerce_mobile/features/store/vitrine_card_purchase.dart';

const rules = QuantityRules(customerType: 'B2C', unit: 'KG',
    defaultVisual: 1, defaultReal: 0.5, step: 1, minimum: 1,
    decimals: 3, hasQuantityVariation: true);
const unitRules = QuantityRules(customerType: 'B2C', unit: 'UN',
    defaultVisual: 1, defaultReal: 1, step: 1, minimum: 1,
    decimals: 0, hasQuantityVariation: false);
const block = ProductOptionBlock(id: 1, name: 'Embalagem',
    type: 'radio', isRequired: true, options: [
      ProductOption(id: 10, name: '500g', observationText: '500g',
          affectsQuantity: true, quantityMultiplier: .5, isDefault: true),
      ProductOption(id: 20, name: '1kg', observationText: '1kg',
          affectsQuantity: true, quantityMultiplier: 1),
    ]);
const packaged = StoreProduct(id:'1', name:'Carne', price:50, unit:'KG',
    quantityRules:rules, optionBlocks:[block],
    cardPurchase:{'action':'direct','variation_id':10,'multiplier':.5});
void main() {
  test('bootstrap antigo preserva o comportamento', () {
    const cfg = MobileVitrineConfig();
    expect(cfg.legacy, isTrue);
    expect(cfg.quick, isFalse);
    expect(cfg.showUnit('KG'), isFalse);
  });
  test('configuração independente e preço por embalagem', () {
    final cfg = MobileVitrineConfig.fromJson({'source':'CUSTOM',
       'purchase_mode':'quantidade','unit_mode':'selecionadas','units':['KG'],
       'price_mode':'CHEIO_E_MENOR','filters':false});
    expect(cfg.quantity, isTrue);
    expect(cfg.showUnit('kg'), isTrue);
    expect(cfg.showUnit('UN'), isFalse);
    expect(cfg.filters, isFalse);
    expect(cfg.effectivePriceMode('PRECO_CHEIO',25),'CHEIO_E_MENOR');
    expect(cfg.effectivePriceMode('PRECO_CHEIO',null),'PRECO_CHEIO');
  });
  test('sem opcionais vai direto', () {
    const p = StoreProduct(id:'2',name:'Carvão',price:30,unit:'UN',
      quantityRules:unitRules,cardPurchase:{'action':'direct','variation_id':0,'multiplier':1});
    final select=VitrinePurchaseSelection.fromProduct(p,3)!;
    expect(select.real,3);
    expect(select.ids,isEmpty);
  });
  test('500g preserva a contagem de embalagens', () {
    final select=VitrinePurchaseSelection.fromProduct(packaged,3)!;
    expect(select.visual,3);
    expect(select.real,1.5);
    expect(select.ids,[10]);
    expect(VitrinePurchaseSelection.fromProduct(packaged,1000)!.real,500);
  });
  test('sem plano explícito ou com opcionais não validados abre detalhe', () {
    const p=StoreProduct(id:'1',name:'Carne',price:50,unit:'KG',
      quantityRules:rules,optionBlocks:[block]);
    expect(VitrinePurchaseSelection.fromProduct(p,3),isNull);
    const p2=StoreProduct(id:'1',name:'Carne',price:50,unit:'KG',
      quantityRules:rules,optionBlocks:[block],cardPurchase:{'action':'direct','variation_id':20,'multiplier':1});
    expect(VitrinePurchaseSelection.fromProduct(p2,3),isNull);
    expect(VitrinePurchaseSelection.fromProduct(packaged,0),isNull);
  });
}
