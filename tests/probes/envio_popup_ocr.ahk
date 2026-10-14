#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\ocr\ocr.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\telas\envio_documentos\constantes.ahk
#Include ..\..\lib\telas\envio_documentos\auxiliares.ahk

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
    if (ENVIO_OCR_X + ENVIO_OCR_LARGURA > clientWidth
        || ENVIO_OCR_Y + ENVIO_OCR_ALTURA > clientHeight)
        throw Error("Recorte OCR excede client " clientWidth "x" clientHeight)

    relatorio := "HWND=" hwnd " client=" clientWidth "x" clientHeight
        . " recorte=" ENVIO_OCR_X "," ENVIO_OCR_Y "," ENVIO_OCR_LARGURA "," ENVIO_OCR_ALTURA "`n"
    for escala in [2, 3, 4, 5, 6, 7] {
        resultado := LerRegiaoOcr(hwnd, ENVIO_OCR_X, ENVIO_OCR_Y
            , ENVIO_OCR_LARGURA, ENVIO_OCR_ALTURA, escala)
        texto := Trim(resultado.Text)
        setor := ExtrairSetorRecebido(texto)
        protocolo := ExtrairProtocoloPendente(texto)
        relatorio .= "escala=" escala " texto=[" texto "] setor=[" setor "] protocolo=[" protocolo "]`n"
    }
    primeiraEscala2 := LerRegiaoOcr(hwnd, ENVIO_OCR_X, ENVIO_OCR_Y
        , ENVIO_OCR_LARGURA, ENVIO_OCR_ALTURA, 2)
    Sleep(150)
    segundaEscala2 := LerRegiaoOcr(hwnd, ENVIO_OCR_X, ENVIO_OCR_Y
        , ENVIO_OCR_LARGURA, ENVIO_OCR_ALTURA, 2)
    Sleep(150)
    terceiraEscala2 := LerRegiaoOcr(hwnd, ENVIO_OCR_X, ENVIO_OCR_Y
        , ENVIO_OCR_LARGURA, ENVIO_OCR_ALTURA, 2)
    relatorio .= "escala2_leitura1=[" Trim(primeiraEscala2.Text) "] setor=[" ExtrairSetorRecebido(primeiraEscala2.Text) "]`n"
    relatorio .= "escala2_leitura2=[" Trim(segundaEscala2.Text) "] setor=[" ExtrairSetorRecebido(segundaEscala2.Text) "]`n"
    relatorio .= "escala2_leitura3=[" Trim(terceiraEscala2.Text) "] setor=[" ExtrairSetorRecebido(terceiraEscala2.Text) "]`n"
    leituraConfigurada1 := LerRegiaoOcr(hwnd, ENVIO_OCR_X, ENVIO_OCR_Y
        , ENVIO_OCR_LARGURA, ENVIO_OCR_ALTURA, ENVIO_OCR_ESCALA)
    Sleep(150)
    leituraConfigurada2 := LerRegiaoOcr(hwnd, ENVIO_OCR_X, ENVIO_OCR_Y
        , ENVIO_OCR_LARGURA, ENVIO_OCR_ALTURA, ENVIO_OCR_ESCALA_CONFERENCIA)
    setorConfigurado1 := ExtrairSetorRecebido(leituraConfigurada1.Text)
    setorConfigurado2 := ExtrairSetorRecebido(leituraConfigurada2.Text)
    relatorio .= "escalasConfiguradas=" ENVIO_OCR_ESCALA "/" ENVIO_OCR_ESCALA_CONFERENCIA
        . " setores=" setorConfigurado1 "/" setorConfigurado2 "`n"
    if (setorConfigurado1 != "356" || setorConfigurado2 != "356")
        throw Error("As escalas configuradas nao reconheceram 356: " setorConfigurado1 " / " setorConfigurado2)
} catch as erro {
    falha := erro.Message
}

FileAppend(relatorio (falha = "" ? "" : "FALHA=" falha "`n"), probe_saida, "UTF-8")
FileAppend(falha = "" ? "OK: envio_popup_ocr`n" : "FAIL: envio_popup_ocr`n" falha "`n"
    , probe_marcador, "UTF-8")
ExitApp(falha = "" ? 0 : 1)