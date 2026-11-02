; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Print de popup para diagnostico. O PNG vai para a pasta `imagens` ao lado do
; log da execucao (Logs\<macro>\imagens) e nao tem poda: quem apaga e o operador.
; Pode conter numero de conta, protocolo ou remessa (docs/PRIVACY_LGPD.md).
CAPTURA_PASTA_IMAGENS := "imagens"
; CLSID do encoder PNG do GDI+. GdipSaveImageToFile pede o encoder, nao o
; GUID do formato (ImageFormatPNG), que e outro valor.
CAPTURA_CLSID_PNG := "{557CF406-1A04-11D3-9A73-0000F81EF32E}"
; GdiplusStartupInput em x64: UInt32 de versao, ponteiro, dois BOOL (24 bytes).
CAPTURA_GDIPLUS_VERSAO := 1
CAPTURA_GDIPLUS_ENTRADA_BYTES := 24
CAPTURA_CLSID_BYTES := 16

; Melhor esforco: o print serve para diagnosticar uma falha, entao falhar em
; salvar nunca pode trocar nem esconder o erro que o motivou. Devolve o caminho
; do PNG, ou "" quando nao salvou (o motivo vai para o log como aviso).
SalvarCapturaDoPopup(janela, motivo) {
    try {
        hwnd := WinExist(janela)
        if !hwnd
            throw Error("a janela do popup nao esta aberta")
        pasta := PastaImagensDoLog()
        if (pasta = "")
            throw Error("o log desta execucao nao foi iniciado")
        DirCreate(pasta)
        caminho := NovoCaminhoImagem(pasta, motivo)
        SalvarJanelaComoPng(hwnd, caminho)
    } catch as erro {
        Registrar(Configuracao.NivelRegistroAviso, "Captura: nao salvei o print do popup (" motivo "): " erro.Message ".")
        return ""
    }
    Registrar(Configuracao.NivelRegistroDetalhe, "Captura: print do popup salvo em " caminho ".")
    return caminho
}

PastaImagensDoLog() {
    global CAPTURA_PASTA_IMAGENS
    caminhoLog := CaminhoLogAtual()
    if (caminhoLog = "")
        return ""
    SplitPath(caminhoLog, , &pastaMacro)
    return pastaMacro "\" CAPTURA_PASTA_IMAGENS
}

; O nome leva o do log da execucao, para ligar o print ao log que o explica. Um
; segundo print com o mesmo motivo na mesma execucao ganha sufixo numerico.
NovoCaminhoImagem(pasta, motivo) {
    SplitPath(CaminhoLogAtual(), , , , &nomeLog)
    base := pasta "\" nomeLog "_" motivo
    caminho := base ".png"
    tentativa := 1
    while FileExist(caminho) {
        tentativa += 1
        caminho := base "_" Format("{:02}", tentativa) ".png"
    }
    return caminho
}

; A janela inteira, com barra de titulo, pelo mesmo caminho de captura que o OCR
; ja usa nos popups (OCR.FromWindow cai em CreateHBitmap modo 2).
SalvarJanelaComoPng(hwnd, caminho) {
    WinGetPos(, , &largura, &altura, "ahk_id " hwnd)
    bitmap := OCR.CreateHBitmap(0, 0, largura, altura, {hWnd: hwnd, onlyClientArea: 0, mode: 2})
    SalvarBitmapComoPng(bitmap.ptr, caminho)
    if !FileExist(caminho)
        throw Error("o GDI+ nao gravou o arquivo")
}

SalvarBitmapComoPng(hbitmap, caminho) {
    global CAPTURA_CLSID_PNG, CAPTURA_GDIPLUS_VERSAO
    global CAPTURA_GDIPLUS_ENTRADA_BYTES, CAPTURA_CLSID_BYTES

    entrada := Buffer(CAPTURA_GDIPLUS_ENTRADA_BYTES, 0)
    NumPut("UInt", CAPTURA_GDIPLUS_VERSAO, entrada, 0)
    token := 0
    ConferirStatusGdiplus(DllCall("gdiplus\GdiplusStartup", "UPtr*", &token, "Ptr", entrada, "Ptr", 0, "Int")
        , "GdiplusStartup")
    imagem := 0
    try {
        ConferirStatusGdiplus(DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "Ptr", hbitmap, "Ptr", 0
            , "UPtr*", &imagem, "Int"), "GdipCreateBitmapFromHBITMAP")
        encoder := Buffer(CAPTURA_CLSID_BYTES, 0)
        if (DllCall("ole32\CLSIDFromString", "WStr", CAPTURA_CLSID_PNG, "Ptr", encoder, "Int") != 0)
            throw Error("CLSIDFromString recusou o encoder PNG")
        ConferirStatusGdiplus(DllCall("gdiplus\GdipSaveImageToFile", "Ptr", imagem, "WStr", caminho
            , "Ptr", encoder, "Ptr", 0, "Int"), "GdipSaveImageToFile")
    } finally {
        if imagem
            DllCall("gdiplus\GdipDisposeImage", "Ptr", imagem)
        DllCall("gdiplus\GdiplusShutdown", "UPtr", token)
    }
}

; Status 0 e Ok; qualquer outro e o codigo do enum Status do GDI+.
ConferirStatusGdiplus(status, funcao) {
    if (status != 0)
        throw Error(funcao " devolveu o status " status " do GDI+")
}
