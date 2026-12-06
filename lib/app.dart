import 'dart:async';
import 'core/media/soft_image_cache.dart';
import 'core/analytics/mobile_meta_events.dart';
import 'core/localization/localized_widgets.dart';
import 'core/localization/locale_controller.dart';
import 'core/config/platform_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/config/generated_app_config.dart';
import 'core/device/device_service.dart';
import 'core/models/bootstrap_config.dart';
import 'core/network/api_client.dart';
import 'core/storage/secure_session_store.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/keyboard_dismiss.dart';
import 'core/theme/theme_mode_controller.dart';
import 'core/version/version_utils.dart';
import 'features/auth/auth_repository.dart';
import 'features/auth/biometric_service.dart';
import 'features/auth/login_page.dart';
import 'features/store/store_shell.dart';
import 'features/store/customer_care_pages.dart';
import 'features/store/store_repository.dart';

class SoftEcommerceApp extends StatefulWidget {
  const SoftEcommerceApp({super.key});

  @override
  State<SoftEcommerceApp> createState() => _SoftEcommerceAppState();
}

enum _AppState {
  loading,
  authentication,
  legal,
  marketingChoice,
  store,
  blocked,
  updateRequired,
}

class _SoftEcommerceAppState extends State<SoftEcommerceApp> {
  late final SecureSessionStore _store;
  late final DeviceService _device;
  late final ApiClient _api;
  late final AuthRepository _auth;
  late final BiometricService _biometrics;

  _AppState _state = _AppState.loading;
  AppBootstrap? _bootstrap;
  String? _message;

  @override
  void initState() {
    super.initState();
    _store = SecureSessionStore();
    _device = DeviceService(_store);
    _api = ApiClient(store: _store, device: _device);
    _auth = AuthRepository(api: _api, store: _store, device: _device);
    _biometrics = BiometricService();
    _initialize();
  }

  Future<void> _initialize() async {
    if (mounted) {
      setState(() {
        _state = _AppState.loading;
        _message = null;
      });
    }

    try {
      await AppLocaleController.instance.load();
      await _device.initialize();
      final bootstrapJson = await _api.bootstrap();
      final bootstrap = AppBootstrap.fromJson(bootstrapJson);
      _bootstrap = bootstrap;
      MobileMetaEvents.configure(
        mobileAds: (PlatformInfo.isAndroid || PlatformInfo.isIOS) && bootstrap.features.marketingEnabled,
        attribution: bootstrap.features.adsAttribution,
      );
      await AppThemeModeController.instance.load(
        localDefault: GeneratedAppConfig.themeDefault,
      );

      // O splash/branding vem do modulo Mobile. O Android mostra um splash
      // nativo antes do Flutter; assim que o bootstrap chega, exibimos a
      // imagem configurada no modulo (splash -> logo -> icone Android).
      if (mounted) setState(() {});
      final startupImage = _firstNonEmpty([
        GeneratedAppConfig.splashUrl,
        GeneratedAppConfig.logoUrl,
        PlatformInfo.isIOS
            ? GeneratedAppConfig.iconIosUrl
            : GeneratedAppConfig.iconAndroidUrl,
      ]);
      if (startupImage != null && startupImage.isNotEmpty && mounted) {
        try {
          await precacheImage(
            SoftImageCache.provider(startupImage),
            context,
          ).timeout(const Duration(seconds: 3));
        } catch (_) {
          // Se a imagem estiver indisponivel, a inicializacao continua.
        }
        await Future<void>.delayed(const Duration(milliseconds: 700));
      }

      if (!bootstrap.platformAllowed) {
        _message = (PlatformInfo.isIOS
                ? bootstrap.iosLicensed
                : bootstrap.androidLicensed)
            ? '${PlatformInfo.label} está licenciado, mas foi desabilitado no configurador do módulo Mobile.'
            : '${PlatformInfo.label} não está incluído na licença do módulo Soft Ecommerce Mobile.';
        _state = _AppState.blocked;
        return;
      }

      final minVersion = bootstrap.app.minVersion;
      if (bootstrap.app.forceUpdate &&
          minVersion != null &&
          VersionUtils.isLowerThan(_device.appVersion, minVersion)) {
        _message =
            'Esta versão do aplicativo precisa ser atualizada. Versão mínima: $minVersion.';
        _state = _AppState.updateRequired;
        return;
      }

      // A loja nunca entra em modo autenticado silenciosamente. Primeiro o
      // cliente confirma sua identidade. Se houver uma sessao persistente e
      // biometria habilitada, a tela de acesso abre a biometria automaticamente;
      // caso contrario, pede CPF/CNPJ/e-mail + senha. Depois da confirmacao a
      // Home da loja e aberta e o checkout nao pede login novamente.
      _state = _AppState.authentication;
    } on ApiException catch (e) {
      _message = e.message;
      _state = _AppState.blocked;
    } catch (e) {
      _message = 'Falha ao iniciar o aplicativo: $e';
      _state = _AppState.blocked;
    } finally {
      if (mounted) setState(() {});
    }
  }

