#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk

probe_marcador := A_Temp "\Praxis\controles-" A_ScriptHwnd ".txt"
probe_pasta := A_Temp "\Praxis-controles-" DllCall("GetCurrentProcessId") "-" A_TickCount
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
probe_cliques := 0
probe_tentativas := 0
probe_execucao_iniciada := false
janelaParada := ""
clipboardSalvo := ClipboardAll()
modoMouseAnterior := CoordMode("Mouse", "Screen")
janelaTeste := Gui("+ToolWindow", "Praxis Probe Controles")
edicao := janelaTeste.AddEdit("x20 y20 w200 h24", "12345678")
editVazio := janelaTeste.AddEdit("x20 y85 w200 h10")
checkbox := janelaTeste.AddCheckbox("x20 y55", "Recebido")
botao := janelaTeste.AddButton("x150 y55 w70 h24", "OK")
botao.OnEvent("Click", RegistrarClique)

try {
    janelaTeste.Show("w240 h100")
    janela := "ahk_id " janelaTeste.Hwnd
    if !IniciarExecucao("controles_probe")
        throw Error("Nao iniciou execucao de probe")
    probe_execucao_iniciada := true
    IniciarRegistroNaPasta(probe_pasta)

    classeEdit := ControlGetClassNN(edicao.Hwnd)
    classeEditVazio := ControlGetClassNN(editVazio.Hwnd)
    classeCheckbox := ControlGetClassNN(checkbox.Hwnd)
    classeBotao := ControlGetClassNN(botao.Hwnd)
    if !EscreverTexto(janela, classeEdit, "87654321")
        throw Error("EscreverTexto nao confirmou o valor no Edit sintetico")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "texto"
        , "alvo=" classeEdit ".*prova=releitura.*tentativas=1.*valor=87654321")
        throw Error("Escrita nao gravou alvo, valor, prova e tentativas na linha tecnica")
    if (LerTexto(janela, classeEdit) != "87654321")
        throw Error("LerTexto devolveu valor incorreto")

    ; O sentinela de LerTexto: "" tanto para campo vazio quanto para leitura
    ; que falhou. Quem só compara aceita isso; quem decide "o campo esvaziou"
    ; precisa de CampoVazio, que separa os dois casos. Aqui o controle lido e
    ; um campo vazio de verdade, e um ClassNN que nao existe e a leitura que
    ; falha.
    if !CampoVazio(janela, classeEditVazio)
        throw Error("CampoVazio nao reconheceu o campo realmente vazio")
    if CampoVazio(janela, classeEdit)
        throw Error("CampoVazio declarou vazio um campo com texto")
    if CampoVazio(janela, "EditQueNaoExiste")
        throw Error("CampoVazio declarou vazio um controle que nao pode ser lido")
    if (LerTexto(janela, "EditQueNaoExiste") != "")
        throw Error("LerTexto deveria devolver o sentinela para controle inexistente")

    if (CheckboxHabilitado(janela, classeCheckbox) != 1 || LerCheckbox(janela, classeCheckbox) != 0)
        throw Error("Leitura inicial do checkbox sintetico incorreta")
    if !MarcarCheckbox(janela, classeCheckbox, true) || (LerCheckbox(janela, classeCheckbox) != 1)
        throw Error("MarcarCheckbox nao marcou o checkbox sintetico")
    if !MarcarCheckbox(janela, classeCheckbox, true) || (LerCheckbox(janela, classeCheckbox) != 1)
        throw Error("MarcarCheckbox alterou um checkbox que ja estava marcado")
    if !MarcarCheckbox(janela, classeCheckbox, false) || (LerCheckbox(janela, classeCheckbox) != 0)
        throw Error("MarcarCheckbox nao desmarcou o checkbox sintetico")
    if !MarcarCheckbox(janela, classeCheckbox, false) || (LerCheckbox(janela, classeCheckbox) != 0)
        throw Error("MarcarCheckbox alterou um checkbox que ja estava desmarcado")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "checkbox"
        , "alvo=" classeCheckbox ".*comando=ok.*tentativas=1")
        throw Error("Checkbox nao gravou alvo, comando e tentativas na linha tecnica")

    ; Retry: o MV engole ControlSetText e ControlSetChecked em silencio — o
    ; comando chega, o Forms ignora, e a tela não muda. AplicarEConferir tem de
    ; reaplicar enquanto a releitura não casar, e não apenas esperar o prazo
    ; olhando. Aqui as duas primeiras aplicações são engolidas de propósito.
    ; Contador em global e não em lambda: uma lambda não enxerga o global do
    ; topo sem declarar `global`, e o mesmo padrão já vale para probe_cliques.
    probe_tentativas := 0
    resultadoRetry := AplicarEConferir(
        () => RegistrarTentativa()
        , () => TentativasChegaram(3)
        , Configuracao.TimeoutControleMs)
    if !resultadoRetry["ok"]
        throw Error("AplicarEConferir desistiu sem reaplicar enquanto a releitura nao casava")
    if (probe_tentativas != 3)
        throw Error("AplicarEConferir aplicou " probe_tentativas " vezes depois de duas engolidas; esperava 3")
    ; O numero tambem tem de sair no retorno: e o unico dado que diz que o MV
    ; engoliu duas vezes, e sem ele a linha do log nao teria o que contar.
    if (resultadoRetry["tentativas"] != 3)
        throw Error("AplicarEConferir devolveu " resultadoRetry["tentativas"] " tentativas; esperava 3")

    ; E tem de desistir no prazo, não ficar tentando para sempre.
    inicioPrazo := A_TickCount
    resultadoPrazo := AplicarEConferir(() => true, () => false, 600)
    if resultadoPrazo["ok"]
        throw Error("AplicarEConferir aceitou uma releitura que nunca casa")
    if (resultadoPrazo["tentativas"] < 1)
        throw Error("AplicarEConferir desistiu sem contar nenhuma tentativa")
    if (A_TickCount - inicioPrazo < 600)
        throw Error("AplicarEConferir desistiu antes do prazo do chamador")

    atrasoControleProbeAnterior := SetControlDelay(7)
    try {
        if !ClicarBotao(janela, classeBotao)
            throw Error("ClicarBotao nao encontrou o botao sintetico")
        if (A_ControlDelay != 7)
            throw Error("ClicarBotao nao restaurou SetControlDelay depois do clique")
        if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "clique"
            , "alvo=" classeBotao ".*comando=ok.*foco=ok.*prova=nenhuma")
            throw Error("Clique nao gravou alvo, comando, foco e prova na linha tecnica")
        if ClicarBotao(janela, "ButtonQueNaoExiste")
            throw Error("ClicarBotao aceitou um controle inexistente")
        if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "clique"
            , "comando=falha.*motivo=comando_recusado")
            throw Error("Clique em controle inexistente nao gravou comando=falha nem motivo")
        if (A_ControlDelay != 7)
            throw Error("ClicarBotao nao restaurou SetControlDelay depois de falha")
    } finally {
        SetControlDelay(atrasoControleProbeAnterior)
    }
    if (probe_cliques != 1)
        throw Error("ClicarBotao nao acionou exatamente um evento Click")
    if (A_CoordModeMouse != "Screen")
        throw Error("ClicarBotao nao restaurou CoordMode Mouse")

    ; Rotulo e o alvo: o "&" do mnemonico pode vir ou nao, e a caixa nao altera
    ; o botao clicado.
    if !ClicarBotaoPorTexto(janela, "&OK")
        throw Error("ClicarBotaoPorTexto nao encontrou o botao pelo rotulo com &")
    if (probe_cliques != 2)
        throw Error("ClicarBotaoPorTexto nao acionou exatamente um evento Click")
    if !ClicarBotaoPorTexto(janela, "ok")
        throw Error("ClicarBotaoPorTexto recusou o rotulo sem & e em outra caixa")
    if (probe_cliques != 3)
        throw Error("ClicarBotaoPorTexto nao acionou o evento com o rotulo normalizado")
    if ClicarBotaoPorTexto(janela, "&Nao")
        throw Error("ClicarBotaoPorTexto nao deveria aceitar rotulo ausente")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "clique_texto"
        , "comando=falha.*motivo=botao_ausente")
        throw Error("Rotulo ausente nao gravou botao_ausente")
    if ClicarBotaoPorTexto("JanelaInexistenteDoProbe ahk_exe AutoHotkey64.exe", "OK")
        throw Error("ClicarBotaoPorTexto nao deveria aceitar janela inexistente")
    if (A_CoordModeMouse != "Screen")
        throw Error("ClicarBotaoPorTexto nao restaurou CoordMode Mouse")

    if EnviarAtalho("JanelaInexistenteDoProbe ahk_exe AutoHotkey64.exe", "{End}")
        throw Error("EnviarAtalho nao deveria aceitar janela inexistente")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "atalho"
        , "comando=falha.*foco=falha.*motivo=foco_recusado")
        throw Error("Atalho sem janela nao gravou foco_recusado")
    if EnviarTexto("JanelaInexistenteDoProbe ahk_exe AutoHotkey64.exe", "1")
        throw Error("EnviarTexto nao deveria aceitar janela inexistente")

    ; `TrazerAFrente` só reativa quando a janela não está na frente, e o guard
    ; mora nela (`janelas.ahk:6`), não em cada chamador. Isto mede custo, não
    ; resultado: `WinActivate` em janela já ativa custa ~106 ms e
    ; `AssentamentoTecla` custa 50, então dez atalhos na janela já ativa têm de
    ; sair perto de 500 ms. Com a reativação sempre, passam de 1500. Sem este
    ; teste a volta de `WinActivate` só apareceria como lentidão no roteiro.
    TrazerAFrente(janela, Configuracao.TimeoutControleMs)
    inicioAtalhos := A_TickCount
    Loop 10
        EnviarAtalho(janela, "{Right}")
    custoAtalhos := A_TickCount - inicioAtalhos
    if (custoAtalhos > 900)
        throw Error("Dez EnviarAtalho na janela ativa custaram " custoAtalhos
            " ms; ha reativacao indevida (10 x (106 de WinActivate + 50 de assentamento) = ~1560)")

    inicioColar := A_TickCount
    Loop 10
        ColarTexto(janela, "x")
    custoColar := A_TickCount - inicioColar
    if (custoColar > 900)
        throw Error("Dez ColarTexto na janela ativa custaram " custoColar
            " ms; ha reativacao indevida")
    if !EscreverTexto(janela, classeEdit, "87654321")
        throw Error("EscreverTexto nao repôs o Edit apos o teste de custo")

    ; O texto tem de chegar ao Edit da janela trazida para frente, e o atalho
    ; tem de chegar ao Edit depois que o foco mudou: o codigo do Edit vira a
    ; prova de que o envio foi para onde o componente disse.
    if !EscreverTexto(janela, classeEdit, "")
        throw Error("EscreverTexto nao limpou o Edit sintetico")
    WinActivate(janela)
    edicao.Focus()
    if !EnviarTexto(janela, "77")
        throw Error("EnviarTexto nao confirmou o envio na janela trazida para frente")
    if (LerTexto(janela, classeEdit) != "77")
        throw Error("EnviarTexto nao escreveu o texto no Edit sintetico")

    ; Texto literal: nenhum caractere pode virar tecla.
    if !EscreverTexto(janela, classeEdit, "")
        throw Error("EscreverTexto nao limpou o Edit sintetico")
    WinActivate(janela)
    edicao.Focus()
    if !EnviarTexto(janela, "A+B{C}")
        throw Error("EnviarTexto recusou texto literal")
    if (LerTexto(janela, classeEdit) != "A+B{C}")
        throw Error("EnviarTexto interpretou caractere do texto como tecla: " LerTexto(janela, classeEdit))

    ; O texto colado não tem endereço: entra no controle que estiver com foco.
    ; Com o foco no botão, nenhum Edit fica com o texto, e a função tem de dizer
    ; que não colou. Antes devolvia `true` desde que a janela tivesse vindo para
    ; frente, e a conta perdida passava batida — e ainda recebia um {Enter}.
    ; Este é o vermelho da mudança.
    botao.Focus()
    if EnviarTexto(janela, "99")
        throw Error("EnviarTexto disse que colou com o foco fora do campo")
    if (LerTexto(janela, classeEdit) = "99")
        throw Error("EnviarTexto colou no Edit enquanto o foco estava no botao")
    ; Sem `alvo`, porque `SendText` nao informa onde colou; o retry e a contagem
    ; sao o que a linha pode afirmar.
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "texto_foco"
        , "comando=falha.*motivo=leitura_nao_casou.*prova=releitura")
        throw Error("Foco fora do campo nao gravou leitura_nao_casou")

    if !EscreverTexto(janela, classeEdit, "77")
        throw Error("EscreverTexto nao repôs o Edit sintetico")
    WinActivate(janela)
    edicao.Focus()
    ; O cursor nasce no inicio depois do ControlSetText, entao o atalho vai
    ; para o fim antes de apagar: sem isso o teste mede onde o cursor estava.
    if !EnviarAtalho(janela, "{End}{Backspace}")
        throw Error("EnviarAtalho nao confirmou o envio na janela trazida para frente")
    if (LerTexto(janela, classeEdit) != "7")
        throw Error("EnviarAtalho nao mandou a tecla para o Edit sintetico")

    if !EscreverTexto(janela, classeEdit, "87654321")
        throw Error("EscreverTexto nao repôs o Edit sintetico para o teste seguinte")

    if (LerCampoPorClique(janela, 20, 20, valor => RegExMatch(valor, "^\d{8}$")) != "87654321")
        throw Error("LerCampoPorClique nao copiou o conteudo do Edit sintetico")
    if (A_CoordModeMouse != "Screen")
        throw Error("ClicarNaCelula nao restaurou CoordMode Mouse")

    ; O clipboard carrega formatos alem do texto. CopiarTextoSelecionado salvava
    ; so `A_Clipboard` no original e, ao restaurar, apagava o resto. Aqui o
    ; clipboard recebe um formato registrado de proposito: o texto tem de ser
    ; lido e o formato tem de continuar la depois da restauracao.
    formatoProbe := DllCall("RegisterClipboardFormat", "Str", "PraxisProbeFormato", "UInt")
    if !formatoProbe
        throw Error("RegisterClipboardFormat nao registrou o formato do probe")
    EscreverFormatoProbeNoClipboard(formatoProbe, "PraxisProbeFormato")
    if !DllCall("IsClipboardFormatAvailable", "UInt", formatoProbe)
        throw Error("O formato do probe nao chegou ao clipboard; o caso nao esta montado")

    if !EscreverTexto(janela, classeEdit, "87654321")
        throw Error("EscreverTexto nao repôs o Edit antes do teste de formato")
    WinActivate(janela)
    edicao.Focus()
    if (LerCampoPorClique(janela, 20, 20, valor => RegExMatch(valor, "^\d{8}$")) != "87654321")
        throw Error("LerCampoPorClique nao leu o texto com o clipboard de formato customizado")
    if !DllCall("IsClipboardFormatAvailable", "UInt", formatoProbe)
        throw Error("CopiarTextoSelecionado apagou o formato nao textual do clipboard")

    ; O `finally` tambem tem de restaurar quando a copia falha: sem selecao o
    ; `Send("^c")` nao poe texto e `ClipWait` devolve falso.
    edicao.Focus()
    Send("{Right}")
    if (CopiarTextoSelecionado(50) != "")
        throw Error("CopiarTextoSelecionado devolveu texto sem selecao no Edit")
    if !DllCall("IsClipboardFormatAvailable", "UInt", formatoProbe)
        throw Error("CopiarTextoSelecionado nao restaurou o formato customizado quando o ClipWait falhou")
    LimparFormatoProbe()
    A_Clipboard := clipboardSalvo

    ; `ClicarNaCelula` só reativa quando a janela não está na frente, e essa
    ; economia não pode virar "clicou mas a janela ficou atrás": o `Send` que
    ; vem logo depois em `LerCampoPorClique` depende do foco estar aqui. Com
    ; outra janela na frente, o clique tem de trazê-la de volta. Medido em
    ; 2026-10-16: quem traz é o próprio `ControlClick`, que move o cursor e
    ; gera um clique de mouse de verdade — o Windows ativa a janela que está
    ; sob o cursor, mesmo com a opção "NA".
    janelaRival := Gui("+ToolWindow", "Praxis Probe Janela Rival")
    janelaRival.Add("Edit")
    janelaRival.Show("w200 h80")
    WinActivate("ahk_id " janelaRival.Hwnd)
    if WinActive(janela)
        throw Error("A janela do probe nao saiu de frente; o caso nao esta montado")
    ClicarNaCelula(janela, 20, 20)
    if !WinActive(janela)
        throw Error("ClicarNaCelula clicou sem trazer a janela para frente")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "clique_celula"
        , "alvo=" (20 + MV_CELULA_OFFSET_X) "," (20 + MV_CELULA_OFFSET_Y) ".*comando=ok.*foco=ok")
        throw Error("Clique em celula nao gravou as coordenadas finais e o foco")
    janelaRival.Destroy()

    ; `AvancarGrid` da Baixa **não** usa mais `Send("{Down 4}")`: o popup de fim
    ; pode aparecer na primeira, na segunda ou na terceira linha, e num `Send`
    ; único as teclas restantes iriam para o popup em vez de para a grade. A
    ; afirmação de que a repetição funciona continua valendo para quem usa
    ; repetição de verdade — `InformarConvenio` manda `{Tab N}` — e um Edit
    ; multilinha é onde isso é verificável: o `{Down}` move o cursor de linha,
    ; então as duas rotas têm de terminar na mesma linha. Num `Gui` do
    ; AutoHotkey isso **não** prova nada sobre a grade do Forms, que segue sem
    ; prova: lá cada linha é um Edit separado.
    ; Janela própria: um Edit multilinha na janela do fixture faz o `SendText`
    ; literal do teste anterior falhar, porque `SendText` não manda quebra de
    ; linha como tecla.
    janelaLinhas := Gui("+ToolWindow", "Praxis Probe Repeticao de Tecla")
    campoLinhas := janelaLinhas.AddEdit("x10 y10 w120 h160 +0x4")
    campoLinhas.Value := "l1`nl2`nl3`nl4`nl5`nl6`nl7`nl8`nl9`nl10"
    janelaLinhas.Show("w150 h190")
    janelaLinhasId := "ahk_id " janelaLinhas.Hwnd
    TrazerAFrente(janelaLinhasId, Configuracao.TimeoutControleMs)
    campoLinhas.Focus()
    EnviarAtalho(janelaLinhasId, "{Ctrl down}{End}{Ctrl up}")
    EnviarAtalho(janelaLinhasId, "{Up 8}")
    EnviarAtalho(janelaLinhasId, "{Down 4}")
    porColada := LinhaDoCursor(janelaLinhasId, campoLinhas)
    EnviarAtalho(janelaLinhasId, "{Up 4}")
    EnviarAtalho(janelaLinhasId, "{Down}")
    EnviarAtalho(janelaLinhasId, "{Down}")
    EnviarAtalho(janelaLinhasId, "{Down}")
    EnviarAtalho(janelaLinhasId, "{Down}")
    porQuatroChamadas := LinhaDoCursor(janelaLinhasId, campoLinhas)
    janelaLinhas.Destroy()
    if (porColada != porQuatroChamadas)
        throw Error("`{Down 4}` num Send só não equivale a quatro chamadas: "
            porColada " contra " porQuatroChamadas)

    ; `ControlChooseString` lança para uma opção que o combo não tem, e casa sem
    ; diferenciar caixa — medido em 2026-10-16. A recusa já acontecia pelo
    ; comando, antes da verificação por dentro; esta é a garantia de que ela
    ; continua.
    comboOpcoes := janelaTeste.AddComboBox("x20 y130 w120", ["Alfa", "Beta"])
    janelaTeste.Show()
    TrazerAFrente(janela, Configuracao.TimeoutControleMs)
    classeCombo := ControlGetClassNN(comboOpcoes.Hwnd)
    if !EscolherOpcaoCombo(janela, classeCombo, "Alfa")
        throw Error("EscolherOpcaoCombo nao escolheu uma opcao que o combo tem")
    if (LerEscolhaCombo(janela, classeCombo) != "Alfa")
        throw Error("EscolherOpcaoCombo escolheu mas a releitura discorda: "
            LerEscolhaCombo(janela, classeCombo))
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "combo"
        , "alvo=" classeCombo ".*comando=ok.*prova=releitura.*valor=Alfa")
        throw Error("Combo nao gravou alvo, valor e prova na linha tecnica")

    ; Esta aqui é a que tem dente. Uma escolha recusada tem de custar **um**
    ; TimeoutControle: sobrou alguma espera de confirmação por fora — a que
    ; morava inline em SelecionarTipo — o prazo dobra e nada acusa. É o que
    ; pega o erro de consolidar em vez de apagar.
    inicioRecusa := A_TickCount
    if EscolherOpcaoCombo(janela, classeCombo, "OpcaoQueNaoExiste")
        throw Error("EscolherOpcaoCombo aceitou uma opcao que o combo nao tem")
    if (LerEscolhaCombo(janela, classeCombo) != "Alfa")
        throw Error("EscolherOpcaoCombo mexeu no combo ao recusar uma opcao inexistente")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "combo"
        , "comando=falha.*motivo=leitura_nao_casou")
        throw Error("Opcao inexistente no combo nao gravou leitura_nao_casou")
    custoRecusa := A_TickCount - inicioRecusa
    if (custoRecusa > Configuracao.TimeoutControleMs * 2)
        throw Error("Recusar uma opcao inexistente custou " custoRecusa " ms; ha espera de confirmacao fora de EscolherOpcaoCombo")

    janelaParada := Gui("+ToolWindow", "Praxis Probe Parada Durante Clique")
    janelaParada.Show("w120 h60")
    WinActivate("ahk_id " janelaParada.Hwnd)
    if WinActive(janela)
        throw Error("A janela do probe nao saiu de frente para testar a parada")
    if !MarcarParando()
        throw Error("Nao marcou a execucao como parando")
    paradaPropagada := false
    try {
        ClicarBotao(janela, classeBotao)
    } catch ParadaSolicitada as erro {
        paradaPropagada := true
        if (erro.What != "VerificarParada")
            throw Error("ClicarBotao propagou parada com What incorreto: " erro.What)
    }
    if !paradaPropagada
        throw Error("ClicarBotao engoliu ParadaSolicitada durante a ativacao da janela")
    if (probe_cliques != 3)
        throw Error("ClicarBotao acionou o botao depois do pedido de parada")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "clique", "comando=falha.*motivo=parada")
        throw Error("Parada durante o clique nao gravou motivo=parada")
    EncerrarExecucao("parado")
    probe_execucao_iniciada := false

    ; `FecharTelaDoMv` aciona a saída e só termina quando a janela volta à
    ; assinatura que tinha antes da navegação.
    camposAssinatura := ["hwnd", "classe", "titulo", "controles"]
    cliquesAntes := probe_cliques
    TrazerAFrente(janela, Configuracao.TimeoutControleMs)
    if !FecharTelaDoMv(janela, classeBotao, AssinaturaTela(janela, camposAssinatura)
        , "Tela do Probe", "PecaDoProbe")
        throw Error("FecharTelaDoMv nao confirmou o retorno da assinatura anterior")
    if (probe_cliques != cliquesAntes + 1)
        throw Error("FecharTelaDoMv nao acionou o botao de saida")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "fechamento"
        , "alvo=`"Tela do Probe`".*desfecho=voltou.*prova=assinatura")
        throw Error("Fechamento nao gravou alvo, desfecho e prova")

    ; Agora a janela que **nao** volta: o titulo muda antes da chamada e o botão
    ; não o devolve. É o que acontece com o popup que engole o clique, ou com o
    ; atalho que o MV ignora. A conferência tem de reprovar depois do prazo
    ; inteiro, com a mensagem composta e o `What` da peça.
    ; Este é o vermelho da conferência de retorno: sem este bloco, remover
    ; `AguardarAssinatura` do helper deixa os 8 probes verdes.
    assinaturaPerdida := AssinaturaTela(janela, camposAssinatura)
    janelaTeste.Title := "Praxis Probe Controles fora da tela"
    inicioRetorno := A_TickCount
    retornoCapturado := false
    try {
        FecharTelaDoMv(janela, classeBotao, assinaturaPerdida, "Tela do Probe", "PecaDoProbe")
    } catch ErroFatal as erro {
        retornoCapturado := true
        if (erro.What != "PecaDoProbe")
            throw Error("FecharTelaDoMv lancou com What incorreto: " erro.What)
        if !InStr(erro.Message, "Tela do Probe") || !InStr(erro.Message, "não voltou ao estado anterior")
            throw Error("FecharTelaDoMv nao nomeou a tela nem a falha de retorno: " erro.Message)
        if !InStr(erro.Message, (Configuracao.TimeoutTelaMs / 1000) "s")
            throw Error("FecharTelaDoMv nao traz o prazo na mensagem: " erro.Message)
    }
    if !retornoCapturado
        throw Error("FecharTelaDoMv aceitou uma janela que nao voltou a assinatura anterior")
    if (A_TickCount - inicioRetorno < Configuracao.TimeoutTelaMs)
        throw Error("FecharTelaDoMv reprovou antes do prazo do chamador")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "fechamento"
        , "desfecho=nao_voltou.*prova=assinatura")
        throw Error("Fechamento sem retorno nao gravou nao_voltou")

    FileAppend("OK: controles`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    A_Clipboard := clipboardSalvo
    CoordMode("Mouse", modoMouseAnterior)
    if probe_execucao_iniciada
        EncerrarExecucao("ociosa")
    if IsObject(janelaParada)
        janelaParada.Destroy()
    janelaTeste.Destroy()
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: controles")
ExitApp()

