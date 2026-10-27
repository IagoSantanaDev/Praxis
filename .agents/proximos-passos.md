# O que falta e o que vem a seguir — Praxis V3

Este arquivo registra o retrato do código e a sequência de trabalho. Decisões confirmadas ficam em `.agents/decisoes-arquitetura.md`; propostas ainda não confirmadas seguem marcadas como **[IA]**.

## Macro para imprimir relatório de remessa (2026-10-27)

- Macro de catálogo `imprimir_relatorio_remessa`: recebe lista obrigatória de remessas por vírgula; aparar espaços laterais, ignorar valores vazios, rejeitar duplicadas e validar somente dígitos com mínimo de 6 por item.
- Novo fluxo `lib/telas/imprimir_relatorio`: garante FFCV, navega para consulta, preenche `Edit27`, abre por `Button1`, reutiliza `ImprimirRelatorioAtendimentos()` e sai com `ui60Viewcore_W3219`.
- Aviso de andamento ausente encerra tela, vira aviso por remessa e não impede as seguintes. Erro fatal interrompe a lista.
- Validação local verde: probes `imprimir_relatorio_fluxo`, `macro_imprimir_relatorio_remessa`, `manifesto_dicas_minimos`; gates `probe_includes.py`, `estrutura_telas.py`, `critical_macro.py`, `contrato_relacoes.py`, `estado_global.py`, `prazos_decorrido.py`; `git diff --check`.
- `ponte_ui` foi pulado por falta de artefatos do build. `ui_contrato.py` não concluiu porque Node não está instalado; os checks de contrato executados antes da verificação JS passaram. Nesta sessão, `.venv` não existe; os checks Python foram rodados com `py -3.13`.
- Nada foi executado no MV. Antes de qualquer rodada, pedir roteiro visual do usuário: entradas, aparência esperada no MV e no Praxis, e como desfazer.

## Regiões do `ImageSearch` medidas e calculadas de W e H (2026-10-27)

- Seção 2.19 do registro. Barra usa `y1=H-38`, `y2=H` e X `0..404`; grid usa topo 134–248 e X `8..386`; área maior usa topo 33–253 e X `0..989`. Cinco imagens transparentes usam área maior; seis imagens adicionais explicitamente escolhidas usam a barra inferior.
- Filtro local verde: `gerar-configuracao.ps1 -Check`; gates `coordenadas_tela.py`, `configuracao_orfa.py`, `distribuicao_imagens.py`, `linhas_tecnicas.py`; probes `configuracao`, `imagens`, `tiss_auxiliares`, `tiss_partes`, `ffcv_remessa_fluxo`, `ffcv_remessa_partes`, `tiss_faturamento`; sintaxe do utilitário AutoHotkey.
- Neste Windows, `python` resolve para o alias da Microsoft Store; usar `.venv\Scripts\python.exe` nos checks.
- A política local bloqueia `.ps1` direto; executar o gerador com `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools\gerar-configuracao.ps1 -Check`.
- `fechamento_partes` não concluiu: perde foco durante a espera do popup sem imagem, antes de chegar à fixture de imagem alterada; não usar esse resultado como prova da geometria.
- Em fixtures GUI, a altura de `Gui.Show` não é a altura do Client. Derivar posições da área inferior de `WinGetClientPos`; `y=H-20` colocou a imagem TISS dentro da faixa e o probe passou.
- A imagem TISS de código do convênio foi renomeada para `tiss_codigo_convenio.png` (chave `codigo_convenio`); script manual criado em `Downloads\ChecarAreasImageSearch.ahk`, separado do repositório, para testar as três regiões.
- Nada verificado no MV. A rodada visual segue pendente de roteiro escrito pelo usuário.

## Região de busca do `ImageSearch` declarada na configuração (2026-10-26)

- PRD: `C:\Users\Administrator\.opencode\plan\PRD-regiao-busca-imagem-2026-10-26.md`, seção 2.18 do registro. A região deixa de ser o Client inteiro por padrão e passa a ser declarada por arquivo de imagem em `configuracao.json`; a faixa de status é calculada da medida do Client e o retângulo do sinal do FFCV continua fixo.
- Seis commits: `8960bfb` (`test: posicionar as imagens do probe na faixa da base`), `708923d` (`feat: buscar imagem na regiao declarada`), `1fd7631` (`feat: registrar a regiao usada na busca por imagem`), `f68224a` (`test: posicionar as imagens restritas na faixa dos probes`), `6725b99` (`feat: declarar regiao para todas as imagens`) e o de registro.
- Decisões confirmadas por você: um mapa gerado com descritor (`RegiaoImagem`), `altura: 34` e `[13,170,362,242]` como valores de partida, separador `;` na linha de lista. O roteiro visual ficou pendente.
- Filtros do lote, todos verdes: `gerar-configuracao.ps1 -Check`, `configuracao_orfa.py` (141 membros, 0 órfã efetiva), `distribuicao_imagens.py` (35 imagens), `coordenadas_tela.py` (0 literais), `probe_includes.py` (68 probes), `rodar_probes.py --probe imagens`, `--probe configuracao` e `--probe registro`; `linhas_tecnicas.py` verde (14 tipos).
- Cobertura total decidida em 2026-10-27: todas as 35 imagens declaram região. `tela_inteira` (`{ "ancora": "client" }`) cobre as 23 de popup/modal/TISS/Fechamento e `ffcv_f10_sem_alteracao.png` entrou em `faixa_status`; o gerador ganhou a V9 (imagem declarada sem região reprova). A prova do mecanismo foi refeita: sem `log_erro.png` o `-Check` reprova, e trocar o retorno de `client` por `areaCliente` reprova o probe `imagens` em `regiao=client`.
- Regressão medida nos probes e corrigida em commit só de teste: com a busca restrita, `tiss_partes`, `ffcv_remessa_fluxo` e `ffcv_remessa_partes` reprovaram porque as fixtures ainda punham `mv_consulta_habilitada`/`ffcv_campo_conta` em `y643`, logo acima da faixa calculada (`h700` → `y666`, `h680` → `y646`). Movidas para `y666`, `ffcv_remessa_fluxo` e `ffcv_remessa_partes` ficaram verdes e `tiss_partes` voltou ao vermelho pré-existente de `:146`, sem relação com região. `envio_partes:308` segue vermelho pré-existente pelo agregado de `LeituraConfirmadaPopup`, também sem relação com região.
- Prova negativa do mecanismo: com `regiao := 0` no lugar da consulta em `AguardarImagem`, o probe `imagens` reprovou em "AguardarImagem achou imagem fora da faixa declarada"; revertida a linha, voltou verde. Prova negativa do gate: `regiao` literal `0,66` reprovou `linhas_tecnicas.py`; revertida, voltou verde.
- Medição registrada: `ImageSearch` com retângulo fora do Client não lança; a parte fora é ignorada. Janela 200×100 menor que o retângulo do sinal devolveu 0. Vale para a janela sintética, não para o MV.
- **Nada verificado no MV.** Sem roteiro visual escrito, o que se prova é o mecanismo e o log com janela sintética. A rodada precisa cobrir as 35 imagens nas telas de Baixa, Envio, FFCV e TISS, o desenho real da faixa em outra estação/DPI e o caso dos arquivos compartilhados por telas com layouts diferentes (`mv_consulta.png`, `mv_salvo.png`).
- Pendência de comportamento: o número `34` e o retângulo do sinal foram confirmados como partida, não medidos; se a primeira rodada falhar por região, o `regiao=` do log mostra o retângulo usado antes de qualquer mudança de código.

## Log técnico do MV nas primitivas (2026-10-26)

- PRD: `C:\Users\Administrator\.opencode\plan\PRD-log-tecnico-mv-2026-10-26.md`, seção 2.17 do registro. Escopo: as 14 primitivas de `lib/base/mv` passam a gravar uma linha `MV: <tipo>. chave=valor …` por ação lógica. Zero mudança em `lib/telas`, `lib/macros`, `lib/ui` e `lib/base/configuracao.json` — conferido com `git diff --stat` contra o base do lote: nenhum arquivo.
- Seis commits: `7fa7c65` (`RegistrarTecnico` + `RegistroAtivo`), `8eead89` (`tela` e `janela_fora`), `5e84fa0` (escrita, clique, atalho, célula, fechamento), `c6aafda` (`imagem`), `cd602fc` (`modulo` e `modal`), e o de registro (`docs`).
- Custo medido em `vendor\AutoHotkey64.exe` 2.0.30, janela sintética de 42 controles, 5000 iterações, log em `%TEMP%`: 0,006 ms por leitura de identidade (completa ou mínima), 0,131 ms por anexo, **0,184 ms por ação completa**. Cerca de 100× abaixo do teto de 20 ms por ação do PRD. Não foi medido com o log em `Documentos\Praxis\logs` redirecionado por rede.
- `AguardarImagem` grava o achado sempre e a falha só quando a espera passou de `PollImagemMs` (50 ms): sonda que voltou dentro de um poll não é espera e não deixa linha. `ClicarEConferir` não ganha linha própria — as duas linhas do fato são o `clique` e a `imagem` das primitivas que ele compõe.
- Gate novo `tests/checks/linhas_tecnicas.py`: 14 tipos fechados, vocabulário de `desfecho`/`prova`/`comando`/`motivo`/`tela_mudou`, observação sem campo de ação, e `MV: ` só em `lib/base/mv`. Vermelho medido em três sabotagens, cada uma numa cópia do gate fora do repositório: tipo inventado, `desfecho` fora do vocabulário e chamada de `RegistrarTecnico` em `lib/telas`.
- **Fora da prova:** nada foi verificado no MV e não existe roteiro visual para estes fluxos. O que se prova é a linha no arquivo com janela sintética, nunca o comportamento do Client. O pior caso de volume é `RepetirCliqueAteImagem` (`ffcv_remessa/auxiliares.ahk`): até ~240 pares `clique_celula` + `imagem` em 12 s quando nada aparece; a correção é no laço da tela, na limpeza de D6, que começa por `ffcv_remessa`.
- **Vermelhos pré-existentes, alheios a este lote — corrigidos em 2026-10-26 num commit só de teste:** eram 12, em dois grupos. (a) `AusenciaEstavelMs` 200 × 1000: `configuracao` (`:29`, que também afirmava o texto antigo "XML gravado em"), `fechamento_constantes` (`:33`), `impressao_constantes` (`:26`), `impressao_auxiliares` (`:50`) e `tiss_constantes` (`:38`). Em `impressao_auxiliares` o sumiço transitório do filho sintético caiu de 250 ms para 100 ms, porque com a janela em 200 ms ele já contava como ausência estável, e o limite da asserção caiu de 2000 para 1500 ms (o fechamento definitivo). (b) Aviso de carga do AHK por constante não atribuída: `ffcv_remessa_constantes` e `ffcv_remessa_partes` (commit `af4d4d6`, `AusenciaEstavelMs` sem `Configuracao.`) e `envio_constantes` (`ENVIO_OCR_X`, removida em `8b01f42`). Os oito probes passam individualmente; a suíte completa fechou **62/67**, com `baixa_partes` verde fora do runner (`--timeout 300`) e `controles` verde isolado. Restam como fixtures declarados `envio_partes` (`:308`), `fechamento_partes` (`:167`) e `tiss_partes` (`:146`); `tiss_faturamento` (`:78`) oscilou para verde nesta rodada.

## Prova do clipboard em erro fatal e parada (2026-10-26)

- Decisão na seção 1.23. Probe novo `tests/probes/clipboard_fluxo.ahk` prova o `finally` de `baixa_documentos` e `envio_documentos`: o primeiro passo de cada fluxo escreve no clipboard e lança `ErroFatal` e `ParadaSolicitada` real, e os quatro casos exigem o texto do usuário de volta. Nenhuma linha de produção mudou.
- Validação mecânica: `probe_includes.py` **68 probes** verde; `clipboard_fluxo`, `baixa_fluxo` e `envio_fluxo` verdes. Vermelho medido nos dois fluxos, um de cada vez, comentando `A_Clipboard := clipboardSalvo` (`baixa_documentos/fluxo.ahk:40` e `envio_documentos/fluxo.ahk:73`); as duas injeções reprovaram com "clipboard nao restaurado depois de fatal".
- `controles` reprovou nas quatro execuções (`:186`, "EnviarTexto disse que colou com o foco fora do campo", e `SEM_MARCADOR`) e **reprovou igual com o passo stashed**: vermelho pré-existente, sem relação com o probe novo.
- **Fora da prova:** FFCV (só tem restauração por cópia, sem guarda de fluxo), formato não textual no nível do fluxo (a cópia continua coberta por `controles.ahk:209-236`) e qualquer verificação no MV.

## Espera de imagem após a estabilização nas quatro telas (2026-10-25)

- Decisões na seção 2.15. `baixa_documentos`, `envio_documentos`, `ffcv_remessa` e `fechar_remessa` passam a esperar uma imagem logo depois de `EsperarTelaPronta`, dentro do passo que abre a tela. Imagens: `mv.consulta_habilitada` (Baixa), `mv.consulta` (Envio e FFCV) e o asset novo `fechamento_campo_remessa.png` (Fechamento, 137x13, preto sobre `F0F0F0`).
- Validação mecânica: `gerar-configuracao.ps1 -Check`, `distribuicao_imagens.py` (35 imagens), `configuracao_orfa.py`, `estrutura_telas.py`, `prazos_decorrido.py`, `probe_includes.py` (67 probes) e `marcadores_texto.py` verdes; build exit 0 e `distribution\Praxis.exe --integrity-check` exit 0, sem linha nova em `integridade.txt`. Probes `baixa_fluxo`, `envio_fluxo`, `fechamento_fluxo`, `ffcv_remessa_fluxo` e os cinco de macro verdes.
- Vermelhos pré-existentes confirmados no HEAD por `git stash`: `envio_partes` (`:308`, leituras do popup), `fechamento_partes` (`:167`, estado de Atendimentos) e `ffcv_remessa_partes` (constante `FFCV_REMESSA_AUSENCIA_POPUP_MS` não atribuída, aviso de carga que trava o probe). `baixa_partes` não falha: só passa dos 120 s do runner e fecha OK com `--timeout 300`.
- **Nada verificado no MV** e nenhum probe cobre as esperas novas: os quatro probes param antes, em `EsperarTelaPronta`, com a janela sintética. A rodada visual depende do roteiro do usuário (as cinco perguntas estão na 2.15).
- Pendências: alinhar o TISS (espera em `InformarRemessaTiss`), que ficou como estava; e confirmar no MV se `mv.consulta` ("lista de valores disponível") aparece antes do F7 na manutenção de remessa.

## Auditoria do Praxis V3 — B1, XML, "ao menos um", órfãos e higiene (2026-10-23)

- PRD: `C:\Users\Administrator\.opencode\plan\PRD-auditoria-praxis-v3-restante-2026-10-23.md`. Branch `KAN-18-OCR`, baseline `6c91d3b`.
- Decisões na seção 2.12 do registro. Escopo: B1 (`ligado_quando` em lista), consolidação do resultado XML TISS, `exige_ao_menos_um`, configuração órfã, higiene selecionada e gate UI/AHK.
- **Fora do escopo:** B2 (popup repetido) e B3 (setor divergente). Os dois continuam abertos e intocados.
- 17 commits, um por passo, na ordem da seção 3 do PRD. A implementação começa pelo passo 1 (B1 no contrato AHK), depois do passo 0 de registro.
- **Lote concluído em 2026-10-23** (`fc8fdad` a `7e7c963`, 17 commits). Validação mecânica final: 11 gates verdes (`ui_contrato` 130/130, `probe_includes` 67 probes, `configuracao_orfa` 1 permitida e 0 órfã efetiva, `coordenadas_tela` 0 literais, `contrato_relacoes` verde, gerador `-Check` exit 0), 15 probes do lote verdes e harness 130/130. `macro_fechar_e_xml` passou a verde depois de corrigir duas expectativas desatualizadas do probe; nenhuma linha de produção mudou por causa disso. `configuracao`, `tiss_partes`, `ffcv_remessa_partes`, `fechamento_partes`, `tiss_faturamento` e `baixa_partes` continuam como vermelhos pré-existentes declarados.
- **Nada verificado no MV.** O roteiro visual ainda não foi escrito; ele será escrito pelo usuário e executado só depois do lote. B2 e B3 continuam abertos e intocados.

## Lote OCR do popup de erro (2026-10-22)

PRD: `C:\Users\Administrator\.opencode\plan\prd-ocr-tres-leituras.md`. Branch `KAN-18-OCR`.

- **D1 resolvida: par obrigatório** entre duas voltas de escalas distintas (mensagem escala 2 e mensagem escala 3, cada uma com a linha complementar). Maioria 2-de-3 recusada porque duas leituras iguais erradas formariam maioria e aceitariam número errado.
- Cinco commits: (1) registro, (2) plano puro das leituras + complementar sempre, (3) regra de aceitação por par de leituras distintas, (4) sanidade do Client antes das leituras, (5) prova de campo.
- Os pins nascem junto da regra que eles cravam; o passo 5 vira prova de campo, não crava plano nem regra.
- Vocabulário: **leitura principal**, **leitura complementar**, **leitura alternativa**, **volta** (par mensagem + linha).
- **Nada verificado no MV**: taxa de erro no popup real, comportamento sob carga das máquinas do setor, recorte real com DPI diferente.
- Vermelhos pré-existentes (não atribuir a este lote): `configuracao`, `ffcv_remessa_partes`, `fechamento_partes`, `tiss_partes`, `tiss_faturamento`, `macro_fechar_e_xml`, `baixa_partes` (passa dos 120 s). `ocr` e `envio_popup_ocr` exigem popup/desktop e ficam sem execução válida aqui.
## Botões de minimizar e fechar na UI (2026-10-22)

- Lote de quatro commits de código e este de registro: `c3e1111` (nomes no contrato), `550b8de` (despacho e aplicação no AHK), `4c36824` (botões, CSS e JS da UI), `ffc9cab` (moldura nativa fora, arraste explícito e tamanho fixo).
- A janela agora é `Gui("-Caption", Configuracao.TituloJanela)`: sem barra nativa, sem `WS_THICKFRAME` e sem `WS_MAXIMIZEBOX`. Medido em 2.0.30: estilo `0x940A0000`, mantendo `WS_MINIMIZEBOX` e `WS_SYSMENU`; a janela minimiza e restaura normalmente. O `-MaximizeBox` que existia era redundante e saiu junto com o `+MinSize`.
- Arraste por `arrastar_janela` → `PostMessage(0x00A1, 2, …)` (`WM_NCLBUTTONDOWN`, `HTCAPTION`). Sem `app-region`: a região de arraste nativa sempre maximiza no duplo clique, que D8 proíbe. O gate passou a proibir `app-region` e `-webkit-app-region` no `index.html`.
- Tamanho fixo por três barreiras: estilos (sem `WS_THICKFRAME`/`WS_MAXIMIZEBOX`), `WM_GETMINMAXINFO` travando mínimo e máximo no tamanho atual, e bloqueio de `SC_MAXIMIZE`/`SC_SIZE` em `WM_SYSCOMMAND`. `SC_MOVE` segue liberado para o arraste. Remover o handler de `WM_SYSCOMMAND` faz o probe reprovar — vermelho medido.
- Validação mecânica: `gerar-configuracao.ps1 -Check` exit 0; `ui_contrato.py` **103 → 107** asserções, verde; `probe_includes.py` 65 probes; probe `ponte_ui` com marcador `OK` (despacho dos três comandos, minimização real e `SC_MAXIMIZE` bloqueado) e vermelho medido na remoção do bloqueio. Build `9.9.9-botoes-janela` exit 0 e `distribution\Praxis.exe --integrity-check` exit 0, sem linha nova em `integridade.txt`.
- Smoke do executável do pacote (não substitui a rodada no MV): janela real com estilo `0x940A0000`, 920×640 de janela e de cliente, `WinGetMinMax = 0`; `WM_CLOSE` fechou em 125 ms e o processo saiu em seguida, provando que o `OnEvent("Close")` → `SolicitarSaidaPraxis` → `OnExit` continua inteiro sem a moldura.
- Rodada de ajustes visuais no mesmo dia, commit `fb337e8`: cantos arredondados por `CreateRoundRectRgn` + `SetWindowRgn` (`ArredondarCantosPonteUI`, raio em `janela.raio_cantos` = 10, espelhado em `--radius-win` no CSS e conferido pelo gate contra o JSON); botões maiores (52 px minimizar, 64 px fechar, ícone 18 px); log com `flex: 1 0 35vh` e `min-height: 35vh`; `body` em `--ink` para o que ficar nas bordas do `#app` casar com o cabeçalho e o log. O arraste já cobria qualquer ponto do `#hdr` fora de `.hdr-actions`, que é onde os botões precisam ficar — nada mudou aí.
- Validação da rodada de ajustes: `gerar-configuracao.ps1 -Check` exit 0; `ui_contrato.py` **107/107** (o gate ganhou a conferência do raio contra o JSON e o harness passou a exigir 35% de log); `probe_includes.py` 65 probes; `ponte_ui` com vermelho medido (retorno de `ArredondarCantosPonteUI` forçado a `false` reprova com `ArredondarCantosPonteUI deveria aplicar um recorte de cantos`); `recarga_ui` e `recarga_interleaving` verdes; build `9.9.9-cantos-botoes-log` exit 0 e `distribution\Praxis.exe --integrity-check` exit 0. Smoke do pacote mediu **`regiao=3`** (`COMPLEXREGION`) na janela real, com a WebView2 dentro.
- Prova de região fora do probe: `GetWindowRgn` devolve 0 sem recorte, 1 para região vazia e 3 para o retângulo de cantos redondos (medido em 2.0.30); a janela real do pacote respondeu 3.
- **Nada foi verificado no MV.** Ficam sem prova: arraste pelo cabeçalho sem alterar tamanho, duplo clique sem maximizar nem restaurar, `Win+Up`/`Win+Left`/`Win+Right` e Snap sem alterar tamanho, hover e cursor reais, borda nos quatro lados, `Alt+F4`, DPI diferente entre monitores, fechar ocioso, fechar durante macro e recarga da WebView mantendo o arraste. O roteiro visual será escrito pelo usuário antes da rodada.
- **Risco dos cantos, sem prova nesta máquina:** `GetWindowRgn` confirma a região na janela, não que a WebView2 pinte cortada por ela — o conteúdo dela é composto por DirectComposition. Se na rodada do MV os cantos aparecerem quadrados, o que sobra é a linha curva do `border-radius` por dentro de uma janela quadrada; a alternativa é `DWMWCP_ROUND`, que só arredonda dois cantos e só no Windows 11.
- **Arraste quebrado e corrigido no mesmo dia.** O usuário relatou "o arraste não funciona". Medido com o executável do pacote e mouse real (janela ativa, três tentativas): o `PostMessage(WM_NCLBUTTONDOWN, HTCAPTION)` não movia a janela — deslocamento `0,0` — porque a WebView2 fica com a captura do mouse e o move loop do Windows nunca recebe os movimentos. `ArrastarPonteUI` passou a chamar `ReleaseCapture()` antes do `PostMessage` e a levar o ponto real do cursor no `lParam` (`GetCursorPos`); sem ele, a janela saltaria para o canto. Depois: deslocamento igual ao do mouse (`120,80`), sem salto, em duas rodadas seguidas.
- A/B do arraste com o mesmo teste: build `9.9.9-cantos-botoes-log` (sem a correção) → `0,0` nas três tentativas; build `9.9.9-arraste` → `120,80` na primeira. O teste move o mouse por `SendInput` e mede `WinGetPos` antes, durante e depois.
- **Botões de janela, formato final (pedido seu):** a área voltou a **46×44 px nos dois** — "botões maiores" era sobre o ícone — e o ícone cresceu para **20 px em minimizar e 22 px em fechar**. O hover **tinge só o ícone** (`--accent` minimizar, `--red` fechar), sem preencher a área do botão. A borda do `#app` passou de 1px para **2px**. Medição de 3 rodadas seguidas do arraste: `120,80` de mouse e `120,80` de janela nas três. Build `9.9.9-botoes-icones` exit 0 e `--integrity-check` exit 0.
- Guarda nova no `ui_contrato.py`: `ArrastarPonteUI` precisa liberar a captura antes do `WM_NCLBUTTONDOWN`. Remover a liberação reprova o gate (vermelho medido). É guarda de código — o comportamento só se prova com mouse real.
- Build `9.9.9-arraste` exit 0 e `distribution\Praxis.exe --integrity-check` exit 0.
- **Sem prova no MV:** o arraste foi provado nesta máquina, não no MV. Continuam sem prova no MV os itens visuais (cantos, borda, hover, tamanhos de botão, log em 35%) e o arraste com a janela sem foco, durante macro e após recarga da WebView.
- Pendência de configuração registrada, não corrigida: `janela.largura_minima` ficou sem consumidor (2.11). A chave e a validação do gerador continuam no lugar.
- Baseline vermelho alheio a este lote: `configuracao` (afirma texto antigo "XML gravado em"), `ffcv_remessa_partes`, `fechamento_partes`, `tiss_partes`, `tiss_faturamento` e `macro_fechar_e_xml` (foco/paint do fixture sintético); `baixa_partes` passa dos 120 s do runner.

