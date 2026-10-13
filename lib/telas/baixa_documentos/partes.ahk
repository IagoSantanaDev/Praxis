; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
CaminhoImagemBaixa(tipo) {
    switch tipo {
        case "consulta":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemBaixaConsultaSource,
                Configuracao.CaminhoImagemBaixaConsultaDistribuicao
            ])
        case "salvou":
            return ResolverCaminhoImagem([
                Configuracao.CaminhoImagemBaixaSalvouSource,
                Configuracao.CaminhoImagemBaixaSalvouDistribuicao
            ])
        default:
            throw ValueError("Imagem da Baixa desconhecida", "CaminhoImagemBaixa", tipo)
    }
}

AbrirTelaBaixa(janela) {
    if !TrazerAFrente(janela, Configuracao.TimeoutTela)
        throw ErroFatal("Não consegui trazer o MOV DOC para frente antes do Alt+mpb.", "AbrirTelaBaixa")
    controlesAntes := WinGetControlsHwnd(janela).Length
    Send(BAIXA_ATALHO)
    ; No MV a troca de tela acontece no mesmo HWND: o que muda é o título e a
    ; contagem de controles, não a existência da janela. Por isso a condição de
    ; chegada é da tela, e o componente só acrescenta a estabilidade.
    chegada := () => InStr(WinGetTitle(janela), BAIXA_TITULO)
        && WinGetControlsHwnd(janela).Length != controlesAntes
    resultado := EsperarTelaPronta(chegada, janela
        , Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    if (resultado["estado"] = "nao_apareceu")
        throw ErroFatal("A tela Baixa de Documentos não abriu.", "AbrirTelaBaixa")
    if (resultado["estado"] = "nao_estabilizou")
        throw ErroFatal("A tela Baixa de Documentos apareceu, mas não estabilizou. Hwnd: "
            resultado["hwnd"], "AbrirTelaBaixa")
}

ConsultarProtocolo(janela, protocolo) {
    if !EscreverTexto(janela, BAIXA_CAMPO_PROTOCOLO, protocolo)
        throw ErroFatal("Não consegui preencher o protocolo " protocolo ".", "ConsultarProtocolo")
    if !ClicarBotao(janela, BAIXA_BOTAO_F8)
        throw ErroFatal("Não consegui acionar a consulta (F8) do protocolo " protocolo ".", "ConsultarProtocolo")
    if (AguardarImagem(janela, [CaminhoImagemBaixa("consulta")], BAIXA_IMG_AREA
        , Configuracao.TimeoutTela) = 0)
        throw ErroFatal("A consulta do protocolo " protocolo " não terminou em 12 s.", "ConsultarProtocolo")
}

SalvarBaixa(janela, protocolo) {
    if !ClicarBotao(janela, BAIXA_BOTAO_F10)
        throw ErroFatal("Não consegui acionar o salvar (F10) do protocolo " protocolo ".", "SalvarBaixa")
    return AguardarImagem(janela, [CaminhoImagemBaixa("salvou")], BAIXA_IMG_AREA
        , Configuracao.TimeoutTela)
}

SairDaBaixa(janela, assinaturaAntes) {
    if !ClicarBotao(janela, BAIXA_BOTAO_SAIR)
        throw ErroFatal("Não consegui acionar a saída da tela Baixa.", "SairDaBaixa")
    if !AguardarAssinatura(janela, assinaturaAntes, Configuracao.TimeoutTela)
        throw ErroFatal("A tela Baixa de Documentos não fechou em 12 s.", "SairDaBaixa")
}

FecharPopupFim() {
    if !FecharModal(Configuracao.TimeoutTela)
        throw ErroFatal("Não consegui fechar o popup de fim do protocolo.", "FecharPopupFim")
    return true
}

AvancarGrid(janela) {
    ultimaY := BAIXA_GRID_LINHAS_Y[BAIXA_GRID_LINHAS_Y.Length]
    ClicarNaCelula(janela, BAIXA_GRID_CONTA_X, ultimaY)
    Loop BAIXA_GRID_LINHAS_Y.Length {
        VerificarParada()
        if ModalAberto()
            return FecharPopupFim()
        Send("{Down}")
        Sleep(Configuracao.AssentamentoTecla)
    }
    if ModalAberto()
        return FecharPopupFim()
    ClicarNaCelula(janela, BAIXA_GRID_CONTA_X, BAIXA_GRID_LINHAS_Y[1])
    return false
}