  Future<void> _authenticated() async {
    if (!mounted) return;
    if (_bootstrap?.customerCareEnabled == true) {
      try {
        final status = await StoreRepository(
          _api,
          auth: _auth,
        ).legalDocuments(language: AppLocaleController.instance.value.languageCode);
        if (!mounted) return;
        if (status['needs_acceptance'] == true) {
          setState(() => _state = _AppState.legal);
          return;
        }
      } catch (e) {
        if (mounted)
          setState(() {
            _message = 'Não foi possível consultar os termos da loja: $e';
            _state = _AppState.blocked;
          });
        return;
      }
    }
    if (MobileMetaEvents.featureEnabled && !await MobileMetaEvents.hasDecision()) {
      if (mounted) setState(() => _state = _AppState.marketingChoice);
      return;
    }
    await _enterStore();
  }

  Future<void> _enterStore() async {
    if (!mounted) return;
    setState(() => _state = _AppState.store);
    await _auth.event('app_open', <String, dynamic>{
      'package': _device.packageName,
    });
  }

  @override
  Widget build(BuildContext context) {
    final bootstrap = _bootstrap;
    const primary = GeneratedAppConfig.primaryColor;
    const secondary = GeneratedAppConfig.secondaryColor;

    return ValueListenableBuilder<Locale>(
      valueListenable: AppLocaleController.instance,
      builder: (context, locale, _) => ValueListenableBuilder<ThemeMode>(
        valueListenable: AppThemeModeController.instance,
        builder: (context, themeMode, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          scrollBehavior: const SoftKeyboardScrollBehavior(),
          builder: (context, child) => IosKeyboardDismissBar(
            child: child ?? const SizedBox.shrink(),
          ),
          title: GeneratedAppConfig.appName,
          theme: AppTheme.lightFromHex(primary, secondary),
          darkTheme: AppTheme.darkFromHex(primary, secondary),
          themeMode: themeMode,
          locale: locale,
          supportedLocales: AppLocaleController.supported,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: switch (_state) {
            _AppState.loading => _LoadingPage(bootstrap: bootstrap),
            _AppState.authentication => bootstrap == null
                ? _LoadingPage(bootstrap: bootstrap)
                : LoginPage(
                    api: _api,
                    auth: _auth,
                    store: _store,
                    biometrics: _biometrics,
                    bootstrap: bootstrap,
                    autoTryBiometric: true,
                    onLoggedIn: _authenticated,
                  ),
            _AppState.legal => LegalDocumentsPage(
                repository: StoreRepository(_api, auth: _auth),
                requireAcceptance: true,
                onAccepted: _authenticated,
              ),
            _AppState.marketingChoice => _MarketingChoicePage(
                onChoice: (accepted) async {
                  final allowed = await MobileMetaEvents.setConsent(accepted);
                  // Report the choice without delaying entry for a network failure.
                  unawaited(MobileMetaEvents.reportDecision(_api, allowed));
                  await _enterStore();
                },
              ),
            _AppState.store => bootstrap == null
                ? _LoadingPage(bootstrap: bootstrap)
                : StoreShell(
                    api: _api,
                    auth: _auth,
                    store: _store,
                    biometrics: _biometrics,
                    bootstrap: bootstrap,
                    onLoggedOut: () {
                      if (mounted)
                        setState(() => _state = _AppState.authentication);
                    },
                  ),
            _AppState.blocked => _MessagePage(
                icon: Icons.cloud_off,
                title: 'Não foi possível iniciar',
                message: _message ?? 'Falha desconhecida.',
                buttonLabel: 'Tentar novamente',
                onPressed: _initialize,
              ),
            _AppState.updateRequired => _MessagePage(
                icon: Icons.system_update,
                title: 'Atualização obrigatória',
                message: _message ?? 'Atualize o aplicativo para continuar.',
                buttonLabel: 'Verificar novamente',
                onPressed: _initialize,
              ),
          },
        ),
      ),
    );
  }
}

