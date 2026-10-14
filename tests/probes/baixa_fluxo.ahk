#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\popups.ahk
#Include ..\..\lib\telas\baixa_documentos\constantes.ahk
#Include ..\..\lib\telas\baixa_documentos\auxiliares.ahk
#Include ..\..\lib\telas\baixa_documentos\partes.ahk
#Include ..\..\lib\telas\baixa_documentos\fluxo.ahk

probe_marcador := A_Temp "\Praxis\baixa_fluxo-" A_ScriptHwnd ".txt"
probe_raiz_log := A_Temp "\Praxis\baixa-fluxo-log-" A_ScriptHwnd
probe_notificacoes_ui := []
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    clipboardAntes := ClipboardAll()
    entradaInvalidaCapturada := false
    try {
        BaixarProtocolo("123456", false)
    } catch ValueError as erro {
        entradaInvalidaCapturada := true
        if (erro.What != "BaixarProtocolo")
            throw Error("Validacao de protocolo nao identificou BaixarProtocolo")
    }
    if !entradaInvalidaCapturada
        throw Error("BaixarProtocolo aceitou protocolo curto")
    if !IniciarExecucao("baixa_fluxo_probe")
        throw Error("Nao iniciou execucao para testar finalizacao")
    IniciarRegistroNaPasta(probe_raiz_log)

    semRegistros := NovaColeta()
    FinalizarBaixa("janela sintetica", "1234567", semRegistros, false)
    itens := ItensAcumulados()
    if (itens.Length != 1
        || itens[1]["nivel"] != Configuracao.NivelItemAviso
        || itens[1]["mensagem"] != Configuracao.TextoBaixaSemRegistros)
        throw Error("Finalizacao sem registros deveria emitir apenas aviso")

    EncerrarExecucao(Configuracao.EstadoOciosa)
    if !IniciarExecucao("baixa_fluxo_marcadas_probe")
        throw Error("Nao iniciou execucao para testar marcacoes pendentes")
    IniciarRegistroNaPasta(probe_raiz_log)
    coletaMarcadas := NovaColeta()
    coletaMarcadas["marcadas"] := 1
    salvamentoTentado := false
    try {
        FinalizarBaixa("janela sintetica", "1234567", coletaMarcadas, false)
    } catch ErroFatal as erro {
        if (erro.What != "SalvarBaixa")
            throw
        salvamentoTentado := true
    }
    if (!salvamentoTentado || ItensAcumulados().Length != 0)
        throw Error("Finalizacao tratou marcacoes pendentes como ausencia de registros")

    EncerrarExecucao(Configuracao.EstadoOciosa)
    if !IniciarExecucao("baixa_fluxo_devolvidas_probe")
        throw Error("Nao iniciou execucao para teste de devolvidas")
    IniciarRegistroNaPasta(probe_raiz_log)
    coletaDevolvidas := NovaColeta()
    coletaDevolvidas["devolvidas"] := 2
    FinalizarBaixa("janela sintetica", "1234567", coletaDevolvidas, false)
    itens := ItensAcumulados()
    if (itens.Length != 3
        || itens[1]["mensagem"] != Configuracao.TextoBaixaF10NaoAcionado
        || itens[2]["nivel"] != Configuracao.NivelItemAviso
        || !InStr(itens[2]["mensagem"], "2")
        || itens[3]["nivel"] != Configuracao.NivelItemInformativo
        || !InStr(itens[3]["mensagem"], "Marcadas: 0")
        || !InStr(itens[3]["mensagem"], "devolvidas: 2 (aprox.)"))
        throw Error("Finalizacao sem contas nao reportou devolvidas e contagens aproximadas")

    EncerrarExecucao(Configuracao.EstadoOciosa)
    if !IniciarExecucao("baixa_fluxo_aninhado_probe")
        throw Error("Nao iniciou execucao para testar saida aninhada")
    IniciarRegistroNaPasta(probe_raiz_log)
    DefinirNotificadorRegistro(CapturarNotificacaoUIProbe)
    coletaAninhada := NovaColeta()
    coletaAninhada["devolvidas"] := 2
    FinalizarBaixa("janela sintetica", "1234567", coletaAninhada, false, false)
    if (ItensAcumulados().Length != 0 || probe_notificacoes_ui.Length != 0)
        throw Error("Baixa aninhada emitiu itens ou avisos para a interface")
    caminhoLogAninhado := probe_raiz_log "\baixa_fluxo_aninhado_probe.txt"
    if !InStr(FileRead(caminhoLogAninhado), "2 conta(s) devolvida(s); a conta não é lida neste modo.")
        throw Error("Baixa aninhada deveria preservar o aviso no arquivo de log")
    DefinirNotificadorRegistro("")
    EncerrarExecucao(Configuracao.EstadoOciosa)

    A_Clipboard := clipboardAntes
    FileAppend("OK: baixa_fluxo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao(Configuracao.EstadoOciosa)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: baixa_fluxo")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: baixa_fluxo`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

CapturarNotificacaoUIProbe(nivel, mensagem) {
    global probe_notificacoes_ui
    probe_notificacoes_ui.Push(Map("nivel", nivel, "mensagem", mensagem))
}