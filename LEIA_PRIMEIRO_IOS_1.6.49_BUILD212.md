# Carnes Mercês — iOS 1.6.49 (212)

Base: ZIP original Build 210 fornecido pelo cliente. Build 212 foi escolhido para não reutilizar o número 211 encontrado no histórico. Não contém alterações que só existam em outro ZIP do Build 211.

## Alterações
- Minha conta: item vermelho **Excluir minha conta**, abaixo de Sair, para clientes autenticados. Sem depender de opção na Privacidade.
- Confirmação explícita, sem exigir motivo; prazo informado de até 7 dias corridos; retenção legal informada. O POST utiliza o contrato já presente no Build 210 (`/account/privacy.php`, `type=EXCLUSAO`, `message`). Nenhuma rota inventada.
- Exibe sucesso só após retorno bem-sucedido da API; protocolo quando a API o fornecer. Não afirma que e-mail foi enviado. Histórico da privacidade mantido; remoção da opção EXCLUSAO do seletor de novas solicitações.
- Links diretos de Termos e Política na Conta (quando customerCareEnabled). Textos da interface em PT/EN/ES. O idioma ativo é escolhido pelo controlador existente, inclusive preferência manual.
- Preserva os ajustes de teclado do Build 210 e a assinatura/workflow existentes. Testes novos incluídos no Codemagic.

## Publicar
1. Substituir os arquivos do repositório pelo conteúdo desta pasta, preservando a integração CarnesMerces e os segredos do Codemagic.
2. Executar o workflow `carnes-merces-ios-testflight`. Verificar os testes, análise, IPA assinado 1.6.49 (212), e processamento no App Store Connect.
3. Testar em iPhone com conta de teste, cancelar antes de confirmar, depois registrar a exclusão de uma conta descartável. Conferir a solicitação na central do ecommerce, protocolo, e-mail e conclusão efetiva dentro do prazo antes de submeter à Apple. O app não apaga diretamente a base de dados; depende do processamento da loja.

## Dependência do servidor (não incluído neste ZIP)
O código-fonte PHP não foi fornecido. Este pacote não modifica a API, não cria novas rotinas de exclusão nem traduz documentos legais no servidor. O app já envia GET `/account/legal.php?lang=en` ou `?lang=es`; PT utiliza a rota legada. Se a API antiga recusar o parâmetro com HTTP 400/422, tenta a rota original. Se não houver indicação de idioma solicitado na resposta, o app apresenta aviso de tradução indisponível. Links HTTP(S) dos documentos recebem `lang=pt|en|es`.

Para finalizar a localização, publicar versões revisadas de ambos os documentos no backend, mantendo o contrato de `documents` com `type`, `title`, `html`, `version`, `hash`, `url`, `accepted`, `required`, e acrescentar `lang` por documento (idioma efetivamente entregue). A API deve selecionar a tradução pelo parâmetro `lang` e voltar a PT quando indisponível; manter a validação de versão/hash e o aceite compatíveis com o documento apresentado. O POST de aceite inclui o idioma solicitado; o cadastro mantém o contrato original de versões/hashes. Não fabricar traduções, versões ou hashes no cliente. Adequar também os links públicos e verificar se a central processa a solicitação de exclusão e envia e-mail de confirmação de verdade.

## Validação
Alterações revisadas estaticamente, ZIP conferido. Flutter/Xcode indisponíveis neste ambiente; testes e compilação real devem rodar no Codemagic. API em produção não testada nem alterada.
