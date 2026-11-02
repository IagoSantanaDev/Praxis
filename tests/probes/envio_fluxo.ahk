#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\ocr\ocr.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\popups.ahk
#Include ..\..\lib\base\mv\captura.ahk
#Include ..\..\lib\telas\baixa_documentos\constantes.ahk
#Include ..\..\lib\telas\baixa_documentos\auxiliares.ahk
#Include ..\..\lib\telas\baixa_documentos\partes.ahk
#Include ..\..\lib\telas\baixa_documentos\fluxo.ahk
#Include ..\..\lib\telas\janela_impressao\constantes.ahk
#Include ..\..\lib\telas\janela_impressao\auxiliares.ahk
#Include ..\..\lib\telas\janela_impressao\partes.ahk
#Include ..\..\lib\telas\janela_impressao\fluxo.ahk
#Include ..\..\lib\telas\envio_documentos\constantes.ahk
#Include ..\..\lib\telas\envio_documentos\auxiliares.ahk
#Include ..\..\lib\telas\envio_documentos\partes.ahk
#Include ..\..\lib\telas\envio_documentos\fluxo.ahk

probe_marcador := A_Temp "\Praxis\envio_fluxo-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

falhas := []

try {
    if !IniciarExecucao("envio_fluxo_probe")
        throw Error("Nao iniciou execucao de probe")
    IniciarRegistroNaPasta(A_Temp "\Praxis")

    ; ─── Entrada recusada antes de tocar no MV ───────────────────────────
    ; O que mede aqui e a ordem: entrada invalida falha com ValueError, e
    ; entrada valida segue para GarantirModulo, que e a primeira coisa que o
    ; fluxo faz com o MV.
    entradasInvalidas := [
        ["contas vazias", [[], "34", "356", "ambulatorial"], "lista de contas"],
        ["conta com letra", [["12a4567"], "34", "356", "ambulatorial"], "Conta inválida"],
        ["conta curta", [["12345"], "34", "356", "ambulatorial"], "Conta inválida"],
        ["setor com letra", [["1234567"], "3a", "356", "ambulatorial"], "Setor atual inválido"],
        ["setor de envio vazio", [["1234567"], "34", "", "ambulatorial"], "Setor de envio inválido"],
        ["tipo desconhecido", [["1234567"], "34", "356", "internamento"], "Tipo de envio inválido"]
    ]
    for caso in entradasInvalidas {
        recusada := false
        try ValidarEnvioDocumentos(caso[2][1], caso[2][2], caso[2][3], caso[2][4])
        catch ValueError as erro {
            recusada := true
            if !InStr(erro.Message, caso[3])
                falhas.Push(caso[1] ": recusa com outra causa: " erro.Message)
            if !InStr(erro.Message, "recebido:")
                falhas.Push(caso[1] ": recusa sem o valor recusado na mensagem")
        }
        if !recusada
            falhas.Push(caso[1] ": entrada invalida foi aceita")
    }

    ; Entrada válida passa na validação.
    if !ValidarEnvioDocumentos(["1234567", "1234568"], "34", "356", "hospitalar")
        falhas.Push("ValidarEnvioDocumentos recusou entrada valida")

    ; ─── Decisões puras ─────────────────────────────────────────────────
    if (AvisoRepetidoRecusaConta(1))
        falhas.Push("Primeiro aviso foi tratado como recusa")
    if !AvisoRepetidoRecusaConta(2)
        falhas.Push("Segundo aviso nao foi tratado como recusa")

    if !ContaEnvioValida("1234567") || ContaEnvioValida("12a4567") || ContaEnvioValida("12345")
        falhas.Push("ContaEnvioValida nao segue digitos e minimo")
    if !ProtocoloEnvioValido("1234567") || ProtocoloEnvioValido("123a567")
        falhas.Push("ProtocoloEnvioValido nao segue digitos e minimo")

    ; ─── Ordem do fluxo: com entrada valida, o MV vem antes de tudo ─────
    ; Nao ha MOV DOC nesta maquina, entao o fluxo para em GarantirModulo. Se
    ; a validacao estivesse depois do MV, o erro seria outro.
    ; Entrada invalida pela entrada tem de recusar antes de chegar no MV: e o
    ; que prova que a entrada chama o validador, e nao so que ele existe.
    recusadaNaEntrada := false
    try EnviarContasDocumentos(["12a4567"], "34", "356", "ambulatorial")
    catch ValueError as erro {
        recusadaNaEntrada := true
        if !InStr(erro.Message, "Conta inválida")
            falhas.Push("Entrada recusou com outra causa: " erro.Message)
    }
    if !recusadaNaEntrada
        falhas.Push("Entrada nao recusou conta invalida antes de tocar no MV")

    ; Contas que nao sao lista liam `contas.Length` no log antes da validacao e
    ; morriam com erro de propriedade, sem o valor recusado. O ValueError tem de
    ; vir antes de GarantirModulo, que e o primeiro passo no MV.
    contasNaoListaRecusada := false
    try EnviarContasDocumentos(123, "34", "356", "ambulatorial")
    catch ValueError as erro {
        contasNaoListaRecusada := true
        if !InStr(erro.Message, "lista de contas")
            falhas.Push("Contas fora de lista recusaram com outra causa: " erro.Message)
        if !InStr(erro.Message, "recebido: 123")
            falhas.Push("Contas fora de lista recusaram sem o valor recebido: " erro.Message)
    }
    if !contasNaoListaRecusada
        falhas.Push("Contas fora de lista nao recusaram antes de tocar no MV")

    chegouNoMv := false
    try EnviarContasDocumentos(["1234567"], "34", "356", "ambulatorial")
    catch ErroFatal as erro {
        chegouNoMv := true
        if (erro.What != "GarantirModulo")
            falhas.Push("Fluxo parou antes do MV: " erro.What " — " erro.Message)
    }
    if !chegouNoMv
        falhas.Push("Fluxo aceitou executar sem MOV DOC e sem erro nomeado")

    if (ItensAcumulados().Length)
        falhas.Push("Fluxo sem macro acumuleu itens: " ItensAcumulados().Length)

    if (falhas.Length)
        throw Error(JoinTextos(falhas, "`n"))
    FileAppend("OK: envio_fluxo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao("ociosa")
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: envio_fluxo")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: envio_fluxo`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}