; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Devolve verdadeiro quando a impressão foi confirmada (a janela de andamento
; apareceu e fechou) e falso quando nada pôde ser confirmado,
; o que já virou item de aviso.
ImprimirRelatorioAtendimentos() {
    janela := GarantirJanelaRelatorio(IMPRESSAO_JANELA_RELATORIO, IMPRESSAO_TITULO_RELATORIO)
    DescartarRelatoriosDeFundo()
    AcionarImpressao(janela, IMPRESSAO_TITULO_RELATORIO)

    hwndAndamento := EsperarJanelaAndamento(Configuracao.TimeoutTela)
    if !hwndAndamento {
        AvisarAndamentoAusente(Configuracao.TimeoutTela)
        return false
    }

    AguardarJanelaAndamentoFechar(
        IMPRESSAO_JANELA_ANDAMENTO,
        IMPRESSAO_AUSENCIA_ANDAMENTO_ESTAVEL_MS)
    return true
}