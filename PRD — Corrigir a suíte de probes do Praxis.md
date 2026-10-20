# PRD — Corrigir a suíte de probes do Praxis

Praxis · 19/10/2026 · Status: rascunho · Complementa o PRD “F3 não interrompe o macro em execução”

## 1. Resumo e interpretação do pedido

Interpretei “corrigir os probs” como corrigir os **probes** (`tests/probes/*.ahk` e os checks em `tests/checks/`). Se você quis dizer outros problemas, diga quais e eu refaço o escopo.

Não consegui executar os probes: eles exigem Windows e `AutoHotkey64.exe`, e esta análise rodou em Linux. Por isso este PRD não traz a lista de probes que falham. Ele lista defeitos que encontrei lendo o código e rodando os checks em Python, e define como obter a lista real antes de qualquer correção.

## 2. Problema

A suíte de probes deveria ser o filtro mecânico antes de gastar uma rodada de 1 a 3 minutos no MV2000i. Hoje ela tem quatro fraquezas que reduzem a confiança no resultado:

- Ela não pegou o bug do F3, porque o teste exercita o handler isolado e não o disparo real do atalho.
- Uma rodada limpa fora do MV nunca fica verde.
- Alguns probes dependem de arquivos que só existem depois de um build.
- Um dos gates não roda sem um arquivo que não veio no pacote analisado.

## 3. Evidências

**Rodei os checks em Python** (`tests/checks/`):

- Passaram: `configuracao_orfa` (127 membros, 0 órfãos), `estado_global` (3 mapas encapsulados), `marcadores_texto` (29 conferidos), `coordenadas_tela` (0 literais fora de `constantes.ahk`), `prazos_decorrido` e `distribuicao_imagens` (29 imagens).
- `ui_contrato`: terminou com **NÃO PROVADO**, porque não havia Chrome ou Edge; só o `node --check` passou. Não verifiquei o código de saída do script.
- `probe_includes`: não roda, falha no `import ahk_inventario`. O script espera esse módulo em `.agents/`, e o `.gitignore` versiona essa pasta, mas ela não estava no zip.

**Leitura do código:**

