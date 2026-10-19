# PRD — Rastreio por remessa/protocolo no log e ações visíveis em erro fatal

Status: entendimento confirmado em entrevista (Q1–Q20, 2026-10-19). Nada foi implementado.
Base analisada: `Praxis.zip` (lib/base/execucao/registro.ahk, lib/infra/encerramento.ahk, lib/ui/index.html, macros e telas).

---

## 1. Problema

### P1 — Linhas do log em arquivo não dizem a que remessa/protocolo pertencem
Os detalhes saem como `[10:30:00] Conta 13273872 inserida na remessa.`. Só os separadores `>>> Fluxo de tela: … | remessa=… | inicio` e `<<< … | fim` trazem o número, e o fluxo de impressão não traz nenhum.

### P2 — UI: o número do grupo não aparece na linha fina e alguns itens carregam a remessa errada
- A linha fina entre grupos (`.ll-grupo`, `border-top`) é só um traço, sem texto.
- Itens de conta que **não** entram na remessa saem com o número da remessa: as recusas do FFCV (`MontarRemessa` usa `RotuloDaRemessa(numeroRemessa, [protocolo])`), a conta de outro convênio e as devolvidas (rótulo da remessa, com todos os protocolos juntos quando há vários).
- No `unir_remessas`, o aviso de remessa de origem sem conta sai como `origem | —`, mas o cabeçalho do manifesto é `Atual | Origem | Descrição`.

### P3 — Erro fatal deixa a UI sem nenhuma informação das ações já feitas no MV
Causa confirmada no código:
- `lib/telas/ffcv_remessa/partes.ahk` não tem nenhum `Registrar()`: criar remessa, salvar (F10), inserir conta, desvincular e excluir não deixam rastro nenhum.
- Os itens da UI (`AdicionarItem`) só nascem nos macros depois que `InserirContasNaRemessa` devolve o resultado. Um `ErroFatal` no meio perde tudo.
- `RegistrarFimFluxo` e `Registrar(... "protocolo gerado" ...)` só rodam no caminho feliz.
- A UI (`ahk.receive`) só mostra `registro` de nível aviso/erro e o `fim`; `etapa` e detalhe vão só para o arquivo.

Resultado: depois de remessa criada, contas inseridas, protocolo salvo, contas desvinculadas ou remessa excluída no MV, um fatal mostra só a mensagem de erro, e o operador não sabe o que já foi gravado.

---

## 2. Objetivos e não objetivos

**Objetivos**
1. Toda linha de detalhe do log em arquivo identifica remessa e protocolo.
2. A UI mostra o identificador principal do grupo, por extenso, no meio da linha fina.
3. Itens de conta que não vão para a remessa deixam de carregar número de remessa.
4. Em erro fatal, a UI mostra as ações importantes já confirmadas no MV.
5. O arquivo registra cada ação no momento em que ela é confirmada, inclusive conta a conta.

**Não objetivos**
- Não mostrar a lista de contas inseridas na UI (só a quantidade).
- Não mudar o caminho feliz da UI: no sucesso ficam os itens de hoje.
- Não mudar a decisão 1.89: fluxo de tela não fala com a UI; nível e texto dos itens são do macro.
- Não mudar o contrato do item (`nivel`, `rotulo`, `mensagem`).

---

## 3. Decisões tomadas

