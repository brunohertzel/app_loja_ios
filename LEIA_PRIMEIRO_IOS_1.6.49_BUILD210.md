# Carnes Mercês — 1.6.49 (210) — TestFlight

Base integral: 1.6.49 (209). Sem alterações no servidor, Android, pagamento, regras de preço/quantidade ou credenciais.

- iPhone nativo: TARGETED_DEVICE_FAMILY=1 em todas as configurações Xcode; remove orientações e ícones específicos iPad. Validação do UIDeviceFamily=[1] no IPA final antes do upload. iPad pode executar em compatibilidade, não é bloqueado.
- Teclado: toque fora de todos os campos existentes, rolagem para dispensar e barra Concluir acima do teclado iOS, inclusive numérico. Mantém texto e formatação. Tradução PT/EN/ES. Testes automatizados incluídos.
- Preserva Departamentos responsivo, prioridade de descrição e login convencional da 209. Google Login continua desabilitado no iOS.
- Privacidade/ATT no servidor, processamento de exclusão de conta, conformidade de criptografia e vídeo exigido pela Apple continuam pendentes de verificação. Não modifica a API nem afirma homologação dessas funcionalidades.

Atualizar SOMENTE build iOS no painel Mobile para 210 (versão 1.6.49; atualização obrigatória desligada). Extrair sobre o repositório existente, preservar .git.

    git add -A && git commit -m "iOS 1.6.49 Build 210 - iPhone e teclado" && git push origin HEAD
    git status

Codemagic: carnes-merces-ios-testflight. IPA: Carnes_Merces_1.6.49_210_SIGNED.ipa. Upload automático; sem envio automático para revisão. Testar a 210 em iPhone físico atualizado, especialmente login, cadastro, CEP, número, cupom, cartão, quantidade, observações e troca entre campos. Conferir layout em modo compatibilidade iPad quando possível. Gravar o vídeo da nova compilação, validar conta de revisão e exclusão de conta, selecionar 210 em Distribuição e atualizar as notas solicitadas pela Apple. Remover imagens iPad simuladas. A análise local foi estática: não há SDK Flutter/Xcode disponível neste ambiente.
