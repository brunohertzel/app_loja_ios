import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/localization/localized_widgets.dart';
import '../../core/media/soft_image_cache.dart';
import '../cart/cart_controller.dart';
import 'store_models.dart';
import 'store_repository.dart';
import 'product_detail_page.dart';
import 'vitrine_card_purchase.dart';

enum AfterCartAddition { noSuggestions, continueShopping, openCart }

/// Only the server's configured suggestions, never random substitutes.
/// The cart has already been updated when this is called.
List<StoreProduct> eligibleCartSuggestions(StoreProduct added, CartController cart,
    StoreRepository repository, {required bool quick}) {
  final cfg = repository.vitrine;
  if (!cfg.showCartRecommendations(quick: quick)) return const [];
  final seen = <String>{added.id};
  return added.recommendations.where((p) =>
      p.id.isNotEmpty && p.isCatalogVisible && p.available &&
      !cart.containsProduct(p.id) && seen.add(p.id))
      .take(cfg.recommendationLimit).toList(growable: false);
}

Future<AfterCartAddition> showCartRecommendations(BuildContext context, {
  required StoreProduct added, required CartController cart,
  required StoreRepository repository, required bool quick,
}) async {
  final products = eligibleCartSuggestions(added, cart, repository, quick: quick);
  if (products.isEmpty || !context.mounted) return AfterCartAddition.noSuggestions;
  return await showModalBottomSheet<AfterCartAddition>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => _CartRecommendationsSheet(
      products: products, cart: cart, repository: repository),
  ) ?? AfterCartAddition.continueShopping;
}

String _money(double value) => 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';

class _CartRecommendationsSheet extends StatefulWidget {
  const _CartRecommendationsSheet({required this.products, required this.cart,
    required this.repository});
  final List<StoreProduct> products;
  final CartController cart;
  final StoreRepository repository;
  @override
  State<_CartRecommendationsSheet> createState() => _CartRecommendationsSheetState();
}