| # | Decisão | Origem |
|---|---|---|
| D1 | Arquivo: prefixo `remessa \| protocolo \| ` logo depois do horário | Q1 |
| D2 | O prefixo vem de um **contexto de log**: o macro declara remessa/protocolo atuais e `Registrar()` prefixa sozinho | Q2 |
| D3 | Linha de conta leva só o protocolo a quem a conta pertence | pedido inicial, Q14 |
| D4 | Linha que não é de uma conta (remessa criada, salva, fechada, XML, impressão) leva a **lista** dos protocolos do grupo | Q17 |
| D5 | Rótulo `— \| protocolo da conta` para: as quatro recusas do FFCV, conta de outro convênio, devolvidas e os itens sobre o momento da baixa | pedido inicial, Q4 |
| D6 | `unir_remessas`: remessas de origem passam a `— \| origem` (aviso, desvincular, excluir) | Q19 |
| D7 | Linha fina da UI com o identificador principal por extenso (`Remessa 12345`, `Protocolo 3338055`), mantendo o prefixo em cada linha | Q3, Q13 |
| D8 | O manifesto de cada macro declara a coluna principal; a UI lê o valor do rótulo | Q16 |
| D9 | A linha fina só aparece quando o principal muda para valor diferente de `—`; item com `—` fica no grupo aberto; itens iniciais ficam sem linha fina | Q15, Q18 |
| D10 | Substitui o agrupamento por rótulo (Q8): grupos são sequências consecutivas pelo principal | Q15, Q18 |
| D11 | Ações importantes chegam à UI num erro fatal por um **diário de execução** preenchido pelas telas na hora da ação e convertido em itens pelo macro num `finally` | Q5 |
| D12 | O diário só vira item na UI no erro fatal; no caminho normal ficam os itens de hoje | Q9 |
| D13 | Contas inseridas aparecem na UI só como quantidade | Q6 |
| D14 | Rótulos dos itens do diário: remessa criada/salva/contas inseridas `remessa \| protocolos do grupo`; desvincular/excluir remessa `remessa \| —` (no unir, `— \| origem`); protocolo salvo `protocolo \| remessas` | Q12, Q19 |
| D15 | Arquivo registra cada ação confirmada, inclusive conta a conta | Q10 |
| D16 | Vale para todos os macros que usam FFCV, Envio e Baixa | Q7 |
| D17 | Entrega do PRD em `.md` | Q11 |

---

## 4. Identificador principal por macro

| Macro | Cabeçalho (manifesto) | Principal | Linha fina |
|---|---|---|---|
| `remessa_protocolo` | `Remessa \| Protocolo \| Descrição` | 1ª coluna | `Remessa 12345` |
| `unir_remessas` | `Atual \| Origem \| Descrição` | 1ª coluna (remessa nova) | `Remessa 12345` |
| `protocolacao_documentos` | `Protocolo \| Remessa \| Descrição` | 1ª coluna | `Protocolo 3338055` |
| `fechar_e_xml` | (sem cabeçalho; rótulo = remessa) | única coluna | `Remessa 12345` |
| `baixa_documentos` | (sem cabeçalho; rótulo = protocolo) | única coluna | `Protocolo 3338055` |

Rótulos de uma coluna só (sem ` | `) usam essa coluna como principal.

---

## 5. Requisitos funcionais

### RF1 — Contexto de log (arquivo)
- Estado privado em `registro.ahk`, acessado por funções, como `registro_execucao` (`tests/checks/estado_global.py` cobra o padrão). Nomes sugeridos: `DefinirContextoRegistro(remessa, protocolos)` e `LimparContextoRegistro()`.
- Dentro de um contexto, `Registrar()` escreve `[HH:mm:ss] <remessa> | <protocolo> | <texto>`. Valor ausente vira `—`.
- O contexto é aberto e fechado com `try/finally`: nenhuma linha de outro grupo pode herdar o contexto anterior, nem depois de erro.
- O contexto é zerado em `IniciarExecucao`.
- Contexto em camadas: o macro define o grupo (remessa e protocolos); no laço de contas, o dono da conta substitui a coluna do protocolo, e restaura o grupo ao sair.

### RF2 — O que cada linha leva

| Tipo de linha | Coluna remessa | Coluna protocolo |
|---|---|---|
| Conta (inserida, recusada, desvinculada) | remessa, se já existir | protocolo dono da conta |
| Remessa criada/salva/fechada, XML, impressão | remessa, se já existir | lista dos protocolos do grupo |
| Baixa de um protocolo (coleta, F10) | `—` | protocolo |
| Envio, antes do protocolo existir | remessa de origem da conta | `—` |
| Envio, depois de salvo | remessa(s) de origem | protocolo gerado |

As linhas `>>> … | inicio` e `<<< … | fim` recebem o prefixo como qualquer linha; os campos `remessa=`/`protocolo=` já existentes no texto são mantidos.

### RF3 — Ações registradas no momento da confirmação (arquivo)
O arquivo ganha uma linha por ação, quando a prova da ação é confirmada, e não no fim do fluxo:

