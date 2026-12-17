SOFT ECOMMERCE MOBILE • 1.14.13 • apps 1.6.51 (218)
1. Faça backup dos arquivos, banco e Soft Licenças. Preserve a configuração e a chave de assinatura.
2. Atualize o gerador Soft Licenças completo, mantendo o arquivo de configuração e dados locais.
3. Gere o módulo Mobile 1.14.13 para a licença do cliente e instale pelo procedimento normal.
4. Abra o painel do módulo Mobile > Vitrine. Android e iOS independentes:
   LEGACY mantém o visual anterior; WEB herda a vitrine da loja; CUSTOM usa parâmetros próprios.
   Para o comportamento igual ao site, escolha WEB nos dois e salve.
   Para testar separadamente, escolha CUSTOM > Seletor - 0 + no Android, mantenha iOS LEGACY.
5. A configuração não modifica preços, unidades reais nem regras de login/checkout. A compra rápida
   consulta novamente o produto; se o plano for ambíguo, abre detalhes com a quantidade selecionada.
   Produto sem opcionais pode ir direto; embalagem padrão vai direto no modo inteligente apenas
   quando confirmada e compatível com preço e opção. Quantidades são porções; 3 x 500g = 1,500 KG.
   Hover do site vira botão fixo no app. Ordenações sem equivalente mobile (aleatório,
   recentes, mais vendidos e favoritos isoladamente) usam a ordenação padrão.
6. Na aba Publicação / Android e iOS, ajuste versão 1.6.51, build 218 (ou superior se já usado).
   Não imponha atualização mínima durante a homologação. O Android sincroniza o bootstrap ao compilar.
7. Android: extraia em C:\app_flutter\carnes_merces_android, preserve o keystore original e execute
   .\COMPILAR_ANDROID_APK_AAB.cmd. iOS: envie o projeto para o Git/Codemagic, execute o workflow.
8. Teste no dispositivo: visitante, login no checkout, carrinho, 500g, quantidades, opções,
   campanhas, favoritos, departamentos, busca, ofertas, tema escuro, telas estreitas e iPad.
   Alterações de exibição via API chegam no próximo carregamento da vitrine; não exigem recompilação
   depois da instalação do build 218. As versões anteriores ignoram os novos campos.
BASES: Android 1.6.50/217 + correção hash; iOS 1.6.49/215 (última base iOS disponível).
VALIDAÇÃO: conferência estática, ZIP e manifesto. O ambiente não dispõe de Flutter/Dart ou PHP,
portanto não foram executados flutter test, analyze, builds, lint PHP nem teste de instalação.
Os testes adicionados são executados pelos scripts de build. Homologue antes de publicar.
