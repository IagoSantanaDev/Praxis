# PRD — F3 não interrompe o macro em execução

Praxis · 19/10/2026 · Status: rascunho · Causa provável identificada no código, ainda não reproduzida (ver seção 4)

## 1. Resumo

Durante a execução de um macro, apertar F3 deveria ter o mesmo efeito do botão Parar (decisão de 07/10/2026). Hoje o macro continua rodando até terminar sozinho. A leitura do código aponta que a thread do macro roda inteira sob `Critical`, o que impede o AutoHotkey de iniciar a thread do atalho enquanto o macro executa.

## 2. Problema

- **Sintoma:** F3 pressionado com um macro rodando não muda o estado para `parando`, o macro não lança `ParadaSolicitada` e termina normalmente (ou por erro).
- **Impacto:** o operador perde a única saída rápida quando o macro está agindo errado no MV2000i (conta errada, tela inesperada). Como os macros gravam no MV (ex.: F10 da Baixa), cada minuto sem poder parar aumenta o trabalho de desfazer.
- **Regressão:** o F3 funcionou na entrega de 07/10. O comentário em `AgendarExecucao` mostra que o desenho original contava com o `Sleep` do macro para deixar o pedido de parada chegar; o `Critical` em `ExecutarMacroAgendado` anula essa premissa.
- **A confirmar:** o botão Parar da interface usa o mesmo caminho de mensagens e provavelmente sofre do mesmo problema. Não foi relatado, então precisa ser testado.

## 3. O que o código mostra

- `lib/base/configuracao.ahk`: `TeclaPararMacro` é `$F3`, registrada com `Hotkey(..., "On")` em `AtivarAtalhoParada` (`lib/infra/execucao_macro.ahk`) ao agendar a execução e desligada no `finally` ao fim.
- `lib/infra/execucao_macro.ahk`, `ExecutarMacroAgendado`: chama `Critical` na primeira linha, roda `ExecutarMacro(entrada, parametros)` (todo o macro, de forma síncrona), e só faz `Critical "Off"` no fim, depois de finalizar o resultado e notificar a UI.
- `lib/infra/recepcao_ui.ahk`, `AtalhoPararMacro`: o handler do F3 chama `MarcarParando()`, que muda o estado para `parando`. Ele só roda se o AutoHotkey conseguir iniciar a thread do atalho.
- `lib/base/execucao/parada.ahk`: `VerificarParada()` lança `ParadaSolicitada` quando o estado é `parando`. É chamado em `Aguardar` e `AguardarAusenciaEstavel` (`lib/base/mv/esperas.ahk`) a cada ciclo de 50 ms (`PollEsperaMs`).
- `tests/probes/ponte_ui.ahk` (linhas \~346–350): o teste do F3 chama `AtalhoPararMacro()` diretamente, fora de qualquer thread crítica. Ele prova que o handler muda o estado, mas não que o atalho consegue disparar durante um macro.

## 4. Causa provável

Pela documentação do AutoHotkey v2 (consultada via Context7), uma thread com `Critical` ligado não é interrompida por outras threads (hotkeys, timers, callbacks de mensagem) e só vira interrompível enquanto um diálogo está aberto. O macro roda em `Critical` do início ao fim, e a thread do `$F3` fica na fila até o `Critical "Off"` final. Quando ela finalmente roda, o macro já terminou e `MarcarParando()` não tem efeito (o estado já saiu de `rodando`).

O mesmo vale para a mensagem `parar_macro` vinda do WebView2, que entra por `ReceberMensagemPonteUI`.

Não consegui executar AutoHotkey no ambiente desta análise (Linux), então a causa não foi reproduzida. O plano de validação (seção 8) começa por reproduzir antes de corrigir.

## 5. Objetivos e não objetivos

**Objetivos**

- F3 durante qualquer macro leva o estado a `parando` e o macro termina com a categoria `parado`, dentro do prazo definido nos critérios de aceite.
- O botão Parar da interface tem o mesmo comportamento.
- Fora da execução de um macro, F3 continua sem efeito no Praxis e livre para outros programas.
- A mudança é a menor possível e não enfraquece a proteção de estado que o `Critical` foi colocado para dar.

**Não objetivos**

- Mudar o comportamento já decidido de Parar: a tela do MV fica como está, sem desfazer nada.
- Mudar o contrato com a UI, os níveis de mensagem ou a tecla de parada.
- Interromper no meio de uma ação do MV (um `Send` ou uma leitura de OCR em andamento): a parada continua sendo checada nos pontos de espera compartilhados.

## 6. Requisitos

1. A thread do macro deve ser interrompível pelo atalho de parada e pela mensagem `parar_macro` enquanto o macro executa.
2. As mutações de estado que hoje dependem do `Critical` (`IniciarExecucao`, `AdicionarItem`, `FinalizarMacro`, `EncerrarExecucao`, notificação final à UI) continuam sem interrupção.
3. O atalho continua ativo só durante a execução e é desligado antes da finalização.
4. Depois da parada, a janela do Praxis volta para a frente e o log registra a categoria `parado`.
5. Um probe automatizado cobre o caso real: F3 chegando enquanto uma thread de macro roda.

## 7. Opções de solução