| Tela | Ações |
|---|---|
| FFCV (`ffcv_remessa`) | remessa nova criada (F10 + cabeçalho confirmado); número lido; **cada** conta aceita ou recusada (com o motivo); remessa salva (F10); cada clique de desvincular e a grade vazia; remessa excluída (Del confirmado) |
| Envio | cada conta enviada/avisada; protocolo salvo (F10) e protocolo lido |
| Baixa | já registra a coleta; entra a baixa salva (F10) e o resultado da confirmação |
| Fechamento / XML | já registram etapas; passam a ter o prefixo |
| Impressão | recebe o prefixo do contexto que a chamou |

### RF4 — Rótulos de item (UI e arquivo de itens)

| Item | Rótulo |
|---|---|
| Recusas do FFCV (`ja_inclusa`, `conta_aberta`, `fora_do_filtro`, `outra_remessa`) | `— \| protocolo da conta` |
| Conta de outro convênio | `— \| protocolo da conta` |
| Devolvidas | `— \| protocolo` |
| `salvamento_nao_confirmado`, `sem_registros`, `parada_antecipada` da baixa dentro do `remessa_protocolo` | `— \| protocolo` |
| Aviso, desvincular e excluir de remessa de origem (`unir_remessas`) | `— \| origem` |
| Itens que entraram na remessa (resumo, fechada, XML, impressão, poupada) | `remessa \| protocolos do grupo` |

O texto de cada item não muda; só o rótulo.

### RF5 — Linha fina da UI
- O manifesto declara a coluna principal e o nome por extenso (proposta de campo: `registro.principal` com coluna e rótulo; o catálogo o envia e `validacao_catalogo.ahk` o valida).
- `onFim` percorre os itens na ordem em que existem. Quando o valor principal do item é diferente de `—` e difere do grupo aberto, desenha a linha fina com o texto por extenso no meio (`Remessa 12345`).
- Item com `—` na coluna principal entra no grupo aberto.
- Itens que antecedem qualquer grupo (ex.: `— | 3338057 | Nenhuma conta a receber deste protocolo.`) ficam logo abaixo do cabeçalho, sem linha fina.
- O prefixo (`rotulo | mensagem`) continua em todas as linhas.
- A ordenação por severidade continua valendo dentro de cada grupo.
- Restrição a avaliar na implementação: hoje `.ll-grupo` é classe da própria linha `.ll`, para que teto de linhas e contagem do harness não mudem. A linha fina com texto não deve quebrar essa contagem sem decisão explícita.

### RF6 — Diário de execução
- Módulo novo em `lib/base/execucao/` (sugestão: `diario.ahk`), com estado privado e acesso por funções.
- Função de fato, por exemplo `RegistrarFato(tipo, dados)`: escreve a linha de arquivo (com o contexto) e acrescenta o fato ao diário. Dados são fatos (tipo, remessa, protocolo, quantidade), sem texto de UI.
- O diário é zerado em `IniciarExecucao`.
- Fatos previstos: `remessa_criada`, `remessa_salva`, `conta_inserida` (contador), `contas_desvinculadas` (quantidade), `remessa_excluida`, `protocolo_salvo`, `baixa_salva`.

### RF7 — Conversão em itens (só no erro fatal)
- Cada macro envolve o corpo em `try`/`finally` (ou `catch` e relança). Se uma exceção está saindo, o macro converte os fatos do diário em `AdicionarItem(informativo, rotulo, mensagem)` antes de a exceção seguir. Nível e texto são decididos no macro (1.89).
- Conversão compartilhada em `lib/macros/` (como `eventos_impressao.ahk`), para não repetir nos cinco macros.
- `ExecutarMacro` já devolve `categoria = erro` e `FinalizarMacro` já inclui `ItensAcumulados()`: nenhuma mudança na infra além disso.

Rótulos e textos sugeridos (a aprovar na implementação):

| Fato | Rótulo | Texto |
|---|---|---|
| `remessa_criada` | `remessa \| protocolos` | `Remessa criada.` |
| `conta_inserida` (contador) | `remessa \| protocolos` | `{quantidade} conta(s) inserida(s) até a falha.` |
| `remessa_salva` | `remessa \| protocolos` | `Remessa salva.` |
| `contas_desvinculadas` | `remessa \| —` (unir: `— \| origem`) | `{quantidade} conta(s) desvinculada(s).` |
| `remessa_excluida` | `remessa \| —` (unir: `— \| origem`) | `Remessa excluída.` |
| `protocolo_salvo` | `protocolo \| remessas` | `Protocolo salvo.` |

