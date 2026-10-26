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
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
janelaTeste := Gui("+ToolWindow", "Praxis Probe Janelas")
janelaTeste.AddText(, "Janela sintetica para probe")

try {
    janelaTeste.Show("w240 h80")
    janela := "ahk_id " janelaTeste.Hwnd
    if !IniciarExecucao("janelas_probe")
        throw Error("Nao iniciou execucao de probe")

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
    janelaSemFoco.Destroy()

    FileAppend("OK: janelas`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    EncerrarExecucao("ociosa")
    janelaTeste.Destroy()
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: janelas")
ExitApp()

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
