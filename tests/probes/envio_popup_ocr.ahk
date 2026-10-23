#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\ocr\ocr.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\telas\envio_documentos\constantes.ahk
#Include ..\..\lib\telas\envio_documentos\auxiliares.ahk
#Include ..\..\lib\telas\envio_documentos\partes.ahk

; EDITAR ANTES DE RODAR (opcional): valor esperado do setor/protocolo.
; Sem valor preenchido, o probe so relata e nao reprova.
RONDADA_ESPERADO := ""

probe_saida := A_Temp "\Praxis\envio_popup_ocr-" A_ScriptHwnd ".txt"
probe_marcador := A_Temp "\Praxis\envio_popup_ocr-" A_ScriptHwnd ".status.txt"
DirCreate(A_Temp "\Praxis")

relatorio := ""
falha := ""
try {
    hwnd := WinExist(MV_MODAL_MENSAGEM)
    if !hwnd
        throw Error("Popup Mensagem ao Usuário do MV 2000 não está aberto")

    WinGetClientPos(&clientX, &clientY, &clientWidth, &clientHeight, "ahk_id " hwnd)
    relatorio := "HWND=" hwnd " client=" clientWidth "x" clientHeight "`n"

    for leituraConfig in LeiturasPopupConfiguradas() {
        VerificarParada()
        inicioLeitura := A_TickCount
        mensagem := Trim(LerRegiaoOcr(hwnd, leituraConfig["x"], leituraConfig["y"]
            , leituraConfig["largura"], leituraConfig["altura"], leituraConfig["escala"]).Text)
        relatorio .= "volta=" leituraConfig["nome"] " escala=" leituraConfig["escala"]
            . " monocromatico=0 tempo=" ((A_TickCount - inicioLeitura) & 0xFFFFFFFF) "ms"
            . " texto=[" mensagem "]`n"
        Sleep(ENVIO_OCR_INTERVALO_CONFIRMACAO_MS)
    }

    configuracaoComplementar := LeituraComplementarConfigurada()
    inicioComplementar := A_TickCount
    linhaComplementar := Trim(LerRegiaoOcr(hwnd
        , configuracaoComplementar["x"], configuracaoComplementar["y"]
        , configuracaoComplementar["largura"], configuracaoComplementar["altura"]
        , configuracaoComplementar["escala"]
        , configuracaoComplementar["monocromatico"]).Text)
    relatorio .= "complementar escala=" configuracaoComplementar["escala"]
        . " monocromatico=" configuracaoComplementar["monocromatico"]
        . " tempo=" ((A_TickCount - inicioComplementar) & 0xFFFFFFFF) "ms"
        . " texto=[" linhaComplementar "]`n"

    leituraConfirmada := LerMensagemDeErro()
    relatorio .= "leituraConfirmada setor=[" leituraConfirmada["setorRecebido"]
        . "] protocolo=[" leituraConfirmada["protocoloPendente"]
        . "] textoCompleto=[" leituraConfirmada["texto"] "]`n"

    if (RONDADA_ESPERADO != "" && leituraConfirmada["setorRecebido"] != RONDADA_ESPERADO
        && leituraConfirmada["protocoloPendente"] != RONDADA_ESPERADO)
        throw Error("A leitura confirmada nao recuperou o valor esperado: "
            . RONDADA_ESPERADO)
} catch as erro {
    falha := erro.Message
}

FileAppend(relatorio (falha = "" ? "" : "FALHA=" falha "`n"), probe_saida, "UTF-8")
FileAppend(falha = "" ? "OK: envio_popup_ocr`n" : "FAIL: envio_popup_ocr`n" falha "`n"
    , probe_marcador, "UTF-8")
ExitApp(falha = "" ? 0 : 1)

; Dublês: `partes.ahk` reage ao popup do MV chamando o fluxo da Baixa e
; reentrando no envio. Nenhum caminho exercitado por este probe passa por aqui.
BaixarProtocolo(protocolo, coletarContas := true) {
    throw Error("BaixarProtocolo nao exercitado neste probe", "BaixarProtocolo")
}

EnviarContasDocumentos(contas, setorAtual, setorEnvio, tipo, imprimir := false, quantidadeCopias := "", podeFechar := "") {
    throw Error("EnviarContasDocumentos nao exercitado neste probe", "EnviarContasDocumentos")
}