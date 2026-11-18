#Requires AutoHotkey v2.0
#SingleInstance Force

; Resultado do XML TISS: o classificador compartilhado le o lote de fatos uma vez
; e monta o indice remessa -> erro/regeracao. O que se prova aqui e a decisao
; resultante (nivel e texto do item), nao a varredura: um fato de outra remessa
; nao pode contaminar o resultado, e o mesmo fato nao pode ser relido.

#Include ajudantes.ahk
#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\resultados.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\macros\regras_ffcv.ahk

probe_marcador := A_Temp "\Praxis\xml_tiss_resultado-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if !IniciarExecucao("xml_tiss_resultado_probe")
        throw Error("Nao iniciou execucao de probe")

    ZerarDiario()
    RegistrarFato("marcador", Map("remessa", "111"))
    lote := FatosDoDiarioDesde(0)
    if (lote["fatos"].Length != 1 || lote["proximo"] != 1)
        throw Error("FatosDoDiarioDesde(0) nao trouxe o diario inteiro")
    vazio := FatosDoDiarioDesde(lote["proximo"])
    if (vazio["fatos"].Length != 0 || vazio["proximo"] != 1)
        throw Error("FatosDoDiarioDesde repetido nao veio vazio")
    RegistrarFato("tiss_log_erro", Map("remessa", "111"))
    novo := FatosDoDiarioDesde(vazio["proximo"])
    if (novo["fatos"].Length != 1 || novo["fatos"][1]["tipo"] != "tiss_log_erro"
        || novo["proximo"] != 2)
        throw Error("FatosDoDiarioDesde nao entregou so o fato novo")

    indice := IndiceXmlTiss([
        Fato("tiss_log_erro", "111"),
        Fato("tiss_regerar_lotes", "222"),
        Fato("tiss_log_erro", "333"),
        Fato("tiss_regerar_lotes", "333"),
        Fato("tiss_log_erro", ""),
        Fato("tiss_sem_registros", "666"),
        Fato("tiss_sem_registros", ""),
        Fato("outro_fato", "111")
    ])
    if (!indice["erro"].Has("111") || indice["regerar"].Has("111"))
        throw Error("IndiceXmlTiss trocou erro por regeracao em 111")
    if (indice["erro"].Has("222") || !indice["regerar"].Has("222"))
        throw Error("IndiceXmlTiss perdeu a regeracao de 222")
    if (!indice["erro"].Has("333") || !indice["regerar"].Has("333"))
        throw Error("IndiceXmlTiss nao acumulou erro e regeracao da mesma remessa")
    if indice["erro"].Has("") || indice["regerar"].Has("")
        throw Error("IndiceXmlTiss aceitou fato sem remessa")
    if (!indice["sem_registros"].Has("666") || indice["sem_registros"].Has(""))
        throw Error("IndiceXmlTiss perdeu consulta sem registros ou aceitou remessa vazia")
    if (indice["erro"].Count != 2 || indice["regerar"].Count != 2
        || indice["sem_registros"].Count != 1)
        throw Error("IndiceXmlTiss contaminou o indice com fato de outra remessa ou de outro tipo")
    EsperarValueError(() => IndiceXmlTiss("fatos"), "fatos fora de lista")

    AdicionarResultadoXmlTiss("111", "111", "C:\x\111.xml", [])
    AdicionarResultadoXmlTiss("222", "222", "C:\x\222.xml", [Fato("tiss_log_erro", "222")])
    AdicionarResultadoXmlTiss("333", "333", "C:\x\333.xml", [Fato("tiss_regerar_lotes", "333")])
    AdicionarResultadoXmlTiss("444", "444", "C:\x\444.xml"
        , [Fato("tiss_log_erro", "444"), Fato("tiss_regerar_lotes", "444")])
    AdicionarResultadoXmlTiss("555", "555", "C:\x\555.xml", [Fato("tiss_log_erro", "666")])
    AdicionarResultadoXmlTiss("666", "666", ""
        , [Fato("tiss_sem_registros", "666")])
    AdicionarAvisoTissSemRegistros("666")
    AdicionarResultadoXmlTiss("777", "777", ""
        , [Fato("tiss_sem_registros", "777")], true)

    itens := ItensAcumulados()
    if (itens.Length != 7)
        throw Error("AdicionarResultadoXmlTiss nao gerou um item por remessa")
    if (itens[1]["nivel"] != Configuracao.NivelItemInformativo
        || itens[1]["mensagem"] != "XML salvo em C:\x\111.xml.")
        throw Error("XML sem fato deveria ser informativo com o caminho")
    if (itens[2]["nivel"] != Configuracao.NivelItemExigeAcao
        || itens[2]["mensagem"] != "Erro no MV; XML salvo em C:\x\222.xml.")
        throw Error("Erro do MV deveria exigir acao e citar o erro, nao a regeracao")
    if (itens[3]["nivel"] != Configuracao.NivelItemAviso
        || itens[3]["mensagem"] != "XML regerado salvo em C:\x\333.xml.")
        throw Error("Regeracao sem erro deveria ser aviso")
    if (itens[4]["nivel"] != Configuracao.NivelItemExigeAcao
        || itens[4]["mensagem"] != "Erro no MV; XML regerado salvo em C:\x\444.xml.")
        throw Error("Erro com regeracao deveria manter exige_acao e dizer as duas coisas")
    if (itens[5]["nivel"] != Configuracao.NivelItemInformativo
        || itens[5]["mensagem"] != "XML salvo em C:\x\555.xml.")
        throw Error("Fato de outra remessa contaminou o resultado de 555")
    if (itens[6]["nivel"] != Configuracao.NivelItemAviso
        || itens[6]["mensagem"] != Configuracao.TextoRemessaXmlSemRegistros)
        throw Error("Consulta sem registros deveria ser aviso sem declarar XML salvo")
    if (itens[7]["nivel"] != Configuracao.NivelItemAviso
        || itens[7]["mensagem"] != Configuracao.TextoRemessaXmlNaoCanceladoSemRegistros)
        throw Error("Ausencia no cancelamento deveria identificar XML nao cancelado")

    EncerrarExecucao(Configuracao.EstadoOciosa)
    FileAppend("OK: xml_tiss_resultado`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: xml_tiss_resultado")
ExitApp()

Fato(tipo, remessa) {
    if (remessa = "")
        return Map("tipo", tipo)
    return Map("tipo", tipo, "remessa", remessa)
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: xml_tiss_resultado`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
