; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
LerRegiaoOcr(hwnd, x, y, largura, altura, escala := Configuracao.EscalaOcr, monocromatico := 0) {
    if !IsInteger(hwnd) || hwnd <= 0
        throw ValueError("HWND deve ser um inteiro positivo (recebido: " DescreverValorRecusado(hwnd) ")",
            "LerRegiaoOcr")
    if !IsInteger(x) || !IsInteger(y) || x < 0 || y < 0
        throw ValueError("Origem da regiao deve conter coordenadas inteiras nao negativas (recebido: x=" DescreverValorRecusado(x) ", y=" DescreverValorRecusado(y) ")",
            "LerRegiaoOcr")
    if !IsInteger(largura) || !IsInteger(altura) || largura <= 0 || altura <= 0
        throw ValueError("Largura e altura da regiao devem ser inteiros positivos (recebido: largura=" DescreverValorRecusado(largura) ", altura=" DescreverValorRecusado(altura) ")",
            "LerRegiaoOcr")
    WinGetClientPos(&clientX, &clientY, &clientWidth, &clientHeight, "ahk_id " hwnd)
    if (x + largura > clientWidth || y + altura > clientHeight)
        throw ValueError("Regiao OCR excede a area Client da janela (recebido: x=" DescreverValorRecusado(x)
            ", y=" DescreverValorRecusado(y) ", largura=" DescreverValorRecusado(largura)
            ", altura=" DescreverValorRecusado(altura) "; area Client: " clientWidth "x" clientHeight ")",
            "LerRegiaoOcr")

    modoPixelAnterior := CoordMode("Pixel", "Client")
    try return OCR.FromWindow("ahk_id " hwnd, {
        lang: Configuracao.Idioma,
        scale: escala,
        x: x,
        y: y,
        w: largura,
        h: altura,
        monochrome: monocromatico
    })
    finally CoordMode("Pixel", modoPixelAnterior)
}
