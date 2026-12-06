# Carnes Mercês — iOS 1.6.49 (213)

Hotfix sobre o Build 212. Mantém o aplicativo, as rotas e o fluxo de exclusão de conta; corrige a configuração dos testes de privacidade e SAC.

- MaterialApp de teste usa PT-BR com os mesmos delegates e idiomas do app real.
- Interações com dropdown e controles explícitas, com rolagem quando necessária.
- Teste do HTML aceita RichText; API simulada lança ApiException quando a resposta não existe.
- Testes adicionais conferem confirmação/cancelamento da exclusão em EN e ES.
- Todos os testes anteriores permanecem no workflow. Numeração 213 sincronizada com pubspec, Codemagic, verificação IPA e branding.

## Publicar
Substituir arquivos no repositório existente, git add ., git commit, git push origin HEAD e executar o workflow carnes-merces-ios-testflight.

## Limites
Flutter/Xcode não disponíveis neste ambiente. Testes e IPA ainda precisam ser executados no Codemagic. Nenhuma alteração no servidor. Traduções integrais dos documentos legais continuam dependentes da API; ver instruções do Build 212.