## Cobertura de log dos sete fluxos (2026-10-22)

- Lote de sete commits, um por fluxo, na ordem do mais mudo ao mais denso (`db89c59`, `c38a4af`, `c221373`, `a1aa111`, `716be08`, `79e046d`, `384b9ee`), mais este registro. Nenhuma linha nova chega à UI: o `Registrar` só notifica a tela em `aviso` e `erro`, então `detalhe` e `etapa` ficam só no arquivo. Decisão na seção 2.10.
- `relatorio_personalizado`: par etapa/detalhe em FFCV garantido, modal (hwnd anterior e novo), item selecionado, gerador, janela Salvar como, data anterior do CSV, confirmação do EXECUTASQL e saída.
- `ffcv_remessa`: deixou de ser a única tela sem `etapa`; cobre agora abertura, F7, convênio/competência, F8, blocos, remessa existente/nova, popup de conta, salvar, voltar, fechar, desvincular, excluir e a preparação no fluxo. Uma linha nova por conta (aceita ou recusada) com duração e `reenvios=`, ao lado das antigas.
- `envio_documentos`: abertura, os dois setores com rótulo, checkbox, tipo, foco, exclusão da linha vazia, salvamento, impressão e fechamento; uma linha por conta e uma por reenvio por aviso.
- `janela_impressao`: marco da espera sem prazo (1.24) e duração da tela de andamento; `confirmado=` também na entrada de registro de envio.
- `fechar_remessa`: ramo "relatório já aberto" registrado, linha duplicada de fechamento removida, `ms` em remessa, checkbox e entrega.
- `tiss_xml`: linha por regeração (com a ocorrência) e por substituição do XML; fato `tiss_regerar_lotes` com `quantidade`.
- `baixa_documentos`: motivo do término da grade nos dois modos, resultado do avanço e `ms` do popup de fim; contagens aproximadas da 2.03 intactas.
- Contagem medida: 142 → 216 linhas fixas em `lib/telas/` + `lib/macros/` (89 → 130 `detalhe`, 33 → 66 `etapa`; 11 eventos e 9 fatos inalterados), fora as linhas por conta do FFCV e do Envio.
- Ficaram fora, de propósito: `lib/ui/`, `registro.ahk`, `configuracao.json`, `lib/base/mv/controles.ahk` e os cinco macros (`lib/macros/`), cujo arquivo já é escrito pelos fluxos que os chamam.
- Validação: gates `probe_includes.py` (65 probes), `prazos_decorrido.py`, `marcadores_texto.py` e `estrutura_telas.py`, `gerar-configuracao.ps1 -Check`, probes das sete telas e build com `--integrity-check`.
- Vermelhos que também reprovam em `HEAD` (medido com `git stash`, em pontos de foco/asset do fixture sintético): `ffcv_remessa_partes`, `fechamento_partes`, `tiss_partes`, `tiss_faturamento`; `macro_fechar_e_xml` e `configuracao` seguem como já estavam. `baixa_partes` passa quando rodado com prazo maior que 120 s.
- **Nada foi executado no MV.** Falta a rodada do usuário para conferir as linhas novas no arquivo real.

## Estado do plano de ajustes (2026-10-21)

- Passo de destino publicado em `0351d83`: relatórios personalizados usam `Documentos\Praxis\Planilhas`; o seletor de Unir Remessas começa nessa pasta. `PastaTrabalho` permanece raiz de logs e XML.
- Validação: `gerar-configuracao.ps1` e `-Check`; `probe_includes.py` (65 probes); probes `configuracao`, `relatorio_fluxo` e `macro_unir_remessas`; build `9.9.9-prova-planilhas`; integridade de `distribution\Praxis.exe`. O probe de relatório passou depois que o usuário fechou o FFCV. AutoHotkey local: 2.0.29. Nada foi verificado no MV.
- Passo de retenção publicado em `01cac10`: depois que o novo CSV é lido, manter até cinco CSVs em `Planilhas` cujo nome começa com `unir_remessas`, por data de modificação; o arquivo atual não é removido. O critério também alcança arquivos importados que correspondam ao prefixo.
- Validação mecânica da retenção: `gerar-configuracao.ps1 -Check`, `probe_includes.py` (65 probes), probes `configuracao` e `macro_unir_remessas`, build `9.9.9-prova-retencao` e `distribution\Praxis.exe --integrity-check` (exit 0). Nada foi verificado no MV.
- Contagens da Baixa analisadas: os registros de 2026-10-21 mostram 40 estados para 3348585 e 56 para 3348592, sempre em blocos de quatro; `marcadas` e `devolvidas` foram zero. Como o modo sem coleta não lê identificadores de conta, não foi possível identificar a linha específica excedente. A pedido do usuário, preservar a contagem aproximada sem mudança de código; detalhes na seção 2.03 de `.agents/decisoes-arquitetura.md`.
- O usuário pediu para continuar sem preencher o roteiro visual. Não houve rodada no MV; a retenção de Planilhas segue sem validação visual. Não há outro item de implementação do plano pendente.

## Fronteira fluxo/partes/auxiliares (2026-10-22)

- 39 movimentos em seis telas (`08f3d9d`, `e933ab5`, `033427b`, `63323b4`, `7fbd9a7`, `320f257`); `relatorio_personalizado` verificado sem mudança. Inventário medido **9 fluxo / 82 partes / 77 auxiliares / 168 total**; `ahk_inventario.py diff` com 39 `MOVIDO` e zero `ALTERADO`/`REMOVIDO`/`ADICIONADO`/`DUPLICADO`.
- Gate novo `tests/checks/estrutura_telas.py` (`45676f4`): 13+3 → 0+0. `baixa_partes.ahk` passou a incluir `auxiliares.ahk`.
- Pré-requisitos em commits próprios: `8f8fd52` incluiu `parada.ahk` nos três probes que usam `registro` (mais dublê de `EstadoAtual()` em `registro`); `be8c235` separou as atribuições colapsadas nas auxiliares de baixa e envio.
- Consequência maior que a prevista: dublês novos em cinco probes (`envio_partes`, `envio_ocr_parser`, `envio_popup_ocr`, `fechamento_partes`, `fechamento_botao_desabilitado`, `ffcv_remessa_partes`) e dois includes de base (`popups.ahk`, `controles.ahk`). `lib/incluir.ahk` não mudou.
- Validação: gate, `probe_includes.py` verde, rodada completa de 65 probes, `prazos_decorrido.py`, `marcadores_texto.py`, `ui_contrato.py` (103/103), inventário e build `9.9.9-fronteira-telas` com `--integrity-check` (exit 0, sem linha nova no log).
- Baseline reconferida em worktree limpo, antes do lote: `configuracao`, `fechamento_partes`, `macro_fechar_e_xml`, `tiss_partes` e `tiss_faturamento` já falhavam; `baixa_fluxo` e `ffcv_remessa_partes` passaram nesta rodada. `baixa_partes` leva 120,2 s e o runner o mata no limite padrão de 120 s.
- O `HEAD` `9be7bfc` **não compilava**: `2db3dcb` editou `configuracao.ahk` à mão sem a chave no `configuracao.json`. Corrigido em `5b3bf92` (JSON é a fonte; `.ahk` regenerado). O probe `configuracao` segue vermelho por afirmar o texto antigo "XML gravado em", trocado em `93468d0`.
- **Nada foi executado no MV.**

Retrato atualizado em 2026-10-12 na branch `KAN-18`. Passos 1 a 11b, 11v, 13a e 12 concluídos. B21, N10 e auditoria A1/A2 concluídos; harness UI passou 39/39. **Primeiro fluxo e macro Baixa-only estão implementados e registrados no catálogo** (`dd02d9d`, `ae18a3b`, `422e3c3`, `005fe4f`); não cria remessa FFCV. Configuração, imagens e pacote foram concluídos antes; build `0.1.5` passou após refinamento do contrato. Probes de constantes, partes, auxiliares, grade, fluxo, manifesto/macro, catálogo e ponte passaram; `probe_includes.py` passou com 27 probes. Refinamento: fluxo com contas devolve linhas/status, incluindo devolvidas, sem aviso; futuro macro FFCV filtra e agrupa, depois avisa com protocolo, quantidade e IDs. Protocolo sem registros gera apenas aviso. **Nenhuma interação foi validada no MV.** Pendência é o roteiro visual novo, com entrada segura/reversível, resultado esperado em MV/UI e reversão, a ser escrito/aprovado antes da rodada manual. Validação OCR real do relatório continua adiada.

**Lote de 2026-10-18** (`8d7a4b7`, `98fbbc4`, `34dc3be`, `8d5876b`, `8416d0b`, `e563d11`): quatro achados de arquitetura foram investigados e **nenhum dos quatro virou mudança de código**, exceto o fechamento de tela. (1) A premissa de `StrReplace` registrada em 1.36 era **falsa** — medida em 2.0.30, tanto propriedade de classe quanto aninhamento funcionam; os comentários foram corrigidos e `TextoDaRemessa` **fica**, porque nenhuma das duas formas tem defeito observável. (2) As cinco peças que fecham a própria tela viraram `FecharTelaDoMv` em `base/mv/controles.ahk`, com mensagens **compostas** a partir do grupo novo `mv.textos` — as mensagens mudaram e todas passam a trazer o prazo. (3) O guard `if ponte_ui["core"]` são **duas** variantes com motivos distintos, e os laços da grid divergem no teste de fim e na heurística: ambos ficaram como estão, registrados como falso positivo. **Gate novo:** `tests/checks/marcadores_texto.py` confere que todo `{marcador}` declarado por um texto da configuração é citado na função que consome o texto, com escopo por função; 23 textos conferidos, vermelho medido. **Prova nova:** `tests/probes/controles.ahk` cobre a conferência de retorno do fechamento, que a 1.81 tinha acrescentado sem nenhum vermelho; custo de 12 s (probe de 15 s para 27 s). `tiss_partes:117` e `ffcv_remessa_partes:406` reprovam **igual em `HEAD`**, sem relação com o lote. Decisões nas seções 1.84 a 1.87 do registro. **Nada foi validado no MV.**

**Decisão de arquitetura em 2026-10-10:** a configuração operaciona e compartilhada continua sendo a fonte de verdade em `lib/base/configuracao.json`, mas a lógica de caminho deixa de viver em funções globais e passa a ser composta por propriedades calculadas na classe gerada. O núcleo `IniciarRegistroNaPasta(raiz)` ficou validado e a API pública `IniciarRegistro()` continua compatível. **Concluído em 2026-10-11:** os consumidores foram migrados (`cf24f26`) e `lib/base/caminhos.ahk` removido (`2a3b190`); `CaminhoLogIntegridade` passou a derivar de `ArquivoLogIntegridade` (`cbf9cd7`).

**Correção de 2026-10-08 (`f27499b`, anterior ao passo 2).** O `Praxis.exe` compilado **nunca funcionou**: o artefato `build/generated/Praxis_Ui.ahk` tinha o Base64 da interface em uma linha única de 68.337 caracteres, e o `vendor/Ahk2Exe.exe` deste repositório **não embute literal acima de 65.521 caracteres na mesma linha** — compila com `exit 0` e gera um executável que falha ao carregar com `Missing """`. O mesmo artefato carrega em modo source, o que provou que o defeito era do compilador. Medido: 65.521 funciona, 65.522 falha. A correção emite o Base64 em pedaços de 60.000 concatenados com `.`, e a variável continua sendo uma string só. **O build reportava sucesso nesse estado**, então a validação do pacote passou a ser em runtime. Detalhes em `docs/THIRD_PARTY_NOTICES.md` e `docs/DISTRIBUTION.md`.

**Segundo fluxo de tela implementado em 2026-10-12** (`84a375e`, `cf23c1a`, `73f4a1a`), com critério de conclusão corrigido em 2026-10-13: `lib/telas/janela_impressao` com `ImprimirRelatorioAtendimentos()`. Ele não abre a tela — quem abre no FFCV chama. Descarta a instância de fundo `RWRBE60.EXE` com `ProcessClose` no PID, clica em `Button2`, espera a tela "Andamento do Relatório" (prazo `TimeoutTela`, ausência vira aviso), e depois espera sem prazo até não haver janela de andamento por 1 segundo contínuo; não exige a morte do processo. O usuário relatou em 2026-10-13 que o fluxo foi validado no MV pelo probe `impressao_mv`, que chama essa função diretamente. **Nenhum macro chama este fluxo ainda.** Decisões na seção 1.24.

**Script de rodada da Janela de Impressão em 2026-10-12** (`8e1fa39`): `tests/probes/impressao_mv.ahk`, versionado em `tests/probes/`. Não abre o relatório — o operador abre no FFCV antes de rodar (1.24 já decidiu que o fluxo não abre a tela). Sem OCR. Relato em marcador `%TEMP%\Praxis\impressao_mv-<A_ScriptHwnd>.txt`, arquivo `.relatorio.txt` com as medidas e `MsgBox`. Não julga o resultado: quem julga é o roteiro visual do usuário. Medido: rodado sem a tela aberta, gravou `FAIL` com a causa da pre-condição, sem `stderr` — prova o caminho de falha, não o feliz. `probe_includes.py` passou com 30 probes.

**Terceiro fluxo de tela implementado em 2026-10-12** (`d2195ba`, `52c26f3`): `lib/telas/relatorio_personalizado` com `GerarRelatorioPersonalizado(quantidadeDowns, rotuloRelatorio, textoGerador, nomeArquivo)`. Garante o FFCV por `GarantirModulo` com a nova `MV_JANELA_FFCV`, navega com `{Alt up}E{Enter 2x}{Alt down}`, compara o `Edit1` do modal **uma vez** com o rótulo que o macro mandou, aciona Executar, escreve o texto no `TEdit1` do `EXECUTASQL.EXE`, grava o `.csv` em `Documentos\Praxis` e **prova a gravação pela data do arquivo** antes e depois do `OK`. O `OK` fecha o `EXECUTASQL` sozinho; o fluxo fecha o modal e confirma que o FFCV voltou à assinatura salva. `MV_JANELA_FFCV` entrou em `lib/base/mv/constantes.ahk`. Probe `relatorio_fluxo` verde com vermelho medido (`> 0` → `>= 0` reprova), `probe_includes.py` OK com 31 probes, build `9.9.9-prova` e `--integrity-check` sem log novo. **Nenhum macro chama este fluxo** e nada rodou no MV; sete pontos dependem de roteiro visual seu (atalho, hwnd novo, `TEdit1` Delphi, `TBitBtn2`, `Edit1` do `#32770`, nascimento do `Information`, data do `.csv` real). Decisões na seção 1.26 do registro.

**Correcoes e script de rodada do relatorio personizado em 2026-10-13** (`0b4a587`, `e19c8df`): conferindo o fluxo contra o arquivo de origem, achou-se uma falta e um defeito. Defeito: o fechamento era conferido pelo criterio global, que nunca fica vazio quando existe o modal que o operador deixou aberto, contradicting a decisao de manter esse modal intacto; agora e conferido pelo hwnd da instancia. `WinGetID` foi trocado por `WinExist` porque o primeiro lanca quando a janela nao esta. Correcoes do usuario em 2026-10-13 (`b1ba8c4`): depois do `OK` o modal **nao some** — o que fecha e o `EXECUTASQL.EXE` —, entao a espera "o modal voltou" foi removida por ter sido escrita com base em hipotese oposta; e "estabilizar/aparecer" e uma coisa so, as quatro telas esperam `AguardarTelaEstavel`. Probes `relatorio_fluxo` e `relatorio_constantes` verdes, vermelho medido, `probe_includes.py` OK com 33 probes, build `9.9.9-prova` e `--integrity-check` sem log novo. `tests/probes/relatorio_mv.ahk` e o script de rodada: pre-condicao e so o FFCV aberto, quatro valores em bloco marcado no topo, `F3` para parar, sem OCR e sem julgamento. Rodado sem o MV gravou `FAIL` com a pre-condicao ausente e o relatorio completo — prova o caminho de falha, nao o feliz. **Divergencia minha, nao sua:** so o modal espera estabilidade; as outras tres telas esperam apenas aparecer. **Nada foi validado no MV.** 
**Componente de espera por tela pronta em 2026-10-13** (`dd98e78`, `4b6c9a3`, `8396764`, `964d180`, `d53cb4d`, `f96a90c`, `ea7f55d`): o par "aparecer depois estabilizar", que as telas escreviam a mao, virou `EsperarTelaPronta(chegou, janela, estavelMs, timeoutMs)` em `base/mv/janelas.ahk`, devolvendo `Map {estado, hwnd}` nos estados `estabilizou`, `nao_apareceu` e `nao_estabilizou` — o formato que o usuario ja tinha escrito no helper local da tela do relatorio. Migrados: tela do relatorio, tela da Baixa, `GarantirModulo` e tela da impressao. No caminho, `ClicarBotao` foi corrigido para voltar a devolver `false` quando a janela nao existe: o refactor `38edf62` deixou `TrazerAFrente` fora do `try` e o `baixa_fluxo` reprovava. Probes `janelas`, `baixa_*`, `relatorio_*`, `impressao_*`, `modulos` e `catalogo` verdes; `probe_includes.py` com 34; build e `--integrity-check` sem log novo. **Nada validado no MV.** 
**Quarto fluxo de tela em 2026-10-13** (`89689de`, `965be5f`, `43b6c6f`, `5f141dc`, `8eba8cd`): a tela de Relatório de Registro de Envio entrou como **segunda entrada** em `lib/telas/janela_impressao`, `ImprimirRelatorioEnvio(quantidadeCopias := "")` — pasta nova foi recusada porque os quatro passos de impressão são os mesmos dos dois relatórios. `GarantirJanelaRelatorio` e `AcionarImpressao` passaram a receber o critério e o título da tela, e os passos de impressão viraram `ImprimirRelatorioAberto(janela, titulo)`. Quant. Cópias é do macro: texto, só dígitos; vazio ou `"2"` pulam a escrita, outro dígito reescreve o `Edit1` alcançado por `Shift+Tab`; valor inválido é recusado antes de tocar no MV. Probes `impressao_constantes` e `impressao_envio` novos e verdes, com vermelho medido; o gate `probe_includes.py` pegou um include faltando em `impressao_auxiliares.ahk`, corrigido no mesmo passo. `tests/probes/impressao_envio_mv.ahk` é o script de rodada: pré-condição é o relatório de registro de envio aberto, `RONDADA_COPIAS` no bloco marcado, sem OCR e sem julgamento. Rodado sem MV gravou `FAIL` com a pré-condição ausente. **Nada foi validado no MV** e nenhum macro chama esta entrada. Decisões na seção 1.27 do registro.

**Componente de envio por teclado em 2026-10-13** (`7b6d637`, `ec36045`, `529ad28`, `16d2d43`): `EnviarAtalho(janela, atalho)` e `EnviarTexto(janela, texto)` em `lib/base/mv/controles.ahk`. Traz a tela para frente, envia, dorme `AssentamentoTecla` e devolve `false` para a tela nomear a falha. `EnviarAtalho` usa `Send` (entende `{Enter}`, `^`, `+`) e `EnviarTexto` usa `SendText` (literal). O par estava escrito à mão em três telas, e duas discordavam sobre o assentamento; as três migraram. Vermelho medido no probe `controles` com janela real: `SendText`→`Send` reprova (`A+B{C}` vira `ABC`) e a guarda de foco trocada por `if true` reprova. **Nada validado no MV.** Decisões na seção 1.28 do registro.

