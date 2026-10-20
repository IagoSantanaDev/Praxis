#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova o que da para probar sem MV: o contrato do valor de Quant. Copias e a
; decisao de pular a escrita. A escrita em si depende da tela real do MV e
; fica para tests/probes/impressao_envio_mv.ahk.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\diario.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\telas\janela_impressao\constantes.ahk
#Include ..\..\lib\telas\janela_impressao\auxiliares.ahk
#Include ..\..\lib\telas\janela_impressao\partes.ahk
#Include ..\..\lib\telas\janela_impressao\fluxo.ahk

probe_marcador := A_Temp "\Praxis\impressao_envio-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    for valor in ["", "0", "1", "2", "12"]
        if !ValidarQuantidadeCopias(valor)
            throw Error("Quantidade de copias valida foi recusada: " valor)

    for valor in ["a", "1a", " ", "1,0", "-1", "1.0"]
        if !ValidarQuantidadeCopiasAceitaRecusado(valor)
            throw Error("Quantidade de copias invalida foi aceita: " valor)

    for valor in [1, 2, 1.0, ["1"]]
        if !ValidarQuantidadeCopiasAceitaRecusado(valor)
            throw Error("Quantidade de copias nao textual foi aceita: " DescreverValorRecusado(valor))

    if !CopiasJaPreenchidas("") || !CopiasJaPreenchidas(IMPRESSAO_COPIAS_NA_TELA)
        throw Error("Vazio e o valor que ja vem na tela deveriam pular a escrita")
    if CopiasJaPreenchidas("1")
        throw Error("Valor diferente do que ja vem na tela nao deveria pular a escrita")

    ; O caminho de pular nao pode tocar no MV: a tela nao existe nesta maquina,
    ; e mesmo assim precisa devolver verdadeiro.
    if !DefinirQuantidadeCopias("ahk_id 0", "")
        throw Error("DefinirQuantidadeCopias deveria aceitar valor vazio sem tocar na tela")
    if !DefinirQuantidadeCopias("ahk_id 0", IMPRESSAO_COPIAS_NA_TELA)
        throw Error("DefinirQuantidadeCopias deveria aceitar o valor que ja vem na tela")

    telaAusenteCapturada := false
    try {
        GarantirJanelaRelatorio(IMPRESSAO_JANELA_ENVIO, IMPRESSAO_TITULO_ENVIO)
    } catch ErroFatal as erro {
        telaAusenteCapturada := true
        if (erro.What != "GarantirJanelaRelatorio")
            throw Error("Tela de envio ausente nao identificou GarantirJanelaRelatorio")
        if !InStr(erro.Message, IMPRESSAO_TITULO_ENVIO)
            throw Error("Falha da tela de envio nao nomeia o relatorio: " erro.Message)
    }
    if !telaAusenteCapturada
        throw Error("GarantirJanelaRelatorio aceitou a tela de registro de envio ausente")

    FileAppend("OK: impressao_envio`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: impressao_envio")
ExitApp()

; Devolve verdadeiro quando ValidarQuantidadeCopias recusou o valor, para o
; probe ler a recusa pelo mesmo caminho que o fluxo usa.
ValidarQuantidadeCopiasAceitaRecusado(valor) {
    try {
        ValidarQuantidadeCopias(valor)
        return false
    } catch ErroFatal {
        return true
    }
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: impressao_envio`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}