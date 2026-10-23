#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\telas\envio_documentos\constantes.ahk

probe_marcador := A_Temp "\Praxis\envio_constantes-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if (ENVIO_TITULO != "Protocolação de Envio de Documentos"
        || ENVIO_ATALHO != "{Alt down}mpe{Alt up}"
        || ENVIO_CAMPO_SETOR != "Edit1"
        || ENVIO_CHECK_CODIGO_BARRAS != "Button2"
        || ENVIO_COMBO_TIPO != "ComboBox5"
        || ENVIO_BOTAO_EXCLUIR != "ui60Viewcore_W3211"
        || ENVIO_BOTAO_SALVAR != "ui60Viewcore_W3215"
        || ENVIO_BOTAO_FECHAR != "ui60Viewcore_W323"
        || ENVIO_BOTAO_IMPRIMIR != "Button3")
        throw Error("Seletores da tela Envio divergem dos valores aprovados")
    if (ENVIO_OCR_X != 76 || ENVIO_OCR_Y != 20
        || ENVIO_OCR_LARGURA != 310 || ENVIO_OCR_ALTURA != 33
        || ENVIO_OCR_ESCALA != 2 || ENVIO_OCR_ESCALA_CONFERENCIA != 2
        || ENVIO_OCR_ESCALA_ALTERNATIVA != 3
        || (ENVIO_OCR_ESCALA = ENVIO_OCR_ESCALA_ALTERNATIVA)
        || ENVIO_OCR_INTERVALO_CONFIRMACAO_MS != 150
        || ENVIO_OCR_COMPLEMENTAR_X != 61 || ENVIO_OCR_COMPLEMENTAR_Y != 32
        || ENVIO_OCR_COMPLEMENTAR_LARGURA != 325 || ENVIO_OCR_COMPLEMENTAR_ALTURA != 25
        || ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO != 128)
        throw Error("Regiao OCR do popup diverge dos cantos Client informados")
    if (ENVIO_PROTOCOLO_X != 60 || ENVIO_PROTOCOLO_Y != 115)
        throw Error("Celula do protocolo diverge do valor medido no protocolar da V2")
    if (MV_AREA_FAIXA_STATUS[1] != 0 || MV_AREA_FAIXA_STATUS[2] != 643
        || MV_AREA_FAIXA_STATUS[3] != 378 || MV_AREA_FAIXA_STATUS[4] != 659)
        throw Error("Area ImageSearch Envio diverge dos valores aprovados")
    if (ENVIO_TIPO_ROTULOS.Count != 2
        || ENVIO_TIPO_ROTULOS["ambulatorial"] != "A"
        || ENVIO_TIPO_ROTULOS["hospitalar"] != "H")
        throw Error("Mapa de tipo divergem dos valores aprovados")
    FileAppend("OK: envio_constantes`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: envio_constantes")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: envio_constantes`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