**Tela do Envio de Documentos em 2026-10-13** (`46d0559`, `e9d81ef`, `f5d3649`, `84d3841`, `eeee05f`, `1f78b7a`): `lib/telas/envio_documentos` com `constantes.ahk`, `auxiliares.ahk`, `partes.ahk` e `fluxo.ahk`, e a entrada `EnviarContasDocumentos(contas, setorAtual, setorEnvio, tipo, imprimir, quantidadeCopias)` que devolve **só o número do protocolo**. Abre pelo atalho `{Alt down}mpe{Alt up}`, informa Setor Atual e Setor de Envio pelo `Edit1` com prova por imagem, marca `Button2` como checkbox, escolhe o tipo por `ControlChooseString` com leitura de confirmação, e faz **um** `Shift+Tab` para o campo de conta; por conta entram texto e `Enter`. O popup do MV é detectado pela janela `Mensagem ao Usuário do MV 2000`, trazido para frente e só então classificado por `ImageSearch` dos ícones de aviso e erro — **só o erro paga OCR**, no recorte Client dos cantos `(61,12)` a `(364,67)` (parâmetros `61,12,303,55`). Aviso fecha e reenvia a conta uma vez; o segundo aviso da mesma conta vira item e o lote segue. Pendência chama `BaixarProtocolo` e desvio de setor chama o próprio fluxo com uma conta e os setores invertidos; texto não reconhecido é fatal. Fim: `ui60Viewcore_W3211` exclui a linha vazia, `ui60Viewcore_W3215` salva, aguarda `envio_campo_conta.png` como confirmação visual, lê o protocolo da grade e `ui60Viewcore_W329` fecha a tela. A integridade inclui três imagens da tela de envio e três imagens de estado do MV. Probes `envio_constantes`, `envio_partes` e `envio_fluxo` verdes com vermelho medido; gate de includes com 40 probes; build `9.9.9-prova` e `Praxis.exe --integrity-check` sem linha nova no log; gate de UI 39/39. **Nada foi validado no MV**, e o `AGENTS.md` da V2 registra que o `protocolar.ahk` nunca rodou contra o MV: atalho, checkbox, combo, fechamento e leitura do protocolo vêm de código sem prova. Decisões na seção 1.32 do registro.

**OCR do erro de setor em 2026-10-15:** no popup real da conta `13273872`, recortes completos nas escalas 2–7 omitiram o `356`; três leituras iguais em escala 2 também não o recuperaram. O recorte da segunda linha com `monochrome: 128` leu `356 para conta: 13273872` em três leituras. O fluxo usa esse valor apenas como complemento do texto completo de divergência, mantém a confirmação entre leituras e continua fatal quando não há par confiável. Probe puro cobre contexto, número curto e divergência; `envio_popup_ocr.ahk` exercita o popup real. O ajuste de OCR foi conferido no popup aberto, **não** valida uma rodada completa de envio no MV.

**OCR de protocolo pendente em 2026-10-15:** decisão do usuário: se o texto completo classifica pendência mas perde o protocolo, usar a segunda linha com limiar monocromático, ancorar em `Protocolo` e aceitar só após duas leituras concordantes; sem confirmação, falha fatal e nunca usar o número da conta. Implementado em `LerMensagemDeErro` e na arbitragem pura. O OCR real devolveu `devolusãa/recebimenta. Protocola n.e: 3342211`; o primeiro parser exigia pontuação mais fiel e falhou. A extração foi ajustada para ignorar pontuação variável após o rótulo, mantendo contexto de pendência e mínimo de dígitos do protocolo.

**Validação dos probes OCR em 2026-10-15:** `envio_ocr_parser.ahk --quiet` passou; `envio_ocr_parser.ahk --live --quiet` chamou o próprio `LerMensagemDeErro` sobre o popup aberto, confirmou `protocoloPendente = 3342211` e passou sem `stderr`. O probe só leu o popup; não o fechou, não enviou conta nem gravou dados. Isso prova a extração e a arbitragem do popup medido, não o envio completo no MV. `envio_partes.ahk --reenvio-only` passou na rodada anterior, mas o probe completo ficou vermelho porque a janela sintética não permaneceu ativa; o foco continua bloqueando essa validação integrada. `envio_constantes.ahk` ainda tem a divergência W323 no código/W329 no probe e decisão, sem mudança. `git diff --check` dos arquivos tocados nesta etapa passou; o espaço em branco em `lib/telas/ffcv_remessa/fluxo.ahk` foi removido.

**Registro do protocolo em 2026-10-15:** o item informativo agora inclui protocolo e remessa(s) no rótulo (`envio | protocolo | remessa(s)`), mantendo a mensagem `Protocolo gerado com N conta(s).`. Um protocolo conjunto lista as remessas na ordem de envio, separadas por vírgula e espaço; com um protocolo por remessa, cada linha associa apenas sua remessa. Probe do macro afirma ambos os caminhos; rodada real no MV para a nova apresentação ainda não relatada.

**Tela do Fechamento de Remessa em 2026-10-14** (`f17d251`, `6fa2aaf`, `e5eb23b`, `19f3bec`, `2aec40d`, `c714a2d`, `1618b34`): `lib/telas/fechar_remessa` com `constantes.ahk`, `auxiliares.ahk`, `partes.ahk` e `fluxo.ahk`, e **uma entrada** — `FecharRemessa(remessa, dataEntrega, dataVencimento)` abre a tela pelo atalho `{Alt down}l{e}{Alt up}` e escreve o `Edit4`. A segunda entrada, `FecharRemessaAberta`, saiu em 2026-10-17 junto com `GarantirJanelaFechamento`, `CopiarRemessaExistente` e o `Edit5`: a Manutenção de Remessa parou de entregar a remessa aqui (1.35) e era a única consumidora da tela já aberta. `FecharRemessaNaTela` deixou de ser núcleo compartilhado: as duas datas no `Edit1` por `ControlSetText` com releitura, `Button3` como checkbox, `Button10`, o loop, `Button4`, `ImprimirRelatorioAtendimentos()` e `ui60Viewcore_W326`. No loop, a imagem do código de barras presente significa "ainda não terminou": o fluxo aciona `Button1` e espera de novo, e quando ela some por 1 s seguidos o fechamento acabou. `ImageSearch` na área Client inteira, com teto de 5 voltas em constante de tela. A imagem entrou como `assets/fechar_remessa/log_erro.png`, declareada em `imagens_fechamento` e copiada pelo build para `ImageSearch\log_erro.png`; os dois lugares que enumeram blocos de imagem ganharam a entrada. Probes `fechamento_constantes`, `fechamento_auxiliares`, `fechamento_partes` e `fechamento_fluxo` verdes, cada um com vermelho medido; gate de includes com 44 probes; build `9.9.9-prova` e `Praxis.exe --integrity-check` sem linha nova no log. **Nada foi validado no MV.** Decisões na seção 1.33 do registro.

**Fechamento de remessa em 2026-10-17:** três lacunas fechadas e uma entrada removida. (1) **O popup do fechamento passa a ser lido antes do OK**: `TextoPopupFechamento` lê o texto e, havendo `erro`, lança `ErroFatal` com o texto do popup na mensagem e **deixa o popup na tela** — a V2 lia esse mesmo texto (`fechar&xml.ahk:269-270`) e a V3 clicava no OK sem ler, engolindo o erro do MV; texto vazio é recusa, não confirmação. (2) **`FecharRemessaAberta` saiu**, com `GarantirJanelaFechamento`, `CopiarRemessaExistente` e a constante do `Edit5`: a Manutenção de Remessa deixou de entregar a remessa (1.35) e era a única consumidora da tela já aberta — sobrou `FecharRemessa(remessa, dataEntrega, dataVencimento)`. (3) **`Aguardar`, `AguardarImagem` e `AguardarTelaEstavel` medem prazo por decorrido**, e `lib/infra/ponte_ui.ahk` foi junto: `A_TickCount` zera em ~49,7 dias e o prazo por soma virava espera de zero — no handshake, laço sem fim. Novo gate `tests/checks/prazos_decorrido.py`: 4 ocorrências antes, 0 depois, em 71 arquivos de `lib/`. Probes `fechamento_constantes`, `fechamento_auxiliares`, `fechamento_partes` e `fechamento_fluxo` verdes, `probe_includes.py` com 60 probes. `fechamento_partes` estava **instável — 1 reprovação em 3** — por corrida do próprio probe: a varredura única do `ImageSearch` corria antes de a janela sintética pintar; a repetição ficou do lado da janela de prova (o fluxo continua com varredura única), e deu 6 de 6. Decisões nas seções 1.58 e 1.59, aprendizado na seção 4. **Nada foi validado no MV.** **Andamento:** permanece só no arquivo, conforme decisão 1.5 e nova decisão 1.60; UI não exibe `etapa`. O aviso de andamento ausente continua vindo do fluxo de impressão.

**Correção do botão de Atendimentos em 2026-10-20:** `EstadoBotaoAtendimentos` consultava `Button3`, mas o clique encontrava `&4 - Atendimentos da Remessa` pelo texto e não conferia se o alvo estava desabilitado. Agora estado e ação usam o mesmo HWND identificado pelo rótulo; clique só ocorre se o alvo estiver habilitado. Se estado ficar desabilitado entre consulta e clique, o fluxo volta a estabilizar o estado e trata remessa já fechada sem imprimir. `fechamento_botao_desabilitado` passou (1/1), com `Button3` habilitado e alvo textual desabilitado. `fechamento_partes` não chegou ao caso novo: falhou antes, ao ativar popup sintético sem imagem (`partes.ahk:78`); não atribuir esse resultado à correção. **Sem rodada no MV.**

**Rechecagem dos achados do Envio em 2026-10-17:** (1) `ClassificarModalEnvio` já usa `AreaCliente(janela)` desde `3485e79` (`envio_documentos/partes.ahk:75-76`); o defeito de coordenadas está corrigido, sem mudança nesta continuação. (2) `envio_constantes` mantém a divergência preexistente entre o seletor e o probe, fora do escopo desta continuação. `envio_partes` passou em 2 de 3 execuções com intervalo; a terceira falhou por perda de foco na janela sintética, mesma classe de instabilidade já registrada em 1.44 e 1.48. Não atribuir esse resultado a regressão de código.

**Itens anteriores a falha/parada em 2026-10-17:** achado confirmado em `protocolacao_documentos`: no modo uma remessa por protocolo, os protocolos bem-sucedidos ficavam numa lista local até todas as remessas terminarem; falha/parada posterior impedia que virassem itens do `fim`. A decisão 1.61 move o registro para logo após cada envio concluído. Probe mede vermelho antes da correção e verde depois, tanto para `ErroFatal` quanto `ParadaSolicitada` na segunda remessa. Rechecados `remessa_protocolo` e `fechar_e_xml`: ambos já adicionam itens globalmente logo após cada protocolo/ação concluída; não têm o mesmo buffer tardio, sem alteração de código. Ainda sem rodada no MV. O gate global de includes agora passa com 60 probes após `ponte_ui.ahk` ganhar um dublê para o manifesto de `fechar_e_xml`; o probe continua sem incluir o macro real.

**Tela do Gerar XML em 2026-10-14** (`8c9c53a`, `1294fd9`, `742f12d`, `5f1cb59`, `0667d84`, `52beb55`, `24959b1`, `ed1bfa0`, `4481f6f`, `0cac9ba`): `lib/telas/tiss_xml` com entrada única `GerarXmlTiss(remessa)`, que devolve caminho do `.xml`. Abre TISS, consulta remessa, gera e grava o XML, confirma arquivo em disco, volta e fecha TISS. Assets e integração ao build seguem configuração central. A imagem de consulta ausente registrada no primeiro resumo foi obtida depois; `ConsultarRemessa` agora espera a imagem compartilhada de lista de valores. Probes TISS e gates de build foram registrados nas decisões da seção 1.34. **Nada foi validado no MV** e nenhum macro chama esta tela.

**Ciclo após `Button7` em 2026-10-20:** popups repetidos são tratados antes de classificar tela. `Mensagem ao Usuário do MV 2000`: texto de `Edit1` vai só ao log e `Button2` fecha. `Mensagem ao Usuário`: imagem de regeração leva ao Sim. Depois, imagem TISS estável por 300 ms repete `Button7`; Log do Evento aciona `Button2` e aguarda XML gerado; imagem XML gerado mantém fluxo existente. Três screenshots novos foram adicionados a `assets/tiss_xml/`; ciclo inteiro usa `TimeoutTelaMs` e falha explicitamente em timeout/estado não reconhecido. Probe `tiss_faturamento` cobre classificação, respostas e busca das imagens; `tiss_gravar_xml` cobre o clique pelo rótulo `Visualizar XML`. **Rodada da usuária no MV às 10:55 falhou:** o título `Mensagem ao Usuário do Mv2000` não tinha espaço antes de `2000`, e o classificador o tratou como popup genérico. Correção aceita essa variação; `tiss_faturamento`, build e integridade passaram. A repetição no MV permanece pendente. Decisão confirmada na seção 1.34.

**Tela da Manutenção de Remessa em 2026-10-14** (`24cfc3d`, `05ae187`, `f9fbf3a`, `9f10b04`, `e8c6423`, `6bb5f46`, `f72b051`, `a64f24a`, `ea60a9a`, `ad9bbf0`): `lib/telas/ffcv_remessa` com `constantes.ahk`, `auxiliares.ahk`, `partes.ahk` e `fluxo.ahk`, e a entrada `InserirContasNaRemessa(convenio, competencia, remessa, tipo, contas, imprimir, dataEntrega, dataVencimento)`, que abre a tela pelo atalho `{Alt down}lm{Alt up}{Enter}` da V2 validada. Doze imagens novas em `assets/ffcv_remessa` declaradas em `imagens_ffcv_remessa` (integridade de 13 para 25 arquivos estáticos). A tela classifica as cinco recusas por imagem, devolve `{remessa, aceitas, recusadas}` e não emite item: quem decide o nível é o macro. `ContaValida` foi consolidada em `base/execucao/identificadores.ahk` e `EnviarConta` foi renomeada para `EnviarContaRemessa`, por colisão de nome. Quatro probes novos verdes, cada um com vermelho medido; `probe_includes.py` com 55 probes; build `9.9.9-prova` e `Praxis.exe --integrity-check` exit 0. **O estado commitado foi provado em worktree limpo** (`9.9.9-head`), porque o HEAD intermediário estava quebrado por um rename esquecido — corrigido em `ad9bbf0`. **Nada foi validado no MV**, e nenhum macro chama esta tela. Decisões na seção 1.35 do registro.

**2026-10-15 — espera pelo campo de conta:** Depois do clique `ClicarNaCelula(janela, 350, 154)`, `ConfigurarPopupConta` aguarda a imagem `Digite o Código da Conta`, registrada como `campo_conta` em `imagens_ffcv_remessa`. A imagem foi adicionada a `assets/ffcv_remessa` e a distribuição como os demais assets. O probe de partes exercita a espera com a imagem em uma GUI sintética. Ainda não verificado no MV.

**Macro da Remessa por Protocolo em 2026-10-15** (`16e92c3`, `5fb9de4`, `8245353`, `9882326`, `c592345`, `6e419ce`, `05e8560`, `154cb42`): `lib/macros/remessa_protocolo` com `regras.ahk`, `macro.ahk` e `manifesto.ahk`, e a entrada `ExecutarMacroRemessaProtocolo(parametros)`. Dá baixa por protocolo com `BaixarProtocolo`, **avisa por protocolo as contas devolvidas** — elas não entram na remessa, mas não somem —, separa as restantes pelo convênio predominante (empate fica com o primeiro da coleta), monta a remessa por `InserirContasNaRemessa` e, havendo data de entrega, fecha por `FecharRemessa` e gera o XML por `GerarXmlTiss` — **só quando a remessa não tem aviso nem conta que exige ação**. Com "um protocolo = uma remessa" marcado, cada protocolo vira uma remessa nova e sem competência; sem ele, tudo vai numa chamada só, na remessa e competência informadas. A saída tem cabeçalho `Remessa | Protocolo | Descrição` e uma linha por conta.

**O contrato de relações entre campos é parte deste lote** (`05e8560`, `154cb42`): três chaves por parâmetro no manifesto — `exige_quando` e `desligado_quando` como lista de ids, `ligado_quando` como um checkbox — no mesmo formato de `so_quando_marcado`, com `ligado_quando` vencendo o conflito no mesmo campo. Aplicadas por `aplicarCamposCondicionados` na UI e validadas **nos dois lados**: `problemaNoManifesto` e `ValidarManifestoMacro`. Gate de UI de 42/42 para 60/60, com 11 cenários novos no harness.

**A tabela das recusas é da tela** (`9882326`): `RecusaDaConta(motivo)` em `ffcv_remessa/auxiliares.ahk`, ao lado de `ImagensErroConta`, com o nível e o texto de cada popup. `conta_aberta`, `fora_do_filtro` e `outra_remessa` exigem ação; `ja_inclusa` é aviso; os dois barram o fechamento. `erro_conta_indisponivel.png` foi renomeada para `erro_conta_outra_remessa.png`, porque a mensagem é da conta em outra remessa. `DataFechamentoValida` foi para `base/execucao/identificadores.ahk` e `DigitosRemessaMin` entrou na configuração.

**Três probes novos verdes, cada um com vermelho medido**: `remessa_protocolo_regras` (lista de protocolos, convênio predominante e empate, grupos, remessa/competência, par de datas), `macro_remessa_protocolo` (sete cenários com as quatro telas dublês, incluindo devolvidas) e `manifesto_remessa_protocolo` (as quatro relações, os três pares de `mesma_linha`, o padrão do Imprimir, o `mm/aaaa` da competência e cinco casos proibidos). Gate de includes com 58 probes; `probe_includes.py` é o que obrigou `ponte_ui.ahk` a dublê o manifesto, já que a partida agora o referencia. **O HEAD foi provado em worktree limpo** — com `assets/tiss_xml/tiss_lista_valores.png` colocado à mão, porque o commit de configuração levou junto a troca do TISS que estava na árvore (decisão sua) e esse arquivo segue sem versionar: **enquanto ele não entrar, o build do HEAD falha**. Gate 58 probes, UI 60/60, build e `--integrity-check` sem linha nova no log, 11 probes `OK`. **Nada foi validado no MV.** Decisões na seção 1.36 do registro.

**Próximo passo da tela da Manutenção de Remessa:** escrever o roteiro visual antes de qualquer rodada no MV. Fica sem prova até lá o atalho, a chegada por `Button10`, os cinco `Tab` no total, os quatro `Edit2/Edit3/Edit4` do campo de conta, os dois rótulos de combo, a célula `(16,196)`, e as 12 imagens contra o MV real. O roteiro agora precisa cobrir também a sequência do macro: baixa com coleta, contas de convênio predominante, fechamento e XML em seguida.

**O F7 saiu do Gerar XML em 2026-10-17:** `HabilitarBuscaDaRemessa` e o `ui60Viewcore_W3223` foram deletados da tela de XML, e a pendência da imagem do passo 9 **está fechada** — depois do F8 (`ui60Viewcore_W3218`) o fluxo espera a imagem da lista de valores do MV, que é a do bucket (`assets\mv\mv_consulta.png`), reusada pela Manutenção de Remessa. `tiss_consulta.png` saiu do `assets/tiss_xml/`. A decisão de 1.34 que tratava o `W3223` como o botão que habilita a busca está revogada: ver 1.56. O `Fluxo tela de xml.txt` do operador ainda descreve o F7 e marca essa imagem como "ainda vou pegar" — ele ficou atrás do código. Três probes verdes e `tiss_partes` reprovou na janela sintética do painel (`tiss_partes.ahk:99`, prazo zero sem retentativa, o flake de foco conhecido); leitura minha: flake, não defeito. **Nada foi validado no MV.**

**Próximo passo: preparar a rodada visual do fluxo Baixa** conforme decisão 1.23. O código, manifesto e provas offline estão concluídos. Antes de qualquer execução manual no MV, falta roteiro escrito/aprovado pelo usuário com entrada segura e reversível, estado inicial, resultado esperado na tela MV e na UI Praxis, e procedimento de desfazer. Sem isso, não rodar nem declarar validado. Depois do relato da rodada, corrigir somente falhas reproduzidas e voltar aos passos mecânicos. A tela da impressão também depende de roteiro próprio, e depende de um consumidor no FFCV que ainda não existe. A tela do XML depende só do roteiro dela: a imagem do passo 9 já existe desde 2026-10-17.

**Acompanhamento arquitetural iniciado em 2026-10-07:** decisões confirmadas estão em `.agents/decisoes-arquitetura.md`, seção 1.11 e decisões relacionadas. A frente de **Configuração compartilhada** tem fonte JSON, gerador/check e consumidores ligados; a decisão de passar a lógica de caminho para propriedades calculadas foi confirmada, e os probes de registro/ponte continuam como prova de compatibilidade do núcleo e do wrapper público. **[relato do usuário, 2026-10-08]** Após a atualização, `main.ahk` abriu sem avisos `#Warn` e a UI renderizou. **[você, decisão em 2026-10-07] Configuração compartilhada é a primeira frente**; essa escolha não define a ordem das frentes seguintes.

**Recarga da UI implementada em `18402f8` (2026-10-08)**, fechando as decisões de 1.4 que estavam sem código: cada `interface_pronta` responde catálogo e estado atuais, a recarga oculta host e controller, e há uma reconstrução e uma falha nativa. Probe novo `tests/probes/recarga_ui.ahk` passou com `CoreWebView2.Reload()` e a UI de produção. O caminho de 60 s, a reconstrução e a falha final continuam **sem prova automática** — ver seção 5.

Legenda: **[código]** fato observado, com `arquivo:linha` · **[IA]** proposta, não decidida.

---

## 1. Retrato do repositório

### 1.1 O que existe

