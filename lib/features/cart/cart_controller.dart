import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../store/store_models.dart';

class CartLine {
  CartLine({
    required this.lineId,
    required this.product,
    required this.quantityVisual,
    required this.quantityReal,
    this.quantityMultiplier,
    this.selectedVariationIds = const <int>[],
    this.numberValues = const <String, double>{},
    this.observation = '',
    this.observationSummary = '',
    this.selected = true,
    this.optionsSaved = true,
  });

  final String lineId;
  final StoreProduct product;
  double quantityVisual;
  double quantityReal;
  final double? quantityMultiplier;
  final List<int> selectedVariationIds;
  final Map<String, double> numberValues;
  final String observation;
  final String observationSummary;
  bool selected;
  final bool optionsSaved;

  CampaignPriceResult get pricing => calculateCampaign(product, quantityReal);
  double get subtotal => pricing.subtotal;

  Map<String, dynamic> toJson() => {
        'line_id': lineId,
        'product': product.toJson(),
        'quantity_visual': quantityVisual,
        'quantity_real': quantityReal,
        'quantity_multiplier': quantityMultiplier,
        'selected_variation_ids': selectedVariationIds,
        'number_values': numberValues,
        'observation': observation,
        'observation_summary': observationSummary,
        'selected': selected,
        'options_saved': optionsSaved,
      };

  factory CartLine.fromJson(Map<String, dynamic> json) {
    final product = StoreProduct.fromJson(mapValue(json['product']));
    final numberValues = <String, double>{};
    final rawNumbers = json['number_values'];
    if (rawNumbers is Map) {
      rawNumbers.forEach((key, value) {
        numberValues[key.toString()] = numberValue(value);
      });
    }
    final ids = <int>[];
    final rawIds = json['selected_variation_ids'];
    if (rawIds is List) {
      for (final value in rawIds) {
        final id = int.tryParse(value.toString());
        if (id != null && id > 0) ids.add(id);
      }
    }
    return CartLine(
      lineId: stringValue(json['line_id'], fallback: product.id),
      product: product,
      quantityVisual: numberValue(json['quantity_visual'], fallback: 1),
      quantityReal: numberValue(json['quantity_real'], fallback: 1),
      quantityMultiplier: json['quantity_multiplier'] == null
          ? null
          : numberValue(json['quantity_multiplier']),
      selectedVariationIds: ids,
      numberValues: numberValues,
      observation: stringValue(json['observation']),
      observationSummary: stringValue(json['observation_summary']),
      selected: boolValue(json['selected'], fallback: true),
      optionsSaved: boolValue(json['options_saved'], fallback: ids.isNotEmpty || numberValues.isNotEmpty || !stringValue(json['line_id']).startsWith('server:')),
    );
  }

  Map<String, dynamic> toCheckoutJson() => {
        'product_id': int.tryParse(product.id) ?? product.id,
        'quantity_visual': quantityVisual,
        'quantity_real': quantityReal,
        'selected_variation_ids': selectedVariationIds,
        'number_values': numberValues,
        'observation': observation,
      };

  Map<String, dynamic> toServerJson() => {
        'product_id': int.tryParse(product.id) ?? product.id,
        'quantity_real': quantityReal,
        'quantity_visual': quantityVisual,
        'selected_variation_ids': selectedVariationIds,
        'number_values': numberValues,
        'observation': observation,
        'observation_summary': observationSummary,
        'quantity_multiplier': quantityMultiplier,
        'selected': selected,
        'options_saved': optionsSaved,
      };
}

class CartController extends ChangeNotifier {
  static const _storageKey = 'soft_mobile_cart_v2';
  final Map<String, CartLine> _items = <String, CartLine>{};
  bool _loaded = false;
  Future<bool> Function()? authorizeModification;
  Future<bool> canModify() async => authorizeModification == null
      ? true : await authorizeModification!();
  String? ownerId;
  bool pendingSync = false;
  int revision = 0;

  void _changed() {
    pendingSync = true;
    revision++;
    notifyListeners();
    _persist();
  }

  Future<void> markSynced(String account, int syncedRevision) async {
    ownerId = account;
    if (revision == syncedRevision) pendingSync = false;
    await _persist();
  }

  Future<void> discardLocalAccount() async {
    _items.clear();
    ownerId = null;
    pendingSync = false;
    revision++;
    await _persist();
    // No notify: clearing the local snapshot must never delete the server cart.
  }


