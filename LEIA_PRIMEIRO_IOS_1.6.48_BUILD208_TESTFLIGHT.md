# Carnes Mercês — iOS 1.6.48 (208) — TestFlight

Base: projeto integral iOS 1.6.47/207 testado pelo cliente. Esta atualização altera o fluxo de distribuição, não a lógica comercial, carrinho, Meta Ads ou Android. Bundle ID: `br.com.softsistemas.carnesmerces`. API: `https://loja.carnesmerces.com.br/api/mobile/v1`. Mobile 1.14.11. iOS mínimo 15.5.

## Pré-requisitos no Codemagic

- Integração Developer Portal `CarnesMerces` (Team API key, App Manager).
- Certificado Apple Distribution com chave privada e perfil App Store Connect do Bundle ID, cadastrados em Code signing identities. O workflow seleciona pelo tipo de distribuição e Bundle ID; não depende do nome de referência do certificado/perfil.
- Aplicativo criado no App Store Connect. Nenhum segredo é incluído neste ZIP.

## Atualizar e executar

1. Extraia o conteúdo da pasta `carnes_merces_ios_codemagic` na raiz do repositório existente. Preserve `.git`. O arquivo `codemagic.yaml` deve ficar na raiz. Não use o workflow unsigned antigo.
2. No painel Mobile, confira a plataforma iOS habilitada. Configure versão atual 1.6.48 e build 208 sem aumentar a versão mínima nem forçar atualização. Não altere Android.
3. No CMD, dentro do repositório:

```bat
git add -A && git commit -m "iOS 1.6.48 Build 208 - TestFlight" && git push origin HEAD
git status
```

4. No Codemagic, escolha a branch atualizada e o workflow `carnes-merces-ios-testflight`. Start new build. A compilação gera a estrutura iOS, aplica branding, executa testes, prepara assinatura, compila e valida o IPA. O upload usa a integração `CarnesMerces`.
5. Em App Store Connect > Apps > Carnes Mercês > TestFlight, aguarde processamento do Build 208. Resolva a declaração de criptografia se solicitada (não foi pré-preenchida). Crie um grupo de testes internos, adicione o build e os usuários autorizados. Instale o app TestFlight no iPhone e aceite o convite. Não requer Sideloadly.

O artefato esperado é `Carnes_Merces_1.6.48_208_SIGNED.ipa`. O workflow faz upload, mas não envia para revisão beta externa nem para revisão pública. A distribuição interna é manual. O IPA é de distribuição App Store normal, para permitir uso posterior em revisão se estiver apto. Não foi marcado como Internal Testing Only. Não reutilize o número 208 depois que a Apple aceitar o build; incremente os identificadores consistentes (pubspec, generated_app_config, sync_ios_branding, workflow, verificador e painel) em nova versão.

## Funcionalidades e limites

- Google Login iOS: existente no código, mas requer `SOFT_GOOGLE_IOS_CLIENT_ID` (OAuth iOS no mesmo projeto Google Cloud do Web Client ID). Sem esse ID o botão fica oculto, CPF/senha continua disponível. O script aplica URL scheme e GIDClientID. O identificador OAuth não é um segredo, mas a chave .p8 e certificados nunca devem ir para Git.
- Sign in with Apple: a capability registrada não implementa autenticação; o módulo Mobile 1.14.11 não contém endpoint Apple. Login Apple e push remoto ainda precisam ser implementados/homologados, com os respectivos entitlements e serviços. Não habilitar Google Login para publicação sem revisar a regra 4.8 da Apple e a alternativa equivalente.
- Meta Ads/ATT, promoções e carrinho: código do 207 mantido. Apple Pay: depende de homologação Stone. Não houve mudança no servidor.
- Ícones: o script converte para RGB sem alpha quando necessário; a conversão nativa de transparência via JPEG pode alterar ligeiramente a arte. Preferir cadastrar ícone 1024x1024 RGB opaco no painel.
- Validação local: YAML, sintaxe Python, versões, presença dos testes e estrutura do ZIP. Compilação Flutter/Xcode, assinatura, upload e testes reais são executados somente pelo Codemagic. Não se trata de IPA já compilado nem de versão aprovada pela Apple.
