#Requires AutoHotkey v2.0
#SingleInstance Force

; Depois de responder Sim ao popup de substituicao do XML, o MV abre um segundo
; popup. So o de sucesso aceita a resposta Nao; qualquer outro desfecho tem de
; parar antes do clique. A classificacao e pura e este probe a prova sem MV.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\telas\tiss_xml\constantes.ahk
#Include ..\..\lib\telas\tiss_xml\auxiliares.ahk

probe_marcador := A_Temp "\Praxis\tiss_popup_xml-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if !ExigirPopupXmlSucesso("sucesso")
        throw Error("ExigirPopupXmlSucesso recusou o desfecho de sucesso")

    for caso in ["sobrescrever", ""] {
        recusado := false
        try ExigirPopupXmlSucesso(caso)
        catch ErroFatal as erro {
            recusado := true
            if (erro.What != "TratarPopupDoXml")
                throw Error("O ErroFatal veio de outra peca: " erro.What)
            if !InStr(erro.Message, "nao e o de sucesso")
                throw Error("A recusa nao nomeou o popup esperado: " erro.Message)
            recebido := DescreverValorRecusado(caso)
            if (recebido != "" && !InStr(erro.Message, recebido))
                throw Error("A recusa nao nomeou o desfecho recebido: " erro.Message)
        }
        if !recusado
            throw Error("ExigirPopupXmlSucesso aceitou o desfecho: " caso)
    }

    FileAppend("OK: tiss_popup_xml`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: tiss_popup_xml")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: tiss_popup_xml`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