---

## 6. Exemplos

### Arquivo (remessa_protocolo, uma remessa, protocolos 3338055 e 3338056)
```
[10:30:01] — | 3338055 | >>> Fluxo de tela: Baixa de Documentos | protocolo=3338055 | inicio
[10:30:20] — | 3338055 | Recebido marcado na linha 2 do protocolo 3338055.
[10:30:31] — | 3338055 | <<< Fluxo de tela: Baixa de Documentos | 30211 ms | protocolo=3338055 | fim
[10:31:02] — | 3338055, 3338056 | >>> Fluxo de tela: Inserir Contas na Remessa FFCV | … | inicio
[10:31:15] 12345 | 3338055, 3338056 | Remessa criada.
[10:31:19] 12345 | 3338055 | Conta 13273871 inserida na remessa.
[10:31:21] 12345 | 3338055 | Conta 13273872 recusada pela tela: a conta está em outra remessa.
[10:31:24] 12345 | 3338056 | Conta 13273890 inserida na remessa.
[10:31:30] 12345 | 3338055, 3338056 | Remessa salva.
```

### UI, caminho feliz
```
Concluído com avisos — Remessa concluída para 2 protocolo(s).
Remessa | Protocolo | Descrição
— | 3338057 | Nenhuma conta a receber deste protocolo.
────────────── Remessa 12345 ──────────────
— | 3338055 | Conta 13273872 recusada pela tela: a conta está em outra remessa.
— | 3338055 | 1 conta(s) devolvida(s) (555); não seguem para remessa.
— | 3338056 | Conta 777 do convênio 12 não segue para a remessa.
12345 | 3338055, 3338056 | 8 conta(s) do convênio 05.
```

### UI, erro fatal no meio da inserção
```
Erro — O popup de conta não voltou depois da recusa.
remessa_protocolo | Erro
────────────── Remessa 12345 ──────────────
12345 | 3338055, 3338056 | Remessa criada.
12345 | 3338055, 3338056 | 3 conta(s) inserida(s) até a falha.
```

---

## 7. Arquivos afetados (previsão)

| Área | Arquivos |
|---|---|
| Log em arquivo | `lib/base/execucao/registro.ahk` (contexto, prefixo), `lib/base/execucao/estado.ahk` (zerar contexto/diário) |
| Diário | novo `lib/base/execucao/diario.ahk`; `lib/incluir.ahk` |
| Telas | `lib/telas/ffcv_remessa/{fluxo,partes,auxiliares}.ahk`, `envio_documentos/{fluxo,partes}.ahk`, `baixa_documentos/{fluxo,auxiliares}.ahk`, `fechar_remessa`, `tiss_xml`, `janela_impressao` |
| Macros | `remessa_protocolo/macro.ahk` e `regras.ahk`, `unir_remessas/macro.ahk`, `protocolacao_documentos/macro.ahk`, `fechar_e_xml/macro.ahk`, `baixa_documentos/macro.ahk`; `lib/macros/regras_ffcv.ahk` (`RotuloDaRemessa`), `eventos_impressao.ahk` |
| Manifestos e catálogo | `lib/macros/*/manifesto.ahk`, `lib/infra/catalogo.ahk`, `lib/infra/validacao_catalogo.ahk`, `lib/infra/contrato_ui.ahk` |
| UI | `lib/ui/index.html` (`onFim`, `.ll-grupo`, `CONTRATO`) |
| Textos | `lib/base/configuracao.ahk` (textos novos dos fatos) |

Consequência de assinatura: para dar o protocolo dono em cada linha de conta, `InserirContasNaRemessa` (e o envio) precisam receber o dono de cada conta, hoje só uma lista de números. Mudança compatível: parâmetro opcional com mapa conta → dono.

---

## 8. Validação (AGENTS.md §3)

