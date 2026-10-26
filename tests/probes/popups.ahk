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
#Include ..\..\lib\base\mv\popups.ahk

probe_marcador := A_Temp "\Praxis\popups-" A_ScriptHwnd ".txt"
probe_pasta := A_Temp "\Praxis-popups-" DllCall("GetCurrentProcessId") "-" A_TickCount
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
probe_modal := ""

try {
    if !IniciarExecucao("popups_probe")
        throw Error("Nao iniciou execucao de probe")
    IniciarRegistroNaPasta(probe_pasta)
    if ModalAberto() || !FecharModal(50)
        throw Error("FecharModal deveria aceitar quando nenhum Forms esta aberto")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "modal"
        , "desfecho=ja_fechado.*prova=nenhuma")
        throw Error("Modal ja fechado nao gravou desfecho=ja_fechado")

    probe_modal := Gui("+ToolWindow", "Forms Sintetico")
    botao := probe_modal.AddButton("x20 y20 w80 h24", "OK")
    botao.OnEvent("Click", DestruirModalProbe)
    probe_modal.Show("w140 h70")
    hwndModal := probe_modal.Hwnd
    MV_MODAL_FORMS := "ahk_id " hwndModal

    if !ModalAberto()
        throw Error("ModalAberto nao encontrou janela sintetica")
    MV_MODAL_BOTAO_OK := "ZZZ"
    if FecharModal(400)
        throw Error("FecharModal deveria falhar quando Button1 esta ausente")
    if !ModalAberto()
        throw Error("Falha de clique deveria deixar modal aberto")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "modal"
        , "desfecho=botao_recusado.*prova=nenhuma")
        throw Error("Clique recusado no modal nao gravou desfecho=botao_recusado")
    MV_MODAL_BOTAO_OK := "OK"
    if !FecharModal(800)
        throw Error("FecharModal nao fechou modal por Button1")
    if ModalAberto()
        throw Error("Modal permaneceu aberto depois do clique")
    if !LinhaTecnica(FileRead(CaminhoLogAtual(), "UTF-8"), "modal"
        , "desfecho=fechou.*prova=releitura")
        throw Error("Modal fechado nao gravou desfecho=fechou")

    FileAppend("OK: popups`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao("ociosa")
    if IsObject(probe_modal)
        probe_modal.Destroy()
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: popups")
ExitApp()

; Procura uma linha tecnica do tipo pedido e, dentro dela, o padrao. A ordem
; das chaves e a de percurso do Map, entao a asercao ancora no prefixo e
; procura os campos, nunca compara a linha inteira.
LinhaTecnica(conteudo, tipo, padrao) {
    return RegExMatch(conteudo, "m)^\[\d{2}:\d{2}:\d{2}\] MV: " tipo "\..*" padrao ".*$")
}

DestruirModalProbe(controle, *) {
    global probe_modal
    probe_modal.Destroy()
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: popups`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}