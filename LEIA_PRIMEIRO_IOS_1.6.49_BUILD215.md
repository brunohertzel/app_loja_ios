# Build 215 — endereços de entrega
Base 214. Mantém navegação visitante, carrinho e autenticação no checkout.
- Contraste adaptado ao tema nos cartões de entrega disponíveis e indisponíveis.
- Meus Endereços e checkout: ação explícita Definir como padrão, persistida no servidor.
- Checkout começa com preferência do cliente, sem impor principal. Se indisponível, consulta o fallback do servidor; não altera a preferência salva.
- Instalar o arquivo adicional api/mobile/v1/address_default.php antes do teste. Não substitui profile.php, bootstrap.php nem functions_mobile_store.php.
- Sem alteração de banco. Usa web_clientes_entregas.is_padrao, com principal como fallback.
- Testar troca de padrão, reabrir app, novo checkout, retorno ao principal, duas contas distintas, endereço fora da área e temas claro/escuro.
- Flutter e dispositivo indisponíveis neste ambiente. Testes incluídos no Codemagic; homologação pendente.
