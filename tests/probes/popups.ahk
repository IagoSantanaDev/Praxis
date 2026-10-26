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
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
probe_modal := ""

try {
    if ModalAberto() || !FecharModal(50)
        throw Error("FecharModal deveria aceitar quando nenhum Forms esta aberto")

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
    MV_MODAL_BOTAO_OK := "OK"
    if !FecharModal(800)
        throw Error("FecharModal nao fechou modal por Button1")
    if ModalAberto()
        throw Error("Modal permaneceu aberto depois do clique")

    FileAppend("OK: popups`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if IsObject(probe_modal)
        probe_modal.Destroy()
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: popups")
ExitApp()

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