import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soft_ecommerce_mobile/features/store/store_models.dart';
import 'package:soft_ecommerce_mobile/features/store/navigation_labels.dart';

void main() {
  StoreProduct parse(Map<String, dynamic> fields) => StoreProduct.fromJson({'id':'100', 'price':20, ...fields});
  test('prioridade ecommerce, completa, NF e exclusao sem descricao', () {
    expect(parse({'descricao_site':'Ecommerce', 'descricao':'Completa', 'descricao_reduzida':'NF'}).name,'Ecommerce');
    expect(parse({'descricao_ecommerce':' ', 'descricao_completa':' Completa ', 'descricao_nf':'NF'}).name,'Completa');
    expect(parse({'descricao_site':null,'descricao':' ','descricao_reduzida':'NF'}).name,'NF');
    final invalid = parse({'descricao_site':' ', 'descricao':'', 'descricao_reduzida':null, 'name':'Produto 100'});
    expect(invalid.isCatalogVisible,isFalse);
    expect(invalid.available,isFalse);
    expect(parse({'name':'Produto 100'}).isCatalogVisible,isFalse);
    expect(parse({'name':'Produto 100','description':'Frango'}).name,'Frango');
    expect(parse({'name':'Músculo','description':'Músculo'}).name,'Músculo');
    expect(parse({'name':'Músculo','price':0}).isCatalogVisible,isFalse);
  });
  test('serializacao mantem o nome e descarta recomendacoes sem nome', () {
    final p = parse({'descricao_site':'Ecommerce','description':'Outra', 'recommendations':[{'id':'2','price':30,'name':'Produto 2'}]});
    expect(StoreProduct.fromJson(p.toJson()).name,'Ecommerce');
    expect(p.recommendations,isEmpty);
  });
  testWidgets('rotulo cabe ou abrevia conforme largura e escala', (tester) async {
    final wide = fitDepartmentNavigationLabel(width:1000, fullLabel:'Departamentos', shortLabel:'Dptos', style:const TextStyle(), scaler:TextScaler.noScaling, direction:TextDirection.ltr);
    final narrow = fitDepartmentNavigationLabel(width:320, fullLabel:'Departamentos', shortLabel:'Dptos', style:const TextStyle(), scaler:TextScaler.linear(1.3), direction:TextDirection.ltr);
    expect(wide.label,'Departamentos');
    expect(narrow.label,'Dptos');
  });
}
