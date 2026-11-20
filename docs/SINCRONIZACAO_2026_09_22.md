# Sincronização de imóveis — 22/09/2026

## Implementação

- Trancas são editadas e excluídas pelo ID permanente, validado contra o imóvel no servidor. Excluir uma porta não renumera nem renomeia as restantes; novas portas recebem a próxima numeração.
- O tablet envia apenas campos alterados. Uma edição de nome ou distância não envia o estado antigo da fechadura. Salvar sem mudanças não reaplica as portas.
- Campos editados incluem sua referência inicial. Se outro administrador já alterou o mesmo campo, o servidor recusa o rascunho desatualizado. Alterações independentes dos dados do imóvel são preservadas.
- Mudanças de portas secundárias preservam o ponto de carregamento dos móveis. Substituir a porta principal reconstrói a entrada.
- O estado operacional das fechaduras continua sob a sincronização existente do provedor. Nenhum arquivo do ox_doorlock foi alterado.
- Móveis e objetos de baú são publicados após persistência, com uma versão crescente. Proprietário, portadores de chave e visitantes com a área carregada recebem a mesma lista. Visitantes próximos do MLO se inscrevem mediante validação de proximidade no servidor.
- Clientes ignoram versões antigas ou duplicadas. Enquanto a área está carregada, uma conferência de versão a cada 15 segundos recupera atualizações perdidas. Sem diferença, não recebe nem reaplica a lista completa.
- Transferência e compra deixam de apagar a lista de móveis mantida pelo servidor. O conteúdo dos inventários dos baús continua sob o provedor de inventário; esta mudança sincroniza seus objetos e metadados de interação.

## Validação executada

Cada edição Lua foi verificada com luac. Os arquivos alterados também passaram pela compilação Lua 5.4. As extensões de hash do FiveM foram normalizadas apenas na cópia temporária usada para análise sintática.

Testes de regressão em Lua verificam IDs, alterações vazias, conflitos, preservação do estado de tranca, permissões, transferência, garagem e três observadores de móveis, incluindo recuperação de evento perdido, remoção de objeto e rejeição de versão antiga. Testes de navegador verificam a edição no tablet e que salvar os dados do imóvel não reenvia portas inalteradas nem o estado antigo da tranca. Build da NUI concluído; avisos existentes de acessibilidade permanecem.

## Validação pendente no FiveM

Com proprietário, jogador com chave e visitante no mesmo imóvel:

1. Abrir a edição, destrancar a porta por outro jogador e salvar somente sua descrição. Ela deve permanecer destrancada para todos.
2. Adicionar, excluir e recriar portas simples e duplas; conferir estado físico e cadeado nos três clientes.
3. Editar simultaneamente o mesmo campo em dois tablets: o segundo rascunho desatualizado deve ser recusado.
4. Adicionar, mover e remover móvel/baú; conferir posição, remoção e interação nos três clientes. Reentrar e reconectar para conferir persistência.
5. Transferir a propriedade e conferir móveis preservados e permissões atualizadas.

Os testes locais não executam o motor GTA, a rede real nem a interface do doorlock. Não certificam ausência absoluta de divergência em execução. Não houve reinício automático de recursos ou do servidor.
