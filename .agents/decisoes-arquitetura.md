# Registro de decisões de arquitetura — Praxis (rascunho consolidado)

Rascunho redigido pela IA a partir da conversa. **Nada aqui vale até você revisar item por item.** Quando decidir um item, mova-o para a seção 1, edite ou apague.

Legenda: **[você]** disse ou escolheu explicitamente · **[inferido]** a IA concluiu a partir de uma resposta sua; confirmar · **[código]** fato observado, com `arquivo:linha` · **[IA]** proposta da IA, não decidida.

Notação: **V2** = `Praxis-V2-KAN-01` (base funcional). **V1** = `Praxis-KAN-03` (estruturas já tentadas).

---

## 1. Decidido

### 1.1 Contexto e processo
- **[você]** Base de trabalho: V2. A V1 (KAN-03) é registro das estruturas já tentadas, não gabarito.
- **[você]** O projeto é reescrito do zero, pela segunda vez. A IA escreve o código, mas não reutiliza cegamente o que já existe (V2 e V1). Você não confia cegamente em IA.
- **[você]** A tentativa anterior travou por: medo de ter quebrado o comportamento no MV, dificuldade de saber onde cada coisa mora e escopo grande demais. O pior efeito: nenhum fluxo funcionava depois da reorganização.
- **[você]** Ambiente: Windows 11 Server, sem administrador.
- **[você]** Verificação: um commit por passo; filtro mecânico antes de gastar uma rodada no MV; a rodada usa contas reais de forma segura, é reversível, leva de 1 a 3 minutos e é conferida visualmente por você.
- **[você]** A skill de processo é agnóstica dos macros e do estado de validação deles (sem piloto, sem ordem de migração por macro).
- **[você]** Este registro fica em `.agents/knowledge` e a IA o atualiza a cada decisão.
- **[você]** Vai usar o `ahk_inventario.py` (explicação e limites no anexo E).
- **[você]** Não é preciso confirmar uma a uma quais definições são código morto: os códigos serão reconstruídos aos poucos.

### 1.2 Vocabulário
- **[você]** **Macro**: o que o Praxis faz de ponta a ponta (ex.: Remessa_Protocolo, Protocolar, Fechar&XML). Na versão nova, o macro é a composição de fluxos de tela.
- **[você]** **Fluxo de tela**: tudo o que o Praxis faz em uma tela. Exemplo seu, a tela de Baixa: abrir MOV DOC, entrar na tela de Baixa, enviar o número de protocolo, F8, esperar o grid carregar, copiar contas até o popup de fim ou até repetir contas, F10, fechar a tela.
- **[você]** **Parte**: um segmento de código dentro de um fluxo de tela (abrir o MOV DOC, entrar na Baixa, enviar o número de protocolo).
- **[você]** Quando o texto diz "fluxo" em "depende do fluxo", é sempre o fluxo de tela.

### 1.3 Fluxos de tela
- **[você]** Fluxos de tela são reutilizáveis por qualquer macro ou módulo novo, sem problema (é isso que você chama de independência e idempotência). Fazer fluxos por tela não substitui a arquitetura: continuam existindo funções reutilizáveis, constantes etc.
- **[você]** Módulos (MOV DOC, FFCV) seguem "garantir estado": só abrem se ainda não estiverem abertos; senão, reaproveitam. Telas: todo fluxo de tela abre a tela como **nova instância**, em todos os macros (a V2 já faz isso na Baixa, `remessa_protocolo.ahk:327`). Cada fluxo de tela fecha a própria tela no fim e deixa o módulo aberto.
- **[você]** O login automático foi abandonado; o código de abertura de módulo por atalho é código morto.
- **[você]** (confirmado) O Praxis continua não abrindo nem autenticando o MV: a parte de entrada só valida e aborta com mensagem pedindo que você abra e autentique manualmente.
- **[você]** (confirmado) Passos que gravam algo de verdade no MV (ex.: F10 da Baixa) mantêm a detecção de "já foi feito" que o fluxo atual já tem.
- **[você]** Parar: a checagem do pedido de parada fica nas esperas compartilhadas do contrato com o MV, para todo macro honrar de graça. Ao parar, a tela do MV fica como está.
- **[você]** Erro fatal durante a execução: tela não abriu, não estabilizou, modal inesperado, ou atalho não fechou a tela. Fatal sempre para o macro.
- **[você]** Etapas opcionais (cuja tela não abrir não é fatal) são marcadas explicitamente no código do fluxo de tela; o padrão continua fatal. *Quais etapas são opcionais é com você, por fluxo de tela.*
- **[você]** Erros do MV em popups acontecem normalmente (conta aberta, conta em remessa, protocolo sem recebido, conta em setor errado) e cada tela os trata de forma diferente. Reconhecer qual popup apareceu é peça compartilhada; reagir fica no fluxo de tela. Popup desconhecido é "modal inesperado" (fatal). **Erros do MV sempre aparecem na UI.**
- **[você]** Erro vs aviso: é erro quando alguém precisa agir.
- **[você]** Em erro de item, abortar ou seguir depende do fluxo de tela (não é regra única da infraestrutura).
- **[você]** Resultado final: o macro devolve o resultado e a infra faz o encerramento. Categorias: `ok`, `ok_com_avisos`, `erro`, `parado`. Itens pendentes que exigiram ação contam como `ok_com_avisos`. Cada item do resumo tem nível `informativo`, `aviso` ou `exige_acao`, para a UI destacar os que exigem ação.

