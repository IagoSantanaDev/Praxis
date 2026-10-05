#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================
; ImageSearch Template Collector (AutoHotkey v2)
;
; F8  = Seleciona uma região: aperte e arraste o botão esquerdo
; F9  = Captura a janela sob o mouse
; F10 = Captura a tela principal inteira
; Esc = Cancela a seleção (só enquanto uma seleção está ativa)
;
; Os PNG vão para a pasta ImageSearch, ao lado do script.
; ============================================================

SetWorkingDir(A_ScriptDir)
CoordMode("Mouse", "Screen")

global CaptureDir := A_ScriptDir "\ImageSearch"
global Selecting := false
global SelectionGui := 0

if !DirExist(CaptureDir)
    DirCreate(CaptureDir)

; ------------------------------------------------------------
; Hotkeys (ficam depois do código de inicialização)
; ------------------------------------------------------------

F8::CaptureRegion()
F9::CaptureWindowUnderMouse()
F10::CaptureFullScreen()

; Só existem enquanto uma seleção está ativa. Assim o Esc continua
; funcionando normalmente nos outros programas, e o clique de arrastar
; não chega à janela que está embaixo (não clica em botões do MV).
#HotIf Selecting
*LButton:: {
    return
}
Esc::CancelSelection()
#HotIf


; ============================================================
; F8 - SELEÇÃO MANUAL
; ============================================================

CaptureRegion() {
    global Selecting, SelectionGui

    if Selecting
        return

    Selecting := true
    SelectionGui := 0
    ok := false
    startX := 0
    startY := 0
    endX := 0
    endY := 0

    try {
        Aviso("Segure o botão esquerdo e arraste. Esc cancela.")

        ; 1. espera o botão ser apertado (30 s no máximo)
        t0 := A_TickCount
        while (Selecting && !GetKeyState("LButton", "P")) {
            if (A_TickCount - t0 > 30000)
                Selecting := false
            Sleep(10)
        }
        if !Selecting
            return

        MouseGetPos(&startX, &startY)
        endX := startX
        endY := startY

        ; Moldura semitransparente. -DPIScale: coordenadas em pixels reais.
        SelectionGui := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20 -DPIScale")
        SelectionGui.BackColor := "Red"
        SelectionGui.Show("x" startX " y" startY " w1 h1 NoActivate")
        WinSetTransparent(100, "ahk_id " SelectionGui.Hwnd)

        ; 2. enquanto o botão estiver apertado, a moldura acompanha o mouse
        while (Selecting && GetKeyState("LButton", "P")) {
            MouseGetPos(&endX, &endY)
            WinMove(
                Min(startX, endX),
                Min(startY, endY),
                Max(Abs(endX - startX), 1),
                Max(Abs(endY - startY), 1),
                "ahk_id " SelectionGui.Hwnd
            )
            Sleep(10)
        }

        ; Se o Esc cancelou, Selecting já está false
        ok := Selecting
    }
    finally {
        if SelectionGui {
            try SelectionGui.Destroy()
            SelectionGui := 0
        }
        Selecting := false
        ToolTip()
    }

    if !ok
        return

    x := Min(startX, endX)
    y := Min(startY, endY)
    w := Abs(endX - startX)
    h := Abs(endY - startY)

    ; Evita captura acidental
    if (w < 2 || h < 2)
        return

    ; Dá tempo de a moldura sumir da tela antes de copiar os pixels
    Sleep(60)
    SaveScreenRegion(x, y, w, h)
}

CancelSelection() {
    global Selecting
    Selecting := false
    Aviso("Captura cancelada.")
}


; ============================================================
; F9 - JANELA SOB O MOUSE
; ============================================================

CaptureWindowUnderMouse() {
    ; MouseGetPos já devolve a janela de nível superior sob o cursor
    MouseGetPos(, , &hwnd)

    if !hwnd {
        MsgBox("Não foi possível identificar a janela.")
        return
    }

    if (WinGetMinMax("ahk_id " hwnd) = -1) {
        MsgBox("A janela está minimizada.")
        return
    }

    if !GetVisibleRect(hwnd, &x, &y, &w, &h) {
        MsgBox("A janela possui dimensões inválidas.")
        return
    }

    SaveScreenRegion(x, y, w, h)
}

; Retângulo visível da janela. No Windows 10/11, WinGetPos inclui bordas
; invisíveis (cerca de 7 px); DWMWA_EXTENDED_FRAME_BOUNDS (9) não.
GetVisibleRect(hwnd, &x, &y, &w, &h) {
    rc := Buffer(16, 0)
    hr := DllCall("dwmapi\DwmGetWindowAttribute"
        , "Ptr", hwnd, "UInt", 9, "Ptr", rc, "UInt", 16)

    if (hr = 0) {
        x := NumGet(rc, 0, "Int")
        y := NumGet(rc, 4, "Int")
        w := NumGet(rc, 8, "Int") - x
        h := NumGet(rc, 12, "Int") - y
    } else {
        WinGetPos(&x, &y, &w, &h, "ahk_id " hwnd)
    }

    return (w > 0 && h > 0)
}


