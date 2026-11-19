#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\telas\tiss_xml\fluxo.ahk

probe_marcador := A_Temp "\Praxis\tiss_cancelar_fluxo-" A_ScriptHwnd ".txt"
probe_eventos := []
probe_fatos := []
probe_logs := []
probe_estado_consulta := "com_registros"
probe_falha_saida := false
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    resultado := ConsultarCancelarXmlTiss("516837", false)
    if (resultado["estado_consulta"] != "com_registros"
        || resultado["cancelamento"] != "nao_solicitado"
        || resultado["convenio"] != "930"
        || resultado["competencia"] != "11/2026")
        throw Error("O fluxo nao devolveu os dados/resultados da consulta TISS.")
    if (JoinTextos(probe_eventos, "|") != "inicio|modulo|assinatura|abrir|informar|consultar|resolver|sair|fim:concluido")
        throw Error("O fluxo TISS nao preservou a ordem das etapas e da saida.")
    if (probe_fatos.Length != 1
        || probe_fatos[1]["tipo"] != "resultado_tiss_cancelar_abrir"
        || probe_fatos[1]["remessa"] != "516837"
        || probe_fatos[1]["cancelamento"] != "nao_solicitado")
        throw Error("O fluxo nao registrou o resultado antes de sair da tela.")

    PrepararProbeFluxo()
    probe_estado_consulta := "sem_registros"
    resultado := ConsultarCancelarXmlTiss("516838", true)
    if (resultado["estado_consulta"] != "sem_registros"
        || resultado["cancelamento"] != "sem_registros"
        || probe_logs.Length != 1 || probe_logs[1]["fatal"])
        throw Error("Consulta sem registros nao foi devolvida como resultado nao fatal.")

    PrepararProbeFluxo()
    probe_falha_saida := true
    falhouAoSair := false
    try ConsultarCancelarXmlTiss("516839")
    catch ErroFatal as erro {
        falhouAoSair := erro.What = "SairDaTelaTiss"
    }
    if !falhouAoSair
        throw Error("A falha ao sair da tela TISS nao foi propagada.")
    if (probe_fatos.Length != 1
        || probe_fatos[1]["tipo"] != "resultado_tiss_cancelar_abrir"
        || probe_eventos[probe_eventos.Length] != "fim:execução interrompida")
        throw Error("A falha de saida perdeu o resultado concluido ou nao registrou interrupcao.")

    EncerrarExecucao(Configuracao.EstadoOciosa)
    FileAppend("OK: tiss_cancelar_fluxo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: tiss_cancelar_fluxo")
ExitApp()

PrepararProbeFluxo() {
    global probe_eventos, probe_fatos, probe_logs, probe_estado_consulta, probe_falha_saida
    probe_eventos := []
    probe_fatos := []
    probe_logs := []
    probe_estado_consulta := "com_registros"
    probe_falha_saida := false
}

RegistrarInicioFluxo(nome, *) {
    global probe_eventos
    probe_eventos.Push("inicio")
}

RegistrarFimFluxo(nome, duracao, detalhe) {
    global probe_eventos
    probe_eventos.Push("fim:" (InStr(detalhe, "interrompida") ? "execução interrompida" : "concluido"))
}

Registrar(nivel, texto, fatal := true) {
    global probe_logs
    probe_logs.Push(Map("nivel", nivel, "texto", texto, "fatal", fatal))
}

RegistrarFato(tipo, dados) {
    global probe_fatos
    fato := Map("tipo", tipo)
    for chave, valor in dados
        fato[chave] := valor
    probe_fatos.Push(fato)
}

GarantirModulo(*) {
    global probe_eventos
    probe_eventos.Push("modulo")
    return "janela probe"
}

AssinaturaTela(*) {
    global probe_eventos
    probe_eventos.Push("assinatura")
    return Map()
}

AbrirTelaTiss(*) {
    global probe_eventos
    probe_eventos.Push("abrir")
}

InformarRemessaTiss(*) {
    global probe_eventos
    probe_eventos.Push("informar")
}

ConsultarRemessa(*) {
    global probe_eventos, probe_estado_consulta
    probe_eventos.Push("consultar")
    return probe_estado_consulta
}

ConsultarEResolverCancelamentoTiss(janela, remessa, estadoConsulta, cancelarXml) {
    global probe_eventos, probe_estado_consulta
    probe_eventos.Push("resolver")
    if (estadoConsulta = "sem_registros")
        RegistrarFato("tiss_sem_registros", Map("remessa", remessa))
    return Map("remessa", remessa, "convenio", estadoConsulta = "com_registros" ? "930" : ""
        , "competencia", estadoConsulta = "com_registros" ? "11/2026" : ""
        , "estado_consulta", estadoConsulta
        , "cancelamento", estadoConsulta = "sem_registros"
            ? (cancelarXml ? "sem_registros" : "nao_solicitado")
            : (cancelarXml ? "cancelado" : "nao_solicitado"))
}

; GerarXmlTiss continua no mesmo arquivo de fluxo; estes stubs isolam o teste
; do ramo de consulta/cancelamento sem acionar a geração de arquivo ou o MV.
CaminhoXml(*) {
    return ""
}

PrepararPastaXml(*) {
    return true
}

EncerrarXmlTissSemRegistros(*) {
    return ""
}

AbrirPainelXml(*) {
    return Map()
}

DataGravacaoPrecisa(*) {
    return 0
}

GravarXml(*) {
    return true
}

TratarPopupDoXml(*) {
    return true
}

ConfirmarGravacaoDoXml(*) {
    return true
}

VoltarDoPainelXml(*) {
    return true
}

SairDaTelaTiss(*) {
    global probe_eventos, probe_falha_saida
    probe_eventos.Push("sair")
    if probe_falha_saida
        throw ErroFatal("Falha simulada ao sair.", "SairDaTelaTiss")
}

IniciarExecucao(*) {
    return true
}

EncerrarExecucao(*) {
    return true
}

RemessaValida(remessa) {
    return remessa is String && RegExMatch(remessa, "^\d{6,}$")
}

JoinTextos(valores, separador) {
    resultado := ""
    for valor in valores
        resultado .= (resultado = "" ? "" : separador) valor
    return resultado
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador, probe_eventos
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: tiss_cancelar_fluxo`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
