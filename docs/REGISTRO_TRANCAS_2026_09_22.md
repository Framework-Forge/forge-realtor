# Trancas adicionadas durante edição — native-handoff-2

## Evidência

O teste do imóvel 20 confirmou as portas 78–82 com registro/física nativos, mas as novas 83–84 não registradas, apesar de possuírem cadastro e cadeado. O reenvio anterior via editDoor não foi suficiente no teste informado. A origem exata da perda do registro no provedor ainda não foi reproduzida no motor GTA neste ambiente.

## Implementação atual

Ao adicionar uma tranca, o Housing envia a todos os clientes um evento contendo apenas os novos IDs. O módulo client/door_registration.lua consulta a configuração vigente no servidor do provedor e registra somente folhas nativas ausentes, reutilizando exatamente hash, modelo e coordenadas do provedor. Portas rotate/slide são ignoradas porque não usam esse registro nativo.

A espera pela física é limitada. O estado inicial vem do servidor; eventos mais recentes de trancar/destrancar prevalecem durante a espera. Exclusão ou substituição da configuração cancela trabalhos antigos. Operações posteriores continuam no doorlock com o mesmo hash. Não há rotina periódica sobrescrevendo estados nem um novo ID de fechadura.

O export editDoor deixou de ser usado para a recuperação manual. O servidor valida boss, vínculo do ID com o imóvel e limita pedidos repetidos. A recuperação solicita a mesma aplicação pontual aos clientes. Nada muda nos arquivos do ox_doorlock.

## Carregamento e teste

Carregar as versões atualizadas de **forge-housing e forge-realtor**. O manifesto do Housing inclui o novo módulo client/door_registration.lua; atualizar somente o Realtor não carrega esse módulo.

Perto das portas existentes: `/realtor_doorsrefresh 20`, depois `/realtor_doorsdiag 20`. A primeira linha deve apresentar `serverVersion=native-handoff-2 clientVersion=native-handoff-2`. Caso apareça old, a versão correspondente ainda não está carregada.

Adicionar uma nova porta simples e uma dupla pelo tablet. O registro ausente é completado automaticamente para todos os clientes que receberam o evento, sem comando manual. Conferir trancar/destrancar, exclusão e recriação, tanto para o criador quanto para outro jogador presente. O cadastro continua preservado se a confirmação local falhar; há aviso, evitando duplicar portas.

## Validação local

Cada alteração Lua passou pelo luac, além da compilação Lua 5.4. Testes com corrotinas e três clientes simulados cobrem registro ausente simples/duplo, preservação de hashes, aplicação apenas da folha ausente, evento de destrancar durante a espera física, cancelamento por exclusão, ausência de trabalho para portas saudáveis ou personalizadas, origem do evento e consulta atual do estado. Regressões de Housing/Realtor passaram. Hashes do ox_doorlock continuam inalterados.

Esses testes não executam GTA/FiveM nem reproduzem sua rede real. A validação em jogo permanece pendente. Nenhum recurso foi reiniciado automaticamente.

## Correção de permissões — native-handoff-2

A atualização de chaves e administradores chama SyncDoorAccess, que pode substituir o objeto de porta no cliente pelo export editDoor. Antes desta correção, o cliente só acompanhava portas que já tinham recebido ensureDoorRegistration durante sua sessão. Portas carregadas ao conectar não necessariamente estavam nesse conjunto; uma alteração de permissões podia deixá-las sem recuperação automática.

As duas chamadas de edição de configuração do Housing agora passam por editHousingDoor: primeiro atualizam o provedor e depois enviam ensureDoorRegistration para todos os clientes. Isso cobre conceder/revogar chave, conceder/revogar administrador, transferência/remoção de proprietário quando alteram os acessos, e edição de nome/distância/autolock. Nenhum estado de tranca é incluído nessa edição; a recuperação consulta o estado vigente. Acesso sem mudanças continua sem reenvio.

Novos testes exercitam os callbacks reais de concessão/revogação e o evento de recuperação para todos, além de três clientes recém-conectados sem acompanhamento anterior, em estado trancado e destrancado. Luac, Lua 5.4 e regressões passaram. Não houve alteração no ox_doorlock nem reinício automático. Esta correção precisa carregar a nova versão do forge-housing em servidor e clientes; o forge-realtor não teve alteração de runtime nesta etapa.