; ============================================================
; F10 - TELA PRINCIPAL INTEIRA
; ============================================================

CaptureFullScreen() {
    SaveScreenRegion(0, 0, A_ScreenWidth, A_ScreenHeight)
}


; ============================================================
; SALVA REGIÃO
; ============================================================

SaveScreenRegion(x, y, w, h) {

    if (w <= 0 || h <= 0)
        return

    ; Data, hora e milissegundos: duas capturas no mesmo segundo não se sobrescrevem
    file := CaptureDir "\IMG_" FormatTime(A_Now, "yyyyMMdd_HHmmss") "_" A_MSec ".png"

    hdcScreen := DllCall("user32.dll\GetDC", "Ptr", 0, "Ptr")
    if !hdcScreen {
        MsgBox("Erro ao obter DC da tela.")
        return
    }

    hdcMem := 0
    hBitmap := 0

    try {
        hdcMem := DllCall("gdi32.dll\CreateCompatibleDC", "Ptr", hdcScreen, "Ptr")
        hBitmap := DllCall("gdi32.dll\CreateCompatibleBitmap"
            , "Ptr", hdcScreen, "Int", w, "Int", h, "Ptr")

        if (!hdcMem || !hBitmap)
            throw Error("Erro ao criar o bitmap de captura.")

        oldBitmap := DllCall("gdi32.dll\SelectObject"
            , "Ptr", hdcMem, "Ptr", hBitmap, "Ptr")

        ; SRCCOPY | CAPTUREBLT (CAPTUREBLT inclui janelas "layered")
        okBlt := DllCall("gdi32.dll\BitBlt"
            , "Ptr", hdcMem, "Int", 0, "Int", 0, "Int", w, "Int", h
            , "Ptr", hdcScreen, "Int", x, "Int", y
            , "UInt", 0x40CC0020, "Int")

        ; O bitmap precisa sair do DC antes de ser usado pelo GDI+
        DllCall("gdi32.dll\SelectObject", "Ptr", hdcMem, "Ptr", oldBitmap)

        if !okBlt
            throw Error("BitBlt falhou ao copiar a tela.")

        SaveHBitmapAsPNG(hBitmap, file)
    }
    catch as err {
        MsgBox("Falha ao salvar a imagem.`n`n" err.Message)
        return
    }
    finally {
        if hBitmap
            DllCall("gdi32.dll\DeleteObject", "Ptr", hBitmap)
        if hdcMem
            DllCall("gdi32.dll\DeleteDC", "Ptr", hdcMem)
        DllCall("user32.dll\ReleaseDC", "Ptr", 0, "Ptr", hdcScreen)
    }

    if FileExist(file)
        Aviso("Imagem salva:`n" file, 2000)
    else
        MsgBox("Falha ao salvar a imagem.`n`n" file)
}


; ============================================================
; HBITMAP -> PNG (GDI+)
; ============================================================

SaveHBitmapAsPNG(hBitmap, file) {

    ; GdiplusStartupInput: versão 1, sem callback, sem opções
    si := Buffer(24, 0)
    NumPut("UInt", 1, si, 0)

    token := 0
    if (DllCall("gdiplus.dll\GdiplusStartup", "Ptr*", &token, "Ptr", si, "Ptr", 0) != 0)
        throw Error("Não foi possível iniciar o GDI+.")

    pBitmap := 0

    try {
        status := DllCall("gdiplus.dll\GdipCreateBitmapFromHBITMAP"
            , "Ptr", hBitmap, "Ptr", 0, "Ptr*", &pBitmap)
        if (status != 0)
            throw Error("Não foi possível criar o bitmap GDI+ (código " status ").")

        ; CLSID do encoder PNG
        clsid := GuidFromString("{557CF406-1A04-11D3-9A73-0000F81EF32E}")

        status := DllCall("gdiplus.dll\GdipSaveImageToFile"
            , "Ptr", pBitmap, "WStr", file, "Ptr", clsid, "Ptr", 0)
        if (status != 0)
            throw Error("O GDI+ não conseguiu salvar o PNG (código " status ").")
    }
    finally {
        if pBitmap
            DllCall("gdiplus.dll\GdipDisposeImage", "Ptr", pBitmap)
        DllCall("gdiplus.dll\GdiplusShutdown", "Ptr", token)
    }
}

GuidFromString(str) {
    guid := Buffer(16)

    if (DllCall("ole32.dll\CLSIDFromString", "WStr", str, "Ptr", guid) != 0)
        throw Error("Não foi possível obter o CLSID.")

    return guid
}


; ============================================================
; UTILIDADE
; ============================================================

Aviso(texto, ms := 1500) {
    ToolTip(texto)
    SetTimer(() => ToolTip(), -ms)
}