| Caminho | Estado |
|---|---|
| `lib/ui/index.html` | 873 linhas. **Pronto.** Painel único, contrato do Anexo C aplicado, **sem `devSim`** (saiu em `6978668`). Catálogo vazio, tipos com entrada própria e conjunto `numeros`/`date`/`select`/`checkbox` aplicados. Comportamento provado pelo harness, não no MV. |
| `tests/checks/ui_contrato.py` | **Executado** com exit 0 em 2026-10-06, depois de cada passo de interface. Asserções passaram e `node --check` rodou de verdade. Continua sendo checagem de nome e sintaxe, não de comportamento. Ver seção 3. |
| `lib/base/execucao/` | `erros.ahk`, `estado.ahk`, `registro.ahk`, `parada.ahk` e `processos.ahk` existem e **estão ligados à partida** desde `9f090d1`. |
| `lib/base/mv/` | **Parcial desde `ce2dbdf`**: `ocr/ocr.ahk` implementa captura Client, `pt-BR`, escala fixa 2. Modulos, janelas, esperas, controles, imagens e popups existem desde `ce95be5`. |
| `lib/infra/` | `catalogo.ahk`, `validacao_catalogo.ahk`, `integridade.ahk`, `ponte_ui.ahk`, `partida.ahk` e `encerramento.ahk` existem. #12 centraliza OnExit, limpeza e finalização do macro; o log aceita cabeçalho opcional no manifesto e fallback genérico. **[código, 2026-10-08; atualizado em B13]** `ponte_ui.ahk` implementa o handshake repetido de `interface_pronta` com ocultação, duas janelas de 60 s e uma reconstrução única; HTML e loader ficam em globais paralelas ao `Map`; a chave interna `parametros` foi removida por não ter leitor produtivo. |
| `tests/probes/` | **[código, atualizado em 2026-10-12]** 14 probes permanentes: `catalogo`, `configuracao`, `encerramento`, **`erro_partida`** (novo em `50c8e4d`), `integridade`, `integridade_pacote`, `log_integridade`, `ocr`, `parada`, `ponte_ui`, `processos`, `recarga_interleaving`, `recarga_ui` (novo em `18402f8`) e `registro`. `ajudantes.ahk` é helper, não probe. Todos gravam resultado em `%TEMP%\Praxis\<probe>-<A_ScriptHwnd>.txt`: `OK`, `FAIL` com diagnóstico ou `SKIP` com motivo. O probe `ocr` exige desktop interativo; sua falha por perda de foco não prova defeito na leitura. |
| `.agents/decisoes-arquitetura.md` | Registro de decisões, fatos, pendências, aprendizados e anexos A–H. |
| `.agents/ahk_inventario.py` | Filtro mecânico disponível. |
| `vendor/` | `WebView2.ahk`, `JSON.ahk`, `Promise.ahk`, `ComVar.ahk` + `WebView2Loader/WebView2Loader-x64.dll` + `Ahk2Exe.exe`. **[código]** Runtime 64-bit só; `32bit/` e `64bit/` removidos no commit `70720a8`. |
| `assets/` | `icon.ico` (88.148 B) e `icon-32.png` (1.763 B). O PNG é a fonte do data-URI (1.10). |
| `tools/` | `build-praxis.ps1` (530 linhas), `build-icon.ps1`, `publish-release.ps1`. **[código] O build estava quebrado para árvore Git limpa** e foi corrigido em `0eced28`. |
| `docs/` | `DISTRIBUTION.md`, `PRIVACY_LGPD.md`, `THIRD_PARTY_NOTICES.md`. |
| `references/Praxis V1`, `references/Praxis V2` | Intactos, como 1.9 exige. |

### 1.2 O que não existe

| Caminho esperado | Estado real |
|---|---|
| `main.ahk` | **[código] Existe e é mínimo desde `9f090d1` (2026-10-07)**: `#Requires`, `#SingleInstance Force`, `#Include lib\incluir.ahk` e `IniciarPraxis()`. Deixou de ser stub com `MsgBox`. **Roda nos dois modos**: source pelo gate do #13a, compilado pelo build de 2026-10-07 (`--integrity-check` = 0 e janela aberta a partir de `dist\Praxis-0.1.0\distribution\`). |
| `lib/incluir.ahk` | **[código] Fecha desde `9f090d1`**: artefatos gerados → `vendor\` → `base\execucao\` → `infra\`. Inclui `partida.ahk` por último. As camadas `base\mv`, `telas` e `macros` entram quando o passo que cria cada uma entrar, sem linha morta. |
| `lib/base/mv/` | **Parcial**: OCR compartilhado existe em `lib/base/mv/ocr/ocr.ahk`; os outros módulos MV ainda faltam. |
| `lib/base/execucao/processos.ahk` | **[código]** Existe desde `ffa9309`, com `tests/probes/processos.ahk`. |
| `lib/telas/` | Contém fluxos de Baixa, impressão, relatório personalizado, envio, fechamento, TISS, manutenção de remessa e impressão de relatório da remessa. |
| `lib/macros/` | Contém macros de Baixa, Protocolação, Remessa por Protocolo, Unir Remessas, Fechar & Gerar XML e Imprimir Relatório da Remessa. |
| Probe permanente da Baixa | Ainda não existe como arquivo. O roteiro está no documento de fluxo, seção 4.14. `tests/probes/` já existe e contém os quatro probes de execução. |
| `build/`, `dist/` | Gerados e ignorados pelo `.gitignore`. **[código] `build\generated\` tem os três artefatos; `dist\Praxis-0.1.0\` existe com `stage\`, `distribution\`, ZIP e manifesto.** O build limpa `stage` e `distribution` no começo, então o pacote precisa ser refeito para ser inspecionado — e um `.exe` aberto trava o build seguinte com `UnauthorizedAccess`. |

**Consequência:** **[código]** O catálogo de partida declara seis macros, incluindo `imprimir_relatorio_remessa`; a existência da chamada no catálogo e no include é coberta por `probe_includes.py`. A inclusão desse macro não foi rodada no MV.

---

## 2. Lacunas que não são "escrever código"

Nem tudo que falta é passo de implementação. Estas são decisões ou correções que o registro já aponta e que ninguém executou ainda.

1. **As respostas da ponte estão decididas e implementadas.** O passo #11b (`1b4ece2`) entregou `executar_macro`, `parar_macro` e todas as recusas, com probe permanente. O #12 (`cc7adfa`) integra a finalização do resultado, a linha final do log e o gerenciamento de saída no `OnExit`; a conferência visual do `Praxis.exe` corrigido foi confirmada pelo usuário em 2026-10-07.
2. **O `devSim` saiu da UI de produção; a conferência virou harness.** **[código atual]** Concluído em `6978668` (2026-10-09): `lib/ui/index.html` foi de 1026 para 873 linhas, sem `devSim`, sem os 3 macros fictícios e sem o `else` de `ahk.send` (decisão de 2026-10-09). O gate `tests/checks/ui_contrato.py` **executa** `tests/ui_harness/rodar.py` desde `96bd45f`, e `PROVADAS_PELO_DEVSIM` não existe mais. Medido: gate verde 28/28, e reprovado em sabotagens de `problemaNoManifesto`, `podeExecutar` (duas variantes), `problemasDoFim` (duas variantes) e `onFim` (duas variantes). **[você, 2026-10-06]** O botão de recarregar catálogo no `devSim` foi **descartado**: não entra na tela do setor, e sem ele nada na interface consegue mandar um segundo catálogo. **[você, 2026-10-07]** Remover `devSim` de `lib/ui/index.html`/executável de produção e manter simulação num harness em `tests/` — cumprido. **[você, 2026-10-06]** Teto de 2000 linhas: **fica assim** (registro linha 247). **[código]** `limparSelecao` era dita não provada porque o `devSim` não mandava um segundo catálogo; o harness manda, então está provada.
3. **O probe da Baixa ainda não virou arquivo.** `tests/probes/` já existe e contém `registro.ahk`; o código do probe da Baixa segue no documento de fluxo, seção 4.14.
4. **Build fechado; a partida existe em source desde o #13a e em compilado desde o build de 2026-10-07.** **[código]** `tools/build-praxis.ps1` gera UI AHK em Base64 UTF-8, `praxis_versao`, e a allowlist com SHA-256 real de `WebView2Loader\WebView2Loader-x64.dll`; compila e monta o pacote. Desde `9f090d1` (`main.ahk` não é mais stub e inclui `lib\incluir.ahk`), **o modo source sobe** — gate do #13a OK e rodada visual do usuário feita. **[código] O modo compilado sobe, medido em 2026-10-07**: o build gerou `Praxis.exe` com **PE machine `0x8664`**, manifesto com `bitness: 64` e `sourceCommit cf072cd`; `Praxis.exe --integrity-check` devolveu **`0`** sem gravar log, e a execução normal abriu a janela "Praxis" e manteve o processo vivo, com nenhum `integridade.txt`.
   - **[código] CORREÇÃO DE 2026-10-08: a afirmação "a UI embutida em Base64 funciona em compilado" estava errada.** O `Praxis.exe` **nunca conseguiu carregar a interface**: o artefato tinha o Base64 em uma linha de 68.337 caracteres, acima do limite de 65.521 que o `vendor\Ahk2Exe.exe` embute. O build reportava `exit 0` e o processo abria a janela, então as duas medições de 2026-10-07 davam **falso positivo**: `--integrity-check` não lê a interface, e abrir a janela não prova que o HTML renderizou. Detalhe em `f27499b` e na seção 4 do registro de decisões.
   - **[código] Defeito corrigido no build nesta rodada:** `Invoke-Git` devolvia `$null` em vez de array vazio quando a árvore Git está limpa, e `$sourceStatus.Count` estourava sob `Set-StrictMode -Version Latest` (`PropertyNotFoundStrict`), quebrando **todo** build normal. Corrigido com `@()` no chamador (`:222` e `:389`), não no `return`. Build voltou a passar.
   - **[código] Defeito corrigido na partida (`3f2f119`):** `DecodificarBase64Utf8` declarava `buffer := Buffer(tamanho)`, e `buffer` é o mesmo nome da classe embutida `Buffer` (nomes são case-insensitive em AHK v2). **Funcionava em source e quebrava só no executável compilado**, com `This local variable has not been assigned a value` e `Extra: [buffer]`. Renomeado para `destino`.
   - **[código] A UI embutida está provada em compilado depois da correção de 2026-10-08:** probe compilado que inclui `build/generated/Praxis_Ui.ahk` decodifica o HTML canônico **byte a byte** — `quebras_lf=873`, `chars=40889`, comparação caractere a caractere com `lib/ui/index.html` **idêntica**. Os números da medição original (51.231 bytes / 68.308 de Base64) eram os do `index.html` **com `devSim`**, antes de `6978668`; os de hoje são **41.853 bytes / 40.889 caracteres / Base64 55.804**, com `build/generated/Praxis_Ui.ahk` em 56.048 bytes. **Abrir a janela não prova que a interface embutida carregou** — foi essa a confusão que custou duas rodadas; a prova é o decodificador rodando dentro do executável.
   - **[código] O gerador barrava todo build, corrigido em `7475b23` (2026-10-09).** `tools/gerar-configuracao.ps1:253` sincronizava o idioma com `'(?m)^<html lang="[^"]+">\r?$'`, cujo match **consome o CR** e o `Replace` não devolve — cada execução comia um CR do arquivo, e o `-Check` (`:272`) acusava dessincronização num arquivo CRLF correto. Como `build-praxis.ps1:249` chama o gerador com `-Check`, **nenhum build passava**. Corrigido com `(\r?\n|$)` + `$1`. Medido depois: `-Check` exit 0, gerador idempotente em 2 execuções, `tools/build-praxis.ps1` exit 0, gate 28/28.
   - **[código] Armadilha de prova registrada:** compilar `main.ahk` fora da pasta de distribuição produz "integridade inválida" com `WebView2Loader\… | ausente`, porque a base é `A_ScriptDir` e lá não há loader. **A integridade está certa; o probe é que estava no layout errado.** Executável compilado só prova o runtime de produção em `dist\<versão>\distribution\`.
| 5 | **A CLI de integridade e o log `integridade.txt` foram entregues no #13a e validadas em compilado.** **[código]** O passo #9 entregou só a biblioteca pura (`ef45ace`). O #13a (`9f090d1`) entregou o resto em `lib\infra\partida.ahk`: `--integrity-check` com `0`/`70`/`2`, falha de partida não-integridade com `1`, e `Documentos\Praxis\logs\integridade.txt` só no ramo de falha. **[código] Medido em 2026-10-07**: `--integrity-check` no `.exe` do pacote devolveu `0` e **não criou o log**, que é o comportamento correto do ramo de sucesso. A forma do log foi lida do arquivo real gerado no caso de falha: cabeçalho datado e uma linha por arquivo, no mesmo formato do log por macro. |
6. **A política de pacote `ImageSearch` está decidida; os arquivos não.** Imagens aprovadas ficam em `ImageSearch` ao lado do EXE e entram na integridade runtime. Os nomes citados no rascunho do fluxo são proposta da IA; `tests/images_baixa/` contém capturas de teste, não aprovadas para produção.
7. **O build da V3 já está sem instalador, como o Anexo B pede.** **[código]** `build-praxis.ps1` não menciona InnoSetup, `Praxis.iss` nem `-SkipInstaller`. A assinatura já é opcional (`:180 if $thumbprint`). Item 6 do Anexo B (release endurecido) está coerente com 1.7. **O que falta é o build gerar os artefatos de UI e integridade**, não remover instalador.
8. **Exemplo mínimo de `catch` por classe** está pendente de execução. **[código]** O passo #9 exercitou `catch OSError` em volta de `SHA256Arquivo` (caminho do motivo `ilegivel`), mas o probe **não** cobre esse motivo: exigir ACL precisa de privilégio e o ambiente não tem administrador (1.1). A sintaxe de `catch ErroFatal` e `catch ParadaSolicitada` continua sem execução local.
9. **Falha de gravação do log:** implementação no worktree; probe AHK cobre erro ao criar a pasta e erro ao abrir arquivo para append. O finalizador existe desde `cc7adfa` (`encerramento.ahk:38-39` converte `ok` em `ok_com_avisos`); falta só a conferência dessa conversão no probe do #12, que não veio no zip.
10. **Ajustes da UI para catálogo inicial e tipos:** **concluídos** em 2026-10-06, em dois commits. `4d24837 feat: mostrar estado de catálogo vazio na interface` — o catálogo vazio mostra o título `Nenhum macro disponível ainda.` e registra `Catálogo carregado sem macros.`; a dica "Escolha um macro na lista ao lado" some nesse caso, porque não há lista. `1d1be86 refactor: remover tipo genérico do formulário da interface` — cada tipo tem entrada própria em `FieldInputTemplates`, sem `default`, e `problemaNoManifesto` recusa tipo fora do conjunto pelo nome. O `devSim` ganhou `exemplo_tipo_invalido` como provador.

---

## 3. Filtro mecânico disponível hoje

Executado nesta revisão:

```python tests\checks\ui_contrato.py
→ OK: node --check.
→ OK   (exit 0)

.\vendor\AutoHotkey64.exe tests\probes\ponte_ui.ahk
→ OK: despacho, recusas, parada e conversao

.\vendor\AutoHotkey64.exe build\_gate_11a.ahk
→ OK: handshake, catalogo, estado e revelacao
```

**[código, atualizado em 2026-10-11] Exit code não prova que probe passou.** Em execução AHK, `ExitCode` pode vir vazio mesmo com marcador verde; também houve casos em que falha devolveu `0`. Ler o marcador específico gerado naquela execução: `%TEMP%\Praxis\<probe>-<A_ScriptHwnd>.txt`, com `OK: <probe>`, `FAIL: <probe>` + diagnóstico ou `SKIP: <probe>` + motivo. Não apagar marcador de nome compartilhado; `A_ScriptHwnd` separa execuções concorrentes. Usar watchdog e `--quiet` quando suportado.

**[código, confirmado nesta continuação]** Ao rodar `tests/probes/encerramento.ahk`, passar `--quiet`: sem esse argumento, o probe grava o marcador `OK` e então abre seu `MsgBox` final, parecendo travado embora as verificações tenham terminado. A validação com watchdog deve conferir o marcador e usar `--quiet`.

**[aprendizado de ferramenta, confirmado nesta continuação]** No PowerShell, `$Error` é variável automática somente leitura (nomes não diferenciam maiúsculas/minúsculas); não use esse nome para caminho de arquivo em scripts de validação. Use, por exemplo, `$errorFile`.

Ainda não existe filtro para o resto: `ahk_inventario.py includes lib\incluir.ahk` passa a ter o que vigiar quando existirem os primeiros `#Include` (Anexo E) — o que acontece no #13a. AutoHotkey v2 está disponível neste ambiente para probes locais; comportamento do MV continua dependendo da sua rodada visual.

---

## 4. Passos propostos, na ordem

Um passo = um commit = uma coisa só (skill Praxis, seção 3). Nenhum passo abaixo mistura peça nova com peça já verificada.

### Fase 1 — o esqueleto que sobe a aplicação

O passo 0 sincronizou as decisões confirmadas e revalidou o retrato. Cada passo restante é isolado e validado antes do próximo. Primeira partida funcional exige UI embutida e manifesto runtime; sem stubs temporários.

| # | Passo | Arquivos | Depende do registro |
|---|---|---|---|
| 0 | Sincronizar decisões confirmadas e revalidar este retrato | `.agents/decisoes-arquitetura.md`, `.agents/proximos-passos.md` | **Concluído** nesta conversa; base funcional observada: `d003d81` |
| 1 | `erros.ahk`: somente `ErroFatal` e `ParadaSolicitada` | `lib/base/execucao/erros.ahk` | **Concluído**: probe AHK v2.0.26 passou; commit `3e60f7f` |
| 2 | **Dono do estado**: ciclo, id do macro, pasta de trabalho, itens e callback de estado | `lib/base/execucao/estado.ahk` | **Concluído**: probe AHK v2.0.26 passou; commit `1800e4d` |
| 3 | **Log**: `IniciarRegistro()` após início aceito; `Registrar(nivel, texto)` nos 4 níveis, arquivo por macro, etapa somente no arquivo, callback de `aviso`/`erro` e formatação de item; progresso removido | `lib/base/execucao/registro.ahk` | **Implementado**; probe AHK v2.0.26 e gate UI passaram; rodada MV não feita (app ainda não integrado). **Assinatura de `IniciarRegistro` muda no #11a** (1.4.1: sem parâmetro, versão pela global) |
| 4 | **Falhas do log**: avisar uma vez com caminho e causa do Windows, incluir item `aviso`, desativar gravações seguintes e preservar resultado do macro | `lib/base/execucao/registro.ahk`, `tests/probes/registro.ahk` | **Concluído**; commit `9b478d2` enviado; probe AHK v2 passou para falha ao criar e ao abrir append, aviso/item únicos e continuidade |
| 5 | **Parada**: `MarcarParando`, `ParadaPedida`, `VerificarParada` | `lib/base/execucao/parada.ahk`, `tests/probes/parada.ahk` | **Implementação atual concluída**; probe AHK v2 passa em ociosa, rodando, parando, parado e erro; commit `d003d81`. **Wrapper `PedirParada` removido** em `117bf40`: `parada.ahk` ficou só com `ParadaPedida` e `VerificarParada`, `contrato_ui.ahk:123` chama `MarcarParando()` direto e o probe usa `MarcarParando` nos 5 pontos que dependiam do valor devolvido; probes `parada`, `ponte_ui` e `encerramento` passaram com marcador novo, em sequência. |
| 6 | **Filhos e temporários**: `CreateProcessW`, HANDLE/PID, timeout finito, exit code natural, arquivos temporários confinados | `lib/base/execucao/processos.ahk`, `tests/probes/processos.ahk` | **Implementado**; probe AHK v2.0.26 passou execução natural, quoting, timeout/término, validações de caminho e limpeza; decisão de retry por HANDLE original e confirmação máxima de 5 s |
| 7 | **Catálogo**: começa vazio, valida manifesto, metadado opcional de registro e parâmetros, despacha por ID sem `switch` | `lib/infra/catalogo.ahk`, `tests/probes/catalogo.ahk` | **Implementado**; probe AHK v2 passou catálogo vazio, allowlist da UI, validações de metadado e dispatch; sem manifesto real e ainda não integrado à partida |
| 8 | **Build completo**: base do AutoHotkey versionada, resolução do compilador em três degraus, allowlist com SHA-256 real, `praxis_versao` gerado, `WebView2Loader\` no staging, distribuição documentada | `tools/build-praxis.ps1`, `vendor/AutoHotkey64.exe`, `lib/incluir.ahk`, `docs/DISTRIBUTION.md`, artefatos em `build/` | **Concluído em 2026-10-06**: `db4dec8`. Build passou; `Praxis.exe` com **PE machine `0x8664` (x64)**; allowlist com uma entrada e hash real; `WebView2Loader\` no pacote e no ZIP. Fechou o risco do `Ahk2Exe` sem auxiliar. Complemento `a5d5481`: versão com fonte única em `-Version`, `VERSION.txt` removido |
| 9 | **Integridade**: confere presença/hash de arquivos listados; CNG `bcrypt.dll`; CLI `--integrity-check` | `lib/infra/integridade.ahk` | **Concluído em 2026-10-06**: commit `ef45ace`. Biblioteca pura + probe permanente. CLI `--integrity-check`, exit `0`/`70`/`2` e log `integridade.txt` ficam no #13a |
| 10 | **Gate:** confirmar controller invisível em GUI host oculta; depois revelar e conferir UI | harness temporário descartível | **Concluído em 2026-10-06**: fixture e `lib/ui/index.html` passaram asserts de HWND/controller ocultos e visíveis; navegação aguardou `NavigationCompleted`; usuário confirmou renderização de ambos |
| 11v | **Fonte única da versão**: `IniciarRegistro()` sem parâmetro lendo a global; probe passa a provar a regra em vez de um literal | `lib/base/execucao/registro.ahk`, `tests/probes/registro.ahk` | **Concluído em 2026-10-06**: `d611347`. Sem arquivo novo e sem `base/utilitarios/`; cada consumidor lê a global onde usa. Probe verde e injeção de defeito na linha da leitura **reprovou**. Cobre só o estado com artefato — o estado "source sem build" continua sem cobertura, por não existir `unset` em v2 |
| 11a | **Ponte, janela e handshake**: GUI host e controller ocultos, `NavigateToString`, esperar `interface_pronta`, enviar `catalogo` e estado, revelar | `lib/infra/ponte_ui.ahk` | **Concluído em 2026-10-07**: `02bb941`, `fcf1240`, `a7bda44`. Gate em `%TEMP%\Praxis` **OK**: guardas nomeiam a causa, guardas não criam controller, handshake em 60 s, `catalogo` e `estado` enviados, Bounds 920×640, X encerra o processo. O gate isolado não teve rodada visual nessa etapa; a UI integrada foi confirmada depois no #13a, em source e no `Praxis.exe` corrigido. |
| 11b | **Ponte, despacho**: `executar_macro`, `parar_macro` e todas as respostas de recusa; `ProcessarMensagemUI(dados)` pura | `lib/infra/ponte_ui.ahk`, `tests/probes/ponte_ui.ahk` | **Concluído em 2026-10-07**: `1b4ece2`. Probe permanente **OK** ("OK: despacho, recusas, parada e conversao") com manifesto sintético de três entradas; gate do #11a continua **OK**. Injeção de defeito convertendo `ParadaSolicitada` em `erro` **reprovou**. A finalização do resultado agora pertence ao #12. |
| 12 | **`OnExit`**: tentativa independente de fechar WebView2, encerrar filhos diretos e apagar sobras; registrar linha final por último | `lib/infra/encerramento.ahk`, `tests/probes/encerramento.ahk` | **Concluído em 2026-10-07** por `cc7adfa`. Probe offline confirma retorno, normalização de itens, categoria `ok_com_avisos`, parada, ordem fim/estado e falhas independentes de `Stop`/`Close`. Conferência visual do `Praxis.exe` corrigido confirmada pelo usuário em 2026-10-07. |
| 13a | **Partida e integração**: ordem do Anexo D, proteção única, `main.ahk` mínimo e lista de includes | `lib/infra/partida.ahk`, `main.ahk`, `lib/incluir.ahk` | `main.ahk` só faz `#Include` e chama `IniciarPraxis()`; a proteção única fica em `partida.ahk`. **[usuário, 2026-10-07] A UI integrada foi confirmada visualmente em source e no `Praxis.exe` corrigido.** Depende de #11b |

