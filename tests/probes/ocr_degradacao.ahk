; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\mv\ocr\ocr.ahk

; Diagnostico: a leitura OCR degrada com o tempo? Este probe separa duas
; perguntas que o stress anterior nao respondia. (1) Os recursos do processo
; vazam a cada leitura (GDI, USER, handles, memoria comprometida)? (2) O texto
; lido degrada (vazio ou incorreto) enquanto os recursos estao estaveis?
;
; O stress de 1000 leituras mediu apenas working set; vazamento de handle
; nao apareceria la. Aqui cada leitura registra os quatro contadores.
;
; Modos: --captura isola a captura da biblioteca, sem passar pelo motor de
; reconhecimento. Sem --captura, cada leitura e uma LerRegiaoOcr real, nos
; mesmos parametros de producao.
;
; Marcador: %TEMP%\Praxis\ocr_degradacao-<A_ScriptHwnd>.txt
; Tabela:  %TEMP%\Praxis\ocr_degradacao-tabela-<A_ScriptHwnd>.tsv

probe_nome := "ocr_degradacao"
probe_marcador := A_Temp "\Praxis\" probe_nome "-" A_ScriptHwnd ".txt"
probe_tabela := A_Temp "\Praxis\" probe_nome "-tabela-" A_ScriptHwnd ".tsv"
probe_leituras := 300
probe_modo := "ocr"
probe_janela := 0
probe_falha := ""
probe_linhas := []

DirCreate(A_Temp "\Praxis")
OnError(RegistrarFalhaProbe)

probe_indice := 1
while (probe_indice <= A_Args.Length) {
    probe_argumento := A_Args[probe_indice]
    if (probe_argumento = "--quiet") {
    } else if (probe_argumento = "--captura")
        probe_modo := "captura"
    else if (probe_argumento = "--leituras" && probe_indice < A_Args.Length) {
        probe_indice += 1
        probe_leituras := Integer(A_Args[probe_indice])
    } else
        throw Error("Argumento desconhecido: " DescreverValorRecusado(probe_argumento))
    probe_indice += 1
}
if (probe_leituras < 1)
    throw Error("Numero de leituras deve ser positivo")

try {
    if FileExist(probe_tabela)
        FileDelete(probe_tabela)
    if FileExist(probe_marcador)
        FileDelete(probe_marcador)

    idiomas := "`n" StrReplace(OCR.GetAvailableLanguages(), "`r", "") "`n"
    if !InStr(idiomas, "`n" Configuracao.Idioma "`n")
        throw Error("Pacote OCR " Configuracao.Idioma " nao esta disponivel nesta maquina")

    probe_janela := Gui("+AlwaysOnTop", "Praxis OCR degradacao")
    probe_janela.SetFont("s22 bold", "Segoe UI")
    probe_controle := probe_janela.AddText("x10 y10 w280 h50 Center", "123456")
    probe_janela.Show("w300 h80")
    if !WinWaitActive("ahk_id " probe_janela.Hwnd,, 5)
        throw Error("Janela sintetica OCR nao abriu")

    WinGetClientPos(&probe_client_x, &probe_client_y, &probe_largura_client, &probe_altura_client,
        "ahk_id " probe_janela.Hwnd)
    if (probe_largura_client < 40 || probe_altura_client < 40)
        throw Error("Area Client da janela sintetica ficou menor que 40x40")

    FileAppend("leitura`tmodo`ttexto`ttexto_len`tms`tgdi`tuser`talcas`tworking_set_mb`tcomprometido_mb`tpixels`n",
        probe_tabela, "UTF-8")

    Loop probe_leituras {
        if !WinActive("ahk_id " probe_janela.Hwnd) {
            WinActivate("ahk_id " probe_janela.Hwnd)
            if !WinWaitActive("ahk_id " probe_janela.Hwnd,, 2)
                throw Error("Janela sintetica OCR perdeu foco e nao pode ser reativada")
        }

        probe_antes := ContadoresProcessoProbe()
        probe_inicio := A_TickCount
        if (probe_modo = "ocr")
            probe_resultado := LerRegiaoOcr(probe_janela.Hwnd, 0, 0,
                probe_largura_client, probe_altura_client)
        else
            probe_captura := OCR.CreateHBitmap(0, 0, probe_largura_client, probe_altura_client,
                { hWnd: probe_janela.Hwnd, onlyClientArea: 1, mode: 2 }, Configuracao.EscalaOcr)
        probe_duracao := A_TickCount - probe_inicio

        ; A leitura vazia e rara (cerca de 1 em 300). Quando ela acontece, a
        ; pergunta seguinte e separar captura de reconhecimento: se os pixels
        ; sorteados da captura sao todos preto, o bitmap nasceu vazio; se tem
        ; cor, o bitmap tem conteudo e quem devolveu texto vazio foi o motor.
        probe_pixels := ""
        if (probe_modo = "ocr")
            probe_texto := Trim(probe_resultado.Text)
        if (probe_texto = "")
            probe_pixels := DescreverPixelsCaptura(probe_janela.Hwnd, 0, 0,
                probe_largura_client, probe_altura_client, Configuracao.EscalaOcr)
        probe_depois := ContadoresProcessoProbe()

        if (probe_modo != "ocr")
            probe_captura := ""

        probe_linhas.Push(Format("{1}`t{2}`t{3}`t{4}`t{5}`t{6}`t{7}`t{8}`t{9}`t{10}`t{11}",
            A_Index,
            probe_modo,
            probe_texto,
            StrLen(probe_texto),
            probe_duracao,
            probe_depois["gdi"],
            probe_depois["user"],
            probe_depois["alcas"],
            Round(probe_depois["working_set"] / 1024 / 1024, 2),
            Round(probe_depois["comprometido"] / 1024 / 1024, 2),
            probe_pixels))
    }
} catch Any as probe_erro {
    probe_falha := probe_erro.Message "`n" (probe_erro.HasProp("Stack") ? probe_erro.Stack : "")
} finally {
    if IsObject(probe_janela)
        probe_janela.Destroy()
    for probe_linha in probe_linhas
        FileAppend(probe_linha "`n", probe_tabela, "UTF-8")
}

