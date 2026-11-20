# Imobiliária e residência — correções de 22/09/2026

## Entrega

- A exclusão aguarda o banco e remove o imóvel do catálogo de todos os clientes. Falhas no banco não apagam a lista local.
- GPS consulta pelo ID do imóvel: entrada principal da casa, primeira tranca MLO ou entrada do apartamento. Sem coordenada válida, informa o problema em vez de marcar um ponto incorreto.
- Fotografias com câmera livre: WASD move, mouse orienta, Q/E altera altura, Shift acelera, Enter fotografa e Backspace cancela. Limite de 100 metros em relação ao início e dois minutos para enquadrar. A câmera permanece no enquadramento durante a captura e é removida ao encerrar.
- Captura pede `jpeg`, o formato aceito pelo canvas do screencapture. As fotos continuam gravadas em `forge-realtor/gallery` e vinculadas ao imóvel; não é necessário um serviço externo.
- Trancas são listadas/editadas no próprio tablet. Permite descrição, distância de 0,1 a 10 m, tranca automática, estado, criação e exclusão com confirmação. A seleção física de uma nova porta temporariamente oculta o tablet. Permissão do boss validada no servidor.
- Cadastro permite Em Breve ou À venda. Ao comprar/transferir, a data é persistida em `properties.sold_at` e o anúncio passa a Vendida por sete dias reais, o mesmo relógio usado por Luz/Água/IPTU nesta base. Após o prazo sai apenas do catálogo público; permanece na gestão. Imóveis antigos vendidos sem data conhecida não ganham uma data fictícia e não reaparecem como vendas recentes.
- O gerenciamento da residência continua entrando pelo radial, mas abre o tablet Minha Casa, sem categorias da imobiliária. Chaves, administradores, pagamentos e propostas mantêm as verificações existentes no servidor. A compra/posição de móveis abre o editor de mobiliário existente.

## Ativação

Em uma janela de manutenção, reinicie a base para recarregar forge-housing e forge-realtor e aplicar a coluna sold_at automaticamente. Confirme que screencapture está iniciado. Nenhum restart foi executado pela implementação.

## Roteiro no FiveM

1. Como boss, crie um imóvel de teste Em Breve com uma tranca simples. Confirme o selo no catálogo e que o showcase/venda não fica disponível.
2. Edite para À venda. Abra os detalhes e marque no GPS. Confira a porta real. Repita com porta dupla, shell e apartamento.
3. Edite as trancas no tablet: descrição, distância 0,1 m, estado e tranca automática. Salve; confira o nome no doorlock e teste fisicamente a abertura.
4. Crie uma segunda tranca. Exclua a primeira após confirmar. Verifique a renumeração, a nova entrada no GPS e as permissões do proprietário. Teste cancelar a seleção mirando no chão e fora de qualquer objeto.
5. Capture fotos na câmera livre, incluindo cancelamento. Confirme a miniatura, salve o imóvel e reabra o tablet. Verifique o arquivo JPG em gallery e abra a foto com outro jogador.
6. Com dois jogadores conectados, exclua um imóvel de teste sem moradores. Confira que ele desaparece tanto da gestão quanto do catálogo do outro jogador e não retorna após reconectar.
7. Venda um imóvel À venda. O comprador escolhe o pagamento e recebe as trancas. O catálogo mostra Vendida; o imóvel não pode ser visitado por showcase nem comprado novamente. Verifique a persistência de sold_at após reinício. A expiração de sete dias foi exercitada em teste automatizado com relógio simulado; não altere o relógio da base para testar.
8. Pelo radial do proprietário, abra Minha Casa. Confirme ausência das categorias da imobiliária. Teste dar/revogar chave, dar/revogar administrador e pagamento de uma conta de teste.
9. Entre como administrador da casa: deve acessar chaves e contas, sem conceder administradores nem transferir. Envie proposta de transferência como proprietário; comprador aceita/recusa e escolhe banco/dinheiro.
10. Feche com Escape e X, reabra e alterne entre tablet imobiliário e residência. Confira foco, animação e ausência de câmera/prop preso. Faça também o teste com usuário comum sem boss.

## Verificação executada

- Cada alteração Lua passou por luac 5.5; os 16 arquivos Lua alterados também passaram pela compilação Lua 5.4. Literais de hash exclusivos do FiveM foram normalizados apenas em cópias temporárias para o compilador padrão.
- Testes Lua de chaves, transferências, estorno, permissões, criação/edição/exclusão/renumeração de portas, GPS e integração de garagens.
- Testes de persistência/leitura JPEG e rejeição de nomes inválidos.
- Testes de navegador: navegação/fechamento, cinco categorias, edição NUI de tranca, exclusão, GPS por ID, estados e expiração, isolamento do painel do proprietário e ação de pagamento. Sem erros JavaScript.
- Build da interface concluído; permanecem avisos de acessibilidade anteriores em componentes genéricos.
- ox_doorlock preservado (hashes conferidos). Câmera, screenshots e portas físicas ainda requerem o teste em jogo acima.
