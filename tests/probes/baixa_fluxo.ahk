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

    semRegistros := NovaColeta()
    FinalizarBaixa("janela sintetica", "1234567", semRegistros, false)
    itens := ItensAcumulados()
    if (itens.Length != 2
        || itens[1]["nivel"] != Configuracao.NivelItemAviso
        || itens[1]["mensagem"] != Configuracao.TextoBaixaSemRegistros
        || itens[2]["nivel"] != Configuracao.NivelItemInformativo
        || itens[2]["mensagem"] != Configuracao.TextoBaixaF10NaoAcionado)
        throw Error("Finalizacao sem registros nao formou aviso e informativo de F10 pulado")

    EncerrarExecucao(Configuracao.EstadoOciosa)
    if !IniciarExecucao("baixa_fluxo_devolvidas_probe")
        throw Error("Nao iniciou execucao para teste de devolvidas")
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