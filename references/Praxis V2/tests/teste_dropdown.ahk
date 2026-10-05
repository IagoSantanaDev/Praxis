#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================
; TESTE: dropdown por texto, com confirmação e timeout   (F8 executa)
; Ative a janela do MV antes de apertar F8.
; ============================================================

TestDropdown() {

    classNN := "TComboBox1"      ; <-- altere
    opcaoDesejada := "Hospitalar" ; <-- altere
    timeout := 3000
    intervalo := 20

    hwnd := WinExist("A")
    if !hwnd {
        MsgBox("Nenhuma janela ativa.")
        return false
    }
    janela := "ahk_id " hwnd

    inicio := A_TickCount

    ; Seleciona diretamente pelo texto
    try {
        ControlChoose(opcaoDesejada, classNN, janela)
    }
    catch Error as e {
        MsgBox(
            "ERRO AO SELECIONAR DROPDOWN`n`n"
            "ClassNN: " classNN "`n"
            "Opção: " opcaoDesejada "`n`n"
            e.Message
        )
        return false
    }

    ; Confirma se realmente ficou selecionado
    loop {
        try {
            opcaoAtual := ControlGetChoice(classNN, janela)
        }
        catch Error as e {
            MsgBox(
                "ERRO AO LER DROPDOWN`n`n"
                e.Message
            )
            return false
        }

        if (StrCompare(opcaoAtual, opcaoDesejada) = 0) {
            MsgBox(
                "OK! Dropdown alterado.`n`n"
                "ClassNN: " classNN "`n"
                "Esperado: " opcaoDesejada "`n"
                "Obtido: " opcaoAtual "`n"
                "Tempo: " (A_TickCount - inicio) " ms"
            )
            return true
        }

        if (A_TickCount - inicio >= timeout) {
            MsgBox(
                "FALHA!`n`n"
                "ClassNN: " classNN "`n"
                "Esperado: " opcaoDesejada "`n"
                "Obtido: " opcaoAtual "`n"
                "Tempo limite: " timeout " ms"
            )
            return false
        }

        Sleep(intervalo)
    }
}

F8::TestDropdown()
