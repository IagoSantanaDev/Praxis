#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\resultados.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\macros\regras_ffcv.ahk
#Include ..\..\lib\macros\fechar_e_xml\regras.ahk
#Include ..\..\lib\macros\fechar_e_xml\macro.ahk

probe_marcador := A_Temp "\Praxis\macro_fechar_e_xml-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
probe_fechamentos := []
probe_xmls := []

try {
    if !IniciarExecucao("macro_fechar_e_xml_probe")
        throw Error("Nao iniciou execucao de probe")

    resultado := ExecutarMacroFecharEGerarXml(Map(
        "remessas", "123456",
        "fechar_remessa", "true",
        "gerar_xml", "true",
        "data_entrega", "01/01/2026",
        "data_vencimento", "31/12/2026"
    ))
    itens := ItensAcumulados()
    if (probe_fechamentos.Length != 1 || probe_xmls.Length != 1)
        throw Error("Macro nao chamou fechamento e XML exatamente uma vez")
    if (itens.Length != 2
        || itens[1]["mensagem"] != "Remessa fechada; entrega 01/01/2026, vencimento 31/12/2026."
        || itens[2]["mensagem"] != "XML gravado em C:\PraxisProbe\123456.xml.")
        throw Error("Macro nao formatou os textos compartilhados de remessa")
    if (resultado["categoria"] != Configuracao.CategoriaOk)
        throw Error("Categoria final do macro diverge de ok")

    EncerrarExecucao("ociosa")
    FileAppend("OK: macro_fechar_e_xml`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: macro_fechar_e_xml")
ExitApp()

FecharRemessa(remessa, dataEntrega, dataVencimento) {
    global probe_fechamentos
    probe_fechamentos.Push(Map(
        "remessa", remessa,
        "entrega", dataEntrega,
        "vencimento", dataVencimento
    ))
}

GerarXmlTiss(remessa) {
    global probe_xmls
    caminho := "C:\PraxisProbe\" remessa ".xml"
    probe_xmls.Push(caminho)
    return caminho
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: macro_fechar_e_xml`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
