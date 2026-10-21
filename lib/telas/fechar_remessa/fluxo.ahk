; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Fluxo de tela do Fechamento de Remessa (Cadastro: Faturas e Remessas, no
; FFCV). Ele fecha a remessa, imprime o relatório de atendimentos e devolve o
; número da remessa. As duas datas são do macro, porque mudam por execução.
;
; Uma entrada só: o fluxo abre a tela pelo atalho e escreve a remessa.

FecharRemessa(remessa, dataEntrega, dataVencimento) {
    inicio := A_TickCount
    RegistrarInicioFluxo("Fechamento de Remessa", "remessa=" remessa ", entrega=" dataEntrega ", vencimento=" dataVencimento)
    ValidarFechamento(remessa, dataEntrega, dataVencimento)

    janela := GarantirModulo(MV_JANELA_FFCV, "FFCV"
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])

    eventos := []
    AbrirTelaFechamento(janela)
    InformarRemessa(janela, remessa)
    FecharRemessaNaTela(janela, dataEntrega, dataVencimento, assinaturaAntes, eventos)

    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: remessa " remessa " concluida em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    RegistrarFimFluxo("Fechamento de Remessa", ((A_TickCount - inicio) & 0xFFFFFFFF), "remessa=" remessa)
    return Map("remessa", remessa, "eventos", eventos)
}

; O caminho da entrada, passo a passo. O que muda por execução — as duas datas —
; vem do macro. A impressão só entra quando Atendimentos da Remessa está
; habilitado; se não estiver, o macro recebe o fato para compor um aviso.
FecharRemessaNaTela(janela, dataEntrega, dataVencimento, assinaturaAntes, eventos) {
    Registrar(Configuracao.NivelRegistroEtapa, "Fechamento: informando datas, marcando sem faturas e confirmando entrega.")
    InformarDatas(janela, dataEntrega, dataVencimento)
    MarcarSemFaturas(janela)
    ConfirmarEntrega(janela)
    AguardarConclusaoFechamento(janela)
    Registrar(Configuracao.NivelRegistroEtapa, "Fechamento: conclusao do fechamento confirmada.")
    if AbrirAtendimentos(janela) {
        ; A confirmação da impressão e o aviso de andamento ausente são do
        ; fluxo de impressão, que já trata tela, instância de fundo e processo.
        impressao := ImprimirRelatorioAtendimentos()
        for evento in impressao["eventos"]
            eventos.Push(evento)
    } else {
        RegistrarEvento(eventos, "Fechamento", "remessa_ja_fechada")
    }

    ; A impressão abre uma janela separada; esperar a tela de fechamento voltar
    ; para a frente evita enviar o fechamento para a janela errada.
    EsperarTelaVoltar(janela, IMPRESSAO_JANELA_RELATORIO
        , () => InStr(WinGetTitle(janela), FECHAMENTO_TITULO)
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    FecharTelaFechamento(janela, assinaturaAntes)
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: tela de fechamento fechada.")
    return true
}