; Procura uma linha tecnica do tipo pedido e, dentro dela, o padrao. A ordem
; das chaves e a de percurso do Map, entao a asercao ancora no prefixo e
; procura os campos, nunca compara a linha inteira.
LinhaTecnica(conteudo, tipo, padrao) {
    return RegExMatch(conteudo, "m)^\[\d{2}:\d{2}:\d{2}\] MV: " tipo "\..*" padrao ".*$")
}

EscreverFormatoProbeNoClipboard(formato, texto) {
    if !AbrirClipboardProbe()
        throw Error("OpenClipboard recusou antes de gravar o formato do probe")
    try {
        if !DllCall("EmptyClipboard")
            throw Error("EmptyClipboard recusou na gravacao do formato do probe")
        tamanho := (StrLen(texto) + 1) * 2
        memoria := DllCall("GlobalAlloc", "UInt", 0x0042, "UPtr", tamanho, "UPtr")
        if !memoria
            throw Error("GlobalAlloc recusou o bloco do formato do probe")
        ; O HGLOBAL e um handle, nao um ponteiro: escrever no valor devolvido
        ; por GlobalAlloc corrompe memoria e faz o SetClipboardData recusar com
        ; ERROR_INVALID_HANDLE. O endereco vem do GlobalLock.
        ponteiro := DllCall("GlobalLock", "UPtr", memoria, "UPtr")
        if !ponteiro
            throw Error("GlobalLock recusou o bloco do formato do probe")
        StrPut(texto, ponteiro, "UTF-16")
        DllCall("GlobalUnlock", "UPtr", memoria)
        if !DllCall("SetClipboardData", "UInt", formato, "UPtr", memoria, "UPtr")
            throw Error("SetClipboardData recusou o formato do probe (erro " A_LastError ")")
        ; SetClipboardData assume a posse do bloco; liberar aqui o invalidaria.
    } finally {
        DllCall("CloseClipboard")
    }
}