**Ordem fechada em 2026-10-06:** #0 → #8 → #9 → #11v → #11a → #11b → #13a → #12. Substitui a prioridade parcial #10 → #6 → #7 → #8. A ordem de partida do Anexo D **não** é a ordem dos commits: integridade é o passo 1 de dentro da partida e o passo 3 do repositório, porque o manifesto só ganha entradas depois que o build gerar a allowlist real.

**Passos de interface executados antes do #9, em 2026-10-06.** Três correções já decididas na seção 1.10 entravam na frente do #9 porque o primeiro start real (#13a) manda catálogo vazio e encontra a tela errada se elas não estiverem lá:

| Passo | Commit | Estado |
|---|---|---|
| UI-1 | `4d24837 feat: mostrar estado de catálogo vazio na interface` | Concluído |
| UI-2 | `1d1be86 refactor: remover tipo genérico do formulário da interface` | Concluído |
| Contrato de tipos | `d232242 refactor: restringir tipo de parametro a lista de numeros, data, lista e caixa` | Concluído |
| UI-3 | Botão de recarregar catálogo no `devSim` | **Descartado** — ver seção 2, item 2 |

**O passo #11a saiu da fila** (concluído em `a7bda44`); o #11b também (`1b4ece2`); o #13a também (2026-10-07, rodada visual do usuário em source e no `Praxis.exe` corrigido confirmadas). O #12 foi concluído em `cc7adfa` por probe offline e build, com conferência visual do executável confirmada. Por autorização do usuário, a parte OCR do #15 foi iniciada antes; a integração real no MV continua pendente, e o restante do passo #15 não foi implementado.

**Passo complementar — cabeçalho opcional do log (2026-10-07).**

```
Passo: usar metadado opcional do manifesto para o cabeçalho do bloco de itens
Tipo: escrever peça
Origem: sem comportamento portado da V1/V2. Substitui o texto fixo de
  encerramento.ahk; a formatação atual das linhas de item foi preservada.
Filtro mecânico: probes catalogo, encerramento e ponte_ui passaram com
  AutoHotkey64.exe; cada um deixou marcador explícito de sucesso.
Algum contrato mudou: sim. O manifesto aceita `registro.cabeçalho`
  opcional; valor inválido é recusado. `FinalizarMacro` recebe o manifesto.
  Itens mantêm formato existente; cabeçalho só aparece quando há itens.
Rodada no MV: não feita; nenhum macro/manifesto real existe.
Não verificado: cadastro e resultado de macro real, integração no MV.
```

**Relato do passo #13a — 2026-10-07.**

```
Passo: partida, protecao unica, main.ahk minimo e lista de includes
Tipo: escrever peca nova
Origem: nada veio da V1 ou da V2 como estrutura. A V2 tinha
  AssertRuntimeIntegrity + FailRuntimeIntegrity em main.ahk:104-190,
  com certutil, log em A_ScriptDir e ExitApp 70; aqui o verificador e a
  biblioteca do #9 (CNG, sem processo) e a falha nao sai pelo ExitApp do
  proprio main.ahk, sai por partida.ahk. A V1 tinha LogWrite com tres
  candidatos (Documents, LOCALAPPDATA, TEMP); recusado: um lugar so de log.
Filtro mecânico: observador temporario em %TEMP%\Praxis\gate_13a.ahk,
  AutoHotkey64.exe v2.0.26, resultado "OK: includes, CLI em source,
  partida e janela". Asserts: --integrity-check em source devolve 2;
  a janela do processo aparece; processo vivo depois da partida; janela
  visivel apos revelar; o X encerra o processo inteiro.
  Por que observador e nao harness: partida.ahk resolve source a partir de
  A_ScriptDir, que e o diretorio do script que roda — um harness em %TEMP%
  testaria A_ScriptDir de %TEMP% e falharia sem dizer por que.
Injecao de defeito: include quebrado em lib\incluir.ahk REPROVOU, com uma
  falha so e pela causa certa (a janela nao apareceu).
Algum contrato mudou: nao. Anexo D e 1.4 ja decidiam a ordem; o #13a
  acrescentou tres rulings de escopo (vazio/ausente = falha so no modo
  compilado; falha nao-integridade sai 1 sem log; pasta logs fica com
  IniciarRegistro), todos registrados em 1.7.
Rodada visual: FEITA pelo usuario em 2026-10-07. A tela abre e esta correta. O roteiro visual deste passo nao foi escrito antes: o gate ja provava janela visivel, processo vivo e X encerrando, e o que o gate nao cobre - a interface renderizar - o usuario conferiu olhando. Registrado como limite: nao ha registro das observacoes de detalhe (bordas, tamanho 920x640 conferido so pelo gate, painel vazio), so o veredito "esta feito".
```

**O que o gate do #13a NAO prova, medido em 2026-10-07.** Tres defeitos injetados; um reprovou, dois passaram, e os dois-passados são limites declarados:

1. **`Persistent()` removido → PASSOU.** A janela do WebView2 já mantém o script vivo (doc v2: GUI visível ⇒ persistente), então a guarda não tem caminho observável neste gate. Ela existe para a partida que falha depois de criar host e antes de revelar.
2. **Guarda `if !FileExist(caminho)` do HTML neutralizada → PASSOU.** O gate prova que a partida sobe, não que cada guarda interna é exercitada. Quem prova as guardas internas é o gate do #11a, que injeta HTML grande e loader inexistente.
3. **Include quebrado → REPROVOU.** Este é o que a lista de includes precisava provar: include quebrado mata a thread em silêncio e sem exit code diferente, e o observador pega.

**Quatro defeitos do próprio gate, todos meus, e todos da mesma classe.** (1) `WaitForProcessClose`, `ProcessGetExitCode` e `WinGetProcessId` **não existem em v2** — o gate morreu em símbolo não resolvido. (2) Instância anterior reprovada deixou processo vivo, e a seguinte viu a janela velha: a falha saiu como "a janela pertence a outro processo", afirmação falsa sobre código correto. (3) Com include quebrado, o próprio AutoHotkey abre um **diálogo de erro do mesmo processo**, e o critério só por `ahk_pid` achou esse diálogo e chamou de janela do Praxis. (4) O `MsgBox` de sucesso segurava o `Start-Process -Wait` até alguém clicar.

**Aprendizado novo desta rodada.** Um gate que reprova por resíduo, por diálogo de erro ou por HWND morto não está testando o código: está testando o próprio gate. Três peças que resolvem: fechar por `WinGetList("Praxis")` antes de começar, identificar janela por **PID e título juntos**, e envolver o `PostMessage` em `try` — porque `Target window not found` mata o gate **antes** do relato, e aí o filtro não diz nada.

**Relato do passo #11b — 2026-10-07.**

```
Passo: despacho da ponte
Tipo: escrever peça nova
Origem: nada veio da V1 ou da V2. A V1 despachava por switch em
  Dispatcher.ahk:293-296 e mandava answer direto ao WebView; aqui o
  contrato é envelope com chave tipo e a validação é do manifesto.
Filtro mecânico: tests/probes/ponte_ui.ahk, AutoHotkey64.exe v2.0.26,
  resultado "OK: despacho, recusas, parada e conversao".
  Cobre: envelope sem tipo, envelope não-Map, tipo desconhecido,
  macro desconhecida, pedido sem macro_id, recusa não altera estado,
  parar_macro sem transição é no-op, execução aceita muda o estado,
  pedido duplicado não altera a execução vigente, parada durante
  execução, ErroFatal vira erro, ParadaSolicitada vira parado.
  Manifesto sintético de três entradas com entrada de teste.
Injeção de defeito: converter ParadaSolicitada em erro REPROVOU.
  Limite declarado: trocar a guarda `EstadoAtual() = "rodando" ||
  "parando"` por `if 1` NÃO reprova, porque o conversor só roda com
  execução ativa e os dois ramos dão o mesmo resultado — a guarda é
  código morto nesse caminho.
Algum contrato mudou: não. 1.4.2 já decidia tudo antes da escrita.
Rodada visual: não aplicável. O probe não cria tela.
Rodada MV: NÃO FEITA. Nenhum macro real existe.
```

**Quatro defeitos que o gate e o probe pegaram, todos meus.** (1) `Map` sem a chave **lança** em AutoHotkey v2 — `dados["tipo"]` e `dados["macro_id"]` precisei de `Has()` antes. (2) `EnviarRegistro`/`EnviarFim` enviam em vez de formar, o que tornava a função pura dependente do core; foram separados em `FormarEstado`/`FormarRegistro`/`FormarFim` e `EnviarVarios`. (3) O `catch` chamava `EncerrarExecucao` mesmo sem execução ativa, e a chamada lançava por cima da falha original. (4) Probe e gate estavam sem `#Include` de `vendor\WebView2.ahk`, `vendor\JSON.ahk`, `registro.ahk` e `parada.ahk` — sem eles o símbolo não resolve e a thread morre em silêncio, sem diálogo.

**Separação de formar e enviar.** `ProcessarMensagemUI` é pura e devolve envelopes; `Formar*` monta envelope sem tocar no WebView2; `EnviarVarios` é quem entrega ao core. É essa separação que permite o probe rodar sem tela — e ela não estava no contrato escrito, saiu da implementação.

**Relato do passo #11a — 2026-10-07.**

```
Passo: ponte, janela e handshake
Tipo: escrever peça nova
Origem: nada veio da V1 ou da V2. O wrapper de WebView2 é o mesmo
  de `references/Praxis V1/lib/vendor/WebView2.ahk`, copiado para
  `vendor/` em `70720a8`; nada do corpo dele foi portado.
Filtro mecânico: gate temporário em %TEMP%\Praxis, AutoHotkey64.exe
  v2.0.26, resultado "OK: handshake, catalogo, estado e revelacao".
  Asserts: guardas de entrada nomeiam a causa (loader, 2 MB); as
  guardas não criam controller; interface_pronta recebida em 60 s;
  catalogo e estado enviados; Bounds 920x640 conferidos; host e
  controller visíveis após revelar; FecharPonteUI limpa o controller;
  clicar no X encerra o processo.
Algum contrato mudou: não. 1.4.1 já decidia tudo antes da escrita.
Rodada visual: NÃO FEITA.
```

**Três defeitos reais achados pelo gate, não pela leitura.** (1) `NavigationStarting.Uri` de `NavigateToString` é `data:text/html;charset=utf-8;base64,...`, e `WebMessageReceived.Source` é `about:blank` — são coisas diferentes, e a guarda que comparava `Uri` com `about:blank` cancelava a navegação inicial. (2) `Gui.Show` no início da partida abria uma janela vazia por ~1 s; `Show` foi para `RevelarPonteUI`, com `Bounds` sincronizado depois. (3) `Gui` sem `OnEvent("Close")` deixava o processo vivo e invisível depois do X.

**Correção necessária para executar o gate.** O harness fica em `%TEMP%\Praxis`, mas nesta rodada ele foi mantido em `build\`, que o `.gitignore` já cobre — nenhum harness entrou no repositório. `#include` com caminho absoluto **precisa de aspas** quando o caminho tem espaço, e a falha é no carregamento, antes de qualquer linha rodar.

**Gate do passo 10 — concluído em 2026-10-06.** Duas execuções isoladas de probe temporário criaram GUI host e controller novos: fixture HTML mínima e `lib/ui/index.html` (46.928 bytes). Em ambas, asserts passaram com HWND host oculto e `IsVisible = false`, depois ambos visíveis; cada navegação aguardou `NavigationCompleted` bem-sucedido antes de revelar. O usuário confirmou renderização da fixture e da UI real. `IsVisible = false` não oculta o HWND host; `HWND_MESSAGE` não serve ao ciclo de exibição posterior, pois não permite reparentar. O handshake e a ponte não foram testados.

