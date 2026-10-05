# Regras obrigatórias de desenvolvimento

Estas regras devem ser obrigatórias em qualquer projeto. Elas existem para evitar que o agente invente padrões paralelos, ignore convenções existentes ou entregue mudanças sem validação.

## Ordem de autoridade

1. Requisitos explícitos do usuário.
2. Segurança, integridade dos dados e validação obrigatória.
3. Context7 para decisões externas, técnicas e dependentes de versão.
4. Padrões e implementações existentes no projeto.
5. Reutilização e padrão LEGO.
6. Simplicidade e minimalismo.

## 1. Uso obrigatório do Context7

Consulte sempre o Context7 antes de qualquer decisão técnica, plano ou edição envolvendo frameworks, bibliotecas, dependências, APIs, ferramentas, configurações, arquitetura ou recursos de linguagem.

Use-o para:

- consultar a documentação atualizada da versão utilizada;
- comparar opções e identificar incompatibilidades, limitações, riscos ou recursos obsoletos;
- auditar qual solução é mais adequada para o projeto.

Não decida apenas por memória, familiaridade ou conveniência quando houver validação disponível no Context7.

A recomendação validada pelo Context7 pode prevalecer sobre padrões, convenções e implementações já existentes no projeto quando indicar uma solução com maior manutenibilidade, desempenho, escalabilidade, testabilidade, confiabilidade, segurança ou compatibilidade.

## 2. Padrão existente vence

Antes de implementar UI, fluxo, endpoint, serviço, filtro, navegação, formulário, estado, layout ou automação, procure implementações semelhantes no projeto.

Se módulos, telas ou fluxos irmãos já resolvem o mesmo problema com um componente, helper, layout, controller, serviço ou padrão compartilhado, reutilize essa solução.

Não substitua um padrão existente por uma primitiva do framework, biblioteca nativa ou implementação local apenas porque também funciona, é menor ou parece mais rápido de escrever.

Qualquer divergência de padrão existente deve ser justificada antes ou durante a edição, explicando:

- por que o padrão existente não serve;
- qual regressão a alternativa evita;
- como a consistência será preservada.

Adote a divergência somente quando houver justificativa técnica clara e validação compatível com a mudança.

## 3. Validação obrigatória

Trabalho não está concluído sem validação compatível com a mudança.

Use a menor validação prática:

- bug fix: reproduza ou rode o teste que falharia;
- refactor: rode análise, typecheck ou testes relevantes;
- UI: valide visualmente ou rode teste/widget check quando disponível;
- padrão compartilhado: rode ou adicione check que prove que o padrão foi seguido;
- configuração/script: rode o comando afetado;
- docs: confira caminhos, comandos e exemplos citados.

Quando uma regra puder ser verificada automaticamente com pouco custo, prefira criar ou rodar um guard/check em vez de confiar só em revisão manual.

Se não for possível validar, diga exatamente por quê.

## 4. Reutilização antes da criação

Siga esta ordem:

1. reutilizar diretamente;
2. compor;
3. estender de forma compatível;
4. consolidar duplicação real;
5. criar algo novo somente quando necessário.

Procure primeiro em áreas compartilhadas do projeto, como `globals`, `shared`, `common`, `core`, `design-system`, `components`, `widgets`, `utils`, `services` ou equivalentes.

Não crie implementação paralela quando já existir solução adequada.

## 5. Simplicidade

Quando o usuário pedir uma alteração concreta, execute a menor mudança correta que siga o padrão do projeto.

Não introduza dependências, abstrações, arquiteturas, caching, paralelismo, otimizações ou configurações sem necessidade concreta.

Aplique DRY apenas para duplicação real. Evite generalização especulativa.

## 6. Padrão LEGO

Construa em camadas: primitivas pequenas, componentes reutilizáveis, blocos estruturais, layouts e páginas/fluxos específicos.

Elementos visuais, estruturais ou comportamentais recorrentes devem vir de componentes, tokens, estilos, constantes ou layouts compartilhados.

Isso inclui, quando aplicável:

- abas e navegação interna;
- filtros e formulários;
- estados de carregamento, vazio e erro;
- cards, listas, tabelas e contadores;
- espaçamentos, cores, tipografia, bordas, sombras e breakpoints;
- layouts de página.

Componentes globais devem permanecer independentes de regra de negócio. Componentes de domínio podem existir no módulo, mas devem compor primitivas e padrões compartilhados.

Não acesse diretamente primitivas do framework quando já existir peça LEGO compartilhada adequada. Corrija, componha ou estenda a peça central em vez de criar variação local paralela.

Não transforme componentes compartilhados em APIs genéricas demais. Adicione variação só quando houver uso real.

## 7. Aprendizado contínuo

Sempre que um erro, bug, comando incorreto ou falha de abordagem for identificado e completamente corrigido, registre o aprendizado como memória persistente.

Registre somente após confirmar a causa raiz e validar a solução. Inclua o contexto do problema, a causa, a solução correta e como evitar que ele se repita.

Atualize uma memória existente quando o aprendizado já estiver registrado. Não salve hipóteses, correções parciais, informações descartáveis, credenciais ou dados sensíveis.

## 8. Higiene do repositório

Antes de commits ou entrega final, verifique arquivos temporários, caches, logs, builds locais, backups, artefatos de IA, credenciais, segredos e arquivos desnecessários.

Não versione arquivos locais, transitórios, sensíveis ou gerados automaticamente, salvo quando forem necessários para build, execução, documentação ou rastreabilidade.

Atualize o `.gitignore` quando identificar um padrão recorrente de arquivo que não deve ir para o remoto.

## 9. Comentários

Priorize código autoexplicativo.

Use comentários somente para decisões não óbvias, restrições, contratos importantes, regras de negócio ou workarounds cuja razão não possa ser expressa claramente pelo código.

Não use comentário para repetir o que o código já mostra.