LimparFormatoProbe() {
    if !AbrirClipboardProbe()
        throw Error("OpenClipboard recusou na limpeza do formato do probe")
    try {
        if !DllCall("EmptyClipboard")
            throw Error("EmptyClipboard recusou na limpeza do formato do probe")
    } finally {
        DllCall("CloseClipboard")
    }
}

AbrirClipboardProbe() {
    ; Com OpenClipboard(0) o dono do clipboard vira NULL, e SetClipboardData
    ; recusa com ERROR_INVALID_HANDLE. A janela do script e um dono valido.
    Loop 20 {
        if DllCall("OpenClipboard", "Ptr", A_ScriptHwnd)
            return true
        Sleep(50)
    }
    return false
}

RegistrarClique(controle, *) {
    global probe_cliques
    probe_cliques += 1
}

RegistrarTentativa() {
    global probe_tentativas
    probe_tentativas += 1
}

TentativasChegaram(n) {
    global probe_tentativas
    return probe_tentativas >= n
}

; `EditGetCurrentLine` é a função da v2 que devolve a linha do cursor.
; `EditGetCurrentLineCol` e `A_Caret` **não existem** no 2.0.30: usá-las abre o
; diálogo de `#Warn` na carga, e o diálogo rouba o foco do probe inteiro — o que
; appeared as falha em `ClicarBotaoPorTexto`, longe do ponto do erro.
LinhaDoCursor(janela, controle) {
    return EditGetCurrentLine(controle, janela)
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: controles`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}