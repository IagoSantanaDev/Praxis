#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================
; TESTE: selecionar item de lista/combo por ÍNDICE   (F8 executa)
; Ative a janela do MV antes de apertar F8. Índice começa em 1.
; ============================================================

TestListByIndex() {

    classNN := "TComboBox1" ; <-- altere
    indice := 3             ; <-- altere

    hwnd := WinExist("A")
    if !hwnd {
        MsgBox("Nenhuma janela ativa.")
        return false
    }
    janela := "ahk_id " hwnd

    try {
        ControlChoose(indice, classNN, janela)
    }
    catch Error as e {
        MsgBox(
            "ERRO AO SELECIONAR:`n`n"
            e.Message
        )
        return false
    }

    ; Confirma lendo o índice selecionado de volta
    try {
        indiceAtual := ControlGetIndex(classNN, janela)
    }
    catch Error as e {
        MsgBox(
            "SELECIONOU, MAS NÃO CONSEGUIU LER O ÍNDICE:`n`n"
            e.Message
        )
        return false
    }

    if (indiceAtual = indice) {
        MsgBox(
            "OK! Opção selecionada.`n`n"
            "ClassNN: " classNN "`n"
            "Índice: " indiceAtual
        )
        return true
    }

    MsgBox(
        "FALHA!`n`n"
        "ClassNN: " classNN "`n"
        "Esperado: " indice "`n"
        "Obtido: " indiceAtual
    )
    return false
}

F8::TestListByIndex()
