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
    controlesAntes := WinGetControlsHwnd(janela).Length
    if !EnviarAtalho(janela, BAIXA_ATALHO)
        throw ErroFatal("Não consegui trazer o MOV DOC para frente antes do Alt+mpb.", "AbrirTelaBaixa")
    ; No MV a troca de tela acontece no mesmo HWND: o que muda é o título e a
    ; contagem de controles, não a existência da janela. Por isso a condição de
    ; chegada é da tela, e o componente traz para frente e estabiliza.
    chegada := () => InStr(WinGetTitle(janela), BAIXA_TITULO)
        && WinGetControlsHwnd(janela).Length != controlesAntes
    EsperarTelaPronta(chegada, janela, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
}

ConsultarProtocolo(janela, protocolo) {
    if !EscreverTexto(janela, BAIXA_CAMPO_PROTOCOLO, protocolo)
        throw ErroFatal("Não consegui preencher o protocolo " protocolo ".", "ConsultarProtocolo")
    if !ClicarEConferir(janela, () => ClicarBotao(janela, BAIXA_BOTAO_F8)
        , [CaminhoImagemBaixa("consulta")], BAIXA_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("Não consegui acionar a consulta (F8) do protocolo " protocolo
            " nem ver a consulta terminar em 12 s.", "ConsultarProtocolo")
}

; Este passo nao usa ClicarEConferir de proposito: os dois desfechos nao sao
; equivalentes aqui. Clique que nao pegou e fatal; imagem que nao veio no prazo
; e gravacao incerta, que vira aviso e o lote continua (1.23). O helper junta os
; dois em um so booleano, e perder essa distincao troca um aviso por uma parada.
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
    VerificarParada()
    if ModalAberto()
        return FecharPopupFim()
    ; Os quatro downs num `Send` só. Medido em 2026-10-16 na grade sintética:
    ; quatro chamadas separadas pagavam `AssentamentoTecla` quatro vezes (200 ms)
    ; para o mesmo bloco, e uma chamada só custa 47 ms. O laço por linha só
    ; existia para checar o modal entre um `{Down}` e outro; como a página só
    ; avança se o MV aceitar as teclas, um popup no meio engole as que sobram e
    ; aparece na conferência logo depois, com o mesmo desfecho.
    ; **Não verificado no MV:** a repetição de tecla num `Send` foi medida para
    ; `{Enter 2}` em controle Delphi, não para a grid do Forms.
    Send("{Down " BAIXA_GRID_LINHAS_Y.Length "}")
    Sleep(Configuracao.AssentamentoTecla)
    VerificarParada()
    if ModalAberto()
        return FecharPopupFim()
    return false
}
