import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/localization/localized_widgets.dart';
import '../../core/media/soft_image_cache.dart';
import '../../core/network/api_client.dart';
import '../cart/cart_controller.dart';
import 'store_models.dart';
import 'store_repository.dart';
import 'cart_recommendations.dart';

/// The fresh server plan and existing option/quantity rules must agree.
class VitrinePurchaseSelection {
  const VitrinePurchaseSelection(this.visual,this.real,this.multiplier,this.ids,this.summary);
  final double visual,real;
  final double? multiplier;
  final List<int> ids;
  final String summary;
  static VitrinePurchaseSelection? fromProduct(StoreProduct p,int count) {
    final plan=p.cardPurchase;
    final rules=p.quantityRules;
    if(plan['action']!='direct'||rules==null||count<1||count>999999||
        !p.available||!p.price.isFinite||p.price<=0)return null;
    final id=int.tryParse(plan['variation_id'].toString())??-1;
    final multiplier=numberValue(plan['multiplier'],fallback:-1);
    if(id<0||!multiplier.isFinite||multiplier<=0)return null;
    if(id==0){
      if(p.optionBlocks.isNotEmpty||rules.hasQuantityVariation||multiplier!=1)return null;
      final visual=rules.normalize(count.toDouble());
      if((visual-count).abs()>.00001||calculateCampaign(p,visual).subtotal<.005)return null;
      return VitrinePurchaseSelection(visual,visual,null,const [],'');
    }
    if(p.optionBlocks.length!=1)return null;
    final block=p.optionBlocks.single;
    if(!const {'radio','select'}.contains(block.type)||
        block.options.any((o)=>!o.affectsQuantity||(o.quantityMultiplier??0)<=0))return null;
    final defaults=block.options.where((o)=>o.isDefault).toList();
    final ProductOption? chosen=defaults.length==1?defaults.single:
      (defaults.isEmpty&&block.isRequired&&block.options.length==1?block.options.single:null);
    if(chosen==null||chosen.id!=id||((chosen.quantityMultiplier??0)-multiplier).abs()>.000001)return null;
    final visual=rules.normalize(count.toDouble(),hasMultiplier:true);
    final real=(visual*multiplier*1000).roundToDouble()/1000;
    if(!real.isFinite||real<=0||calculateCampaign(p,real).subtotal<.005)return null;
    final label=chosen.observationText.isEmpty?chosen.name:chosen.observationText;
    return VitrinePurchaseSelection(visual,real,multiplier,[id],block.name+': '+label);
  }
}
class VitrineCardPurchase extends StatefulWidget {
  const VitrineCardPurchase({super.key,required this.product,required this.repository,
    required this.cart,required this.openDetails,this.onAdded});
  final StoreProduct product;
  final StoreRepository repository;
  final CartController cart;
  final Future<bool> Function(double? quantity) openDetails;
  final VoidCallback? onAdded;
  @override State<VitrineCardPurchase> createState()=>_VitrineCardPurchaseState();
}
class _VitrineCardPurchaseState extends State<VitrineCardPurchase>{
  int _count=0;bool _busy=false;
  @override void didUpdateWidget(covariant VitrineCardPurchase oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.product.id!=widget.product.id)_count=0;
  }
  void _change(int delta){if(!_busy)setState(()=>_count=(_count+delta).clamp(0,999999).toInt());}
  Future<void> _submit() async {
    if(_busy||!widget.product.available)return;
    final cfg=widget.repository.vitrine;
    final count=cfg.quantity?_count:1;
    if(count<=0)return;
    setState(()=>_busy=true);
    try{
      if(!await widget.cart.canModify()||!mounted)return;
      final fresh=await widget.repository.productForCard(widget.product.id);
      if(!mounted)return;
      if(!fresh.available||fresh.price<=0){
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:LText('Produto indisponível para venda.')));return;
      }
      final selection=VitrinePurchaseSelection.fromProduct(fresh,count);
      final hint=widget.product.cardPurchase;
      final changedPackage=hint['multiplier']!=null&&
        (numberValue(hint['multiplier'])-numberValue(fresh.cardPurchase['multiplier'])).abs()>.000001;
      final changedVariation=hint['variation_id']!=null&&hint['variation_id'].toString()!=fresh.cardPurchase['variation_id'].toString();
      final changedPrice=(fresh.price-widget.product.price).abs()>.005 ||
        (fresh.fractionPrice != null && widget.product.fractionPrice != null &&
          (fresh.fractionPrice!-widget.product.fractionPrice!).abs()>.005);
      final forceOptions=cfg.flow=='escolher_sempre'&&fresh.optionBlocks.isNotEmpty;
      if(selection==null||changedPackage||changedVariation||changedPrice||forceOptions){
        final added=await widget.openDetails(count.toDouble());
        if(mounted&&added)setState(()=>_count=0);
        return;
      }
      widget.cart.addConfigured(product:fresh,quantityVisual:selection.visual,
        quantityReal:selection.real,quantityMultiplier:selection.multiplier,
        selectedVariationIds:selection.ids,numberValues:const {},
        observation:'',observationSummary:selection.summary);
      unawaited(widget.repository.trackMarketingEvent('cart_item_added',
        payload:{'product_id':int.tryParse(fresh.id)??0,'quantity':selection.real}));
      if(!mounted)return;
      setState(()=>_count=0);
      final result = await showCartRecommendations(context, added: fresh,
        cart: widget.cart, repository: widget.repository, quick: true);
      if (!mounted) return;
      if (result == AfterCartAddition.openCart) {
        widget.repository.openCart?.call();
        return;
      }
      if (result == AfterCartAddition.noSuggestions) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:LText('Produto adicionado ao carrinho.')));
      }
      widget.onAdded?.call();
    }on ApiException catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:LText(e.message)));
    }catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:LText('Não foi possível carregar as opções atuais do produto.')));
    }finally{if(mounted)setState(()=>_busy=false);}
  }
  @override Widget build(BuildContext context){
    final cfg=widget.repository.vitrine;
    if(cfg.hidden||!cfg.quick)return const SizedBox.shrink();
    final scheme=Theme.of(context).colorScheme;
    final info=widget.product.cardPurchase;
    final label=info['action']=='details'?'Escolher opções':'Adicionar';
    final m=numberValue(info['multiplier'],fallback:0);
    final unit=(info['unit']??widget.product.unit??'').toString();
    String? package;
    if(m>0&&unit.isNotEmpty){package=unit.toUpperCase()=='KG'&&m<1
      ?formatQuantity(m*1000,0)+' g':formatQuantity(m,m==m.roundToDouble()?0:3)+' '+unit;}
    final enabled=widget.product.available&&!_busy;
    final round=cfg.selector=='circular'||cfg.selector=='capsula';
    Widget step(IconData icon,String label,int delta,bool active)=>SizedBox(
      width:40,height:40,child:IconButton(
        tooltip:tr(label),onPressed:active?()=>_change(delta):null,
        icon:Icon(icon,size:19),style:IconButton.styleFrom(
          padding:EdgeInsets.zero,
          shape:round?const CircleBorder():RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
          foregroundColor:scheme.onPrimaryContainer,backgroundColor:scheme.primaryContainer,
          disabledBackgroundColor:scheme.surfaceContainerHighest,
        ),
      ));
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(cfg.quantity)...[
        SizedBox(height:18,child:Center(child:LText(package??'Quantidade',maxLines:1,
          overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.labelSmall))),
        Container(decoration:cfg.selector=='capsula'?BoxDecoration(border:Border.all(color:scheme.outlineVariant),
          borderRadius:BorderRadius.circular(24)):null,child:Row(children:[
            step(Icons.remove,'Diminuir quantidade',-1,enabled&&_count>0),
            Expanded(child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:LText('$_count',
              style:const TextStyle(fontWeight:FontWeight.w800,fontSize:15))))),
            step(Icons.add,'Aumentar quantidade',1,enabled&&_count<999999),
          ])),
        const SizedBox(height:4),
      ],
      SizedBox(height:38,child:FilledButton(onPressed:enabled&&(!cfg.quantity||_count>0)?_submit:null,
        style:FilledButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:4)),
        child:_busy?const SizedBox(width:17,height:17,child:CircularProgressIndicator(strokeWidth:2)):
          LText(label,maxLines:1,overflow:TextOverflow.ellipsis,
              style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)))),
    ]);
  }
}
/// Batch-provided galleries only; no per-card API calls. Load the next image
/// when the card is visible, not while offscreen or another route is active.
class VitrineCardPhoto extends StatefulWidget{
  const VitrineCardPhoto({super.key,required this.product,required this.repository,this.cacheWidth=512});
  final StoreProduct product;final StoreRepository repository;final int cacheWidth;
  @override State<VitrineCardPhoto> createState()=>_VitrineCardPhotoState();
}
class _VitrineCardPhotoState extends State<VitrineCardPhoto>{
  Timer? _timer;
  int _index=0, _attempt=0, _revision=0;
  bool _busy=false,_warmed=false;
  List<String> get _urls=>{if(widget.product.imageUrl!=null)widget.product.imageUrl!,
    if(widget.repository.vitrine.rotation)...widget.product.gallery}.toList();
  String _resolve(String raw)=>widget.repository.api.resolvePublicUrl(raw)??raw;
  @override void initState(){super.initState();_start();
    WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted)_warm();});
  }
  @override void didUpdateWidget(covariant VitrineCardPhoto old){
    super.didUpdateWidget(old);
    final changed=old.product.id!=widget.product.id||
      old.product.imageUrl!=widget.product.imageUrl||
      old.product.gallery.join('|')!=widget.product.gallery.join('|');
    if(changed||_index>=_urls.length){
      _revision++;_index=0;_attempt=0;_busy=false;_warmed=false;
    }
    _start();
  }
  bool _visible(){
    if(!mounted||ModalRoute.of(context)?.isCurrent==false||!TickerMode.of(context))return false;
    final box=context.findRenderObject();
    if(box is! RenderBox||!box.hasSize)return false;
    final p=box.localToGlobal(Offset.zero);final view=View.of(context);
    final screen=view.physicalSize / view.devicePixelRatio;
    return p.dy+box.size.height>=0&&p.dy<=screen.height&&p.dx+box.size.width>=0&&p.dx<=screen.width;
  }
  void _warm(){
    if(_warmed||!_visible()||_urls.length<2)return;
    _warmed=true;
    // Disk cache only, at most the configured gallery (no catalog-wide fanout).
    unawaited(SoftImageCache.warmPublicUrls(_urls.skip(1).map(_resolve),maxItems:7));
  }
  Future<void> _advance()async{
    if(_busy||!_visible()||MediaQuery.of(context).disableAnimations)return;
    _warm();
    final list=_urls;if(list.length<2)return;
    final next=(_attempt+1)%list.length;_attempt=next;
    if(next==_index)return;
    final rev=_revision;_busy=true;
    try{
      final url=_resolve(list[next]);
      final ok=await SoftImageCache.ready(context,url,cacheWidth:widget.cacheWidth);
      if(!mounted||!SoftImageCache.canSwapPhoto(decoded:ok,stillVisible:_visible(),revision:rev,currentRevision:_revision))return;
      // Gapless playback retains the previous frame if memory was evicted.
      setState(()=>_index=next);
    }finally{if(mounted&&rev==_revision)_busy=false;}
  }
  void _start(){
    _timer?.cancel();if(_urls.length<2)return;
    _timer=Timer.periodic(Duration(seconds:widget.repository.vitrine.rotationSeconds),(_)=>unawaited(_advance()));
  }
  @override void dispose(){_revision++;_timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context){
    final list=_urls;if(list.isEmpty)return const Icon(Icons.image_outlined);
    final raw=list[_index.clamp(0,list.length-1).toInt()];
    return SoftCachedImage.network(_resolve(raw),key:ValueKey(widget.product.id),
      fit:BoxFit.contain,cacheWidth:widget.cacheWidth,gaplessPlayback:true,
      errorBuilder:(_,__,___)=>const Icon(Icons.image_not_supported_outlined));
  }
}
