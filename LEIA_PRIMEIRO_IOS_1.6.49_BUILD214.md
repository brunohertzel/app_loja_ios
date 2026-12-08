# Carnes Mercês — 1.6.49 (214) — modo visitante

Base: Build 213. Mantida a versão comercial 1.6.49 para selecionar o novo build no mesmo cadastro da App Store. O projeto compartilhado também contém Android; o workflow existente compila iOS.

1. No servidor, faça backup de `/api/mobile/v1/bootstrap.php` e substitua pelo arquivo do pacote API separado. Ele é baseado no bootstrap corrigido da recuperação de senha. Expõe `features.store.guest_cart_allowed` a partir de `web_loja_config.permitir_carrinho_sem_autenticacao` (padrão SIM se ausente). Não cria coluna nem parâmetro.
2. Extraia este ZIP sobre a raiz do repositório Flutter, mantendo `.git`. Suba o código:
   git add .
   git commit -m "Build 214 - Navegacao visitante e login no checkout"
   git push origin HEAD
3. Codemagic: workflow carnes-merces-ios-testflight. Deve gerar `Carnes_Merces_1.6.49_214_SIGNED.ipa`. O validador confere CFBundleVersion=214 e assinatura antes do upload. Não reutilize workflow antigo do painel.
4. TestFlight: instalação limpa, vitrine, busca, departamento, detalhes e carrinho sem login; feche/abra novamente, confira carrinho; cancelar login não deve apagar itens; entrar e aceitar termos quando aplicável, verificar continuidade para checkout, preços e opcionais; testar SIM/NÃO no painel e reiniciar app; validar biometria, logout e exclusão de conta. Repetir no iPhone e iPad compatível.

A conta anterior permanece protegida até autenticação explícita; biometria e identificador lembrado continuam disponíveis ao entrar. Carrinho vinculado a conta anterior não é mostrado ao visitante; a versão sincronizada volta após login. Favoritos e dados pessoais exigem conta. Traduções HTML dependem da API de documentos legais, como no Build 213.

Validação local limitada a inspeção estática, numeração, PHP lint e integridade do ZIP. Testes Flutter, compilação, assinatura, endpoints anônimos reais e integração checkout devem ser confirmados pelo Codemagic/TestFlight. Não há novo IPA assinado neste ZIP.
