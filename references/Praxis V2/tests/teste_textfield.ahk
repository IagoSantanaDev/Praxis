#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================
; TESTE: escrever em TextField via ClassNN   (F8 executa)
; Ative a janela do MV antes de apertar F8.
; ============================================================

TestTextField() {

    classNN := "TEdit1"        ; <-- altere
    textoDesejado := "1234567" ; <-- altere

    timeout := 3000            ; 3 segundos
    intervalo := 20            ; verifica a cada 20 ms

    ; Fixa a janela pelo HWND no momento do F8, para o teste não
    ; depender de qual janela estará ativa depois (ex.: um MsgBox).
    hwnd := WinExist("A")
    if !hwnd {
        MsgBox("Nenhuma janela ativa.")
        return false
    }
    janela := "ahk_id " hwnd

    inicio := A_TickCount

    ; --------------------------------------------------------
    ; 1. LIMPAR
    ; --------------------------------------------------------

    try {
        ControlSetText("", classNN, janela)
    }
    catch Error as e {
        MsgBox(
            "ERRO AO LIMPAR`n`n"
            e.Message
        )
        return false
    }

    ; --------------------------------------------------------
    ; 2. ENVIAR TEXTO
    ; --------------------------------------------------------

    try {
        ControlSetText(textoDesejado, classNN, janela)
    }
    catch Error as e {
        MsgBox(
            "ERRO AO ENVIAR TEXTO`n`n"
            e.Message
        )
        return false
    }

    ; --------------------------------------------------------
    ; 3. VERIFICAR
    ; --------------------------------------------------------

    loop {

        try {
            textoAtual := ControlGetText(classNN, janela)
        }
        catch Error as e {
            MsgBox(
                "ERRO AO LER TEXTFIELD`n`n"
                e.Message
            )
            return false
        }

        ; SUCESSO (comparação exata, diferencia maiúsculas e minúsculas)
        if StrCompare(textoAtual, textoDesejado, "On") = 0 {
            MsgBox(
                "OK!`n`n"
                "ClassNN: " classNN "`n"
                "Esperado: " textoDesejado "`n"
                "Obtido: " textoAtual "`n"
                "Tempo: " (A_TickCount - inicio) " ms"
            )
            return true
        }

        ; TIMEOUT
        if (A_TickCount - inicio >= timeout) {
            MsgBox(
                "FALHA!`n`n"
                "ClassNN: " classNN "`n"
                "Esperado: " textoDesejado "`n"
                "Obtido: " textoAtual "`n"
                "Tempo limite: " timeout " ms"
            )
            return false
        }

        Sleep(intervalo)
    }
}

F8::TestTextField()
