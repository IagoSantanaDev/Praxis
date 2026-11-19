#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova o contrato da entrada sem MV: quem valida antes de tocar no MV, quem
; para no modulo ausente e o que a entrada devolve. O caminho com a tela real
; depende do MV e fica para a rodada com roteiro visual.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\telas\tiss_xml\constantes.ahk
#Include ..\..\lib\telas\tiss_xml\auxiliares.ahk
#Include ..\..\lib\telas\tiss_xml\partes.ahk
#Include ..\..\lib\telas\tiss_xml\fluxo.ahk

probe_marcador := A_Temp "\Praxis\tiss_fluxo-" A_ScriptHwnd ".txt"
OnError(GravarFalhaProbe)
DirCreate(A_Temp "\Praxis")
falhou := false

try {
    if !IniciarExecucao("tiss_fluxo")
        throw Error("Nao iniciou execucao de probe")

    ; A remessa e recusada antes do FFCV: se a entrada esperasse o modulo, uma
    ; remessa errada so apareceria depois da espera, com o MV ja aberto.
    casosRecusados := [
        ["remessa vazia", () => GerarXmlTiss(""), "CaminhoXml"],
        ["remessa com letra", () => GerarXmlTiss("516a37"), "CaminhoXml"],
        ["remessa com virgula", () => GerarXmlTiss("516837,516838"), "CaminhoXml"],
        ["remessa com espaco", () => GerarXmlTiss("516837 "), "CaminhoXml"],
        ["remessa nao textual", () => GerarXmlTiss(516837), "CaminhoXml"],
        ["cancelamento com remessa vazia", () => ConsultarCancelarXmlTiss(""),
            "ConsultarCancelarXmlTiss"],
        ["cancelamento com remessa nao textual", () => ConsultarCancelarXmlTiss(516837),
            "ConsultarCancelarXmlTiss"],
        ["opcao de cancelamento nao booleana",
            () => ConsultarCancelarXmlTiss("516837", "sim"), "ConsultarCancelarXmlTiss"]
    ]
    for caso in casosRecusados {
        recitou := false
        try caso[2]()
        catch ValueError as erro {
            recitou := true
            if (erro.What != caso[3])
                throw Error(caso[1] " foi recusada fora da validacao: " erro.What)
        }
        if !recitou
            throw Error("Entrada aceitou o caso invalido: " caso[1])
    }

    ; Com remessa valida e sem FFCV na maquina, a entrada para no modulo. O
    ; ErroFatal nomeia o modulo, e nao a tela nem o popup.
    moduloAusente := false
    try {
        GerarXmlTiss("516837")
    } catch ErroFatal as erro {
        moduloAusente := true
        if (erro.What != "GarantirModulo")
            throw Error("A entrada parou fora da garantia do modulo: " erro.What " / " erro.Message)
        if !InStr(erro.Message, "FFCV")
            throw Error("A falha do modulo nao nomeia o FFCV: " erro.Message)
    }
    if !moduloAusente
        throw Error("GerarXmlTiss aceitou uma maquina sem FFCV")

    moduloAusente := false
    try {
        ConsultarCancelarXmlTiss("516837", false)
    } catch ErroFatal as erro {
        moduloAusente := true
        if (erro.What != "GarantirModulo")
            throw Error("A consulta TISS parou fora da garantia do modulo: "
                erro.What " / " erro.Message)
        if !InStr(erro.Message, "FFCV")
            throw Error("A falha do modulo nao nomeia o FFCV: " erro.Message)
    }
    if !moduloAusente
        throw Error("ConsultarCancelarXmlTiss aceitou uma maquina sem FFCV")

    FileAppend("OK: tiss_fluxo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    GravarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp(falhou ? 1 : 0)

MsgBox(falhou ? "FAIL: tiss_fluxo" : "OK: tiss_fluxo")
ExitApp()

GravarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: tiss_fluxo`n" detalhe "`n", probe_marcador, "UTF-8")
}