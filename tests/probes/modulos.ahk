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
#Include ..\..\lib\base\mv\modulos.ahk

probe_marcador := A_Temp "\Praxis\modulos-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
janelaTeste := Gui("+ToolWindow", "MOV DOC Sintetico")
janelaTeste.AddText(, "Janela sintetica para probe")

try {
    janelaTeste.Show("w240 h80")
    hwnd := janelaTeste.Hwnd
    janela := GarantirModulo("ahk_id " hwnd, "MOV DOC de teste"
        , Configuracao.EstabilidadeTelaMs, 1000)
    if (WinGetID(janela) != hwnd || !WinActive(janela))
        throw Error("GarantirModulo nao devolveu/ativou a janela encontrada")

    ausenteCapturado := false
    try {
        GarantirModulo("ahk_id 0", "MOV DOC de teste", 50, 100)
    } catch ErroFatal as erro {
        ausenteCapturado := true
        if !InStr(erro.Message, "não está aberto")
            throw Error("Mensagem de modulo ausente incorreta")
    }
    if !ausenteCapturado
        throw Error("GarantirModulo aceitou janela ausente")

    FileAppend("OK: modulos`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    janelaTeste.Destroy()
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: modulos")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: modulos`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}