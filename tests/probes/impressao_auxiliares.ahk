#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\telas\janela_impressao\constantes.ahk
#Include ..\..\lib\telas\janela_impressao\auxiliares.ahk

probe_marcador := A_Temp "\Praxis\impressao_auxiliares-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

filho := A_Temp "\Praxis\impressao_filho-" A_ScriptHwnd ".ahk"
EscreverFilhoSintetico(filho)

try {
    if EncerrarProcessoDaJanela("JanelaInexistenteDoProbe ahk_exe AutoHotkey64.exe")
        throw Error("EncerrarProcessoDaJanela nao deveria aceitar janela inexistente")

    Run(A_AhkPath " " filho, , "Hide", &pid)
    hwnd := WinWait("ProbeJanelaImpressao ahk_pid " pid, , 10)
    if !hwnd
        throw Error("O processo sintetico nao abriu a janela esperada")

    if !EncerrarProcessoDaJanela("ProbeJanelaImpressao ahk_pid " pid)
        throw Error("EncerrarProcessoDaJanela nao encerrou a janela localizada")
    if ProcessExist(pid)
        throw Error("O processo continua vivo apos EncerrarProcessoDaJanela")

    criterio := "ProbeJanelaImpressao ahk_pid " pid
    AguardarAusenciaEstavel(() => WinExist(criterio), Configuracao.AusenciaEstavelMs)
    if WinExist("ahk_id " hwnd)
        throw Error("AguardarAusenciaEstavel devolveu com a janela aberta")

    Run(A_AhkPath " " filho, , "Hide", &pidLento)
    hwndLento := WinWait("ProbeJanelaImpressao ahk_pid " pidLento, , 10)
    if !hwndLento
        throw Error("O segundo processo sintetico nao abriu a janela esperada")
    criterioLento := "ProbeJanelaImpressao ahk_pid " pidLento
    inicioEspera := A_TickCount
    AguardarAusenciaEstavel(() => WinExist(criterioLento), Configuracao.AusenciaEstavelMs)
    duracaoEspera := A_TickCount - inicioEspera
    ; O filho sintetico some de vez so em 1500 ms: devolver antes disso significa
    ; ter aceitado o sumico transitorio de 100 ms (400 a 500 ms), que e menor que
    ; a janela de estabilidade de 200 ms e por isso nao pode contar como ausencia.
    if (duracaoEspera < 1500)
        throw Error("A espera aceitou o desaparecimento transitorio, antes do reaparecimento da janela")
    if WinExist(criterioLento)
        throw Error("AguardarAusenciaEstavel devolveu com a janela de andamento presente")
    if !ProcessExist(pidLento)
        throw Error("O processo sintetico deveria continuar vivo apos a janela fechar")
    ProcessClose(pidLento)
    if !Aguardar(() => !ProcessExist(pidLento), Configuracao.TimeoutControleMs)
        throw Error("O processo sintetico nao encerrou apos ProcessClose")

    FileAppend("OK: impressao_auxiliares`n", probe_marcador, "UTF-8")
    if FileExist(filho)
        FileDelete(filho)
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: impressao_auxiliares")
ExitApp()

EscreverFilhoSintetico(caminho) {
    linhas := [
        '(g := Gui("+AlwaysOnTop", "ProbeJanelaImpressao"))'
        , 'g.Add("Text", , "filho")'
        , 'g.Show()'
        , 'SetTimer((*) => g.Destroy(), -400)'
        , 'SetTimer(CriarJanela, -500)'
        , 'SetTimer((*) => g.Destroy(), -1500)'
        , 'SetTimer((*) => ExitApp(), 30000)'
        , 'CriarJanela() {'
        , '    global g'
        , '    g := Gui("+AlwaysOnTop", "ProbeJanelaImpressao")'
        , '    g.Add("Text", , "filho")'
        , '    g.Show()'
        , '}'
    ]
    texto := ""
    for linha in linhas
        texto .= linha "`n"
    arquivo := FileOpen(caminho, "w", "UTF-8")
    arquivo.Write(texto)
    arquivo.Close()
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: impressao_auxiliares`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