class _CartRecommendationsSheetState extends State<_CartRecommendationsSheet> {
  final Map<String, int> _counts = {};
  String? _busyId;
  String? _notice;
  Future<void> _add(StoreProduct item) async {
    final count = _counts[item.id] ?? 0;
    if (_busyId != null || count < 1 || widget.cart.containsProduct(item.id)) return;
    setState(() { _busyId = item.id; _notice = null; });
    try {
      if (!await widget.cart.canModify() || !mounted) return;
      final fresh = await widget.repository.productForCard(item.id);
      if (!mounted || widget.cart.containsProduct(item.id)) return;
      if (!fresh.isCatalogVisible || !fresh.available) {
        setState(() => _notice = 'Produto indisponível para venda.');
        return;
      }
      // All selectable options are confirmed in the detail page. Never infer
      // a package from its advertised price or skip required options.
      final selection = fresh.optionBlocks.isEmpty
          ? VitrinePurchaseSelection.fromProduct(fresh, count) : null;
      final priceChanged = (fresh.price-item.price).abs() > .005 ||
          fresh.fractionPrice != item.fractionPrice;
      if (selection == null || priceChanged) {
        final added = await Navigator.of(context).push<bool>(MaterialPageRoute(
          builder: (_) => ProductDetailPage(product: fresh,
            repository: widget.repository, cart: widget.cart,
            initialQuantity: count.toDouble(), showPostAddSuggestions: false)));
        if (mounted && added == true) {
          setState(() { _counts.remove(item.id); _notice = 'Produto adicionado ao carrinho.'; });
        }
        return;
      }
      widget.cart.addConfigured(product: fresh, quantityVisual: selection.visual,
        quantityReal: selection.real, quantityMultiplier: selection.multiplier,
        selectedVariationIds: selection.ids, numberValues: const {},
        observation: '', observationSummary: selection.summary);
      if (!widget.cart.containsProduct(fresh.id)) return;
      unawaited(widget.repository.trackMarketingEvent('cart_item_added',
        payload: {'product_id': int.tryParse(fresh.id) ?? 0, 'quantity': selection.real}));
      if (mounted) setState(() { _counts.remove(item.id); _notice = 'Produto adicionado ao carrinho.'; });
    } catch (_) {
      if (mounted) setState(() => _notice = 'Não foi possível carregar as opções atuais do produto.');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Widget _item(StoreProduct p) {
    final scheme = Theme.of(context).colorScheme;
    final count = _counts[p.id] ?? 0;
    final url = widget.repository.api.resolvePublicUrl(p.imageUrl);
    final mode = widget.repository.vitrine.effectivePriceMode(p.priceDisplayMode, p.fractionPrice);
    final fractional = mode != 'PRECO_CHEIO' && p.fractionPrice != null;
    final plan = p.cardPurchase;
    final options = plan['action'] != 'direct' || numberValue(plan['variation_id']) > 0;
    final active = _busyId == null;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 72, height: 72, child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ColoredBox(color: scheme.surfaceContainerHighest,
                child: url == null || url.isEmpty
                    ? const Icon(Icons.image_outlined)
                    : SoftCachedImage.network(url, fit: BoxFit.contain, cacheWidth: 240,
                        errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported_outlined))))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              LText(p.name, translate: false, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (fractional && mode == 'CHEIO_E_MENOR')
                LText('Preço cheio: ${_money(p.price)}', style: Theme.of(context).textTheme.bodySmall),
              LText(_money(fractional ? p.fractionPrice! : p.price),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: scheme.primary)),
              if (fractional && (p.fractionLabel ?? '').isNotEmpty)
                LText(p.fractionLabel!, translate: false, style: Theme.of(context).textTheme.bodySmall)
              else if ((p.unit ?? '').isNotEmpty)
                LText(p.unit!, translate: false, style: Theme.of(context).textTheme.bodySmall),
            ])),
          ]),
          const SizedBox(height: 8),
          Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8, spacing: 8, children: [
              Container(decoration: BoxDecoration(border: Border.all(color: scheme.outlineVariant),
                  borderRadius: BorderRadius.circular(28)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(tooltip: tr('Diminuir quantidade'),
                    onPressed: active && count > 0 ? () => setState(() => _counts[p.id] = count-1) : null,
                    icon: const Icon(Icons.remove)),
                  SizedBox(width: 44, child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text('$count')))),
                  IconButton(tooltip: tr('Aumentar quantidade'),
                    onPressed: active && count < 999999 ? () => setState(() => _counts[p.id] = count+1) : null,
                    icon: const Icon(Icons.add)),
                ])),
              FilledButton(onPressed: active && count > 0 ? () => _add(p) : null,
                child: _busyId == p.id
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : LText(options ? 'Escolher opções' : 'Adicionar')),
            ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(top: false, child: FractionallySizedBox(
      heightFactor: .88,
      child: AnimatedBuilder(animation: widget.cart, builder: (context, _) {
        final items = widget.products.where((p) => !widget.cart.containsProduct(p.id)).toList();
        return Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: ListView(children: [
              Row(children: [
                Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                const Expanded(child: LText('Produto adicionado ao carrinho.',
                    style: TextStyle(fontWeight: FontWeight.w700))),
              ]),
              const SizedBox(height: 12),
              if (items.isNotEmpty) ...[
                LText('Leve também', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ...items.map(_item),
              ],
              if (_notice != null) Padding(padding: const EdgeInsets.all(8), child: LText(_notice!)),
            ])),
            if (widget.repository.openCart != null)
              FilledButton(onPressed: _busyId != null ? null : () => Navigator.of(context).pop(AfterCartAddition.openCart),
                child: const LText('Ir para o carrinho')),
            TextButton(onPressed: () => Navigator.of(context).pop(AfterCartAddition.continueShopping),
              child: const LText('Continuar comprando')),
          ]));
      }),
    ));
  }
}