if (probe_falha != "") {
    FileAppend("FAIL: " probe_nome "`n" probe_falha "`n", probe_marcador, "UTF-8")
    RegistrarFalhaProbe(probe_falha)
}

FileAppend("OK: " probe_nome "`n" ResumoDegradacaoProbe(probe_linhas, probe_modo, probe_leituras) "`n",
    probe_marcador, "UTF-8")
if (A_Args.Length && A_Args[A_Args.Length] = "--quiet")
    ExitApp()

MsgBox(ResumoDegradacaoProbe(probe_linhas, probe_modo, probe_leituras), "OCR degradacao")
ExitApp()

RegistrarFalhaProbe(probe_erro, *) {
    global probe_marcador, probe_nome
    DirCreate(A_Temp "\Praxis")
    probe_detalhe := Type(probe_erro)
    if (probe_erro is Error)
        probe_detalhe := probe_erro.Message "`n" probe_erro.What " @ " probe_erro.File ":" probe_erro.Line
    else if !IsObject(probe_erro)
        probe_detalhe .= " " probe_erro
    FileAppend("FAIL: " probe_nome "`n" probe_detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

; GetPixel devolve COLORREF (BGR) do ponto sorteado da captura. A captura
; devolvida por CreateHBitmap nao esta selecionada no proprio DC, entao ela e
; selecionada aqui e restaurada antes da soltura - soltar um bitmap ainda
; selecionado faria o __Delete da biblioteca falhar.
DescreverPixelsCaptura(hwnd, x, y, largura, altura, escala) {
    captura := OCR.CreateHBitmap(x, y, largura, altura, { hWnd: hwnd, onlyClientArea: 1, mode: 2 }, escala)
    try {
        larguraEscalada := Ceil(largura * escala)
        alturaEscalada := Ceil(altura * escala)
        anterior := DllCall("SelectObject", "Ptr", captura.DC, "Ptr", captura.ptr, "Ptr")
        pretos := 0
        descricao := ""
        amostras := [
            [0, 0],
            [larguraEscalada - 1, alturaEscalada - 1],
            [larguraEscalada // 2, alturaEscalada // 2],
            [larguraEscalada // 4, alturaEscalada // 2]
        ]
        for amostra in amostras {
            cor := DllCall("GetPixel", "Ptr", captura.DC, "Int", amostra[1], "Int", amostra[2], "UInt")
            if (cor = 0)
                pretos += 1
            descricao .= Format("{:#x} ", cor)
        }
        DllCall("SelectObject", "Ptr", captura.DC, "Ptr", anterior, "Ptr")
        return pretos "/" amostras.Length " pretos; " Trim(descricao)
    } finally {
        captura := ""
    }
}

ContadoresProcessoProbe() {
    probe_processo := DllCall("GetCurrentProcess", "Ptr")
    probe_gdi := DllCall("GetGuiResources", "Ptr", probe_processo, "UInt", 0, "UInt")
    probe_user := DllCall("GetGuiResources", "Ptr", probe_processo, "UInt", 1, "UInt")
    probe_alcas := 0
    DllCall("GetProcessHandleCount", "Ptr", probe_processo, "UInt*", &probe_alcas)

    probe_tamanho := A_PtrSize = 8 ? 72 : 40
    probe_contagem := Buffer(probe_tamanho, 0)
    NumPut("UInt", probe_tamanho, probe_contagem, 0)
    if !DllCall("psapi\GetProcessMemoryInfo", "Ptr", probe_processo, "Ptr", probe_contagem,
        "UInt", probe_tamanho, "Int")
        throw Error("GetProcessMemoryInfo falhou: " A_LastError)

    return Map(
        "gdi", probe_gdi,
        "user", probe_user,
        "alcas", probe_alcas,
        "working_set", NumGet(probe_contagem, A_PtrSize = 8 ? 16 : 12, "UPtr"),
        "comprometido", NumGet(probe_contagem, A_PtrSize = 8 ? 56 : 32, "UPtr"))
}

; So os numeros decidem. O probe reprova quando GDI ou USER crescem acima da
; tolerancia entre a primeira e a ultima leitura: crescimento monotonico de
; handle e vazamento, nao flutuacao.
ResumoDegradacaoProbe(probe_linhas, probe_modo, probe_leituras) {
    probe_primeira := StrSplit(probe_linhas[1], "`t")
    probe_ultima := StrSplit(probe_linhas[probe_linhas.Length], "`t")

    probe_gdi_inicio := Integer(probe_primeira[6])
    probe_gdi_fim := Integer(probe_ultima[6])
    probe_user_inicio := Integer(probe_primeira[7])
    probe_user_fim := Integer(probe_ultima[7])

    probe_textos_vazios := 0
    probe_primeiro_vazio := 0
    probe_divergentes := 0
    probe_ms_total := 0
    for probe_indice, probe_linha in probe_linhas {
        probe_campos := StrSplit(probe_linha, "`t")
        probe_ms_total += Integer(probe_campos[5])
        if (probe_modo = "ocr" && probe_campos[4] = 0) {
            probe_textos_vazios += 1
            if (probe_primeiro_vazio = 0)
                probe_primeiro_vazio := probe_indice
        }
        if (probe_modo = "ocr" && probe_campos[3] != "123456")
            probe_divergentes += 1
    }

    probe_crescimento_gdi := probe_gdi_fim - probe_gdi_inicio
    probe_crescimento_user := probe_user_fim - probe_user_inicio
    probe_tolerancia_gdi := 20
    probe_tolerancia_user := 10
    if (probe_crescimento_gdi > probe_tolerancia_gdi || probe_crescimento_user > probe_tolerancia_user)
        throw Error(Format(
            "Vazamento de recurso a cada leitura (modo {1}, {2} leituras): "
                . "GDI {3} -> {4} (+{5}), USER {6} -> {7} (+{8}), "
                . "textos vazios {9} (primeiro na leitura {10}), divergentes {11}, "
                . "duracao media {12} ms",
            probe_modo,
            probe_leituras,
            probe_gdi_inicio,
            probe_gdi_fim,
            probe_crescimento_gdi,
            probe_user_inicio,
            probe_user_fim,
            probe_crescimento_user,
            probe_textos_vazios,
            probe_primeiro_vazio,
            probe_divergentes,
            Round(probe_ms_total / probe_linhas.Length, 1)))

    return Format(
        "OK: {1} leituras no modo {2}; GDI {3} -> {4}, USER {5} -> {6}, "
            . "textos vazios {7}, divergentes {8}, duracao media {9} ms. Tabela: {10}",
        probe_linhas.Length,
        probe_modo,
        probe_gdi_inicio,
        probe_gdi_fim,
        probe_user_inicio,
        probe_user_fim,
        probe_textos_vazios,
        probe_divergentes,
        Round(probe_ms_total / probe_linhas.Length, 1),
        probe_tabela)
}
