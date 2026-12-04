#Requires AutoHotkey v2.0
#SingleInstance Force

; Prende os seletores medidos no Window Spy. Um ClassNN trocado aqui muda o que
; o MV recebe sem erro visivel, e o probe e o unico lugar que denuncia.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\telas\fechar_remessa\constantes.ahk

probe_marcador := A_Temp "\Praxis\fechamento_constantes-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if (FECHAMENTO_TITULO != "Cadastro: Faturas e Remessas"
        || FECHAMENTO_JANELA != "Cadastro: Faturas e Remessas ahk_class ui60MDIroot_W32 ahk_exe ifrun60.EXE"
        || FECHAMENTO_ATALHO != "{Alt down}l{e}{Alt up}")
        throw Error("Seletores da janela divergem dos valores aprovados")

    if (FECHAMENTO_CAMPO_REMESSA_ABERTA != "Edit4"
        || FECHAMENTO_CAMPO_DATA != "Edit1")
        throw Error("Campos divergem dos valores aprovados")

    if (FECHAMENTO_CHECK_SEM_FATURAS != "Button3"
        || FECHAMENTO_BOTAO_CONFIRMAR != "Button10"
        || FECHAMENTO_BOTAO_AVISO_ANO != "Button1"
        || FECHAMENTO_BOTAO_ATENDIMENTOS != "Button3"
        || FECHAMENTO_ROTULO_ATENDIMENTOS != "&4 - Atendimentos da Remessa"
        || FECHAMENTO_BOTAO_RETORNA != "Button1"
        || FECHAMENTO_BOTAO_FECHAR != "ui60Viewcore_W326")
        throw Error("Botoes divergem dos valores aprovados")

    if (Configuracao.AusenciaEstavelMs != 200)
        throw Error("Ausencia estavel diverge do valor aprovado")

    FileAppend("OK: fechamento_constantes`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: fechamento_constantes")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: fechamento_constantes`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
