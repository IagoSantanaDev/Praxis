; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
CaminhoImagemBaixa(tipo) {
    switch tipo {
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
    inicio := A_TickCount
    controlesAntes := WinGetControlsHwnd(janela).Length
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: abrindo a tela de Baixa (Alt+mpb). controles antes=" controlesAntes ".")
    if !EnviarAtalho(janela, BAIXA_ATALHO)
        throw ErroFatal("Não consegui trazer o MOV DOC para frente antes do Alt+mpb.", "AbrirTelaBaixa")
    ; No MV a troca de tela acontece no mesmo HWND: o que muda é o título e a
    ; contagem de controles, não a existência da janela. Por isso a condição de
    ; chegada é da tela, e o componente traz para frente e estabiliza.
    chegada := () => InStr(WinGetTitle(janela), BAIXA_TITULO)
        && WinGetControlsHwnd(janela).Length != controlesAntes
    EsperarTelaPronta(chegada, janela, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: tela de Baixa estabilizada em " (A_TickCount - inicio) " ms. controles depois=" WinGetControlsHwnd(janela).Length ".")
}

ConsultarProtocolo(janela, protocolo) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: consultando protocolo " protocolo ".")
    if !EscreverTexto(janela, BAIXA_CAMPO_PROTOCOLO, protocolo)
        throw ErroFatal("Não consegui preencher o protocolo " protocolo ".", "ConsultarProtocolo")
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: protocolo " protocolo " preenchido no campo " BAIXA_CAMPO_PROTOCOLO ".")
    if !ClicarEConferir(janela, () => ClicarBotao(janela, BAIXA_BOTAO_F8)
        , [CaminhoImagemMv("consulta")], BAIXA_IMG_AREA, Configuracao.TimeoutTela)
        throw ErroFatal("Não consegui acionar a consulta (F8) do protocolo " protocolo
            " nem ver a consulta terminar em " (Configuracao.TimeoutTela / 1000) " s."
            , "ConsultarProtocolo")
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: consulta (F8) do protocolo " protocolo " confirmada pela imagem em " (A_TickCount - inicio) " ms.")
}

; Este passo nao usa ClicarEConferir de proposito: os dois desfechos nao sao
; equivalentes aqui. Clique que nao pegou e fatal; imagem que nao veio no prazo
; e gravacao incerta, que vira aviso e o lote continua. O helper junta os
; dois em um so booleano, e perder essa distincao troca um aviso por uma parada.
SalvarBaixa(janela, protocolo) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: acionando salvar (F10) do protocolo " protocolo ".")
    if !ClicarBotao(janela, BAIXA_BOTAO_F10)
        throw ErroFatal("Não consegui acionar o salvar (F10) do protocolo " protocolo ".", "SalvarBaixa")
    resultado := AguardarImagem(janela, [CaminhoImagemBaixa("salvou")], BAIXA_IMG_AREA
        , Configuracao.TimeoutTela)
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: confirmacao visual de salvamento do protocolo " protocolo
        ": " (resultado ? "presente" : "ausente") " em " (A_TickCount - inicio) " ms.")
    return resultado
}

SairDaBaixa(janela, assinaturaAntes) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: saindo da tela de Baixa.")
    if !ClicarBotao(janela, BAIXA_BOTAO_SAIR)
        throw ErroFatal("Não consegui acionar a saída da tela Baixa.", "SairDaBaixa")
    if !AguardarAssinatura(janela, assinaturaAntes, Configuracao.TimeoutTela)
        throw ErroFatal("A tela Baixa de Documentos não voltou ao estado anterior em "
            (Configuracao.TimeoutTela / 1000) " s.", "SairDaBaixa")
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: tela de Baixa fechada em " (A_TickCount - inicio) " ms e assinatura anterior restaurada.")
}

FecharPopupFim() {
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: fechando popup de fim.")
    if !FecharModal(Configuracao.TimeoutTela)
        throw ErroFatal("Não consegui fechar o popup de fim do protocolo.", "FecharPopupFim")
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: popup de fim fechado.")
    return true
}

AvancarGrid(janela) {
    inicio := A_TickCount
    ultimaY := BAIXA_GRID_LINHAS_Y[BAIXA_GRID_LINHAS_Y.Length]
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: avancando a grid. ultima linha y=" ultimaY ".")
    ClicarNaCelula(janela, BAIXA_GRID_CONTA_X, ultimaY)
    VerificarParada()
    if ModalAberto()
        return FecharPopupFim()
    ; A conferência de modal fica **entre** um `{Down}` e outro, e o `Sleep`
    ; sai do laço.
    ;
    ; Os quatro downs num `Send` só pareciam render 150 ms, porque se pagava
    ; `AssentamentoTecla` quatro vezes (200 ms) para o mesmo bloco — e o `Send`
    ; em si custa 0 ms medido. Chamar um por vez e dormir uma vez entrega os
    ; 150 ms sem perder nada.
    ;
    ; E a conferência no meio não é ornamentso: **o popup de fim não só
    ; aparece quando o cursor passa da última linha, ele pode aparecer na
    ; primeira, na segunda ou na terceira.
    ; Num `Send` único, as teclas que sobram iriam para o popup em
    ; vez de para a grade. Enviando uma por vez, o popup da linha 1 é visto
    ; antes de a 2, a 3 e a 4 saírem.
    ;
    ; Um probe mediu que um modal que abre a qualquer momento durante a
    ; chamada é visto pela conferência seguinte, de 31 ms a 125 ms, porque o
    ; popup é janela persistente. Isso prova que a detecção não depende de qual
    ; conferência roda — **não** prova que o popup do MV apareça, nem o que ele
    ; faz com as teclas restantes. Isso é o roteiro no MV.
    Loop BAIXA_GRID_LINHAS_Y.Length {
        if ModalAberto()
            return FecharPopupFim()
        Send("{Down}")
    }
    Sleep(Configuracao.AssentamentoTecla)
    VerificarParada()
    if ModalAberto()
        return FecharPopupFim()
    return false
}