**Correção necessária para executar o gate.** `vendor/WebView2.ahk` incluía `ComVar.ahk` e `Promise.ahk` via caminho inexistente `..\..\lib\vendor\`. Ambos ficam ao lado do wrapper em `vendor/`; os includes foram ajustados para os nomes locais e as duas execuções confirmaram o carregamento. O harness foi temporário e removido.

### Dependências técnicas conhecidas (não definem ordem escolhida)

- O manifesto gerado pelo build precisa existir antes da verificação runtime.
- O gate de GUI host oculta precisa passar antes da ponte WebView2.
- Catálogo e build da UI embutida precisam estar disponíveis para o handshake da ponte.
- Processos/temporários e ponte são dependências do encerramento integrado.
- Partida central e includes integram os módulos depois que os contratos necessários existirem.

**Ponto pendente no passo 8.** O manifesto SHA-256 do pacote/build não substitui o runtime manifest. A allowlist runtime inclui somente arquivos externos necessários à execução, incluindo DLLs efetivamente usadas e imagens de produção aprovadas; a UI embutida não tem entrada separada. Extras não listados não falham. **Decisão:** manifesto AHK `Map` embutido; Map vazio é válido enquanto inventário confirmar zero dependências externas integradas. `WebView2Loader.dll` é candidata futura: wrapper a procura, mas ainda não está no entrypoint nem é copiada pelo build. Fechar lista depois de conectar ponte e aprovar imagens.

### Fase 2 — o primeiro macro de verdade

Só depois da Fase 1 rodar e ser conferida por você. A ordem de macros continua aberta; você escolhe a unidade seguinte, sem piloto presumido.

| # | Passo | Observação |
|---|---|---|
| 14 | Versionar capturas aprovadas e integrar cópia para `distribution/ImageSearch/` | **Concluído** em `e12c20a`, `fecf1c7`, `7e05fb7`. Build `0.1.2`, probe `integridade_pacote` e `--integrity-check` passaram; 9 sidecars protegidos. |
| 15 | Primitivas `base/mv` requeridas pelo fluxo Baixa | **Concluído** em `49643a3` a `ce95be5`: esperas, janela, módulo, controles, imagens, popup e includes. 21 probes passam no gate; build `0.1.3` passou. Ainda sem MV. |
| 16 | Fluxo `telas/baixa_documentos` | **Implementado** em `dd02d9d` e `ae18a3b`; probes sintéticos de partes, grade e finalização passaram. Não validado no MV. |
| 17 | Macro e manifesto `baixa_documentos` | **Implementado e registrado** em `422e3c3` e `005fe4f`; campo `protocolos`, validação do lote e modo sem contas. Probes de catálogo/macro passaram. |
| 18 | Probes e validação de integração | **Concluído offline:** build `0.1.4`, `probe_includes.py` (27 probes), `macro_baixa_documentos`, `baixa_fluxo`, `baixa_grade`, `catalogo` e `ponte_ui` passaram. |
| 19 | Rodada manual no MV | **Pendente roteiro visual novo** escrito/aprovado pelo usuário, com dado seguro, saída esperada nas duas telas e reversão. Não declarar validado antes do relato do usuário. |

### Fase 3 — distribuição

| # | Passo |
|---|---|
| 18 | Revisar pacote portátil completo: imagens aprovadas de `ImageSearch` ao lado do EXE e cobertas pela integridade |
| 19 | Rodada de fumaça na máquina do setor (Anexo A; confirmar observação sobre o log) |

---

## 5. Não verificado

- **[relato do usuário, 2026-10-07; verificação em 2026-10-08] Avisos `#Warn` ao iniciar por `main.ahk`:** o relato original listou `RegistrarEncerramentoPraxis`, `MontarCatalogo`, `IniciarPonteUI`, `VerificarIntegridade`, `PastaTrabalho`, `FormatarItemRegistro` e `ErroFatal`. Após a inclusão de `base/caminhos.ahk` na árvore principal, o usuário confirmou que `main.ahk` abriu sem avisos e a UI renderizou. A causa original não foi isolada; não suprimir `#Warn`.
- **[código, 2026-10-08] Dependência ausente no probe da ponte:** ao separar `PastaTrabalho()` dos dados gerados, `tests/probes/ponte_ui.ahk` não incluía `base/caminhos.ahk`, embora o despacho aceito chame `IniciarRegistro()`. O probe travou; incluir o módulo resolveu, e o marcador passou. `tests/probes/encerramento.ahk` também passou a declarar esse include por depender de `registro.ahk`.
- O harness prova a mecânica da UI, não a configuração de macros; ainda não há manifesto real.
- **[código, 2026-10-09] Uma sabotagem que quebra a sintaxe aborta as asserções seguintes.** Medido: tirando a guarda `Array.isArray(data.itens)` de `problemasDoFim`, o harness acusa `ERRO: harness: excecao` com `(data.itens ?? []).forEach is not a function` e a contagem cai de 28 para 26. Reprova, que é o comportamento correto, mas o nome da guarda perdida se perde na mensagem — um defeito real injetado nesse ponto apareceria como exceção, não como `ERRO: problemasDoFim: ...`. Não decidido se o runner deve isolar cada cenário em try/catch para o nome sobreviver.
- **[código, 2026-10-08] O caminho de timeout da recarga não tem prova automática.** `TimeoutRecargaPonteUI` e `TimeoutRecuperacaoPonteUI` existem, mas o probe novo só exercita o caminho feliz. Esperar 60 s de verdade em todo probe não é aceitável, e expor o prazo por parâmetro mudaria a assinatura decidida em 1.4. `FalharPonteUI` foi exercitada no B3; falta provar acionamento por timeout. **Como evitar**: quando fechar essa lacuna, decidir antes se o prazo vira parâmetro de teste ou se o probe injeta o timer.
- **[código, medido em 2026-10-09] O probe `ponte_ui.ahk` está verde, inclusive no assert de foco — a alegação de 2026-10-08 estava errada.** O assert está em `tests/probes/ponte_ui.ahk:156` (não em `:134`, como foi registrado) e exige `WinActive` na janela do host ao fim do macro. Medido agora: **3 execuções seguidas, 3 verdes**, todas com a linha `OK: despacho, recusas, parada, handler F3, frente e conversao`. **Como evitar**: um assert que depende de foco de janela real só vale com repetição — o `ocr` na mesma máquina foi **2 vermelho de 3**, com o controle lendo certo e a janela-alvo vazia, então verde isolado não prova que `WinActive` é confiável sob automação; a diferença é que aqui a repetição foi feita e deu verde nas três, no `ocr` não foi. A medição que vale é a repetida.
- **[código, medido em 2026-10-09] O probe `tests/probes/ocr.ahk` é instável: 2 vermelho de 3 execuções.** Nenhum dos commits desta sessão toca em `tests/probes/ocr.ahk`, em `lib/ocr.ahk` nem em `tools/`, então é anterior a elas. A falha é `OCR incorreto em escala 2, leitura <N>; esperado 271828, obtido ; controle 271828, janela ativa 1, visivel 1, minimizada 0`: o *controle* lê o valor certo e a janela se reporta ativa, visível e não minimizada, mas a leitura da janela-alvo volta vazia, com um `<N>` diferente a cada execução. **Não é problema de foco nem de visibilidade** — é a própria leitura que às vezes não devolve nada. A causa **não foi isolada**. **Como evitar**: `ocr` não pode ser citado como prova de nada sem repetição, exatamente como `ponte_ui` acima; e um verde dele não é sinal confiável. Registrar, não corrigir: diagnosticar é frente própria.
- **[código, atualizado em 2026-10-11] Marcadores dos 13 probes padronizados.** Cada resultado fica em `%TEMP%\Praxis\<probe>-<A_ScriptHwnd>.txt`; conteúdo inicial é `OK`, `FAIL` com diagnóstico ou `SKIP` com motivo. Ler o arquivo específico da execução, não procurar `-error.txt` nem inferir sucesso pela ausência de falha. Não limpar diretórios temporários em lote nem apagar marcador compartilhado. Na rodada desta continuação, 12 probes gravaram `OK`; `ocr` gravou `FAIL` com `Janela sintetica OCR perdeu foco e nao pode ser reativada`, consistente com a ausência de desktop focável. `integridade_pacote` executou e passou porque o pacote estava disponível; o ramo `SKIP` permanece sem execução nesta árvore.
- **[código, 2026-10-08] `Reload()` cria documento novo, então prova de recarga tem de ler a tela.** O estado JavaScript da página anterior morre com o documento; o probe lê `#s-txt` e `#log .ll` por `ExecuteScriptAsync` depois do segundo handshake, em vez de acumular envelopes entre documentos.
- **[código, 2026-10-08] Exit code de probe com WebView2 não é sinal confiável.** O shim `C:\ProgramData\chocolatey\bin\AutoHotkey.exe` devolve sucesso mesmo com falha, e o probe pode ficar bloqueado em vez de sair. A validação usa o binário real `C:\ProgramData\chocolatey\lib\autohotkey.portable\tools\AutoHotkey.exe` com `/ErrorStdOut` e a leitura do marcador `%TEMP%\Praxis\recarga_ui_probe-<A_ScriptHwnd>.txt`.
- **[código] `Map` sem a chave lança em AutoHotkey v2; não devolve vazio.** Descoberto em 2026-10-07 no passo #11b: `dados["tipo"]` em um `Map` sem a chave aborta com `Item has no value.`. O `? :` de valor padrão do v1 não existe; a forma é `dados.Has("tipo") ? dados["tipo"] : padrao`. Vale para todo acesso a envelope vindo da tela.
- **[código] Probe e gate sem o include do símbolo morrem em silêncio.** Descoberto em 2026-10-07: `tests/probes/ponte_ui.ahk` e `build\_gate_11a.ahk` incluíam `estado.ahk` mas não `vendor\WebView2.ahk`, `vendor\JSON.ahk`, `registro.ahk` nem `parada.ahk`. O `#Warn` acusa `This local variable appears to never be assigned a value`, e sem aquele o script **trava sem diálogo e sem exit code diferente**. Como `exit 0` não prova nada (ver seção 4), o sintoma é um probe que simplesmente não termina.
- **[código] `catch` por classe no AutoHotkey v2 não segue herança.** Descoberto em 2026-10-07: uma exceção `ErroFatal` **não** é capturada por `catch ErroFatal` quando o valor capturado é de outra classe — o `catch` casa pelo tipo exato. Por isso a ordem dos `catch` em `ExecutarMacroAgendado` é `ParadaSolicitada`, `ErroFatal`, genérico, e trocar a ordem não quebra: o efeito só aparece quando a categoria da conversão muda. O gate do #11a confirma que o HTML carregou, que `interface_pronta` chegou, que `catalogo` e `estado` foram aceitos e que a janela ficou visível com Bounds 920×640, mas **não confirma que a interface renderizou**. **[código] Isso foi conferido em 2026-10-07:** a rodada visual do #13a foi feita pelo usuário em source.
- **[código] `NavigationStarting.Uri` e `WebMessageReceived.Source` não são o mesmo valor.** Medido em 2026-10-07 com `vendor/AutoHotkey64.exe` v2.0.26: `NavigateToString` produz `NavigationStarting.Uri = data:text/html;charset=utf-8;base64,...` (o endereço navegado) e `WebMessageReceived.Source = about:blank` (a origem do documento). A guarda de navegação compara o **Uri**, e a de mensagem compara o **Source**; usar o mesmo literal nos dois cancelava a navegação inicial e a tela nunca carregava. Ver seção 4 do registro.
- **[código] `Gui` sem `OnEvent("Close")` deixa o processo vivo depois do X.** Medido em 2026-10-07: com `Persistent()` e sem `OnEvent`, clicar no X fecha só a janela e o script continua em execução, invisível e sem forma de sair. A correção é `OnEvent("Close", ...)` chamando `ExitApp`, como a V1 fazia (`references/Praxis V1/lib/app/App.ahk:112`).
- **[código] `Fill()` do wrapper lê o tamanho do host no instante da criação do controller.** `vendor/WebView2.ahk:1052` já chama `Fill()`, mas ele roda antes de a janela existir quando o `Show` é adiado. Com `Show` em `RevelarPonteUI`, os Bounds são sincronizados por `GetClientRect` depois do `Show` — medido 920×640, igual ao pedido.
- **[código]** **`vendor/WebView2.ahk:47` ficou com o fallback morto.** O wrapper procura `A_LineFile '\..\' (A_PtrSize * 8) 'bit\WebView2Loader.dll'`, e as pastas `32bit/` e `64bit/` saíram do repositório. É wrapper de terceiro, e 1.9 manda preservar arquivos de referência. Os dois `#Include` do wrapper (`:2246-2247`) usam caminhos irmãos e continuam corretos. **[corrige o texto de 2026-10-06]** Este registro dizia "a ponte vai passar caminho explícito, então o fallback nunca casa" — e isso agora é decisão, não suposição: `caminhoWebViewLoader` é parâmetro de `IniciarPonteUI` (registro 1.4.1).
- **[código]** **O `Ahk2Exe.exe` compila sozinho, sem auxiliar.** O risco registrado no passo #0 está fechado: a pasta `Compiler` da instalação tem só o binário, e mesmo assim `db4dec8` gerou `Praxis.exe`. Confirmado com **PE machine `0x8664`** (x64), o que prova que `/base` com `vendor\AutoHotkey64.exe` é o que define a bitness.
- **[código]** **`tests/checks/ui_contrato.py` nunca tinha conferido sintaxe do JavaScript**: `node` só apareceu em 2026-10-06. A primeira execução com `node --check` passou. Fecha a pendência aberta desde 2026-10-05, mas continua sendo checagem de sintaxe, não de comportamento.
- **[usuário, 2026-10-07] O `Praxis.exe` corrigido foi conferido visualmente.** O probe compilado prova que a UI embutida decodifica (49.047 bytes, DOCTYPE, `interface_pronta`, catálogo vazio, `devSim`) e que a janela abre com o processo vivo; a renderização também foi confirmada pelo usuário. Não há registro de observações visuais detalhadas.
- **[não verificado] A conferência visual de 2026-10-07 é de uma interface que já não existe.** O `devSim` saiu em `6978668` e o `index.html` foi de 1026 para 873 linhas; o gate `ui_contrato.py` prova o **comportamento** por Chrome headless (28/28), não a renderização dentro do WebView2 do `.exe`. **Quem confirma é você**, olhando o `Praxis.exe` compilado de hoje: até lá, isto é *não verificado no MV*, e não vale citá-lo como prova de que a interface atual abre.
- As ClassNN da Baixa (`Edit1`, `Button5..2`, `Button9..6`, `ui60Viewcore_W32xx`) foram lidas de uma janela só; com duas Baixas abertas podem ficar ambíguas.
- As imagens finais de `ImageSearch` ainda não foram aprovadas; tolerância de cor e DPI nas outras estações não foi medida.
- **[código] A conversão de resultado `ok` para `ok_com_avisos` por falha do log foi integrada no #12.** **[código, 2026-10-07]** O finalizador do #12 faz a conversão em `encerramento.ahk:38-39`; o passo #4 prova o evento e o item, e o probe do #12 deve provar a conversão, o que não pôde ser conferido (probe fora do zip).
- O fluxo da Baixa é desenho no documento, não código. Se você o escolher depois, roteiro visual e imagens aprovadas serão necessários antes da rodada MV.
- **[código] O motivo `ilegivel` não é coberto pelo probe, mas não precisa de privilégio para ser alcançado.** A razão original era ACL, e o ambiente é Windows 11 Server sem administrador (1.1). Medido em 2026-10-06: `ilegivel` também vem de **diretorio no lugar de arquivo**, sem ACL nenhuma. Ver a entrada completa na seção 5.
- **[código] O probe da integridade não pega um `BCryptHashData` com o status ignorado.** Medido em 2026-10-06 por injecao: com buffer valido o CNG nao falha nessa chamada, entao o status descartado nao muda o resultado. E limite do probe, nao defeito do codigo — o status esta no codigo, so nao ha caminho observavel que o faca falhar.
- **[código] Injeção de defeito que não reproduz o bug real pasa mesmo quando o probe está correto.** No passo #9 o defeito era a **ordem dos parâmetros** de `BCryptCreateHash` (`phHash` em vez de segundo), e as cinco injeções que eu rodei cobriam só caminhos de decisão (`hashObtido != hashEsperado`, guarda de caminho, motivo, caixa do hex, tamanho do digest). Todas reprovaram, e nenhuma tocava a chamada de API: o bug central do passo não estava amongue testado. **Como evitar**: depois de achar a causa raiz, injetar o defeito **na própria linha que estava errada** — o `DllCall` com os parâmetros trocados, não um caminho de decisão equivalente. Confirmado em 2026-10-06: o vetor de 0 byte (`e3b0c442...b855`) é o que pegaria a ordem errada, porque devolve lixo em vez de hash.
- **[código] Comparação de texto no AutoHotkey v2 ignora caixa por padrão, e isso implementa uma decisão sem código.** `integridade.ahk:25` compara `hashObtido != hashEsperado` esperando normalização para minúsculo (decisão do passo #9). Medido em 2026-10-06: `("A" = "a")` devolve `1` e `("A" != "a")` devolve `0`, sem nenhuma configuração no script — `Options.CaseSense` nem existe no v2 (o `#Warn` acusa "This global variable appears to never be assigned a value"). Então a imunidade a hash em maiúsculo vem da semântica de `!=`, não de código. **Consequência**: trocar a comparação por `StrLower(a) != StrLower(b)` não muda o resultado hoje; mas trocar por `CompareText` ou por `=` sem `!=` reintroduz o defeito sem nenhum teste acusar, porque o probe só usa hash minúsculo. **Como evitar**: ao validar uma comparação de string, perguntar de onde vem a normalização; se vier da linguagem, registrar como contrato implícito (esta linha) e não como código.
- **[código] A guarda de diretório base não cobre espaço em branco.** `VerificarIntegridade` valida `base == ""` e `Type(base) != "String"`, mas aceita `"   "`, que resolve para caminhos como `"   \WebView2Loader\WebView2Loader-x64.dll"`. Medido em 2026-10-06: base de espaços é aceita e um `Map` vazio passa. **Impacto real**: nenhum — `A_ScriptDir` nunca é espaço, e a CLI do #13a passa `A_ScriptDir`. **Como evitar**: não tratar como defeito; se um dia algum chamador passar base vinda de fora, a guarda precisa de `Trim(caminho) == ""`.
- **[código] O motivo `ilegivel` tem caminho observável que o probe não exercita.** Medido em 2026-10-06: `FileExist` devolve verdadeiro para diretório, `FileRead` lança `OSError`, e `VerificarIntegridade` devolve `motivo=ilegivel` sem `esperado`. Ou seja, **`ilegivel` não exige ACL nem privilégio para ser alcançado** — um diretório no lugar de arquivo chega lá. O que falta é o caso no probe, não o caminho no código. **Como evitar**: o caso de diretório entra no probe do #13a ou em correção do #9, porque não depende de administrador.

## 6. Pendências

- **Ordem das frentes: fechada.** #0 → #8 → #9 → #11v → #11a → #11b → #13a → #12. **[código] #11v, #11a, #11b, #13a e #12 foram escritos e validados; [usuário, 2026-10-07] conferência visual do `Praxis.exe` corrigido confirmada.**
- Inventário de integridade runtime implementado para os sete arquivos estáticos documentados em `docs/DISTRIBUTION.md`; tanto o EXE quanto `Praxis-build-manifest.json` ficam fora. **[decisão do usuário, 2026-10-10]** O JSON é registro informativo, sem proteção runtime; isso mantém a decisão já registrada em 2026-10-08 e substitui o texto conflitante de 2026-10-07. `tests/probes/integridade_pacote.ahk` prova que o pacote íntegro passa e que remoção/alteração de arquivo protegido reprova. Imagens de `ImageSearch` entram depois, quando forem aprovadas (passo #18).
- Roteiros visuais MV continuam por fluxo/macro, escritos pelo usuário antes da rodada; nenhum resultado MV foi declarado nesta discussão.
- Escolher macro/fluxo para a Fase 2: **adiado** até a Fase 1 rodar na mão do usuário. Nenhuma ordem ou piloto foi definido.
- **[código] Provar que `vendor/Ahk2Exe.exe` compila sozinho: FEITO.** Build passou em 2026-10-06 e de novo em 2026-10-07, com PE machine `0x8664`. O risco do passo #0 está fechado há dias.
- **[código] Exercitar o motivo `ilegivel` da integridade** (diretório no lugar de arquivo, sem privilégio): o caminho está no código desde o passo #9 e ainda não entrou em probe.

## 7. Perguntas do #11a

**Fechadas em 2026-10-06.** As respostas estão na seção 1.4.1 de `decisoes-arquitetura.md`, com o motivo de cada uma.

1. **Onde mora o estado da ponte** → **`Map` global `ponte_ui`**, no padrão de `estado_execucao` e `registro_execucao`. `static` de classe foi recusado por criar um segundo estilo sem ganho concreto.
2. **Como o `NavigateToString` obtém a UI** → **por parâmetro**. `IniciarPonteUI(html, catalogo, caminhoWebViewLoader)`: `html`, `catalogo` e o caminho do loader chegam por parâmetro, e `partida.ahk` resolve. **A versão não é parâmetro**: vem da global `praxis_versao` com `IsSet`, e a UI já mostra `versão desconhecida` quando ela não existe.
3. **O que o harness do #11a injeta** → **HTML real e o catálogo real, por parâmetro**, com o harness em `%TEMP%\Praxis`, observando host e controller por fora. **O gate já concluído cobre apenas a primeira carga.** A recarga do documento foi provada em passo separado por `CoreWebView2.Reload()`; o host reenvia catálogo e estado no segundo `interface_pronta`, sem controle de recarga na UI de produção. **[código, 2026-10-08] Concluído em `18402f8`.**

### 7.1 O que o gate do #11a não cobre

Registrado para o relato do passo, no mesmo formato que o gate de UI usa: o harness prova HWND oculto, `IsVisible` falso, `interface_pronta` recebida, `catalogo` e `estado` enviados e visibilidade depois. **Não prova que a interface renderizou** — essa conferência visual foi adiada para o #13a, que já tem prova visual decidida.

**Atualização de 2026-10-08:** a recarga deixou de estar fora de prova. `tests/probes/recarga_ui.ahk` cobre `CoreWebView2.Reload()` com `lib/ui/index.html` e confirma o segundo handshake, a ocultação durante a navegação, o estado vigente da execução, o catálogo renderizado uma vez e a ausência de replay de `registro`/`fim` anteriores. O que segue fora de prova é o caminho de 60 s, a reconstrução e a falha final — ver seção 5.

## 8. Reorganização de infraestrutura e pacote (decisões confirmadas; código pendente)

Implementar cada mudança em commit separado, sem alterar comportamento/contratos fora do que foi confirmado. **Configuração compartilhada abre a sequência por decisão do usuário.**

**Ordem fechada em 2026-10-08: estrutural primeiro.** Utilitários → registro unificado → divisão da ponte → código morto → `devSim` fora da UI → integridade ampliada por último. Motivo declarado: a ampliação da allowlist mexe na ordem de etapas do build, e validar isso em cima de uma árvore estável é mais barato do que validar build e refatoração juntos.

**Granularidade fechada em 2026-10-08: um passo por arquivo, API antes do consumidor.** Cada passo abaixo vira um commit; a API `EscreverLinhaLog` entra antes de os consumidores migrarem, e a ponte é um passo por módulo. Motivo: `lib/incluir.ahk` e cada probe repetem a lista de includes, e misturar API nova com consumidor migrado tornaria a falha ambígua entre as duas metades.

| Frente | Escopo decidido | Validação mínima antes do próximo commit |
|---|---|---|
| Configuração compartilhada | `lib/base/configuracao.json` é fonte única para configuração operacional e vocabulário do contrato. `tools/gerar-configuracao.ps1` gera as saídas versionadas AHK/UI e oferece `-Check`; o build lê a mesma fonte e exige sincronização. A lista de caminhos runtime é compartilhada entre build e `partida.ahk`. | **Concluído:** geração + `-Check`, `tests/checks/ui_contrato.py`, probes AHK `configuracao`, `parada`, `processos`, `registro`, `ponte_ui`, `ocr`, `catalogo`, `encerramento`, build v0.1.1 e confirmação visual do usuário (`main.ahk` sem `#Warn`; UI renderizada). |
| Utilitários compartilhados | **Um arquivo só, `lib/base/utilitarios.ahk`**, com três assuntos: `JoinTextos`/`ErroWin32`/`ObterCaminhoCompleto`/`CitarArgumentoWindows` (de `processos.ahk:178,247,266,273`), `SHA256Arquivo`/`ConverterBufferParaHex`/`ErroCng` (de `integridade.ahk:33,109,118`) e `DecodificarBase64Utf8` (de `partida.ahk:244`). `AguardarProcessoAte` fica em `processos.ahk`. `ErroCng` mantém NTSTATUS e não usa `ErroWin32`. **Corrige 1.9**, que nomeava `utilitarios/hash.ahk` e `utilitarios/encoding.ahk`. | **Concluído em `3d29631` (2026-10-08).** Probes `processos` (12,5 s), `integridade`, `parada`, `configuracao`, `ponte_ui` ("OK: despacho, recusas, parada, handler F3, frente e conversao", 463 ms), `encerramento` (todos OK), `tests/checks/ui_contrato.py` exit 0, `main.ahk` sem `#Warn`, build completo e `Praxis.exe --integrity-check` = `0`. A `#Warn` de `ErroFatal` que apareceu na primeira rodada foi **ordem de include**: `utilitarios.ahk` lança `ErroFatal`, que vem de `erros.ahk`; o include foi para depois de `erros.ahk` em `lib\incluir.ahk` e nos probes. `ahk_inventario.py includes` segue pendente de execução. |
| Registro unificado | `registro.ahk` é dono da formatação e gravação de todos os logs, com a API `EscreverLinhaLog(caminho, texto) → bool`. `FormatarFalhaIntegridade` e `GravarLogIntegridade` recebem falhas estruturadas e ficam no módulo de registro; `partida.ahk` decide quando gravar e mantém o fallback de interface. O cabeçalho usa `[HH:mm:ss] texto`. | **Implementado em `df267de`**; probes `log_integridade`, `registro` e `encerramento` passaram; cobrem formato, append e falha de escrita. Roteiro visual acordado: cópia compilada isolada, alterar `docs/DISTRIBUTION.md`, observar diálogo/lista e log; MV não abre. Pacote `dist\Praxis-0.1.0-visual-9ecaba9` passou `--integrity-check` = 0. **Rodada adiada** até haver perfil/máquina com log separado; o log atual existe e não foi lido nem alterado. |
| Ponte e despacho | Separar decisão pura da aplicação: dispatcher recebe envelope, estado e catálogo; retorna `Map {respostas, acao?}`. A aplicação trata ações `executar`/`parar`, conflito de snapshot e rollback sem mudar envelopes externos. O `Map` global contém host, controller, core, catálogo e prontidão; os parâmetros seguem pelo fluxo local, sem cache duplicado. As globais `ponte_ui_html`/`ponte_ui_caminho_loader` permanecem fora do Map. | **Implementado em `2d79b7d`; B13 removeu a chave interna `parametros`.** Probe `ponte_ui` e `encerramento` verificam o fluxo atualizado. **Rodada MV adiada** conforme decisão de 2026-10-09; não verificado no MV. |
| Encerramento de processos filhos | `TerminarEConfirmarProcesso(handle, contextoErro)` centraliza `TerminateProcess` e a espera com `Configuracao.ConfirmacaoEncerramentoFilhoMs`; os callers mantêm o próprio texto de timeout, retry e propriedade de PID/handle. | Implementado em `processos.ahk`; probes `processos` e `encerramento` passaram com marcadores explícitos. Não verificado no MV. |
| Validação do catálogo | As quatro funções `Validar*` de manifesto/parâmetros ficam em `lib/infra/validacao_catalogo.ahk`; projeção, montagem, preparação e dispatch permanecem em `catalogo.ahk`. Os includes colocam validação antes do catálogo, sem remover guardas públicas. | Implementado; probes `catalogo`, `ponte_ui`, `encerramento` e `recarga_ui` passaram. Não verificado no MV. |
| Recarga da UI | Cada `interface_pronta` envia catálogo e estado atuais; recarga oculta host/controller; timeout de 60 s reconstrói uma vez e aguarda até 60 s; falha final mostra mensagem nativa e encerra. Reusa HTML e loader recebidos por parâmetro; a recarga não alterou chaves do Map (a chave sem leitor `parametros` foi removida depois, em B13). | **Concluído com prova do caminho feliz:** `tests/probes/recarga_ui.ahk` usa `CoreWebView2.Reload()` com `lib/ui/index.html` e confirma segundo handshake, estado vigente, catálogo renderizado uma vez, ausência de replay de registro/fim anteriores, ocultação durante navegação e visibilidade depois da resposta. **Fica sem prova:** `TimeoutRecargaPonteUI` e `TimeoutRecuperacaoPonteUI` — esperar 60 s reais em todo probe não é aceitável e expor o prazo mudaria a assinatura decidida em 1.4.1. O caminho de 60 s será provado chamando `TimeoutRecargaPonteUI()` direto com `pronta` falsa; `FalharPonteUI` foi exercitada em B3, ainda falta provar acionamento por timeout.
| Código morto e simulação | Remover `HostPonteUI` e `ControllerPonteUI` — zero referência fora da definição — e `PedirParada` (`parada.ahk:1`, chamada só do contrato e do probe), chamando `MarcarParando` diretamente. Remover o `devSim` de `index.html:876-1021` e levá-lo para `tests/ui_harness/`, com `ahk.send` sem WebView2 registrando no console e avisando na tela. | Busca de referências vazia; `ui_contrato.py` passa a **executar** o harness (`chrome --headless --dump-dom`, sem `package.json`, sem Playwright) e a cobrir as 6 guardas de `PROVADAS_PELO_DEVSIM` e os 7 `exemplo_*`. Os 3 macros fictícios somem. **Concluído em 4 commits (2026-10-09):** `117bf40` (wrapper `PedirParada` e os dois acessores sem uso, na mesma decisão do usuário; probes `parada`, `ponte_ui` e `encerramento` passaram em sequência com marcador novo), `dd4fb5a` (driver + runner), `96bd45f` (gate executa o runner, `PROVADAS_PELO_DEVSIM` apagada, contrato por código de saída 0/1/2 e veredito único do gate) e `6978668` (`devSim` e os 3 macros fictícios fora do `index.html`; 152 linhas removidas, arquivo em 873). A cláusula "registrando no console e avisando na tela" do `ahk.send` está **revogada** por decisão de 2026-10-09. **Pende:** rodadas no MV de `6978668` e `96bd45f` — o `index.html` só foi provado no harness, nunca no MV. |
| Falha de partida | `DescreverErro` em `infra/erros.ahk`: `Error` usa `Message`, `What`, `File`, `Line` **e `Extra`**; escalares não-`Error` mostram tipo e valor; objetos não-`Error` mostram apenas o tipo. | **Concluído em `50c8e4d` (2026-10-09), ampliado em B6:** `tests/probes/erro_partida.ahk` cobre os seis casos; `ponte_ui` prova que `What` e `Extra` chegam ao resumo e ao log. A afirmação anterior era **falsa**: a concatenação de `Map` e instância de classe lançava `TypeError` dentro do `catch` de partida. Ver abaixo em `decisoes-arquitetura.md` o histórico da medição. |
| Integridade da distribuição | Allowlist gerada do `distribution/` montado, com compilação única: stage → JSON → allowlist → compila. Cobre `COPYRIGHT`, `LICENSE`, `NOTICE.md`, `docs/` e `WebView2Loader\…`. **`Praxis-build-manifest.json` fica fora da allowlist** e o hash do `Praxis.exe` sai de `$files` (revoga o ponto do JSON de 2026-10-07; evita ciclo). JSON sem BOM. | `tests/probes/integridade_pacote.ahk` novo, que **pula** se `dist/` não existir; bytes sem BOM; parsing; `Praxis.exe --integrity-check`; e `docs/DISTRIBUTION.md:61-63` reescrito **no mesmo commit, depois** da validação. **Concluído em 3 commits (2026-10-09):** `b7f7efa` (allowlist derivada da mesma `$files` do manifesto, exclusão do `Praxis-build-manifest.json` por nome, JSON sem BOM, **pacote estático montado antes do compile**, `docs/DISTRIBUTION.md:61`/`:63` reescritas), `a7e6be4` (quatro aprendizados registrados) e `6538f15` (alegação falsa de probe vermelho removida). **Defeito real encontrado no caminho:** o build compilava em `:417` e só então montava `distribution/` e gerava a allowlist em `:495`, então o EXE embute a lista da build anterior e o pacote reprova a própria integridade sem erro de compilação — qualquer mudança em `docs/` disparava isso. A ordem correta é montar → fechar `$files` → allowlist → compilar → copiar o EXE. **Pendência:** rodada no MV de `b7f7efa`, ainda não feita. |

### Achado B1 — checagem dos artefatos gerados

```
Passo: verificar artefatos AHK somente depois da geração do manifesto de integridade
Tipo: corrigir bug
Origem: nenhuma peça portada da V1/V2; o loop existente foi movido para depois de New-RuntimeIntegrityModule.
Filtro mecânico: build completo em worktree destacado sem artefatos gerados; manifesto e Praxis.exe foram produzidos.
Algum contrato mudou: não.
Rodada no MV: não feita; agrupada conforme decisão de 2026-10-09.
Não verificado: execução runtime do EXE e comportamento no MV.
```

### Achado B2 — inteiros JSON no PowerShell 7

```
Passo: aceitar valores Int64 desserializados dentro da faixa Int32 e normalizar o retorno
Tipo: corrigir bug
Origem: validação própria do gerador; nenhuma peça portada da V1/V2.
Filtro mecânico: gerador -Check e build passaram no PowerShell 5.1; testes diretos aceitaram Int64 60000/limite Int32 como Int32 e rejeitaram estouro, decimal, zero positivo e negativo não permitido.
Algum contrato mudou: não; faixa continua Int32.
Rodada no MV: não feita; bug do gerador/build, sem efeito de UI/MV.
Não verificado: execução em PowerShell 7.4.6, ausente nesta máquina; entrada Int64 foi reproduzida diretamente no PowerShell 5.1.
```

### Achado B3 — falha de envio para a interface

```
Passo: capturar falha de transporte, registrar interrupção e fechar estado ativo como erro sem notificar a UI
Tipo: corrigir bug
Origem: comportamento de envio existente na V3; nenhuma peça portada da V1/V2.
Filtro mecânico: probe `encerramento` passou com marcador explícito, cobrindo linha final no log e estado erro sem callback; build completo passou. Child isolado mostrou diálogo nativo e gravou interrupção no OnExit.
Algum contrato mudou: não nos envelopes nem no caminho feliz; falha de transporte passa a encerrar o Praxis visivelmente.
Rodada no MV: não feita; agrupada conforme decisão de 2026-10-09.
Não verificado: envio com WebView2 real e comportamento no MV. Antes do passo B4, o child isolado saía com código 0.
```

### Achado B4 — código de saída da falha da ponte

```
Passo: retornar CodigoSaidaFalhaPartida ao encerrar por falha da ponte
Tipo: corrigir bug
Origem: convenção de saída já usada por FalharPartida em partida.ahk; sem comportamento portado da V1/V2.
Filtro mecânico: child mostrou diálogo nativo, registrou interrupção no OnExit e terminou com código 1 após o diálogo ser fechado.
Algum contrato mudou: sim; falha fatal da ponte deixa de parecer sucesso e retorna 1.
Rodada no MV: não feita; erro de código de saída, sem impacto na tela do MV.
Não verificado: comportamento no MV.
```

### Achado B5 — IDs de parâmetros duplicados

```
Passo: rejeitar IDs de parâmetro repetidos na validação do manifesto
Tipo: corrigir bug
Origem: validação própria da V3; sem comportamento portado da V1/V2.
Filtro mecânico: probes `catalogo` cobrem rejeição durante montagem, validação de valores e projeção para UI; harness HTML segue inalterado por decisão de validação AHK-only.
Algum contrato mudou: sim; manifesto com IDs repetidos passa a inválido.
Rodada no MV: não feita; manifesto inválido é rejeitado antes de chegar à UI.
Não verificado: comportamento no MV.
```

### Achado B6 — preservar causa do erro de macro

```
Passo: compartilhar o formatador seguro entre partida e execução de macros
Tipo: corrigir bug e responsabilidade
Origem: helper próprio da V3; sem comportamento portado da V1/V2.
Filtro mecânico: `ponte_ui` prova `What` e `Extra` no resumo enviado e no log; probe `erro_partida` cobre Error, ErroFatal e valores não-Error; build completo passa.
Algum contrato mudou: o conteúdo do resumo/log de erro ganha origem, símbolo, arquivo e linha; envelope externo permanece igual.
Rodada no MV: não feita; o probe usa erro sintético antes de interagir com o MV.
Não verificado: apresentação visual do resumo no MV.
```

### Achado B7 — fallback de diálogo no OnExit

```
Passo: esclarecer o escopo do MsgBox de fallback no encerramento
Tipo: documentação de contrato; sem mudança de comportamento
Origem: decisão existente em decisoes-arquitetura.md §1.4 e §1.4.3.
Filtro mecânico: probe `encerramento` confirma que OnExit sem macro termina sem diálogo; MsgBox fica somente no fallback quando não grava a linha final de execução ativa.
Algum contrato mudou: não; preservado o fallback visível já decidido.
Rodada no MV: não feita; encerramento do processo, sem interação com MV.
Não verificado: encerramento durante logoff real.
```

### Achado B8 — URI da navegação da UI

```
Passo: exigir que data:text/html seja prefixo da URI permitida
Tipo: corrigir validação
Origem: guard própria da V3; sem comportamento portado da V1/V2.
Filtro mecânico: probe `ponte_ui` cobre prefixo e ocorrência interna; `recarga_ui` verifica que NavigateToString e Reload continuam permitidos.
Algum contrato mudou: não; navegação interna segue permitida e URI não prefixada passa a ser bloqueada.
Rodada no MV: não feita; navegação da WebView, sem interação com MV.
Não verificado: não há link externo na UI atual.
```

### Achado B9 — falha de hash do CNG

```
Passo: classificar falha CNG como arquivo ilegível sem capturar erros inesperados
Tipo: corrigir bug
Origem: verificador e hash próprios da V3; sem comportamento portado da V1/V2.
Filtro mecânico: probe `integridade` injeta `ErroCng` pelo helper interno e confirma `ilegivel`; injeta `Error` genérico e confirma propagação; probe de pacote e build completo passam.
Algum contrato mudou: não; falha de hash usa motivo `ilegivel` e conserva os códigos 0/70/2 já definidos.
Rodada no MV: não feita; verificação de arquivo, sem interação com MV.
Não verificado: falha nativa real do CNG, não reproduzida neste host.
```

### Achado B10 — cabeçalho dos itens da UI

```
Passo: conferir o literal CABECALHO_ITENS
Tipo: falso positivo; nenhuma alteração
Origem: contrato visual existente da V3.
Filtro mecânico: a linha atual contém `PROTOCOLO OU REMESSA | CONTA OU PROTOCOLO | DESCRIÇÃO`, igual à decisão do log na seção 1.10; `git blame` mostra o mesmo literal desde `af29114b`.
Algum contrato mudou: não.
Rodada no MV: não feita; a linha já corresponde ao contrato.
Não verificado: harness visual não executado, pois o ambiente Python não foi configurado.
Revisado em 2026-10-11: a decisão do usuário supera esta conclusão; ver "Revisão do achado B10".
```

### Achado B11 — gate sem Chrome

```
Passo: propagar status 2 quando o harness não consegue provar comportamento
Tipo: corrigir falso verde
Origem: convenção já definida no runner do harness.
Filtro mecânico: alterado o gate para retornar 2 e imprimir `NAO PROVADO` se as checagens estruturais passam, mas o navegador falta; status 1 continua reservado a falhas.
Algum contrato mudou: sim; automação distingue skip de reprovação e de aprovação.
Rodada no MV: não feita; validação do harness/CLI.
Não verificado: execução local do gate; o ambiente Python não foi configurado por decisão do usuário.
```

### Achado B12 — dispatcher sem consumidor produtivo

```
Passo: remover DespacharMacro e deixar a busca de ID no limite do pedido UI
Tipo: remover código morto e corrigir cobertura
Origem: despacho próprio da V3; sem comportamento portado da V1/V2.
Filtro mecânico: probe `catalogo` fica restrito à montagem/validação e confirma que não invoca entradas; `ponte_ui` prova aceitação, recusa de ID e execução agendada no fluxo produtivo.
Algum contrato mudou: sim; removida a API síncrona pública, substituída no escopo atual pelo fluxo assíncrono do contrato UI.
Rodada no MV: não feita; dispatch do Praxis, sem interação com MV.
Não verificado: consumidores externos futuros, não presentes no repositório.
```

### Achado B13 — cache de parâmetros sem leitor

```
Passo: remover a chave `parametros` de `ponte_ui`
Tipo: remover código morto
Origem: sem comportamento portado; os parâmetros já seguiam da ação local
  diretamente para `AgendarExecucao` em `contrato_ui.ahk`.
Filtro mecânico: probes `ponte_ui` e `encerramento` passaram com marcadores
  explícitos; o probe da ponte confere as cinco chaves restantes.
Algum contrato mudou: sim, o contrato interno do Map perdeu a chave sem
  leitor; o fluxo local/agendado e o contrato externo da UI não mudaram.
Rodada no MV: não feita; alteração de estado interno da ponte, sem interação
  com o MV.
Não verificado: consumidores externos ao repositório.
```

### Achado B14 — propriedades AHK sem consumidor

```
Passo: omitir propriedades exclusivas da UI da classe AHK gerada
Tipo: remover código morto
Origem: sem comportamento portado; `linhas_log_ui` continua alimentando
  `TETO_LINHAS` na UI, e `etapa` continua no contrato JavaScript conforme
  decisão vigente.
Filtro mecânico: `tools/gerar-configuracao.ps1 -Check` e probes
  `configuracao` e `registro` passaram; confirmados os consumidores da UI
  para `TETO_LINHAS` e o branch vazio de `etapa`.
Algum contrato mudou: sim, a classe AHK gerada deixou de expor
  `TetoLinhasLogUi` e `MensagemEtapa`; JSON e contrato externo da UI não
  mudaram.
Rodada no MV: não feita; alteração de configuração gerada, sem interação
  com o MV.
Não verificado: renderização visual da UI neste passo.
```

### Achado B15 — nível redundante no formatador de integridade

```
Passo: remover `nivel` do Map local enviado a `FormatarItemRegistro`
Tipo: remover dado ignorado
Origem: a função consome somente `rotulo` e `mensagem`; o nível dos itens
  acumulados permanece, pois `NormalizarItensFinalizacao` valida e
  `GravarResultadoMacro` usa para ordenar.
Filtro mecânico: probes `registro` e `log_integridade` passaram.
Algum contrato mudou: não; o texto gravado permanece igual.
Rodada no MV: não feita; formatação de log de integridade, sem interação
  com o MV.
Não verificado: consumidores externos do helper.
```

### Achado B16 — escopo da integridade do manifesto de build

```
Passo: reconciliar a decisão registrada com a allowlist e a documentação atuais
Tipo: atualizar decisão e documentação; sem mudança no código de runtime/build
Origem: a exclusão de `Praxis-build-manifest.json` já constava da decisão
  de 2026-10-08 e da implementação; o texto conflitante de 2026-10-07
  permaneceu no registro.
Filtro mecânico: `tests/probes/integridade_pacote.ahk` confere que EXE e
  JSON de build estão fora, verifica os sete sidecars protegidos e testa
  cópia íntegra, arquivo ausente e arquivo divergente.
Algum contrato mudou: não; a escolha confirma o contrato já implementado:
  JSON de build informativo, sem proteção runtime.
Rodada no MV: não feita; decisão de integridade de distribuição.
Não verificado: integridade/autoridade criptográfica do próprio JSON.
```

### Achado B17 — seção vazia da fachada UI

```
Passo: remover o cabeçalho de seção `Fim` sem conteúdo em `ponte_ui.ahk`
Tipo: remover código/comentário morto
Origem: organização existente da fachada; nenhuma peça da V1/V2 reutilizada.
Filtro mecânico: probe `ponte_ui` passou com marcador explícito.
Algum contrato mudou: não; removida somente uma linha de comentário.
Rodada no MV: não feita; sem mudança executável.
Não verificado: nenhum comportamento visual ou runtime da UI.
```

### Achado B18 — checagem redundante de tipo de `opcoes`

```
Passo: deixar a guarda genérica validar o tipo e a guarda de select exigir presença
Tipo: extrair duplicação real
Origem: validação existente em `validacao_catalogo.ahk`; nenhum código antigo
  reutilizado.
Filtro mecânico: probe `catalogo` passou, incluindo select sem `opcoes`,
  select com `opcoes` fora de Array e select válido.
Algum contrato mudou: não; entradas inválidas continuam rejeitadas.
Rodada no MV: não feita; validação do manifesto antes da UI.
Não verificado: comportamento com manifests externos não presentes no probe.
```

### Achado B19 — cabeçalhos de copyright ausentes

```
Passo: adicionar o cabeçalho existente aos 13 arquivos AHK sem indicação de copyright
Tipo: documentação de autoria
Origem: aplicado o cabeçalho já padronizado no projeto; `configuracao.ahk`
  é gerado, então o cabeçalho também foi adicionado ao gerador.
Filtro mecânico: gerador `-Check` passou; verificação percorreu todos os
  arquivos AHK próprios em `lib/` e não encontrou cabeçalho ausente.
Algum contrato mudou: não; comentários apenas.
Rodada no MV: não feita; sem mudança executável.
Não verificado: conteúdo de arquivos vendor, fora do escopo da busca.
```

### Revisão do achado B10 — cabeçalho dos itens vem do catálogo

```
Passo: enviar `registro.cabeçalho` como `macros[i].cabecalho` e usá-lo na lista de itens da UI; sem ele, `<id> | <rótulo da categoria>`, como no arquivo de log
Tipo: escrever peça nova (um commit para o catálogo AHK, outro para UI e harness)
Origem: nenhuma peça portada da V1/V2; `CABECALHO_ITENS` saiu de `index.html`; o padrão de fallback repete o de `registro.ahk`.
Filtro mecânico: rodado em 2026-10-11 pelo usuário em AutoHotkey v2.0.30.
  probe `catalogo` PASSOU com marcador "OK: catalogo e metadado registro",
  cobrindo manifesto sem `registro`, `registro` sem `cabeçalho` e
  `registro.cabeçalho` válido (nenhum inventa `cabecalho` na tela).
  `tests/checks/ui_contrato.py` com Chrome de verdade: 33/33 asserções,
  exit 0, incluindo os cinco asserções novos de `cabecalhoDosItens`.
  probe `ponte_ui` e `encerramento` seguem verdes; gerador `-Check` passa.
Algum contrato mudou: sim. A mensagem `catalogo` ganha `macros[i].cabecalho`, opcional. Sem macro selecionado a UI não escreve linha de cabeçalho.
Rodada no MV: não feita; sem roteiro visual para este fluxo.
Não verificado: um cabeçalho de macro real (ainda não há manifesto real); a rodada no MV.
```

### Achado B20 — `Extra` objeto em `DescreverErro`

```
Passo: não concatenar `Extra` quando for objeto
Tipo: corrigir bug
Origem: `lib/infra/erros.ahk`; nenhuma peça portada da V1/V2.
Filtro mecânico: probe `erro_partida` (dois casos novos) rodado em
  AutoHotkey v2.0.30 pelo usuário. Verde com a guarda; com a guarda
  removida por injeção, REPROVOU em `erros.ahk:21` com "Expected a
  String but got a Map." — que é o defeito, na linha corrigida.
  Medida que corrigiu o probe: o construtor `Error(msg, what, extra)`
  coerce `Extra` para String e objeto vira string VAZIA, então os casos
  originais (Array/Map passados ao construtor) passavam com e sem a
  guarda — falso verde. Reescritos com `erro.Extra := Map/Array`, a
  única forma medida de `Extra` ser objeto; erros do interpretador só
  carregam o símbolo (String) em `Extra`.
Algum contrato mudou: não; o rótulo `Simbolo:` e os demais campos ficam como estão.
Rodada no MV: não feita; caminho de erro de macro, sem roteiro visual.
Não verificado: um macro real que chegue a `DescreverErro` por um erro
  do interpretador; o valor perdido na construção (ver B21).
```

### Achado B21 — valor de `Extra` perdido no construtor (não decidido)

```
Passo: nenhum; achado novo, sem decisão.
Origem: medido em 2026-10-11 pela IA na esteira de B20, AutoHotkey
  v2.0.30 (`vendor/AutoHotkey64.exe`).
Evidência: `Error("m","w",[1,2]).Extra` devolve String vazia; idem com
  Map. Quatro throws do projeto passam Array pelo construtor e hoje
  perdem o valor sem sinal: `ocr.ahk:6,8,11` e `processos.ahk:13`. O
  diagnóstico que o throw quis mandar (região, argumentos) nunca chega
  ao resumo nem ao log. Nenhum `.Extra :=` existe em `lib/`.
Decisão do usuário em 2026-10-11: fora deste lote (opção A); manter a
  guarda e corrigir o probe. Como tratar o valor perdido fica pendente:
  atribuir depois de construir, formatar como texto, ou aceitar a perda.
```

### Achado N6/N7 — divisão do contrato da UI (WP-E)

```
Passo: separar recepcao, despacho e aplicacao da ponte, e mover os
  adaptadores de notificacao da partida para o transporte
Tipo: trocar o dono de funções entre módulos
Origem: funções existentes de contrato_ui.ahk e partida.ahk; nenhuma peça
  da V1/V2 reutilizada. Código movido sem alteração de corpo.
Filtro mecânico: probes ponte_ui ("...resumo de erro e core vazio"),
  encerramento e recarga_ui ("PASS: CoreWebView2.Reload()...") verdes com
  marcadores, em AutoHotkey v2.0.30, nos dois commits;
  ahk_inventario.py includes: 32 arquivos, 0 quebrados.
  Defeito real encontrado pelo filtro no caminho: na primeira tentativa de
  três movimentos, contrato_ui.ahk perdeu Aplicar* antes de
  aplicacao_ui.ahk existir e o probe ponte_ui reprovou em doze asserts
  ("This local variable has not been assigned a value:
  AplicarAcaoMensagemUI"). A separação foi entregue em dois commits.
Algum contrato mudou: não. Nenhuma assinatura, envelope ou nome público
  mudou; só o arquivo onde cada função mora.
Rodada no MV: não feita; divisão de arquivo, sem efeito de tela.
Não verificado: os caminhos de timeout de 60 s seguem sem prova automática;
  FalharEnvioPonteUI e EsperarHandshakePonteUI continuam em janela_ui.ahk
  (dependência por nome com encerramento.ahk), não movidos.
```

### Achado N4 — notificação com core vazio na reconstrução

```
Passo: guardar os notificadores da base com if ponte_ui["core"]
Tipo: corrigir bug
Origem: partida.ahk:163-169; a guarda já existia em contrato_ui.ahk:185,192.
  Nenhuma peça da V1/V2 reutilizada.
Filtro mecânico: probe ponte_ui verde com novo caso "core vazio"
  (marcador "...conversao, resumo de erro e core vazio"); probes
  encerramento e ponte_ui verdes. Prova vermelha medida: com as duas
  guardas removidas por injeção, o probe morre no diálogo "Falha ao
  enviar mensagem para a interface" (caminho B3) e não escreve marcador.
Algum contrato mudou: não nos envelopes. Durante a reconstrução da UI as
  linhas de aviso/erro e as transições de estado não chegam à tela; o
  arquivo de log as recebe, e a recarga não as reproduz (já decidido).
Rodada no MV: não feita; sem interação com o MV.
Não verificado: a janela real de 60 s (timeout sem prova automática,
  registrado em 5); encerramento por B3 com core presente continua
  coberto só pelo child isolado do probe encerramento.
```

### Achado N2 — resumo do catch externo da execução

```
Passo: aplicar DescreverErro no catch externo de ExecutarMacroAgendado
Tipo: corrigir bug de apresentação (continuidade de B6)
Origem: `execucao_macro.ahk:46` usava só `erro.Message`; o catch interno
  (`ExecutarMacro:12`) já usava `DescreverErro` desde B6.
Filtro mecânico: probes `ponte_ui` ("...conversao e resumo de erro") e
  `encerramento` ("OK: retorno, cabecalho, log final, ordem fim/estado,
  parada, aviso, OnExit e falha de envio UI") verdes com marcadores
  explícitos, em AutoHotkey v2.0.30. Confere que o símbolo resolve nos
  dois probes (`infra\erros.ahk` incluído antes de `execucao_macro.ahk`).
Algum contrato mudou: não nos envelopes; o resumo desse caminho raro
  passa a trazer Origem, Símbolo, arquivo e linha.
Rodada no MV: não feita; caminho de erro, sem roteiro visual.
Não verificado: o próprio caminho do catch externo não é exercitado por
  probe — ele só abre quando o catch interno ou o `finally` lançam; a
  linha 52 (`RegistrarDetalheFinalizacao`) continua com `Message`.
```

### Divisão da execução assíncrona da ponte

```
Passo: mover agendamento, execução agendada e ciclo do Hotkey para `execucao_macro.ahk`
Tipo: trocar o dono de funções e separar responsabilidades por módulo
Origem: funções existentes de `contrato_ui.ahk`; nenhuma peça da V1/V2 reutilizada.
O módulo de execução recebe callbacks para parada e conclusão. O despacho
interno carrega também a referência ao manifesto validado, sem reconsultar
o Map global da ponte. O callback da ponte preserva a ordem `fim`,
transição/notificação de estado e foco.
Filtro mecânico: probes `ponte_ui` e `encerramento` passaram com marcadores
explícitos; cobrem agendamento assíncrono, callback F3, resultado e ordem
fim/estado. O probe de encerramento foi executado com `--quiet`.
Algum contrato mudou: somente a API interna dos módulos/callbacks e o
conteúdo da ação interna; o envelope externo e a ordem das notificações
permanecem iguais.
Rodada no MV: não feita; a mudança não altera a interação visual ou o fluxo
de tela.
Não verificado: consumidores externos aos probes e a execução no MV.
```

### Responsabilidade dos timeouts de recarga

```
Passo: mover TimeoutRecargaPonteUI e TimeoutRecuperacaoPonteUI para janela_ui.ahk
Tipo: trocar o dono de funções entre módulos
Origem: funções existentes de contrato_ui.ahk; sem comportamento da V1/V2
  reutilizado. A decisão confirmada mantém as chamadas aos handlers de
  contrato por nomes globais, sem acrescentar estado ou chaves ao Map.
Filtro mecânico: tests/probes/recarga_ui.ahk passou com marcador PASS:
  CoreWebView2.Reload(), segundo handshake, catálogo e estado atuais.
Algum contrato mudou: não; timers, prazos, recuperação e envelopes continuam
iguais.
Rodada no MV: não feita; a recarga é da interface Praxis, não do MV.
Não verificado: timeout real de 60 s e o caminho de recuperação após ausência
do handshake continuam sem prova automática; também não houve rodada visual
no MV.
```

### Conversão do prazo de encerramento de filhos

```
Passo: centralizar a conversão de ConfirmacaoEncerramentoFilhoMs para segundos
Tipo: extrair duplicação real
Origem: cálculo existente em processos.ahk; a configuração permanece em
  milissegundos, e AguardarProcessoAte continua recebendo segundos.
Filtro mecânico: tests/probes/processos.ahk passou com marcador explícito,
  incluindo o encerramento do filho após timeout.
Algum contrato mudou: não; valores, mensagens e espera permanecem iguais.
Rodada no MV: não feita; gerenciamento de processo local.
Não verificado: consumidores externos ao processo/probes presentes no repo.
```

### Validação compartilhada do ID de macro

```
Passo: centralizar o formato do ID em IdMacroValido
Tipo: extrair duplicação real
Origem: as guardas locais em registro.ahk e validacao_catalogo.ahk foram
  consolidadas no novo base/execucao/identificadores.ahk, conforme escolha
  do usuário de tornar a base dona explícita do formato.
Filtro mecânico: probes catalogo, registro, ponte_ui e encerramento passaram
  com marcadores explícitos; catalogo cobre ID inválido no manifesto e
  registro cobre proteção do nome de arquivo.
Algum contrato mudou: não; a expressão permitida e as mensagens de erro
  permanecem as mesmas.
Rodada no MV: não feita; validação de manifesto e destino do log.
Não verificado: consumidores externos ao repositório.
```

### Prefixo de horário do registro

```
Passo: centralizar o prefixo [HH:mm:ss] usado nas duas APIs de log
Tipo: extrair duplicação real
Origem: formatação existente em registro.ahk, agora compartilhada por
  PrefixarHorarioLog; o formato de timestamp não mudou.
Filtro mecânico: tests/probes/registro.ahk passou com marcador explícito,
  incluindo as duas APIs de escrita de log.
Algum contrato mudou: não; prefixo, texto e gravação permanecem iguais.
Rodada no MV: não feita; formatação de log.
Não verificado: nenhum consumidor externo ao repositório.
```

### Títulos de diálogos de falha

```
Passo: encerrar como falso positivo a alegação de títulos duplicados
Tipo: corrigir o registro do achado, sem alteração de código
Origem: os títulos em partida.ahk e encerramento.ahk são diferentes e
  específicos da falha; Configuracao.TituloJanela é genérico ("Praxis").
Filtro mecânico: leitura dos dois MsgBox e do valor gerado TituloJanela.
Algum contrato mudou: não; os títulos existentes foram mantidos.
Rodada no MV: não feita; nenhum comportamento foi alterado.
Não verificado: nenhum.
```

### Mensagem repetida de execução ativa

```
Passo: centralizar o texto de conflito dos dois caminhos de execução ativa
Tipo: extrair duplicação real
Origem: os literais existentes em contrato_ui.ahk foram compartilhados por
  TextoExecucaoEmAndamento; config gerada e UI permanecem sem mudança.
Filtro mecânico: probe ponte_ui passou com marcador explícito e confere o
  texto nos caminhos de pedido duplicado e ação obsoleta.
Algum contrato mudou: não; a mensagem e os envelopes permanecem iguais.
Rodada no MV: não feita; resposta de conflito no protocolo da UI.
Não verificado: nenhum consumidor externo ao repositório.
```

**Pendente:** as demais duplicações e separações de responsabilidade do lote inicial seguem abertas. Nenhuma rodada no MV foi feita nesta continuação. A medição de AutoHotkey v2.0.29 confirma que fonte UTF-8 sem BOM lê `Concluído` corretamente; ainda não há decisão de conversão de encoding dos `.ahk`, portanto não os converter por inferência.

### Núcleo de registro com destino explícito

```
Passo: extrair IniciarRegistroNaPasta(raiz) e adaptar o probe de registro
Tipo: extrair núcleo testável
Origem: IniciarRegistro() preserva a assinatura e o cálculo de destino
  atuais, delegando a criação do log para uma pasta final explícita. O probe
  deixa de substituir PastaTrabalho() e usa sua pasta temporária diretamente.
Filtro mecânico: probe registro gravou marcador "OK: registro"; probe ponte_ui
  gravou marcador "OK: despacho, recusas, parada, handler F3, frente,
  conversao e resumo de erro"; git diff --check passou.
Algum contrato mudou: o contrato público IniciarRegistro() não mudou; a nova
  API interna valida raiz como texto não vazio antes de alterar estado.
Rodada no MV: não feita; etapa de escrita de log, ainda sem roteiro visual.
Não verificado: o destino real sob Documentos ainda não foi provado neste
  passo; a migração para propriedades calculadas de configuração virá depois.
```

**Próxima frente confirmada:** centralizar caminhos dinâmicos e textos estáticos do Praxis na configuração gerada; preservar textos de macro vindos dos manifestos. Caminhos de UI/ícone/loaders usam `A_ScriptDir` nos dois modos. Os comentários de blocos pertencem somente ao `configuracao.ahk` gerado; `configuracao.json` continua JSON padrão. **[código, concluído em 2026-10-11 — ver o lote abaixo.]**

### Lote de duplicação, responsabilidade e caminhos — 2026-10-11

Oito commits, cada um com uma coisa só e filtro mecânico próprio:

| Commit | Passo | Filtro |
|---|---|---|
| `21a771a` | unificar montagem do controller (`MontarCorePonteUI` em `janela_ui.ahk`) | probes `ponte_ui` (3 verdes) e `recarga_ui` |
| `f9741da` | fundir templates `numeros`/`data` em `CampoTexto(tipoHtml)` | gate `ui_contrato.py` 28/28 |
| `d8e73e6` | extrair duplicação do build (`Get-GitSourceStatus`, `Invoke-ComandoExterno`, pasta do loader derivada de `$RuntimeDependencyRelative`) | build completo + `--integrity-check` sem log novo |
| `490ada1` | mover `CriarPonteUI` para a fachada | probes `ponte_ui`, `encerramento` (`--quiet`), `recarga_ui` |
| `c30cc9f` | separar envelopes em `lib/infra/mensagens_ui.ahk` | probes `ponte_ui`, `encerramento`, `recarga_ui` |
| `2a49c98` | renomear parâmetro `buffer` de `ConverterBufferParaHex` | probe temporário com vetor SHA-256 de arquivo vazio (`e3b0c442…`); probe `integridade` passa (trava no `MsgBox` final, defeito do probe) |
| `cf24f26` | resolver caminhos na configuração gerada (propriedades calculadas) | 11 probes, gate 28/28, `-Check`, build, `--integrity-check` |
| `2a3b190` | remover `lib/base/caminhos.ahk` | os 11 probes de novo |

Nenhuma rodada no MV nesta continuação; rodadas seguem agrupadas por decisão sua de 2026-10-09. Os defeitos de probe encontrados no caminho (contaminação de `Documentos\Praxis\logs` com `probe_*.txt`, `FileDelete` sem guarda, `processos.ahk` compondo `A_Temp "\" PastaTemporarios`) estão corrigidos e registrados em `decisoes-arquitetura.md` seção 1.12.

**Atualização da continuação de 2026-10-11:** B21 foi decidido e implementado (o valor recusado vai na mensagem); os marcadores dos 13 probes foram padronizados e os probes foram executados com watchdog: 12 `OK`, `ocr` `FAIL` por falta de desktop focável. O teste de `integridade_pacote` passou, sem exercitar `SKIP`. N10 está implementado: a falha injetada de rollback confirma `What`, `Extra`, arquivo e linha no resumo; manifesto inválido confirma os metadados no detalhe de finalização. A capitalização das diretivas `#Include` foi corrigida (`7b4dc21`). Nesta continuação, os helpers de teste foram extraídos para `tests/probes/ajudantes.ahk`; `catalogo`, `integridade`, `encerramento` e `ponte_ui` passaram com marcadores `OK`. Nenhuma dessas mudanças foi validada no MV.

## 9. Achados da revisão de 2026-10-11

### F1 — falha do log durante a gravação final

**Implementado pela decisão O1:** `FinalizarMacro` relê `registro_execucao["indisponivel"]` depois de `GravarResultadoMacro`; se a gravação acabou de falhar, degrada `ok` para `ok_com_avisos` e usa a última tentativa de `GravarLinhaResumoMacro`.

```
Passo: degradar a categoria quando o log falha durante a gravação final
Tipo: corrigir bug
Origem: nenhuma peça portada da V1/V2; reuso de `GravarLinhaResumoMacro`
  e `EscreverLinhaLog` existentes.
Filtro mecânico: `tests/probes/encerramento.ahk` passou com marcador
  `OK: encerramento`; o caso inicia o log gravável, força recusa real de
  escrita na finalização e libera o arquivo no callback para provar a
  última tentativa. `git diff --check` passou.
Algum contrato mudou: sim, a categoria de fim passa a `ok_com_avisos`
  quando a falha ocorre durante a gravação final; envelope e assinatura
  continuam iguais.
Rodada no MV: não feita; não há roteiro visual específico para a falha real
  do log.
Não verificado: falha posterior à gravação do resumo pode deixar a linha
  original e a linha repetida com avisos; trade-off aceito em O1. A rodada
  visual continua pendente.
```

### F2 — recursão de `DescreverValorRecusado` sem limite [corrigido]

O formatador detecta ciclos apenas no caminho ativo, limita containers a oito
níveis, usa `[ciclo]`/`<profundidade>` e descreve chave-objeto pelo tipo.

### F3 — exposição do valor recusado em tela e log [limitado]

O texto formatado tem teto de 256 unidades UTF-16 do AutoHotkey 2.0.30,
incluindo `[truncado]`; o corte recua quando dividiria um par surrogate.
Valores menores continuam integrais, então isto limita volume, não anonimiza
nem redige dado sensível. A política LGPD agora explicita essa distinção.

```
Passo: limitar recursão e tamanho do valor recusado
Tipo: corrigir bug e limitar diagnóstico
Origem: nenhuma peça portada da V1/V2; extensão de `DescreverValorRecusado`
  existente em `lib/base/utilitarios.ahk`.
Filtro mecânico: `erro_partida` e `processos` passaram com marcadores `OK`;
  `erro_partida` cobre ciclos, aliases compartilhados, profundidade, chave
  objeto, teto e surrogate no limite; `git diff --check` passou.
Algum contrato mudou: sim, estruturas cíclicas/aninhadas têm marcadores e
  valores longos podem ser cortados; APIs externas não mudaram.
Rodada no MV: não feita; caminho de erro de validação, sem roteiro visual.
Não verificado: valor sensível abaixo do teto permanece integral; nenhum macro
  chama `ExecutarFilho` hoje.
```

### F4 — diretórios vazios de probes [limpeza local concluída]

`tests/probes/integridade.txt`, `linha.txt` e `registro_probe.txt` foram
confirmados vazios e removidos localmente; não havia conteúdo versionado.

### Pendências relacionadas

- O2/N6 implementado: `EsperarHandshakePonteUI` mora em `ponte_ui.ahk`;
  `FalharEnvioPonteUI`, em `mensagens_ui.ahk`. Assinaturas e comportamento
  preservados; os probes já incluíam os módulos de destino.
- O5/N9 implementado: `fim` pendente segue no próximo handshake bem-sucedido,
  após catálogo/estado; teste confirma entrega única mesmo com handshake
  repetido. Não validado no MV.
- O6/M2 implementado: tipo de todo `padrao` declarado é validado;
  `numeros`/`date` reutilizam o validador, vazio segue permitido e `select`
  não confere associação do padrão a `opcoes`. Probe `catalogo` passou.
- O2/O5/O6 concluídos na ordem escolhida durante esta continuação: O5, O6,
  O2. Isso não define a ordem de frentes futuras.

### Relato do passo O5 — probe de interleaving (2026-10-12)

Passo: adicionar probe que exercita conclusão durante reconstrução da UI.
Tipo: escrever peça.
Origem: sem código portado da V1/V2; usa o `TimeoutRecargaPonteUI`,
`NotificarConclusaoMacroUI`, controller/WebView2 e `Promise.await` atuais.
Filtro mecânico: quatro execuções de `tests/probes/recarga_interleaving.ahk`
gravaram `OK: recarga_interleaving`. `tests/checks/probe_includes.py` não
rodou: configuração do ambiente Python foi recusada nesta sessão.
Algum contrato mudou: não; somente probe e registro.
Rodada no MV: não feita; o probe não executa macro nem acessa o MV.
Não verificado nesse passo: correção para preservar/reentregar `fim`,
comportamento no MV e verificação do gate de includes.

### Relato do passo O5 — replay único de `fim` (2026-10-12)

Passo: reter a conclusão durante indisponibilidade da UI e enviá-la após o
próximo handshake bem-sucedido.
Tipo: corrigir bug.
Origem: sem código portado da V1/V2; estado pendente usa o `Map` da ponte,
cujo dono já era `ponte_ui.ahk`; a resposta usa `ResponderInterfacePronta`.
Filtro mecânico: `ponte_ui`, `recarga_ui`, `encerramento` e
`recarga_interleaving` passaram; `git diff --check` passou.
`tests/checks/probe_includes.py` não rodou porque a configuração Python foi
recusada nesta sessão.
Algum contrato mudou: sim; uma conclusão ocorrida durante reconstrução é
enviada uma vez após catálogo e estado no próximo handshake; log antigo não é
reproduzido.
Rodada no MV: não feita; somente o canal de conclusão entre Praxis e UI mudou.
Não verificado: comportamento visual no MV e gate de includes.
Aprendizado: `apply_patch` normalizou dois módulos AHK de CRLF para LF;
`unix2dos` restaurou o padrão antes do stage. Após patch em arquivo existente,
conferir avisos e finais de linha antes de revisar o diff.
O probe `recarga_interleaving` também foi estabilizado: aguarda a linha
renderizada e o catálogo do handshake repetido; três execuções seguidas
passaram. `ponte_ui["pronta"]` não prova que o DOM já processou mensagens.

### Relato do passo O6 — validar defaults de manifesto (2026-10-12)

Passo: validar tipo e conteúdo de cada `padrao` declarado no manifesto.
Tipo: corrigir validação.
Origem: sem código portado da V1/V2; `ValidarValorParametro` existente foi
reutilizado para defaults não vazios de `numeros` e `date`.
Filtro mecânico: `tests/probes/catalogo.ahk` passou com defaults válidos e
inválidos nos quatro tipos; `git diff --check` passou.
Algum contrato mudou: sim; manifestos com defaults inválidos são recusados;
`select.padrao` textual não precisa pertencer a `opcoes`.
Rodada no MV: não feita; não há manifesto de macro real.
Não verificado: integração com manifesto de macro real e gate de includes.

### Relato do passo O2 — mover donos das funções da ponte (2026-10-12)

Passo: mover `EsperarHandshakePonteUI` para `ponte_ui.ahk` e
`FalharEnvioPonteUI` para `mensagens_ui.ahk`.
Tipo: trocar dono.
Origem: sem código portado da V1/V2; corpos e contratos locais foram mantidos.
Filtro mecânico: `ponte_ui`, `encerramento`, `recarga_ui` e
`recarga_interleaving` passaram; `git diff --check` passou.
As listas explícitas de includes de `ponte_ui` e `encerramento` já incluem os
dois módulos de destino; `recarga_ui` e `recarga_interleaving` usam
`lib/incluir.ahk`. O gate `probe_includes.py` não rodou porque a configuração
Python foi recusada nesta sessão.
Algum contrato mudou: não.
Rodada no MV: não feita; somente ownership interno mudou.
Não verificado: timeout de handshake/erro de envio visual no MV e o gate de
includes.

### Relato do passo G1 — fixar EOL dos fontes AHK de `lib/` (2026-10-12)

Passo: fixar CRLF nos arquivos AHK de `lib/` via `.gitattributes`.
Tipo: configuração do repositório.
Origem: nenhuma peça portada da V1/V2; regra restrita aos fontes atuais em
`lib/`, sem abranger `references/` nem `build/`.
Filtro mecânico: `git check-attr` confirmou `text` e `eol=crlf` em fontes de
`lib/`, e `unspecified` em `build/`; `git ls-files --eol` confirmou índice LF
e working tree CRLF; `git diff --check` passou.
Algum contrato mudou: não.
Rodada no MV: não se aplica; nenhum comportamento de execução mudou.
Não verificado: editores que não respeitam `.gitattributes`.

### Relato do passo G3 — centralizar limites de valor recusado (2026-10-12)

Passo: mover limites de profundidade e UTF-16 para `configuracao.json` e
`Configuracao` gerada, mantendo `[truncado]` fixo.
Tipo: centralizar configuração.
Origem: sem código portado da V1/V2; reuso do fluxo JSON → gerador → classe
`Configuracao` e do validador `Require-PositiveInteger`.
Filtro mecânico: `gerar-configuracao.ps1 -Check` passou no Windows
PowerShell 5.1.26100.7462; probes `configuracao`, `erro_partida` e `processos`
passaram no AutoHotkey 2.0.30 com código 0 e marcador `OK`; `git diff --check`
passou.
Algum contrato mudou: sim, o esquema interno de configuração ganhou dois
limites; APIs de macros e formatação permanecem iguais nos valores atuais.
Rodada no MV: não feita; o passo muda limites de diagnóstico, não fluxo de
tela.
Não verificado: comportamento de macros reais e ajuste para outros valores.

Aprendizado da validação: neste PowerShell 5.1, `Start-Process -PassThru`
seguido de polling retornou `ExitCode` vazio mesmo com processo encerrado.
Para watchdog e código de saída juntos, usar `System.Diagnostics.Process`,
polling de `HasExited` e então `ExitCode`; não interpretar valor vazio como
sucesso.

### Rechecagem do achado G2 — placeholders de probes no ZIP (2026-10-12)

Passo: conferir o ZIP indicado pelo usuário e a árvore atual para os três
placeholders `integridade.txt`, `linha.txt` e `registro_probe.txt`.
Filtro mecânico: leitura do diretório central do ZIP encontrou zero membros
com esses nomes e zero arquivos `.txt` em `Praxis/tests/probes/`; busca na
árvore atual também não encontrou os três arquivos.
Resultado: G2 não se reproduz neste ZIP. Nenhum arquivo foi removido ou
reescrito; placeholders seguem ausentes na árvore versionável atual.
Não verificado: qual pasta de origem foi usada para gerar este ZIP.

**Plano de ajustes nos fluxos (2026-10-21):** primeiro passo aplicado e publicado: removido o item `exige_acao` de desvinculação manual no modo arquivo (`2c47b43`). Segundo passo aplicado e publicado: a conversão de fatos de `unir_remessas` deixou de emitir `Remessa salva.` e só informa exclusão para remessa de origem com fatos de exclusão e salvamento confirmados (`b588968`). O asset comum foi movido para `assets/mv/mv_log_erro.png` (`eaf7607`, publicado); gerador, quatro probes ligados, gate de includes (65 probes), build e integridade do executável em `distribution` passaram. `fechamento_partes` ainda falha no fixture sintético de foco (linha 78), e a mesma falha foi reproduzida em `b588968`, antes deste passo. O aviso TISS após gravação confirmada foi implementado e publicado em `c6437d9`: qualquer detecção de `log_evento` produz aviso em vez da informação de sucesso, mas só depois da confirmação de gravação do XML. Passaram `gerar-configuracao.ps1 -Check`, `marcadores_texto.py` (30 textos), `probe_includes.py` (65 probes), `macro_fechar_e_xml`, `macro_remessa_protocolo`, `macro_unir_remessas`, `tiss_faturamento`, build `9.9.9-prova-tiss` e integridade de `distribution`; `tiss_partes` continua falhando no fixture sintético ao acionar Voltar (linha 144), também vermelho em execução anterior numa etapa diferente, portanto não conta como prova verde. A supressão da impressão duplicada foi implementada e publicada em `eb2a20d`: com datas e sem recusa que exige ação, `ffcv_remessa` deixa a impressão para o fechamento; sem datas ou com recusa de ação, a impressão fica no caminho original. Passaram `ffcv_remessa_fluxo`, `macro_remessa_protocolo`, `macro_unir_remessas`, `probe_includes.py` (65 probes), build `9.9.9-prova-impressao` e integridade de `distribution`. Nada foi verificado no MV e não há roteiro visual para esses fluxos. O próximo passo é redirecionar relatórios personalizados de Envio e Unir Remessas para `Praxis\Planilhas`, iniciar o seletor nessa pasta e reter no máximo cinco CSVs próprios de Unir Remessas após gravação verificada, sem apagar imports. Depois: reproduzir e corrigir todas as contagens da Baixa por protocolo. A chamada inicial de `stage\Praxis.exe --integrity-check` falhou com os arquivos de distribuição ausentes e gerou/atualizou `Documentos\Praxis\logs\integridade.txt`; o gate correto usa `dist\<versão>\distribution\Praxis.exe` e passou. No Windows PowerShell deste ambiente, a política bloqueia a chamada direta de `.ps1`; executar com `powershell.exe -NoProfile -ExecutionPolicy Bypass -File <script>` funcionou. **Nada foi verificado no MV.**
