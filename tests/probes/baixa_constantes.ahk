#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\telas\baixa_documentos\constantes.ahk

probe_marcador := A_Temp "\Praxis\baixa_constantes-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if (MV_JANELA_MOVDOC != "Movimentação ahk_exe ifrun60.EXE"
        || BAIXA_TITULO != "Protocolação de Baixa de Documentos"
        || BAIXA_ATALHO != "{Alt down}mpb{Alt up}"
        || BAIXA_CAMPO_PROTOCOLO != "Edit1"
        || BAIXA_BOTAO_F8 != "ui60Viewcore_W3218"
        || BAIXA_BOTAO_F10 != "ui60Viewcore_W3215"
        || BAIXA_BOTAO_SAIR != "ui60Viewcore_W323")
        throw Error("Seletores da tela Baixa divergem dos valores aprovados")
    if (BAIXA_CHECK_DEVOLVIDO.Length != 4 || BAIXA_CHECK_RECEBIDO.Length != 4
        || BAIXA_GRID_LINHAS_Y.Length != 4
        || BAIXA_GRID_CONTA_X != 252 || BAIXA_GRID_CONVENIO_X != 491)
        throw Error("Geometria da grid Baixa diverge dos valores aprovados")
    if (MV_AREA_FAIXA_STATUS[1] != 0 || MV_AREA_FAIXA_STATUS[2] != 643
        || MV_AREA_FAIXA_STATUS[3] != 378 || MV_AREA_FAIXA_STATUS[4] != 659)
        throw Error("Area ImageSearch Baixa diverge dos valores aprovados")
    FileAppend("OK: baixa_constantes`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: baixa_constantes")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: baixa_constantes`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
