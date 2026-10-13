#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\esperas.ahk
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
    if !WinWait("ProbeJanelaImpressao ahk_pid " pid, , 10)
        throw Error("O processo sintetico nao abriu a janela esperada")

    if !EncerrarProcessoDaJanela("ProbeJanelaImpressao ahk_pid " pid)
        throw Error("EncerrarProcessoDaJanela nao encerrou a janela localizada")
    if ProcessExist(pid)
        throw Error("O processo continua vivo apos EncerrarProcessoDaJanela")

    if !AguardarProcessoEncerrar(pid)
        throw Error("AguardarProcessoEncerrar deveria confirmar processo ja encerrado")

    Run(A_AhkPath " " filho, , "Hide", &pidLento)
    if !WinWait("ProbeJanelaImpressao ahk_pid " pidLento, , 10)
        throw Error("O segundo processo sintetico nao abriu a janela esperada")
    ProcessClose(pidLento)
    AguardarProcessoEncerrar(pidLento)
    if ProcessExist(pidLento)
        throw Error("AguardarProcessoEncerrar devolveu com o processo vivo")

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
        , 'SetTimer((*) => ExitApp(), 30000)'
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