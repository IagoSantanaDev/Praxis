; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
ResolverCaminhoImagem(caminhos) {
    if !(caminhos is Array) || (caminhos.Length = 0)
        throw ValueError("Caminhos de imagem devem ser um Array nao vazio", "ResolverCaminhoImagem")
    for caminho in caminhos {
        if FileExist(caminho)
            return caminho
    }
    throw ErroFatal("Imagem não encontrada: " JoinCaminhosImagem(caminhos), "ResolverCaminhoImagem")
}

JoinCaminhosImagem(caminhos) {
    texto := ""
    for caminho in caminhos
        texto .= (texto = "" ? "" : " ou ") caminho
    return texto
}

AguardarImagem(janela, caminhos, area, timeoutMs) {
    for caminho in caminhos {
        if !FileExist(caminho)
            throw ErroFatal("Imagem não encontrada: " caminho, "AguardarImagem")
    }

    modoPixelAnterior := CoordMode("Pixel", "Client")
    try {
        limite := A_TickCount + timeoutMs
        Loop {
            VerificarParada()
            if !WinActive(janela)
                throw ErroFatal("A janela do MV deixou de estar ativa durante a espera da imagem.", "AguardarImagem")
            for indice, caminho in caminhos {
                if ImageSearch(&x, &y, area[1], area[2], area[3], area[4], caminho)
                    return indice
            }
            if (A_TickCount >= limite)
                return 0
            Sleep(Configuracao.BaixaPollImagem)
        }
    } finally {
        CoordMode("Pixel", modoPixelAnterior)
    }
}