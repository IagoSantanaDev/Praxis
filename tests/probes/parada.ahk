#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\parada.ahk

probe_marcador := A_Temp "\Praxis\parada-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if ParadaPedida()
        throw Error("Estado ocioso nao deveria indicar parada")
    VerificarParada()
    if MarcarParando()
        throw Error("Pedido em estado ocioso deveria ser recusado")

    if !IniciarExecucao("parada_probe")
        throw Error("Nao iniciou execucao de probe")
    if ParadaPedida()
        throw Error("Estado rodando nao deveria indicar parada")
    VerificarParada()
    if !MarcarParando()
        throw Error("Pedido durante execucao deveria ser aceito")
    if !ParadaPedida()
        throw Error("Estado parando deveria indicar pedido")
    if MarcarParando()
        throw Error("Pedido repetido deveria ser recusado")

    excecao_capturada := false
    try {
        VerificarParada()
    } catch ParadaSolicitada as erro {
        excecao_capturada := true
        if (erro.Message != "Parada solicitada.")
            throw Error("Mensagem da excecao de parada incorreta")
        if (erro.What != "VerificarParada")
            throw Error("What da excecao de parada incorreto")
        if (erro.Extra != "")
            throw Error("Extra da excecao de parada deveria ser vazio")
    }
    if !excecao_capturada
        throw Error("VerificarParada nao lancou ParadaSolicitada")

    EncerrarExecucao("parado")
    if ParadaPedida()
        throw Error("Estado parado nao deveria manter pedido ativo")
    VerificarParada()
    if MarcarParando()
        throw Error("Pedido em estado parado deveria ser recusado")

    if !IniciarExecucao("parada_probe_erro")
        throw Error("Nao iniciou execucao apos estado parado")
    EncerrarExecucao("erro")
    if ParadaPedida()
        throw Error("Estado erro nao deveria indicar parada")
    VerificarParada()
    if MarcarParando()
        throw Error("Pedido em estado erro deveria ser recusado")

    FileAppend("OK: parada`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: parada")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: parada`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
