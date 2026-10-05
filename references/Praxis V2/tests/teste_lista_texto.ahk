#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================
; TESTE: selecionar item de lista/combo por TEXTO   (F8 executa)
; Ative a janela do MV antes de apertar F8.
; ============================================================

TestListByText() {

    classNN := "TComboBox1"  ; <-- altere
    opcao := "Hospitalar"    ; <-- altere

    hwnd := WinExist("A")
    if !hwnd {
        MsgBox("Nenhuma janela ativa.")
        return false
    }
    janela := "ahk_id " hwnd

    try {
        ControlChoose(opcao, classNN, janela)
    }
    catch Error as e {
        MsgBox(
            "ERRO AO SELECIONAR:`n`n"
            "ClassNN: " classNN "`n"
            "Opção: " opcao "`n`n"
            e.Message
        )
        return false
    }

    ; Confirma lendo a opção selecionada de volta. Se houver itens com
    ; nomes parecidos, o "Obtido" mostra qual realmente ficou marcado.
    try {
        opcaoAtual := ControlGetChoice(classNN, janela)
    }
    catch Error as e {
        MsgBox(
            "SELECIONOU, MAS NÃO CONSEGUIU LER A OPÇÃO:`n`n"
            e.Message
        )
        return false
    }

    if (StrCompare(opcaoAtual, opcao) = 0) {
        MsgBox(
            "OK! Opção selecionada.`n`n"
            "ClassNN: " classNN "`n"
            "Opção: " opcaoAtual
        )
        return true
    }

    MsgBox(
        "FALHA!`n`n"
        "ClassNN: " classNN "`n"
        "Esperado: " opcao "`n"
        "Obtido: " opcaoAtual
    )
    return false
}

F8::TestListByText()
