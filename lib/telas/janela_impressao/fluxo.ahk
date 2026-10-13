; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Devolve verdadeiro quando a impressão foi confirmada (a janela de andamento
; apareceu e fechou) e falso quando nada pôde ser confirmado,
; o que já virou item de aviso.
ImprimirRelatorioAtendimentos() {
    janela := GarantirJanelaRelatorio(IMPRESSAO_JANELA_RELATORIO, IMPRESSAO_TITULO_RELATORIO)
    return ImprimirRelatorioAberto(janela, IMPRESSAO_TITULO_RELATORIO)
}

; Os passos de imprimir sao os mesmos em qualquer relatorio: descartar o
; que estava em segundo plano, acionar Imprimir e esperar a tela de
; andamento sumir. O que muda entre os relatorios e o campo do valor a
; escrever, e isso fica na entrada de cada um.
ImprimirRelatorioAberto(janela, titulo) {
    DescartarRelatoriosDeFundo()
    AcionarImpressao(janela, titulo)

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