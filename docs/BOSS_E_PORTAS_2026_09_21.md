# Correção da integração de portas e painel do boss

Nenhum arquivo de ox_doorlock foi alterado nesta revisão. Os hashes dos arquivos Lua foram comparados antes/depois.

## Portas
O seletor do Realtor agora segue a preparação usada pelo cadastro padrão do doorlock antes de ler posição/rotação. O servidor preserva a rotação e envia distância inicial temporária e a lista completa de moradores autorizados já na criação. A sincronização de acesso não reenvia o cadastro quando nome e permissões permanecem iguais.
A distância inicial temporária é apenas um valor de execução para o primeiro cálculo de proximidade, não modifica maxDistance. A distância de interação configurada continua independente.

## Boss e tabela
O servidor verifica o emprego cadastrado em RealtorJobs e isboss (no emprego, no cargo ou na definição de cargos do framework). Não exige estar em serviço. Não concede acesso ao painel apenas por ter ACE administrativo ou cargo numericamente alto sem marcação de boss.
A lista vem diretamente do servidor e inclui imóveis vendidos e disponíveis. Endereço, descrição resumida, região/modelo, proprietário, preço, garagem e situação aparecem em uma tabela compacta. O boss pode usar todas as opções do editor sem bloqueio pelo nível mínimo de cada ação. O catálogo público continua separado.

## Teste no FiveM
1. Reinicie a base em manutenção, preservando sua versão de ox_doorlock.
2. Entre como boss da imobiliária e abra /housing > Gerenciamento de propriedade. Confira imóveis existentes, nomes dos proprietários e busca.
3. Entre como funcionário sem isboss ou administrador de outro emprego: o painel não deve aparecer e as chamadas de gestão devem ser recusadas pelo servidor.
4. Cadastre uma porta simples e uma dupla. Teste trancar/destrancar e veja se o cadeado acompanha o estado físico. Teste também com outro jogador autorizado.
5. Conceda/revogue chave e transfira a casa. Confirme que o antigo proprietário perde acesso e o novo recebe. Repita após reconectar.
6. Se uma porta antiga continuar presa mas uma nova funcionar, registre qual imóvel/porta para comparar os dados persistidos antes de qualquer recadastro. Não apague os imóveis para testar.

Validação local: sintaxe Lua, regressões de criação simples/dupla, rotação, permissões iniciais, ausência de atualizações redundantes, transferências, boss e compilação da interface. Não houve execução dentro do FiveM nesta sessão.