**A. Tirar o `Critical` do macro e deixá-lo só na finalização (recomendada)**

Remover o `Critical` do início de `ExecutarMacroAgendado` e ligá-lo logo depois de `DesativarAtalhoParada`, cobrindo `FinalizarMacro`, `callbackConclusao` e o `EncerrarExecucao`. Os handlers de F3 e de `parar_macro` já têm `Critical` próprio. Durante o macro, o handler só escreve a chave `estado`, enquanto `AdicionarItem` só lê `estado` e empilha em `itens`; como o AutoHotkey só interrompe entre linhas, não há corrida entre os dois. É uma mudança de poucas linhas, em um único arquivo, e volta ao desenho original descrito no comentário de `AgendarExecucao`.

**B. Manter o `Critical` e abrir janelas de interrupção em `VerificarParada`**

Trocar para `Critical "Off"`, `Sleep -1` e `Critical` dentro de `VerificarParada()`. Também é pequeno e central, mas só funciona nos trechos que chamam `VerificarParada`; em qualquer trecho longo sem esse ponto (por exemplo um `Send` demorado), o F3 continua preso. Boa como reforço, fraca como solução única.

**C. Ler a tecla F3 por polling em `VerificarParada`**

Usar `GetKeyState("F3", "P")` na própria thread do macro. Funciona mesmo com `Critical`, mas perde toques mais curtos que o intervalo entre checagens, não resolve o botão Parar e cria um segundo caminho de parada. Não recomendada.

**Recomendação:** opção A. Se o probe da seção 8 mostrar que algum trecho ainda segura o F3, somar a opção B.

## 8. Plano de validação

1. **Reproduzir antes de corrigir.** Criar um probe em `tests/probes/` que agenda uma macro falsa por `ExecutarMacroAgendado`; a macro faz `Send("{F3}")` e depois entra em `Aguardar` com prazo longo. Antes da correção o probe deve falhar (o `Aguardar` só sai por prazo); depois deve terminar com `ParadaSolicitada` em poucos ciclos de 50 ms. Esse probe cobre a lacuna do teste atual, que chama o handler diretamente.
2. **Mesmo probe para a mensagem `parar_macro`**, para saber se o botão Parar também estava afetado.
3. **Filtro mecânico:** rodar `rodar_probes.py` e os checks de `tests/checks/` antes de gastar uma rodada no MV.
4. **Teste real no MV2000i** (uma rodada de 1 a 3 minutos, com contas reais e reversíveis): iniciar o Remessa por Protocolo, apertar F3 no meio, conferir visualmente que o macro para, que a UI mostra o resultado `parado` e que a janela do Praxis vem para a frente.
5. Repetir o teste real com ao menos um macro de outro tipo (por exemplo Fechar&XML) e com o botão Parar.

## 9. Critérios de aceite

- F3 apertado durante a execução de cada macro do catálogo muda o estado para `parando` e encerra o macro com a categoria `parado`.
- O tempo entre o F3 e a parada é de no máximo um ciclo de espera (50 ms) mais a ação do MV em andamento. O prazo máximo aceitável precisa ser confirmado (pergunta 1).
- O botão Parar produz o mesmo resultado.
- Depois do fim do macro, F3 não é capturado pelo Praxis.
- O log do macro termina com a linha de parada e o resumo dos itens já processados.
- Probes e checks passam; nenhum probe existente foi alterado só para passar.

## 10. Riscos

- **Parada no meio de um passo que grava no MV (ex.: F10 da Baixa).** O comportamento atual de "detectar se já foi feito" cobre a reexecução; o teste real deve incluir uma parada próxima desse ponto.
- **Corrida entre F3 e o fim natural do macro.** Se o F3 chegar depois do retorno do macro e antes de `DesativarAtalhoParada`, o estado vira `parando` com um resultado normal. `NotificarConclusaoMacroUI` e `EstadoFinalDaCategoria` já aceitam os dois estados, e o resultado vem da categoria do macro, não do estado.
- **Outras mensagens da UI passam a poder rodar durante o macro** (hoje ficam presas). `IniciarExecucao` já recusa uma segunda execução, mas é preciso conferir `recarga` da UI no meio de um macro.
- **`$F3` com o MV em foco.** O MV não usa F3, mas o teste real confirma que o Oracle Forms não consome a tecla antes do hook.

## 11. Perguntas em aberto

1. Qual o prazo máximo aceitável entre apertar F3 e o macro parar (sugestão: 2 segundos)?
2. O botão Parar também deixou de funcionar? Se sim, o problema é anterior ao F3.
3. O problema aparece em todos os macros ou só em algum (por exemplo o que passa mais tempo em `Send`)?
4. Desde quando acontece: depois de qual alteração o `Critical` foi parar em `ExecutarMacroAgendado`? O zip não traz histórico do git, então essa informação só existe com o usuário.

## 12. Depois da correção

Com a causa raiz confirmada pelo probe, registrar o aprendizado em `.agents/decisoes-arquitetura.md` (regra 7 do AGENTS.md): contexto, causa (`Critical` cobrindo toda a thread do macro), solução e como evitar repetição, incluindo um check mecânico em `tests/checks/` que recuse `Critical` ligado em volta da chamada ao macro.
