#Requires AutoHotkey v2.0
#SingleInstance Force

; Prende os seletores medidos no Window Spy. Um ClassNN trocado aqui muda o que
; o MV recebe sem erro visivel, e o probe e o unico lugar que denuncia.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\telas\tiss_xml\constantes.ahk

probe_marcador := A_Temp "\Praxis\tiss_constantes-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if (TISS_TITULO != "Monitoração de Faturamento - TISS"
        || TISS_ATALHO != "{Alt down}lmm{Enter}{Alt up}")
        throw Error("Seletores da janela divergem dos valores aprovados")

    if (TISS_CAMPO_REMESSA != "Edit4"
        || TISS_CAMPO_CAMINHO != "Edit1")
        throw Error("Campos divergem dos valores aprovados")

    if (TISS_BOTAO_EXECUTAR != "ui60Viewcore_W3218"
        || TISS_BOTAO_FECHAR != "ui60Viewcore_W323")
        throw Error("Botoes da tela de consulta divergem dos valores aprovados")

    ; Button7 aparece nas duas telas por medicao separada: e o "&1 Faturamento"
    ; na primeira e o "Voltar" na embarcada.
    if (TISS_BOTAO_FATURAMENTO != "Button7"
        || TISS_BOTAO_VOLTAR != "Button7"
        || TISS_BOTAO_VISUALIZAR != "Button4")
        throw Error("Botoes da tela do XML divergem dos valores aprovados")

    if (TISS_ROTULO_SUBSTITUIR != "&Sim"
        || TISS_ROTULO_NAO_ABRIR != "&Não")
        throw Error("Rotulos do popup divergem dos valores aprovados")

    if (TISS_TABS_CAMPO_REMESSA != 5
        || TISS_TIMEOUT_TELA_XML_MS != 180000
        || TISS_AUSENCIA_PAINEL_MS != Configuracao.AusenciaEstavelMs)
        throw Error("Tabs, prazo da tela embarcada e ausencia do painel divergem dos valores aprovados")

    FileAppend("OK: tiss_constantes`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: tiss_constantes")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: tiss_constantes`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