- `tests/probes/ponte_ui.ahk` (linhas \~346–350) liga o atalho, inicia a execução e chama `AtalhoPararMacro()` diretamente. Isso prova que o handler muda o estado, mas não que o `$F3` consegue disparar com uma thread de macro rodando.
- `tests/checks/rodar_probes.py`: o `status` `SKIP` é reconhecido, mas a conta final usa `s != "OK"` e trata `SKIP` como falha. O docstring diz que probes que exigem MV contam como falha fora dele, “esperado”. Resultado: a rodada sempre sai com código 1 em máquina sem MV. Há 8 probes nessa situação ou parecida: `ocr`, `ocr_degradacao`, `envio_ocr_parser`, `envio_popup_ocr`, `impressao_mv`, `impressao_envio_mv`, `relatorio_mv` e `relatorio_ler_edit1`. Quais deles realmente precisam do MV e quais só do OCR do Windows não foi verificado.
- `ponte_ui.ahk`, `registro.ahk` e `integridade_pacote.ahk` incluem arquivos de `build\generated\` (`Praxis_Version.ahk`, e no caso do último também `Praxis_IntegrityManifest.ahk` e `Praxis_RuntimeImages.ahk`). `build/` está no `.gitignore` e `tools/build-praxis.ps1` é o único lugar que os gera. Num checkout limpo, esses três probes morrem na carga e o runner só vê `SEM_MARCADOR`.
- O runner joga `stderr` fora (`DEVNULL`). Quando um probe morre na carga, o diagnóstico é apenas “travou ou diálogo de `#Warn`”.
- Todos os 63 probes têm include válido, à exceção dos cinco includes de `build\generated\` acima, e todo arquivo de `lib/` é incluído por pelo menos um probe.

## 4. Objetivos e não objetivos

**Objetivos**

- Saber, com uma rodada real no Windows, quais probes passam, falham ou travam, e por quê.
- Uma rodada fora do MV que termine verde quando nada está quebrado, separando o que precisa do MV.
- Um probe que reproduz o F3 pelo atalho real, durante uma thread de macro.
- Probes que não dependem de build manual, ou que falham com mensagem clara dizendo o que falta.
- Todos os gates rodáveis a partir do que está no repositório.

**Não objetivos**

- Reescrever probes que passam.
- Enfraquecer um probe para ele passar: um probe vermelho só é corrigido depois de decidir se o erro está no probe ou no código.
- Substituir a rodada no MV; o filtro mecânico vem antes dela, não no lugar dela.

## 5. Requisitos

1. **Diagnóstico primeiro.** Rodar `rodar_probes.py` na máquina Windows, guardar a saída completa e classificar cada falha em: defeito do probe, defeito do código, pré-condição ausente (MV, build, Chrome/Edge).
2. **Runner com três resultados.** `OK`, `FALHA` e `PULADO`. `PULADO` não derruba o código de saída, mas aparece no resumo com o motivo. Um probe que exige MV declara isso de forma explícita, em vez de o runner deduzir pelo nome do arquivo.
3. **Dependência de build explicitada.** Os três probes que incluem `build\generated\` passam a ter uma de duas saídas, a escolher na pergunta 3: o runner gera esses arquivos antes de rodar, ou o probe avisa com `PULADO` e o motivo quando eles não existem.
4. **Causa visível quando o probe morre na carga.** O runner captura o `stderr` (ou o texto do diálogo) em vez de descartá-lo, para que `SEM_MARCADOR` aponte o arquivo e a linha.
5. **Probe do F3 real.** Agenda uma macro falsa por `ExecutarMacroAgendado`, faz `Send("{F3}")` de dentro dela e espera em `Aguardar`. Deve **falhar** no código atual e passar depois da correção do outro PRD. Um segundo caso faz o mesmo com a mensagem `parar_macro` da UI.
6. **Gate de `Critical`.** Um check em `tests/checks/` que recusa `Critical` ligado em volta da chamada ao macro, para a regressão não voltar sem aviso.
7. **Gates rodáveis.** Confirmar onde fica `ahk_inventario.py` no repositório e garantir que `probe_includes.py` roda a partir do checkout. Para `ui_contrato`, deixar claro no resultado (e no código de saída, se couber) quando o comportamento não foi provado.

## 6. Ordem de execução

Um commit por passo, filtro mecânico antes de qualquer rodada no MV.

1. Diagnóstico da rodada atual (requisito 1). Sem alteração de código.
2. Runner com `PULADO` e captura de erro (requisitos 2 e 4).
3. Dependência de build (requisito 3).
4. Gates rodáveis (requisito 7).
5. Probe do F3 real, vermelho no código atual (requisito 5). Esse passo entrega o item 1 do plano de validação do PRD do F3.
6. Correção do F3 (PRD próprio) e probe verde.
7. Gate de `Critical` (requisito 6).
8. Correção dos probes que o diagnóstico classificou como defeito do probe ou do código, um por commit, com a decisão registrada.

## 7. Critérios de aceite

- Uma rodada completa na máquina Windows, sem MV e sem build, termina com código 0 e mostra o resumo `OK`, `PULADO` e `FALHA` com o motivo de cada pulo.
- Nenhum probe aparece como `SEM_MARCADOR` sem mensagem de causa.
- O probe do F3 real falha antes da correção e passa depois, sem alteração do probe entre as duas execuções.
- Todos os checks de `tests/checks/` rodam a partir do checkout limpo.
- A lista de causas do diagnóstico está registrada, e cada falha tem um destino: corrigida, pulada com motivo ou aceita com justificativa.

## 8. Riscos

- **`PULADO` virar desculpa.** Um probe que deveria rodar passa a ser pulado sem ninguém perceber. Mitigação: o resumo lista cada pulo com motivo, e a lista de probes que exigem MV fica explícita e curta.
- **O diagnóstico revelar defeitos de código, não de probe.** Esses seguem o fluxo de bug, com causa raiz confirmada e registro de aprendizado, e não entram aqui como ajuste de teste.
- **Gerar arquivos de build no runner** pode mascarar erro do próprio build. Por isso a opção de gerar deve falhar alto se a geração falhar.
- **Probes de GUI e OCR** dependem de janela, foco e do Windows; podem ser instáveis em máquina de desenvolvimento diferente do setor.

## 9. Perguntas em aberto

1. Quais probes estão falhando hoje, e o que você já viu como erro? Se já tiver a saída do `rodar_probes.py`, ela substitui o passo 1.
2. Dos 8 probes `_mv` e de OCR, quais exigem mesmo o MV aberto e quais só o OCR do Windows?
3. Prefere que o runner gere os arquivos de `build\generated\` ou que os três probes sejam pulados quando eles faltam?
4. Onde fica `ahk_inventario.py` no seu repositório? Ele não veio no zip.
5. Neste PRD, “probs” é mesmo probes?