### 1.4 Infraestrutura básica
- **[você]** Ordem de partida: integridade → `OnExit` → pastas `Documentos\Praxis` e `logs` → catálogo de macros → dono do estado → janela com WebView2 (só visível quando pronto) → handshake com a UI. Tudo sob uma proteção única de erro de partida, com mensagem clara. Se `Documentos\Praxis` não puder ser criada, é falha de partida.
- **[você]** Um único dono do estado de execução, com estados explícitos (ociosa, rodando, parando, encerrada) e funções de acesso; macros recebem o que precisam por parâmetro.
- **[você]** `config.ini` é desnecessário e sai (foi pensado para configurações do usuário, hoje é inútil).
- **[você]** (confirmado) A pasta de trabalho passa a ser fixa em `Documentos\Praxis` do usuário que executa (decorre da remoção do `config.ini` e de `Documentos` ser local nos PCs do setor).
- **[você]** Registro de macros: cada macro tem manifesto próprio, despacho por id (sem `switch`) e uma lista explícita de includes num arquivo só. O manifesto é um mapa em AutoHotkey no arquivo do próprio macro, com os campos que a UI já usa (`id`, `nome`, `categoria`, `descricao`, `parametros`) mais a função de entrada.
- **[você]** Fechar o Praxis (`OnExit`): grava a linha final do log, fecha o WebView2, encerra por PID só os processos filhos em andamento (nunca por nome) e apaga os temporários. Fechamento imediato, sem o aperto de mão `shutdown_flush` da V1.
- **[você]** Falhas de partida unificadas numa mensagem clara, em um ponto único.

### 1.5 Log
- **[você]** A UI mostra uma versão reduzida; o detalhe vai para o arquivo. Quatro níveis por mensagem: `detalhe` (só arquivo), `etapa` (campo de etapa atual, que não acumula, e arquivo), `aviso` e `erro` (UI e arquivo). Regra: vai para a UI o que alguém precisa ver ou agir.
- **[você]** O arquivo tem o conteúdo do log atual da UI, **com números** de conta/protocolo. Caminho: `Documentos\Praxis\logs\<nome-do-macro>.txt`, um por macro, sempre a última execução. Gravação anexando linha a linha; se a pasta não existir, criar; falha ao gravar é ignorada (`try`).
- **[você]** (confirmado) `<nome-do-macro>` é o id do manifesto (sem acento nem espaço).
- **[você]** O `docs/PRIVACY_LGPD.md` já foi atualizado por você para refletir o log com números.

### 1.6 Contrato com a UI
- **[você]** A UI usa o `index.html` da V1 (KAN-03), mas os contratos são decididos, não herdados.
- **[você]** Todos os nomes do contrato e os novos nomes em português (pt-BR), sem acento. Tabela aprovada no anexo C. `status` se separa em estado da execução (vem do dono do estado) e etapa atual (texto do macro); `done`/`error`/`status` viram `fim`; `Notify` vira `Registrar(nivel, texto)`.
- **[você]** A versão vem do próprio `.exe`, aparece na UI e (confirmado) também vai na primeira linha do log.

### 1.7 Build e distribuição
- **[você]** Distribuição por zip portátil, sem instalador. O Praxis fica numa pasta de rede usada por todos do setor, aberto por atalho para o `.exe` na rede. Ignorar como a V1 e a V2 instalam.
- **[você]** Remover o instalador do build (lista no anexo B), mantendo o ícone e o script de criação de ícone da V1 (`tools/build-icon.ps1`, ícone em `assets/`).
- **[você]** Assinatura do executável: não é obrigatória para o Windows aceitar o app (a tela de aplicativo suspeito aparece e não impede o uso). O build mantém uma forma opcional de você informar a assinatura (certificado); a assinatura deixa de ser exigida no release.
- **[você]** GitHub Release: um release por versão, publicação manual. Não repetir o comportamento da V1 de acumular zips no mesmo release.
- **[você]** Atualização na rede: avisar o setor, fechar o Praxis, baixar e extrair. Não adotou extrair em pasta nova e renomear, nem conferir o hash antes. Testado: extrair por cima com o `.exe` aberto é recusado pelo Windows, então o aviso ao setor é obrigatório, e isso não é um problema.

---

### 1.8 Aprovado das propostas da IA

Itens que a IA propôs e você aprovou:
- **[você]** Dependências só para baixo: constantes e utilitários → partes → fluxos de tela → macros → interface. O macro não conhece janelas, coordenadas nem teclas.
- **[você]** Um fluxo de tela não chama outro; só o macro encadeia. Se uma sequência de dois fluxos se repetir em vários macros, a resposta é um bloco no nível do macro, não uma chamada entre fluxos.
- **[você]** As quatro camadas de estado (a janela existe, está utilizável, em qual tela interna está, há popup à frente) como estrutura formal de "garantir estado".
- **[você]** Se um passo novo com efeito real não puder detectar "já foi feito", o contrato do fluxo de tela declara que o chamador garante a execução única.
- **[você]** Código antigo como referência de comportamento: antes de aproveitar qualquer peça da V2 ou da V1, a IA lê o que ela faz e por quê, e diz o que manteve, o que mudou e por quê.
- **[você]** Falha: exceção para o que impede continuar (erro fatal e parada pedida, em tipos distintos) e retorno para resultado esperado de item (com nível `informativo`, `aviso` ou `exige_acao`). Etapa opcional: o fluxo captura explicitamente a exceção daquela etapa e a converte em item de `aviso`. A captura fica num ponto só, na infra (a "proteção única"), que converte fatal em `erro` e parada em `parado`, grava a linha final no log e encerra. Os itens ficam acumulados fora das funções que lançam a exceção (no dono do estado), para o resumo de um `erro` ou `parado` ter os itens já processados.
- **[você]** O catálogo enviado à UI passa por uma lista permitida de campos de tela; a função de entrada nunca vai. O estado `parando` pode ser visível na UI.
- **[você]** Constantes são sempre valores literais, sem referência a outra constante (sem alias), e são lidas só dentro de funções. Valor derivado é calculado no uso, não na definição.
- **[você]** Processos filhos: `Run` com `&OutputVarPID` e `ProcessWaitClose(pid, timeout)` no lugar de `RunWait`, com o PID guardado no dono do estado, para o `OnExit` encerrar o filho por PID.

