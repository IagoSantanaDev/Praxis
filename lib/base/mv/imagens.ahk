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

CaminhoImagemMv(tipo) {
    switch tipo {
        case "consulta":
            ; A consulta é a única imagem que dois fluxos pedem — a Baixa a usa
            ; depois do F8 e o Envio depois de excluir a linha vazia — e é
            ; por isso que ela mora aqui, no bucket do MV, e não na pasta de
            ; um fluxo. Era o único ponto do código que atravessava a fronteira:
            ; `ExcluirLinhaVazia` chamava `ResolverCaminhoImagem` na mão com as
            ; constantes da Baixa.
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemMvConsultaSource,
                Configuracao.CaminhoImagemMvConsultaDistribuicao
            ])
        case "registro_salvou":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemMvRegistroSalvouSource,
                Configuracao.CaminhoImagemMvRegistroSalvouDistribuicao
            ])
        case "modal_aviso":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemMvModalAvisoSource,
                Configuracao.CaminhoImagemMvModalAvisoDistribuicao
            ])
        case "modal_erro":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemMvModalErroSource,
                Configuracao.CaminhoImagemMvModalErroDistribuicao
            ])
        default:
            throw ValueError("Imagem do MV desconhecida", "CaminhoImagemMv", tipo)
    }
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
            if (A_TickCount - inicio >= timeoutMs)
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
; imagem não vier, o clique é repetido até o prazo, que é do chamador (1.30).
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
        if (A_TickCount - inicio >= prazoMs)
            return false
    }
}