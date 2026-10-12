#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\mv\ocr\ocr.ahk

probe_valores := [
    "123456",
    "908172",
    "001234",
    "777777",
    "438291",
    "650184",
    "292837",
    "845016",
    "314159",
    "271828"
]

probe_marcador := A_Temp "\Praxis\ocr-" A_ScriptHwnd ".txt"
probe_erro := A_Temp "\Praxis\ocr-probe-error-" A_ScriptHwnd ".txt"
probe_saida := A_Temp "\Praxis\ocr-probe-results-" A_ScriptHwnd ".txt"
probe_janela := 0
probe_controle := 0
probe_falha := ""
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if FileExist(probe_erro)
        FileDelete(probe_erro)
    if FileExist(probe_saida)
        FileDelete(probe_saida)

    idiomas := "`n" StrReplace(OCR.GetAvailableLanguages(), "`r", "") "`n"
    if !InStr(idiomas, "`npt-BR`n")
        throw Error("Pacote OCR pt-BR nao esta disponivel nesta maquina")

    probe_janela := Gui("+AlwaysOnTop", "Praxis OCR stress")
    probe_janela.SetFont("s22 bold", "Segoe UI")
    probe_controle := probe_janela.AddText("x10 y10 w280 h50 Center", "")
    probe_janela.Show("w300 h80")
    if !WinWaitActive("ahk_id " probe_janela.Hwnd,, 5)
        throw Error("Janela sintetica OCR nao abriu")

    WinGetClientPos(&clientX, &clientY, &clientWidth, &clientHeight, "ahk_id " probe_janela.Hwnd)
    if (clientWidth < 300 || clientHeight < 80)
        throw Error("Janela sintetica ficou menor que a regiao de teste")
    modoPixelAnterior := CoordMode("Pixel", "Screen")
    try {
        memoriaInicial := ObterMemoriaProcessoProbe()
        inicio := A_TickCount
        leitura := 0
        for valor in probe_valores {
            probe_controle.Value := valor
            Sleep(50)
            Loop 100 {
                leitura += 1
                if !WinActive("ahk_id " probe_janela.Hwnd) {
                    WinActivate("ahk_id " probe_janela.Hwnd)
                    if !WinWaitActive("ahk_id " probe_janela.Hwnd,, 2)
                        throw Error("Janela sintetica OCR perdeu foco e nao pode ser reativada")
                }
                resultado := LerRegiaoOcr(
                    probe_janela.Hwnd,
                    0,
                    0,
                    clientWidth,
                    clientHeight
                )
                if (A_CoordModePixel != "Screen")
                    throw Error("LerRegiaoOcr nao restaurou o CoordMode Pixel")
                texto := Trim(resultado.Text)
                if !RegExMatch(texto, "^[0-9]{6,}$") || (texto != valor)
                    throw Error(Format(
                        "OCR incorreto em escala 2, leitura {1}; esperado {2}, obtido {3}; "
                            . "controle {4}, janela ativa {5}, visivel {6}, minimizada {7}",
                        leitura,
                        valor,
                        texto,
                        probe_controle.Value,
                        !!WinActive("ahk_id " probe_janela.Hwnd),
                        !!DllCall("IsWindowVisible", "Ptr", probe_janela.Hwnd, "Int"),
                        !!DllCall("IsIconic", "Ptr", probe_janela.Hwnd, "Int")
                    ))
            }
        }
        duracaoMs := A_TickCount - inicio
        memoriaFinal := ObterMemoriaProcessoProbe()
    } finally {
        CoordMode("Pixel", modoPixelAnterior)
    }
} catch Any as erro {
    probe_falha := erro.Message "`n" (erro.HasProp("Stack") ? erro.Stack : "")
} finally {
    if IsObject(probe_janela)
        probe_janela.Destroy()
}

if (probe_falha != "") {
    FileAppend(probe_falha "`n", probe_erro, "UTF-8")
    RegistrarFalhaProbe(probe_falha)
}

resumo := Format(
    "OK: 1000 leituras em escala 2, 10 valores distintos."
        "`nEscala 2: {1} ms; working set {2} -> {3} MB; pico {4} MB.",
    duracaoMs,
    Round(memoriaInicial["working_set"] / 1024 / 1024, 2),
    Round(memoriaFinal["working_set"] / 1024 / 1024, 2),
    Round(memoriaFinal["working_set_pico"] / 1024 / 1024, 2)
)
FileAppend(resumo "`n", probe_saida, "UTF-8")
FileAppend(resumo "`n", "*")
FileAppend("OK: ocr`n", probe_marcador, "UTF-8")
if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox(resumo, "Teste de carga OCR")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: ocr`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

ObterMemoriaProcessoProbe() {
    tamanho := A_PtrSize = 8 ? 72 : 40
    contadores := Buffer(tamanho, 0)
    NumPut("UInt", tamanho, contadores, 0)
    obtido := DllCall(
        "psapi\GetProcessMemoryInfo",
        "Ptr",
        DllCall("GetCurrentProcess", "Ptr"),
        "Ptr",
        contadores,
        "UInt",
        tamanho,
        "Int"
    )
    if !obtido
        throw Error("GetProcessMemoryInfo falhou: " A_LastError)

    return Map(
        "working_set", NumGet(contadores, A_PtrSize = 8 ? 16 : 12, "UPtr"),
        "working_set_pico", NumGet(contadores, 8, "UPtr")
    )
}
