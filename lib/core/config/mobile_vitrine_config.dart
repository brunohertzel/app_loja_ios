class MobileVitrineConfig {
  const MobileVitrineConfig([this.values = const <String, dynamic>{}]);
  final Map<String, dynamic> values;
  factory MobileVitrineConfig.fromJson(dynamic raw) => MobileVitrineConfig(
    raw is Map ? raw.map((k, v) => MapEntry(k.toString(), v)) : const {});
  String _get(String key, String fallback) => values[key]?.toString() ?? fallback;
  bool _bool(String key, bool fallback) => values.containsKey(key)
      ? values[key] == true || values[key] == 1 || values[key] == '1' : fallback;
  bool get legacy => _get('source', 'LEGACY') == 'LEGACY';
  String get purchaseMode => legacy ? 'legacy' : _get('purchase_mode', 'legacy');
  bool get quantity => purchaseMode == 'quantidade';
  bool get quick => quantity || purchaseMode == 'sempre';
  bool get hidden => purchaseMode == 'oculto';
  String get flow => _get('flow', 'escolher_sempre');
  String get cardSize => legacy ? 'grande' : _get('card_size', 'grande');
  bool get filters => legacy || _bool('filters', true);
  String get sort => legacy ? 'PADRAO' : _get('sort', 'PADRAO');
  String get selector => _get('selector', 'circular');
  String get border => _get('border', 'padrao');
  String get priceMode => legacy ? 'INHERIT' : _get('price_mode', 'INHERIT');
  bool get rotation => !legacy && _bool('rotation', false);
  int get rotationSeconds => (int.tryParse(_get('rotation_seconds', '5')) ?? 5).clamp(2, 30).toInt();
  bool showCartRecommendations({required bool quick}) =>
      _bool('recommendations_enabled', true) &&
      (!quick || _bool('recommendations_quick', true));
  int get recommendationLimit => (int.tryParse(_get('recommendations_limit', '4')) ?? 4).clamp(1, 8).toInt();
  bool get showCampaigns => legacy || _get('campaigns','inherit') != 'off';
  bool showUnit(String? unit) {
    final u = (unit ?? '').trim().toUpperCase();
    if (legacy || u.isEmpty) return false;
    final mode = _get('unit_mode', 'nenhuma');
    final selected = values['units'];
    return mode == 'todas' || (mode == 'selecionadas' && selected is List &&
      selected.any((v) => v.toString().trim().toUpperCase() == u));
  }
  double radius(double normal) => switch (border) {
    'retas' => 3.0, 'suaves' => 9.0, 'arredondadas' => 22.0, _ => normal,
  };
  String effectivePriceMode(String mode, double? fraction) {
    if (fraction == null || fraction <= 0) return 'PRECO_CHEIO';
    return const {'PRECO_CHEIO','CHEIO_E_MENOR','PRECO_MENOR'}.contains(priceMode) ? priceMode : mode;
  }
}
