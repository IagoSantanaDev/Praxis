#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\esperas.ahk

probe_marcador := A_Temp "\Praxis\esperas-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if !IniciarExecucao("esperas_probe")
        throw Error("Nao iniciou execucao de probe")

    chamadas := [0]
    if !Aguardar(() => (chamadas[1] += 1) = 3, 1000, 1)
        throw Error("Aguardar nao retornou verdadeiro quando condicao satisfeita")
    if (chamadas[1] != 3)
        throw Error("Aguardar nao parou na primeira condicao verdadeira")

    inicio := A_TickCount
    if Aguardar(() => false, 60, 10)
        throw Error("Aguardar retornou verdadeiro apos timeout")
    if (A_TickCount - inicio < 50)
        throw Error("Aguardar encerrou antes do timeout")

    chamadas := [0]
    if !Aguardar(() => (chamadas[1] += 1) = 1, 0, 1)
        throw Error("Aguardar nao avaliou condicao uma vez com timeout zero")

    if !MarcarParando()
        throw Error("Nao marcou parada no probe")
    chamadaAposParada := [false]
    paradaCapturada := false
    try {
        Aguardar(() => (chamadaAposParada[1] := true), 100, 1)
    } catch ParadaSolicitada {
        paradaCapturada := true
    }
    if !paradaCapturada
        throw Error("Aguardar nao propagou ParadaSolicitada")
    if chamadaAposParada[1]
        throw Error("Aguardar avaliou condicao depois da parada")

    EncerrarExecucao("parado")
    FileAppend("OK: esperas`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: esperas")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: esperas`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}