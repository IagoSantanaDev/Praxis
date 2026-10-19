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

CaminhoImagemConfigurada(grupo, nome, mensagemDesconhecida, whatErro) {
    if !(nome is String)
        throw ValueError(mensagemDesconhecida, whatErro, nome)

    imagens := Configuracao.CaminhosImagem
    chave := grupo "." nome
    if !imagens.Has(chave)
        throw ValueError(mensagemDesconhecida, whatErro, nome)

    caminhos := []
    for caminho in imagens[chave]
        caminhos.Push(Configuracao.PastaAplicacao "\" caminho)
    return ResolverCaminhoImagem(caminhos)
}

CaminhoImagemMv(tipo) {
    return CaminhoImagemConfigurada("mv", tipo
        , "Imagem do MV desconhecida", "CaminhoImagemMv")
}

AguardarImagem(janela, caminhos, area, timeoutMs) {
    for caminho in caminhos {
        if !FileExist(caminho)
            throw ErroFatal("Imagem não encontrada: " caminho, "AguardarImagem")
    }

    modoPixelAnterior := CoordMode("Pixel", "Client")
    try {
        inicio := A_TickCount
        Loop {
            VerificarParada()
            if !WinActive(janela)
                throw ErroFatal("A janela do MV deixou de estar ativa durante a espera da imagem.", "AguardarImagem")
            for indice, caminho in caminhos {
                if ImageSearch(&x, &y, area[1], area[2], area[3], area[4], caminho)
                    return indice
            }
            if (((A_TickCount - inicio) & 0xFFFFFFFF) >= timeoutMs)
                return 0
            Sleep(Configuracao.PollImagem)
        }
    } finally {
        CoordMode("Pixel", modoPixelAnterior)
    }
}

; Clica, espera a imagem, e re-clica enquanto ela não aparecer. O clique é a
; parte que o MV engole em silêncio — o botão recebe, o Forms processa e nada
; acontece na tela — e esperar o prazo inteiro só consome o tempo todo sem
; tentar de novo. Cada tentativa abre uma janela curta de ImageSearch; se a
; imagem não vier, o clique é repetido até o prazo, que é do chamador.
;
; O clique vem como lambda porque existem três tipos dele — ClassNN, rótulo e
; coordenada — e três funções quase iguais seriam duplicata real. A imagem é a
; unidade do laço, então a peça mora aqui, ao lado de AguardarImagem, e não em
; controles.ahk, que não tem por que conhecer imagem nenhuma.
ClicarEConferir(janela, acionar, caminhos, area, prazoMs) {
    inicio := A_TickCount
    Loop {
        VerificarParada()
        acionar()
        if AguardarImagem(janela, caminhos, area, Configuracao.VerificacaoCliqueImagemMs)
            return true
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= prazoMs)
            return false
    }
}