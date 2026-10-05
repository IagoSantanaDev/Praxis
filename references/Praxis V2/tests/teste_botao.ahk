#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================
; TESTE: ativar botão via ClassNN   (F8 executa)
; Ative a janela do MV antes de apertar F8.
;
; Atenção: ControlClick só prova que o clique foi ENVIADO. Para saber
; se surtiu efeito, confira a tela (ou use MV_WaitTelaSaiuEx depois).
; ============================================================

TestButton() {

    classNN := "TBitBtn2" ; <-- altere

    hwnd := WinExist("A")
    if !hwnd {
        MsgBox("Nenhuma janela ativa.")
        return false
    }
    janela := "ahk_id " hwnd

    try {
        ControlClick(classNN, janela)
    }
    catch Error as e {
        MsgBox(
            "ERRO:`n`n"
            e.Message
        )
        return false
    }

    MsgBox(
        "ControlClick enviado.`n`n"
        "ClassNN: " classNN
    )
    return true
}

F8::TestButton()
