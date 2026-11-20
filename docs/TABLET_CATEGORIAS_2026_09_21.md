# Tablet Forge Imóveis

## Implementação
- Catálogo em tablet, com categorias Casas, Apartamentos, Hotel, Chalé e Trailer. Paleta e tokens consultados no Forgebox UI Kit: https://framework-forge.github.io/Forgebox-uikit/ (laranja #ff7a1a, fundos #0a0a0c/#121214/#18181c, bordas e campos escuros).
- Animação idle_a do tablet como no Forge Police; prop ps-mdt quando disponível, com alternativa prop_cs_tablet. Limpeza ao fechar, suspender e parar o recurso.
- Seleção da categoria no cadastro e edição pelo boss. Categoria persistida na coluna properties.category, criada automaticamente no início do forge-housing. Registros antigos são classificados como apartment se possuírem vínculo de apartamento, ou house nos demais casos. Não há exclusão ou recriação de imóveis.
- Hotel/chalé/trailer são categorias do catálogo de venda. Não implementam reservas, diárias ou aluguel.
- Catálogo público continua limitado a imóveis sem proprietário e à venda; gerenciamento permanece exclusivo do boss.
- Correção da transição de foco: PR Bridge dispara onExit também ao selecionar uma opção. O Realtor agora distingue retorno real de abertura de diálogo, e ignora retornos de uma sessão já encerrada.
- Renderização não publica listas temporariamente nulas; navegação por categoria recria apenas o conteúdo da página. Escape e botão fechar desmontam o tablet e liberam foco. Corrigida também a transformação herdada dos modais antigos.
- Nenhuma alteração em ox_doorlock nesta etapa.

## Aplicar
Reinicie a base em manutenção para carregar forge-housing e forge-realtor juntos. A coluna category é criada pelo fluxo de inicialização já existente do Housing. Não execute uma migração destrutiva nem apague imóveis.

## Teste no FiveM
1. Abra /housing: confira o prop e a animação de tablet e as cinco categorias.
2. Como boss: Gerenciar imóveis > Gerenciar > Editar trancas. Abra uma tranca, cancele o diálogo, volte ao tablet, feche o editor e navegue para Casas. Repita três vezes.
3. Feche com X e com Escape. A interface deve desaparecer, o tablet deve ser removido e o jogador deve recuperar controles. Reabra e teste novamente.
4. Cadastre imóveis de cada categoria (o teste pode usar apenas um imóvel e mudar sua categoria no editor). Confirme que aparecem na aba correta enquanto estão à venda e sem proprietário.
5. Reinicie/reconecte: confira que a categoria permanece. Verifique um imóvel antigo e ajuste sua categoria no gerenciamento se necessário.
6. Em uma conta comum: confira que o gerenciamento do boss não aparece, que imóveis comprados não entram no catálogo e que fotos/detalhes continuam acessíveis nos anúncios à venda.
7. Abra a ferramenta de posição/fotografia e volte ao painel. Ele deve recuperar o foco somente ao concluir/cancelar a ferramenta.

## Validação executada
Build Vite; sintaxe Lua dos arquivos alterados; testes Lua de onExit/seleção/retorno/Escape/resposta atrasada e persistência/validação das cinco categorias; teste Chromium do bundle real com chamadas NUI simuladas (gerenciamento, trancas, reabertura, categorias, detalhes, cadastro, X, Escape e restrição pública), sem erros de JavaScript. Revisão visual das capturas de catálogo e cadastro.
Não houve execução do servidor FiveM, alteração do banco ativo ou teste da animação dentro do jogo nesta sessão.