| O que | Como |
|---|---|
| Contexto e prefixo | probe novo ou ampliado em `tests/probes/registro.ahk`: prefixo, `—`, contexto em camadas, restauração após exceção |
| Rótulos | `remessa_protocolo_regras.ahk`, `macro_remessa_protocolo.ahk`, `macro_unir_remessas.ahk`, `macro_protocolacao_documentos.ahk`, `macro_baixa_documentos.ahk` |
| Diário e conversão | probe que simula `ErroFatal` no meio de `MontarRemessa` e confere os itens resultantes |
| Telas | `ffcv_remessa_fluxo.ahk`, `ffcv_remessa_partes.ahk`, `envio_fluxo.ahk`, `baixa_fluxo.ahk`: linhas de ação presentes mesmo com falha |
| Manifesto e catálogo | `manifesto_remessa_protocolo.ahk`, `catalogo.ahk`, `ponte_ui.ahk` e `tests/checks/ui_contrato.py` (campo da coluna principal) |
| UI | `tests/ui_harness/driver.js`: grupos pela coluna principal, `—` no grupo aberto, itens iniciais sem linha fina, contagem de linhas |
| Estado global | `tests/checks/estado_global.py` para o contexto e o diário |
| Includes dos probes | `tests/checks/probe_includes.py` (regra 10.1 do AGENTS: probe inclui toda a cadeia) |
| Rodar tudo | `tests/checks/rodar_probes.py` |

Antes de implementar, consultar o Context7 (AGENTS §1) sobre a semântica de `try`/`catch`/`finally` e relançar exceção em AutoHotkey v2.0.30 com `Critical` ativo (`ExecutarMacroAgendado` roda em `Critical`), em vez de decidir de memória.

---

## 9. Riscos

| Risco | Impacto | Mitigação |
|---|---|---|
| Contexto de log vaza para outro grupo depois de erro | linha com remessa errada | abrir/fechar sempre com `try/finally`; probe de exceção |
| Remessa criada e fatal antes de ler o número (`CopiarNumeroRemessa`) | rótulo sem número da remessa | usar `— \| protocolos`; ver questão Q-A |
| Fatal entre F10 do Envio e `LerProtocoloGerado` | protocolo salvo sem número conhecido | fato `protocolo_salvo` com protocolo `—`; ver questão Q-B |
| Mais linhas no arquivo (uma por conta) | arquivo maior; poda existente (`LimiteLogsRetidosPorMacro`) | só detalhe, sem notificar a UI |
| Item inicial da UI sem linha fina | itens soltos no topo | decisão D9, consciente |

---

## 10. Questões em aberto (surgiram ao escrever o PRD; não foram perguntadas)

Cada uma tem um padrão proposto. Nada abaixo foi decidido por você.

| # | Questão | Padrão proposto |
|---|---|---|
| Q-A | Rótulo do fato `remessa_criada` quando o número ainda não foi lido | `— \| protocolos do grupo` |
| Q-B | Fato `protocolo_salvo` quando a leitura do número falha depois do F10 | item com protocolo `—` e texto dizendo que o número não foi lido |
| Q-C | O erro fatal é o único gatilho do diário, ou a parada pelo operador (`ParadaSolicitada`) também mostra as ações? | também na parada |
| Q-D | O prefixo `remessa \| protocolo` vale para as linhas fora de contexto (cabeçalho, resumo, relatório personalizado, integridade)? | sem prefixo fora de contexto |
| Q-E | A mensagem de aviso/erro que `Registrar()` envia à UI ao vivo leva o prefixo? | não: só o arquivo leva |
| Q-F | `baixa_salva` (F10 da Baixa) entra no diário junto com `protocolo_salvo` do Envio? | sim |

---

## 11. Ordem sugerida de entrega

1. Contexto de log e prefixo no arquivo (`registro.ahk`), com probes.
2. Linhas de ação nas telas FFCV, Envio e Baixa (arquivo).
3. Rótulos `— | protocolo` e `— | origem` nos macros.
4. Campo da coluna principal no manifesto e no catálogo, e a linha fina em `onFim`.
5. Diário e conversão em item no erro fatal, nos cinco macros.

Mensagens de commit sugeridas, no padrão do projeto (uma linha, pt-BR, sem scope):
`feat: prefixar o log em arquivo com remessa e protocolo`,
`feat: registrar ações do FFCV, Envio e Baixa no log em arquivo`,
`fix: remover o número da remessa dos itens de conta fora da remessa`,
`feat: mostrar a remessa ou o protocolo na linha fina do log da tela`,
`feat: mostrar na tela as ações já feitas quando o macro falha`.