### 1.9 Estrutura de pastas e arquivos

- **[você]** Código de terceiros em `vendor/` na raiz (WebView2, JSON, ComVar, Promise e as DLLs), fora do código nosso.
- **[você]** A raiz do código nosso é `lib/` (você preferiu `lib` a `src`). Arquivos e pastas em `snake_case`; nomes novos em português, sem acento.
- **[você]** `main.ahk` na raiz só faz `#Include lib\incluir.ahk` e chama a partida. `lib/incluir.ahk` é a lista explícita de includes, em ordem de camadas. Nenhum outro arquivo tem `#Include`.
- **[você]** Camadas como pastas, com dependência só para baixo: `lib/base` (com `mv`, `execucao` e `utilitarios`) → `lib/telas` → `lib/macros` → `lib/infra` (topo; única que conhece os macros) → `main.ahk`. `lib/ui` guarda o `index.html`.
- **[você]** Telas: `baixa_documentos`, `ffcv_remessa` (inclui o popup de contas), `ffcv_entrega`, `tiss_xml` e `janela_impressao` (compartilhada entre macros). O popup de erro do MV não é tela.
- **[você]** Papéis dentro de cada tela, um arquivo cada e só se tiver conteúdo: `fluxo.ahk` (a lista de passos), `partes.ahk` (os passos que a lista do fluxo cita), `auxiliares.ahk` (funções que só servem a uma parte) e `constantes.ahk` (literais só da tela). Não há `popups.ahk` nem `estado.ahk`: o reconhecimento de popup e a detecção de estado de janela são reutilizáveis e ficam em `base/mv`.
- **[você]** `base/mv`: `modulos.ahk`, `janelas.ahk`, `esperas.ahk`, `controles.ahk`, `popups.ahk` (reconhecer popup; hoje há 3 classificadores, que viram um), `ocr/` e `constantes.ahk` (só o compartilhado). `base/utilitarios/tempo.ahk` fica fora de `mv`.
- **[você]** Constantes e auxiliares que só uma tela usa (datas, XML) vão para a tela correspondente.
- **[você]** `base/execucao` guarda o dono do estado, o `Registrar`, a parada e o PID dos filhos; a `infra` é o topo.
- **[você]** O laço dos protocolos fica dentro do fluxo da Baixa; o macro entrega a lista.
- **[você]** `macros/<macro>/`: `manifesto.ahk` (o mapa), `macro.ahk` (a composição dos fluxos de tela) e `regras.ahk` (funções que só servem àquele macro). A formatação de avisos não fica no macro.
- **[você]** `infra/`: `partida.ahk` (ordem de partida, proteção única e `--integrity-check`, sem `cli-check.ahk`), `integridade.ahk`, `catalogo.ahk` (monta o catálogo e despacha por id), `ponte_ui.ahk` e `encerramento.ahk` (`OnExit` e `fim`). A infra entrega à execução, na partida, o destino da UI (uma função), para a base não depender da infra.
- **[você]** `base/execucao/`: `estado.ahk`, `registro.ahk`, `parada.ahk` e `processos.ahk` (conteúdo no anexo H).
- **[você]** Build: `build/` (gerado: manifesto de integridade e UI embutida) e `dist/` (pasta portátil, zip e manifesto do build, sem `installer/`), ambos ignorados pelo Git como hoje.
- **[você]** A formatação de itens (a linha de texto de um item, para o log) fica em `base/execucao/registro.ahk`, e a UI mostra a lista de itens do `fim`. Isso substitui `RP_FormatarAvisos`, `FX_LogResumo` e a marcação `[[red]]` dos três macros.
- **[você]** `regras.ahk` do Remessa: convênio majoritário, filtro por convênio e contagem de contas. A leitura da lista de números (`ParseProtocolos`, `ParseRemessas`) vira `base/utilitarios/lista_numeros.ahk` se os corpos forem equivalentes quando forem portados.
- **[você]** Você mesmo vai mover `docs/analise-causa-raiz/` para `.agents/knowledge/causa_raiz/`, tirar só `.agents/knowledge/` do `.gitignore` e trocar por marcadores os números do documento 05 (linha 136).

---

## 2. Fatos observados (não são decisões)

### 2.1 Login e código morto
- **[código]** Não existe login automático: `MV_EnsureMovDoc` (`scripts/mv_session.ahk:158`) ativa a janela e espera estabilizar, e devolve `false` se ela não existe. `MV_AbrirMovDoc` (`:188`) e `MV_AbrirFFCV` (`:193`) só retornam `false`. Tela de identificação para o fluxo pedindo autenticação manual (`:198`).
- **[código]** Sem referência além da própria definição: `MV_AbrirMovDoc`, `MV_AbrirFFCV`, `MV_MOVDOC_LNK` (`:21`), `MV_FFCV_LNK` (`:22`). `MV_SHORTCUT_DIR` e `MV_PROJECT_ROOT` só montam esses caminhos. `MV_WIN_IDENTIFICACAO` e `MV_AbortAuthenticationRequired` continuam em uso.
- **[código]** 50 de 405 definições (funções e constantes) aparecem só na própria linha de definição. Busca textual: não vê chamadas dinâmicas. Você dispensou a confirmação um a um (seção 1.1).

