# Carnes Mercês — iOS 1.6.47 (207) — SOMENTE TESTES INTERNOS

Base: ZIP iOS Codemagic 1.6.42/202 + fontes Flutter do Android completo 1.6.47/207. API: https://loja.carnesmerces.com.br/api/mobile/v1. Bundle ID: br.com.softsistemas.carnesmerces. iOS mínimo: 15.5. Requer Mobile 1.14.11 para a persistência de opcionais; Meta Ads 2.0.4 para a integração de eventos.

## Compilar no Codemagic

1. Atualize os arquivos do seu repositório iOS existente com o conteúdo da pasta do ZIP (não apague a pasta .git do seu repositório). Remova `lib/features/store/store_bottom_navigation.dart` e `test/rev7_compact_navigation_test.dart` se estiver fazendo sobreposição: são da navegação antiga de seis abas.
2. No painel Mobile da loja, confira se iOS está licenciado/habilitado e ajuste a versão atual iOS para 1.6.47, build 207. Não altere a configuração Android nem force atualização dos usuários.
3. Commit/push na branch interna que o Codemagic utiliza. Em Codemagic, inicie o workflow `carnes-merces-ios-unsigned`.
4. O workflow baixa a marca pública pelo bootstrap, gera a estrutura nativa iOS com Flutter, configura o bundle ID e permissões, executa testes selecionados e análise, compila sem codesign e empacota `build/ios/ipa/Carnes_Merces_1.6.47_207_UNSIGNED.ipa`.
5. Baixe o IPA em Artifacts e assine/instale pelo Sideloadly, como na versão anterior. O IPA sem assinatura não instala sozinho, não é TestFlight e não será enviado à App Store. Não há seção publishing no workflow.

## O que mudou

- Flutter compartilhado atualizado: Conta/Tema, Configurações e Privacidade, favoritos no topo com coração, Departamentos sem abreviação, contraste, Fale com a Loja, promoções sem preço zero, persistência de opcionais do carrinho e migração após login.
- Branding iOS local preservado; logos/splash definitivos baixados do bootstrap no build.
- ATT nativo via app_tracking_transparency: autorização publicitária opcional, escolha negativa não bloqueia a loja. O envio de eventos iOS exige autorização efetiva do sistema e preferência local. O formato i2 é aceito pelo validador do Mobile 1.14.11; aceitação real da Meta ainda precisa ser homologada. Não coleta IDFA, IDFV, nem tenta criar uma impressão digital do dispositivo; os dados opcionais não coletados ficam vazios. A flag advertiser_tracking_enabled do servidor permanece conforme implementação anterior (0).
- Google Login iOS: o ZIP original não continha OAuth iOS. Para testar, crie credencial OAuth do tipo iOS no mesmo projeto Google Cloud do Web Client ID, com o bundle ID efetivo. Defina SOFT_GOOGLE_IOS_CLIENT_ID no ambiente do workflow (ou em environment.vars no YAML, pois é um identificador público). O Web Client ID é lido do bootstrap. O script configura GIDClientID e URL scheme reverso. Sem credencial iOS, o botão Google fica oculto; use CPF/senha. Caso o Sideloadly altere o bundle ID, a credencial deve corresponder ao identificador instalado.
- Google Pay/Apple Pay e Sign in with Apple não foram implementados nesta entrega; gateway Stone continua em homologação.

## Validação e limitações

Verificados localmente: sintaxe Python, YAML, imports locais Dart, assets, versões, fluxo sem publicação, sincronização de branding e geração de configuração plist/Podfile em fixture offline (sips simulado). A compilação, flutter pub get, testes Dart, resolução CocoaPods e funcionamento no aparelho dependem do Codemagic/macOS. Não foi gerado IPA aqui. Não alteramos servidor, licenças, Android ou Meta Ads. A versão iOS não é destinada à publicação.
