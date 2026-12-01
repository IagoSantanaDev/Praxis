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
#Include ..\..\lib\base\mv\captura.ahk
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
    linhaTriagemPendente := "devolução/recehimenta. Protocola n.e: 2679040"
    linhaTriagemSetor := "1 Dl 6 para canta: 10923526"
    mensagemProtocoloCurto := "Documento pendente de devolucao. Protocolo n. 1234"

    if (ENVIO_OCR_POPUP_ESQUERDA != 68 || ENVIO_OCR_POPUP_TOPO != 35
        || ENVIO_OCR_POPUP_DIREITA != 351 || ENVIO_OCR_POPUP_BASE != 78
        || ENVIO_OCR_ESCALA_COMPLEMENTAR != 3
        || ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO_SETOR_PENDENCIA != 128
        || ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO_SETOR != 160)
        falhas.Push("Os parametros da leitura complementar mudaram")

    configuracaoComplementar := LeituraComplementarConfigurada()
    if (configuracaoComplementar["escala"] != 3
        || configuracaoComplementar["monocromatico"] != 160)
        falhas.Push("A leitura complementar deveria usar escala 3 monocromatica 160")
    configuracaoPendente := LeituraComplementarConfigurada(
        ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO_SETOR_PENDENCIA)
    if (configuracaoPendente["escala"] != 3
        || configuracaoPendente["monocromatico"] != 128)
        falhas.Push("A triagem/leitura de pendencia deveria usar escala 3 monocromatica 128")
    if (configuracaoComplementar["x"] != 68 || configuracaoComplementar["y"] != 35
        || configuracaoComplementar["largura"] != 283 || configuracaoComplementar["altura"] != 43)
        falhas.Push("A regiao complementar nao saiu dos cantos Client medidos")
    if (ClassificarTipoPopupPelaLinha(linhaTriagemPendente) != "pendente")
        falhas.Push("A triagem nao identificou a linha OCR de pendencia")
    if (ClassificarTipoPopupPelaLinha("devolução/recebimento. Protocola n.e:") != "pendente")
        falhas.Push("A triagem de pendencia usou os digitos para identificar o tipo")
    if (ClassificarTipoPopupPelaLinha(linhaTriagemSetor) != "setor")
        falhas.Push("A triagem nao identificou a linha OCR de setor")
    if (ClassificarTipoPopupPelaLinha("para canta") != "setor")
        falhas.Push("A triagem de setor exigiu ou usou os digitos")
    if (ClassificarTipoPopupPelaLinha("devolução para conta: protocolo") != "")
        falhas.Push("A triagem aceitou linha ambigua como um tipo")
    if (ClassificarTipoPopupPelaLinha("mensagem inesperada") != "")
        falhas.Push("A triagem aceitou linha sem rotulo conhecido")

    ; Medido em 2026-10-28: "1008 para conta" foi lido como "para canta" tres vezes.
    ; Sem o setor, a leitura e confirmada como "outro" e o erro nomeia o setor ausente.
    linhaSemSetor := "para canta: 13320774"
    leituraSemSetor := ConfirmarLeiturasComplementaresPopup([linhaSemSetor, linhaSemSetor, linhaSemSetor])
    if (!IsObject(leituraSemSetor) || leituraSemSetor["setorRecebido"] != "")
        falhas.Push("Linha sem setor nao pode produzir setor recebido")
    descricaoSemSetor := DescreverFalhaPopupNaoReconhecido("13320774", linhaSemSetor)
    if (!InStr(descricaoSemSetor, "setor recebido nao foi lido")
        || !InStr(descricaoSemSetor, "68,35,351,78"))
        falhas.Push("A falha sem setor nao nomeou o setor ausente e a regiao OCR")
    ; Pendencia sem protocolo legivel: classe "outro", erro nomeia o protocolo ausente.
    linhaPendenteSemProtocolo := "devolução/recebimento. Protocolo n.º:"
    descricaoPendente := DescreverFalhaPopupNaoReconhecido("13320774", linhaPendenteSemProtocolo)
    if (!InStr(descricaoPendente, "protocolo pendente nao foi lido")
        || !InStr(descricaoPendente, "68,35,351,78"))
        falhas.Push("A falha de pendencia sem protocolo nao nomeou o protocolo ausente e a regiao OCR")
    if InStr(DescreverFalhaPopupNaoReconhecido("13320774", linhaSemSetor), "protocolo pendente")
        falhas.Push("A linha sem setor foi descrita como pendencia")
    descricaoComPrint := DescreverFalhaPopupNaoReconhecido("13320774", "mensagem qualquer", "C:\logs\imagens\a.png")
    if !InStr(descricaoComPrint, "Print do popup: C:\logs\imagens\a.png")
        falhas.Push("A falha nao trouxe o caminho do print quando ele foi salvo")
    if InStr(DescreverFalhaPopupNaoReconhecido("13320774", "mensagem qualquer"), "Print do popup")
        falhas.Push("A falha citou print que nao foi salvo")
    descricaoOutro := DescreverFalhaPopupNaoReconhecido("13320774", "mensagem qualquer")
    if (!InStr(descricaoOutro, "Popup não reconhecido") || !InStr(descricaoOutro, "68,35,351,78"))
        falhas.Push("A falha generica perdeu o texto original ou a regiao OCR")

    linhaPendenteComplementar := "devolução/recehimenta. Protocola n.e: 3350867"
    leituraPendenteComplementar := ConfirmarLeiturasComplementaresPopup([
        linhaPendenteComplementar, linhaPendenteComplementar, linhaPendenteComplementar])
    if (!IsObject(leituraPendenteComplementar)
        || leituraPendenteComplementar["protocoloPendente"] != "3350867")
        falhas.Push("Tres leituras complementares iguais nao confirmaram o protocolo")
    if IsObject(ConfirmarLeiturasComplementaresPopup([
        linhaPendenteComplementar,
        "devolução/recebimento. Protocolo n.e: 3350857",
        linhaPendenteComplementar]))
        falhas.Push("Tres leituras complementares divergentes foram aceitas")

    leituraSetorComplementar := ConfirmarLeiturasComplementaresPopup([
        "356 para conta: 13273872", "356 para conta: 13273872", "356 para conta: 13273872"])
    if (!IsObject(leituraSetorComplementar)
        || leituraSetorComplementar["setorRecebido"] != "356")
        falhas.Push("Tres leituras complementares iguais nao confirmaram o setor")
    if IsObject(ConfirmarLeiturasComplementaresPopup([
        "356 para conta: 13273872", "355 para conta: 13273872", "356 para conta: 13273872"]))
        falhas.Push("Duas leituras iguais nao venceram uma leitura divergente")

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
    ; Duas voltas iguais de pendencia devem ser aceitas.
    leituraPendenteIgual := LeituraConfirmadaPopup(
        [mensagemPendente, mensagemPendente], [linhaPendente, linhaPendente])
    if (!IsObject(leituraPendenteIgual)
        || leituraPendenteIgual["protocoloPendente"] != "3342211")
        falhas.Push("Duas voltas iguais de pendencia nao foram aceitas")
    ; Duas voltas com protocolos diferentes devem ser fatais.
    if IsObject(LeituraConfirmadaPopup(
        [mensagemPendente, mensagemProtocoloCompleto],
        [linhaPendente, linhaProtocoloCompleto]))
        falhas.Push("Duas voltas com protocolos diferentes foram aceitas")
    ; Pendencia com protocolo recuperado pela complementar nas duas voltas e'
    ; aceita (Q15: a complementar pode resgatar o numero).

    if IsObject(LeituraConfirmadaPopup([mensagem, mensagem], ["", ""]))
        falhas.Push("Divergencia foi confirmada sem setor recebido")

    mensagemSetorCompleto := "O Setor 34 esta diferente do Setor recebido 355 "
        . "para conta 13273872"
    linhaSetorDivergente := "356 para conta: 13273872"
    mensagemSetorUm := "Setor no 34 esta diferente do Setor recebido: 355 para conta: 13023847"
    mensagemSetorDois := "Setor no 34 está diferente do setor recebido: 356 para conta: 13023847"
    mensagemPendenteUm := "Documento pendente de devolucao. Protocolo n. 3344225"
    mensagemPendenteDois := "Documento pendente de devolucao. Protocolo n. 3344226"

    ; Volta cujo texto diz 355 e cuja linha diz 356 e' descartada (Q14).
    if IsObject(LeituraConfirmadaPopup(
        [mensagemSetorCompleto, mensagemSetorCompleto],
        [linhaSetorDivergente, linhaSetorDivergente]))
        falhas.Push("Setor divergente entre texto e recorte isolado foi aceito")

    ; Volta com a linha ausente e volta com 356 para conta: a volta sem numero
    ; nao confirma (Q15).
    if IsObject(LeituraConfirmadaPopup(
        [mensagem, mensagem],
        ["", linha]))
        falhas.Push("Volta sem numero confirmou o setor")
    ; Duas voltas com setor recuperado pela complementar devem ser aceitas.
    confirmada := LeituraConfirmadaPopup(
        [mensagem, mensagem],
        [linha, linha])
    if (!IsObject(confirmada)
        || confirmada["texto"] != mensagem
        || confirmada["setorRecebido"] != "356")
        falhas.Push("Duas voltas com setor recuperado nao foram aceitas")

    ; Classes diferentes entre as voltas e' fatal (Q16).
    if IsObject(LeituraConfirmadaPopup([mensagemSetorUm, mensagemPendenteUm]
            , ["", ""]))
        falhas.Push("Classes diferentes entre as voltas foram aceitas")
    ; Tres voltas [certa, errada, errada-igual] devem ser fatais.
    if IsObject(LeituraConfirmadaPopup([mensagem, mensagem, mensagem]
            , [linha, "355 para conta: 13273872", "355 para conta: 13273872"]))
        falhas.Push("Tres voltas com duas erradas iguais foram aceitas")

    if IsObject(LeituraConfirmadaPopup(
        [mensagem, mensagem],
        [linha, "355 para conta: 13273872"]))
        falhas.Push("Setores complementares divergentes foram aceitos")

    ; Medido em 2026-11-26: a triagem em 128 leu "392 para canta: 13374439" e o 160
    ; leu tres vezes "para conta: 1 33744-39", sem setor. O 160 sozinho nao confirma
    ; numero; a cascata tenta o 128 depois dele e so no setor.
    linhaSemSetor160 := "para conta: 1 33744-39"
    leituraSemSetor160 := ConfirmarLeiturasComplementaresPopup(
        [linhaSemSetor160, linhaSemSetor160, linhaSemSetor160])
    if (NumeroConfirmadoDaClasse(leituraSemSetor160, "setor") != "")
        falhas.Push("O 160 sem setor produziu numero de setor")
    leituraSetor128 := ConfirmarLeiturasComplementaresPopup([
        "392 para canta: 13374439", "392 para canta: 13374439", "392 para canta: 13374439"])
    if (NumeroConfirmadoDaClasse(leituraSetor128, "setor") != "392")
        falhas.Push("As tres leituras em 128 nao confirmaram o setor 392")
    if (NumeroConfirmadoDaClasse(leituraSetor128, "pendente") != "")
        falhas.Push("Setor confirmado virou protocolo pendente")
    if (NumeroConfirmadoDaClasse("", "setor") != "")
        falhas.Push("Leitura nao confirmada produziu numero")
    limiaresSetor := LimiaresConfirmacaoPopup("setor")
    if (limiaresSetor.Length != 2 || limiaresSetor[1] != 160 || limiaresSetor[2] != 128)
        falhas.Push("Setor deveria tentar 160 e depois 128")
    limiaresPendente := LimiaresConfirmacaoPopup("pendente")
    if (limiaresPendente.Length != 1 || limiaresPendente[1] != 128)
        falhas.Push("Pendencia deveria tentar so o 128")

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