### 2.2 Estado, parada e saída
- **[código]** `gRunning` carrega três significados (tem execução, pedido de parada, terminou) e é escrito em 5 arquivos (9 escritas; ex.: `remessa_protocolo.ahk:284`, `fechar_xml.ahk:162`, `protocolar.ahk:209`, `mv_session.ahk:204` e `:498`). Estado global mutável concentrado em `main.ahk:18-26`.
- **[código]** `StopScript` só desliga `gRunning` (`main.ahk:303-306`). Só o Protocolar checa o pedido (`protocolar.ahk:1190-1208`, 9 checagens). Remessa e Fechar XML têm 0 checagens, apesar de 37 e 22 esperas `MV_Poll*/MV_Wait*`, que só olham o timeout (`mv_session.ahk:410`, `:469`). Provável: o Parar não para esses dois macros; não testado.
- **[código]** `Notify`, `Progress` e `Done` são definidos em `remessa_protocolo.ahk:1652-1661` e usados também em Protocolar e Fechar XML. `RP_Abort` é só alias de `MV_Abort` (`:1650`).
- **[código]** Duplicação: `CopyFocusedNumericText` (`fechar_xml.ahk:335`, `protocolar.ahk:919`, `remessa_protocolo.ahk:1492`); `Abort` (`fechar_xml.ahk:783`, `protocolar.ahk:1419`, `mv_session.ahk:495`); `ParseRemessas` (`fechar_xml.ahk:769`, `protocolar.ahk:1396`; `ParseProtocolos` em `remessa_protocolo.ahk:1617`, não comparado).
- **[código]** Das 187 atribuições de topo, 25 são inicializadas a partir de outra constante, e 20 cruzam arquivos (ex.: `remessa_protocolo.ahk:128`, `protocolar.ahk:89`): hoje a ordem de include importa.

### 2.3 Registro, partida e janela
- **[código]** Cadastrar um macro exige editar o registro `gScripts` (`main.ahk:30`), o `switch` (`main.ahk:293-296`) e a cópia usada em teste no navegador (`ui/index.html:431-454`). A UI real recebe a lista via `app_ready` (`main.ahk:280`). Esquecer o `switch` só aparece como "Script desconhecido" na execução (`main.ahk:298`).
- **[código]** Ordem de partida da V2 (`main.ahk:101-140`): integridade (`:104`), `config.ini` (`:107-108`), janela visível (`:114`), loader do WebView2 (`:117`), controller (`:120`). Sem `try`: falha depois do `Show` deixa janela em branco e o diálogo padrão do AutoHotkey (`:118`, `:122`). Só a integridade tem mensagem clara (`:187-190`). O `Close` vai direto para `ExitApp` (`:112`, `:268`).
- **[código]** Estado de janela já é detectado em camadas: existe (`mv_session.ahk:25`), utilizável (`:218`, `:226`, `:421`), tela interna (título específico, `:29`), popup à frente (`:36`, `:40`). Comentário: na detecção inicial, nunca exigir a tela interna exata (`:24-25`).
- **[código]** Processos que o app cria: WebView2 (pasta de dados padrão da biblioteca na raiz do Edge, `lib/WebView2.ahk:64`); `powershell.exe` para OCR via `RunWait` com temporários em `%TEMP%` (`lib/FFCV_ErrorTemplates.ahk:227-253`, limpeza em `finally`, que não roda se o processo for morto); `certutil` (`main.ahk:199`). Nenhum `.ahk` é lançado pelo app.

### 2.4 Configuração e log
- **[código]** `config.ini` tem só `Paths/WorkDir`, com padrão `Documentos\Praxis` (`main.ahk:107-108`); o instalador grava o mesmo valor (`installer/Praxis.iss:100`). A validação de "pasta vazia" está duplicada (`fechar_xml.ahk:462`, `protocolar.ahk:221`); `remessa_protocolo.ahk:1437` usa a pasta sem checar.
- **[código]** 113 chamadas de `Notify`, 44 delas interpolam remessa, conta, protocolo ou XML (ex.: `fechar_xml.ahk:82`). A V1 já gravava `praxis.log` em anexo (`lib/app/Dispatcher.ahk:18-57`, com `try` em `:56-60`).
- **[código]** Na UI da V1 (`lib/ui/index.html`): o `log` sempre aparece como informação (`:349`); `status` muda texto, liga/desliga "rodando" e escreve a frase no log (`:510-514`); `done` põe "Concluído" mesmo com pendências (`:516-522`); `error` escreve `ERRO:` (`:524`); destaque em vermelho vem de uma marcação `[[red]]` dentro do texto (`:548`). Não achei limite de linhas do log na UI (só `clearLog`, `ui/index.html:421` na V2).
- **[código]** `docs/PRIVACY_LGPD.md`: §3 proíbe commitar, publicar ou enviar `config.ini`, logs, contas e protocolos reais, e dados de infraestrutura como caminhos de rede; §4 diz que logs devem ser mínimos e técnicos e pede evitar número de guia ou conta "quando permitir identificação indevida".

### 2.5 Erros e "fatal"
- **[código]** Cada macro tem o próprio classificador de popup: `ClassificarErro` (`remessa_protocolo.ahk:1243`), `PR_ClassifErro` (`protocolar.ahk:769`), `FX_ClassificarRecusa` (`fechar_xml.ahk:421`), além do compartilhado `FFCV_ClassifyErrorModal` (`lib/FFCV_ErrorTemplates.ahk:121`). Não foi comparado se reconhecem os mesmos textos.
- **[código]** Na V2, "fatal" significa fatal para a remessa, não para a execução: `fechar_xml.ahk:94` ("falha fatal... Seguindo para gerar o XML das demais"). A tela do relatório de atendimentos que não abre é só aviso e o código segue (`fechar_xml.ahk:234-255`). Pela definição nova, esses comportamentos mudam.
- **[código]** O comentário de `remessa_protocolo.ahk:288-291` já distingue aviso (o MV decidiu) de erro (alguém precisa agir).

