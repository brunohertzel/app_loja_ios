import 'package:flutter/material.dart';
import 'mobile_google_analytics.dart';
import '../localization/localized_widgets.dart';

Future<void> offerGoogleConsent(BuildContext context) async {
  if(!MobileGoogleAnalytics.featureEnabled||await MobileGoogleAnalytics.hasDecision()||!context.mounted)return;
  if(ModalRoute.of(context)?.isCurrent==false)return;
  final accepted=await showDialog<bool>(context:context,builder:(dialog)=>AlertDialog(
    scrollable: true,
    title:const LText('Medição de campanhas Google'),
    content:const LText('Opcional: permitir ao Google Analytics medir eventos de navegação, carrinho e pedidos. Não é necessário autorizar para navegar ou comprar. Você pode alterar em Configurações e Privacidade.'),
    actions:[
      TextButton(onPressed:()=>Navigator.pop(dialog,false),child:const LText('Não permitir')),
      FilledButton(onPressed:()=>Navigator.pop(dialog,true),child:const LText('Permitir')),
    ]));
  await MobileGoogleAnalytics.setConsent(accepted==true);
}
class GoogleConsentTile extends StatefulWidget {
  const GoogleConsentTile({super.key});
  @override State<GoogleConsentTile> createState()=>_GoogleConsentTileState();
}
class _GoogleConsentTileState extends State<GoogleConsentTile>{
  bool _allowed=false,_loading=true;
  @override void initState(){super.initState();_load();}
  Future<void> _load()async{
    final v=await MobileGoogleAnalytics.hasConsent();
    if(mounted)setState((){_allowed=v;_loading=false;});
  }
  Future<void> _change(bool value)async{
    setState(()=>_loading=true);
    final v=await MobileGoogleAnalytics.setConsent(value);
    if(mounted)setState((){_allowed=v;_loading=false;});
  }
  @override Widget build(BuildContext context){
    if(!MobileGoogleAnalytics.configured)return const SizedBox.shrink();
    return Card(child:SwitchListTile(
      secondary:const Icon(Icons.insights_outlined),
      title:const LText('Medição de campanhas Google'),
      subtitle:MobileGoogleAnalytics.featureEnabled
        ?const LText('Opcional. Permite medir navegação, carrinho e pedidos. Você pode desligar quando quiser.')
        :const LText('Medição desativada pela loja.'),
      value:_allowed,
      onChanged:_loading||(!MobileGoogleAnalytics.featureEnabled&&!_allowed)?null:_change,
    ));
  }
}
