# Painel, trancas e galeria — 21/09/2026

## Alterações
- Cadastro MLO: descrição opcional por entrada e distância entre 0,1 e 10 metros. Nome: `Endereço #ID 01 - Descrição`. Grupo continua `forge-housing`.
- Editar trancas também permite alterar descrição e distância. A descrição permanece ao transferir o imóvel ou atualizar suas chaves.
- Corrigida a atualização imediata no cliente ox_doorlock antes do primeiro cálculo de distância. Afetava portas simples criadas pelo Realtor.
- Properties mostra somente imóveis sem proprietário e à venda. Não oferece All Properties nem gerenciamento.
- Gerenciamento de propriedade lista todos os imóveis para a imobiliária, com busca, proprietário, preço, garagem e acesso ao editor/venda/exclusão conforme cargo.
- Galeria: até 12 fotos, captura no jogo com E e cancelamento com BACKSPACE. A primeira foto é a capa. Legendas e remoção disponíveis no cadastro e na edição.
- Captura usa screencapture; JPEGs são armazenados em `forge-realtor/gallery`. O banco guarda referências pequenas em extra_imgs. Imagens são carregadas sob demanda, sem serviço externo nem alteração de esquema SQL.
- Fotos removidas da galeria permanecem em disco; não são apagadas automaticamente. Inclua a pasta gallery e os KVPs da base nos backups. Preserve gallery ao atualizar o recurso.

## Aplicar e testar
1. Reinicie a base em manutenção para carregar juntos ox_doorlock, forge-housing e forge-realtor. Garanta `screencapture` iniciado antes de fotografar.
2. Com imobiliário autorizado, abra `/housing`. Em List New Property cadastre um MLO com uma porta simples e uma dupla. Defina descrições distintas e distâncias 0,1 e 2,5. Finalize.
3. Confira os nomes/grupo no doorlock e teste trancar/destrancar como proprietário, autorizado e jogador sem chave. O F8 não deve mostrar comparação entre nil e número, inclusive logo após criar ou editar.
4. Edite descrição/distância em Gerenciamento > Gerenciar > Editar trancas. Troque o proprietário e reconecte: o nome e a distância devem permanecer.
5. Abra Gerenciamento: confira nome do proprietário, valor, garagem, busca e ações do seu cargo. Teste um imobiliário de cargo menor e um jogador comum.
6. Como jogador comum, Properties deve mostrar apenas imóveis à venda e sem proprietário. Compre um imóvel: ele deve sumir do catálogo, mas continuar no gerenciamento.
7. No cadastro, clique Fotografar imóvel, enquadre e pressione E. Faça duas fotos, edite legendas e remova uma. Cancele uma captura com BACKSPACE: o painel deve voltar sem perder os campos.
8. Salve, abra detalhes em outro jogador e confira capa/galeria. Reinicie e confira novamente. Teste também fotografar um imóvel já cadastrado pelo editor.
9. Pare screencapture e tente fotografar: deve aparecer mensagem explicativa e o painel deve voltar. Reinicie screencapture depois.

## Validação local
Build Vite concluído. Sintaxe Lua 5.4 e testes com ambiente FiveM simulado: cadastro simples/duplo, metadados/distâncias, atualização antes do cálculo de proximidade, permissões de captura, referências locais e vinculação ao imóvel. Teste JavaScript cobre gravação/leitura JPEG e rejeição de caminhos/imagens inválidos. Testes anteriores de chaves, transferência e garagem também passaram.
A captura real, aparência e interação física precisam da verificação no jogo acima; não foram executadas nesta sessão.
