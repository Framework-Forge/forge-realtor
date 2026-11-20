# Correção do radial e página de edição

- CanManageHere é executado dentro do forge-housing, por meio de CanOpenOwnerTablet. O forge-realtor recebe um booleano, sem tentar usar métodos de uma tabela serializada por export.
- Editar imóvel é uma página interna do tablet, com seções no padrão do cadastro. A lista fica substituída pela edição; não há modal ou sobreposição.
- Trancas sempre expostas. Rodapé: Excluir propriedade, Remover proprietário e Salvar. Exclusão e remoção exigem confirmação no próprio tablet.
- Categoria, descrição, valor, disponibilidade, interior e fotos ficam em rascunho até Salvar. O servidor verifica boss, campos, galeria e interior, aguarda o banco e só então confirma. O tablet volta à lista apenas após sucesso.
- Salvar também persiste os campos das trancas. Criação/exclusão de portas e posicionamentos continuam operações imediatas; o botão individual de uma tranca aplica aquela edição imediatamente.

Validação: luac e compilação Lua 5.4 dos sete arquivos Lua alterados; regressões de acesso/transferências/garagens; teste do export com acesso permitido/negado e proximidade; teste de navegador da página interna, trancas visíveis e retorno após salvar. Build concluído. A imagem de revisão foi conferida visualmente. O teste dentro do FiveM continua necessário.

Para testar, recarregue forge-housing e forge-realtor em uma janela de manutenção. Abra o radial como proprietário e administrador da casa. Como boss da imobiliária, entre em Gerenciar imóveis > Gerenciar, edite descrição/valor/trancas, clique Salvar e confira a lista e os dados ao reabrir. Confirme que usuários sem acesso não abrem o gerenciamento. Teste remoção/exclusão apenas com imóvel de teste. Nenhum recurso foi reiniciado automaticamente.
