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
#Include ..\..\lib\macros\eventos_impressao.ahk
#Include ..\..\lib\macros\fechar_e_xml\regras.ahk
#Include ..\..\lib\macros\fechar_e_xml\macro.ahk

probe_marcador := A_Temp "\Praxis\macro_fechar_e_xml-" A_ScriptHwnd ".txt"
probeXmlRaiz := A_Temp "\Praxis\XML"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
probe_fechamentos := []
probe_xmls := []

try {
    if !IniciarExecucao("macro_fechar_e_xml_probe")
        throw Error("Nao iniciou execucao de probe")

    resultado := ExecutarMacroFecharEGerarXml(Map(
        "remessas", "123456,654321",
        "fechar_remessa", "true",
        "gerar_xml", "true",
        "data_entrega", "2026-01-01",
        "data_vencimento", "2026-12-31"
    ))
    itens := ItensAcumulados()
    if (probe_fechamentos.Length != 2 || probe_xmls.Length != 2)
        throw Error("Macro nao chamou fechamento e XML para as duas remessas")
    if (probe_fechamentos[1]["entrega"] != "01/01/2026"
        || probe_fechamentos[1]["vencimento"] != "31/12/2026")
        throw Error("Macro nao converteu as datas ISO antes de chamar o fechamento")
    if (itens.Length != 5
        || itens[1]["mensagem"] != "Remessa fechada; entrega 01/01/2026, vencimento 31/12/2026."
        || itens[3]["nivel"] != Configuracao.NivelItemAviso
        || itens[3]["mensagem"] != Configuracao.TextoRemessaJaFechadaAntesDaTentativa
        || itens[4]["mensagem"] != "XML salvo em " probeXmlRaiz "\123456.xml."
        || itens[5]["nivel"] != Configuracao.NivelItemExigeAcao
        || itens[5]["mensagem"] != "Erro no MV; XML salvo em " probeXmlRaiz "\654321.xml.")
        throw Error("Macro nao tratou o aviso de remessa ja fechada e continuou com o XML")
    if (itens[2]["nivel"] != Configuracao.NivelItemAviso
        || itens[2]["rotulo"] != "123456"
        || !InStr(itens[2]["mensagem"], "em 12s"))
        throw Error("Macro nao virou o evento de impressao em item de aviso")
    if (resultado["categoria"] != Configuracao.CategoriaOkComAvisos)
        throw Error("Evento de impressao como aviso deveria elevar a categoria")

    RegistrarFato("tiss_sem_registros", Map("remessa", "777"))
    ConverterFatosDoDiarioFecharEXml()
    avisoSemRegistros := false
    for item in ItensAcumulados() {
        if (item["rotulo"] = "777" && item["nivel"] = Configuracao.NivelItemAviso
            && item["mensagem"] = Configuracao.TextoRemessaXmlSemRegistros)
            avisoSemRegistros := true
    }
    if !avisoSemRegistros
        throw Error("Conversor de falhas nao preservou o aviso TISS sem registros")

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
    ; Uma remessa segue pela impressao; a outra ja estava fechada e deve virar
    ; aviso sem bloquear a etapa posterior de XML.
    if (remessa = "654321")
        eventos := [Map("tipo", "remessa_ja_fechada")]
    else
        eventos := [Map("tipo", "impressao_andamento_ausente"
            , "relatorio", "Relatório de Atendimentos da Remessa"
            , "timeoutSegundos", 12)]
    return Map("remessa", remessa, "eventos", eventos)
}

GerarXmlTiss(remessa) {
    global probe_xmls
    caminho := probeXmlRaiz "\" remessa ".xml"
    probe_xmls.Push(caminho)
    if (remessa = "654321")
        RegistrarFato("tiss_log_erro", Map("remessa", remessa))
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