String? _firstNonEmpty(List<String> values) {
  for (final value in values) {
    final v = value.trim();
    if (v.isNotEmpty) return v;
  }
  return null;
}

class _LoadingPage extends StatelessWidget {
  const _LoadingPage({this.bootstrap});

  final AppBootstrap? bootstrap;

  @override
  Widget build(BuildContext context) {
    final brand = bootstrap?.app;
    final imageUrl = _firstNonEmpty([
      brand?.splashUrl ?? '',
      brand?.logoUrl ?? '',
      PlatformInfo.isIOS
          ? (brand?.iconIosUrl ?? '')
          : (brand?.iconAndroidUrl ?? ''),
      GeneratedAppConfig.splashUrl,
      GeneratedAppConfig.logoUrl,
    ]);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: imageUrl != null && imageUrl.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 42,
                        vertical: 70,
                      ),
                      child: SoftCachedImage.network(
                        imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Image.asset(
                          'assets/brand/splash.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    )
                  : Image.asset(
                      'assets/brand/splash.png',
                      fit: BoxFit.contain,
                    ),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 34,
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessagePage extends StatelessWidget {
  const _MessagePage({
    required this.icon,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });
  final IconData icon;
  final String title;
  final String message;
  final String buttonLabel;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 58,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      LText(
                        title,
                        textAlign: TextAlign.center,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                      const SizedBox(height: 10),
                      LText(message, textAlign: TextAlign.center),
                      const SizedBox(height: 20),
                      FilledButton(
                          onPressed: onPressed, child: LText(buttonLabel)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}


class _MarketingChoicePage extends StatefulWidget {
  const _MarketingChoicePage({required this.onChoice});
  final Future<void> Function(bool) onChoice;
  @override
  State<_MarketingChoicePage> createState() => _MarketingChoicePageState();
}
class _MarketingChoicePageState extends State<_MarketingChoicePage> {
  bool _busy = false;
  Future<void> _choose(bool accepted) async {
    if (_busy) return;
    setState(() => _busy = true);
    try { await widget.onChoice(accepted); }
    catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: LText('Não foi possível salvar a preferência. Tente novamente.')));
      }
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Icon(Icons.privacy_tip_outlined, size: 56, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 20),
          Text(tr('Privacidade e experiência de compra'), textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          const LText('Os dados essenciais são utilizados para login, segurança, carrinho e pedidos. Você pode utilizar a loja independentemente da sua escolha sobre publicidade.'),
          const SizedBox(height: 12),
          const LText('Com sua autorização, compartilharemos com a Meta informações do dispositivo, endereço IP e eventos de visualização de produtos, pesquisas e carrinho para medir campanhas publicitárias. Se a loja habilitar a correspondência avançada, também poderão ser enviados identificadores de cadastro protegidos por hash.'),
          const SizedBox(height: 12),
          const LText('A autorização é opcional e pode ser alterada a qualquer momento em Minha Conta.'),
          const SizedBox(height: 24),
          OutlinedButton(onPressed: _busy ? null : () => _choose(true),
            child: const LText('Aceitar e continuar')),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _busy ? null : () => _choose(false),
            child: const LText('Continuar somente com dados essenciais')),
        ]),
      ),
    ))),
  );
}