### 2.6 Build, distribuição e versão
- **[código]** O build da V2 já monta uma pasta portátil (`tools/build-praxis.ps1:666-678`). `-SkipInstaller` (`:34`) é o gate documentado no `AGENTS.md` da V2; release endurecido recusa essa flag (`:469`, `:473`). `installer/assets/icon.ico` também é o ícone do `.exe` (`:561-562`).
- **[código]** Na V1, `tools/publish-release.ps1` e `.github/workflows/release.yml` acumulam zips: a versão padrão inclui o hash do commit (`publish-release.ps1:113`), o nome do zip muda a cada commit (`:124`), a tag é `continuous-<branch>` (`release.yml:125`), o gatilho é cada push (`release.yml:19`) e `--clobber` só substitui arquivo de mesmo nome (`publish-release.ps1:194`).
- **[código]** `tools/build-icon.ps1` (V1, 116 linhas) reconstrói `assets/icon.ico` em vários tamanhos com `System.Drawing`. Não foi executado.
- **[código]** A UI da V2 tem `v1.0.0` escrito à mão (`ui/index.html:226`), enquanto o build já grava a versão no executável (`build-praxis.ps1:442`).
- **[código]** Assinatura na V2: release exige assinatura (`DISTRIBUTION.md:73-84`, `build-praxis.ps1:524`) com certificado autoassinado, que a própria doc diz servir para ambiente interno e não criar reputação no SmartScreen (`DISTRIBUTION.md:135`). Nada instala a confiança desse certificado nas máquinas. **[você, relato]** Aparece a tela de aplicativo suspeito, mas ela não impede o uso; na primeira abertura pela rede o Windows também mostra um aviso de segurança.

### 2.7 Documentação consultada
- **OnExit (v2, Context7):** o callback roda em `ExitApp`, no menu da bandeja e em logoff/shutdown; retorno diferente de zero impede a saída; não roda se o processo for morto à força.
- **WebView2 (Context7):** o processo do navegador sai quando todas as WebViews associadas fecham; a doc não cobre morte abrupta do host.
- **`FileGetVersion` (v2, Context7):** existe e devolve vazio se o arquivo não tiver versão.
- **`#Include` e ordem (v2, Context7):** o `#Include` faz o script se comportar como se o conteúdo do arquivo estivesse fisicamente naquela posição, e o script é carregado e executado de cima para baixo. Logo, atribuições de topo de arquivo executam na ordem do texto.
- **Inicialização de `static` (páginas oficiais v2 `Objects.htm` e `v2-changes.htm`):** variáveis estáticas locais de função são inicializadas quando a execução chega nelas. Variáveis estáticas de classe e classes aninhadas são inicializadas na ordem de definição, **exceto quando referenciadas antes**: a classe é inicializada na primeira referência (`__Init` e depois `static __New`) ou quando a execução chega à definição na partida, o que vier primeiro. Consequência: constante guardada como `static` de classe não depende da ordem de include (salvo referência circular), enquanto atribuição de topo de arquivo (`X := Y`) continua dependendo da ordem do texto. A decisão de constantes literais (seção 1.8) continua válida nos dois casos.
- **`Run` e `RunWait` (página oficial v2, achada por busca na web; o trecho do Context7 estava incompleto):** `Run Target, WorkingDir, Options, &OutputVarPID` e `ExitCode := RunWait(Target, WorkingDir, Options, &OutputVarPID)`. O `RunWait` aceita o PID, mas ele precisa ser lido em outra thread; senão, quando a linha seguinte executa, o processo já terminou e o PID é inválido.
- **`Catch` (página oficial v2 `Catch.htm`):** `Catch ErrorClass as OutputVar`. Aceita classe embutida (ex.: `TimeoutError`) ou definida pelo usuário (ex.: `MyCustomError`), mesmo que não derive de `Error`, e uma lista separada por vírgula. O nome da classe deve ser o nome completo exato, não uma expressão (o protótipo é resolvido no carregamento). `catch Any` pega tudo; sem classe, o padrão é `Error`. Vários `catch` em sequência são permitidos, e o que não casar sobe a pilha de chamadas. Erros de carregamento não podem ser capturados.
- **`Error` (página oficial v2 `Error.htm`):** `class Error extends Object`; `Error(Message, What, Extra)`; subclasses predefinidas, usadas como `throw ValueError(msg, "funcao", valor)`; propriedades `Message`, `What`, `Extra`, `File`, `Line` e `Stack`. A forma `class MinhaClasse extends Error` segue a sintaxe geral de classes (`class ClassName extends BaseClassName`, `Objects.htm`); a página de `Error` não traz exemplo dessa linha. **Validação só na documentação:** a IA não executa AutoHotkey no ambiente dela.

---

