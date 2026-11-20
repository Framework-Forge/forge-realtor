# Captura física das portas — 22/09/2026

Relato: cadeado e som mudam, mas a folha permanece livre. A causa exata no motor GTA ainda requer diagnóstico em execução; não foi reproduzida neste ambiente.

Foi encontrada e corrigida uma fragilidade no seletor do Realtor: o registro temporário era removido no mesmo frame, sem esperar a física carregar ou confirmar a posição fechada. Agora a captura espera a física, fecha e confirma por três frames, mantém a orientação exata e libera seu registro temporário antes de continuar. Cada captura usa um hash diferente. Timeout, cancelamento e erro liberam o registro; uma porta sem física confirmada não é aceita. Cancelar a segunda folha também descarta a primeira.

Referência da Cfx: estados físicos não são aplicados até DoorSystemGetIsPhysicsLoaded retornar true:
https://github.com/citizenfx/natives/blob/master/OBJECT/DoorSystemSetDoorState.md

Nenhum arquivo do ox_doorlock foi alterado. Seus pontos de integração foram consultados apenas para verificar os dados recebidos e disponibilizar um diagnóstico somente de leitura.

## Teste no servidor

Após carregar a versão atual do forge-realtor, teste selecionar novamente uma tranca simples e uma dupla. A correção da captura vale para novas seleções; não reescreve coordenadas de portas já cadastradas.

Antes de excluir uma tranca com defeito, o boss pode usar `/realtor_doorsdiag ID_DO_IMOVEL` perto das portas e repetir depois de acionar o cadeado. O F8 informa estado no servidor, estado nativo, física, modelo, coordenadas, entidade, congelamento e possível registro conflitante. O comando não altera portas e não gera logs periódicos.

Validação: luac e compilação Lua 5.4 de todos os Lua alterados; testes Lua da captura com carregamento atrasado, fechamento, timeout, cancelamento, falha nativa e limpeza. Regressões anteriores de Housing/Realtor passaram. Estes testes simulam as natives; não substituem a verificação da física real no FiveM.
