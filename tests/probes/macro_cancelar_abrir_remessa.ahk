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
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\macros\parametros_manifesto.ahk
#Include ..\..\lib\macros\regras_ffcv.ahk
#Include ..\..\lib\macros\cancelar_abrir_remessa\macro.ahk
#Include ..\..\lib\macros\cancelar_abrir_remessa\manifesto.ahk

probe_marcador := A_Temp "\Praxis\macro_cancelar_abrir_remessa-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
probe_eventos := []
probe_estados := Map()
probe_cancelamentos := Map()
probe_aberturas := Map()
probe_chamadas_tiss := []
probe_chamadas_ffcv := []
probe_notificacoes := []
probe_falha_sair := ""
probe_falha_ffcv := ""

try {
    registro_execucao["iniciado"] := true
    registro_execucao["indisponivel"] := true

    manifesto := ManifestoMacroCancelarEAbrirRemessa()
    if (manifesto["id"] != "cancelar_abrir_remessa"
        || manifesto["nome"] != "Cancelar & Abrir Remessa"
        || manifesto["categoria"] != "Faturamento"
        || JoinTextos(manifesto["exige_ao_menos_um"], "|") != "cancelar_xml|abrir_remessa"
        || manifesto["parametros"][1]["id"] != "remessas"
        || manifesto["parametros"][1]["tipo"] != Configuracao.TipoParametroNumeros)
        throw Error("Manifesto nao preservou o contrato do macro.")

    PrepararCasoCancelarAbrir()
    rejeitado := false
    try ExecutarMacroCancelarEAbrirRemessa(ParametrosCancelarAbrir("100001", false, false))
    catch ValueError as erro {
        rejeitado := erro.What = "ExecutarMacroCancelarEAbrirRemessa"
    }
    if !rejeitado || probe_eventos.Length
        throw Error("Os dois checkboxes desmarcados tocaram no MV ou nao foram recusados.")

    PrepararCasoCancelarAbrir()
    rejeitado := false
    try ExecutarMacroCancelarEAbrirRemessa(ParametrosCancelarAbrir("12A001", true, false))
    catch ValueError as erro {
        rejeitado := erro.What = "ListaDeRemessas"
    }
    if !rejeitado || probe_eventos.Length
        throw Error("A lista invalida tocou no MV ou nao foi validada antes da consulta.")

    ; A consulta/cancelamento de todas as remessas precede a primeira abertura.
    PrepararCasoCancelarAbrir()
    probe_estados["100001"] := "com_registros"
    probe_estados["100002"] := "com_registros"
    probe_cancelamentos["100001"] := "sem_xml"
    probe_aberturas["100001"] := "aberta"
    probe_aberturas["100002"] := "ja_aberta"
    resultado := ExecutarMacroCancelarEAbrirRemessa(
        ParametrosCancelarAbrir("100001,100002", true, true))
    primeiroFfcv := IndiceEventoCancelarAbrir("ffcv:100001")
    ultimaConsultaTiss := IndiceEventoCancelarAbrir("sair:100002")
    if (primeiroFfcv = 0 || ultimaConsultaTiss = 0 || primeiroFfcv < ultimaConsultaTiss)
        throw Error("A fase FFCV iniciou antes de concluir todas as consultas TISS.")
    if (probe_chamadas_tiss.Length != 2
        || probe_chamadas_tiss[1]["cancelar"] != true
        || probe_chamadas_tiss[2]["cancelar"] != true)
        throw Error("A fase TISS nao recebeu o modo de cancelamento selecionado.")
    if (probe_chamadas_ffcv.Length != 2
        || probe_chamadas_ffcv[1]["convenio"] != "C100001"
        || probe_chamadas_ffcv[1]["competencia"] != "K100001"
        || probe_chamadas_ffcv[1]["remessa"] != "100001"
        || probe_chamadas_ffcv[2]["convenio"] != "C100002"
        || probe_chamadas_ffcv[2]["competencia"] != "K100002"
        || probe_chamadas_ffcv[2]["remessa"] != "100002")
        throw Error("Convenio/competencia foram cruzados entre remessas.")
    itens := ItensAcumulados()
    if (itens.Length != 4
        || itens[1]["nivel"] != Configuracao.NivelItemAviso
        || itens[1]["rotulo"] != "100001"
        || !InStr(itens[1]["mensagem"], "não havia XML")
        || itens[2]["mensagem"] != "XML cancelado."
        || itens[3]["mensagem"] != "Remessa aberta no FFCV."
        || itens[4]["mensagem"] != "Remessa já estava aberta no FFCV."
        || resultado["categoria"] != Configuracao.CategoriaOkComAvisos)
        throw Error("Resultados separados de cancelamento e abertura divergiram.")

    PrepararCasoCancelarAbrir()
    probe_estados["100003"] := "com_registros"
    ExecutarMacroCancelarEAbrirRemessa(
        ParametrosCancelarAbrir("100003", true, false))
    if (probe_chamadas_ffcv.Length != 0
        || probe_chamadas_tiss.Length != 1
        || !probe_chamadas_tiss[1]["cancelar"])
        throw Error("Modo cancelar sozinho executou FFCV ou nao cancelou no TISS.")

    PrepararCasoCancelarAbrir()
    probe_estados["100004"] := "com_registros"
    probe_aberturas["100004"] := "aberta"
    ExecutarMacroCancelarEAbrirRemessa(
        ParametrosCancelarAbrir("100004", false, true))
    itens := ItensAcumulados()
    if (probe_chamadas_tiss.Length != 1
        || probe_chamadas_tiss[1]["cancelar"]
        || probe_chamadas_ffcv.Length != 1
        || itens.Length != 2
        || InStr(itens[1]["mensagem"], "cancelado")
        || !InStr(itens[1]["mensagem"], "cancelamento não solicitado"))
        throw Error("Modo abrir sozinho solicitou cancelamento ou declarou que cancelou.")

    PrepararCasoCancelarAbrir()
    probe_estados["100005"] := "sem_registros"
    probe_estados["100006"] := "com_registros"
    ExecutarMacroCancelarEAbrirRemessa(
        ParametrosCancelarAbrir("100005,100006", true, true))
    itens := ItensAcumulados()
    diagnosticoFatos := ""
    for fato in FatosDoDiario()
        diagnosticoFatos .= "|" fato["tipo"] ":" fato.Get("remessa", "")
    if (probe_chamadas_ffcv.Length != 1
        || probe_chamadas_ffcv[1]["remessa"] != "100006"
        || itens.Length != 4
        || itens[1]["mensagem"] != Configuracao.TextoRemessaXmlNaoCanceladoSemRegistros
        || itens[2]["mensagem"] != "XML cancelado."
        || itens[3]["nivel"] != Configuracao.NivelItemAviso
        || !InStr(itens[3]["mensagem"], "Abertura no FFCV ignorada")
        || itens[4]["mensagem"] != "Remessa aberta no FFCV.")
        throw Error("Remessa sem registros nao foi ignorada com resultados separados: "
            itens.Length " item(ns), FFCV=" probe_chamadas_ffcv.Length
            ", mensagens=" (itens.Length > 0 ? itens[1]["mensagem"] : "")
            "|" (itens.Length > 1 ? itens[2]["mensagem"] : "")
            "|" (itens.Length > 2 ? itens[3]["mensagem"] : "")
            ", fatos=" diagnosticoFatos ".")
    if probe_notificacoes.Length
        throw Error("O log nao fatal de ausencia de registros notificou a UI.")

    ; Sair falha depois do fato TISS: o catch deve converter o progresso parcial.
    PrepararCasoCancelarAbrir()
    probe_estados["100007"] := "sem_registros"
    probe_falha_sair := "100007"
    falha := false
    try ExecutarMacroCancelarEAbrirRemessa(
        ParametrosCancelarAbrir("100007", true, true))
    catch ErroFatal {
        falha := true
    }
    itens := ItensAcumulados()
    if (!falha || itens.Length != 1
        || itens[1]["mensagem"] != Configuracao.TextoRemessaXmlNaoCanceladoSemRegistros
        || probe_chamadas_ffcv.Length
        || ContextoRegistroAtivo())
        throw Error("O catch perdeu o fato parcial, abriu contexto ou entrou no FFCV.")

    PrepararCasoCancelarAbrir()
    probe_estados["100008"] := "com_registros"
    probe_falha_ffcv := "100008"
    falha := false
    try ExecutarMacroCancelarEAbrirRemessa(
        ParametrosCancelarAbrir("100008", false, true))
    catch ErroFatal {
        falha := true
    }
    itens := ItensAcumulados()
    if (!falha || itens.Length != 2
        || itens[1]["mensagem"] != "Consulta TISS concluída; cancelamento não solicitado."
        || itens[2]["mensagem"] != "Remessa aberta no FFCV."
        || ContextoRegistroAtivo())
        throw Error("O catch perdeu a abertura confirmada antes da falha ao sair do FFCV.")

    EncerrarExecucao(Configuracao.EstadoOciosa)
    FileAppend("OK: macro_cancelar_abrir_remessa`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: macro_cancelar_abrir_remessa")
ExitApp()

PrepararCasoCancelarAbrir() {
    global registro_execucao, probe_eventos, probe_estados, probe_cancelamentos
    global probe_aberturas, probe_chamadas_tiss, probe_chamadas_ffcv
    global probe_notificacoes, probe_falha_sair
    global probe_falha_ffcv
    if (EstadoAtual() = Configuracao.EstadoRodando)
        EncerrarExecucao(Configuracao.EstadoOciosa)
    if !IniciarExecucao("cancelar_abrir_remessa_probe")
        throw Error("Nao iniciou nova execucao de probe.")
    registro_execucao["iniciado"] := true
    registro_execucao["indisponivel"] := true
    registro_execucao["contexto"] := []
    registro_execucao["diario"] := []
    registro_execucao["notificador"] := CapturarNotificacaoCancelarAbrir
    probe_eventos := []
    probe_estados := Map()
    probe_cancelamentos := Map()
    probe_aberturas := Map()
    probe_chamadas_tiss := []
    probe_chamadas_ffcv := []
    probe_notificacoes := []
    probe_falha_sair := ""
    probe_falha_ffcv := ""
}

ParametrosCancelarAbrir(remessas, cancelar, abrir) {
    return Map("remessas", remessas
        , "cancelar_xml", cancelar ? "true" : "false"
        , "abrir_remessa", abrir ? "true" : "false")
}

IndiceEventoCancelarAbrir(evento) {
    global probe_eventos
    for indice, item in probe_eventos {
        if (item = evento)
            return indice
    }
    return 0
}

EventoCancelarAbrir(evento) {
    global probe_eventos
    remessa := ContextoRegistroAtual()["remessa"]
    probe_eventos.Push(evento ":" remessa)
}

GarantirModulo(*) {
    EventoCancelarAbrir("modulo")
    return "janela probe"
}

AssinaturaTela(*) {
    EventoCancelarAbrir("assinatura")
    return Map()
}

ConsultarCancelarXmlTiss(remessa, cancelarXml := true) {
    global probe_cancelamentos, probe_chamadas_tiss, probe_estados
    global probe_falha_sair
    EventoCancelarAbrir("modulo")
    EventoCancelarAbrir("assinatura")
    EventoCancelarAbrir("abrir_tiss")
    EventoCancelarAbrir("informar")
    EventoCancelarAbrir("consultar")
    estadoConsulta := probe_estados.Get(remessa, "com_registros")
    probe_eventos.Push("resolver:" remessa)
    probe_chamadas_tiss.Push(Map("remessa", remessa, "cancelar", cancelarXml))
    if (estadoConsulta = "sem_registros") {
        Registrar(Configuracao.NivelRegistroErro
            , "TISS: remessa " remessa " sem registros; nenhuma ação TISS executada."
            , false)
        RegistrarFato("tiss_sem_registros", Map("remessa", remessa))
        resultado := Map("remessa", remessa, "convenio", "", "competencia", ""
            , "estado_consulta", estadoConsulta
            , "cancelamento", cancelarXml ? "sem_registros" : "nao_solicitado")
    } else {
        resultado := Map("remessa", remessa, "convenio", "C" remessa
            , "competencia", "K" remessa, "estado_consulta", estadoConsulta
            , "cancelamento", probe_cancelamentos.Get(remessa
                , cancelarXml ? "cancelado" : "nao_solicitado"))
    }
    RegistrarFato("resultado_tiss_cancelar_abrir", Map(
        "remessa", remessa,
        "estado_consulta", resultado["estado_consulta"],
        "cancelamento", resultado["cancelamento"],
        "convenio", resultado["convenio"],
        "competencia", resultado["competencia"]
    ))
    EventoCancelarAbrir("sair")
    if (remessa = probe_falha_sair)
        throw ErroFatal("Falha de saída TISS simulada.", "SairDaTelaTiss")
    return resultado
}

AbrirRemessaExistente(convenio, competencia, remessa) {
    global probe_aberturas, probe_chamadas_ffcv, probe_eventos, probe_falha_ffcv
    probe_eventos.Push("ffcv:" remessa)
    probe_chamadas_ffcv.Push(Map("convenio", convenio
        , "competencia", competencia, "remessa", remessa))
    estado := probe_aberturas.Get(remessa, "aberta")
    RegistrarFato("remessa_abertura", Map("remessa", remessa, "estado", estado))
    if (remessa = probe_falha_ffcv)
        throw ErroFatal("Falha de saída FFCV simulada.", "AbrirRemessaExistente")
    return estado
}

CapturarNotificacaoCancelarAbrir(nivel, texto) {
    global probe_notificacoes
    probe_notificacoes.Push(Map("nivel", nivel, "texto", texto))
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: macro_cancelar_abrir_remessa`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
