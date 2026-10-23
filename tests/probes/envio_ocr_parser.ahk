#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\mv\ocr\ocr.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\telas\envio_documentos\constantes.ahk
#Include ..\..\lib\telas\envio_documentos\auxiliares.ahk
#Include ..\..\lib\telas\envio_documentos\partes.ahk

probe_marcador := A_Temp "\Praxis\envio_ocr_parser-" A_ScriptHwnd ".txt"
DirCreate(A_Temp "\Praxis")

falhas := []
modoLive := false
modoQuiet := false
for argumento in A_Args {
    if (argumento = "--live")
        modoLive := true
    if (argumento = "--quiet")
        modoQuiet := true
}

try {
    if modoLive {
        hwnd := WinExist(MV_MODAL_MENSAGEM)
        if !hwnd
            throw Error("Popup Mensagem ao Usuário do MV 2000 não está aberto")

        leituraAoVivo := LerMensagemDeErro()
        if (!MensagemIndicaDocumentoPendente(leituraAoVivo["texto"])
            || leituraAoVivo["protocoloPendente"] != "3338055")
            throw Error("LerMensagemDeErro nao confirmou 3338055. Texto=["
                leituraAoVivo["texto"] "] protocolo=["
                leituraAoVivo["protocoloPendente"] "]")
    }

    mensagem := "Atençâad O Setor no 34 EEtá diferente do Setor recebida* para conta, 13273872"
    linha := "356 para conta: 13273872"
    mensagemPendente := "Atençâad Existe documento pendente de devoluçâo/recebimento. "
        . "Protocolo n.3 1"
    linhaPendente := "devolusãa/recebimenta. Protocola n.e: 3342211"
    mensagemProtocoloCurto := "Documento pendente de devolucao. Protocolo n. 1234"

    if (ENVIO_OCR_COMPLEMENTAR_X != 61 || ENVIO_OCR_COMPLEMENTAR_Y != 32
        || ENVIO_OCR_COMPLEMENTAR_LARGURA != 325
        || ENVIO_OCR_COMPLEMENTAR_ALTURA != 25
        || ENVIO_OCR_ESCALA_COMPLEMENTAR != 3
        || ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO != 128)
        falhas.Push("Os parametros da leitura complementar mudaram")

    configuracoesLeitura := LeiturasPopupConfiguradas()
    if (configuracoesLeitura.Length != 2)
        falhas.Push("O plano de leituras deveria ter duas voltas")
    if (configuracoesLeitura[1]["escala"] = configuracoesLeitura[2]["escala"])
        falhas.Push("As duas voltas deveriam usar escalas diferentes")
    configuracaoComplementar := LeituraComplementarConfigurada()
    if (configuracaoComplementar["escala"] != 3
        || configuracaoComplementar["monocromatico"] != 128)
        falhas.Push("A leitura complementar deveria usar escala 3 monocromatica 128")

    if (ExtrairSetorRecebido(mensagem) != "")
        falhas.Push("A leitura completa inventou um setor ausente")
    if (ExtrairSetorRecebidoDaLinha(mensagem, linha) != "356")
        falhas.Push("A leitura complementar nao recuperou o setor recebido")
    if (ExtrairSetorRecebidoDaLinha("Setor recebido: 356 para conta: 13273872", linha) != "")
        falhas.Push("A leitura complementar aceitou mensagem sem divergencia")
    if (ExtrairSetorRecebidoDaLinha(mensagem, "13273872 para conta") != "")
        falhas.Push("A leitura complementar aceitou numero de conta")

    if !MensagemIndicaDocumentoPendente(mensagemPendente)
        falhas.Push("A leitura completa nao classificou a mensagem de pendencia")
    if (ExtrairProtocoloPendente(mensagemPendente) != "")
        falhas.Push("O teste deveria exercitar o protocolo perdido na leitura completa")
    if (ExtrairProtocoloPendenteDaLinha(mensagemPendente, linhaPendente) != "3342211")
        falhas.Push("A leitura complementar nao extraiu protocolo no contexto correto")
    mensagemLidaAoVivo := "Atençâad Existe documento pendente de devoluçâo/recebimento. "
        . "Protocolo n.3 3338055"
    linhaLidaAoVivo := "devolução/recehimento. Protocola n.e: 3338055"
    if (ExtrairProtocoloPendente(mensagemLidaAoVivo) != "3338055"
        || ExtrairProtocoloPendenteDaLinha(mensagemLidaAoVivo, linhaLidaAoVivo) != "3338055")
        falhas.Push("A leitura medida no popup nao recuperou o protocolo 3338055")
    mensagemProtocoloCompleto := "Atenção Existe documento pendente de devolução/recebimento. "
        . "Protocolo n. 3330146"
    linhaProtocoloCompleto := "devolução/recebimento. Protocolo n.: 3330146"
    linhaProtocoloDivergente := "devolução/recebimento. Protocolo n.: 3350146"
    if (ExtrairProtocoloPendenteDaLinha(mensagem, linhaPendente) != "")
        falhas.Push("A leitura complementar aceitou protocolo sem contexto de pendencia")
    if (ExtrairProtocoloPendenteDaLinha(mensagemPendente, "13280661") != "")
        falhas.Push("A leitura complementar aceitou conta sem rotulo de protocolo")
    if (ProtocoloPendenteNaLeitura(mensagemProtocoloCurto) != "")
        falhas.Push("Um protocolo OCR abaixo do minimo foi aceito")
    if !LeiturasPopupConvencem(mensagemPendente, mensagemPendente
        , linhaPendente, linhaPendente)
        falhas.Push("Duas leituras iguais do protocolo complementar nao foram aceitas")
    if !LeiturasPopupConvencem(mensagemProtocoloCompleto, mensagemProtocoloCompleto
        , linhaProtocoloCompleto, linhaProtocoloCompleto)
        falhas.Push("Protocolo igual no texto e no recorte isolado nao foi aceito")
    if LeiturasPopupConvencem(mensagemProtocoloCompleto, mensagemProtocoloCompleto
        , linhaProtocoloDivergente, linhaProtocoloDivergente)
        falhas.Push("Protocolo divergente entre texto e recorte isolado foi aceito")
    if LeiturasPopupConvencem(mensagemPendente, mensagemPendente
        , linhaPendente, "Protocolo n. 3342212")
        falhas.Push("Duas leituras complementares com protocolos diferentes foram aceitas")
    if LeiturasPopupConvencem(mensagemPendente, mensagemPendente)
        falhas.Push("Pendencia sem protocolo confirmado foi aceita")
    if !LeiturasPopupConvencem(mensagemProtocoloCurto, mensagemProtocoloCurto
        , linhaPendente, linhaPendente)
        falhas.Push("Protocolo parcial no texto completo bloqueou o fallback")
    leituraPendente := LeituraConfirmadaPopup(
        [mensagemPendente, mensagemPendente], [linhaPendente, linhaPendente])
    if (!IsObject(leituraPendente)
        || leituraPendente["protocoloPendente"] != "3342211")
        falhas.Push("LeituraConfirmadaPopup nao devolveu o protocolo confirmado")

    if IsObject(LeituraConfirmadaPopup([mensagem, mensagem], ["", ""]))
        falhas.Push("Divergencia foi confirmada sem setor recebido")

    mensagemSetorCompleto := "O Setor 34 esta diferente do Setor recebido 355 "
        . "para conta 13273872"
    linhaSetorDivergente := "356 para conta: 13273872"
    if LeiturasPopupConvencem(mensagemSetorCompleto, mensagemSetorCompleto
        , linhaSetorDivergente, linhaSetorDivergente)
        falhas.Push("Setor divergente entre texto e recorte isolado foi aceito")

    confirmada := LeituraConfirmadaPopup(
        [mensagem, mensagem, mensagem],
        ["", linha, linha])
    if (!IsObject(confirmada)
        || confirmada["texto"] != mensagem
        || confirmada["setorRecebido"] != "356")
        falhas.Push("A terceira leitura nao confirmou o setor recebido")

    if IsObject(LeituraConfirmadaPopup(
        [mensagem, mensagem],
        [linha, "355 para conta: 13273872"]))
        falhas.Push("Setores complementares divergentes foram aceitos")

    if (falhas.Length)
        throw Error(JoinTextos(falhas, "`n"))
    FileAppend("OK: envio_ocr_parser`n", probe_marcador, "UTF-8")
} catch as erro {
    detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    FileAppend("FAIL: envio_ocr_parser`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

if modoQuiet
    ExitApp()

MsgBox("OK: envio_ocr_parser")
ExitApp()

; Dublês: `partes.ahk` reage ao popup do MV chamando o fluxo da Baixa e
; reentrando no envio. Nenhum caminho exercitado por este probe passa por aqui.
BaixarProtocolo(protocolo, coletarContas := true) {
    throw Error("BaixarProtocolo nao exercitado neste probe", "BaixarProtocolo")
}

EnviarContasDocumentos(contas, setorAtual, setorEnvio, tipo, imprimir := false, quantidadeCopias := "", podeFechar := "") {
    throw Error("EnviarContasDocumentos nao exercitado neste probe", "EnviarContasDocumentos")
}
