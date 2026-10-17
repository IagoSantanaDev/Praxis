#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ajudantes.ahk
#Include ..\..\lib\macros\fechar_e_xml\regras.ahk

probe_marcador := A_Temp "\Praxis\macro_fechar_e_xml_regras-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    minimoRemessa := Configuracao.DigitosRemessaMin
    remessaNoMinimo := SubStr("12345678901234567890", 1, minimoRemessa)
    remessaComZero := "0" remessaNoMinimo
    remessaCurta := SubStr("12345678901234567890", 1, minimoRemessa - 1)

    remessas := ListaDeRemessasFecharEGerarXml(
        " " remessaComZero " , " remessaNoMinimo ", ")
    if (remessas.Length != 2 || remessas[1] != remessaComZero || remessas[2] != remessaNoMinimo)
        throw Error("A lista perdeu ordem, Trim ou zeros a esquerda")
    if (ListaDeRemessasFecharEGerarXml(remessaNoMinimo).Length != 1)
        throw Error("A lista recusou o mínimo configurado")

    EsperarValueErrorContexto(
        () => ListaDeRemessasFecharEGerarXml(" , , "),
        "Informe ao menos uma remessa (recebido: " DescreverValorRecusado(" , , ") ")",
        "ListaDeRemessas",
        " , , ",
        true
    )
    EsperarValueErrorContexto(
        () => ListaDeRemessasFecharEGerarXml(remessaCurta),
        "Remessa deve conter somente dígitos e no mínimo " minimoRemessa " dígitos (recebido: " DescreverValorRecusado(remessaCurta) ")",
        "ListaDeRemessas",
        remessaCurta,
        true
    )
    EsperarValueErrorContexto(
        () => ListaDeRemessasFecharEGerarXml("12345A"),
        "Remessa deve conter somente dígitos e no mínimo " minimoRemessa " dígitos (recebido: " DescreverValorRecusado("12345A") ")",
        "ListaDeRemessas",
        "12345A",
        true
    )
    EsperarValueErrorContexto(
        () => ListaDeRemessasFecharEGerarXml(remessaNoMinimo ", " remessaNoMinimo),
        "A lista contém remessa repetida (recebido: " DescreverValorRecusado(remessaNoMinimo) ")",
        "ListaDeRemessas",
        remessaNoMinimo,
        true
    )

    FileAppend("OK: macro_fechar_e_xml_regras`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: macro_fechar_e_xml_regras")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: macro_fechar_e_xml_regras`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
