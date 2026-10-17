#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\telas\janela_impressao\constantes.ahk

probe_marcador := A_Temp "\Praxis\impressao_constantes-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if (IMPRESSAO_TITULO_RELATORIO != "Relatório de Atendimentos da Remessa"
        || IMPRESSAO_JANELA_RELATORIO != "Relatório de Atendimentos da Remessa ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE")
        throw Error("Seletores da tela de atendimentos divergem dos valores aprovados")
    if (IMPRESSAO_TITULO_ENVIO != "Relatório de Registro de Envio"
        || IMPRESSAO_JANELA_ENVIO != "Relatório de Registro de Envio ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE")
        throw Error("Seletores da tela de registro de envio divergem dos valores aprovados")
    if (IMPRESSAO_CAMPO_COPIAS != "Edit1" || IMPRESSAO_COPIAS_NA_TELA != "2")
        throw Error("Campo e valor padrao de Quant. Copias divergem dos valores aprovados")
    if (IMPRESSAO_BOTAO_IMPRIMIR != "Button2"
        || IMPRESSAO_JANELA_FUNDO != "Operação de Fundo dos Relatórios ahk_class RWRBE_WINCLASS ahk_exe RWRBE60.EXE"
        || IMPRESSAO_JANELA_ANDAMENTO != "Andamento do Relatório ahk_class ui60Modal_W32 ahk_exe RWRBE60.EXE")
        throw Error("Seletores compartilhados de impressao divergem dos valores aprovados")
    if (IMPRESSAO_AUSENCIA_ANDAMENTO_ESTAVEL_MS != Configuracao.AusenciaEstavelMs
        || IMPRESSAO_ROTULO_ITEM != "Impressão | —")
        throw Error("Espera de ausencia e rotulo do item divergem dos valores aprovados")
    FileAppend("OK: impressao_constantes`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: impressao_constantes")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: impressao_constantes`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
