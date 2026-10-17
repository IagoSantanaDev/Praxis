#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\telas\relatorio_personalizado\constantes.ahk

probe_marcador := A_Temp "\Praxis\relatorio_constantes-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    ; Atalhos e seletores do MV nao tem como ser conferidos em probe: o que o
    ; probe faz e prender os valores aprovados, como baixa_constantes, para que
    ; edicao acidental nao passe em silencio.
    if (MV_JANELA_FFCV != "Faturamento ahk_exe ifrun60.EXE")
        throw Error("Janela do FFCV diverge do valor aprovado")
    if (RELATORIO_JANELA_MODAL != "Relatórios Personalizado ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"
        || RELATORIO_CAMPO_ROTULO != "Edit1"
        || RELATORIO_BOTAO_EXECUTAR != "Button2"
        || RELATORIO_BOTAO_SAIR != "Button1"
        || RELATORIO_ALTALHO != "{Alt down}e{Alt up}{Enter}{Enter}")
        throw Error("Seletores do modal divergem dos valores aprovados")
    if (RELATORIO_JANELA_GERADOR != "ahk_class TFPrincipal ahk_exe EXECUTASQL.exe"
        || RELATORIO_CAMPO_TEXTO != "TEdit1"
        || RELATORIO_BOTAO_GERAR != "TBitBtn2")
        throw Error("Seletores do gerador divergem dos valores aprovados")
    if (RELATORIO_JANELA_SALVAR != "Salvar como ahk_class #32770 ahk_exe EXECUTASQL.exe"
        || RELATORIO_CAMPO_CAMINHO != "Edit1"
        || RELATORIO_BOTAO_SALVAR != "Button2")
        throw Error("Seletores da janela Salvar como divergem dos valores aprovados")
    if (RELATORIO_JANELA_CONCLUSAO != "Information ahk_class TMessageForm ahk_exe EXECUTASQL.exe"
        || RELATORIO_BOTAO_OK != "TButton1")
        throw Error("Seletores da confirmacao divergem dos valores aprovados")
    FileAppend("OK: relatorio_constantes`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: relatorio_constantes")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: relatorio_constantes`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
