#Requires AutoHotkey v2.0
#SingleInstance Off

#Include ..\..\lib\base\configuracao.ahk

probe_marcador := A_Temp "\Praxis\configuracao-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if (Configuracao.PastaTrabalho != A_MyDocuments "\" "Praxis")
        throw Error("Configuracao.PastaTrabalho nao resolve para a pasta de trabalho sob Documentos")
    FileAppend("OK: configuracao`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: configuracao")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: configuracao`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
