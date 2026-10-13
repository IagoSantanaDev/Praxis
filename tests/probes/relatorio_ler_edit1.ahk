#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\telas\relatorio_personalizado\constantes.ahk

try {
    hwnd := WinExist(RELATORIO_JANELA_MODAL)
    if !hwnd
        throw Error("A janela Relatórios Personalizado não está aberta.")

    texto := ControlGetText(RELATORIO_CAMPO_ROTULO, "ahk_id " hwnd)
    MsgBox("Texto do Edit1 (entre >>> e <<<):`n>>>`n" texto "`n<<<"
        , "Leitura do Edit1")
    ExitApp()
} catch Any as erro {
    MsgBox("Não consegui ler o Edit1:`n" erro.Message, "Leitura do Edit1", "Iconx")
    ExitApp(1)
}
