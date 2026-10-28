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
    FecharRemessaNaTela(janela, remessa, dataEntrega, dataVencimento, assinaturaAntes, eventos)

    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: remessa " remessa " concluida em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    RegistrarFimFluxo("Fechamento de Remessa", ((A_TickCount - inicio) & 0xFFFFFFFF), "remessa=" remessa)
    return Map("remessa", remessa, "eventos", eventos)
}
