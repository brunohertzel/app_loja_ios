# Carnes Mercês 1.6.49 (209) — TestFlight

Base: pacote iOS 1.6.48 (208), assinatura e workflow preservados. Atualize SOMENTE versão/build iOS no painel Mobile: 1.6.49 / 209, atualização obrigatória desativada. URL: https://apps.apple.com/br/app/id6842004883.

- Departamentos: mede a largura do texto traduzido, incluindo escala de acessibilidade; reduz a fonte e abrevia Dptos quando necessário.
- Catálogo: prioridade descrição ecommerce/site, descrição completa, descrição NF/reduzida. Campos brutos não são enviados separadamente pelo Mobile 1.14.11; mantém nome consolidado da API e rejeita placeholders e vazios. Não altera servidor, ERP, preços, pesos nem histórico de pedidos. Revisar regra e paginação na API futuramente.
- Google Login fica desabilitado no iOS até implementação de opção equivalente compatível com a Apple. Android não foi recompilado. Login por email e senha preservado.
- ATT, GPS, exclusão de conta, dados de privacidade e declaração de criptografia ainda requerem homologação; não publicar automaticamente. Nenhuma alteração nesses pontos neste pacote.

Extraia a pasta interna sobre o repositório existente, preserve .git. Execute:

    git add -A && git commit -m "iOS 1.6.49 Build 209 - catalogo e navegacao" && git push origin HEAD
    git status

Codemagic: workflow carnes-merces-ios-testflight. IPA esperado: Carnes_Merces_1.6.49_209_SIGNED.ipa. Upload automático para App Store Connect, sem submissão à revisão. Testes Flutter e análise serão executados pelo Codemagic; não houve execução local (SDK indisponível).
