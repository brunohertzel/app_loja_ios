import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soft_ecommerce_mobile/core/device/device_service.dart';
import 'package:soft_ecommerce_mobile/core/models/bootstrap_config.dart';
import 'package:soft_ecommerce_mobile/core/network/api_client.dart';
import 'package:soft_ecommerce_mobile/core/storage/secure_session_store.dart';
import 'package:soft_ecommerce_mobile/features/auth/auth_repository.dart';
import 'package:soft_ecommerce_mobile/features/cart/cart_controller.dart';
import 'package:soft_ecommerce_mobile/features/store/store_models.dart';
import 'package:soft_ecommerce_mobile/features/store/store_repository.dart';

class GuestApi extends ApiClient {
  GuestApi(SecureSessionStore storage)
      : super(store: storage, device: DeviceService(storage)) {
    sessionEnabled = false;
  }
  final requests = <String>[];
  @override
  Future<Map<String, dynamic>> get(String path, {bool authenticated = true,
    Duration timeout = const Duration(seconds: 25)}) async {
    expect(authenticated, isFalse);
    requests.add(path);
    if (path.startsWith('/store/product.php')) {
      return {'product': {'id': '1', 'name': 'Carne', 'price': 20, 'unit': 'UN'}};
    }
    return {'products': [], 'categories': [], 'documents': []};
  }
  @override
  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body,
      {bool authenticated = true, Duration timeout = const Duration(seconds: 25)}) async {
    fail('Visitante não deve acessar endpoint protegido: $path');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('parâmetro de carrinho: padrão SIM, respeita NÃO', () {
    expect(AppBootstrap.fromJson({}).guestCartAllowed, isTrue);
    for (final value in [true, 1, '1', 'S', 'SIM']) {
      expect(AppBootstrap.fromJson({'features': {'store': {'guest_cart_allowed': value}}}).guestCartAllowed, isTrue);
    }
    for (final value in [false, 0, '0', 'N', 'NAO']) {
      expect(AppBootstrap.fromJson({'features': {'store': {'guest_cart_allowed': value}}}).guestCartAllowed, isFalse);
    }
  });
  test('vitrine e documentos públicos não enviam token ou refresh', () async {
    final storage = SecureSessionStore();
    final api = GuestApi(storage);
    final auth = AuthRepository(api: api, store: storage, device: api.device);
    final repo = StoreRepository(api, auth: auth);
    expect(await auth.ensureAuthenticated(), isFalse);
    await repo.home();
    await repo.categories();
    await repo.productsPage(query: 'carne');
    await repo.product('1');
    await repo.legalDocuments(language: 'en');
    expect(api.requests.length, 5);
    await expectLater(repo.serverCart(), throwsA(isA<ApiException>()));
    await expectLater(repo.checkoutPrepare([]), throwsA(isA<ApiException>()));
    expect(await repo.requireAccount(), isFalse);
  });
  test('carrinho de visitante permanece local e preserva configuração ao unir', () async {
    final cart = CartController(); await cart.load();
    final product = StoreProduct.fromJson({'id':'1','name':'Carne','price':20,'unit':'UN'});
    cart.addConfigured(product:product,quantityVisual:2,quantityReal:2,
      selectedVariationIds:[],numberValues:{},observation:'',observationSummary:'');
    // Aguarda a gravação do snapshot local mantendo o proprietário visitante.
    await cart.replaceFromServer([], mergeLocal:true);
    final restored = CartController(); await restored.load();
    expect(restored.ownerId, isNull);
    expect(restored.items.single.quantityReal, 2);
    await restored.replaceFromServer([], mergeLocal:true);
    expect(restored.items.single.quantityReal, 2);
    expect(restored.pendingSync, isTrue);
    restored.authorizeModification = () async => false;
    expect(await restored.canModify(), isFalse);
    cart.dispose(); restored.dispose();
  });
}