  List<CartLine> get items => _items.values.toList(growable: false);
  List<CartLine> get selectedItems =>
      _items.values.where((line) => line.selected).toList(growable: false);
  int get itemCount => _items.length;
  bool containsProduct(String productId) =>
      _items.values.any((line) => line.product.id == productId);
  int get selectedItemCount => selectedItems.length;
  double get total =>
      _items.values.fold<double>(0.0, (sum, line) => sum + line.subtotal);
  double get selectedTotal =>
      selectedItems.fold<double>(0.0, (sum, line) => sum + line.subtotal);
  bool get allSelected =>
      _items.isNotEmpty && _items.values.every((line) => line.selected);
  bool get isLoaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final stored = jsonDecode(raw);
        final decoded = stored is Map ? stored['items'] : stored;
        if (stored is Map) {
          ownerId = stored['owner']?.toString();
          pendingSync = stored['pending'] == true;
        } else {
          pendingSync = decoded is List && decoded.isNotEmpty;
        }
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final line = CartLine.fromJson(
                item.map((k, v) => MapEntry(k.toString(), v)),
              );
              if (line.lineId.isNotEmpty && line.product.id.isNotEmpty)
                _items[line.lineId] = line;
            }
          }
        }
      }
    } catch (_) {
      _items.clear();
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode({'owner': ownerId, 'pending': pendingSync, 'items': _items.values.map((e) => e.toJson()).toList()}),
      );
    } catch (_) {}
  }

  String _configurationKey(CartLine line) => buildLineId(
    product: line.product, selectedVariationIds: line.selectedVariationIds,
    numberValues: line.numberValues, observation: line.observation);

  Future<void> replaceFromServer(List<Map<String, dynamic>> rawItems,
      {bool mergeLocal = false}) async {
    final previous = _items.values.toList(growable: false);
    final server = <String, CartLine>{};
    final usedPrevious = <String>{};
    for (final raw in rawItems) {
      final incoming = CartLine.fromJson(raw);
      if (incoming.product.id.isEmpty) continue;
      final signature = _configurationKey(incoming);
      final matches = previous.where((candidate) {
        if (usedPrevious.contains(candidate.lineId)) return false;
        if (candidate.lineId == incoming.lineId) return true;
        if (incoming.optionsSaved) return _configurationKey(candidate) == signature;
        // Carrinho anterior a 1.14.11: so reaproveita uma configuracao inequivoca.
        return candidate.product.id == incoming.product.id &&
            (candidate.observation.trim() == incoming.observation.trim() ||
             candidate.observationSummary.trim() == incoming.observation.trim()) &&
            (candidate.quantityReal - incoming.quantityReal).abs() < .00051;
      }).toList();
      final existing = matches.length == 1 ? matches.single : null;
      if (existing != null) usedPrevious.add(existing.lineId);
      final source = incoming.optionsSaved ? incoming : (existing ?? incoming);
      // Quando o visitante ja tem o mesmo item no servidor, mantem a maior
      // quantidade para nao duplicar em login repetido/rede interrompida.
      final real = mergeLocal && existing != null && existing.quantityReal > incoming.quantityReal
          ? existing.quantityReal : incoming.quantityReal;
      final mult = source.quantityMultiplier;
      final key = existing?.lineId ?? incoming.lineId;
      server[key] = CartLine(
        lineId: key, product: incoming.product,
        quantityVisual: mult != null && mult > 0 ? real / mult : real,
        quantityReal: real, quantityMultiplier: mult,
        selectedVariationIds: source.selectedVariationIds,
        numberValues: source.numberValues,
        observation: source.observation,
        observationSummary: source.observationSummary,
        selected: existing?.selected ?? incoming.selected,
        optionsSaved: source.optionsSaved,
      );
    }
    if (mergeLocal) {
      pendingSync = true;
      for (final local in previous) {
        if (!usedPrevious.contains(local.lineId)) server.putIfAbsent(local.lineId, () => local);
      }
    }
    _items..clear()..addAll(server);
    _loaded = true;
    notifyListeners();
    await _persist();
  }

  bool needsReview(CartLine line) {
    final allowed = line.product.optionBlocks.expand((b) => b.options).toList();
    if (line.selectedVariationIds.any((id) => !allowed.any((o) => o.id == id))) return true;
    double? currentMultiplier;
    for (final option in allowed) {
      if (line.selectedVariationIds.contains(option.id) && option.affectsQuantity && (option.quantityMultiplier ?? 0) > 0) currentMultiplier = option.quantityMultiplier;
    }
    if (currentMultiplier != null && (line.quantityVisual * currentMultiplier - line.quantityReal).abs() > .00051) return true;
    for (final block in line.product.optionBlocks) {
      if (!block.isRequired) continue;
      if (block.type == 'number') {
        if (block.options.any((o) {
          final n = line.numberValues['${o.id}'];
          return n == null || !n.isFinite || (o.numberMin != null && n < o.numberMin!) || (o.numberMax != null && n > o.numberMax!);
        })) return true;
      } else if (!block.options.any((o) => line.selectedVariationIds.contains(o.id))) {
        return true;
      }
    }
    return false;
  }

  List<Map<String, dynamic>> serverPayload() =>
      items.map((line) => line.toServerJson()).toList(growable: false);

  String buildLineId({
    required StoreProduct product,
    required List<int> selectedVariationIds,
    required Map<String, double> numberValues,
    required String observation,
  }) {
    final ids = [...selectedVariationIds]..sort();
    final keys = numberValues.keys.toList()..sort();
    final numbers = keys.map((k) => '$k=${numberValues[k]}').join('&');
    return '${product.id}|${ids.join(',')}|$numbers|${observation.trim()}';
  }

  void addConfigured({
    required StoreProduct product,
    required double quantityVisual,
    required double quantityReal,
    required List<int> selectedVariationIds,
    required Map<String, double> numberValues,
    required String observation,
    required String observationSummary,
    double? quantityMultiplier,
  }) {
    if (!product.hasValidDescription || !product.available || product.price <= 0 || !quantityReal.isFinite || quantityReal <= 0 || calculateCampaign(product, quantityReal).subtotal < 0.005) return;
    final lineId = buildLineId(
      product: product,
      selectedVariationIds: selectedVariationIds,
      numberValues: numberValues,
      observation: observation,
    );
    CartLine? current = _items[lineId];
    if (current == null) {
      for (final line in _items.values) {
        if (line.optionsSaved && _configurationKey(line) == lineId) { current = line; break; }
      }
    }
    if (current == null) {
      _items[lineId] = CartLine(
        lineId: lineId,
        product: product,
        quantityVisual: quantityVisual,
        quantityReal: quantityReal,
        quantityMultiplier: quantityMultiplier,
        selectedVariationIds: [...selectedVariationIds],
        numberValues: {...numberValues},
        observation: observation,
        observationSummary: observationSummary,
        selected: true,
      );
    } else {
      current.quantityVisual += quantityVisual;
      current.quantityReal += quantityReal;
      current.selected = true;
    }
    _changed();
  }

  /// Atualiza uma linha existente sem incrementar sua quantidade antiga.
  /// Mantem a linha original ate a validacao do configurador ser concluida.
  bool updateConfigured({
    required String originalLineId,
    required StoreProduct product,
    required double quantityVisual,
    required double quantityReal,
    required List<int> selectedVariationIds,
    required Map<String, double> numberValues,
    required String observation,
    required String observationSummary,
    double? quantityMultiplier,
  }) {
    final old = _items[originalLineId];
    if (old == null || old.product.id != product.id || !product.hasValidDescription || !product.available || product.price <= 0 || !quantityReal.isFinite || quantityReal <= 0 || calculateCampaign(product, quantityReal).subtotal < 0.005) {
      return false;
    }
    final newId = buildLineId(
      product: product,
      selectedVariationIds: selectedVariationIds,
      numberValues: numberValues,
      observation: observation,
    );
    CartLine? target = _items[newId];
    if (target == null || target.lineId == originalLineId) {
      for (final line in _items.values) {
        if (line.lineId != originalLineId && line.optionsSaved && _configurationKey(line) == newId) { target = line; break; }
      }
    }
    final originalSelected = old.selected;
    // Se a nova configuracao ja existe, agrega apenas as quantidades novas,
    // sem duplicar o lançamento anterior nem descartar uma das selecoes.
    if (target != null && target.lineId != originalLineId) {
      target.quantityVisual += quantityVisual;
      target.quantityReal += quantityReal;
      target.selected = target.selected || originalSelected;
      _items.remove(originalLineId);
    } else {
      _items.remove(originalLineId);
      _items[newId] = CartLine(
        lineId: newId,
        product: product,
        quantityVisual: quantityVisual,
        quantityReal: quantityReal,
        quantityMultiplier: quantityMultiplier,
        selectedVariationIds: [...selectedVariationIds],
        numberValues: {...numberValues},
        observation: observation,
        observationSummary: observationSummary,
        selected: originalSelected,
      );
    }
    _changed();
    return true;
  }

  void setVisualQuantity(String lineId, double visual) {
    final line = _items[lineId];
    if (line == null) return;
    final rules = line.product.quantityRules ??
        const QuantityRules(
            customerType: 'B2C',
            unit: 'UN',
            defaultVisual: 1,
            defaultReal: 1,
            step: 1,
            minimum: 1,
            decimals: 0,
            hasQuantityVariation: false);
    final multiplier = line.quantityMultiplier;
    final normalized = rules.normalize(visual,
        hasMultiplier: multiplier != null && multiplier > 0);
    line.quantityReal = normalized * (multiplier ?? 1);
    line.quantityVisual = normalized;
    _changed();
  }

  void increment(String lineId, double direction) {
    final line = _items[lineId];
    if (line == null) return;
    // Exatamente como a loja web: botão +/- altera 1 unidade visual.
    setVisualQuantity(lineId, line.quantityVisual + direction);
  }

  void toggleSelected(String lineId, bool value) {
    final line = _items[lineId];
    if (line == null) return;
    line.selected = value;
    _changed();
  }

  void toggleAll(bool value) {
    for (final line in _items.values) {
      line.selected = value;
    }
    _changed();
  }

  void remove(String lineId) {
    _items.remove(lineId);
    _changed();
  }

  Future<void> removeSelected() async {
    final selectedIds = _items.values
        .where((line) => line.selected)
        .map((line) => line.lineId)
        .toList(growable: false);
    for (final id in selectedIds) {
      _items.remove(id);
    }
    _changed();
    await _persist();
  }

  Future<void> clear() async {
    _items.clear();
    _changed();
    await _persist();
  }

  List<Map<String, dynamic>> checkoutPayload() => selectedItems
      .map((line) => line.toCheckoutJson())
      .toList(growable: false);
}
