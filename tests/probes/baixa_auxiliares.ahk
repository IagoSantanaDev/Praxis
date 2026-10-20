#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\diario.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\popups.ahk
#Include ..\..\lib\telas\baixa_documentos\constantes.ahk
#Include ..\..\lib\telas\baixa_documentos\auxiliares.ahk
#Include ..\..\lib\telas\baixa_documentos\partes.ahk

probe_marcador := A_Temp "\Praxis\baixa_auxiliares-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if !ProtocoloBaixaValido("0012345") || ProtocoloBaixaValido("123456")
        throw Error("Validacao de protocolo da Baixa incorreta")
    if !ContaValida("000001") || ContaValida("12345") || ContaValida("12AB56")
        throw Error("Validacao de conta da Baixa incorreta")
    if !ConvenioValido("12") || !ConvenioValido("1234")
        || ConvenioValido("1") || ConvenioValido("12345")
        throw Error("Validacao de convenio da Baixa incorreta")

    coleta := NovaColeta()
    if !RegistrarLinhaBaixa(coleta, "1234567", "000001", "12", 0, 0, &indice)
        throw Error("Primeira linha deveria entrar na coleta")
    coleta["marcadas_pelo_fluxo"]["1234567|000001|12"] := indice
    if RegistrarLinhaBaixa(coleta, "1234567", "000001", "12", 0, 1, &indice)
        throw Error("Mudanca Recebido causada pelo fluxo deveria deduplicar")
    if (coleta["linhas"].Length != 1 || coleta["linhas"][1]["recebido"] != 1)
        throw Error("Linha marcada pelo fluxo nao refletiu estado final")

    if RegistrarLinhaBaixa(coleta, "1234567", "000001", "12", 0, 1, &indice)
        throw Error("Linha identica repetida deveria deduplicar")
    if !RegistrarLinhaBaixa(coleta, "1234567", "000001", "12", 1, "", &indice)
        throw Error("Status divergente nao causado pelo fluxo deveria ser preservado")
    if (coleta["linhas"].Length != 2)
        throw Error("Status divergente deveria produzir segunda entrada")

    padrao := PadraoBloco([Map("devolvido", 0, "recebido", 1), Map("devolvido", 1, "recebido", "")])
    if (padrao != "0/1;1/;")
        throw Error("PadraoBloco produziu texto incorreto")

    if !IniciarExecucao("baixa_auxiliares_texto")
        throw Error("Nao iniciou execucao para testar o evento das devolvidas")
    coletaDevolvida := NovaColeta()
    coletaDevolvida["devolvidas"] := 3
    eventosDevolvida := []
    FinalizarBaixa("JanelaInexistente", "1234567", coletaDevolvida, false, eventosDevolvida)
    eventoDevolvidaEncontrado := false
    for evento in eventosDevolvida {
        if (evento["tipo"] = "contas_devolvidas" && evento["quantidade"] = 3)
            eventoDevolvidaEncontrado := true
    }
    if !eventoDevolvidaEncontrado
        throw Error("O evento de devolvidas nao carregou a quantidade contada")
    if (ItensAcumulados().Length != 0)
        throw Error("Fluxo de tela nao deveria criar item de resultado")
    EncerrarExecucao("ociosa")

    FileAppend("OK: baixa_auxiliares`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: baixa_auxiliares")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: baixa_auxiliares`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}