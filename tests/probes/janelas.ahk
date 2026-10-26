#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk

probe_marcador := A_Temp "\Praxis\janelas-" A_ScriptHwnd ".txt"
probe_pasta := A_Temp "\Praxis-janelas-" DllCall("GetCurrentProcessId") "-" A_TickCount
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
janelaTeste := Gui("+ToolWindow", "Praxis Probe Janelas")
janelaTeste.AddText(, "Janela sintetica para probe")

try {
    janelaTeste.Show("w240 h80")
    janela := "ahk_id " janelaTeste.Hwnd
    if !IniciarExecucao("janelas_probe")
        throw Error("Nao iniciou execucao de probe")
    IniciarRegistroNaPasta(probe_pasta)

    if TrazerAFrente("ahk_id 999999", 200)
        throw Error("TrazerAFrente devolveu verdadeiro para janela que nao existe")
    if !TrazerAFrente(janela, 1000)
        throw Error("TrazerAFrente nao ativou a janela sintetica")

    ; A area precisa nascer no canto do client, e nao na posicao da janela na
    ; tela. A janela do probe abre em x100 y150, entao um X ou Y diferente de
    ; zero seria a regiao deslocada.
    janelaPosicionada := Gui("+ToolWindow", "Praxis Probe Area")
    janelaPosicionada.AddText(, "Area")
    janelaPosicionada.Show("x100 y150 w300 h200")
    area := AreaCliente("ahk_id " janelaPosicionada.Hwnd)
    WinGetClientPos(&cx, &cy, &cw, &ch, "ahk_id " janelaPosicionada.Hwnd)
    if (area[1] != 0 || area[2] != 0)
        throw Error("Area do client deveria nascer em 0,0: " area[1] "," area[2])
    if (area[3] != cw || area[4] != ch)
        throw Error("Area do client nao mede a largura e a altura do client: "
            area[3] "x" area[4] " contra " cw "x" ch)
    if (cx = 0 && cy = 0)
        throw Error("Janela do probe nao foi posicionada; o teste da area nao provaria o deslocamento")
    janelaPosicionada.Destroy()

    assinatura := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])
    if (assinatura["hwnd"] != janelaTeste.Hwnd || assinatura["titulo"] != "Praxis Probe Janelas"
        || assinatura["controles"] < 1)
        throw Error("Assinatura da janela sintetica incorreta")
    if !AssinaturasIguais(assinatura, assinatura.Clone())
        throw Error("Assinaturas identicas foram consideradas diferentes")
    assinaturaAlterada := assinatura.Clone()
    assinaturaAlterada["titulo"] := "Outro titulo"
    if AssinaturasIguais(assinatura, assinaturaAlterada)
        throw Error("Assinaturas com titulo diferente foram consideradas iguais")

    ; TelaMudou e pura: compara Maps, sem janela.
    if (TelaMudou(Map("hwnd", 1, "titulo", "A", "classe", "B", "controles", 3)
        , Map("hwnd", 1, "titulo", "A", "classe", "B", "controles", 3)) != "nao")
        throw Error("TelaMudou disse que mudou com os quatro campos iguais")
    if (TelaMudou(Map("hwnd", 1, "titulo", "A", "classe", "B", "controles", 3)
        , Map("hwnd", 1, "titulo", "Outra", "classe", "B", "controles", 3)) != "sim")
        throw Error("TelaMudou nao viu titulo diferente")
    if (TelaMudou(Map("hwnd", 1, "titulo", "A"), Map("hwnd", 1, "titulo", "A")) != "indefinido")
        throw Error("TelaMudou respondeu sem controles em vez de indefinido")

    if !AguardarTelaEstavel(janela, Configuracao.EstabilidadeTelaMs, 1500)
        throw Error("Janela sintetica nao estabilizou")
    if !AguardarAssinatura(janela, assinatura, 500)
        throw Error("AguardarAssinatura recusou a assinatura atual")
    assinaturaAlterada["titulo"] := "Titulo que nao existe"
    if AguardarAssinatura(janela, assinaturaAlterada, 60)
        throw Error("AguardarAssinatura aceitou assinatura inexistente")

    pronta := EsperarTelaPronta(() => true, janela, Configuracao.EstabilidadeTelaMs, 1500)
    if (pronta != janelaTeste.Hwnd)
        throw Error("EsperarTelaPronta nao devolveu o hwnd da janela sintetica")
    conteudo := FileRead(CaminhoLogAtual(), "UTF-8")
    if !LinhaTecnica(conteudo, "tela", "desfecho=pronta.*hwnd=" janelaTeste.Hwnd ".*prova=assinatura")
        throw Error("Tela pronta nao gravou desfecho, prova e hwnd: " conteudo)
    nuncaChegaTentado := false
    try {
        EsperarTelaPronta(() => false, janela, Configuracao.EstabilidadeTelaMs, 300)
    } catch ErroFatal as erro {
        nuncaChegaTentado := true
        if (erro.What != "EsperarTelaPronta" || !InStr(erro.Message, "não apareceu"))
            throw Error("Tela que nunca chegou nao nomeou a causa: " erro.Message)
    }
    if !nuncaChegaTentado
        throw Error("EsperarTelaPronta aceitou tela que nunca chegou")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "tela", "desfecho=nao_apareceu")
        throw Error("Tela que nunca chegou nao gravou desfecho")
    sumiuTentado := false
    try {
        EsperarTelaPronta(() => true, "Titulo Que Nao Existe " A_ScriptHwnd
            , Configuracao.EstabilidadeTelaMs, 300)
    } catch ErroFatal as erro {
        sumiuTentado := true
        if (erro.What != "EsperarTelaPronta")
            throw Error("Janela sumida nao veio de EsperarTelaPronta")
    }
    if !sumiuTentado
        throw Error("EsperarTelaPronta aceitou janela que nao existe")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "tela", "desfecho=sumiu")
        throw Error("Tela que sumiu nao gravou desfecho")

    ; O foco recusado e fatal, e o prazo do foco e o do chamador: uma janela
    ; que nao pode ser ativada tem de ser dada como recusada no prazo que o
    ; chamador passou, e nao no prazo fixo do componente.
    ; Um HWND de controle serve de caso: ele existe (WinExist acha) e nao pode
    ; ser ativado, porque ativar exige janela de nivel superior.
    janelaSemFoco := Gui("+ToolWindow", "Praxis Probe Janela Sem Foco")
    controleSemFoco := janelaSemFoco.AddText(, "controle")
    janelaSemFoco.Show("w240 h80")
    idSemFoco := "ahk_id " controleSemFoco.Hwnd
    inicioFoco := A_TickCount
    focoRecusado := false
    try EsperarTelaPronta(() => true, idSemFoco, Configuracao.EstabilidadeTelaMs, 300)
    catch ErroFatal as erro {
        focoRecusado := true
        if (erro.What != "EsperarTelaPronta" || !InStr(erro.Message, "recusou o foco"))
            throw Error("Foco recusado nao nomeou a causa: " erro.Message)
    }
    if !focoRecusado
        throw Error("EsperarTelaPronta aceitou uma janela que nao pode receber o foco")
    decorridoFoco := (A_TickCount - inicioFoco) & 0xFFFFFFFF
    if (decorridoFoco > 5000)
        throw Error("O foco recusado demorou " decorridoFoco " ms; o prazo do foco e o do chamador")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "tela", "desfecho=foco_recusado")
        throw Error("Foco recusado nao gravou desfecho")
    janelaSemFoco.Destroy()

    ; Estabilidade impossivel: o titulo muda a cada 10 ms, entao a tela nunca
    ; fica com a mesma assinatura pelo prazo de estabilidade pedido.
    janelaInstavel := Gui("+ToolWindow", "Praxis Probe Instavel")
    janelaInstavel.AddText(, "instavel")
    janelaInstavel.Show("w240 h80")
    SetTimer(renomearInstavel := () => janelaInstavel.Title := "Instavel " A_TickCount, 10)
    instavelTentado := false
    try EsperarTelaPronta(() => true, "ahk_id " janelaInstavel.Hwnd, 500, 300)
    catch ErroFatal as erro {
        instavelTentado := true
        if (erro.What != "EsperarTelaPronta" || !InStr(erro.Message, "estabiliz"))
            throw Error("Estabilidade impossivel nao nomeou a causa: " erro.Message)
    }
    SetTimer(renomearInstavel, 0)
    if !instavelTentado
        throw Error("EsperarTelaPronta aceitou tela que nunca estabilizou")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "tela"
        , "desfecho=nao_estabilizou.*prova=assinatura")
        throw Error("Tela que nao estabilizou nao gravou desfecho e prova")
    janelaInstavel.Destroy()

    ; Janela de fora: fechou, medida por ausencia estavel; o titulo dela nao
    ; pode ocupar `titulo`, que e a identidade da janela do fluxo.
    janelaDeFora := Gui("+ToolWindow", "Praxis Probe Janela De Fora")
    janelaDeFora.AddText(, "de fora")
    janelaDeFora.Show("w240 h80")
    criterioFora := "ahk_id " janelaDeFora.Hwnd
    SetTimer(() => janelaDeFora.Destroy(), -50)
    EsperarTelaVoltar(janela, criterioFora, () => true, Configuracao.EstabilidadeTelaMs, 3000)
    conteudo := FileRead(CaminhoLogAtual(), "UTF-8")
    if !LinhaTecnica(conteudo, "janela_fora", "desfecho=fechou.*prova=assinatura")
        throw Error("Janela de fora que fechou nao gravou desfecho")

    janelaDeFora := Gui("+ToolWindow", "Praxis Probe Janela Presa")
    janelaDeFora.AddText(, "presa")
    janelaDeFora.Show("w240 h80")
    criterioFora := "ahk_id " janelaDeFora.Hwnd
    foraTentado := false
    try EsperarTelaVoltar(janela, criterioFora, () => true, Configuracao.EstabilidadeTelaMs, 300)
    catch ErroFatal as erro {
        foraTentado := true
        if (erro.What != "EsperarTelaVoltar")
            throw Error("Janela de fora presa nao veio de EsperarTelaVoltar")
    }
    if !foraTentado
        throw Error("EsperarTelaVoltar aceitou janela de fora que nao fechou")
    conteudo := FileRead(CaminhoLogAtual(), "UTF-8")
    if !LinhaTecnica(conteudo, "janela_fora"
        , "criterio=`"ahk_id.*desfecho=nao_fechou.*titulo_fora=`"Praxis Probe Janela Presa`"")
        throw Error("Janela de fora presa nao gravou criterio e titulo_fora")
    janelaDeFora.Destroy()

    FileAppend("OK: janelas`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    EncerrarExecucao("ociosa")
    janelaTeste.Destroy()
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: janelas")
ExitApp()

; Procura uma linha tecnica do tipo pedido e, dentro dela, o padrao. A ordem
; das chaves e a de percurso do Map, entao a asercao nunca compara a linha
; inteira: ela ancora no prefixo e procura os campos.
LinhaTecnica(conteudo, tipo, padrao) {
    return RegExMatch(conteudo, "m)^\[\d{2}:\d{2}:\d{2}\] MV: " tipo "\..*" padrao ".*$")
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: janelas`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