### 2.8 Estrutura (leitura do código)
- **[código]** Remessa Protocolo: 78 funções em 1661 linhas; mapa para a estrutura nova no anexo G (leitura por nome e pelo orquestrador; os corpos não foram abertos um a um).
- **[código]** A janela de impressão ("Relatório de Atendimentos da Remessa", `MV_WIN_CAPA_REMESSA`) é usada pelo Remessa (`ImprimirRelatorioAtendimentos`, `remessa_protocolo.ahk:1283`) e pelo Fechar XML (`FX_ImprimirRelatorioAtendimentos`, `fechar_xml.ahk:230`, mais `:369-377`); o Protocolar fecha relatórios de fundo (`PR_FecharRelatoriosDeFundo`, `protocolar.ahk:985`).
- **[código]** 34 das 71 constantes de `mv_session.ahk` são de uma tela só pelo nome (16 `MV_DATAS_*` e 18 `MV_XML_*`) e são usadas por Remessa e Fechar XML, não pelo Protocolar. `MV_NormalizarDataBr` e `MV_CompararDataTela` também.
- **[código]** O macro Remessa conhece janelas: fecha telas em `:226` e `:286`; o comentário de `:215-225` explica por que fecha a Baixa antes do FFCV (Ctrl+Q ambíguo; documento de causa raiz 04).
- **[código]** A V2 tem 44 funções `MV_` em `mv_session.ahk`: 10 de módulo/tela, 7 de janela, 2 de espera, 17 de controle, 2 de botão de modal, 2 de data, mais `MV_FormatDuration`, `MV_Abort` e duas de abertura (mortas).
- **[código]** O `.gitignore` da V2 ignora `.agents/` (junto com outros artefatos de IA), `dist/`, `build/`, `*.exe`, `*.xml` e `config.ini`. Portanto o registro em `.agents/knowledge` não vai para o Git hoje.
- **[código]** Build da V2: `build\generated` (manifesto de integridade e UI embutida) e `dist` (com `installer\` e `distribution\`, mais `Praxis-build-manifest.json`) (`build-praxis.ps1:68-75`).
- **[código]** `--integrity-check` é tratado em `main.ahk:93` (V2). A V1 tinha `cli-check.ahk` (22 linhas, só para modo de desenvolvimento, não distribuído).
- **[código]** `docs/` da V2: `DISTRIBUTION.md`, `EULA.md`, `NDA.md`, `PRIVACY_LGPD.md`, `THIRD_PARTY_NOTICES.md` e `analise-causa-raiz/` (7 arquivos). O documento 05 tem, na linha 136, dois números de 7 e 8 dígitos num exemplo de log (parecem conta e protocolo); o 04 tem handles de janela (técnicos). Não verifiquei se os números do 05 são reais.

- **[código]** `RP_FormatarAvisos` (`remessa_protocolo.ahk:314-319`) só monta linhas "conta — descrição" a partir da lista de avisos. Os três macros montam um texto final com marcação (`[[red]]` e, no Remessa, também `[[aviso]]`), e o Fechar XML ainda tem `FX_LogResumo` (`fechar_xml.ahk:779`): a formatação de avisos é repetida, não é de um macro só.
- **[código]** `MV_Abort` (`mv_session.ahk:495-500`) manda a mensagem de erro à UI, desliga `gRunning` e devolve `false`: o macro só para se cada chamador der `return` nele. São 58 chamadas de abort (42 no Remessa, 9 no Protocolar, 6 no Fechar XML, 1 em `mv_session.ahk`), e há `throw` só no Protocolar (3).
- **[código]** `RP_ConvenioMajoritario`, `RP_FiltrarContasPorConvenio` e `ContarContas` só são usadas no Remessa. `ParseProtocolos` (Remessa) tem equivalentes `ParseRemessas` no Protocolar e no Fechar XML (corpos não comparados).

---

## 3. Propostas da IA (não decididas)

- **[IA]** `base/execucao/erros.ahk`: duas classes, `ErroFatal` e `ParadaSolicitada`, ambas estendendo `Error` (`Message` para o texto, `What` para o lugar e `Extra` para um dado de apoio, como o título do modal inesperado). `ErroFatal` é lançada por `base/mv` e pelas partes; `ParadaSolicitada`, só por `VerificarParada()`. Capturadas no topo da infra (fatal vira `erro`, parada vira `parado`, qualquer outra exceção vira `erro` com o `Stack` no log) e, só para `ErroFatal`, por uma etapa opcional (vira item `aviso`). Nenhuma etapa captura `ParadaSolicitada`. As esperas devolvem verdadeiro ou falso; a parte decide se a falha é fatal. Substitui o `MV_Abort` e as 4 cópias de `Abort`.

---

## 4. Pendente

- **Roteiro visual** por fluxo de tela ou macro (anexo F): você o escreve ao escrever cada fluxo; a IA pede antes da rodada no MV.
- **Etapas opcionais**: decididas ao escrever cada fluxo de tela.
- **Build**: desenhar o ponto opcional para você informar a assinatura (certificado).
- **Proposta da seção 3** (`erros.ahk`): aprovar ou ajustar.
- **Exemplo mínimo no AutoHotkey v2** para `catch` por classe e para uma classe que estende `Error`: a documentação confirma o `Catch` por classe e a sintaxe geral de classes, mas a IA não executa AutoHotkey.

---

## Anexo A — Teste de fumaça da rede

Rodado numa máquina do setor, abrindo o `.exe` pelo atalho da rede. Resultado informado por você:
1. O Windows abre o `.exe` sem aviso de segurança? **Há aviso de segurança na primeira abertura.**
2. A UI aparece, ou o loader do WebView2 falha? **A UI aparece.**
3. A verificação de integridade passa? **Sim.**
4. `Documentos\Praxis` e `logs` são criadas, e o log é gravado? **Sim.** *(Observação: o log por macro é do desenho novo; a V2 não o grava. Confirmar o que exatamente foi observado.)*
5. Dois usuários abrem ao mesmo tempo, em máquinas diferentes? **Sim.**
6. Com o `.exe` aberto num PC, tentar extrair por cima do mesmo arquivo na rede: o Windows recusa? **Sim: o aviso ao setor é obrigatório, mas isso não é um problema.**

Também relatado: a tela de aplicativo suspeito aparece, mas não impede o uso.

---

## Anexo B — Instalador a remover do build

Confirmado por você: itens 1, 2, 4, 5, 6, 7 e 8; manter o 3.
1. `installer/Praxis.iss` (inclui a gravação do `config.ini`, `:100`).
2. `installer/assets/wizard-large.bmp` e `wizard-small.bmp`.
3. **Manter** `icon.ico` (também é o ícone do `.exe`); fica em `assets/`, com `tools/build-icon.ps1`.
4. `tools/build-praxis.ps1`: parâmetro `-InnoSetupPath` (`:31`), `Find-InnoSetupCompiler` (`:171`), chamada do `ISCC` (`:620`), manifesto do instalador (`:628-646`), mensagem final (`:680`).
5. Parâmetro `-SkipInstaller` (`:34`); reduzir a validação do ícone e dos assets do assistente (`:456-462`).
6. Release endurecido: `:469` e `:473`. A regra passa a exigir Git limpo, sem instalador; a assinatura passa a ser opcional (decisão sua).
7. Docs: `DISTRIBUTION.md` (33 menções, incluindo "build de teste sem instalador", linhas 61-71, e a regra da linha 108), `README.md` (`:22`, `:64-65`, `:157-164`), `AGENTS.md` (`:40`, `:88-104`) e `THIRD_PARTY_NOTICES.md:98`.
8. `config.ini`: `README.md:17,34,138-143,164`, `AGENTS.md:158,256,262`, `.gitignore:50`, `DISTRIBUTION.md:279`.
9. **Manter como opcional:** os parâmetros de assinatura do build (informar o certificado), que deixam de ser exigidos no release.

Consequência: o gate oficial do `AGENTS.md` (`-SkipInstaller`) muda para o build sem a flag; a definição do que é o gate fica com você.

---

## Anexo C — Contrato com a UI (nomes aprovados)

UI → AutoHotkey:

| Hoje | Novo |
|---|---|
| `ready` | `interface_pronta` |
| `run_script` `{scriptId, params}` | `executar_macro` `{macro_id, parametros}` |
| `stop_script` | `parar_macro` |

AutoHotkey → UI:

| Hoje | Novo |
|---|---|
| `app_ready` `{scripts}` | `catalogo` `{macros}` |
| (novo) | `estado` `{estado: ociosa, rodando ou parando}` |
| (novo) | `etapa` `{texto}` |
| `progress` `{value}` | `progresso` `{valor}` |
| `log` `{message}` | `registro` `{nivel: aviso ou erro, mensagem}` |
| `done`, `error`, `status` | `fim` `{categoria, resumo, itens}` |

- `fim.categoria`: `ok`, `ok_com_avisos`, `erro`, `parado`. Cada item: `nivel` (`informativo`, `aviso`, `exige_acao`), `rotulo`, `mensagem`.
- Catálogo: `params` → `parametros`, `label` → `rotulo`, `hint` → `dica`; `id`, `tipo`, `obrigatorio`, `opcoes` ficam.
- Saem: `shutdown_flush` e `shutdown_ack`.
- Impacto na UI da V1: cerca de 44 linhas de JavaScript citam nomes que mudam; sem mudança visual.

---

## Anexo D — Ordem de partida, passo a passo

1. **Integridade** (conferir os arquivos esperados): com o Praxis servido pela rede, arquivo alterado ou corrompido é risco real; se falhar, nada mais roda.
2. **`OnExit`**: daqui em diante pode existir arquivo de log, processo filho ou janela; registrado antes, alguém sempre limpa.
3. **Pastas `Documentos\Praxis` e `logs`**: criar se não existirem; falha ao criar `Documentos\Praxis` é falha de partida.
4. **Catálogo de macros**: montado antes da janela, porque a UI pede o catálogo na partida; manifesto incompleto ou id duplicado falha aqui, não na hora do clique.
5. **Dono do estado**: criado como "ociosa"; os tratadores da UI já dependem dele.
6. **Janela e WebView2**: a janela só aparece com o WebView2 pronto. *Não foi verificado se o WebView2 inicializa com a janela escondida; precisa de teste.*
7. **Handshake com a UI**: a UI avisa que está pronta (`interface_pronta`) e o AutoHotkey responde com o `catalogo`.

---

## Anexo E — `ahk_inventario.py`: o que é e onde ele ajuda

**O que é.** Um script de leitura só (não altera o projeto) que lê os `.ahk` e monta uma lista de todas as funções e constantes de topo: nome, parâmetros, um hash do corpo e o arquivo onde estão. Na V2: 218 funções e 187 constantes. Comandos:
- `snapshot <pastas> <arquivo-de-entrada> > lista.tsv`: gera a lista.
- `diff antes.tsv depois.tsv`: compara duas listas e aponta `MOVIDO` (mesmo nome e corpo, outro arquivo), `ALTERADO` (corpo ou parâmetros mudaram), `REMOVIDO`, `DUPLICIDADE` e `ADICIONADO`. Sai com erro se houver removido, alterado ou duplicado.
- `includes <arquivo-de-entrada>`: percorre os `#Include` a partir do arquivo de entrada e aponta include quebrado. Includes de `build\generated\...` não existem no código-fonte e só entram na contagem.

**Onde ele ajuda na reconstrução:**
1. **Entre dois passos do projeto novo** (novo contra novo): acusa função perdida, definida duas vezes ou alterada sem querer. É a função original do script.
2. **Include quebrado:** é o único dos três que dispensa comparação.
3. **Lista de cobertura da V2:** o `snapshot` da V2 é um inventário do que existe e pode servir de checklist do que já foi reescrito.

**Onde ele não ajuda, e o limite que mudou com a reescrita:** ele foi pensado para código movido sem edição. Comparar V2 contra o projeto novo não funciona direito, porque nomes passam para português e corpos são reescritos: o `diff` marca tudo como `REMOVIDO` e `ADICIONADO`. Demonstração na V2: renomear `MV_Abort` para `MV_Abortar`, com o corpo igual, aparece como um `REMOVIDO` e um `ADICIONADO`, não como `MOVIDO`. Para a cobertura V2 → novo seria preciso um mapa de nomes (nome antigo → nome novo), que o script não tem. Além disso: não vê métodos dentro de `class`, ignora chamadas soltas no topo do arquivo, e não prova que o comportamento foi preservado (só a rodada no MV prova). Ele continua sendo um check adicional ao gate oficial, não um substituto.

---

## Anexo F — "Roteiro visual de verificação"

**O que é.** É o texto, escrito por você, que diz como "certo" se parece quando um fluxo de tela ou macro roda no MV. A IA não vê o MV, então só você sabe o que a tela deve mostrar. Ele existe para o passo "rodada no MV" não depender do palpite de ninguém.

**Por que a IA não inventa o resultado esperado.** Se a IA escrevesse "o grid deve mostrar 10 linhas", poderia estar errada, e você aprovaria olhando para a coisa errada. Sem roteiro, o passo é relatado como "não verificado no MV", não como "validado".

**O que preencher, por fluxo de tela ou macro:**
- O que está sendo verificado.
- Entradas usadas na rodada (quais contas ou protocolos, de forma segura e reversível).
- O que deve aparecer na tela do MV ao final.
- O que deve aparecer na interface do Praxis (etapa, progresso, categoria do `fim`).
- Como desfazer a rodada.

**Exemplo de perguntas para o fluxo de tela da Baixa** (as respostas são suas): o grid termina com quantas linhas? O popup de fim aparece, ou a cópia termina por conta repetida? Depois do F10, o que muda na tela? A tela fecha sozinha? Como a baixa é desfeita? O que a UI deve mostrar no fim?

---

## Anexo G — Mapa do Remessa Protocolo na estrutura nova

Leitura por nome e pelo orquestrador (`RunRemessaProtocolo`, `:146`); os corpos não foram abertos um a um. As linhas são as de `scripts/remessa_protocolo.ahk` na V2. Total: 78 funções.

| Destino | Funções | Exemplos |
|---|---|---|
| `macros/remessa_protocolo` | 4 | orquestrador; regras: `RP_ConvenioMajoritario` (`:508`), `RP_FiltrarContasPorConvenio` (`:532`), `ContarContas` (`:1627`) |
| `telas/baixa_documentos` | 16 | fluxo: `ProcessarProtocolo` (`:341`); partes: `RP_SetProtocoloMovDocByClick` (`:369`), `RP_WaitMovDocFirstGridLineReady` (`:618`), `RP_ColetarLinhasMovDoc` (`:385`), `RP_FinalizarBaixaProtocolo` (`:574`), `RP_AbrirTelaBaixaMovDoc` (`:326`); 8 auxiliares (grid, esperas, popup da própria tela) |
| `telas/ffcv_remessa` | 7 + 19 | tela: `RP_AbrirManutencaoRemessaFFCV` (`:699`), `CarregarConvenioFFCV` (`:714`), `CriarNovaRemessa` (`:738`); popup de contas (dentro desta tela): `InserirContasNaRemessa` (`:762`), `EnviarConta` (`:1080`), `RP_WaitContaSubmitOutcome` (`:1120`) |
| `telas/ffcv_entrega` | 4 | `FinalizarComDatas` (`:1307`), `FinalizarSemDatas` (`:1279`), `RP_PreencherDatasEntregaPorTeclado` (`:1376`) |
| `telas/janela_impressao` | 1 | `ImprimirRelatorioAtendimentos` (`:1283`); hoje há outra cópia no Fechar XML |
| `telas/tiss_xml` | 6 | `GerarXML` (`:1414`), `RP_HandleXmlSaveModals` (`:1557`) |
| `base/mv` | 13 | cópia de texto (`RP_CopyFocusedNumericText`, `:1492`, repetida nos três macros), busca de controle (`RP_FindControlByClassPrefixAtPoint`, `:965`), reconhecimento de popup (`ClassificarErro`, `:1243`) |
| `base/utilitarios` | 3 | `RP_RecordTiming` (`:1634`), `RP_FormatTimingReport` (`:1641`) e, se equivalente aos de Protocolar e Fechar XML, `ParseProtocolos` (`:1617`) |
| `base/execucao` / `infra` | 5 | `Notify`, `Progress`, `Done`, `RP_Abort` (`:1650-1661`) viram `Registrar`, etapa, progresso e `fim`; `RP_FormatarAvisos` (`:314`) vira a formatação de itens do `registro.ahk` |

Soma: 4 + 16 + 26 (7 da tela e 19 do popup de contas) + 4 + 1 + 6 + 13 + 3 + 5 = 78.

---

## Anexo H — O que cada arquivo de `base/execucao` guarda (nomes de função provisórios)

- **`estado.ahk` — o dono do estado de execução.** Estados: ociosa, rodando e parando. Guarda o id do macro em execução, a pasta de trabalho (`Documentos\Praxis`) e os itens acumulados do resultado (com nível `informativo`, `aviso` ou `exige_acao`). Funções: `IniciarExecucao(id)` (recusa se já houver execução; hoje é o `gRunning` de `main.ahk:286`), `EstadoAtual()`, `PastaTrabalho()`, `AdicionarItem(nivel, rotulo, mensagem)`, `ItensAcumulados()`, `EncerrarExecucao()`. Avisa a UI das mudanças de estado pela função que a infra entregou. Substitui `gRunning` (3 significados, 9 escritas em 5 arquivos) e `gWorkDir`.
- **`registro.ahk` — tudo o que o app diz.** `Registrar(nivel, texto)` com os níveis `detalhe` (só arquivo), `etapa` (campo de etapa e arquivo), `aviso` e `erro` (UI e arquivo). Grava `Documentos\Praxis\logs\<id>.txt`: cria a pasta, recria o arquivo no início da execução, anexa linha a linha, ignora falha de gravação (`try`) e escreve a versão na primeira linha. Inclui `ReportarProgresso(valor)` (com o filtro de valor repetido que o `Progress` de `remessa_protocolo.ahk:1653-1660` já tem) e a formatação de um item em linha de texto.
- **`parada.ahk` — o pedido de parada.** `PedirParada()` (chamada quando a UI manda `parar_macro`; o estado vira parando), `ParadaPedida()` e `VerificarParada()`, que lança a exceção de parada se houver pedido. É chamada pelas esperas de `base/mv/esperas.ahk` (`MV_Poll`, `MV_PollMs`). Hoje só o Protocolar checa (`protocolar.ahk:1190-1208`).
- **`processos.ahk` — filhos e temporários.** `ExecutarFilho(comando, timeout)` (`Run` com `&PID` e `ProcessWaitClose`, guardando o PID), `EncerrarFilhos()` (usada pelo `OnExit`, por PID) e `RegistrarTemporario(caminho)` / `ApagarTemporarios()`. Hoje o OCR chama `powershell.exe` com arquivos em `%TEMP%` (`FFCV_ErrorTemplates.ahk:227-253`) e há um `certutil` (`main.ahk:199`).

