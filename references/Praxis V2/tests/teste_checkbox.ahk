#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================
; TESTE: checkbox via ClassNN   (F8 executa)
; Ative a janela do MV antes de apertar F8.
; ============================================================

TestCheckbox() {

    classNN := "TCheckBox1" ; <-- altere

    ; TRUE = marcar, FALSE = desmarcar
    novoEstado := true      ; <-- altere para false se quiser desmarcar

    ; Fixa a janela pelo HWND: este teste mostra um MsgBox no meio,
    ; e com "A" a janela alvo passaria a ser o próprio MsgBox.
    hwnd := WinExist("A")
    if !hwnd {
        MsgBox("Nenhuma janela ativa.")
        return false
    }
    janela := "ahk_id " hwnd

    ; --------------------------------------------------------
    ; ESTADO ATUAL
    ; --------------------------------------------------------

    try {
        estadoAtual := ControlGetChecked(classNN, janela)
    }
    catch Error as e {
        MsgBox(
            "ERRO AO LER CHECKBOX:`n`n"
            e.Message
        )
        return false
    }

    estadoTexto := estadoAtual ? "MARCADO" : "DESMARCADO"

    MsgBox(
        "Estado atual:`n`n"
        "ClassNN: " classNN "`n"
        "Estado: " estadoTexto
    )

    ; --------------------------------------------------------
    ; ALTERAR
    ; --------------------------------------------------------

    try {
        ControlSetChecked(novoEstado, classNN, janela)
    }
    catch Error as e {
        MsgBox(
            "ERRO AO ALTERAR CHECKBOX:`n`n"
            e.Message
        )
        return false
    }

    ; --------------------------------------------------------
    ; CONFIRMAR
    ; --------------------------------------------------------

    try {
        estadoDepois := ControlGetChecked(classNN, janela)
    }
    catch Error as e {
        MsgBox(
            "ALTEROU, MAS NÃO CONSEGUIU LER O ESTADO:`n`n"
            e.Message
        )
        return false
    }

    if (estadoDepois = novoEstado) {
        MsgBox(
            "OK! Checkbox alterado.`n`n"
            "ClassNN: " classNN
        )
        return true
    }

    MsgBox(
        "FALHA!`n`n"
        "Estado solicitado: " novoEstado "`n"
        "Estado obtido: " estadoDepois
    )
    return false
}

F8::TestCheckbox()
